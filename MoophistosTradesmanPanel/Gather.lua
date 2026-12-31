-- The professions that have no recipes: herbalism, skinning and fishing, with what they find, how much skill it takes and where that is. And for all fourteen of them what they're good for and who
-- teaches them, for somebody who doesn't have them yet. The waters and the teachers come from AzerothCore's database (GPL-2.0), see data_fish.py, and the places from Places.lua.

local _, TP = ...

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local STEP = 25                         -- so much skill above what a thing takes, and it gives fewer points: always, often, now and then, never

-- { its name here, the spell that somebody has who knows it, icon, the group of its things in Reagents.lua }
local FINDERS = {
  { "herbalism", 2383, "INV_Misc_Flower_02", "herb" }, { "skinning", 8613, "INV_Misc_Pelt_Wolf_01", "leather" }, { "fishing", 7620, "Trade_Fishing" },
}
-- the one skill whose name isn't the name of a spell
local HERBALISM = { deDE = "Kr\195\164uterkunde", frFR = "Herboristerie", esES = "Herborister\195\173a", esMX = "Herborister\195\173a" }

-- how much herbalism a herb takes
local HERBS = {
  [2447] = 1, [765] = 1, [2449] = 15, [785] = 50, [2450] = 70, [3820] = 85, [2453] = 100, [3355] = 115, [3369] = 120, [3356] = 125, [3357] = 150, [3818] = 160, [3821] = 170, [3358] = 185,
  [3819] = 195, [4625] = 205, [8831] = 210, [8836] = 220, [8838] = 230, [8839] = 235, [8845] = 245, [8846] = 250, [13464] = 260, [13463] = 270, [13465] = 280, [13466] = 285, [13467] = 290,
  [13468] = 300, [22785] = 300, [22786] = 315, [22787] = 325, [22789] = 325, [22791] = 350, [22792] = 365, [22793] = 375, [36901] = 350, [37921] = 350, [39970] = 360, [36904] = 375, [36907] = 385,
  [36903] = 400, [36905] = 425, [36906] = 435, [36908] = 450,
}

-- Where to fish: with so much skill none gets away, the zone, and what bites there most
local WATERS = {
  { 25, "Azuremyst Isle", 6303 },
  { 25, "Dun Morogh", 6291, 6289 },
  { 25, "Durotar", 6303 },
  { 25, "Elwynn Forest", 6291, 6289 },
  { 25, "Eversong Woods", 6303 },
  { 25, "Mulgore", 6291, 6289 },
  { 25, "Teldrassil", 6291, 6289 },
  { 25, "Tirisfal Glades", 6291, 6289, 6299 },
  { 75, "Bloodmyst Isle", 6361, 6303, 6358 },
  { 75, "Darkshore", 6361, 12238, 6303, 6358 },
  { 75, "Ghostlands", 6361, 6303, 6358 },
  { 75, "Loch Modan", 6289, 6308, 6317, 6291 },
  { 75, "Silverpine Forest", 6291, 6289, 6299 },
  { 75, "The Barrens", 6361, 6303, 6358 },
  { 75, "Westfall", 6289, 6308, 6291 },
  { 150, "Ashenvale", 6308, 6289 },
  { 150, "Duskwood", 6308, 6289 },
  { 150, "Hillsbrad Foothills", 6308, 6289 },
  { 150, "Redridge Mountains", 6308, 6289 },
  { 150, "Stonetalon Mountains", 6308, 6289 },
  { 150, "Wetlands", 6308, 6289 },
  { 225, "Alterac Mountains", 8365, 6308 },
  { 225, "Arathi Highlands", 8365, 6308 },
  { 225, "Desolace", 8365, 6308 },
  { 225, "Dustwallow Marsh", 8365, 6308 },
  { 225, "Stranglethorn Vale", 8365, 6308 },
  { 225, "Swamp of Sorrows", 8365, 6308 },
  { 225, "Thousand Needles", 8365, 6308 },
  { 300, "Azshara", 13758, 13759, 13760, 6358 },
  { 300, "Felwood", 13758, 13759, 13760, 6358 },
  { 300, "Feralas", 13758, 13759, 13760, 6358 },
  { 300, "Moonglade", 13758, 13759, 13760, 6358 },
  { 300, "Tanaris", 13422, 13754, 13755, 13756 },
  { 300, "The Hinterlands", 13758, 13759, 13760, 6358 },
  { 300, "Un'Goro Crater", 13758, 13759, 13760, 6358 },
  { 300, "Western Plaguelands", 13758, 13759, 13760, 6358 },
  { 375, "Hellfire Peninsula", 27422 },
  { 400, "Zangarmarsh", 27422, 27425, 27429 },
  { 425, "Burning Steppes", 13889, 13759, 13760, 13890 },
  { 425, "Deadwind Pass", 27422, 33823, 33824 },
  { 425, "Eastern Plaguelands", 13889, 13759, 13760, 13890 },
  { 425, "Silithus", 13889, 13759, 13760, 13890 },
  { 425, "Winterspring", 13889, 13759, 13760, 13890 },
  { 450, "Isle of Quel'Danas", 35285, 24476 },
  { 450, "Terokkar Forest", 27422, 27438, 27425 },
  { 475, "Borean Tundra", 41803, 41802, 41805, 36781 },
  { 475, "Dragonblight", 41808, 41806, 41807, 40199 },
  { 475, "Grizzly Hills", 41808, 41809, 41810, 40199 },
  { 475, "Howling Fjord", 41803, 41802, 41805, 36781 },
  { 475, "Nagrand", 27422, 27435, 27437 },
  { 475, "Netherstorm", 27422, 27435, 27437 },
  { 500, "Crystalsong Forest", 41808, 41814, 40199 },
  { 525, "Sholazar Basin", 41812, 41813, 40199 },
  { 525, "Wintergrasp", 41806, 41809, 41813 },
  { 575, "The Frozen Sea", 41803, 41800, 41801 },
}

local FISH = { [6289] = "Longjaw Mud Snapper", [6291] = "Brilliant Smallfish", [6299] = "Sickly Looking Fish", [6303] = "Slitherskin Mackerel", [6308] = "Bristle Whisker Catfish",
  [6317] = "Loch Frenzy", [6358] = "Oily Blackmouth", [6361] = "Rainbow Fin Albacore", [8365] = "Mithril Head Trout", [12238] = "Darkshore Grouper", [13422] = "Stonescale Eel",
  [13754] = "Glossy Mightfish", [13755] = "Winter Squid", [13756] = "Summer Bass", [13758] = "Redgill", [13759] = "Nightfin Snapper", [13760] = "Sunscale Salmon",
  [13889] = "Whitescale Salmon", [13890] = "Plated Armorfish", [24476] = "Jaggal Clam", [27422] = "Barbed Gill Trout", [27425] = "Spotted Feltail", [27429] = "Zangarian Sporefish",
  [27435] = "Figluster's Mudfish", [27437] = "Icefin Bluefish", [27438] = "Golden Darter", [33823] = "Bloodfin Catfish", [33824] = "Crescent-Tail Skullfish",
  [35285] = "Giant Sunfish", [36781] = "Darkwater Clam", [40199] = "Pygmy Suckerfish", [41800] = "Deep Sea Monsterbelly", [41801] = "Moonglow Cuttlefish",
  [41802] = "Imperial Manta Ray", [41803] = "Rockfin Grouper", [41805] = "Borean Man O' War", [41806] = "Musselback Sculpin", [41807] = "Dragonfin Angelfish",
  [41808] = "Bonescale Snapper", [41809] = "Glacial Salmon", [41810] = "Fangtooth Herring", [41812] = "Barrelhead Goby", [41813] = "Nettlefish", [41814] = "Glassfin Minnow",
}

-- What each of them is good for, which one goes well with it, and whether everybody can learn it on top of the two main ones. H, A: who teaches it in Orgrimmar or in Stormwind, and where he stands.
-- D: the one in Dalaran, who teaches everything from the first step on. DA: where the Alliance has another one there.
local ABOUT = {
  alchemy = { "Potions, elixirs and flasks out of herbs, and one transmute a day that brings good gold.", "herbalism", H = { "Yelmak", 56.8, 33.0 }, A = { "Lilyssia Nightbreeze", 55.7, 86.1 },
    D = { "Linzy Blackbolt", 42.6, 32.1 } },
  blacksmithing = { "Armor and weapons out of metal bars, and extra sockets for gems in your own bracers and gloves.", "mining", H = { "Saru Steelfury", 82.3, 23.0 }, A = { "Therum Deepforge", 63.7, 37.0 },
    D = { "Alard Schmied", 45.3, 27.7 } },
  enchanting = { "Takes magic gear apart and puts lasting bonuses onto other gear. Your old gear is the material, so it needs no second profession.", nil, H = { "Godan", 53.9, 38.7 },
    A = { "Lucan Cordell", 52.9, 74.5 }, D = { "Enchanter Nalthanis", 39.0, 39.8 } },
  engineering = { "Bombs, scopes, goggles and gadgets. A lot of it only works for engineers.", "mining", H = { "Roxxik", 76.2, 25.2 }, A = { "Lilliam Sparkspindle", 62.1, 30.3 },
    D = { "Timofey Oshenko", 38.4, 25.9 } },
  inscription = { "Glyphs for every class, and the best shoulder enchants for yourself. The ink is made of herbs.", "herbalism", H = { "Jo'mah", 56.0, 46.5 }, A = { "Catarina Stanford", 49.8, 74.8 },
    D = { "Professor Pallin", 41.6, 37.2 } },
  jewelcrafting = { "Cuts gems for sockets, and makes rings and necks. The gems come out of ore.", "mining", H = { "Kalinda", 90.3, 73.8, "Silvermoon City" }, A = { "Farii", 45.0, 24.4, "The Exodar" },
    D = { "Timothy Jones", 40.7, 35.4 } },
  leatherworking = { "Leather and mail armor, armor kits, leg armor and drums.", "skinning", H = { "Karolek", 62.8, 44.2 }, A = { "Simon Tanner", 71.7, 63.0 }, D = { "Diane Cannings", 34.7, 28.6 } },
  tailoring = { "Cloth armor, bags and spellthreads. The cloth drops from enemies, so it needs no second profession.", nil, H = { "Magar", 63.6, 49.9 }, A = { "Georgio Bolero", 53.1, 81.3 },
    D = { "Charles Worth", 36.1, 33.6 } },
  mining = { "Ore, stone and gems out of the ground, and the bars that are smelted from them. It sells well, and it makes you a bit tougher.", "blacksmithing", H = { "Makaru", 73.1, 26.1 },
    A = { "Gelman Stonehand", 59.3, 37.8 }, D = { "Jedidiah Handers", 41.5, 25.7 } },
  herbalism = { "Herbs from all over the world. They sell well, and it comes with a small spell that heals you.", "alchemy", H = { "Jandi", 55.6, 39.5 }, A = { "Tannysa", 54.3, 84.1 },
    D = { "Dorothy Egan", 42.9, 34.1 } },
  skinning = { "Leather from the beasts that you've killed anyway. It sells well, and it gives you a bit more crit.", "leatherworking", H = { "Thuwd", 63.4, 45.4 }, A = { "Maris Granger", 72.1, 62.2 },
    D = { "Derik Marks", 34.8, 28.2 } },
  cooking = { "Food that makes you stronger for a while.", "fishing", more = true, H = { "Zamja", 57.4, 54.0 }, A = { "Stephen Ryback", 78.2, 53.1 }, D = { "Awilo Lon'gomba", 70.0, 39.0 },
    DA = { "Katherine Lee", 40.6, 64.9 } },
  firstaid = { "Bandages out of cloth, so you can heal yourself after a fight.", nil, more = true, H = { "Arnok", 34.2, 84.6 }, A = { "Shaina Fuller", 53.0, 44.6 }, D = { "Olisarra the Kind", 36.6, 37.3 } },
  fishing = { "Fish for the cook, and something to do while you wait.", "cooking", more = true, H = { "Lumak", 69.8, 29.2 }, A = { "Arnold Leland", 55.0, 69.6 }, D = { "Marcia Chase", 53.0, 64.9 } },
}
-- the maps of those cities: file, continent
local CITIES = { ["Orgrimmar"] = { "Ogrimmar", 1 }, ["Stormwind City"] = { "Stormwind", 2 }, ["Silvermoon City"] = { "SilvermoonCity", 2 }, ["The Exodar"] = { "TheExodar", 1 }, ["Dalaran"] = { "Dalaran", 4 } }

local ORDER = { "alchemy", "blacksmithing", "enchanting", "engineering", "herbalism", "inscription", "jewelcrafting", "leatherworking", "mining", "skinning", "tailoring", "cooking", "firstaid", "fishing" }

local byName = {}

for _, one in ipairs(FINDERS) do
  byName[one[1]] = one
end

local function Title(one)
  return one[1] == "herbalism" and (HERBALISM[GetLocale()] or "Herbalism") or GetSpellInfo(one[2]) or one[1]
end

-- Those of the three that this character has: { name, title, icon, rank, top }
function TP.Finders()
  local list, ranks = {}, {}

  for index = 1, GetNumSkillLines and GetNumSkillLines() or 0 do
    local name, header, _, rank, _, _, top = GetSkillLineInfo(index)

    if name and not header then
      ranks[name] = { rank, top }
    end
  end

  for _, one in ipairs(FINDERS) do
    local spell, title = GetSpellInfo(one[2]), Title(one)
    local skill = ranks[title]

    -- a spell can only be asked for by its name when it's in your spellbook
    if skill or spell and GetSpellInfo(spell) then
      list[#list + 1] = { name = one[1], title = title, icon = one[3], rank = skill and skill[1] or nil, top = skill and skill[2] or nil }
    end
  end

  return list
end

-- is it one of the three?
function TP.IsFinder(name)
  return byName[name] ~= nil
end

-- what a click with a line in the hand casts
function TP.CastFishing()
  local spell = GetSpellInfo(7620)

  return spell and GetSpellInfo(spell) and "/cast " .. spell or nil
end

-- All professions that this character doesn't have: { name, title, icon }
function TP.UnknownTrades()
  local list, have = {}, {}

  for _, trades in ipairs({ TP.Trades(), TP.Finders() }) do
    for _, one in ipairs(trades) do
      have[one.name] = true
    end
  end

  for _, name in ipairs(ORDER) do
    if not have[name] then
      local one, trade = byName[name], TP.Trade(name)

      list[#list + 1] = { name = name, title = one and Title(one) or trade.title, icon = one and one[3] or trade[3] }
    end
  end

  return list
end

local function Titled(name)
  return byName[name] and Title(byName[name]) or TP.Trade(name) and TP.Trade(name).title or name
end

-- What to say to somebody who doesn't have it: { title, good = what it's good for, with = what goes well with it, room = can he learn it right now, teachers = { { name, city, x, y, file, continent }, ... } }
function TP.AboutTrade(name)
  local one = ABOUT[name]
  local alliance = UnitFactionGroup("player") == "Alliance"
  local free = select(2, UnitCharacterPoints("player"))
  local teachers = {}

  for index, who in ipairs({ alliance and one.A or one.H, alliance and one.DA or one.D }) do
    local city = who[4] or index == 2 and "Dalaran" or alliance and "Stormwind City" or "Orgrimmar"

    teachers[index] = { name = who[1], city = city, x = who[2], y = who[3], file = CITIES[city][1], continent = CITIES[city][2] }
  end

  return { title = Titled(name), good = one[1], with = one[2] and Titled(one[2]) or nil, more = one.more or false, room = one.more or free == nil or free > 0, free = free, teachers = teachers }
end

-- a beast's level -> the skill that it takes to skin it
local function Skins(level)
  return level <= 10 and 1 or level <= 20 and (level - 10) * 10 or level * 5
end

-- What one of the three finds, what takes the least skill first: { name, id, need, where = in words, worth = the thing that brings the most, zone = it's a water }
function TP.Finds(name)
  local list = {}

  if name == "fishing" then
    for _, water in ipairs(WATERS) do
      local names, best = {}, nil

      for index = 3, #water do
        local price = TP.Worth(water[index])

        names[#names + 1] = (TP.Thing(tostring(water[index])) or FISH[water[index]] or "?"):gsub("^Raw ", "")
        best = price and tonumber(price) and (not best or price > best[2]) and { water[index], price } or best
      end

      list[#list + 1] = { name = water[2], id = best and best[1] or water[3], need = water[1], where = table.concat(names, ", "), zone = true }
    end

    return list
  end

  for _, group in ipairs(TP.ReagentGroups()) do
    for _, thing in ipairs(group.key == byName[name][4] and group.things or {}) do
      local zones, seen, least = {}, {}, nil

      for _, place in ipairs(TP.ReagentPlaces(thing.id)) do
        least = place.low and (not least or place.low < least) and place.low or least

        if #zones < 3 and not seen[place.zone] then
          seen[place.zone], zones[#zones + 1] = true, place.zone
        end
      end

      local need = HERBS[thing.id] or name == "skinning" and least and Skins(least) or nil

      if need then
        list[#list + 1] = { name = thing.name, id = thing.id, need = need, where = table.concat(zones, ", ") }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.need ~= b.need then
      return a.need < b.need
    end

    return a.name < b.name
  end)

  return list
end

-- how good it still is for your skill: "red" when you can't do it yet, then "orange" a point every time, "yellow", "green" and "gray" none at all
function TP.FindColor(need, rank)
  if not rank or rank < need then
    return "red"
  end

  return rank < need + STEP and "orange" or rank < need + 2 * STEP and "yellow" or rank < need + 4 * STEP and "green" or "gray"
end
