-- Messages from Moophisto to everybody who plays with this addon. He writes one in the game and puts his seal under it, see Seal.lua. It goes through the hidden channel that all of his addons
-- are in, see Herd.lua, and whoever comes online later gets it from one of the others, so he doesn't have to be there. Nobody else can send one, because the seal wouldn't fit.
--
-- A message must never get in the way of anything. So all that comes up is a small note, never during a fight, and when nobody clicks it, it goes away again and leaves a small cowbell on the bar
-- with the modules. The settings have a tick for all of it. This file knows the messages, ViewBell.lua shows them.
--
-- In the channel:
--   bell;529300;1.5;<letters>;?      the first of five pieces of the message with this number
--   hi;...;b529300.529100;?          behind the greeting: those that this player has already
-- What's in a message: format, kind ("m", "x": takes another one back, "g": cowpies for everybody, their number is the title, "o": who's off the leaderboard of the Cowsino, or "c": a contest there), number, until when, for whom, title, text and address, and then the 128 bytes of the seal.

local _, BN = ...

local Seal = BN.Seal
local floor, max, random = math.floor, math.max, math.random
local concat, find, format, gmatch, gsub, match, sub = table.concat, string.find, string.format, string.gmatch, string.gsub, string.match, string.sub

local START = 1767225600                -- 2026 began then. The number of a message is how many minutes later it was written.
local BETWEEN = "\1"
local SEAL = 128
local ROOM = 220                        -- letters of it in one line
local PIECES = 14                       -- longer than that no message is
local ALIVE = 4                         -- so many at once travel around
local KEEP, OLD = 10, 60 * 86400        -- so many can be read again, and for how long
local FIRST, WHILE = 3, 10              -- somebody who doesn't have it gets it after so many seconds, and as many more by chance, the more players there are
local STALE = 150                       -- seconds until a line of it isn't worth saying any more
local WRONG = 3                         -- whoever has said so many false ones isn't listened to any more

local Bell = {}

BN.Bell = Bell
Bell.TITLE, Bell.TEXT, Bell.LINK = 42, 900, 120    -- the most letters of each

local parts = {}                        -- who says it and its number -> { count, pieces }
local need = {}                         -- number -> { at = when it's your turn to say it, since = when somebody said that he doesn't have it }
local saidAt = {}                       -- number -> when all of it was said the last time
local jobs = {}                         -- number -> the message that you're saying: { number, at, off = somebody else does }
local wrong = {}                        -- name -> how many false ones
local holders = {}                      -- number -> name -> true: who has it
local news = {}                         -- run(one): who wants to know when there's a new one

-- BN.db.bells[number] = { raw = the letters of it, came = when, read = when, shown = how often the note was there, own = you've written it }, for all characters
local function Store()
  return BN.Under(BN.db, "bells")
end

local function Split(text)
  local list, at = {}, 1

  while true do
    local to = find(text, BETWEEN, at, true)

    list[#list + 1] = sub(text, at, to and to - 1 or nil)

    if not to then
      return list
    end

    at = to + 1
  end
end

-- what a message says, or nil when it isn't one. Whether it's really his is another question, see Take.
local read = {}

local function Read(raw)
  if type(raw) == "string" and read[raw] == nil then
    local bytes = Seal.Unpack(raw) or ""
    local list = #bytes > SEAL and Split(sub(bytes, 1, -SEAL - 1)) or {}
    local number, till = tonumber(list[3]), tonumber(list[4])

    read[raw] = number and till and { raw = raw, form = list[1], kind = list[2], number = number, till = till, aim = list[5] or "", title = list[6] or "", text = list[7] or "", link = list[8] or "" }
      or false
  end

  return read[raw] or nil
end

-- is one version lower than another?
local function Lower(version, than)
  local one, other = { match(version, "^(%d+)%.?(%d*)%.?(%d*)") }, { match(than, "^(%d+)%.?(%d*)%.?(%d*)") }

  for index = 1, 3 do
    local a, b = tonumber(one[index]) or 0, tonumber(other[index]) or 0

    if a ~= b then
      return a < b
    end
  end

  return false
end

-- has another one taken it back?
local function Gone(number)
  for _, one in pairs(Store()) do
    local bell = type(one) == "table" and Read(one.raw or "")

    if bell and bell.kind == "x" and tonumber(bell.title) == number then
      return true
    end
  end

  return false
end

-- The ones that still travel around, the newest first. The clock of the computer says whether their time is over.
local function Alive()
  local list = {}

  for number, one in pairs(Store()) do
    local bell = type(one) == "table" and Read(one.raw or "")

    if bell and bell.till > time() then
      list[#list + 1] = bell
    end
  end

  table.sort(list, function(a, b) return a.number > b.number end)

  -- the newest ones, and next to them always the newest contest and the newest list of who's off the leaderboard
  local kept, seen = {}, {}

  for _, bell in ipairs(list) do
    if #kept < ALIVE or (bell.kind == "c" or bell.kind == "o") and not seen[bell.kind] then
      kept[#kept + 1] = bell
    end

    seen[bell.kind] = true
  end

  return kept
end

-- The newest contest that's here, or nil. See Riches.lua.
function Bell.Contest()
  local best

  for _, one in pairs(BN.db and Store() or {}) do
    local bell = type(one) == "table" and Read(one.raw or "")

    if bell and bell.kind == "c" and (not best or bell.number > best.number) then
      best = bell
    end
  end

  return best
end

-- The messages for you, the newest first: { number, title, text, link, at, read, own }
function Bell.List()
  local list = {}

  for number, one in pairs(BN.db and Store() or {}) do
    local bell = type(one) == "table" and Read(one.raw or "")

    if bell and bell.form == "1" and bell.kind == "m" and (one.own or bell.aim == "" or one.read or Lower(BN.VERSION, bell.aim)) then
      list[#list + 1] = { number = number, title = bell.title, text = bell.text, link = bell.link, at = START + number * 60, till = bell.till, aim = bell.aim, read = one.read, own = one.own, shown =
        one.shown or 0 }
    end
  end

  table.sort(list, function(a, b) return a.number > b.number end)

  return list
end

-- the ones that you haven't read yet, the newest first
function Bell.New()
  local list = {}

  for _, one in ipairs(BN.opt.bell and Bell.List() or {}) do
    if not one.read and not one.own and one.till > time() then
      list[#list + 1] = one
    end
  end

  return list
end

function Bell.Read(number)
  local one = Store()[number]

  if one and not one.read then
    one.read = time()
    BN.Changed()
  end
end

-- the note was there once more
function Bell.Shown(number)
  local one = Store()[number]

  if one then
    one.shown = (one.shown or 0) + 1
  end
end

function Bell.OnNew(run)
  news[#news + 1] = run
end

-- what's over goes, after a while
local function Tidy()
  local list = {}

  for number, one in pairs(Store()) do
    local bell = type(one) == "table" and Read(one.raw or "")

    if not bell or bell.till < time() and (bell.kind == "x" or time() - bell.till > OLD) then
      Store()[number] = nil
    elseif bell.till < time() then
      list[#list + 1] = number
    end
  end

  table.sort(list, function(a, b) return a > b end)

  for index = KEEP + 1, #list do
    Store()[list[index]] = nil
  end
end

-- Takes one in, whoever has passed it on. Returns the message when it's new here, false when it isn't, and nil when it's none of his.
local function Take(raw, own)
  local bytes = Seal.Unpack(raw) or ""

  if #bytes <= SEAL or not Seal.Check(sub(bytes, 1, -SEAL - 1), sub(bytes, -SEAL)) then
    return nil
  end

  local bell = Read(raw)

  if not bell or bell.till < time() or Store()[bell.number] or Gone(bell.number) then
    return false
  end

  Store()[bell.number] = { raw = raw, came = time(), own = own }

  if bell.kind == "x" then
    Store()[tonumber(bell.title) or 0] = nil
  elseif bell.kind == "g" then
    BN.Safe(BN.Tokens.Gift, bell.number, tonumber(bell.title), bell.text)
  elseif bell.kind == "o" then
    BN.Safe(BN.Riches.Out, bell.number, bell.text)
  elseif bell.kind == "c" then
    BN.Safe(BN.Riches.CupBegins, bell.number, bell.text, bell.link)
  elseif not own then
    for _, run in ipairs(news) do
      BN.Safe(run, bell)
    end
  end

  BN.Changed()

  return bell
end

-- Passing it on

local function Say(bell)
  local job, count = { number = bell.number, at = GetTime() }, math.ceil(#bell.raw / ROOM)

  jobs[bell.number] = job

  for index = 1, count do
    MooHerd:Tell(function()
      if job.off or GetTime() - job.at > STALE then
        return nil
      elseif index == count then
        saidAt[bell.number], jobs[bell.number] = GetTime(), nil
      end

      return format("bell;%d;%d.%d;%s;?", bell.number, index, count, sub(bell.raw, (index - 1) * ROOM + 1, index * ROOM))
    end)
  end
end

local function Heard(rest, sender)
  local number, index, count, piece = match(rest, "^(%d+);(%d+)%.(%d+);([^;]+);")

  number, index, count = tonumber(number), tonumber(index), tonumber(count)

  if not number or index < 1 or index > count or count > PIECES or (wrong[sender] or 0) >= WRONG then
    return
  end

  -- whatever hasn't been said to its end
  if index == 1 then
    for key, one in pairs(parts) do
      parts[key] = GetTime() - one.at < STALE and one or nil
    end
  end

  -- two at once: the one whose name comes first goes on
  local job = jobs[number]

  if job and sender < BN.name then
    job.off, jobs[number] = true, nil
  end

  local key = sender .. ":" .. number
  local one = parts[key]

  if not one or one.count ~= count or index == 1 then
    one = { count = count, pieces = {}, at = GetTime() }
    parts[key] = one
  end

  one.pieces[index] = piece

  for at = 1, count do
    if not one.pieces[at] then
      return
    end
  end

  parts[key] = nil

  local raw = concat(one.pieces)

  if Store()[number] and Store()[number].raw == raw then
    saidAt[number], need[number] = GetTime(), nil
  elseif Take(raw) == nil then
    wrong[sender] = (wrong[sender] or 0) + 1
  else
    saidAt[number], need[number] = GetTime(), nil
  end
end

-- behind your greeting
local function Mine()
  local list = {}

  for index, bell in ipairs(Alive()) do
    list[index] = bell.number
  end

  -- The 0 at the end says that this is all. Versions before 1.5.7 only name the newest four, also when they have more.
  list[#list + 1] = 0

  return "b" .. concat(list, ".")
end

-- Behind the greeting of somebody else. Whoever doesn't say anything there has an older version, and that one can't show messages.
local function Theirs(sender, _, more)
  local list = match(";" .. more, ";b([%d%.]*);")

  if not list then
    return
  end

  local has, now, count = {}, GetTime(), 0

  for number in gmatch(list, "%d+") do
    number = tonumber(number)
    has[number], holders[number] = true, holders[number] or {}
    holders[number][sender] = true
    count = count + 1
  end

  for index, bell in ipairs(Alive()) do
    local number = bell.number

    if not has[number] and (has[0] or count < ALIVE or index <= ALIVE) then
      need[number] = need[number] or { at = now + FIRST + random() * max(WHILE, MooHerd:Live(BN.LETTER) or 1) }
      need[number].since = now
    end
  end
end

-- how many have it, as far as one has heard since the login
function Bell.Holders(number)
  local count = 0

  for _ in pairs(holders[number] or {}) do
    count = count + 1
  end

  return count
end

local function Work()
  local now = GetTime()

  if not MooHerd:Inside() then
    return
  elseif UnitIsAFK("player") then
    need = {}                           -- your lines have to wait now, and others are quicker
    return
  end

  for number, one in pairs(need) do
    if (saidAt[number] or -99) > one.since then
      need[number] = nil
    elseif now >= one.at then
      need[number] = nil

      local kept = Store()[number]
      local bell = kept and Read(kept.raw)

      if bell and bell.till > time() and not jobs[number] then
        Say(bell)
      end
    end
  end

  -- a job whose lines never got their turn, because you've been away
  for number, job in pairs(jobs) do
    if now - job.at > STALE then
      jobs[number] = nil
    end
  end
end

-- Moophisto's side

function Bell.CanRing()
  return BN.db ~= nil and type(BN.db.bellkey) == "string" and Seal.Key(BN.db.bellkey) ~= nil
end

-- Is this his own computer? There's only one character with this name, and everybody who has played here is on that list. It only decides who gets asked for the key. What counts is the key.
function Bell.Home()
  for name in pairs(BN.db and BN.db.characters or {}) do
    if match(name, "^Moophisto%-") then
      return true
    end
  end

  return BN.name == "Moophisto"
end

-- is this Moophisto's account? The key says so, and so does his name.
function Bell.Boss()
  return Bell.CanRing() or Bell.Home()
end

-- Is this his key? It has to make a seal that fits. done(true) when it does.
function Bell.TakeKey(text, done)
  local key = Seal.Key(text)

  if not key then
    return done(false)
  end

  Seal.Make(key, "moo", function(seal)
    if seal then
      BN.db.bellkey = gsub(text, "%s", "")
    end

    done(seal ~= nil)
    BN.Changed()
  end)
end

local function Clean(text, letters)
  return sub(strtrim((gsub(gsub(text or "", "\r", ""), "[%z\1]", ""))), 1, letters)
end

-- One after the other: the number of the second one is known when the first one is there.
local ringing, line = false, {}

local function Ring(kind, till, aim, title, text, link, done)
  if ringing then
    line[#line + 1] = { kind, till, aim, title, text, link, done }
    return
  end

  local key = Seal.Key(BN.db.bellkey)
  local number = max(floor((time() - START) / 60), 1)

  for other in pairs(Store()) do
    number = max(number, other + 1)
  end

  local body = concat({ "1", kind, number, till, aim, title, text, link }, BETWEEN)

  ringing = true
  Seal.Make(key, body, function(seal)
    ringing = false

    if line[1] then
      BN.After(0.1, function()
        if line[1] and not ringing then
          Ring(unpack(table.remove(line, 1), 1, 7))
        end
      end)
    end

    local bell = seal and Take(Seal.Pack(body .. seal), true)

    if bell then
      Say(bell)
    end

    done(bell and true or false)
    BN.Changed()
  end)
end

-- one: { title, text, link, days, aim = "" for everybody, or "1.3.4": only those with a lower version }. done(true) when it's on its way. Returns false and why when it can't be sent.
function Bell.Ring(one, done)
  local title, text, link = Clean(one.title, Bell.TITLE), Clean(one.text, Bell.TEXT), Clean(one.link, Bell.LINK)

  if not Bell.CanRing() then
    return false, "Your key is missing."
  elseif title == "" or text == "" then
    return false, "It needs a title and a text."
  elseif link ~= "" and not find(link, "^https?://") then
    return false, "An address begins with https://."
  end

  Ring("m", time() + (one.days or 7) * 86400, one.aim or "", title, text, link, done)

  return true
end

-- Tokens for everybody, for a week. Whoever has an older version passes it on and doesn't get any.
function Bell.Gift(amount, text, done)
  if Bell.CanRing() then
    Ring("g", time() + 7 * 86400, "", tostring(floor(amount)), Clean(text, 80), "", done or function() end)
  end
end

-- Who's off the leaderboard, for a week. Each of these lists takes the place of the one before, see Riches.lua.
function Bell.Out(marks, done)
  if Bell.CanRing() then
    Ring("o", time() + 7 * 86400, "", "out", marks, "", done)
  end
end

-- A contest in the Cowsino. It travels around until a day after its end, so that everybody has the same list. Versions before 1.5.5 don't know this kind and pass it on. more: what the biggest Moogenerate
-- gets, in the place of a link, because only versions from 1.5.7 on know that.
function Bell.Cup(til, text, done, more)
  if not Bell.CanRing() then
    return false
  end

  Ring("c", til + 86400, "", "contest", text, more or "", done or function() end)

  return true
end

-- Whoever hasn't got it yet doesn't get it any more, and with the others it goes away.
function Bell.Back(number, done)
  local one = Store()[number]
  local bell = one and Read(one.raw)

  if bell and Bell.CanRing() then
    Ring("x", bell.till, "", tostring(number), "", "", done or function() end)
  end
end

-- the ones that you've written and that are still on their way, the newest first
function Bell.Sent()
  local list = {}

  for _, one in ipairs(Bell.List()) do
    if one.own and one.till > time() then
      list[#list + 1] = one
    end
  end

  return list
end

BN.Start(function()
  Tidy()
  MooHerd:Listen("bell", Heard)
  MooHerd:Greet(Mine, Theirs)
  BN.Every(1, Work)
end)
