-- The auction house: searching, looking at everything at once, buying, selling, and your own auctions. The server answers one question at a
-- time, so everything here asks, waits for the answer, and only then goes on.

local ADDON, TP = ...

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local PAGE = 50                         -- auctions on a page
local ANSWER = 9                        -- seconds until a page is asked for again
local WHOLE = 25                        -- seconds that the answer may take when it's the whole auction house
local TRIES = 3
local NAMES = 1.2                       -- seconds to wait for the names of the sellers, they come after the page
local ITEMS = 4                         -- and for items that the game has never seen before, their auctions have no name until then
local LETTERS = 63                      -- bytes in a search text, a longer one makes the server hang up
local TWICE = 2.5                       -- seconds until a page that looks the same as the one before is really another one
local TICK = 0.1
local SLICE = 9                         -- milliseconds of a frame for work that takes longer than one frame
local STILL = 3                         -- seconds without anything new, then the rest of a scan isn't worth the wait
local AGAIN = 900                       -- seconds until the game allows the next scan of everything
local SERVER = 600                      -- and until the server does. The game forgets the last one when it's closed, the server doesn't.

local open = false
local quick                             -- the search that somebody waits for
local hot                               -- the one that gets an auction ready for the click that buys it
local line = {}                         -- searches that have time, they go on whenever there is no other one
local scan                              -- the one that looks at everything
local held = false                      -- those have to wait, because the page that shows right now is needed for a click
local asked                             -- the page we wait for: { job, at, heard, before, whole, used }
local reading                           -- a scan that has the whole auction house in the client's list, and reads it
local guest                             -- another addon scans everything: { at, before }
local allowed = false                   -- would the game let us ask for everything at once?
local used = true                       -- the page in the client is no good for buying: something was bought from it, or it isn't ours
local sending, foreign = false, false
local pump

-- milliseconds that also go on within a frame. The clock has to be started once.
local Clock = debugprofilestop or function() return 0 end

if debugprofilestart then
  debugprofilestart()
end

-- Does something for every entry of a list, but only for some milliseconds in every frame, so that the game doesn't stand still. After the
-- last one it calls done().
function TP.Spread(list, run, done)
  local at = 1

  local function Go()
    local stop = Clock() + SLICE

    while at <= #list and Clock() < stop do
      run(list[at])
      at = at + 1
    end

    if at <= #list then
      TP.After(0, Go)
    else
      done()
    end
  end

  Go()
end

-- What the game says in chat and in red letters is the only answer to some things. Every message gets a number: the clock stands still
-- within a frame, so by time an answer to the last thing could be taken for one to the next.

local heard, count, newest = {}, 0, 0

local function Hear(text)
  if type(text) ~= "string" then
    return
  elseif count > 200 then
    heard, count = {}, 0
  end

  newest = newest + 1
  heard[text], count = newest, count + 1
end

local red                               -- the last of its red ones: { number, words }

TP.On("CHAT_MSG_SYSTEM", Hear)
TP.On("UI_ERROR_MESSAGE", function(text)
  Hear(text)
  red = type(text) == "string" and { newest, text } or red
end)

-- the number of the last message so far, to be asked for right before something is sent to the server
function TP.Mark()
  return newest
end

function TP.Heard(text, since)
  return text and heard[text] and heard[text] > since or false
end

-- the last red words that came after a mark, whatever they are, or nil
function TP.Scolded(since)
  return red and red[1] > since and red[2] or nil
end

-- the first of the game's messages, by the names of their texts, that came after a mark
function TP.Problem(since, ...)
  for index = 1, select("#", ...) do
    local text = _G[select(index, ...)]

    if TP.Heard(text, since) then
      return text
    end
  end
end

-- Checks something ten times a second: check() returns true when it's done, or false and why it failed. done(ok, why, late). late: there
-- was no answer at all, so nobody knows.
function TP.Wait(seconds, check, done)
  local till = GetTime() + seconds

  local function Look()
    local ok, why = check()

    if ok ~= nil then
      done(ok, why)
    elseif GetTime() > till then
      done(false, "The server didn't answer.", true)
    else
      TP.After(TICK, Look)
    end
  end

  Look()
end

function TP.AtAuction()
  return open
end

-- Searching

-- Keeps the page that shows right now, for a click on Buy. Searches that have time wait until this is over.
function TP.Hold(on)
  held = on
end

local function Finish(job, why)
  if job == quick then
    quick = nil
  elseif job == hot then
    hot = nil
  elseif job == scan then
    scan = nil
  end

  for index = #line, 1, -1 do
    if line[index] == job then
      table.remove(line, index)
    end
  end

  if asked and asked.job == job then
    asked = nil
  end

  job.running = false
  job.why = why

  if job.onDone then
    TP.Safe(job.onDone, job, why)
  end

  TP.Changed()
end

-- a short text that is another one for (nearly) every page
local function Print()
  local shown, total = GetNumAuctionItems("list")
  local text = shown .. "/" .. total

  for _, index in ipairs({ 1, 2, shown }) do
    if index > 0 and index <= shown then
      local name, _, count, _, _, _, bid, _, buyout = GetAuctionItemInfo("list", index)

      text = format("%s|%s:%s:%s:%s", text, tostring(name), tostring(count), tostring(bid), tostring(buyout))
    end
  end

  return text
end

-- one auction of a list. The second return is true when something of it hasn't arrived yet.
local function ReadRow(list, index)
  local name, texture, count, quality, _, _, bid, _, buyout, offer, leading, owner, sold = GetAuctionItemInfo(list, index)
  local link = GetAuctionItemLink(list, index)

  if not name or name == "" or not link then
    return nil, true
  end

  count, buyout = max(1, count or 1), buyout or 0

  local key, affix, chance = TP.Key(link)

  return {
    key = key, affix = affix, chance = chance, link = link, name = name, texture = texture, count = count, quality = quality, bid = bid, buyout = buyout,
    unit = buyout / count, offer = offer or 0, leading = leading, owner = owner, sold = sold == 1, index = index,
    mine = owner and TP.realm.people[owner] and true or false, left = GetAuctionItemTimeLeft(list, index),
  }, not owner
end

-- not longer than the server allows, and not cut in the middle of a letter
local function Short(text)
  if #text <= LETTERS then
    return text
  end

  return (string.gsub(string.sub(text, 1, LETTERS), "[\192-\255][\128-\191]*$", ""))
end

-- While tens of thousands of auctions arrive, the game's own list would paint itself anew for each of them.
local quiet = false

local function Quiet(on)
  local list = _G.AuctionFrameBrowse

  if on == quiet or not list then
    return
  end

  quiet = on

  if on then
    list:UnregisterEvent("AUCTION_ITEM_LIST_UPDATE")
  else
    list:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
  end
end

-- can a question be sent right now? With it the game says whether one for everything would be fine, too.
local function CanAsk()
  local can, everything = CanSendAuctionQuery("list")

  if can then
    local last = TP.realm.scan

    allowed = everything and time() - (last and last.whole or 0) >= SERVER
  end

  return can
end

local function Send(job)
  local whole = job.whole and allowed

  job.whole = whole
  job.first = job.first or GetTime()
  asked = { job = job, at = GetTime(), before = Print(), whole = whole }
  foreign, sending = false, true
  Quiet(whole or false)

  if whole then
    TP.realm.trying = time()            -- if the game doesn't survive this, see the end of this file
    SortAuctionClearSort("list")        -- the server is faster when it doesn't have to sort all of it
    QueryAuctionItems("", nil, nil, 0, 0, 0, 0, nil, nil, true)
  else
    QueryAuctionItems(job.name, nil, nil, 0, 0, 0, job.page, nil, nil)
  end

  sending = false
end

-- the page is here
local function Take()
  local job = asked.job
  local shown, total = GetNumAuctionItems("list")
  local rows = {}

  for index = 1, shown do
    local row = ReadRow("list", index)

    if row then
      row.page, row.asked = job.page, job.name
      rows[#rows + 1] = row
    else
      job.holes = true                  -- so nobody can say that something isn't for sale
    end
  end

  used, asked = asked.used or false, nil
  job.tries, job.total = 0, total
  job.pages = max(1, ceil(total / PAGE))

  if job.onPage then
    TP.Safe(job.onPage, job, rows)
  end

  if not job.running then
    return
  elseif job.only or job.page + 1 >= job.pages or job.page + 1 >= (job.most or 9999) then
    Finish(job)
  else
    job.page = job.page + 1
  end

  TP.Changed()
end

-- can this be the page that we asked for? An answer to an older question has other names on it.
local function Ours(job)
  local text = string.lower(job.name or "")

  -- the game compares other letters in its own way
  if text == "" or string.find(text, "[\128-\255]") then
    return true
  end

  for index = 1, (GetNumAuctionItems("list")) do
    local name = GetAuctionItemInfo("list", index)

    if name and not string.find(string.lower(name), text, 1, true) then
      return false
    end
  end

  return true
end

-- Notes the lowest price of a thing, and how many auctions it has: key -> { copper for one, auctions, look, what that one costs }. look: the
-- link of the cheapest one with an ending that the game has given it by chance.
local function Note(best, key, unit, look)
  local one = best[key]

  if one then
    one[1], one[2] = min(one[1], unit), one[2] + 1
  else
    one = { unit, 1 }
    best[key] = one
  end

  if look and (not one[4] or unit < one[4]) then
    one[3], one[4] = look, unit
  end
end

-- The whole auction house is in the client's list. It's read in portions. What the game has never seen before has no name at first, so
-- that is looked at again, as long as there still comes something new.
local function ReadWhole(job)
  local best, again = {}, {}
  local at, pass, all, lately = 1, 1, 0, GetTime()
  -- what your contracts want is written down with its place, so that one click can buy it, see Basket.lua
  local names, caught = not job.guest and TP.Basket.Names() or nil, {}

  local function One(index)
    -- asking for it also makes the game get what it doesn't know yet
    local name, _, count, _, _, _, _, _, buyout = GetAuctionItemInfo("list", index)
    local link = GetAuctionItemLink("list", index)
    local key, affix, chance = TP.Key(link)

    if not key then
      return false
    end

    if (buyout or 0) > 0 then
      local unit = buyout / max(1, count or 1)

      Note(best, key, unit, chance and link)

      if affix then
        Note(best, affix, unit)
      end

      if names and names[name or ""] then
        caught[#caught + 1] = index
      end
    end

    lately = GetTime()

    return true
  end

  local function Go()
    if reading ~= job then
      return
    end

    local stop = Clock() + SLICE
    local shown, total = GetNumAuctionItems("list")

    -- another addon has asked for something else, so the rest is gone
    local gone = shown < all

    all = gone and at - 1 or shown

    while Clock() < stop do
      if at <= all then
        if not One(at) then
          again[#again + 1] = at
        end

        at = at + 1
      elseif not gone and pass <= #again then
        if One(again[pass]) then
          again[pass] = again[#again]
          again[#again] = nil
        else
          pass = pass + 1
        end
      else
        break
      end
    end

    job.part = all > 0 and min(1, (at - 1) / all) or 0
    TP.Changed()

    if at <= all or not gone and pass <= #again then
      return TP.After(0, Go)
    elseif not gone and (#again > 0 or shown < total) and GetTime() - lately < STILL then
      pass = 1
      return TP.After(0.25, Go)         -- a moment later there may be more of it
    end

    job.best, job.count, job.holes = best, all, gone or #again > 0 or shown < total
    reading, used, TP.realm.trying = nil, true, nil

    if names and not gone then
      local rows, found = {}, {}

      for _, index in ipairs(caught) do
        local row = ReadRow("list", index)

        if row then
          rows[#rows + 1], found[row.name] = row, true
        end
      end

      for name in pairs(names) do
        TP.NoteSeller(name, found[name] or job.holes)
      end

      TP.Safe(TP.Basket.Caught, rows)
    end

    Finish(job)
  end

  reading, asked = job, nil
  Go()
end

-- has the page arrived, and everything on it? Names of sellers that don't come are not worth waiting for.
local function Look()
  if not asked or not asked.heard or foreign then
    return
  end

  local now = GetTime()
  local shown, total = GetNumAuctionItems("list")

  if asked.whole then
    if Print() == asked.before then
      asked.heard = nil                 -- that was still about the page before
      return
    elseif shown > PAGE or shown >= total then
      return ReadWhole(asked.job)
    elseif now - asked.heard < 1.5 then
      return
    end

    -- the server doesn't give out everything at once right now. This is the first page, and the others follow one by one.
    asked.whole, asked.job.whole, TP.realm.trying = false, false, nil
  elseif not Ours(asked.job) then
    asked.heard = nil
    return
  elseif shown > 0 and now - asked.at < TWICE and Print() == asked.before then
    return                              -- names of sellers for the page before this one come with the same event
  end

  local waited = now - asked.heard

  for index = 1, waited < ITEMS and shown or 0 do
    local row, missing = ReadRow("list", index)

    if not row or missing and waited < NAMES and not asked.job.slow then
      return
    end
  end

  Take()
end

-- Another addon scans everything. That works once in 15 minutes, so this panel reads along, and asks for nothing until it's over.
local function Watch()
  local shown, now = GetNumAuctionItems("list"), GetTime()

  if guest.read then
    if shown <= PAGE or now - guest.read > 12 then
      guest = nil                       -- the other addon is through with it
    end
  elseif shown > PAGE and Print() ~= guest.before then
    guest.read = now
    ReadWhole({ guest = true, name = "", first = guest.at, onDone = TP.SaveWhole })
  else
    if Print() ~= guest.before then
      guest.small = guest.small or now  -- the server only gave it one page
    end

    if now - (guest.small or now) > 1.5 or now - guest.at > WHOLE then
      guest = nil
    end
  end
end

-- Whose turn it is. A scan of everything goes first when it's a matter of seconds, and last when it takes minutes.
local function Turn()
  return quick or hot or not held and (scan and scan.whole and allowed and scan or line[1] or scan) or nil
end

local function Pump()
  pump = nil

  if not open then
    return
  end

  CanAsk()

  if guest then
    Watch()
  end

  local job = Turn()

  if reading or guest then
    job = nil                           -- anything else would take the list away
  elseif asked and asked.whole and not foreign then
    if GetTime() - asked.at < WHOLE then
      Look()
    else
      asked.job.whole, asked, TP.realm.trying = false, nil, nil
    end

    job = nil
  elseif asked and asked.job ~= job then
    asked = nil                         -- the one that somebody waits for goes first
  elseif asked and foreign then
    asked = nil                         -- another addon has asked for something, so that page is not ours
  elseif asked and not asked.heard and GetTime() - asked.at > ANSWER then
    asked = nil
    job.tries = job.tries + 1

    if job.tries >= TRIES then
      Finish(job, "The auction house doesn't answer. Close it and open it again.")
    end
  else
    Look()
  end

  job = job and Turn()

  if job and not asked and not reading and CanAsk() then
    Send(job)
  end

  if not pump and (quick or hot or line[1] or scan or asked or reading or guest) then
    pump = TP.After(TICK, Pump)
  end
end

local function Start()
  if not pump then
    pump = TP.After(0, Pump)
  end
end

-- job: { name, page, only, most, slow, hot, all, whole, onPage(job, rows), onDone(job, why) }. only: just that one page. slow: it has time,
-- others may go first. hot: for the window in which something gets bought. all: the scan of everything. whole: in one single answer, if the game
-- allows that.
function TP.Search(job)
  if not open then
    return false, "Open the auction house first."
  end

  local before = job.hot and hot or not job.all and not job.slow and not job.hot and quick or nil

  job.page, job.tries, job.running, job.name = job.page or 0, 0, true, Short(job.name)

  if job.all then
    scan = job
  elseif job.slow then
    line[#line + 1] = job
  elseif job.hot then
    hot = job
  else
    quick = job
  end

  if before then
    Finish(before, "Stopped.")
  end

  Start()
  TP.Changed()

  return true
end

TP.On("AUCTION_ITEM_LIST_UPDATE", function()
  if asked and not foreign and not reading then
    asked.heard = asked.heard or GetTime()

    -- a big list comes with thousands of these, so that one is looked at with the clock
    if not asked.whole then
      Look()
    end

    Start()
  end
end)

TP.On("AUCTION_HOUSE_SHOW", function()
  open, used, guest = true, true, nil
  Start()
  TP.Changed()
end)

TP.On("AUCTION_HOUSE_CLOSED", function()
  if not open then
    return
  end

  local jobs = { quick or nil }

  jobs[#jobs + 1] = hot
  jobs[#jobs + 1] = scan

  for _, job in ipairs(line) do
    jobs[#jobs + 1] = job
  end

  open, held = false, false
  asked, reading, guest, TP.realm.trying = nil, nil, nil, nil
  Quiet(false)

  for _, job in ipairs(jobs) do
    Finish(job, "You have closed the auction house.")
  end
end)

hooksecurefunc("QueryAuctionItems", function(_, _, _, _, _, _, _, _, _, whole)
  if sending then
    return
  end

  foreign, used = true, true
  Quiet(false)

  if whole then
    guest = { at = GetTime(), before = Print() }
    Start()
  end
end)

-- the same for a page. An affix of rank V has a price of its own, but a search for a thing only sees some of them. affixes: this one was for
-- them.
local function Best(best, rows, affixes)
  for _, row in ipairs(rows) do
    if row.buyout > 0 then
      Note(best, row.key, row.unit, row.chance and row.link)

      if row.affix and affixes then
        Note(best, row.affix, row.unit)
      end
    end
  end
end

local function SaveBest(best)
  for key, one in pairs(best) do
    TP.SavePrice(key, one[1], one[2], false, one[3])
  end
end

local function Cheapest(a, b)
  if a.unit ~= b.unit then
    return a.unit < b.unit
  end

  return a.count < b.count
end

-- the names of the things that had this V on them when somebody has last looked
local function Carriers(affix)
  local names, seen = {}, {}

  for key in pairs(TP.realm.prices) do
    local price = key ~= affix and TP.AffixKey(key) == affix and TP.Price(key)
    local name = price and price.count > 0 and GetItemInfo(TP.Id(key))

    if name and not seen[name] then
      seen[name] = true
      names[#names + 1] = name
    end
  end

  table.sort(names)

  return names
end

-- All auctions of one item (key), of everything with one affix ("V44"), or of everything with a name. done(rows, why): only those with a
-- buyout, the cheapest first. slow: nobody waits for it. hurry: it's about to be bought.
--
-- The auction house looks for the words in the whole name, so "Stalwart V" finds everything with that ending. Should a server only look at the
-- names without their endings, then the things that had this V on them at the last scan are looked up one by one. realm.endings remembers which
-- of the two it is: nil as long as nobody knows.
function TP.FindAuctions(name, key, done, progress, slow, hurry)
  local all, best, holes = {}, {}, false
  local affix = key and TP.AffixKey(key) == key
  local texts, at = affix and TP.realm.endings == false and Carriers(key) or { name }, 1

  texts[1] = texts[1] or name

  local function End(why)
    if not why then
      -- other affixes on the same pages say nothing about their prices
      for other in pairs(affix and best or {}) do
        if other ~= key and TP.AffixKey(other) == other then
          best[other] = nil
        end
      end

      SaveBest(best)

      if key and not best[key] and not holes then
        TP.SavePrice(key, nil, 0)
      end
    end

    table.sort(all, Cheapest)
    done(all, why)
  end

  local function One()
    return TP.Search({
      name = texts[at],
      most = 20,
      slow = slow,
      hot = hurry,
      onPage = function(job, rows)
        Best(best, rows, affix)

        for _, row in ipairs(rows) do
          if row.buyout > 0 and (not key or row.key == key or row.affix == key) then
            all[#all + 1] = row
          end
        end

        if progress then
          progress(job.page + 1, job.pages)
        end
      end,
      onDone = function(job, why)
        holes = holes or job.holes or job.page + 1 < (job.pages or 1)

        if why then
          return End(why)
        elseif affix and TP.realm.endings == nil and #all > 0 then
          TP.realm.endings = at == 1
        elseif affix and TP.realm.endings == nil and at == 1 then
          for _, text in ipairs(Carriers(key)) do
            texts[#texts + 1] = text
          end
        end

        at = at + 1

        if texts[at] then
          One()
        else
          End()
        end
      end,
    })
  end

  return One()
end

-- the start that the names of all Echo tomes share, in the language of the game
local function Tomes()
  for _, tome in ipairs(TP.Tomes()) do
    local start = string.match(GetItemInfo(tome.item) or "", "^(.-)%s*:")

    if start and start ~= "" then
      return start
    end
  end

  return "Tome of Echo"
end

-- every tome that wasn't there is one that nobody sells
local function NoTomes(best)
  for _, tome in ipairs(TP.Tomes()) do
    if not best[tostring(tome.item)] then
      TP.SavePrice(tostring(tome.item), nil, 0)
    end
  end
end

local tomeJob

-- Looks for all Echo tomes: together with everything else if the game allows that right now, or with a search of its own. Both take some
-- seconds. after(why): it's over. Returns whether it has started, or why not.
function TP.CheckTomes(after, alone)
  if TP.ScanBusy() then
    return false, "I'm already at it."
  elseif TP.CanScanWhole() and (TP.opt.scan or not alone) then
    return TP.ScanAll(after)
  end

  local best = {}

  tomeJob = {
    name = Tomes(),
    slow = true,
    onPage = function(_, rows) Best(best, rows) end,
    onDone = function(job, why)
      tomeJob = nil

      if not why then
        SaveBest(best)

        if not job.holes then
          NoTomes(best)
        end

        TP.realm.tomesAt = time()
      end

      after(why)
    end,
  }

  return TP.Search(tomeJob)
end

-- The scan of everything that's for sale. The game allows it once in 15 minutes to get the whole auction house in one answer, which takes some
-- seconds. In between, or when the server doesn't like it, it goes page by page in the background and lets every other search go first.

local saving = false                    -- the prices of a scan are being written down

-- when a scan has seen everything the last time, without anything missing
function TP.ScannedAt()
  return TP.realm.scan and TP.realm.scan.full or nil
end

-- would a scan be a matter of seconds right now?
function TP.CanScanWhole()
  CanAsk()

  return open and allowed and not guest
end

-- how many seconds until the next quick one, or nil when that isn't known
local function NextWhole()
  local at = TP.realm.scan and TP.realm.scan.whole

  return at and time() - at < AGAIN and AGAIN - (time() - at) or nil
end

-- for the button's tooltip: when the next one works
function TP.ScanAgain()
  local after = not TP.CanScanWhole() and NextWhole()

  return after and format("\n\nThe next one works in %s. Until then a click on a thing shows what it costs right now, and so does a search.",
    TP.UI.Time(after)) or ""
end

-- The client gets rid of the long list when it shows another one. Not while it waits for a click, see Basket.lua.
function TP.DropWhole()
  if open and not Turn() and not guest and not reading and not TP.Basket.Holds() and (GetNumAuctionItems("list")) > PAGE then
    TP.Search({ name = "xxxx", only = true, slow = true })
  end
end

-- what a scan has found: job.best has the lowest price and the number of auctions of each item
function TP.SaveWhole(job, why)
  local best, keys, rest = job.best or {}, {}, {}
  local took = GetTime() - (job.first or GetTime())

  for key in pairs(best) do
    keys[#keys + 1] = key
  end

  if #keys == 0 then
    if why and not job.guest and not job.after then
      TP.Say("The scan didn't work: %s", why)
    end

    return job.after and job.after(why)
  end

  saving = true

  local function Done()
    local full = not why and not job.holes and time() or nil

    if full then
      NoTomes(best)
      TP.realm.tomesAt = full
    end

    saving = false

    -- whole: when the last quick one was, full: when one has seen everything
    TP.realm.scan = { when = time(), auctions = job.count, items = #keys, full = full or TP.ScannedAt(),
      whole = (job.whole or job.guest) and time() or TP.realm.scan and TP.realm.scan.whole or nil }
    TP.Turn()

    if job.whole or job.guest then
      TP.DropWhole()
    end

    if job.after then
      job.after(why)
    end

    if job.guest then
      return
    elseif why then
      TP.Say("The scan isn't complete: %s Prices for %s are up to date.", why, TP.Plural(#keys, "item"))
    else
      TP.Say("Scan done: %s in %s. Prices for %s are up to date.%s", TP.Plural(job.count, "auction"), took < 90
        and TP.Plural(max(1, floor(took + 0.5)), "second") or TP.Plural(floor(took / 60 + 0.5), "minute"), TP.Plural(#keys, "item"),
        job.holes and " Some of it didn't arrive." or "")
    end
  end

  TP.Spread(keys, function(key) TP.SavePrice(key, best[key][1], best[key][2], true, best[key][3]) end, function()
    -- what wasn't there isn't for sale any more
    for key in pairs((why or job.holes) and {} or TP.realm.prices) do
      if not best[key] then
        rest[#rest + 1] = key
      end
    end

    TP.Spread(rest, function(key)
      local price = TP.Price(key)

      if price and price.count > 0 then
        TP.SavePrice(key, nil, 0, true)
      end
    end, Done)
  end)
end

-- everything at once, or page by page. after(why): it's over
function TP.ScanAll(after)
  if TP.ScanBusy() then
    return false, "I'm already at it."
  end

  local best = {}

  return TP.Search({
    name = "", all = true, whole = true, count = 0, best = best, after = after,
    onPage = function(job, rows)
      Best(best, rows, true)
      job.count = job.count + #rows
    end,
    onDone = TP.SaveWhole,
  })
end

-- a scan that's going on: the one of everything, or the one for tomes. true while its prices are being written down
function TP.ScanBusy()
  return reading or scan or tomeJob or saving
end

-- is it only a matter of seconds until everything has a price?
function TP.ScanSoon()
  return saving or (reading or scan and scan.whole) and true or false
end

-- A quick scan without a click: only if you want that, and only where one has worked before. Returns whether there is one now.
function TP.AutoScan()
  local last = TP.realm.scan

  return TP.ScanSoon() or TP.opt.scan and last and last.whole and TP.CanScanWhole() and time() - (TP.ScannedAt() or 0) > AGAIN
    and TP.ScanAll(function() end) or false
end

-- What stands on the button for a scan, and whether it can be pressed. tomes: it's enough to look at all tomes.
function TP.ScanButton(tomes)
  local job, after, now = TP.ScanBusy(), NextWhole(), TP.CanScanWhole()

  if job == true then
    return "Sorting...", false
  elseif job and job == reading then
    return format("Reading %d%%", (job.part or 0) * 100), false
  elseif job and job.pages and job.page > 1 then
    local left = (GetTime() - job.first) / job.page * (job.pages - job.page)

    return format("%s left", TP.UI.Time(left)), false
  elseif job then
    return "Scanning...", false
  elseif not open then
    -- a button is only there for what works here: without the Toolbelt it waits for an auctioneer
    return TP.Owns("auction") and "Auction house" or "Scan all", TP.Owns("auction") or false
  elseif not tomes and after and not now then
    return "Scanned " .. TP.Ago(TP.realm.scan.whole), false
  end

  return "Scan all", true
end

-- Buying. The game takes a purchase only in the very moment of a click, and the auction has to be on the page that the client shows right then.
-- So the page has to be there before somebody clicks: TP.Prepare gets it, and TP.BuyNow is what the click does. Purchase.lua has the window.

local function Same(row, other)
  return other and other.name == row.name and other.key == row.key and other.count == row.count and other.buyout == row.buyout and not other.mine
end

-- where an auction is on the page that the client shows, or nil
local function Place(row)
  if not open or used or reading then
    return nil
  end

  local shown = min(PAGE, (GetNumAuctionItems("list")))

  if row.index and row.index <= shown and Same(row, (ReadRow("list", row.index))) then
    return row.index
  end

  for index = 1, shown do
    if Same(row, (ReadRow("list", index))) then
      return index
    end
  end
end

function TP.OnPage(row)
  return Place(row) ~= nil
end

local bidding = false                   -- waiting to hear about one
local blocked = false                   -- the game didn't let it through

TP.On("ADDON_ACTION_BLOCKED", function(addon) blocked = blocked or addon == ADDON end)
TP.On("ADDON_ACTION_FORBIDDEN", function(addon) blocked = blocked or addon == ADDON end)

function TP.Bidding()
  return bidding
end

-- Buys an auction. Only straight from a click! done(ok, why, late), see TP.Wait. Returns false when the page isn't there any more.
function TP.BuyNow(row, done)
  local index = not bidding and GetMoney() >= row.buyout and Place(row)

  if not index then
    return false
  end

  local since, before = TP.Mark(), GetMoney()

  bidding, blocked = true, false
  PlaceAuctionBid("list", index, row.buyout)
  used = true                           -- what has just been bought may still stand there

  if asked then
    asked.used = true
  end

  TP.Wait(6, function()
    if TP.Heard(ERR_AUCTION_BID_PLACED, since) or GetMoney() <= before - row.buyout then
      return true
    elseif blocked then
      return false, "The game didn't let me buy it. Try it once more."
    end

    local problem = TP.Problem(since, "ERR_NOT_ENOUGH_MONEY", "ERR_AUCTION_HIGHER_BID", "ERR_AUCTION_BID_OWN",
      "ERR_AUCTION_DATABASE_ERROR", "ERR_ITEM_NOT_FOUND", "ERR_AUCTION_MIN_BID", "ERR_RESTRICTED_ACCOUNT")

    if problem then
      return false, problem
    end
  end, function(ok, why, late)
    bidding = false

    if ok then
      TP.realm.spent = (TP.realm.spent or 0) + row.buyout
      TP.Expect(row.name, row.count)
    end

    done(ok, why, late)
  end)

  return true
end

-- While several purchases are on their way: what the server has said to them, one after the other. true: it's yours.
local answers
local REFUSED = {}

for _, name in ipairs({ "ERR_NOT_ENOUGH_MONEY", "ERR_AUCTION_HIGHER_BID", "ERR_AUCTION_BID_OWN", "ERR_AUCTION_DATABASE_ERROR", "ERR_ITEM_NOT_FOUND", "ERR_AUCTION_MIN_BID", "ERR_RESTRICTED_ACCOUNT" }) do
  REFUSED[_G[name] or name] = true
end

local function Answer(text)
  if answers and (text == ERR_AUCTION_BID_PLACED or REFUSED[text or ""]) then
    answers[#answers + 1] = text == ERR_AUCTION_BID_PLACED
  end
end

TP.On("CHAT_MSG_SYSTEM", Answer)
TP.On("UI_ERROR_MESSAGE", Answer)

-- Buys several auctions in the moment of one click, all of them from the list that the client shows right now. Only straight from a click! rows: from a search or a scan, each with its place on that
-- list. done(bought, lost, late): two lists of rows, and whether the server has kept quiet about some of them. Returns how many it has asked for.
function TP.BuyMany(rows, done)
  if not open or bidding or reading then
    return 0
  end

  local shown, list, taken = (GetNumAuctionItems("list")), {}, {}
  local money, before = GetMoney(), GetMoney()

  -- one that has gone up a few places on a page is still the same one
  local function Find(row)
    local own = row.index or 0

    if own > 0 and own <= shown and not taken[own] and Same(row, (ReadRow("list", own))) then
      return own
    end

    for index = 1, shown <= PAGE and shown or 0 do
      if not taken[index] and Same(row, (ReadRow("list", index))) then
        return index
      end
    end
  end

  for _, row in ipairs(rows) do
    local index = row.buyout <= money and Find(row)

    if index then
      taken[index], money = true, money - row.buyout
      list[#list + 1] = { row = row, index = index }
    end
  end

  if #list == 0 then
    return 0
  end

  -- from the end of the list to its start, so that nothing moves up in between
  table.sort(list, function(a, b) return a.index > b.index end)
  answers, bidding, blocked, used = {}, true, false, true

  if asked then
    asked.used = true
  end

  for _, one in ipairs(list) do
    PlaceAuctionBid("list", one.index, one.row.buyout)
  end

  local sum, mine, seen, quiet = before - money, answers, 0, GetTime()

  TP.Wait(30, function()
    if #mine > seen then
      seen, quiet = #mine, GetTime()
    end

    -- all of them have an answer, all of the gold is gone, or nothing more comes
    return (#mine >= #list or GetMoney() <= before - sum or GetTime() - quiet > (blocked and 1.5 or 6)) and true or nil
  end, function()
    local bought, lost, late = {}, {}, false
    local all = GetMoney() <= before - sum

    answers, bidding = nil, false

    for at, one in ipairs(list) do
      if all or mine[at] then
        bought[#bought + 1] = one.row
        TP.realm.spent = (TP.realm.spent or 0) + one.row.buyout
        TP.Expect(one.row.name, one.row.count)
      elseif mine[at] == false then
        lost[#lost + 1] = one.row
      elseif blocked then
        TP.realm.single = true          -- this game only lets one of them through for each click
      else
        late = true
      end
    end

    done(bought, lost, late)
  end)

  return #list
end

-- Gets the page with an auction. row: from a search. fresh: ask the server, even if it seems to be there. done(ok, why, gone)
function TP.Prepare(row, fresh, done)
  if not open then
    return done(false, "Open the auction house first.")
  elseif not fresh and Place(row) then
    return done(true)
  end

  -- First the page where it was, and the one before, because they move up when something is sold. Then all pages with its name. The ending
  -- isn't part of that, see TP.FindAuctions.
  local name, places, tried = TP.BareName(row.key, row.name), {}, {}

  local function Add(text, page)
    local place = string.lower(text) .. "/" .. page

    if page >= 0 and not tried[place] then
      tried[place] = true
      places[#places + 1] = { text, page }
    end
  end

  if row.asked then
    Add(row.asked, row.page)
    Add(row.asked, row.page - 1)
  end

  Add(name, 0)

  local function Try(number)
    local place, found = places[number], nil

    if not place then
      return done(false, "Somebody else was faster, it's gone.", true)
    end

    TP.Search({
      name = place[1],
      page = place[2],
      only = true,
      hot = true,
      onPage = function(job, rows)
        for page = 0, (place[1] == name and min(job.pages, 40) or 0) - 1 do
          Add(name, page)
        end

        for _, other in ipairs(rows) do
          if not found and Same(row, other) then
            found = other
          end
        end
      end,
      onDone = function(job, why)
        if why then
          done(false, why)
        elseif found then
          row.index, row.page, row.asked, row.owner = found.index, job.page, job.name, row.owner or found.owner
          done(true)
        else
          Try(number + 1)
        end
      end,
    })
  end

  Try(1)
end

-- Selling

-- takes back what lies in the auction house's sell slot
function TP.EmptySlot()
  if CursorHasItem() then
    ClearCursor()
  end

  if GetAuctionSellItemInfo() then
    ClickAuctionSellItemButton()
    ClearCursor()
  end
end

-- how many of an item there are in the bags that can be sold at the auction house
function TP.CountItem(key)
  local count = 0

  TP.EachItem(function(_, _, link, have)
    if TP.Key(link) == key then
      count = count + have
    end
  end)

  return count
end

-- The deposit. The game tells the one for what lies in the sell slot. From that comes what part of a vendor's price it is, and with it
-- the deposit for everything else.
local TIMES = { 1, 2, 4 }

local function LearnDeposit(key)
  local _, _, count = GetAuctionSellItemInfo()
  local vendor = TP.Vendor(TP.Link(key)) * (count or 0)
  local deposit = vendor >= 1000 and CalculateAuctionDeposit(1) or 0

  if deposit > 0 then
    TP.realm.deposit = floor(deposit / vendor * 100 + 0.5) / 100
  end
end

-- for a number of pieces that a vendor pays this much for each
function TP.DepositFor(vendor, hours, pieces)
  return floor(vendor * (pieces or 1) * (TP.realm.deposit or 0.75) * TIMES[hours or TP.opt.hours])
end

-- Puts one of an item into the sell slot. The game then knows its deposit. Returns true, or false and why not.
function TP.FillSlot(key)
  local bag, slot

  if AuctionFrameAuctions and not AuctionFrameAuctions.duration then
    AuctionFrameAuctions.duration = TP.opt.hours  -- the game's own window needs one, and has none until somebody has seen it
  end

  TP.EmptySlot()
  TP.EachItem(function(b, s, link, _, locked)
    if not bag and not locked and TP.Key(link) == key and not TP.Look(b, s).bound then
      bag, slot = b, s
    end
  end)

  if not bag then
    return false, "It isn't in your bags any more."
  end

  PickupContainerItem(bag, slot)

  if not CursorHasItem() then
    return false, "The game doesn't let go of it. Try again in a moment."
  end

  ClickAuctionSellItemButton()

  if CursorHasItem() then
    ClearCursor()
    return false, "The auction house doesn't take it."
  end

  LearnDeposit(key)

  return true
end

local posting

-- what: { key, stack, stacks, unit, hours }. done(stacks that are up, why it isn't all of them)
TP.WANTS_CLICK = "The game didn't let me post it. Try it on the page Sell."

function TP.Post(what, done)
  if not open then
    return done(0, "Open the auction house first.")
  elseif posting then
    return done(0, "One moment, the last one isn't up yet.")
  end

  local price = floor(what.unit * what.stack + 0.5)

  if price < 1 then
    return done(0, "It needs a price.")
  elseif price > 2000000000 then
    return done(0, "That's more than the auction house allows.")
  end

  local ok, problem = TP.FillSlot(what.key)

  if not ok then
    return done(0, problem)
  end

  local since, before, up, failure = TP.Mark(), TP.CountItem(what.key), 0, nil

  posting = {
    progress = function(count) up, since = count, TP.Mark() end,
    fail = function() failure = "The auction house stopped before all of them were up." end,
  }

  blocked = false

  -- bid and buyout are the same, so nobody gets it for less
  StartAuction(price, price, what.hours, what.stack, what.stacks)

  TP.Wait(10 + 3 * what.stacks, function()
    if up >= what.stacks then
      return true
    end

    local problem = TP.Problem(since, "ERR_NOT_ENOUGH_MONEY", "ERR_AUCTION_DATABASE_ERROR", "ERR_AUCTION_BAG",
      "ERR_AUCTION_BOUND_ITEM", "ERR_AUCTION_CONJURED_ITEM", "ERR_AUCTION_LIMITED_DURATION_ITEM", "ERR_AUCTION_QUEST_ITEM",
      "ERR_AUCTION_LOOT_ITEM", "ERR_AUCTION_WRAPPED_ITEM", "ERR_AUCTION_USED_CHARGES", "ERR_AUCTION_REPAIR_ITEM",
      "ERR_AUCTION_ENOUGH_ITEMS")

    if problem or failure then
      return false, problem or failure
    elseif blocked then
      return false, TP.WANTS_CLICK
    end

    -- a single one has no progress of its own, but it leaves the bags
    if what.stacks == 1 and (TP.Heard(ERR_AUCTION_STARTED, since) or TP.CountItem(what.key) <= before - what.stack) then
      up = 1
      return true
    elseif what.stacks > 1 then
      up = max(up, floor((before - TP.CountItem(what.key)) / what.stack))
    end
  end, function(fine, why)
    posting = nil

    if not fine then
      TP.EmptySlot()
    end

    done(up, not fine and why or nil)
    TP.Changed()
  end)
end

function TP.Posting()
  return posting ~= nil
end

TP.On("AUCTION_MULTISELL_UPDATE", function(count)
  if posting then
    posting.progress(tonumber(count) or 0)
    TP.Changed()
  end
end)

TP.On("AUCTION_MULTISELL_FAILURE", function()
  if posting then
    posting.fail()
  end
end)

-- Your own auctions

local own = {}
local ownAt

function TP.AskOwn()
  if open then
    GetOwnerAuctionItems(0)
  end
end

-- the list, and when it came
function TP.Own()
  return own, ownAt
end

TP.On("AUCTION_OWNED_LIST_UPDATE", function()
  own, ownAt = {}, GetTime()

  for index = 1, (GetNumAuctionItems("owner")) do
    local row = ReadRow("owner", index)

    if row then
      own[#own + 1] = row
    end
  end

  TP.Changed()
end)

-- Takes an auction back. It comes by mail, and the deposit is lost. done(ok, why)
function TP.TakeBack(row, done)
  local index

  if not open then
    return done(false, "Open the auction house first.")
  end

  for at = 1, (GetNumAuctionItems("owner")) do
    local other = ReadRow("owner", at)

    if other and other.key == row.key and other.count == row.count and other.buyout == row.buyout and not other.sold then
      index = at
      break
    end
  end

  if not index then
    return done(false, "It isn't there any more.")
  end

  local since, before = TP.Mark(), GetNumAuctionItems("owner")

  CancelAuction(index)
  TP.Wait(6, function()
    if TP.Heard(ERR_AUCTION_REMOVED, since) or GetNumAuctionItems("owner") < before then
      return true
    elseif TP.Heard(ERR_AUCTION_DATABASE_ERROR, since) then
      return false, ERR_AUCTION_DATABASE_ERROR
    end
  end, function(ok, why)
    TP.AskOwn()
    done(ok, why)
  end)
end

-- Takes back all of your auctions that fit, a few at a time, because each one is a question to the server. fits(row) says which ones, step(gone, all) comes after each few, and done(gone, all, why) at the
-- end. Returns a function that stops it.
local FEW = 10

function TP.TakeAllBack(fits, step, done)
  local gone, all, stopped = 0, nil, false

  local function Next()
    local list = {}

    for at = 1, open and GetNumAuctionItems("owner") or 0 do
      local row = ReadRow("owner", at)

      if row and not row.sold and fits(row) then
        list[#list + 1] = at
      end
    end

    all = all or #list

    if not open or stopped or not list[1] then
      TP.AskOwn()

      return done(gone, all, not open and "The auction house is closed." or nil)
    end

    local since, before, began = TP.Mark(), GetNumAuctionItems("owner"), GetTime()
    local few, asked = min(FEW, #list), false

    -- from the last one to the first, because what's behind one that's gone moves up
    for index = #list, #list - few + 1, -1 do
      CancelAuction(list[index])
    end

    TP.Wait(8, function()
      if not open or GetNumAuctionItems("owner") <= before - few then
        return true
      elseif TP.Problem(since, "ERR_AUCTION_DATABASE_ERROR", "ERR_NOT_ENOUGH_MONEY") then
        return false, TP.Problem(since, "ERR_AUCTION_DATABASE_ERROR", "ERR_NOT_ENOUGH_MONEY")
      elseif not asked and GetTime() - began > 2 then
        -- a list that doesn't get shorter by itself
        asked = true
        TP.AskOwn()
      end
    end, function(ok, why)
      gone = gone + max(0, min(few, before - GetNumAuctionItems("owner")))
      step(gone, all)

      if not ok then
        TP.AskOwn()

        return done(gone, all, why)
      end

      TP.After(0.1, Next)
    end)
  end

  Next()

  return function() stopped = true end
end

-- how long an auction still runs, the game only knows four steps
TP.LEFT = { "under 30 min", "under 2 hours", "under 12 hours", "over 12 hours" }

TP.OnStart(function()
  if TP.realm.trying then
    TP.realm.trying, TP.opt.scan = nil, false
    TP.Say("Your game closed during the last scan of everything, so I don't start one by myself any more. You can turn that on again on the "
      .. "page Settings.")
  end
end)
