-- Moomog, the part behind the page: which looks there are for each place, which of them you have, what you try on, what it costs, and your outfits. Ebonhold's addon keeps all of that, and does the
-- changes itself. This only asks it, and it uses the same list of what's being tried on, so both windows always show the same.

local _, BN = ...

local format, lower, find = string.format, string.lower, string.find

local ATONCE, EVERY = 4, 0.25             -- names that the server is asked for at once, and how often
local HIDDEN = 4294967295               -- Ebonhold's number for "show nothing here"
local WEAPONS = { first = 12, last = 29 }

local Looks = {}

BN.Looks = Looks

-- the number of the place, its name, and Ebonhold's kind of looks for it. The three for weapons have several kinds.
Looks.PLACES = { { 1, "Head", 1 }, { 3, "Shoulders", 2 }, { 15, "Back", 3 }, { 5, "Chest", 4 }, { 4, "Shirt", 6 }, { 19, "Tabard", 5 }, { 9, "Wrists", 7 }, { 10, "Hands", 8 }, { 6, "Waist", 9 }, { 7, "Legs", 10 }, { 8, "Feet", 11 },
  { 16, "Main hand", "main" }, { 17, "Off hand", "off" }, { 18, "Ranged", "ranged" } }
Looks.ARMOR = { { 0, "Any armor" }, { 1, "Cloth" }, { 2, "Leather" }, { 3, "Mail" }, { 4, "Plate" } }

local names = {}                        -- numbers of items whose names are still to be asked for, the first one next
local queued, asked = {}, {}

-- like BN.Call, but with all of the answers
local function Pass(ok, ...)
  if ok then
    return ...
  end
end

local function Ask(run, ...)
  if type(run) == "function" then
    return Pass(pcall(run, ...))
  end
end

local function Book() return type(_G.C_TransmogCollection) == "table" and _G.C_TransmogCollection or nil end
local function Tailor() return type(_G.C_Transmog) == "table" and _G.C_Transmog or nil end

local function Store()
  local ez = _G.ezCollections

  return type(ez) == "table" and ez or nil
end

function Looks.Ready()
  local book, tailor, store = Book(), Tailor(), Store()

  return book ~= nil and tailor ~= nil and store ~= nil and type(book.GetCategoryAppearances) == "function" and type(tailor.SetPending) == "function" and type(store.IsVisualCollected) == "function" and type(
    store.GetAppearanceSourceRow) == "function"
end

function Looks.Place(slot)
  for _, place in ipairs(Looks.PLACES) do
    if place[1] == slot then
      return place
    end
  end
end

-- what an item is called, or nil as long as the game doesn't know it. It's asked for then.
function Looks.Name(id)
  local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(id)

  if not name and not queued[id] and (asked[id] or 0) < 3 then
    queued[id] = true
    names[#names + 1] = id
  end

  return name, quality, icon
end

-- the kinds of weapons that can go into a place, with the one that you wear: { { number, name }, ... }
function Looks.Kinds(slot)
  local place, list = Looks.Place(slot), {}
  local worn = GetInventoryItemID and GetInventoryItemID("player", slot) or nil

  if type(place[3]) == "number" or not Looks.Ready() then
    return list
  end

  for kind = WEAPONS.first, WEAPONS.last do
    local name, _, _, main, off, ranged = Ask(Book().GetCategoryInfo, kind)

    if name and (slot == 16 and main or slot == 17 and off or slot == 18 and ranged) and (not worn or not Book().IsCategoryValidForItem or BN.Call(Book().IsCategoryValidForItem, kind, worn)) then
      list[#list + 1] = { kind, name }
    end
  end

  return list
end

local SLOTNAMES = { [16] = "MAINHANDSLOT", [17] = "SECONDARYHANDSLOT", [18] = "RANGEDSLOT" }

-- The looks for a place: { id = the item that stands for it, has, hide = the one that shows nothing, quality, coins = what it costs to unlock it }. kind: for weapons. mine: only those that you have.
-- armor: 1 to 4, or 0. words: what the name has to have in it.
function Looks.List(slot, kind, mine, armor, words)
  local place, list = Looks.Place(slot), {}
  local store = Store()

  kind = type(place[3]) == "number" and place[3] or kind

  if not Looks.Ready() or not kind then
    return list
  end

  for _, one in ipairs(BN.Call(Book().GetCategoryAppearances, kind, SLOTNAMES[slot]) or {}) do
    local id = one.visualID
    local hide = one.isHideVisual and true or false
    local row = not hide and BN.Call(store.GetAppearanceSourceRow, store, id) or nil

    if (one.isCollected or not mine) and (armor == 0 or hide or row and row.subclass == armor) then
      local name = words ~= "" and not hide and Looks.Name(id)

      if words == "" or name and find(lower(name), words, 1, true) then
        list[#list + 1] = { id = id, has = one.isCollected and true or false, hide = hide, quality = row and row.quality or 1 }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.hide ~= b.hide then
      return a.hide
    elseif a.has ~= b.has then
      return a.has
    elseif a.quality ~= b.quality then
      return a.quality > b.quality
    end

    return a.id > b.id
  end)

  return list
end

-- what a look that you don't have costs in Coins of Forgotten Appearances, or nil when it can't be bought
function Looks.Coins(id)
  local store = Store()

  return store and type(store.GetVisualUnlock) == "function" and (BN.Call(store.GetVisualUnlock, store, id)) or nil
end

-- Ebonhold asks itself before it takes the coins
function Looks.Unlock(id)
  local store = Store()

  if store and type(store.PromptUnlockAppearance) == "function" then
    BN.Call(store.PromptUnlockAppearance, store, id)
  end
end

-- The number of an item that you have with the look of this one. The server remembers items and not looks, so it's one of those that it wants to hear. When you have none, it's the item itself: for the
-- mirror that's good enough.
function Looks.Source(id)
  local store = Store()
  local have = type(store.Collections) == "table" and store.Collections.Appearances
  local row = BN.Call(store.GetAppearanceSourceRow, store, id)

  if type(have) == "table" and type(row) == "table" and not have[id] then
    for _, item in ipairs(BN.Call(store.GetVisualSourceItems, store, row.visual) or {}) do
      if have[item] then
        return item
      end
    end
  end

  return id
end

-- { base = the item that you wear there, on = the look that's on it, try = the one that you try on, back = you try it without a look }. The last three are nil when there's none, and "none" shows nothing.
function Looks.Now(slot)
  local one = {}

  if not Looks.Ready() then
    return one
  end

  local base, _, on, onLook, try, tryLook, back = Ask(Tailor().GetSlotVisualInfo, slot)

  one.base = base and base > 0 and base or nil
  one.on = on and on ~= 0 and (on == HIDDEN and "none" or on) or nil
  one.try = try and try ~= 0 and (try == HIDDEN and "none" or try) or nil
  one.back = back and true or nil
  -- the same as the number of the look that stands for all items that look like this one
  one.onLook = one.on ~= "none" and onLook and onLook ~= 0 and onLook or one.on
  one.tryLook = one.try ~= "none" and tryLook and tryLook ~= 0 and tryLook or one.try

  -- an item in the list of what's on it with the number 0 is hidden, too
  local store = Store()
  local kept = type(store.TransmogSlots) == "table" and store.TransmogSlots[slot - 1]

  if type(kept) == "table" and kept.item == 0 then
    one.on, one.onLook = "none", "none"
  end

  return one
end

-- the look that one sees: an item's number, "none", or nil for an empty place
function Looks.Seen(slot)
  local one = Looks.Now(slot)

  if one.try then
    return one.try
  elseif one.back then
    return one.base
  end

  return one.on or one.base
end

-- look: an item's number, "none" to show nothing, "worn" for the item itself, or nil for what it has been before you tried something
function Looks.Try(slot, look)
  if not Looks.Ready() then
    return
  elseif look == nil then
    BN.Call(Tailor().ClearPending, slot)
  else
    BN.Call(Tailor().SetPending, slot, nil, look == "none" and HIDDEN or look == "worn" and 0 or Looks.Source(look))
  end

  BN.Changed()
end

local function Clear()
  for _, place in ipairs(Looks.PLACES) do
    local one = Looks.Now(place[1])

    if one.try or one.back then
      BN.Call(Tailor().ClearPending, place[1])
    end
  end
end

function Looks.Reset()
  Clear()
  BN.Changed()
end

-- what the changes cost, how many there are, and whether you have all of those looks
function Looks.Cost()
  if not Looks.Ready() then
    return 0, 0, true
  end

  local cost, count = BN.Call(Tailor().GetCost)

  return tonumber(cost) or 0, tonumber(count) or 0, type(Tailor().AllPendingCollected) ~= "function" or BN.Call(Tailor().AllPendingCollected) and true or false
end

function Looks.Apply()
  if Looks.Ready() then
    BN.Call(Tailor().ApplyAllPending)
    BN.After(1, BN.Changed)
  end
end

-- all looks off, back to the gear itself. That's free.
function Looks.Bare()
  if Looks.Ready() and type(Tailor().ClearAllTransmog) == "function" then
    BN.Call(Tailor().ClearAllTransmog)
    BN.After(1, BN.Changed)
  end
end

-- Whole sets. The armor sets of the game are in Data/Sets.lua, and your own ones are yours for all of your characters. A set: { name, quality, armor = 1 to 4, classes = as bits, level,
-- several = there are more with this name, in other colors, own = its place in your list, pieces = { { slot, item or "none", look }, ... }, all = how many of these are looks, have = and how many you
-- have, icon }.

local CLASSES = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local WEARS = { WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2 }
local FRESH = 8                         -- seconds until it counts again what you have
local MOST = 60                         -- so many sets of your own

Looks.SETS = { { "class", "For my class" }, { "torment", "Tormented, my class" }, { "torments", "Tormented, all" }, { 0, "Any armor" }, { 1, "Cloth" }, { 2, "Leather" }, { 3, "Mail" }, { 4, "Plate" } }

local sets, countedAt = nil, -99
local places                            -- Ebonhold's kind of looks -> the number of the place

local function PlaceOf(row)
  if not places then
    places = {}

    for _, place in ipairs(Looks.PLACES) do
      if type(place[3]) == "number" then
        places[place[3]] = place[1]
      end
    end
  end

  return row and places[row.category]
end

-- how much of it you have, and the picture of something that you have, if there is one
local function Count(set)
  local store = Store()

  set.have, set.all, set.icon = 0, 0, nil

  for _, piece in ipairs(set.pieces) do
    if type(piece[2]) == "number" then
      local have = BN.Call(store.IsVisualCollected, store, piece[3]) and true or false

      piece[4], set.all = have, set.all + 1
      set.have = set.have + (have and 1 or 0)

      if not set.icon or have and set.have == 1 then
        set.icon = GetItemIcon(piece[2])
      end
    end
  end

  return set
end

local function AllSets()
  if not Looks.Ready() then
    return {}
  end

  if not sets then
    local store, names = Store(), {}

    sets = {}

    local function Put(one, torment)
      local set = { name = one[1], quality = one[2], armor = one[3], classes = one[4], level = one[5], pieces = {}, torment = torment, normal = one[7] }

      for id in string.gmatch(one[6], "%d+") do
        local row = BN.Call(store.GetAppearanceSourceRow, store, tonumber(id))
        local slot = PlaceOf(type(row) == "table" and row)

        if slot then
          set.pieces[#set.pieces + 1] = { slot, tonumber(id), row.visual }
        end
      end

      -- what Ebonhold doesn't have the looks of
      if #set.pieces >= 3 then
        local key = (torment and "+" or "") .. set.name

        sets[#sets + 1] = set

        if names[key] then
          names[key].several, set.several = true, true
        end

        names[key] = set
      end
    end

    for _, one in ipairs(BN.SETS) do
      Put(one)
    end

    -- the same clothes in Ebonhold's Torment colors
    for _, one in ipairs(BN.TORMENTS) do
      Put(one, true)
    end
  end

  if GetTime() - countedAt > FRESH then
    countedAt = GetTime()

    for _, set in ipairs(sets) do
      Count(set)
    end
  end

  return sets
end

-- something is new in your collection, so count again
function Looks.Recount()
  countedAt = -99
end

-- What the game calls it in your language stands in the tooltip of its pieces, as soon as the game knows one of them. A Tormented set is called like the normal one that it's made from.
local function SetName(set)
  if set.own or set.told or string.sub(GetLocale() or "enUS", 1, 2) == "en" then
    return set.told or set.name
  end

  for _, piece in ipairs(set.normal and { { 0, set.normal } } or set.pieces) do
    if GetItemInfo(piece[2]) then
      for _, line in ipairs(BN.TipLines(function(tip) tip:SetHyperlink("item:" .. piece[2] .. ":0:0:0:0:0:0:0") end) or {}) do
        local name = string.match(line, "^(.+) %(%d+/%d+%)$")

        if name then
          set.told = name

          return name
        end
      end

      break
    end
  end

  return set.name
end

function Looks.SetName(set)
  return set.torment and BN.Speak("Tormented %s", SetName(set)) or SetName(set)
end

-- What brings the looks of a Tormented set: { { name of the achievement, done, how many of its pieces }, ... }. The server gives all looks of a raid at once, for clearing it on Torment XX.
function Looks.Deeds(set)
  local store, list, at = Store(), {}, {}

  if set.torment and Looks.Ready() and type(store.GetVisualUnlockAchievement) == "function" then
    for _, piece in ipairs(set.pieces) do
      local id = tonumber(BN.Call(store.GetVisualUnlockAchievement, store, piece[3]) or nil)
      local _, name, _, done = nil, nil, nil, nil

      if id then
        _, name, _, done = GetAchievementInfo(id)
      end

      if name and not at[id] then
        at[id] = { name, done and true or false, 0 }
        list[#list + 1] = at[id]
      end

      if name then
        at[id][3] = at[id][3] + 1
      end
    end
  end

  return list
end

-- { class, or 1 to 4 for the armor, 0 for any }, words, whole: only those that you have all of. What you have most of comes first.
function Looks.Sets(kind, words, whole)
  local list = {}
  local mine, wears = CLASSES[BN.class] or 0, WEARS[BN.class] or 1

  for _, set in ipairs(AllSets()) do
    local own = set.classes == 0 and set.armor == wears or bit.band(set.classes, mine) ~= 0
    local fits = kind == 0 or kind == "class" and own or set.armor == kind or set.torment and (kind == "torments" or kind == "torment" and own)

    if fits and (not whole or set.have >= set.all) and (words == "" or find(lower(set.name), words, 1, true) or find(lower(Looks.SetName(set)), words, 1, true)) then
      list[#list + 1] = set
    end
  end

  table.sort(list, function(a, b)
    local one, two = a.have / a.all, b.have / b.all

    if one ~= two then
      return one > two
    elseif a.level ~= b.level then
      return a.level > b.level
    elseif a.name ~= b.name then
      return a.name < b.name
    elseif a.torment ~= b.torment then
      return b.torment == true
    end

    return a.pieces[1][2] < b.pieces[1][2]
  end)

  return list
end

-- the sets that you've put together yourself
function Looks.MySets()
  local store, list = Store(), {}

  if not Looks.Ready() then
    return list
  end

  for index, one in ipairs(BN.Under(BN.db, "sets")) do
    local set = { name = one.name, own = index, quality = 1, armor = 0, classes = 0, level = 0, pieces = {} }

    for _, place in ipairs(Looks.PLACES) do
      local look = one.looks[place[1]]
      local row = type(look) == "number" and BN.Call(store.GetAppearanceSourceRow, store, look) or nil

      if look then
        set.pieces[#set.pieces + 1] = { place[1], look, type(row) == "table" and row.visual or look }
      end
    end

    list[index] = Count(set)
  end

  return list
end

-- Saves what one sees right now. The name of one that you have changes that one. Returns false when there's no room for more.
function Looks.SaveSet(name)
  local own, looks, some, at = BN.Under(BN.db, "sets"), {}, false, nil

  for index, one in ipairs(own) do
    at = lower(one.name) == lower(name) and index or at
  end

  for _, place in ipairs(Looks.PLACES) do
    looks[place[1]] = Looks.Seen(place[1])
    some = some or looks[place[1]] ~= nil
  end

  if not some or not at and #own >= MOST then
    return false
  end

  own[at or #own + 1] = { name = name, looks = looks }
  BN.Changed()

  return true
end

function Looks.DropSet(index)
  table.remove(BN.Under(BN.db, "sets"), index)
  BN.Changed()
end

-- All of it at once. What you've tried before goes, and what isn't in the set stays the way you wear it.
function Looks.TrySet(set)
  if not Looks.Ready() then
    return
  end

  Clear()

  for _, piece in ipairs(set.pieces) do
    BN.Call(Tailor().SetPending, piece[1], nil, piece[2] == "none" and HIDDEN or Looks.Source(piece[2]))
  end

  BN.Changed()
end

-- is all of it on the character in the mirror right now?
function Looks.Wears(set)
  for _, piece in ipairs(set.pieces) do
    local one = Looks.Now(piece[1])

    if (one.tryLook or not one.back and one.onLook) ~= piece[3] then
      return false
    end
  end

  return true
end

-- your outfits: { { id, name }, ... }, how many there can be, and the one that you have on
function Looks.Outfits()
  local list = {}

  if not Looks.Ready() or type(Book().GetOutfits) ~= "function" then
    return list, 0
  end

  for _, one in ipairs(BN.Call(Book().GetOutfits) or {}) do
    if type(one) == "table" and one.outfitID then
      list[#list + 1] = { one.outfitID, one.name ~= "" and one.name or format("%s %d", BN.Tongue("Outfit"), one.outfitID) }
    end
  end

  return list, tonumber((BN.Call(Book().GetNumMaxOutfits))) or 10, (BN.Call(Book().GetActiveOutfitID))
end

-- tries on all of an outfit, without paying for anything
function Looks.TryOutfit(id)
  local looks = BN.Call(Book().GetOutfitSources, id)

  for _, place in ipairs(type(looks) == "table" and Looks.PLACES or {}) do
    local look = looks[place[1]]

    if look and look ~= 0 then
      BN.Call(Tailor().SetPending, place[1], nil, look)
    end
  end

  BN.Changed()
end

-- saves what one sees now. id: the outfit that it takes the place of, or nil for a new one
function Looks.SaveOutfit(name, id)
  local looks = {}

  for _, place in ipairs(Looks.PLACES) do
    local seen = Looks.Seen(place[1])

    looks[place[1]] = seen == "none" and HIDDEN or seen
  end

  BN.Call(Book().SaveOutfit, name, looks, nil, nil, nil, nil, id)
  BN.After(1, BN.Changed)
end

function Looks.DropOutfit(id)
  BN.Call(Book().DeleteOutfit, id)
  BN.After(1, BN.Changed)
end

-- asks the server for the names that are missing, a few at a time, while somebody looks at them
BN.Start(function()
  local waiting = 0

  BN.Every(EVERY, function()
    if not BN.PageOpen("moomog") then
      return
    end

    for _ = 1, ATONCE do
      local id = table.remove(names, 1)

      if id then
        queued[id], asked[id], waiting = nil, (asked[id] or 0) + 1, 4
        BN.TipLines(function(tip) tip:SetHyperlink("item:" .. id .. ":0:0:0:0:0:0:0") end)
      end
    end

    -- the answers come a moment later, and nobody says so
    if waiting > 0 then
      waiting = waiting - 1
      BN.Changed()
    end
  end)
end)
