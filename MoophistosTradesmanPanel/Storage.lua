-- Storage: what all of your characters have, and where it lies. Bags, bank, Extended bank, mailbox and auctions belong to one character, the
-- Warband bank to all of them, and a guild bank only counts when you want it to. Every place is written down whenever the game shows it, so it's as
-- fresh as the last time that somebody was there. This file also gets things out of the banks, for the page Professions.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, match = string.format, string.match

local OWN = { -1, 5, 6, 7, 8, 9, 10, 11 }       -- the bags of the game's own bank
local FIRST = 20                        -- the Extended bank counts its bags from here
local AWAY = 254                        -- and this one stands for "into my bags"
local PATIENCE = 4                      -- seconds until something that should have come counts as stuck
local TABS, PLACES = 8, 98              -- a guild bank has that many tabs at the most, and that many places in each

-- the places, in the order in which they're named
TP.STORES = {
  { "bags", "Your bags", "INV_Misc_Bag_08" }, { "bank", "Your bank", "INV_Misc_Bag_10" }, { "extended", "Extra bank", "INV_Misc_Bag_EnchantedMageweave" },
  { "warband", "Piggy Bank", "*PiggyIcon" }, { "mail", "Mailbox", "INV_Letter_15" }, { "auctions", "For sale", "INV_Misc_Coin_02" },
  { "guild", "Guild bank", "INV_Misc_Bag_CenarionHerbBag" },
}

local WORDS = {}

for _, place in ipairs(TP.STORES) do
  WORDS[place[1]] = place[2]
end

-- what's "yours" for the character that you play are only "bags" for another one
local THEIRS = { bags = "bags", bank = "bank", extended = "extra bank", mail = "mailbox", auctions = "for sale" }

-- who: another one of your characters, when it's about that one's
function TP.PlaceName(place, who)
  return who and who ~= TP.name and THEIRS[place] or WORDS[place] or place
end

local cells = { [0] = {}, {} }          -- the Extended bank and the Warband bank as they are right now: "bag:place" -> { id, count, key }
local shown                             -- the one of them that the server shows
local full = {}                         -- which of them have come as a whole since the bank has opened
local peeking                           -- the one that has to be shown again after a look into the other one
local bankOpen = false

local function Under(parent, name)
  if type(parent[name]) ~= "table" then
    parent[name] = {}
  end

  return parent[name]
end

local function Store()
  return Under(TP.realm, "store")
end

-- name and quality of everything that lies somewhere, because the game forgets what it hasn't seen for a while
local function Remember(key, link)
  local things = Under(TP.realm, "things")

  if key and not things[key] then
    local name, _, quality = GetItemInfo(link or TP.Link(key))

    if name then
      things[key] = quality .. "|" .. name
    end
  end
end

-- name and quality, as far as anybody knows them
function TP.Thing(key)
  local name, _, quality = GetItemInfo(TP.Link(key))
  local known = not name and Under(TP.realm, "things")[key]

  if known then
    quality, name = match(known, "^(%d+)|(.*)$")
  end

  return name, tonumber(quality) or 1
end

local function Same(a, b)
  for key, count in pairs(a) do
    if b[key] ~= count then
      return false
    end
  end

  for key in pairs(b) do
    if not a[key] then
      return false
    end
  end

  return true
end

-- writes down what's in one place. who: a character, a guild, or nil for the Warband bank
local function Save(place, who, items)
  local parent = place == "warband" and Store() or place == "guild" and Under(Under(Store(), "guilds"), who) or Under(Under(Store(), "people"), who)
  local old = parent[place]
  local changed = type(old) ~= "table" or type(old.items) ~= "table" or not Same(old.items, items)

  parent[place] = { seen = time(), items = items }

  if changed then
    TP.Turn()
  end
end

local function Add(items, link, count)
  local key = TP.Key(link)

  if key then
    Remember(key, link)
    items[key] = (items[key] or 0) + (count or 1)
  end
end

-- the game's own bags, wherever they are
local function Bags(list)
  local items = {}

  for _, bag in ipairs(list) do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link then
        Add(items, link, (select(2, GetContainerItemInfo(bag, slot))))
      end
    end
  end

  return items
end

local waits = {}

-- once a moment later, however often something says so
local function Soon(what, seconds, run)
  if not waits[what] then
    waits[what] = true
    TP.After(seconds, function()
      waits[what] = nil
      run()
    end)
  end
end

local function SaveBags()
  Save("bags", TP.name, Bags({ 0, 1, 2, 3, 4 }))
end

local function SaveBank()
  if bankOpen then
    Save("bank", TP.name, Bags(OWN))
  end
end

-- The banks that Ebonhold has built. Gold.lua reads their answers and hands over what's in them: a whole store, or only the places that have changed.
-- list: { { bag, place, id, count, ending }, ... }
function TP.SaveCells(store, whole, list)
  if not cells[store] then
    return
  elseif whole then
    cells[store], full[store] = {}, true
  end

  shown = store

  if TP.SortSaw then
    TP.SortSaw()
  end

  for _, one in ipairs(list) do
    local at = one[1] .. ":" .. one[2]

    if one[3] == 0 then
      cells[store][at] = nil
    else
      cells[store][at] = { bag = one[1], slot = one[2], id = one[3], count = one[4], key = TP.Key(format("item:%d:0:0:0:0:0:%d:0:80", one[3], one[5])) }
    end
  end

  -- the other one has told what's in it: back to the one that was there
  if whole and peeking and store ~= peeking then
    if bankOpen then
      _G.ExtBankMove(240, peeking, 0, 0, 0)
    end

    peeking = nil
  end

  if not full[store] then
    return
  end

  Soon("cells" .. store, 0.5, function()
    local items = {}

    for _, cell in pairs(cells[store]) do
      if cell.key then
        Remember(cell.key)
        items[cell.key] = (items[cell.key] or 0) + cell.count
      end
    end

    Save(store == 1 and "warband" or "extended", TP.name, items)
  end)
end

local rooms, shelves = {}, {}           -- how many places the two of them have, and the bags in them: number -> { id, size }

function TP.SaveRoom(store, room, bags)
  rooms[store], shelves[store] = room, bags
end

-- For sorting: the bags in one of the two, and what lies in them ("bag:place" -> { bag, slot, id, count, key }). nil as long as it hasn't told all of it.
function TP.Shelves(store)
  if full[store] and shelves[store] then
    return shelves[store], cells[store]
  end
end

-- which of the two the server shows right now: 0 the Extended bank, 1 the Warband bank, nil as long as it hasn't said
function TP.ShownStore()
  return shown
end

-- Only the one of the two that the server shows tells what's in it. When a bank opens, it's asked for the other one, too, once each time, and then for
-- the first one again.
local function Peek()
  if bankOpen and shown and TP.HasWarband() and not TP.GoldMoves() and not (full[0] and full[1]) then
    if shown == 1 or TP.realm.warband.open then
      peeking = shown
      _G.ExtBankMove(240, 1 - shown, 0, 0, 0)
    end
  end
end

local function SaveMail()
  local list, items = TP.Mails(), {}

  for _, mail in ipairs(list or {}) do
    if mail.cod == 0 then
      for _, thing in ipairs(mail.things) do
        if thing.link then
          Add(items, thing.link, thing.count)
        end
      end
    end
  end

  if list then
    Save("mail", TP.name, items)
  end
end

local function SaveAuctions()
  local items = {}

  for _, row in ipairs((TP.Own())) do
    if not row.sold and row.link then
      Add(items, row.link, row.count)
    end
  end

  Save("auctions", TP.name, items)
end

-- the guild bank tells tab by tab, whenever one of them is looked at
local function SaveGuild()
  local guild = GetGuildInfo("player")

  if not guild or not GetNumGuildBankTabs or not TP.AtGuildBank() then
    return
  end

  local tabs = Under(Under(Under(Store(), "guilds"), guild), "tabs")
  local items = {}

  for tab = 1, min(GetNumGuildBankTabs() or 0, TABS) do
    local inside = {}

    for slot = 1, PLACES do
      local link = GetGuildBankItemLink(tab, slot)

      if link then
        Add(inside, link, (select(2, GetGuildBankItemInfo(tab, slot))))
      end
    end

    -- an empty one may only not be there yet
    if next(inside) or tab == GetCurrentGuildBankTab() then
      tabs[tab] = inside
    end
  end

  for _, inside in pairs(tabs) do
    for key, count in pairs(inside) do
      items[key] = (items[key] or 0) + count
    end
  end

  Save("guild", guild, items)
end

local guildOpen = false

function TP.AtGuildBank()
  return guildOpen
end

-- does this guild's bank count, too?
function TP.CountsGuild(guild)
  local one = Under(Store(), "guilds")[guild or ""]

  return type(one) == "table" and one.count == true
end

function TP.CountGuild(guild, on)
  Under(Under(Store(), "guilds"), guild).count = on and true or nil
  TP.Turn()
end

-- What is known

-- run(place, who, items, seen) for everything that counts
local function Each(run)
  local store = Store()

  local function One(place, who, one)
    if type(one) == "table" and type(one.items) == "table" then
      run(place, who, one.items, one.seen)
    end
  end

  One("warband", nil, store.warband)

  for name, person in pairs(Under(store, "people")) do
    if TP.realm.people[name] then
      for _, place in ipairs(TP.STORES) do
        One(place[1], name, person[place[1]])
      end
    else
      store.people[name] = nil          -- this character is off the list of your characters
    end
  end

  for name, guild in pairs(Under(store, "guilds")) do
    if guild.count then
      One("guild", name, guild.guild)
    end
  end
end

local ORDER = {}

for index, place in ipairs(TP.STORES) do
  ORDER[place[1]] = index
end

-- yours first, then what everybody shares, then the others by name
local function Before(a, b)
  local one, two = a.who == TP.name and 1 or a.who == nil and 2 or 3, b.who == TP.name and 1 or b.who == nil and 2 or 3

  if one ~= two then
    return one < two
  elseif (a.who or "") ~= (b.who or "") then
    return (a.who or "") < (b.who or "")
  end

  return ORDER[a.place] < ORDER[b.place]
end

-- Where one thing lies: { { place, who, count, seen }, ... }, and how many there are in all. key: an item's number stands for the item with any
-- ending, a V only for that V.
function TP.WhereIs(key)
  local list, sum = {}, 0
  local id = tonumber(key)

  Each(function(place, who, items, seen)
    local count = 0

    if id then
      for other, have in pairs(items) do
        count = count + (TP.Id(other) == id and have or 0)
      end
    else
      count = items[key] or 0
    end

    if count > 0 then
      list[#list + 1] = { place = place, who = who, count = count, seen = seen }
      sum = sum + count
    end
  end)

  table.sort(list, Before)

  return list, sum
end

-- Everything there is, for the page: { { key, name, quality, count, spots = like above }, ... }. place: only what lies in that kind of place. who: only
-- what this character has. text: only what has these words in its name.
function TP.Stored(place, who, text)
  local list, byKey = {}, {}

  Each(function(at, whose, items, seen)
    if (not place or at == place) and (not who or whose == who) then
      for key, count in pairs(items) do
        local one = byKey[key]

        if not one then
          local name, quality = TP.Thing(key)

          one = { key = key, name = name or "Item " .. (TP.Id(key) or "?"), quality = quality, count = 0, spots = {} }
          byKey[key] = one

          if not text or text == "" or TP.HasWord(one.name, text) then
            list[#list + 1] = one
          end
        end

        one.count = one.count + count
        one.spots[#one.spots + 1] = { place = at, who = whose, count = count, seen = seen }
      end
    end
  end)

  for _, one in ipairs(list) do
    table.sort(one.spots, Before)
  end

  return list
end

-- when a place was seen the last time, or nil
function TP.SeenAt(place, who)
  local when

  Each(function(at, whose, _, seen)
    if at == place and (not who or whose == who) then
      when = seen
    end
  end)

  return when
end

-- the names of all characters that something is known about, yours first
function TP.Keepers()
  local names = {}

  for name in pairs(Under(Store(), "people")) do
    if TP.realm.people[name] and name ~= TP.name then
      names[#names + 1] = name
    end
  end

  table.sort(names)
  table.insert(names, 1, TP.name)

  return names
end

local counted, countedAt
local banked, bankedAt

-- What lies in the banks that this character can take something out of, as they were the last time: key -> how many
function TP.Banked()
  if bankedAt ~= TP.turn then
    banked, bankedAt = {}, TP.turn

    local person = Under(Under(Store(), "people"), TP.name)

    for _, one in ipairs({ { person.bank }, { person.extended }, { Store().warband } }) do
      for key, count in pairs(type(one[1]) == "table" and one[1].items or {}) do
        banked[key] = (banked[key] or 0) + count
      end
    end
  end

  return banked
end

-- How many of an item there are in your bags, and how many more in the banks that this character can take something out of
function TP.Have(id)
  if countedAt ~= TP.turn then
    counted, countedAt = {}, TP.turn

    local person = Under(Under(Store(), "people"), TP.name)

    for _, one in ipairs({ { person.bank }, { person.extended }, { Store().warband } }) do
      for key, count in pairs(one[1] and one[1].items or {}) do
        local item = TP.Id(key)

        counted[item] = (counted[item] or 0) + count
      end
    end
  end

  return GetItemCount(id) or 0, counted[id] or 0
end

-- has anybody looked into the banks of this character yet?
function TP.BanksSeen()
  local person = Under(Under(Store(), "people"), TP.name)

  return (person.bank or person.extended or Store().warband) and true or false
end

-- Stack by stack, for One bag

local STORE = { extended = 0, warband = 1 }
local INTO = 255                        -- "wherever there's room", for the server

-- What lies in the banks while one is open: { { place = "bank", "extended" or "warband", bag, slot, id, key, link, icon, count, locked }, ... }, and which of them have told what's in them
function TP.BankStacks()
  local list, told = {}, { bank = true }

  if not bankOpen then
    return list, told
  end

  for _, bag in ipairs(OWN) do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link then
        local icon, count, locked = GetContainerItemInfo(bag, slot)
        local key = TP.Key(link)

        list[#list + 1] = { place = "bank", bag = bag, slot = slot, id = TP.Id(key), key = key, link = link, icon = icon, count = count or 1, locked = locked }
      end
    end
  end

  for place, store in pairs(STORE) do
    told[place] = full[store]

    for _, cell in pairs(full[store] and cells[store] or {}) do
      if cell.key then
        list[#list + 1] = { place = place, bag = cell.bag, slot = cell.slot, id = cell.id, key = cell.key, count = cell.count }
      end
    end
  end

  return list, told
end

-- how many places of a bank are taken, and how many there are. nil as long as nobody knows.
function TP.BankRoom(place)
  local used, all = 0, 0

  if place == "bank" then
    for _, bag in ipairs(OWN) do
      for slot = 1, GetContainerNumSlots(bag) or 0 do
        used, all = used + (GetContainerItemLink(bag, slot) and 1 or 0), all + 1
      end
    end

    return used, all
  end

  local store = STORE[place]

  if not store or not full[store] then
    return nil
  end

  for _ in pairs(cells[store]) do
    used = used + 1
  end

  return used, rooms[store]
end

-- What you've clicked, one after the other. The server only moves things in the store that it shows, so that one is asked for first.
local moves, working = {}, false

local function Work()
  local one = moves[1]

  if not one or not bankOpen then
    moves, working = {}, false
    return
  end

  if shown == one.store then
    table.remove(moves, 1)
    _G.ExtBankMove(unpack(one.move))
  elseif not one.asked then
    one.asked = GetTime()
    _G.ExtBankMove(240, one.store, 0, 0, 0)
  elseif GetTime() - one.asked > PATIENCE then
    table.remove(moves, 1)
    TP.Tell("The bank hasn't answered.", true)
  end

  TP.After(0.1, Work)
end

local function Move(store, ...)
  moves[#moves + 1] = { store = store, move = { ... } }

  if not working then
    working = true
    Work()
  end
end

-- into your bags
function TP.TakeStack(stack)
  if not bankOpen then
    return false, "Open a bank first."
  elseif stack.place == "bank" then
    UseContainerItem(stack.bag, stack.slot)
  else
    Move(STORE[stack.place], FIRST + stack.bag, stack.slot, AWAY, 0, 0)
  end

  return true
end

-- out of your bags and into one of the banks
function TP.PutStack(bag, slot, place)
  if not bankOpen then
    return false, "Open a bank first."
  elseif place == "bank" then
    UseContainerItem(bag, slot)
  elseif place == "warband" and TP.realm.warband.open == false then
    return false, "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank."
  elseif not TP.HasWarband() then
    return false, "Is Ebonhold's own addon switched on?"
  elseif TP.ForQuest(bag, slot, GetContainerItemLink(bag, slot)) then
    -- the server wouldn't answer, and the thing would stay gray until the next login
    return false, "Ebonhold's banks don't take quest items."
  else
    Move(STORE[place], bag, slot, INTO, 0, 0)
  end

  return true
end

-- Getting things out of the banks

local job                               -- { want = { [id] = how many are still missing }, got, tried, at, id, before, done }

function TP.Fetching()
  return job
end

local function Finish(ok, why)
  local one = job

  job = nil

  if one then
    -- a bank window that you have open shows again what it did before
    if bankOpen and one.shown and shown ~= one.shown then
      _G.ExtBankMove(240, one.shown, 0, 0, 0)
    end

    one.done(ok, why, one.got)
    TP.Changed()
  end
end

-- an ordinary place in the bags that's free: bag, place
local function Free()
  for bag = 0, 4 do
    local free, kind = GetContainerNumFreeSlots(bag)

    if (free or 0) > 0 and (kind or 0) == 0 then
      for slot = 1, GetContainerNumSlots(bag) do
        if not GetContainerItemLink(bag, slot) then
          return bag, slot
        end
      end
    end
  end
end

-- a stack of the same thing in your bags with room for so many more: bag, place
local function Stack(link, count)
  local most = select(8, GetItemInfo(link)) or 1

  for bag = 0, most > count and 4 or -1 do
    for slot = 1, GetContainerNumSlots(bag) do
      local _, there, locked = GetContainerItemInfo(bag, slot)

      if GetContainerItemLink(bag, slot) == link and not locked and (there or 1) + count <= most then
        return bag, slot
      end
    end
  end
end

-- Takes exactly as many as are missing out of one stack, or all of it when that isn't enough, and returns true
local function TakeOne(id, missing)
  for _, bag in ipairs(OWN) do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local _, count, locked = GetContainerItemInfo(bag, slot)

      if link and not locked and tonumber(match(link, "item:(%d+)")) == id and not job.tried[bag .. "/" .. slot] then
        job.spot = bag .. "/" .. slot

        if (count or 1) > missing then
          local to, place = Stack(link, missing)

          if not to then
            to, place = Free()
          end

          if not to then
            return false
          end

          ClearCursor()
          SplitContainerItem(bag, slot, missing)
          PickupContainerItem(to, place)
        else
          UseContainerItem(bag, slot)
        end

        return true
      end
    end
  end

  -- first the store that's shown, so that it doesn't go back and forth
  for _, store in ipairs({ shown or 0, 1 - (shown or 0) }) do
    local best

    for at, cell in pairs(cells[store]) do
      if cell.id == id and not job.tried[store .. ":" .. at] and (not best or cell.count > best.count and best.count < missing or cell.count >= missing and cell.count < best.count) then
        best = { count = cell.count, bag = cell.bag, slot = cell.slot, at = at }
      end
    end

    if best then
      job.spot = store .. ":" .. best.at

      if store ~= shown then
        _G.ExtBankMove(240, store, 0, 0, 0)
      end

      -- the last number says how many of them, 0 stands for all
      job.part = best.count > missing and not job.stacks
      _G.ExtBankMove(FIRST + best.bag, best.slot, AWAY, 0, job.part and missing or 0)

      return true
    end
  end

  return false
end

local Go

function Go()
  if not job then
    return
  elseif not bankOpen then
    return Finish(false, "The bank has closed.")
  end

  if job.id then
    local have = GetItemCount(job.id) or 0

    if have > job.before then
      job.got = job.got + have - job.before
      job.want[job.id] = max(0, job.want[job.id] - (have - job.before))
      job.id = nil
    elseif TP.Problem(job.mark, "ERR_INV_FULL", "ERR_BAG_FULL") then
      return Finish(false, "Your bags are full.")
    elseif GetTime() - job.at > PATIENCE then
      -- should the server only give whole stacks, then it's those from now on
      if job.part then
        job.stacks, job.part = true, false
      else
        job.tried[job.spot] = true
      end

      job.id = nil
    end
  end

  if not job.id then
    local id, missing

    for _, one in ipairs(job.order) do
      if job.want[one] > 0 and not job.empty[one] then
        id, missing = one, job.want[one]
        break
      end
    end

    if not id then
      return Finish(true)
    elseif not Free() then
      return Finish(false, "Your bags are full.")
    end

    job.before, job.at, job.mark = GetItemCount(id) or 0, GetTime(), TP.Mark()

    if TakeOne(id, missing) then
      job.id = id
    else
      job.empty[id] = true
    end
  end

  TP.After(0.15, Go)
end

-- Gets things into your bags, out of the bank, the Extended bank and the Warband bank. want: { [id] = how many }. At a bank, or with the Toolbelt's one.
-- done(ok, why, got). Returns false and why not.
function TP.Fetch(want, done)
  local order = {}

  for id, count in pairs(want) do
    if count > 0 then
      order[#order + 1] = id
    end
  end

  table.sort(order)

  if job or TP.Sorting() then
    return false, "One moment, something is already on its way."
  elseif not order[1] then
    return false, "There is nothing to get."
  end

  local function Start(back)
    -- both of Ebonhold's banks have to tell what's in them first
    TP.After(full[0] and full[1] and 0 or 1, function()
      job = { want = want, order = order, got = 0, tried = {}, empty = {}, at = GetTime(), done = back, shown = shown }
      Go()
      TP.Changed()
    end)
  end

  return TP.AtTheBank(Start, done)
end

TP.On("BAG_UPDATE", function(bag)
  if TP.realm then
    Soon("bags", 1, SaveBags)

    if bankOpen and (bag == -1 or (bag or 0) > 4) then
      Soon("bank", 1, SaveBank)
    end
  end
end)

TP.On("PLAYERBANKSLOTS_CHANGED", function() Soon("bank", 1, SaveBank) end)

TP.On("BANKFRAME_OPENED", function()
  bankOpen, full, peeking = true, {}, nil
  Soon("bank", 0.6, SaveBank)
  Soon("peek", 0.8, Peek)
end)

TP.On("BANKFRAME_CLOSED", function()
  bankOpen = false
end)

TP.On("MAIL_INBOX_UPDATE", function() Soon("mail", 1, SaveMail) end)
TP.On("AUCTION_OWNED_LIST_UPDATE", function() Soon("auctions", 1, SaveAuctions) end)

TP.On("GUILDBANKFRAME_OPENED", function()
  guildOpen = true
  Soon("guild", 1, SaveGuild)
end)

TP.On("GUILDBANKFRAME_CLOSED", function() guildOpen = false end)
TP.On("GUILDBANKBAGSLOTS_CHANGED", function() Soon("guild", 1, SaveGuild) end)

TP.OnStart(function() Soon("bags", 3, SaveBags) end)

-- for tooltips: "Bags 3, Bank 20, Warband bank 40, Mira 5", or nil. The last ones are your other characters.
function TP.WhereWords(key)
  local spots, sum = TP.WhereIs(key)
  local parts, others = {}, {}

  if sum == 0 then
    return nil
  end

  for _, spot in ipairs(spots) do
    if spot.who == nil or spot.who == TP.name or spot.place == "guild" then
      parts[#parts + 1] = format("%s %d", WORDS[spot.place], spot.count)
    else
      if not others[spot.who] then
        others[#others + 1] = spot.who
      end

      others[spot.who] = (others[spot.who] or 0) + spot.count
    end
  end

  for index, name in ipairs(others) do
    if index <= 4 then
      parts[#parts + 1] = format("%s %d", name, others[name])
    end
  end

  return table.concat(parts, ", "), sum
end
