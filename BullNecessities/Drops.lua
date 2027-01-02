-- Where affixes drop, on which Torment and how often. The numbers are those of Ebonhold's own player guide (December 2026). It doesn't say which raids have which affix of a class: each specialization
-- has six of them, and they come in the order of Ebonhold's releases, with the Wrath dungeons last. The bosses that they're named after say the same: Garr, the Iron Council, Hakkar, and so on.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format, find, gsub, lower, match = string.format, string.find, string.gsub, string.lower, string.match

local TOP = 10                          -- beyond this Torment nothing changes any more
-- percent of all items that have an affix for every class: on Normal, and on Torment I to X
local EVERY = { 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55 }
-- so many items more a boss drops then, and by so much their item level is higher
local MORE = { 0, 0.3, 0.6, 0.9, 1.2, 1.5, 1.8, 2.1, 2.4, 2.7, 3 }
local HIGHER = { 0, 7, 7, 7, 13, 13, 13, 13, 20, 20, 26 }
-- Percent of all items that have one for a class, in raids and in Wrath dungeons: one of thirty, one for each specialization. And one of the two rare ones for everyone.
local RAID, NORTH, RARE, SPECS = 1, 0.5, 0.5, 30
local FIVE = 0.06                       -- so many of them are rank V. The others: 40% I, 25% II, 18% III, 11% IV
local SIX = 6                           -- affixes that each specialization has
-- the raids of each release, and the item level of what drops there on Normal
local RAIDS = { { 533, 616, 615, 532, 565, 544, 409 }, { 603, 548, 550, 469 }, { 249, 568, 309 }, { 631, 534, 564, 509, 531 }, { 724, 580 } }
local ITEMS = { 213, 226, 239, 252, 265 }
-- the dungeons that have the ones for a class
local DUNGEONS = { 574, 576, 601, 619, 600, 608, 604, 599, 602, 575, 578, 632, 658 }
local ALONE = { wisdom_of_the_ages = true, swift_rider = true }
-- where on the body, and which kinds of affixes go there (Gear.lua)
local PLACES = { { "a weapon or shield", "1" }, { "boots", "25" }, { "a necklace or ring", "13" }, { "a hat, shoulders, chest, belt, legs, bracers or cloak", "24" }, { "gloves", "14" } }

local Drops = {}

BN.Drops = Drops
Drops.RAIDS = RAIDS                     -- also for the World Tour, see Folders.lua

local place, placeFrom                  -- family -> its place among the six of its specialization
local crowd                             -- how many affixes for everyone can be on such an item
local things = {}                       -- family -> thing for Moo's Farm
local chosen                            -- the Torment that you look at, nil for yours

-- which one of the six of its specialization it is, or nil
local function Place(affix)
  local all = BN.Affixes()

  if placeFrom ~= all then
    local specs = {}

    place, placeFrom, crowd = {}, all, {}

    for _, one in ipairs(all) do
      if one.classes ~= 0 then
        local key = one.classes .. one.spec

        specs[key] = specs[key] or {}
        table.insert(specs[key], one)
      elseif not ALONE[one.key] then
        for index, where in ipairs(PLACES) do
          crowd[index] = (crowd[index] or 0) + (find(where[2], tostring(one.sort), 1, true) and 1 or 0)
        end
      end
    end

    for _, list in pairs(specs) do
      table.sort(list, function(a, b) return a.family < b.family end)

      for index, one in ipairs(#list == SIX and list or {}) do
        place[one.family] = index
      end
    end
  end

  return place[affix.family]
end

-- What kind of drop it is: "raid" and the number of the release, "north" for the Wrath dungeons, "rare" for the two rare ones, "every" for the others that everyone can use, or nil when
-- nobody knows
function Drops.Kind(affix)
  local index = Place(affix)

  if affix.classes == 0 then
    return ALONE[affix.key] and "rare" or "every"
  elseif index then
    return index < SIX and "raid" or "north", index < SIX and index or nil
  end
end

-- the Torment that the numbers are for: the one that you've picked, or yours
function Drops.Torment()
  return min(TOP, chosen or BN.Healer.Torment() or 0)
end

function Drops.SetTorment(torment)
  chosen = torment
end

-- what changes with a Torment: percent of all items that have one for everyone, how many items more a boss drops, and how much higher their item level is
function Drops.Row(torment)
  local index = min(TOP, torment) + 1

  return EVERY[index], MORE[index], HIGHER[index]
end

-- How likely one item has it, at any rank and at rank V. For those that everyone can use it's the kind of item that has it most often, and its name comes third.
function Drops.Chance(affix, torment)
  local kind = Drops.Kind(affix)
  local chance, what = kind == "raid" and RAID / SPECS or kind == "north" and NORTH / SPECS or kind == "rare" and RARE or 0, nil

  if kind == "every" then
    for index, where in ipairs(PLACES) do
      local one = find(where[2], tostring(affix.sort), 1, true) and crowd[index] > 0 and Drops.Row(torment) / crowd[index] or 0

      if one > chance then
        chance, what = one, where[1]
      end
    end
  end

  return chance / 100, chance / 100 * FIVE, what
end

-- "1 in 3,000", with two digits that count
function Drops.Words(chance)
  if chance <= 0 then
    return "?"
  end

  local one = 1 / chance
  local step = 10 ^ max(0, floor(math.log10(one)) - 1)

  return format("1 in %s", BN.Number(floor(one / step + 0.5) * step))
end

-- who can use it: "Fury Warrior", or "everyone"
function Drops.Who(affix)
  local class = BN.AffixClass(affix)

  return class and format("%s%s", affix.spec ~= "" and affix.spec .. " " or "", BN.CLASSES[class]) or "everyone"
end

-- where in one line, for a tooltip
function Drops.Line(affix)
  local kind, release = Drops.Kind(affix)
  local any, five = Drops.Chance(affix, Drops.Torment())

  if not kind then
    return nil
  elseif kind == "every" then
    return format("Drops on any gear, best on Torment X. Moo's Farm knows how often.")
  end

  return format("Drops %s: %s items, rank V %s.", kind == "raid" and BN.Speak("in raids of release %d", release) or kind == "north" and BN.Tongue("in Wrath dungeons") or BN.Tongue("on any gear"),
    Drops.Words(any), Drops.Words(five))
end

-- the bosses of a raid or dungeon as Ebonhold's journal has them: the place, and their names
local function Journal(number)
  for _, kind in ipairs({ "raids", "dungeons" }) do
    for _, one in ipairs(BN.Part("JournalData", kind) or {}) do
      if type(one) == "table" and tonumber(one.map) == number then
        local names = {}

        for _, boss in ipairs(type(one.bosses) == "table" and one.bosses or {}) do
          names[#names + 1] = type(boss) == "table" and BN.BossName(boss.name) or nil
        end

        return one, names
      end
    end
  end
end

-- one line of the list: a raid or a dungeon, and any boss of it
local function Site(affix, number, release)
  local journal, names = Journal(number)
  local raid = BN.RAIDS[number]
  local dungeon = raid and { map = raid[2], x = raid[3], y = raid[4], name = raid[1], hint = raid[5], stone = BN.GATES[number] } or BN.Dungeon(number)

  release = journal and tonumber(journal.release) or release

  return (dungeon or journal) and { boss = "any boss", place = dungeon and dungeon.name or gsub(journal.name, "^[^:]+: ", ""), number = number, raid = raid ~= nil, release = release, dungeon = dungeon, names =
    names and names[1] and names or { "any boss" }, count = names and #names or 0, affix = affix, normal = 0.01, best = 0.01 } or nil
end

-- the guide for an affix, as Moo's Farm knows them from other things
function Drops.Thing(family)
  local affix = BN.Affix(tonumber(family) or -1)
  local thing = affix and things[affix.family]

  if affix and not thing then
    local kind, release = Drops.Kind(affix)

    thing = { id = "affix:" .. affix.family, affix = affix, name = affix.name, icon = affix.icon, places = {}, bosses = {}, kind = kind, release = release }

    for index, list in ipairs(RAIDS) do
      for _, number in ipairs(kind ~= "north" and (kind ~= "raid" or index == release) and list or {}) do
        thing.bosses[#thing.bosses + 1] = Site(affix, number, index)
      end
    end

    for _, number in ipairs(kind ~= "raid" and kind and DUNGEONS or {}) do
      thing.bosses[#thing.bosses + 1] = Site(affix, number)
    end

    -- as long as the journal isn't there it's asked again
    things[affix.family] = Journal(533) and thing or nil
  end

  return thing
end

-- the item level of what drops at a place on a Torment, or nil for a dungeon
function Drops.Level(site, torment)
  local base = site.raid and ITEMS[site.release or 0]

  return base and base + select(3, Drops.Row(torment)) or nil
end

local function Entry(affix, group)
  return { id = "affix:" .. affix.family, name = affix.name, affix = affix, icon = affix.icon, group = group, search = affix.what }
end

-- The groups for the list of Moo's Farm: what your build wants and you don't know at rank V, those of your class, and those for everyone
function Drops.Groups()
  local groups, build = {}, BN.Build()
  local wanted = { key = "affixbuild", title = "Affixes of your build", things = {} }
  local mine = { key = "affixclass", title = "Affixes of your class", things = {} }
  local every = { key = "affixes", title = "Affixes for everyone", things = {} }

  for _, family in ipairs(build and build.affixes or {}) do
    local affix = BN.Affix(family)

    if affix and (BN.LearnedAffix(family) or 0) < 5 then
      table.insert(wanted.things, Entry(affix, wanted))
    end
  end

  for _, affix in ipairs(BN.Affixes()) do
    if affix.classes == 0 then
      table.insert(every.things, Entry(affix, every))
    elseif BN.AffixFits(affix, BN.class) then
      table.insert(mine.things, Entry(affix, mine))
    end
  end

  -- by the place where they drop, the raids that are open first
  table.sort(mine.things, function(a, b) return a.affix.family < b.affix.family end)

  for _, group in ipairs({ wanted, mine, every }) do
    groups[#groups + 1] = group.things[1] and group or nil
  end

  return groups
end

-- how many things in your bags have it: those with rank V, and the best rank of all of them
function Drops.InBags(id)
  local family, count, best = tonumber(match(id, "%d+")), 0, 0
  local data = BN.Part("AffixDatabase", "byEnchant")

  for bag = 0, type(data) == "table" and 4 or -1 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local number = tonumber(match(GetContainerItemLink(bag, slot) or "", "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)"))
      local one = number and data[number]

      if type(one) == "table" and one.familyId == family then
        count, best = count + (one.rank >= 5 and 1 or 0), max(best, one.rank)
      end
    end
  end

  return count, best
end
