-- Reagents: where to get them, and the ones that you track while you farm. Ebonhold's own ones come from its public item database (December 2026) and its
-- changelogs, the bosses from its journal in the game, and the places in the world from Places.lua. An addon that knows the way can lead you there.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local find, format, gmatch, gsub, lower, match = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match

local MOST = 8                          -- reagents that you can track at the same time
local NEWBIE = 30                       -- below this level nobody is sent into the home zones of the other side
local HOMES = {
  Alliance = { Elwynn = true, DunMorogh = true, Teldrassil = true, AzuremystIsle = true, BloodmystIsle = true, Westfall = true, LochModan = true, Darkshore = true },
  Horde = { Durotar = true, Mulgore = true, Tirisfal = true, EversongWoods = true, Ghostlands = true, Silverpine = true },
}
local EVERY = "Greedy Emissaries carry it, too, about one in six."

-- What only exists on Ebonhold. id -> { name, who gets or makes it, where from, what it's for, made = what it's made of }
local OWN = {
  [195000] = { "Tormented Ore", "Mining", "Six of ten veins have it while Torment is on: Cobalt, Saronite and Titanium in Northrend, Khorium and Rich Adamantite in Outland.",
    "Miners smelt it into Tormented Bars, jewelcrafters cut it into Tormented Shards." },
  [195008] = { "Tormented Herb", "Herbalism", "Six of ten herbs have it while Torment is on: all of Northrend's, and Netherbloom, Nightmare Vine, Mana Thistle and Netherdust Bush.",
    "Alchemists use it as it is, scribes mill it into Tormented Pigment." },
  [195004] = { "Tormented Hide", "Skinning", "Skin beasts in Northrend while Torment is on. Heroic dungeon bosses and raid bosses drop it, too, and for that nobody has to skin.",
    "Leatherworkers tan it into Tormented Leather." },
  [195006] = { "Tormented Cloth", nil, "While Torment is on, from enemies of level 77 and up that carry Frostweave, and from bosses. In Naxxramas that's two of ten.",
    "Tailors weave it into Bolts of Tormented Cloth." },
  [195012] = { "Tormented Meat", nil, "While Torment is on, from beasts in Northrend, about three of twenty, and from most enemies in raids.", "Cooks use it for Tormented food." },
  [195013] = { "Tormented Fish", "Fishing", "Fish in Northrend's open water while Torment is on. Dragonblight, Zul'Drak, The Storm Peaks and Icecrown have it for sure.", "Cooks use it for Tormented food." },
  [195011] = { "Tormented Essence", "Enchanting", "Disenchant gear of Torment quality, the pieces with a Torment number in their tooltip.", "Enchanters use it for their Torment recipes." },
  [195001] = { "Tormented Bar", "Mining", "Smelt Tormented Ore.", "Blacksmiths use it, and engineers make Tormented Components from it.", made = 195000 },
  [195002] = { "Tormented Component", "Engineering", "Make it from Tormented Bars.", "Engineers use it for their Torment recipes.", made = 195001 },
  [195003] = { "Tormented Shard", "Jewelcrafting", "Cut it from Tormented Ore.", "Jewelcrafters use it for their Torment recipes.", made = 195000 },
  [195005] = { "Tormented Leather", "Leatherworking", "Tan Tormented Hides.", "Leatherworkers use it for their Torment recipes.", made = 195004 },
  [195007] = { "Bolt of Tormented Cloth", "Tailoring", "Weave it from Tormented Cloth.", "Tailors use it for their Torment recipes.", made = 195006 },
  [195009] = { "Tormented Pigment", "Inscription", "Mill Tormented Herbs.", "Scribes make Tormented Ink from it.", made = 195008 },
  [195010] = { "Tormented Ink", "Inscription", "Make it from Tormented Pigment.", "Scribes use it for their Torment recipes and vellums.", made = 195009 },
}
local OWN_ORDER = { 195000, 195008, 195004, 195006, 195012, 195013, 195011, 195001, 195002, 195003, 195005, 195007, 195009, 195010 }

-- the orbs of the raids: name, the raids, who needs it
local ORBS = {
  { 195030, "Ashen Orb", "Naxxramas, Karazhan, Gruul's Lair, Magtheridon's Lair, Molten Core, the Eye of Eternity and the Obsidian Sanctum", "every crafting profession" },
  { 195031, "Cinder Orb", "Ulduar, Serpentshrine Cavern, Tempest Keep and Blackwing Lair", "blacksmiths, leatherworkers and tailors" },
  { 195032, "Smoldering Orb", "the Trial of the Crusader, Onyxia's Lair, Zul'Aman and Zul'Gurub", "blacksmiths, leatherworkers, tailors and engineers" },
  { 195033, "Blazing Orb", "Icecrown Citadel, Hyjal Summit, the Black Temple and the Temples of Ahn'Qiraj", "blacksmiths, leatherworkers and tailors" },
  { 195034, "Sunfire Orb", "the Ruby Sanctum and the Sunwell Plateau", "blacksmiths, leatherworkers, tailors and jewelcrafters" },
}

for _, orb in ipairs(ORBS) do
  OWN[orb[1]] = { orb[2], nil, format("Every boss in %s drops one, on Normal, too.", orb[3]), format("The gear of these raids: %s need it.", orb[4]) }
  OWN[orb[1] + 10] = { "Tormented " .. orb[2], nil, format("Every boss in %s drops one while Torment is on.", orb[3]), format("The Torment version of these raids' gear: %s need it.", orb[4]) }
end

-- What else the call board's profession contracts need, and no place above has: { item, name, who makes or finds it, where from, places like in Places.lua }. From AzerothCore's database, too.
local BOARD = {
  { 2886, "Crag Boar Rib", nil, nil, "27;5;7;100;16;460;637;Crag Boar" },
  { 2924, "Crocolisk Meat", nil, nil, "11;9;11;41.4;9;639;94;Dreadmaw Crocolisk", "4;9;11;41.4;9;350;263;Dreadmaw Crocolisk", "35;14;15;44;13;558;383;Loch Crocolisk", "40;25;26;6.9;7;173;267;Giant Wetlands Crocolisk" },
  { 4402, "Small Flame Sac", nil, nil, "40;24;27;9.6;16;645;427;Crimson Whelp~Flamesnorting Whelp~Lost Whelp", "38;34;36;9.6;13;140;617;Adolescent Whelp~Dreaming Whelp", "141;39;40;13.1;12;459;668;Searing Hatchling~Searing Whelp", "17;41;43;12.9;14;828;323;Scalding Whelp" },
  { 20424, "Sandworm Meat", nil, nil, "261;55;56;39;9;531;177;Dredge Striker" },
  { 2452, "Swiftthistle", "Herbalism", "It comes along when herbalists pick Mageroyal or Briarthorn." },
  { 22790, "Ancient Lichen", "Herbalism", "It only grows in dungeons of Outland, like the Slave Pens, the Underbog and the Steamvault." },
  { 39969, "Fire Seed", "Herbalism", "Herbalists pick it from Firethorn in the Borean Tundra, the same way as Fire Leaf." },
  { 39151, "Alabaster Pigment", "Inscription", "Mill Peacebloom, Silverleaf or Earthroot." },
  { 39334, "Dusky Pigment", "Inscription", "Mill Mageroyal, Briarthorn, Swiftthistle, Bruiseweed or Stranglekelp." },
  { 39338, "Golden Pigment", "Inscription", "Mill Wild Steelbloom, Grave Moss, Kingsblood or Liferoot." },
  { 39341, "Silvery Pigment", "Inscription", "Mill Golden Sansam, Dreamfoil, Mountain Silversage, Sorrowmoss or Icecap." },
  { 39342, "Nether Pigment", "Inscription", "Mill herbs from Outland." },
  { 39343, "Azure Pigment", "Inscription", "Mill herbs from Northrend." },
  { 2840, "Copper Bar", "Mining", "Smelt Copper Ore." },
  { 3576, "Tin Bar", "Mining", "Smelt Tin Ore." },
  { 2841, "Bronze Bar", "Mining", "Smelt a Copper Bar and a Tin Bar together." },
  { 3860, "Mithril Bar", "Mining", "Smelt Mithril Ore." },
  { 23445, "Fel Iron Bar", "Mining", "Smelt Fel Iron Ore, two for a bar." },
  { 23446, "Adamantite Bar", "Mining", "Smelt Adamantite Ore, two for a bar." },
  { 23077, "Blood Garnet", "Jewelcrafting", "Prospect Fel Iron Ore or Adamantite Ore." },
  { 38425, "Heavy Borean Leather", "Leatherworking", "Make it from six Borean Leather." },
  { 22452, "Primal Earth", nil, "Ten Motes of Earth turn into one with a right-click." },
  { 10938, "Lesser Magic Essence", "Enchanting", "Disenchant green gear with an item level up to 15." },
  { 10939, "Greater Magic Essence", "Enchanting", "Disenchant green gear with an item level from 16 to 20, or put three Lesser Magic Essences together." },
  { 10940, "Strange Dust", "Enchanting", "Disenchant green gear with an item level up to 25, best of all armor." },
  { 11083, "Soul Dust", "Enchanting", "Disenchant green gear with an item level from 26 to 35, best of all armor." },
  { 11134, "Lesser Mystic Essence", "Enchanting", "Disenchant green gear with an item level from 31 to 35, best of all weapons." },
  { 11135, "Greater Mystic Essence", "Enchanting", "Disenchant green gear with an item level from 36 to 40, or put three Lesser Mystic Essences together." },
  { 11137, "Vision Dust", "Enchanting", "Disenchant green gear with an item level from 36 to 45, best of all armor." },
  { 14344, "Large Brilliant Shard", "Enchanting", "Disenchant blue gear with an item level from 56 to 65." },
  { 17034, "Maple Seed", nil, "Vendors with reagents sell it." },
  { 17035, "Stranglethorn Seed", nil, "Vendors with reagents sell it." },
  { 118, "Minor Healing Potion", "Alchemy", "Alchemists make it from Peacebloom and Silverleaf." },
}
local boards = {}                       -- item -> its line above, when it has words

local groups, byId, byName              -- { { key, title, things }, ... }, item -> thing, name in small letters -> thing

local function Load()
  if groups then
    return
  end

  groups, byId, byName = {}, {}, {}

  local function Add(group, id, name)
    local thing = byId[id] or { id = id, name = name, texts = {} }

    byId[id], byName[lower(name)] = thing, thing
    group.things[#group.things + 1] = thing

    return thing
  end

  local own = { key = "torment", title = "Tormented", icon = "Spell_Shadow_ShadowWordPain", things = {} }
  local orbs = { key = "orbs", title = "Crafting orbs", icon = "INV_Misc_Orb_05", things = {} }

  groups[1], groups[2] = own, orbs

  for _, id in ipairs(OWN_ORDER) do
    Add(own, id, OWN[id][1])
  end

  for _, more in ipairs({ 0, 10 }) do
    for _, orb in ipairs(ORBS) do
      Add(orbs, orb[1] + more, OWN[orb[1] + more][1])
    end
  end

  local icons = { cloth = "INV_Fabric_Linen_01", leather = "INV_Misc_LeatherScrap_03", essence = "Spell_Fire_Volcano", meat = "INV_Misc_Food_14", parts = "INV_Fabric_Silk_02",
    ore = "INV_Ore_Copper_01", herb = "INV_Misc_Flower_02" }

  for _, from in ipairs(TP.PLACES) do
    if from[1] == "torment" then
      for index = 3, #from do
        byId[from[index][1]].texts = { select(3, unpack(from[index])) }
      end
    else
      local group = { key = from[1], title = from[1] == "parts" and "Silk, scales" or from[2], icon = icons[from[1]], things = {} }

      for index = 3, #from do
        Add(group, from[index][1], from[index][2]).texts = { select(3, unpack(from[index])) }
      end

      groups[#groups + 1] = group
    end
  end

  local board = { key = "board", title = "Call board", icon = "INV_Misc_Note_02", things = {} }

  for _, one in ipairs(BOARD) do
    Add(board, one[1], one[2]).texts = { select(5, unpack(one, 1, table.maxn(one))) }
    boards[one[1]] = one[4] and one or nil
  end

  groups[#groups + 1] = board
end

-- the groups for the page: { { key, title, icon, things = { { id, name }, ... } }, ... }
function TP.ReagentGroups()
  Load()

  return groups
end

function TP.Reagent(id)
  Load()

  return byId[tonumber(id) or 0]
end

-- everything with these words in its name
function TP.FindReagents(words)
  local list, seen = {}, {}

  Load()

  for _, group in ipairs(groups) do
    for _, thing in ipairs(group.things) do
      if not seen[thing] and TP.HasWord(thing.name, words) then
        seen[thing], list[#list + 1] = true, thing
      end
    end
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list
end

-- "30;5;7;30.7;58;399;808;Kobold Tunneler~Kobold Miner" has creatures, "27;146;718529..." is a round
local function Read(text)
  local zone, low, high, chance, many, x, y, names = match(text, "^(%d+);(%d+);(%d+);([%d%.]+);(%d+);(%d+);(%d+);(.+)$")
  local where = zone and TP.PLACE_ZONES[tonumber(zone)]

  if where then
    return { file = where[1], zone = where[2], continent = where[3], low = tonumber(low), high = tonumber(high), chance = tonumber(chance), many = tonumber(many), x = x / 10, y = y / 10, names =
      gsub(names, "~", ", ") }
  end

  local id, nodes, stops = match(text, "^(%d+);(%d+);(%d+)$")

  where = id and TP.PLACE_ZONES[tonumber(id)]

  if where then
    local place = { file = where[1], zone = where[2], continent = where[3], many = tonumber(nodes), stops = {} }

    for x3, y3 in gmatch(stops, "(%d%d%d)(%d%d%d)") do
      place.stops[#place.stops + 1] = { x3 / 10, y3 / 10 }
    end

    place.x, place.y = place.stops[1][1], place.stops[1][2]

    return place
  end
end

-- Where you can get it, the best one for your level first: places with creatures, rounds, and for Ebonhold's own things the bosses of its journal.
-- { { zone, file, continent, x, y, low, high, chance, many, names } or { ..., stops } or { drop, zone = the dungeon, names = the boss }, ... }
function TP.ReagentPlaces(id)
  local thing = TP.Reagent(id)

  if not thing then
    return {}
  end

  if not thing.places then
    thing.places = {}

    for _, text in ipairs(thing.texts) do
      thing.places[#thing.places + 1] = Read(text)
    end
  end

  local list, level = {}, UnitLevel("player")
  local theirs = level < NEWBIE and HOMES[UnitFactionGroup("player") == "Horde" and "Alliance" or "Horde"] or {}

  for index, place in ipairs(thing.places) do
    list[index] = place
    place.at = index
    -- a place that's far too hard goes to the end, and so do the home zones of the other side for a beginner
    place.hard = place.low ~= nil and place.low > level + 2
    place.theirs = theirs[place.file] or false
    -- how much of it a round through this place brings
    place.good = (place.chance or 100) * (place.many or 1)
  end

  table.sort(list, function(a, b)
    if a.hard ~= b.hard then
      return b.hard
    elseif a.theirs ~= b.theirs then
      return b.theirs
    elseif a.good ~= b.good then
      return a.good > b.good
    end

    return a.at < b.at
  end)

  -- the bosses that are open, the ones that have it most often
  if OWN[id] then
    local count = 0

    for _, drop in ipairs(TP.Drops(id)) do
      if count < 5 and TP.IsOpen(drop) ~= false then
        count = count + 1
        list[#list + 1] = { drop = drop, zone = drop.place, names = drop.boss, chance = drop.best }
      end
    end
  end

  return list
end

-- What to say about it: { words = where it comes from, use = what it's for, by = the profession, made = the thing it's made of, note }
function TP.ReagentWords(id)
  local number = tonumber(id) or 0
  local own = OWN[number]

  if not own then
    Load()

    local board = boards[number]
    local names = {}

    for index, item in ipairs(board and TP.BoardUses(number) or {}) do
      names[index] = TP.DailyName(item)
    end

    return board and { words = board[4], by = board[3], use = names[1] and format("For the call board's contracts: %s.", table.concat(names, ", ")) or "For the call board's contracts." } or nil
  end

  local raw = not own.made and id < 195030

  return { words = own[3], use = own[4], by = own[2], made = own.made, note = raw and EVERY or own.made and "Recipes that make 10 or 100 at once drop in Northrend from enemies of level 77 and up while "
    .. "Torment is on: one of a hundred, and one of a thousand. You can sell them." or nil }
end

-- Tracking

local began = {}                        -- item -> { how many you had, when }, for how many an hour that is

function TP.Tracked(id)
  return TP.me.track[id]
end

local function All(id)
  local bags, banks = TP.Have(id)

  return bags + banks, bags, banks
end

-- on: true or false. goal: how many you want in all, or nil for as many as you like. Returns false and why when it can't.
function TP.Track(id, on, goal)
  id = tonumber(id)

  if not on then
    TP.me.track[id], began[id] = nil, nil
  else
    local count = 0

    for _ in pairs(TP.me.track) do
      count = count + 1
    end

    if not TP.me.track[id] and count >= MOST then
      return false, format("%d at the same time are enough. Take one off first.", MOST)
    end

    goal = tonumber(goal)
    TP.me.track[id] = { since = TP.me.track[id] and TP.me.track[id].since or time(), goal = goal and goal > 0 and floor(goal) or nil, name = TP.Reagent(id) and TP.Reagent(id).name or
      TP.Thing(tostring(id)) }
    began[id] = began[id] or { (All(id)), GetTime() }
  end

  TP.Changed()

  return true
end

-- { { id, name, goal, have, bags, banks, got = since you've logged in, rate = an hour, done }, ... }, the first one that you've tracked first
function TP.TrackList()
  local list = {}

  for id, one in pairs(TP.me and TP.me.track or {}) do
    local have, bags, banks = All(id)

    began[id] = began[id] or { have, GetTime() }

    -- what goes to a vendor or into the mail isn't lost loot
    if have < began[id][1] then
      began[id][1] = have
    end

    local got, time = have - began[id][1], max(120, GetTime() - began[id][2])

    list[#list + 1] = { id = id, name = one.name or TP.Thing(tostring(id)) or "Item " .. id, goal = one.goal, since = one.since, have = have, bags = bags, banks = banks, got = got, rate = floor(
      got * 3600 / time + 0.5), done = one.goal ~= nil and have >= one.goal }
  end

  table.sort(list, function(a, b)
    if a.since ~= b.since then
      return a.since < b.since
    end

    return a.id < b.id
  end)

  return list
end

-- "12 of 40, 36 an hour"
function TP.TrackWords(one)
  return format("%s%s", one.goal and format("%s%d|r of %d", one.done and UI.GREEN or "", one.have, one.goal) or tostring(one.have), one.got > 0 and format(", %s an hour", TP.Number(one.rate)) or "")
end

local told = {}

-- says it once when you have enough
local function Look()
  for _, one in ipairs(TP.TrackList()) do
    if one.done and not told[one.id] and one.got > 0 then
      TP.Say("That's enough: you have %d %s now.", one.have, one.name)
    end

    told[one.id] = one.done
  end
end

-- The way there

-- The addon that knows it, if there is any
local function Guide(id)
  local bull = _G.BullNecessities

  if type(bull) == "table" and type(bull.CanFarm) == "function" and type(bull.Farm) == "function" then
    local ok, yes = pcall(bull.CanFarm, id)

    return ok and yes and bull or nil
  end
end

function TP.CanLead(id)
  return Guide(id) ~= nil
end

-- Leads there with the hand, or shows the place on the map. place: one of TP.ReagentPlaces, or nil for the best one. Returns true when somebody leads.
function TP.GoFarm(id, place)
  local guide = Guide(id)
  local thing = TP.Reagent(id)

  place = place or TP.ReagentPlaces(id)[1]

  if guide then
    local ok, there = pcall(guide.Farm, id, true, place and (place.drop and place.drop.boss or place.zone))

    if ok and there then
      return true
    end
  end

  if place and place.file then
    TP.ShowOnMap(place, thing and thing.name or "")
  elseif place then
    TP.Tell(format("%s is in %s.", place.names, place.zone))
  end

  return false
end

-- The world map with marks on it: one for a place with creatures, all stops for a round

local marks, marked = {}, nil

function TP.ShowOnMap(place, words)
  if InCombatLockdown() then
    return TP.Tell("Not during a fight.", true)
  end

  if not marks.frame then
    marks.frame = CreateFrame("Frame", nil, WorldMapButton)
    marks.frame:SetAllPoints()
    marks.frame:SetFrameStrata("FULLSCREEN")
    marks.words = MooSize.Text(marks.frame, "GameFontNormalLarge")
    WorldMapButton:HookScript("OnUpdate", function() UI.Show(marks.frame, marked and GetMapInfo() == marked.file) end)
    WorldMapFrame:HookScript("OnHide", function() marked = nil end)
  end

  if not WorldMapFrame:IsShown() then
    ToggleFrame(WorldMapFrame)
  end

  for index = 1, select("#", GetMapZones(place.continent)) do
    SetMapZoom(place.continent, index)

    if GetMapInfo() == place.file then
      break
    end
  end

  marked = place

  local stops = place.stops or { { place.x, place.y } }

  for index = 1, max(#stops, #marks) do
    local mark, stop = marks[index], stops[index]

    if stop and not mark then
      mark = marks.frame:CreateTexture(nil, "OVERLAY")
      marks[index] = mark
    end

    if mark then
      UI.Show(mark, stop ~= nil)

      if stop then
        local size = place.stops and 14 or 30

        mark:SetTexture(place.stops and "Interface\\WorldMap\\WorldMapPartyIcon" or "Interface\\AddOns\\MoophistosTradesmanPanel\\Icon")
        mark:SetWidth(size)
        mark:SetHeight(size)
        mark:ClearAllPoints()
        mark:SetPoint("CENTER", WorldMapButton, "TOPLEFT", stop[1] / 100 * WorldMapButton:GetWidth(), -stop[2] / 100 * WorldMapButton:GetHeight())
      end
    end
  end

  marks.words:SetText(words .. (place.names and ": " .. place.names or place.stops and ": from mark to mark" or ""))
  marks.words:ClearAllPoints()
  marks.words:SetPoint("BOTTOM", WorldMapButton, "BOTTOM", 0, 12)
end

TP.OnStart(function()
  for id, one in pairs(TP.me.track) do
    if type(id) ~= "number" or type(one) ~= "table" or type(one.since) ~= "number" or one.goal ~= nil and type(one.goal) ~= "number" then
      TP.me.track[id] = nil
    end
  end

  -- what you have already is no news
  TP.After(4, function()
    for _, one in ipairs(TP.TrackList()) do
      told[one.id] = one.done
    end
  end)
  TP.On("BAG_UPDATE", function()
    if next(TP.me.track) then
      TP.After(0.6, Look)
    end
  end)
end)
