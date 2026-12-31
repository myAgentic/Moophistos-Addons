-- MooMoney: money while you farm, also during a fight (Moophisto's wish). What you pick up goes where it brings the most: up for sale, into a bank, or to a vendor. For each kind of thing it asks once, in a small bar on
-- the screen: what the auction house would leave you after its fee, and what a vendor pays. With a tick at "Always" it knows for the next time. Whatever has a yes waits for the others, and then all of it goes in one trip:
-- the Toolbelt's auction house, bank and mailbox open for a moment, without a window, and close again. Each of those is a book from Ebonhold's shop. Without it things wait until you're there yourself, and the bar says so.
-- The bar and the page are in PageMoney.lua.

local _, TP = ...

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, sort = string.format, table.sort

local CALM = 2.5                        -- seconds after a yes until the trip begins, so that the next yes goes along
local REST = 60                         -- seconds between two trips that begin by themselves, for each of the places
local LONG = 600                        -- and after so many seconds what's to be stored goes to the bank anyway
local AGAIN = 600                       -- seconds until something is tried again that the auction house didn't take
local SETTLED = 0.4                     -- seconds until the rest of the same loot is in the bags, too
local REFUSALS = 2                      -- so often in a row a place may stay shut during a fight. After that it waits for the end of each one.
local LOOKS = 5                         -- so many things without a price are looked up in one trip
local LINES = 5                         -- so many lines the bar remembers

local Money = {}

TP.MooMoney = Money

-- The books from Ebonhold's shop, and what each of them is good for in here: { its name there, words, picture, with it, without it }
Money.BOOKS = {
  { "auction", "Auction house", "INV_Misc_Coin_02", "What has your yes goes up for sale from wherever you are.", "What has your yes waits until you're at an auctioneer." },
  { "bank", "Bank", "INV_Misc_Bag_10_Blue", "What you want to keep goes into Moo's Piggy Bank or your bank from wherever you are.", "What you want to keep waits until you're at a bank." },
  { "guildBank", "Guild bank", "INV_Misc_Bag_14", "You can also keep things in the bank of your guild.", "Only for those who keep things in the bank of their guild." },
  { "mail", "Mailbox", "INV_Letter_15", "The gold of your sales comes in from wherever you are.", "The gold of your sales waits at a mailbox." },
  { "vendor", "Vendor", "INV_Misc_Bag_07_Green", "What a vendor pays more for is sold from wherever you are.", "What a vendor should get waits for the next one that you talk to." },
}

-- where things to keep can go
Money.STORES = { { "warband", "Moo's Piggy Bank" }, { "bank", "My bank" }, { "guild", "Guild bank" } }

local on = false                        -- it only does something while its bar is on the screen
local session                           -- since you've begun: { at, pocket, mail, up, auctions, stored }
local farmed = {}                       -- key -> how many you've picked up since then, and still have
local last                              -- key -> how many there were at the last look
local open = {}                         -- which windows are open: what comes out of those isn't loot
local yes = {}                          -- key -> "house", "store" or "sell", for this once
local quiet = {}                        -- key -> how many there were when you said "Not now". It asks again when there are twice as many.
local failed = {}                       -- key -> when it may be tried again
local trip                              -- "auction", "bank", "guildBank" or "mail": where it is right now
local went = {}                         -- place -> when the last trip there began
local yesAt = -99                       -- when you've said the last yes
local fights = {}                       -- place -> how often it hasn't opened during a fight
local news = false                      -- there's new mail
local lines = {}                        -- the newest things that have happened, the newest one first
local gold                              -- your gold at the last look
local rows, rowsFor                     -- what's in the bags, for this state of them

local function Rules()
  TP.realm.money = TP.realm.money or {}

  return TP.realm.money
end

local function Note(text, ...)
  table.insert(lines, 1, select("#", ...) > 0 and format(text, ...) or text)
  lines[LINES + 1] = nil
end

-- What happens to a thing each time: "house", "store", "sell", "leave", or nil when it asks. "sell" is a line on the auto-sell list as well, so when somebody takes it off there, it's gone here, too.
function Money.Rule(item)
  local base = TP.realm and TP.AutoBase(item)
  local rule = base and Rules()[base]

  if rule == "sell" and TP.Auto(base) ~= "sell" then
    Rules()[base], rule = nil, nil
  end

  return rule or base and TP.Auto(base) == "sell" and "sell" or nil
end

function Money.SetRule(item, rule)
  local base = TP.AutoBase(item)

  Rules()[base] = rule

  if rule == "sell" then
    TP.SetAuto(base, "sell")
  elseif TP.Auto(base) == "sell" or rule and TP.Auto(base) then
    TP.SetAuto(base, nil)               -- a thing can only go one way
  end

  TP.Turn()
end

-- everything that has a rule of its own: { number, ... }
function Money.Ruled()
  local list = {}

  for base in pairs(Rules()) do
    if Money.Rule(base) then
      list[#list + 1] = base
    end
  end

  return list
end

-- What's in the bags, kind by kind: { key, id, base, link, name, quality, stack, texture, count, loose = not bound to you, places = { { bag, slot, count }, ... }, farmed, goes = how many of them it's about, vendor and
-- price for one, net = what the auction house leaves of that, unknown = nobody knows a price, why = why it stays unless you say otherwise, rule, yes }
function Money.Rows()
  local sign = TP.turn .. ":" .. floor(GetTime() * 2)

  if rows and rowsFor == sign then
    return rows
  end

  local byKey, needed = {}, TP.Needed()

  rows, rowsFor = {}, sign

  TP.EachItem(function(bag, slot, link, count)
    local key = TP.Key(link)
    local row = key and byKey[key]

    if key and not row then
      local name, _, quality, _, _, _, _, stack, _, texture = GetItemInfo(link)
      local id = TP.Id(key)

      row = { key = key, id = id, base = TP.AutoBase(id), link = link, name = name or "?", quality = quality or 1, stack = stack or 1, texture = texture, count = 0, loose = 0, places = {}, vendor = TP.Vendor(link) }
      byKey[key], rows[#rows + 1] = row, row
    end

    if row then
      local look = TP.Look(bag, slot)

      row.count = row.count + count

      if look.quest or look.conjured then
        row.never = true
      elseif not look.bound then
        row.loose = row.loose + count
        row.places[#row.places + 1] = { bag, slot, count }
      end
    end
  end)

  for _, row in ipairs(rows) do
    local price = TP.Fair(row.key)

    row.price, row.net, row.unknown = price, price and TP.Net(price) or 0, price == nil
    row.farmed = min(farmed[row.key] or 0, row.count)
    row.rule, row.yes = Money.Rule(row.base), yes[row.key]
    -- what your contracts and your crafting queue want stays with you, and what was in your bags before, too
    row.goes = max(0, min(TP.opt.moneymine and row.farmed or row.loose, row.loose - (needed[row.id] or 0)))
    row.why = row.never and "never" or TP.GoodFor(row.link) and "shop" or TP.InSet(row.id) and "set" or TP.Kept(row.key) or TP.Learner(row.id) and "learner" or nil
  end

  return rows
end

-- does the auction house leave so much more than a vendor pays that it's worth it?
local function Pays(row)
  return row.price ~= nil and TP.Pays(row.price, row.vendor)
end

-- What it asks about: things that you've picked up, that nobody has to keep, and that bring more at the auction house. The most valuable one first.
function Money.Questions()
  local list = {}

  for _, row in ipairs(on and Money.Rows() or {}) do
    local asked = quiet[row.key]

    if row.farmed > 0 and row.goes > 0 and not row.why and not row.rule and not row.yes and row.quality > 0 and not TP.Auto(row.base) and Pays(row) and row.net * row.goes >= TP.opt.moneyfrom * 10000
      and not (asked and row.goes < 2 * asked) and (failed[row.key] or 0) < GetTime() then
      list[#list + 1] = row
    end
  end

  sort(list, function(a, b)
    if a.net * a.goes ~= b.net * b.goes then
      return a.net * a.goes > b.net * b.goes
    end

    return a.key < b.key
  end)

  return list
end

-- What waits for one of the places: "house", "store" or "sell". ready: only what's worth a trip that nobody has asked for.
function Money.Waiting(what, ready)
  local list, worth = {}, 0

  for _, row in ipairs(on and Money.Rows() or {}) do
    local mine = row.yes == what or not row.yes and row.rule == what and row.why ~= "never" and row.why ~= "shop"

    if mine and row.goes > 0 and (failed[row.key] or 0) < GetTime() and (what ~= "house" or row.yes or row.unknown or Pays(row)) then
      list[#list + 1] = row
      worth = worth + (what == "sell" and row.vendor or row.net) * row.goes
    end
  end

  if ready and list[1] and what == "house" then
    local enough = worth >= TP.opt.moneyfrom * 10000

    for _, row in ipairs(list) do
      enough = enough or row.yes ~= nil or row.goes >= row.stack and row.stack > 1
    end

    return enough and list or {}, worth
  end

  return list, worth
end

-- things that you've picked up and that nobody knows a price of. The next trip to the auction house looks them up.
local function Unknown()
  local list = {}

  for _, row in ipairs(Money.Rows()) do
    if row.unknown and row.farmed > 0 and row.goes > 0 and row.quality > 0 and not row.why and (not row.rule or row.rule == "house") and not TP.Auto(row.base) and (failed[row.key] or 0) < GetTime()
      and TP.CheckedAt(row.key) == 0 then
      list[#list + 1] = row
    end
  end

  return list
end

-- somebody is talking to you, and that would end when something else opens
local TALKS = { "GossipFrame", "QuestFrame", "ClassTrainerFrame", "TaxiFrame" }

-- Is something in the way right now? A window that you've opened yourself, loot, the end of your life. except: that one may be open.
local function Blocked(except)
  for _, name in ipairs(TALKS) do
    local frame = _G[name]

    if frame and frame:IsShown() then
      return true
    end
  end

  if trip or UnitIsDeadOrGhost("player") or (GetNumLootItems() or 0) > 0 or TP.HandsFull() or TP.Posting() or TP.PostingAll() or TP.Mailing() or TP.Storing() or TP.GoldMoves() or TP.Selling() then
    return true
  end

  for what in pairs(open) do
    if what ~= except then
      return true
    end
  end

  return false
end

local function Fighting()
  return UnitAffectingCombat("player") and true or false
end

-- may it go there by itself right now?
local function May(what)
  return not (Fighting() and (not TP.opt.moneyfight or (fights[what] or 0) >= REFUSALS))
end

-- it's back. there: the place has opened
local function Back(what, there, why, fought)
  trip = nil

  if there then
    fights[what] = nil
  elseif fought then
    fights[what] = (fights[what] or 0) + 1

    if fights[what] == REFUSALS then
      why = "That doesn't open during a fight, so it waits for the end of each one."
    end
  end

  if why then
    Note(why)
  end

  last = nil                            -- what has come out of there isn't loot
  Money.Look()
  TP.Turn()
  TP.Changed()
end

-- To the auction house: what waits goes up for sale, and after that it looks up what nobody knows a price of. Returns false and why not.
local function Auction(list)
  local asks, fought = Unknown(), Fighting()
  local before = {}

  for _, row in ipairs(list) do
    before[row.key], row.count = row.count, row.goes
    row.mixed = nil
  end

  local ok, why, wait = TP.HouseTrip(function(back)
    local at = 0

    -- one after the other, a few at most
    local function Ask(...)
      local more = { ... }

      at = at + 1

      local row = at <= LOOKS and asks[at] or nil

      if not row or not TP.AtAuction() then
        return back(true, nil, unpack(more, 1, 3))
      end

      TP.Market(row.key, function()
        if not TP.Fair(row.key) then
          failed[row.key] = GetTime() + AGAIN
        end

        TP.After(0.1, function() Ask(unpack(more, 1, 3)) end)
      end, true)
    end

    if not list[1] then
      return Ask(0, 0, {})
    end

    local fine, problem = TP.PostItems(list, function(up, sum, stay) Ask(up, sum, stay) end, true)

    if not fine then
      back(false, problem)
    end
  end, function(there, problem, up, sum, stay)
    if there then
      local now = {}

      TP.EachItem(function(_, _, link, count)
        local key = TP.Key(link)

        now[key] = (now[key] or 0) + count
      end)

      for _, row in ipairs(list) do
        yes[row.key] = nil

        if (now[row.key] or 0) >= before[row.key] then
          failed[row.key] = GetTime() + AGAIN
        end
      end

      if (up or 0) > 0 then
        session.up, session.auctions = session.up + sum, session.auctions + up
        Note("Up for sale: %s for %s.", TP.Plural(up, "auction"), TP.Coins(sum))
      end

      for _, line in ipairs(stay or {}) do
        Note(line)
      end
    end

    Back("auction", there, problem, fought)
  end)

  if ok then
    trip, went.auction = "auction", GetTime()
  end

  return ok, why, wait
end

-- Into the bank of your guild: with the Toolbelt's one, which opens without a window and closes again, or with one that's open. rows: like those of TP.StoreRows. It takes the first tab with room where your rank may put
-- something. done(ok, why, how many). Returns false and why not, and in how many seconds it can.
local function Room()
  for tab = 1, GetNumGuildBankTabs() or 0 do
    local _, _, sees, may = GetGuildBankTabInfo(tab)

    if sees and may then
      local free = 0

      for slot = 1, 98 do
        free = free + (GetGuildBankItemLink(tab, slot) and 0 or 1)
      end

      if free > 0 then
        return tab, free
      end
    end
  end
end

function TP.GuildTrip(all, done)
  local mine = not TP.AtGuildBank()
  local left, put = {}, 0

  for _, row in ipairs(all) do
    for _, place in ipairs(row.places) do
      left[#left + 1] = { bag = place[1], slot = place[2], count = place[3], link = GetContainerItemLink(place[1], place[2]) }
    end
  end

  local function Finish(ok, why)
    if mine then
      UIParent:RegisterEvent("GUILDBANKFRAME_OPENED")

      if TP.AtGuildBank() then
        CloseGuildBankFrame()
      end
    end

    done(ok, why, put)
  end

  local function One()
    local one = table.remove(left, 1)

    if not one then
      return Finish(true)
    elseif not TP.AtGuildBank() then
      return Finish(false, "The guild bank has closed.")
    elseif GetContainerItemLink(one.bag, one.slot) ~= one.link then
      return One()
    end

    local tab = Room()

    if not tab then
      return Finish(false, "There's no room in the guild bank, or your rank may not put anything there.")
    elseif GetCurrentGuildBankTab() ~= tab then
      SetCurrentGuildBankTab(tab)
    end

    UseContainerItem(one.bag, one.slot)
    TP.Wait(4, function()
      return GetContainerItemLink(one.bag, one.slot) ~= one.link or nil
    end, function(gone)
      if not gone then
        return Finish(false, "The guild bank didn't take it.")
      end

      put = put + one.count
      TP.After(0.3, One)
    end)
  end

  -- the tabs tell what's in them only when somebody asks, and one after the other
  local function Read()
    local tab, last = 0, GetNumGuildBankTabs() or 0

    local function Next()
      tab = tab + 1

      if tab > last then
        return TP.After(0.4, One)
      end

      QueryGuildBankTab(tab)
      TP.After(0.3, Next)
    end

    Next()
  end

  if not mine then
    Read()
    return true
  end

  local ok, why, wait = TP.OpenPart("guildBank", true)

  if not ok then
    return false, why, wait
  end

  UIParent:UnregisterEvent("GUILDBANKFRAME_OPENED")
  TP.Wait(8, function()
    return TP.AtGuildBank() or nil
  end, function(there)
    if there then
      Read()
    else
      Finish(false, "The guild bank didn't open.")
    end
  end)

  return true
end

-- Into a bank. Returns false and why not.
local function Bank(list)
  local place, fought = TP.opt.moneyto, Fighting()
  local all = {}

  for _, row in ipairs(list) do
    local left, places = row.goes, {}

    -- whole stacks, until all of those have gone that it's about
    for _, one in ipairs(row.places) do
      if left > 0 then
        places[#places + 1], left = one, left - one[3]
      end
    end

    all[#all + 1] = { id = row.id, key = row.key, name = row.name, places = places, to = place }
  end

  local what = place == "guild" and "guildBank" or "bank"

  local ok, why, wait = (place == "guild" and TP.GuildTrip or TP.StoreRows)(all, function(there, problem, put)
    if (put or 0) > 0 then
      session.stored = session.stored + put
      Note("Put away: %s.", TP.Plural(put, "thing"))
    end

    for _, row in ipairs(list) do
      yes[row.key] = nil

      if not there then
        failed[row.key] = GetTime() + REST
      end
    end

    Back(what, there or (put or 0) > 0, problem, fought)
  end)

  if ok then
    trip, went[what] = what, GetTime()
  end

  return ok, why, wait
end

-- To the mailbox: the gold of your sales, or everything. Returns false and why not.
local function Mail()
  local fought, before = Fighting(), GetMoney()
  local ok, why, wait = TP.MailTrip(TP.opt.moneygold and { money = true } or nil, function(work, problem)
    local got = GetMoney() - before

    if work then
      news = false
    end

    if got > 0 then
      Note("From your mailbox: %s.", TP.Coins(got))
    end

    Back("mail", work ~= nil, not work and problem or nil, fought)
  end)

  if ok then
    trip, went.mail = "mail", GetTime()
  end

  return ok, why, wait
end

-- What a vendor should get. The Toolbelt's one sells by the number of a thing, so he only gets it when all of them may go. The others wait for one with a window. Returns false and why not.
local function Vendor(list)
  local ids, count = {}, 0

  for _, row in ipairs(list) do
    if row.goes >= row.count then
      ids[#ids + 1], count = row.id, count + row.count
    end
  end

  if TP.AtVendor() then
    local stacks = {}

    for _, row in ipairs(list) do
      local left = row.goes

      for _, one in ipairs(row.places) do
        if one[3] <= left then
          stacks[#stacks + 1], left = { bag = one[1], slot = one[2], link = row.link, count = one[3] }, left - one[3]
        end
      end
    end

    return stacks[1] and TP.SellItems(stacks, function(sold, copper)
      if sold > 0 then
        Note("Vendored for %s.", TP.Coins(copper))
      end

      TP.Turn()
    end)
  elseif not TP.Owns("vendor") then
    return false, "It waits for the next vendor that you talk to."
  elseif not ids[1] then
    return false, "The Toolbelt's vendor would take all of them, also those that you had before. So it waits for one with a window."
  elseif not TP.SellIds(ids) then
    return false, "That didn't work. Try again in a moment."
  end

  went.vendor = GetTime()
  Note("Vendored: %s.", TP.Plural(count, "thing"))

  for _, row in ipairs(list) do
    if row.goes >= row.count then
      yes[row.key] = nil
      failed[row.key] = GetTime() + 5
    end
  end

  return true
end

-- A click on one of the places: goes there now with what waits for it. Returns false and why not.
function Money.Go(what)
  if not on then
    return false, "Begin first."
  elseif what == "auction" then
    local list = Money.Waiting("house")

    if not list[1] and not Unknown()[1] then
      return false, "Nothing waits for the auction house."
    elseif Blocked("AUCTION_HOUSE_SHOW") then
      return false, "One moment, something is in the way right now."
    elseif not TP.AtAuction() and not TP.Owns("auction") then
      return false, "You don't have the book for the auction house. Go to an auctioneer, and click here again."
    end

    return Auction(list)
  elseif what == "bank" then
    local list = Money.Waiting("store")
    local guild = TP.opt.moneyto == "guild"

    if not list[1] then
      return false, "Nothing waits for a bank."
    elseif Blocked(guild and "GUILDBANKFRAME_OPENED" or "BANKFRAME_OPENED") then
      return false, "One moment, something is in the way right now."
    elseif not (guild and (TP.AtGuildBank() or TP.Owns("guildBank")) or not guild and (TP.AtBank() or TP.Owns("bank"))) then
      return false, guild and "You don't have the book for the guild bank. Go to one, and click here again." or "You don't have the book for the bank. Go to one, and click here again."
    end

    return Bank(list)
  elseif what == "mail" then
    if TP.AtMail() then
      return TP.OpenMail(TP.opt.moneygold and { money = true } or nil, function() news = false end)
    elseif Blocked() then
      return false, "One moment, something is in the way right now."
    elseif not TP.Owns("mail") then
      return false, "You don't have the book for the mailbox. At one, the page Mail collects everything."
    end

    return Mail()
  elseif what == "vendor" then
    local list = Money.Waiting("sell")

    if not list[1] then
      return false, "Nothing waits for a vendor."
    end

    return Vendor(list)
  end
end

-- Your answer to a question. what: "house", "store", "sell" or "leave". always: from now on, without a question
function Money.Answer(row, what, always)
  if always then
    Money.SetRule(row.base, what)
  end

  if what == "leave" then
    quiet[row.key] = row.goes
  else
    yes[row.key], yesAt = what, GetTime()
    failed[row.key] = nil
  end

  TP.Turn()

  if what == "sell" then
    local ok, why = Money.Go("vendor")

    if not ok then
      Note(why)
    end
  end

  TP.Changed()
end

-- Looks at the bags: what has come in since the last time?
function Money.Look()
  local now = {}

  if not on then
    return
  end

  TP.EachItem(function(_, _, link, count)
    local key = TP.Key(link)

    if key then
      now[key] = (now[key] or 0) + count
    end
  end)

  for key, count in pairs(last and not trip and not next(open) and now or {}) do
    if count > (last[key] or 0) then
      farmed[key] = (farmed[key] or 0) + count - (last[key] or 0)
    end
  end

  for _, list in ipairs({ farmed, quiet }) do
    for key, count in pairs(list) do
      list[key] = (now[key] or 0) > 0 and min(count, now[key]) or nil
    end
  end

  for key in pairs(yes) do
    yes[key] = (now[key] or 0) > 0 and yes[key] or nil
  end

  last = now
end

-- What it does by itself, once a second: one thing at a time
local function Step()
  local now = GetTime()
  local free = TP.FreeSlots()

  -- nothing goes by itself while nobody is at the keyboard
  if Blocked() or UnitIsAFK("player") then
    return
  end

  local house, store, sell = Money.Waiting("house", true), Money.Waiting("store"), Money.Waiting("sell")
  local asked = false                   -- something has your yes

  for _, row in ipairs(house) do
    asked = asked or row.yes ~= nil
  end

  if house[1] and TP.Owns("auction") and May("auction") and now - yesAt > CALM and (asked or now - (went.auction or -999) > REST) then
    return Auction((Money.Waiting("house")))
  end

  -- a price for what's new, so that it can ask about it
  if #Unknown() >= 3 and TP.Owns("auction") and May("auction") and now - (went.auction or -999) > 2 * REST then
    return Auction({})
  end

  local what = TP.opt.moneyto == "guild" and "guildBank" or "bank"

  if store[1] and TP.Owns(what) and May(what) and now - (went[what] or session.at) > REST and (free < TP.opt.moneyroom or now - (went[what] or session.at) > LONG) then
    return Bank(store)
  end

  if news and TP.opt.moneymail and TP.Owns("mail") and May("mail") and now - (went.mail or -999) > 2 * REST then
    return Mail()
  end

  if sell[1] and TP.Owns("vendor") and now - (went.vendor or -999) > 5 then
    Vendor(sell)
  end
end

local function Tick()
  if not on then
    return
  end

  TP.Safe(Step)
  Money.Draw()
  TP.After(1, Tick)
end

function Money.On()
  return on
end

-- begins, and shows its bar, or stops
function Money.Switch(want)
  if on == (want and true or false) then
    return
  end

  on = want and true or false
  TP.me.moneyon = on or nil

  if on then
    session = { at = GetTime(), pocket = 0, mail = 0, up = 0, auctions = 0, stored = 0 }
    farmed, last, yes, quiet, failed, went, fights, lines, trip = {}, nil, {}, {}, {}, {}, {}, {}, nil
    gold, news = GetMoney(), HasNewMail() and true or false
    Money.Look()
    TP.After(1, Tick)
  end

  Money.Draw()
  TP.Turn()
  TP.Changed()
end

-- For the bar and the page: { trip, hour = copper in an hour, all = copper since you've begun, pocket, mail, up, auctions, minutes, news, lines, wait = a click that the game wants, questions, house, store, sell = lists }
function Money.State()
  if not on then
    return nil
  end

  local posting = TP.PostingAll()
  local passed = max(60, GetTime() - session.at)
  local all = session.pocket + session.up

  return { trip = trip, all = all, hour = floor(all * 3600 / passed), pocket = session.pocket, mail = session.mail, up = session.up, auctions = session.auctions, stored = session.stored,
    minutes = floor((GetTime() - session.at) / 60), news = news, lines = lines, wait = posting and posting.wait or nil, questions = (TP.opt.moneyfight or not Fighting()) and Money.Questions() or {},
    house = (Money.Waiting("house")), store = (Money.Waiting("store")), sell = (Money.Waiting("sell")), free = TP.FreeSlots(), unknown = #Unknown() }
end

function Money.Draw()
  -- PageMoney.lua makes the bar
end

for _, pair in ipairs({ { "MAIL_SHOW", "MAIL_CLOSED" }, { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
  { "TRADE_SHOW", "TRADE_CLOSED" }, { "MERCHANT_SHOW", "MERCHANT_CLOSED" } }) do
  TP.On(pair[1], function()
    open[pair[1]] = true

    if on and pair[1] == "MERCHANT_SHOW" and not trip then
      TP.After(0.6, function()
        local list = on and TP.AtVendor() and not TP.Selling() and Money.Waiting("sell") or {}

        if list[1] then
          Vendor(list)
        end
      end)
    end
  end)
  -- what has just come out of there is still on its way for a moment
  TP.On(pair[2], function()
    TP.After(1, function()
      open[pair[1]] = nil
      last = nil
      Money.Look()
    end)
  end)
end

local waits = false

TP.On("BAG_UPDATE", function()
  if on and not waits then
    waits = true
    TP.After(SETTLED, function()
      waits = false
      Money.Look()
    end)
  end
end)

TP.On("PLAYER_MONEY", function()
  local now = GetMoney()
  local more = now - (gold or now)

  gold = now

  if not on or more <= 0 or trip == "bank" or trip == "guildBank" or open.BANKFRAME_OPENED or open.GUILDBANKFRAME_OPENED or open.TRADE_SHOW then
    return
  elseif trip == "mail" or open.MAIL_SHOW then
    session.mail = session.mail + more
  else
    session.pocket = session.pocket + more
  end
end)

TP.On("UPDATE_PENDING_MAIL", function()
  if HasNewMail() and trip ~= "mail" and not open.MAIL_SHOW then
    news = true
  end
end)

-- a trip through a loading screen closes all windows
TP.On("PLAYER_ENTERING_WORLD", function()
  for name in pairs(open) do
    open[name] = nil
  end

  last = nil
  Money.Look()
end)

-- after a /reload it goes on
TP.OnStart(function()
  if TP.me.moneyon then
    TP.After(3, function() Money.Switch(true) end)
  end
end)
