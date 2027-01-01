-- Gear: what you wear in every place with its enchant, gems and affix, and what the build that you follow wants there. Who else knows it: the ten
-- highest ranked players of every class, see Data\People.lua, the setups that players with this addon share, those that this addon has looked at, see
-- Live.lua, and what's in the build itself.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format, gmatch, gsub, lower, match = string.format, string.gmatch, string.gsub, string.lower, string.match

local TOP = 5                           -- the highest rank of an affix
local BODY = 255                        -- what you wear is this bag for the server, and its places are counted from 0
local RARE = 3                          -- affixes only go on gear that's at least this good
local OLD = 10000                       -- affixes have numbers from here up, smaller ones are the game's own endings
local MORE = 1.04                       -- something in the bags has to be this much better before it's worth a word
local SOCKET = 16                       -- what a gem for the most important stat brings, for each socket
local PATIENCE = 6                      -- seconds for the server to answer
local BANK = 30                         -- and for the gold to come out of the Warband bank

-- the places of the body, and which kinds of affixes go there: 1 offense, 2 defense, 3 resource, 4 utility, 5 movement
local PLACES = { { 1, "Head", "24" }, { 2, "Neck", "13" }, { 3, "Shoulders", "24" }, { 15, "Back", "24" }, { 5, "Chest", "24" }, { 9, "Wrists", "24" }, { 10, "Hands", "14" },
  { 6, "Waist", "24" }, { 7, "Legs", "24" }, { 8, "Feet", "25" }, { 11, "Ring 1", "13" }, { 12, "Ring 2", "13" }, { 13, "Trinket 1", "12345" }, { 14, "Trinket 2", "12345" },
  { 16, "Main hand", "1" }, { 17, "Off hand", "1" }, { 18, "Ranged", "12345" } }
-- which of the game's kinds of items go into which places
local FITS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WRIST = { 9 },
  INVTYPE_HAND = { 10 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 } }
-- what the game calls a stat of an item, our word for it, and what a point of it costs an item, compared to a point of strength
local COUNTS = { ITEM_MOD_STRENGTH_SHORT = { "str", 1 }, ITEM_MOD_AGILITY_SHORT = { "agi", 1 }, ITEM_MOD_STAMINA_SHORT = { "sta", 0.67 }, ITEM_MOD_INTELLECT_SHORT = { "int", 1 },
  ITEM_MOD_SPIRIT_SHORT = { "spi", 1 }, ITEM_MOD_ATTACK_POWER_SHORT = { "ap", 0.5 }, ITEM_MOD_SPELL_POWER_SHORT = { "sp", 0.86 }, ITEM_MOD_CRIT_RATING_SHORT = { "crit", 1 },
  ITEM_MOD_HASTE_RATING_SHORT = { "haste", 1 }, ITEM_MOD_HIT_RATING_SHORT = { "hit", 1 }, ITEM_MOD_EXPERTISE_RATING_SHORT = { "exp", 1 }, ITEM_MOD_ARMOR_PENETRATION_RATING_SHORT = {
  "arp", 1 }, ITEM_MOD_RESILIENCE_RATING_SHORT = { "mastery", 1 }, ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = { "vers", 1 }, ITEM_MOD_SPELL_PENETRATION_SHORT = { "spen", 0.8 },
  ITEM_MOD_DODGE_RATING_SHORT = { "dodge", 1 }, ITEM_MOD_PARRY_RATING_SHORT = { "parry", 1 }, ITEM_MOD_BLOCK_RATING_SHORT = { "block", 1 }, ITEM_MOD_MANA_REGENERATION_SHORT = {
  "mp5", 2 }, RESISTANCE0_NAME = { "armor", 0.05 } }
-- how much the stats of a build count, by their place in it, and one that isn't in it
local WEIGHTS, REST = { 1, 0.85, 0.72, 0.6, 0.5, 0.42, 0.35, 0.3 }, 0.08
-- the best cut gem for each stat
local GEMS = { str = 40111, agi = 40112, sp = 40113, ap = 40114, dodge = 40115, parry = 40116, arp = 40117, exp = 40118, sta = 40119, spi = 40120, mp5 = 40121, spen = 40122,
  int = 40123, crit = 40124, hit = 40125, vers = 40126, mastery = 40127, haste = 40128 }
local GEM_NAMES = { [40111] = "Bold Cardinal Ruby", [40112] = "Delicate Cardinal Ruby", [40113] = "Runed Cardinal Ruby", [40114] = "Bright Cardinal Ruby", [40115] =
  "Subtle Cardinal Ruby", [40116] = "Flashing Cardinal Ruby", [40117] = "Fractured Cardinal Ruby", [40118] = "Precise Cardinal Ruby", [40119] = "Solid Majestic Zircon", [40120] =
  "Sparkling Majestic Zircon", [40121] = "Lustrous Majestic Zircon", [40122] = "Stormy Majestic Zircon", [40123] = "Brilliant King's Amber", [40124] = "Smooth King's Amber",
  [40125] = "Rigid King's Amber", [40126] = "Thick King's Amber", [40127] = "Mystic King's Amber", [40128] = "Quick King's Amber" }

local Gear = {}

BN.Gear = Gear
Gear.PLACES = PLACES
Gear.TWICE = "On a two-handed weapon an affix counts double. With Titan's Grip, the talent or the Echo, you can hold two of them, but then an axe, a mace or a sword only counts once, like any "
  .. "other weapon. Polearms and staves still count double."

Gear.ANVIL = "That takes an Enchanted Anvil: next to one with its window open, or anywhere with the portable one from Ebonhold's shop."

local worn, wornAt = {}, -1             -- what you wear, read again when it has changed
local bags, bagsAt
local words = {}                        -- an enchant's number -> what it does
local job                               -- the affix that's being put on: { slot, family, at, why, done }
local round                             -- several of them, one after the other: { list, at = the place in it, done, rest = when the next one is due }

-- Reading

-- What an item is called. The game only knows the ones that it has seen, and Data\Leaders.lua those of the best players.
function Gear.Name(item)
  return (GetItemInfo(item)) or BN.ITEM_NAMES and BN.ITEM_NAMES[item % 1000000] or nil
end

-- "item:id:enchant:gem:gem:gem:gem:ending:..." as numbers
local function Parts(link)
  local list = {}

  for number in gmatch((match(link or "", "item:([%-%d:]+)") or "") .. ":", "(%-?%d*):") do
    list[#list + 1] = tonumber(number) or 0
  end

  return list
end

Gear.Parts = Parts

local function Data()
  local data = BN.Part("AffixDatabase")

  return type(data) == "table" and type(data.byEnchant) == "table" and data or nil
end

-- sockets that are still empty have their name in the item's tooltip
local EMPTY = { "EMPTY_SOCKET_RED", "EMPTY_SOCKET_YELLOW", "EMPTY_SOCKET_BLUE", "EMPTY_SOCKET_META", "EMPTY_SOCKET_NO_COLOR" }

local function Empty(slot)
  local count = 0

  for _, line in ipairs((BN.TipLines(function(tip) tip:SetInventoryItem("player", slot) end))) do
    for _, name in ipairs(EMPTY) do
      count = count + (_G[name] and line == _G[name] and 1 or 0)
    end
  end

  return count
end

-- Does an affix count double on this one? Ebonhold's own interface knows it best, because it knows whether you have Titan's Grip.
function Gear.Doubles(link)
  local UI = _G.ExtractionUI

  if type(UI) == "table" and type(UI.IsTwoHandedForAffix) == "function" then
    return BN.Call(UI.IsTwoHandedForAffix, link) and true or false
  end

  return select(9, GetItemInfo(link)) == "INVTYPE_2HWEAPON"
end

-- What a link says: { link, id, name, quality, level, icon, kind = the game's word for where it goes, enchant, gems = { number, ... }, affix = its family, rank, foreign = it has one of the
-- game's own endings, double = an affix counts double on it }, or nil
local function Piece(link, picture)
  local parts = Parts(link)
  local name, _, quality, level, _, _, _, _, kind, icon = GetItemInfo(link or 0)

  if not link or not parts[1] then
    return nil
  end

  local one = { link = link, id = parts[1], name = name or match(link, "%[(.-)%]") or "?", quality = quality or 1, level = level or 0, icon = icon or picture, kind = kind, enchant = parts[2] or 0, gems = {} }
  local data, ending = Data(), parts[7] or 0
  local affix = data and ending >= OLD and data.byEnchant[ending]

  for index = 1, 3 do
    local _, gem = GetItemGem(link, index)

    one.gems[#one.gems + 1] = gem and tonumber(match(gem, "item:(%d+)"))
  end

  if type(affix) == "table" then
    one.affix, one.rank = affix.familyId, affix.rank
  else
    one.foreign = ending ~= 0
  end

  one.double = kind == "INVTYPE_2HWEAPON" and Gear.Doubles(link) or false

  return one
end

-- the family of the affix that a thing has, and its rank, or nil
function Gear.AffixOf(link)
  local one = Piece(link)

  return one and one.affix or nil, one and one.rank or nil
end

-- What you wear there, or nil: what Piece says, and empty = sockets without a gem
function Gear.Worn(slot)
  if wornAt ~= GetTime() and (wornAt < 0 or GetTime() - wornAt > 2) then
    worn, wornAt = {}, GetTime()
  end

  if worn[slot] ~= nil then
    return worn[slot] or nil
  end

  local one = Piece(GetInventoryItemLink("player", slot), GetInventoryItemTexture("player", slot))

  if one then
    one.empty = Empty(slot)
  end

  worn[slot] = one or false

  return one
end

function Gear.Forget()
  wornAt, bagsAt = -1, nil
end

-- What an enchant does, in the game's own words. The game only tells it on an item that it knows, so that one is read with and without it. When it doesn't
-- know this one, anything that you wear will do.
function Gear.EnchantWords(enchant, item)
  if words[enchant] or enchant == 0 then
    return words[enchant]
  end

  for _, place in ipairs(PLACES) do
    if not item or not GetItemInfo(item) then
      item = Gear.Worn(place[1]) and Gear.Worn(place[1]).id
    end
  end

  if not item then
    return nil
  end

  local plain = {}

  for _, line in ipairs((BN.TipLines(function(tip) tip:SetHyperlink(format("item:%d:0:0:0:0:0:0:0:80", item)) end))) do
    plain[line] = true
  end

  for _, line in ipairs(next(plain) and (BN.TipLines(function(tip) tip:SetHyperlink(format("item:%d:%d:0:0:0:0:0:0:80", item, enchant)) end)) or {}) do
    if not plain[line] then
      words[enchant] = line
      return line
    end
  end
end

-- the affixes of a build, each in the place where it fits best

local function Takes(place, family)
  local affix = BN.Affix(family)

  return affix and string.find(place[3], tostring(affix.sort), 1, true) ~= nil
end

local function PlaceOf(slot)
  for index, place in ipairs(PLACES) do
    if place[1] == slot then
      return index, place
    end
  end
end

function Gear.PlaceName(slot)
  local _, place = PlaceOf(slot)

  return place and place[2]
end

-- can an affix go on this piece? family: it's fine, too, when that one is on it already
local function Able(one, family)
  return one ~= nil and (one.quality >= RARE and not one.foreign or family ~= nil and one.affix == family)
end

-- Where the build has its affixes. Two rings or two trinkets are the same to an affix, so when yours have them the other way around, that's how they stay.
local function Spots(build)
  local spots = {}

  for slot, family in pairs(build.spots or {}) do
    spots[slot] = family
  end

  for first = 11, 13, 2 do
    local a, b = spots[first], spots[first + 1]
    local one, two = (Gear.Worn(first) or {}).affix, (Gear.Worn(first + 1) or {}).affix
    local straight = (a and a == one and 1 or 0) + (b and b == two and 1 or 0)
    local crossed = (b and b == one and 1 or 0) + (a and a == two and 1 or 0)

    if crossed > straight then
      spots[first], spots[first + 1] = b, a
    end
  end

  return spots
end

-- slot -> family. Each piece gets the affix that the build has on the same piece, as far as somebody has seen that, also one that it has on several. All others stay where you have them, unless that
-- place is taken now. Of the rest what's high on the list gets its place first, and a place that takes few kinds goes before one that takes all.
function Gear.Plan(build)
  local held, plan, spots = {}, {}, Spots(build)     -- index of a place -> index in the list
  local shut, fixed = {}, {}            -- places, and what's on the list, that nothing moves any more

  local function Fix(at, index)
    held[at], shut[at], fixed[index] = index, true, true
  end

  for at, place in ipairs(PLACES) do
    for index, family in ipairs(build.affixes) do
      if spots[place[1]] == family and not shut[at] and Takes(place, family) and Able(Gear.Worn(place[1]), family) then
        Fix(at, index)
      end
    end
  end

  for index, family in ipairs(build.affixes) do
    local best, most

    for at, place in ipairs(PLACES) do
      local one = Gear.Worn(place[1])
      local worth = not fixed[index] and one and one.affix == family and not shut[at] and Takes(place, family) and (one.rank or 0) + (one.double and 0.5 or 0)

      if worth and (not best or worth > most) then
        best, most = at, worth
      end
    end

    if best then
      Fix(best, index)
    end
  end

  local main = Gear.Worn(16)
  local bare = false                    -- the second time it's about the places where you wear nothing yet, or nothing that takes one

  local function Try(index, seen)
    local family, order = build.affixes[index], {}

    for at, place in ipairs(PLACES) do
      local one = Gear.Worn(place[1])

      -- next to a two-handed weapon the other hand has nothing to put it on
      if not seen[at] and not shut[at] and Takes(place, family) and Able(one) ~= bare and (one or place[1] ~= 17 or not main or main.kind ~= "INVTYPE_2HWEAPON") then
        -- a two-handed weapon doubles it, so what matters most goes there
        order[#order + 1] = { at, #place[3] + at / 100 - (one and one.double and 0.5 or 0) }
      end
    end

    table.sort(order, function(a, b) return a[2] < b[2] end)

    for _, one in ipairs(order) do
      seen[one[1]] = true

      -- a place that's taken: whoever has it may find another one
      if not held[one[1]] or Try(held[one[1]], seen) then
        held[one[1]] = index
        return true
      end
    end

    return false
  end

  for _, empty in ipairs({ false, true }) do
    bare = empty

    for index = 1, #build.affixes do
      fixed[index] = fixed[index] or Try(index, {}) or nil
    end
  end

  for at, index in pairs(held) do
    plan[PLACES[at][1]] = build.affixes[index]
  end

  return plan
end

-- Who else wears what

-- the ten highest ranked players of this class whose main stat fits the build
function Gear.Top(class, build)
  local best

  for _, top in ipairs(BN.TOP_PLAYERS or {}) do
    if top.class == class then
      local fits = false

      for _, key in ipairs(build and build.stats or {}) do
        fits = fits or key == top.main
      end

      if build and not fits and #build.stats == 0 then
        fits = (build.role == "caster" or build.role == "healer") == (top.main == "int")
      end

      if not best or fits and not best.fits then
        best = { top = top, fits = fits }
      end
    end
  end

  return best and best.top
end

-- the first ring and the second one, and so on, share what others wear there
local TWINS = { [12] = 11, [14] = 13 }

-- What others wear in a place, the most common first: { { item, name, count, of, enchant }, ... }
function Gear.Others(build, slot)
  local list, seen = {}, {}
  local top = Gear.Top(build.class, build)

  local function Add(item, name, count, of, enchant)
    local one = seen[item]

    if not one then
      one = { item = item, name = name or Gear.Name(item), count = 0, of = 0, enchant = 0 }
      seen[item], list[#list + 1] = one, one
    end

    one.count, one.of, one.name = one.count + count, max(one.of, of), one.name or name or Gear.Name(item)
    one.enchant = one.enchant ~= 0 and one.enchant or enchant or 0
  end

  -- what whoever made the build wears comes first
  local own = build.gear and build.gear[slot]

  if own then
    Add(own[1], nil, 99, 1, own[2])
    list[1].own = true
  end

  for _, one in ipairs(top and top.gear or {}) do
    if one[1] == (TWINS[slot] or slot) then
      Add(one[2], one[5], one[3], top.count, one[4])
    end
  end

  -- everybody has one voice, whether he has told it or somebody has looked at him
  local have = {}

  for _, list in ipairs({ BN.Setups and BN.Setups.List(build.class) or {}, BN.Live and BN.Live.Seen(build.class) or {} }) do
    for _, one in ipairs(list) do
      local piece = not have[one.by] and one.gear and (one.gear[slot] or TWINS[slot] and one.gear[TWINS[slot]])

      have[one.by] = true

      if piece then
        Add(piece[1], nil, 1, 1, piece[2])
      end
    end
  end

  table.sort(list, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end

    return a.item < b.item
  end)

  return list, top
end

-- Better pieces in your bags

-- the same thing without its enchant and its gems, so that two of them can be compared
local function Bare(link)
  return (gsub(match(link or "", "item:[%-%d:]+") or "", "^(item:%d+):%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*", "%1:0:0:0:0:0"))
end

-- how many sockets it has, whether there are gems in them or not
function Gear.Sockets(link)
  local stats, count = GetItemStats and GetItemStats(Bare(link)), 0

  for name, number in pairs(type(stats) == "table" and stats or {}) do
    count = count + (match(name, "^EMPTY_SOCKET_") and number or 0)
  end

  return count
end

-- What an item is worth for this build, without its enchant and its gems. Each socket counts as much as a good blue gem for what the build wants most (a player's wish), also when it's empty. Without a word from the
-- game about its stats: nil.
function Gear.Worth(link, build)
  local stats = GetItemStats and GetItemStats(Bare(link))
  local place, sum = {}, 0

  if type(stats) ~= "table" or not next(stats) then
    return nil
  end

  for index, key in ipairs(build.stats) do
    place[key] = index
  end

  for name, count in pairs(stats) do
    local one = COUNTS[name]

    if one and one[1] ~= "armor" then
      sum = sum + count * one[2] * (place[one[1]] and WEIGHTS[place[one[1]]] or one[1] == "sta" and 0.25 or REST)
    elseif build.stats[1] and match(name, "^EMPTY_SOCKET_") then
      sum = sum + count * SOCKET * WEIGHTS[1]
    end
  end

  return sum
end

-- How it does for this build against what you wear in its place: how many percent it's better, or worse when that's below 0, how many sockets it has, and how many yours has. With two places for it, like for a ring, it's
-- about the worse one of yours. nil when nobody can say: weapons, another type of armor, an empty place, and what you wear already.
function Gear.Compare(link, build)
  local kind = select(9, GetItemInfo(link or 0))
  local armor = build.armor and BN.ArmorOf(link)

  if not FITS[kind or ""] or not build.stats[1] or build.class ~= BN.class or armor and armor ~= build.armor then
    return nil
  end

  local worth = Gear.Worth(link, build)
  local least, mine

  for _, place in ipairs(worth and FITS[kind] or {}) do
    local now = Gear.Worn(place)
    local value = now and Gear.Worth(now.link, build)

    if now and match(now.link, "item:(%d+)") == match(link, "item:(%d+)") then
      return nil
    elseif value and value > 0 and (not least or value < least) then
      least, mine = value, now
    end
  end

  if least then
    return floor((worth / least - 1) * 100 + 0.5), Gear.Sockets(link), Gear.Sockets(mine.link)
  end
end

-- which stats an item has, as the game counts them: { str = true, ... }. Unlike the words in its tooltip that works in every language.
function Gear.Has(link)
  local stats, has = GetItemStats and GetItemStats(link), {}

  for name in pairs(type(stats) == "table" and stats or {}) do
    if COUNTS[name] then
      has[COUNTS[name][1]] = true
    end
  end

  return has
end

-- What the items themselves add up to, without gems and enchants: key of the stat -> how much of it. And how many of the pieces the game knows.
function Gear.Sum(gear)
  local sum, count = {}, 0

  for _, one in pairs(gear or {}) do
    local stats = GetItemStats and one[1] and GetItemStats("item:" .. one[1])

    if type(stats) == "table" and next(stats) then
      count = count + 1

      for name, number in pairs(stats) do
        local key = COUNTS[name] and COUNTS[name][1]

        if key then
          sum[key] = (sum[key] or 0) + number
        end
      end
    end
  end

  return sum, count
end

-- slot -> the best piece in your bags that's better than what you wear: { bag, slot, link, name, quality, more = how many percent }
function Gear.Better(build)
  if bagsAt and bagsAt.build == build and GetTime() - bagsAt.at < 5 then
    return bags
  end

  bags, bagsAt = {}, { build = build, at = GetTime() }

  if #build.stats == 0 or build.class ~= BN.class then
    return bags
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local name, _, quality, _, level, _, _, _, kind = GetItemInfo(link or 0)

      if link and FITS[kind or ""] and (level or 0) <= UnitLevel("player") and (not build.armor or not BN.ArmorOf(link) or BN.ArmorOf(link) == build.armor) then
        local worth = Gear.Worth(link, build)

        for _, place in ipairs(worth and FITS[kind] or {}) do
          local now = Gear.Worn(place)
          local mine = now and Gear.Worth(now.link, build) or 0
          local more = mine > 0 and floor((worth / mine - 1) * 100 + 0.5) or 100

          if worth > max(1, mine * MORE) and (not bags[place] or more > bags[place].more) then
            local _, red = BN.TipLines(function(tip) tip:SetBagItem(bag, slot) end)

            if not red then
              bags[place] = { bag = bag, slot = slot, link = link, name = name, quality = quality or 1, more = more }
            end
          end
        end
      end
    end
  end

  -- the same ring can't go on both fingers
  for second, first in pairs(TWINS) do
    local a, b = bags[first], bags[second]

    if a and b and a.link == b.link and a.bag == b.bag and a.slot == b.slot then
      bags[a.more >= b.more and second or first] = nil
    end
  end

  return bags
end

-- weapons and what's held next to them: which places they go into
local ARMS = { INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
  INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 } }
local SOON = 5                          -- levels until you can wear it, that's still worth keeping

-- The gear in your bags that takes an affix, as Gear.Worn gives it, with bag and at = where it is, and goes = the place on the body that it's for. The best first.
function Gear.Bagged()
  local list = {}

  for bag = 0, 4 do
    for at = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, at)
      local kind = select(9, GetItemInfo(link or 0)) or ""
      local goes = (FITS[kind] or ARMS[kind] or {})[1]
      local one = goes and Piece(link, (GetContainerItemInfo(bag, at)))

      if one and one.quality >= RARE then
        one.bag, one.at, one.goes, one.empty = bag, at, goes, 0
        list[#list + 1] = one
      end
    end
  end

  table.sort(list, function(a, b)
    if a.quality ~= b.quality then
      return a.quality > b.quality
    elseif a.level ~= b.level then
      return a.level > b.level
    end

    return a.bag * 100 + a.at < b.bag * 100 + b.at
  end)

  return list
end

-- Can somebody else have this piece of Gear.Bagged? Not when it's bound to you. Only its tooltip says so.
local KEPT = { "ITEM_SOULBOUND", "ITEM_BIND_ON_PICKUP", "ITEM_BIND_QUEST", "ITEM_BIND_TO_ACCOUNT", "ITEM_ACCOUNTBOUND", "ITEM_CONJURED" }
local gives, givesAt = {}, 0            -- "bag:place:link" -> true or false, and since when that's known

function Gear.Gives(piece)
  local key = format("%d:%d:%s", piece.bag, piece.at, piece.link)

  if GetTime() - givesAt > 10 then
    gives, givesAt = {}, GetTime()
  end

  if gives[key] == nil then
    local lines = BN.TipLines(function(tip) tip:SetBagItem(piece.bag, piece.at) end)

    -- the game doesn't know the thing yet
    if not lines[1] then
      return false
    end

    gives[key] = true

    for _, line in ipairs(lines) do
      for _, name in ipairs(KEPT) do
        gives[key] = gives[key] and not (_G[name] and line == _G[name])
      end
    end
  end

  return gives[key]
end

-- How good what you wear there is, by the game's level of items. An off hand next to a two-handed weapon isn't empty.
local function LevelAt(place)
  local now = Gear.Worn(place)
  local main = place == 17 and not now and Gear.Worn(16)

  return now and now.level or main and main.kind == "INVTYPE_2HWEAPON" and main.level or 0
end

-- What a vendor shouldn't get: for every place the one thing in your bags with the highest level, when that's higher than what you wear. With a build its stats decide about armor.
-- The number of an item -> true
function Gear.Upgrades()
  local build, best, keep = BN.Build(), {}, {}
  local knows = build and build.class == BN.class and #build.stats > 0
  local wears = build and build.armor or BN.WornArmor()

  for _, piece in pairs(knows and Gear.Better(build) or {}) do
    keep[tonumber(match(piece.link, "item:(%d+)"))] = true
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local _, _, quality, level, needs, _, _, _, kind = GetItemInfo(link or 0)
      local armor = link and BN.ArmorOf(link)

      if link and (quality or 0) > 1 and (needs or 0) <= UnitLevel("player") + SOON and (not armor or not wears or armor == wears or not (build and build.armor) and BN.Heavier(armor, wears)) then
        for _, place in ipairs(ARMS[kind or ""] or not knows and FITS[kind or ""] or {}) do
          if (level or 0) > LevelAt(place) and (not best[place] or level > best[place].level) then
            local _, red = BN.TipLines(function(tip) tip:SetBagItem(bag, slot) end)

            if not red or (needs or 0) > UnitLevel("player") then
              best[place] = { id = tonumber(match(link, "item:(%d+)")), level = level }
            end
          end
        end
      end
    end
  end

  for _, one in pairs(best) do
    keep[one.id] = true
  end

  return keep
end

function Gear.Wear(piece, slot)
  if UnitAffectingCombat("player") then
    return false, "Not during a fight."
  elseif GetContainerItemLink(piece.bag, piece.slot) ~= piece.link then
    return false, "It isn't there any more."
  elseif BN.GearLock.On() then
    BN.GearLock.Try(piece.bag, piece.slot, slot)

    return true
  end

  PickupContainerItem(piece.bag, piece.slot)
  PickupInventoryItem(slot)
  Gear.Forget()

  return true
end

-- An affix for a piece that you wear: { family, name, what, sort, rank = the one that you know, spell, cost, right = it's there, full = and as good as it gets, now = its
-- rank there }, or nil
local function Wish(family, worn)
  local affix = family and BN.Affix(family)

  if not affix then
    return nil
  end

  local known = BN.LearnedAffix(family)
  local rank = known and type(affix.ranks[known]) == "table" and affix.ranks[known] or nil
  local now = worn and worn.affix == family and worn.rank or 0

  return { family = family, name = affix.name, what = affix.what, sort = affix.sort, rank = known, spell = rank and rank.spellId, cost = rank and tonumber(rank.applyCost) or 0, right = now > 0,
    full = now >= TOP, now = now }
end

-- one affix in one place, for Gear.CanPut and Gear.Put
function Gear.For(family, slot)
  local affix = Wish(family, Gear.Worn(slot))

  return affix and { slot = slot, worn = Gear.Worn(slot), affix = affix } or nil
end

-- the same for a piece in your bags
function Gear.On(family, piece)
  local affix = piece and Wish(family, piece)

  return affix and { slot = piece.goes, worn = piece, affix = affix } or nil
end

-- Where the server finds it: what you wear is one bag for it, the backpack is a part of that, and it counts the places in the others from 0.
function Gear.Spot(one)
  local bag, at = one.worn.bag, one.worn.at

  if not bag then
    return BODY, one.slot - 1
  end

  return bag == 0 and BODY or 18 + bag, bag == 0 and 22 + at or at - 1
end

-- is it still where it was? Nothing else must get the affix, or be gone.
function Gear.Still(one)
  local bag = one.worn.bag

  return (bag and GetContainerItemLink(bag, one.worn.at) or not bag and GetInventoryItemLink("player", one.slot)) == one.worn.link
end

-- What a build wants in a place, and what's missing: { place, worn, others, top, gem = { id, name }, better, affix = { family, name, what, sort, rank = the
-- rank that you know, spell, cost, right = it's there, full = and as good as it gets }, todo = { words, ... } }
function Gear.Look(build, slot, plan)
  local _, place = PlaceOf(slot)
  local one = { slot = slot, place = place, worn = Gear.Worn(slot), todo = {} }

  one.others, one.top = Gear.Others(build, slot)
  one.better = Gear.Better(build)[slot]

  if one.better then
    one.todo[#one.todo + 1] = "a better one in your bags"
  end

  -- the enchant that's most common there
  for _, other in ipairs(one.others) do
    if other.enchant and other.enchant ~= 0 and not one.enchant then
      one.enchant, one.enchantItem = other.enchant, other.item
    end
  end

  if one.worn and one.enchant and one.worn.enchant == 0 then
    one.todo[#one.todo + 1] = "no enchant"
  end

  for _, key in ipairs(build.stats) do
    if GEMS[key] and not one.gem then
      one.gem = { GEMS[key], (GetItemInfo(GEMS[key])) or GEM_NAMES[GEMS[key]] }
    end
  end

  if one.worn and one.worn.empty > 0 then
    one.todo[#one.todo + 1] = BN.Plural(one.worn.empty, "empty socket")
  end

  one.affix = Wish((plan or Gear.Plan(build))[slot], one.worn)

  if one.affix then
    local now, known = one.affix.now, one.affix.rank

    if now < TOP and (known or 0) > now then
      one.todo[#one.todo + 1] = "affix learned"
    elseif now == 0 then
      one.todo[#one.todo + 1] = "affix not learned"
    elseif now < TOP then
      one.todo[#one.todo + 1] = "affix only rank " .. (BN.ROMAN[now] or now)
    end
  end

  return one
end

-- all places with what's missing: a list of Looks, and in how many there's something to do
function Gear.All(build)
  local list, count, plan = {}, 0, Gear.Plan(build)

  for _, place in ipairs(PLACES) do
    local one = Gear.Look(build, place[1], plan)

    list[#list + 1], count = one, count + (one.todo[1] and 1 or 0)
  end

  return list, count
end

-- Putting an affix on something that you wear. The server does it next to an Enchanted Anvil, or anywhere with the portable one from Ebonhold's shop.

function Gear.CanPut(one)
  local affix, piece = one.affix, one.worn

  if not affix or not affix.spell then
    return false, "You haven't learned this affix yet. Learn it from old gear that has it, in the Toolbelt."
  elseif not piece then
    return false, "You wear nothing there."
  elseif piece.quality < RARE then
    return false, "Affixes only go on gear that's rare or better."
  elseif affix.full or affix.right and affix.now >= (affix.rank or 0) then
    return false, "It's on there already."
  elseif piece.foreign then
    return false, "This piece has one of the game's own endings, so no affix goes on it."
  elseif not BN.CanPay(affix.cost) then
    return false, "You don't have enough gold for it."
  elseif not BN.Belt.CanSalvage() then
    return false, Gear.ANVIL
  end

  return true
end

function Gear.Putting()
  return job or round
end

-- most: what else needs gold right after this, so that one trip to the bank is enough
function Gear.Put(one, most)
  local ok, why = Gear.CanPut(one)

  if job or not ok then
    return false, why or "One moment, the last one is still going."
  end

  local mine = { slot = one.slot, name = one.affix.name, at = GetTime(), paying = true }

  job = mine
  BN.Pay(one.affix.cost, max(most or 0, one.affix.cost), function(paid)
    if job ~= mine then
      return
    end

    mine.paying, mine.at = nil, GetTime()

    if paid and not Gear.Still(one) then
      mine.why = "it isn't where it was any more."
    elseif paid then
      BN.Call(_G.ExtractionService.RequestApplyAffix, one.affix.spell, Gear.Spot(one))
    else
      mine.why = "there's not enough gold."
    end
  end)

  return true
end

-- the same with a question before it
function Gear.AskPut(one)
  local ok, why = Gear.CanPut(one)

  if not ok then
    BN.Say(why)
    return
  end

  local affix, old = one.affix, one.worn.affix
  local build = BN.Build()
  local wish = build and not one.worn.bag and Gear.Plan(build)[one.slot]
  -- whoever puts something else there should know it
  local other = wish and wish ~= affix.family and BN.Affix(wish)

  BN.UI.Ask({ "enhance", "Enhance this item?" }, format("%s goes on your %s for %s.%s", BN.Kind(affix.sort, affix.name .. " " .. (BN.ROMAN[affix.rank] or affix.rank)), one.worn.name, BN.Money(affix.cost), old and
    old ~= affix.family and format(" It takes the place of %s.", (BN.Affix(old) or {}).name or "the old one") or "") .. (other and " " .. BN.UI.EMBER .. BN.Speak("Your build has %s there.", other.name) .. "|r" or ""), "Enhance it", function()
      local done, no = Gear.Put(one)

      if not done then
        BN.Say(no)
      end
    end, "Not now")
end

-- Everything that a build wants and you've learned at rank V, but that isn't on the piece yet where the build has it, as Gear.For gives it: { one, ... }, and what all of it costs. Lower ranks are only
-- put on one by one, by hand.
function Gear.Ready(build)
  local list, plan, sum, times = {}, Gear.Plan(build), 0, {}

  for _, family in pairs(plan) do
    times[family] = (times[family] or 0) + 1
  end

  local function Goes(slot)
    local one = plan[slot] and Gear.For(plan[slot], slot)
    local piece, affix = one and one.worn, one and one.affix

    return piece and affix.spell and affix.rank == TOP and affix.now < TOP and Able(piece) and one or nil
  end

  -- An affix that's on another piece already, where the build has one that you don't know yet: it stays there until you do. Otherwise you'd pay for the same thing twice.
  local function Stays(family, slot)
    local count = 0

    for _, place in ipairs(PLACES) do
      local piece = place[1] ~= slot and Gear.Worn(place[1])

      count = count + (piece and piece.affix == family and piece.rank >= TOP and not Goes(place[1]) and 1 or 0)
    end

    return count >= times[family]
  end

  for _, place in ipairs(PLACES) do
    local one = Goes(place[1])

    if one and not Stays(one.affix.family, one.slot) then
      list[#list + 1], sum = one, sum + one.affix.cost
    end
  end

  return list, sum
end

-- the round is over: how many are on, and what has stopped it
local function Finish(why)
  local one = round

  round = nil
  BN.Say(why and "%s on now. %s" or "%s on now.", BN.Plural(one.done, "affix is", "affixes are"), why)
  BN.Changed()
end

local function Next()
  local rest = 0

  round.at, round.rest = round.at + 1, nil

  for index = round.at, #round.list do
    rest = rest + round.list[index].affix.cost
  end

  local old = round.list[round.at]

  if not old then
    return Finish(round.moved and BN.Speak("%s isn't where it was any more.", round.moved))
  end

  -- what you wear may have changed since the click, and so may your bags
  local one = old.worn.bag and old or Gear.For(old.affix.family, old.slot)

  if not one or not one.worn or one.worn.link ~= old.worn.link or not Gear.Still(one) then
    round.moved = round.moved or old.worn.bag and old.worn.name
    return Next()
  end

  local ok, why = Gear.Put(one, rest)

  if not ok then
    Finish(why)
  end
end

function Gear.PutAll(list)
  if not Gear.Putting() and list[1] then
    round = { list = list, at = 0, done = 0 }
    Next()
  end
end

-- the one that's going on right now is still finished
function Gear.StopAll()
  if round then
    round.list = { unpack(round.list, 1, round.at) }
  end
end

-- how far the round is: which one it's at, and of how many. nil when there's none.
function Gear.Round()
  if round then
    return min(round.at, #round.list), #round.list
  end
end

-- the same with a question before it that names all of them
function Gear.AskAll(build)
  local list, sum = Gear.Ready(build)
  local lines = {}

  if not list[1] then
    return
  elseif not BN.Belt.CanSalvage() then
    return BN.Say(Gear.ANVIL)
  elseif not BN.CanPay(list[1].affix.cost) then
    return BN.Say("You don't have enough gold for it.")
  end

  for index, one in ipairs(list) do
    local old = one.worn.affix and one.worn.affix ~= one.affix.family and BN.Affix(one.worn.affix)

    lines[index] = BN.Tongue(Gear.PlaceName(one.slot)) .. ": " .. BN.Kind(one.affix.sort, one.affix.name .. " " .. (BN.ROMAN[one.affix.rank] or one.affix.rank))
      .. (old and BN.UI.GREY .. ", " .. BN.Tongue("instead of") .. " " .. old.name .. "|r" or "")
  end

  -- so that one can hold it next to the build
  local how = build.spots and "Each piece gets the affix that your build has on the same one:" or "Nobody has seen which piece of this build has which affix, so each one goes where it fits best:"

  BN.UI.Ask({ "enhance", #list == 1 and "Enhance this item?" or format("Enhance %d items?", #list) }, BN.Tongue(how) .. "\n\n" .. table.concat(lines, "\n") .. "\n\n" .. BN.Speak("All of it costs %s.", BN.Money(sum))
    .. (BN.CanPay(sum) and "" or " " .. BN.Tongue("You don't have that much, so I do as many as it's enough for.")), "Enhance them", function() Gear.PutAll(list) end, "Not now")
end

-- The same for pieces in your bags that go to somebody else. list: what Gear.On gives
function Gear.AskGive(list)
  local lines, sum, loses = {}, 0, false

  if not list[1] or Gear.Putting() then
    return
  end

  for index, one in ipairs(list) do
    local ok, why = Gear.CanPut(one)
    local old = one.worn.affix and one.worn.affix ~= one.affix.family and BN.Affix(one.worn.affix)

    if not ok then
      return BN.Say(why)
    end

    sum, loses = sum + one.affix.cost, loses or old ~= nil and old ~= false
    lines[index] = one.worn.name .. ": " .. BN.Kind(one.affix.sort, one.affix.name .. " " .. (BN.ROMAN[one.affix.rank] or one.affix.rank))
      .. (old and BN.UI.EMBER .. ", " .. BN.Tongue("instead of") .. " " .. old.name .. " " .. (BN.ROMAN[one.worn.rank] or one.worn.rank) .. "|r" or "")
  end

  -- an affix that's lost is asked about every time
  BN.UI.Ask({ not loses and "give", #list == 1 and "Enhance this item?" or format("Enhance %d items?", #list) }, table.concat(lines, "\n") .. "\n\n" .. BN.Speak("All of it costs %s.", BN.Money(sum))
    .. (BN.CanPay(sum) and "" or " " .. BN.Tongue("You don't have that much, so I do as many as it's enough for.")), #list == 1 and "Enhance it" or "Enhance them", function() Gear.PutAll(list) end, "Not now")
end

-- Lays pieces from your bags into the open trade, as many as there's room for. Nothing is traded before you accept it in the game's own window. How many it was.
local ROOM = 6                          -- the seventh place of the game's window isn't traded

function Gear.Trade(list)
  local place, count = 1, 0

  if not TradeFrame or not TradeFrame:IsShown() or CursorHasItem() then
    return 0
  end

  for _, piece in ipairs(list) do
    while place <= ROOM and GetTradePlayerItemLink(place) do
      place = place + 1
    end

    if place <= ROOM and GetContainerItemLink(piece.bag, piece.at) == piece.link and not select(3, GetContainerItemInfo(piece.bag, piece.at)) then
      PickupContainerItem(piece.bag, piece.at)

      if CursorHasItem() then
        ClickTradeButton(place)
        place, count = place + 1, count + 1
      end
    end
  end

  return count
end

local function Watch()
  if round and not job and round.rest and GetTime() >= round.rest then
    return Next()
  elseif not job or job.paying and GetTime() - job.at < BANK then
    return
  end

  if job.done or job.why or GetTime() - job.at > PATIENCE then
    local one = job

    job = nil
    Gear.Forget()

    if round and one.done then
      -- the game needs a moment until it knows what you wear now
      round.done, round.rest = round.done + 1, GetTime() + 0.5
    elseif round then
      Finish(BN.Speak("%s isn't on: %s", one.name, BN.Tongue(one.why or "the server hasn't answered.")))
    else
      BN.Say(one.done and "%s is on now." or "%s isn't on: %s", one.name, one.why or "the server hasn't answered.")
    end

    BN.Changed()
  end
end

-- Gear in the code of a build: "slot.item.enchant.gem.gem.gem", empty ones at the end aren't written. In a build it's slot -> { item, enchant, gems... }

function Gear.Write(gear)
  local parts = {}

  for _, place in ipairs(PLACES) do
    local piece = gear and gear[place[1]]

    if piece then
      local text = BN.Pack(place[1])

      for index = 1, 5 do
        text = text .. "." .. ((piece[index] or 0) > 0 and BN.Pack(piece[index]) or "")
      end

      parts[#parts + 1] = (gsub(text, "%.+$", ""))
    end
  end

  return table.concat(parts, ",")
end

function Gear.Read(text)
  local gear, any = {}, false

  for one in gmatch(text or "", "[^,]+") do
    local numbers = {}

    for part in gmatch(one .. ".", "([^%.]*)%.") do
      numbers[#numbers + 1] = part ~= "" and BN.Unpack(part) or 0
    end

    if PlaceOf(numbers[1]) and (numbers[2] or 0) > 0 and numbers[2] < 1e8 then
      gear[numbers[1]], any = { numbers[2], numbers[3] or 0, numbers[4], numbers[5], numbers[6] }, true
    end
  end

  return any and gear or nil
end

-- such a table from anywhere in order, or nil when there's nothing in it
function Gear.Mend(gear)
  return type(gear) == "table" and Gear.Read(Gear.Write(gear)) or nil
end

-- what you wear right now
function Gear.Mine()
  local gear = {}

  for _, place in ipairs(PLACES) do
    local one = Gear.Worn(place[1])

    if one then
      gear[place[1]] = { one.id, one.enchant, unpack(one.gems) }
    end
  end

  return Gear.Mend(gear)
end

-- the middle of the levels of what you wear
function Gear.Level()
  local sum, count = 0, 0

  for _, place in ipairs(PLACES) do
    local one = Gear.Worn(place[1])

    if one then
      sum, count = sum + one.level, count + 1
    end
  end

  return count > 0 and floor(sum / count + 0.5) or 0
end

BN.Start(function()
  local UI = _G.ExtractionUI

  if type(UI) == "table" and type(UI.OnApplySuccess) == "function" and type(UI.OnApplyFail) == "function" then
    hooksecurefunc(UI, "OnApplySuccess", function()
      if job then
        job.done = true
      end
    end)
    hooksecurefunc(UI, "OnApplyFail", function(reason)
      if job then
        job.why = lower(type(reason) == "string" and reason ~= "" and reason or "it didn't work.")
      end
    end)
  end

  BN.Every(0.2, Watch)
end)

for _, event in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE", "SOCKET_INFO_UPDATE" }) do
  BN.On(event, Gear.Forget)
end
