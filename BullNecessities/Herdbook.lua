-- Moo's Herdbook: everything that can be looked up about Ebonhold, each thing with an entry of its own, and the entries lead to each other. Echoes, affixes, items, bosses and portals come from Ebonhold's own addon,
-- as it is on this computer right now, so nothing of that is stored in here. Creatures, herbs, ore and the places come from this addon's own lists. PageHerdbook.lua shows it.
--
-- An entry: { kind, key, name, low = the name in small letters, icon, quality, side = a word or two for the list, sort = which filter of its kind it belongs to }.
-- Book.Find(kind, words, filter) gives a list of them, Book.Entry(kind, key) a single one, and Book.View(entry, torment) what its page says: { sub, text, rows = { { head } or { name, side, to = entry, ... } }, go, map }.

local _, BN = ...

local Echoes, Farm = BN.Echoes, BN.Farm
local floor, max, min = math.floor, math.max, math.min
local byte, find, format, gmatch, gsub, lower, match, sub = string.byte, string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub
local concat, sort = table.concat, table.sort

local OFFSET = 100000                   -- the number of a tome is that of its Echo and this
local MOST = 300                        -- so many of them in a list of everything
local STEP = 40                         -- yards: points this close to each other are in the same zone
local STAGES = { "Normal", "Torment I", "Torment II", "Torment III", "Torment IV", "Torment V", "Torment VI", "Torment VII", "Torment VIII", "Torment IX", "Torment X and up" }
local LANDS = { [0] = "Eastern Kingdoms", [1] = "Kalimdor", [530] = "Outland", [571] = "Northrend" }
local TYPES = { [0] = "Creature", "Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical" }
local RARE = { [2] = true, [4] = true }
local CITY = { Stormwind = true, Ironforge = true, Undercity = true, Ogrimmar = true, ThunderBluff = true, Darnassis = true, SilvermoonCity = true, TheExodar = true, ShattrathCity = true, Dalaran = true }
-- the game's own numbers for what a thing is, and where on the body it goes
local WEAPONS = { [0] = "Axe", "Two-handed axe", "Bow", "Gun", "Mace", "Two-handed mace", "Polearm", "Sword", "Two-handed sword", [10] = "Staff", [13] = "Fist weapon", [15] = "Dagger", [16] = "Thrown", [18] = "Crossbow",
  [19] = "Wand", [20] = "Fishing pole" }
local ARMOR = { "Cloth", "Leather", "Mail", "Plate", nil, "Shield", "Libram", "Idol", "Totem", "Sigil" }
local WHERE = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Ring", "Trinket", [16] = "Back", [19] = "Tabard", [20] = "Chest", [23] = "Off hand" }
local THINGS = { [0] = "Consumable", "Bag", [3] = "Gem", [5] = "Reagent", [7] = "Material", [9] = "Recipe", [11] = "Quiver", [12] = "Quest item", [13] = "Key", [15] = "Other" }

local Book = { STAGES = STAGES }

BN.Herdbook = Book

-- { key, title, one of them, icon }
Book.KINDS = { { "echo", "Echoes", "Echo", "Spell_Holy_MagicalSentry" }, { "affix", "Affixes", "Affix", "Spell_Holy_GreaterHeal" }, { "item", "Items", "Item", "INV_Sword_27" }, { "boss", "Bosses", "Boss", "INV_Misc_Head_Dragon_01" },
  { "place", "Dungeons and raids", "Dungeon", "INV_Misc_Key_14" }, { "zone", "Zones", "Zone", "INV_Misc_Map_01" }, { "creature", "Creatures", "Creature", "Ability_Hunter_BeastCall" },
  { "thing", "Herbs, ore and more", "Material", "INV_Misc_Flower_02" } }

local ORDER = {}

for index, kind in ipairs(Book.KINDS) do
  ORDER[kind[1]] = index
  kind[4] = "Interface\\Icons\\" .. kind[4]
end

-- what kind of thing an entry is, in one word
function Book.What(one)
  return one.raid and "Raid" or Book.KINDS[ORDER[one.kind]][3]
end

local lists, keys = {}, {}              -- kind -> its entries sorted by name, and kind -> key -> entry

local function New(kind, key, name, more)
  local one = more or {}

  one.kind, one.key, one.name, one.low = kind, key, name, lower(name)

  return one
end

-- What Ebonhold's journal knows

local journal, journalFrom              -- { bosses, places, of = item -> { { boss, row }, ... } }

local function Short(name)
  return (gsub(name or "?", "^[^:]+: ", ""))
end

local function Journal()
  local data = BN.Part("JournalData")

  if type(data) ~= "table" then
    return { bosses = {}, places = {}, of = {} }
  elseif journalFrom == data then
    return journal
  end

  journal, journalFrom = { bosses = {}, places = {}, of = {} }, data

  for _, kind in ipairs({ "raids", "dungeons" }) do
    for _, from in ipairs(type(data[kind]) == "table" and data[kind] or {}) do
      local map, raid = tonumber(from.map), kind == "raids"
      local place = New("place", tostring(map or from.name), Short(from.name), { map = map, raid = raid, level = tonumber(from.level), release = tonumber(from.release), age = tonumber(from.exp), bosses = {}, sort = kind })

      place.side = place.level and tostring(place.level) or ""
      place.icon = Book.KINDS[ORDER.place][4]
      journal.places[#journal.places + 1] = place

      for index, one in ipairs(type(from.bosses) == "table" and from.bosses or {}) do
        local boss = New("boss", place.key .. "-" .. index, tostring(BN.BossName(one.name) or "?"), { place = place, loot = type(one.loot) == "table" and one.loot or {}, side = place.name, sort = kind })

        boss.icon = type(one.icon) == "string" and boss.name == one.name and "Interface\\Icons\\" .. one.icon or Book.KINDS[ORDER.boss][4]
        place.bosses[index], journal.bosses[#journal.bosses + 1] = boss, boss

        for _, row in ipairs(boss.loot) do
          journal.of[row[1]] = journal.of[row[1]] or {}
          table.insert(journal.of[row[1]], { boss = boss, row = row })
        end
      end
    end
  end

  return journal
end

-- How often a row of a boss's loot comes on a Torment, 0 for Normal: "8.7%", "x2-6", and the number to sort by. nil: not there.
function Book.Chance(drop, torment)
  if type(drop) == "table" then
    drop = drop[min(#STAGES, torment + 1)]
  end

  if type(drop) == "number" and drop > 0 then
    return (gsub(format("%.1f", drop), "%.0$", "")) .. "%", drop
  elseif type(drop) == "string" then
    return drop, tonumber(match(drop, "^([%d%.]+)%%")) or 100
  end
end

-- "3:2" is only there from the third release of the realm on
local function Since(row)
  local number = type(row[3]) == "string" and not find(row[3], "^!") and tonumber(match(row[3], ":(%d+)"))

  return number and number > 0 and number + 1 or nil
end

local function Kept(id)
  local one = BN.Part("JournalData", "items", id)

  return type(one) == "table" and one or nil
end

-- "Plate, head", "Two-handed sword", "Gem"
local function Sort(one)
  if one[4] == 2 then
    return WEAPONS[one[5] or 0] or "Weapon"
  elseif one[4] == 4 then
    local what, where = ARMOR[one[5] or 0], WHERE[one[3] or 0]

    return what and where and one[3] ~= 16 and format("%s, %s", BN.Tongue(what), BN.Tongue(where)) or what or where or "Armor"
  end

  return THINGS[one[4] or 15] or "Other"
end

-- Creatures: BN.CREATURES has a line for each name, and BN.CREATURE_LEVELS two signs for each of these lines

local ABC, CELL = BN.CREATURE_ABC, BN.CREATURE_CELL
local worth = {}

for index = 1, #ABC do
  worth[byte(ABC, index)] = index - 1
end

-- calls see(x, y, how many) for each group of a line
local function Groups(map, line, see)
  local low, size = BN.CREATURE_LOW[map], #ABC

  for at = 2, #line - 4, 5 do
    local a, b, c, d, n = byte(line, at, at + 4)

    see(low[1] + (worth[a] * size + worth[b]) * CELL, low[2] + (worth[c] * size + worth[d]) * CELL, worth[n])
  end
end

-- Which zone a point belongs to. The borders are rectangles that overlap, so among several it's the one with the closest place that's known for sure: where creatures stand together, portals and Spirit Healers.

local marks, markFrom
local cells = {}

local function Marks()
  local portals, graves = BN.Part("PortalData"), BN.Part("GraveyardData")

  if marks and markFrom == portals then
    return marks
  end

  marks, markFrom, cells = {}, portals, {}

  for id in pairs(BN.ZONES) do
    marks[id] = {}

    for _, spot in ipairs(BN.SPOTS[id] or {}) do
      table.insert(marks[id], spot)
    end

    for _, from in ipairs({ { portals, "portals" }, { graves, "graveyards" } }) do
      local zone = type(from[1]) == "table" and from[1][id + 1]

      for _, spot in pairs(type(zone) == "table" and type(zone[from[2]]) == "table" and zone[from[2]] or {}) do
        if type(spot) == "table" and tonumber(spot.x) and tonumber(spot.y) then
          table.insert(marks[id], { tonumber(spot.x), tonumber(spot.y) })
        end
      end
    end
  end

  return marks
end

local function In(zone, x, y)
  return x <= zone.top and x >= zone.bottom and y <= zone.left and y >= zone.right
end

local lands                             -- continent -> its zones

function Book.ZoneOf(map, x, y)
  local all = Marks()
  local key = map * 1000000 + floor(x / STEP + 500) * 1000 + floor(y / STEP + 500)

  if cells[key] ~= nil then
    return cells[key] or nil
  end

  if not lands then
    lands = {}

    for _, zone in pairs(BN.ZONES) do
      lands[zone.map] = lands[zone.map] or {}
      table.insert(lands[zone.map], zone)
    end

    for _, list in pairs(lands) do
      sort(list, function(a, b) return a.id < b.id end)
    end
  end

  local best, far, only, count = nil, nil, nil, 0

  for _, zone in ipairs(lands[map] or {}) do
    if In(zone, x, y) then
      if CITY[zone.key] then
        cells[key] = zone
        return zone
      end

      only, count = only or zone, count + 1

      for _, mark in ipairs(all[zone.id]) do
        local yards = (mark[1] - x) ^ 2 + (mark[2] - y) ^ 2

        if not far or yards < far then
          best, far = zone, yards
        end
      end
    end
  end

  best = count == 1 and only or best or only
  cells[key] = best or false

  return best
end

-- "70-72", "80" or nil
local function Levels(low, high)
  return low and low > 0 and (high > low and low .. "-" .. high or tostring(low)) or nil
end

-- the same in words: "level 70 to 72", "level 80" or nil
local function LevelWords(low, high)
  if not low or low <= 0 then
    return nil
  end

  return high > low and BN.Speak("level %d to %d", low, high) or BN.Speak("level %d", low)
end

-- where a creature stands, by zone, the one with the most of them first: { zone, count, spots = { { map, x, y, count } } }
function Book.Homes(one)
  if one.homes then
    return one.homes
  end

  local of, list = {}, {}

  for map, line in pairs(one.lines) do
    Groups(map, line, function(x, y, count)
      local zone = Book.ZoneOf(map, x, y)

      if zone then
        if not of[zone.id] then
          of[zone.id] = { zone = zone, count = 0, spots = {} }
          list[#list + 1] = of[zone.id]
        end

        local home = of[zone.id]

        home.count = home.count + count
        home.spots[#home.spots + 1] = { map = map, x = x, y = y, count = count }
      end
    end)
  end

  sort(list, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end

    return a.zone.name < b.zone.name
  end)

  one.homes = list

  return list
end

-- The lists. Each of them is made once, when somebody looks for the first time.

local Make = {}

function Make.echo()
  local list, seen, twins = {}, {}, {}
  local order = { BN.class }

  for class in pairs(BN.CLASSES) do
    order[#order + 1] = class ~= BN.class and class or nil
  end

  for _, class in ipairs(order) do
    for _, echo in ipairs(Echoes.All(class).list) do
      local one = seen[echo.group]

      if not one then
        one = New("echo", echo.group, echo.name, { echo = echo, icon = echo.icon, quality = echo.best, classes = {}, many = 0 })
        seen[echo.group], list[#list + 1] = one, one
      end

      one.classes[class], one.many = true, one.many + 1
    end
  end

  for index = #list, 1, -1 do
    local one = list[index]
    local who = {}

    for class in pairs(one.classes) do
      who[#who + 1] = BN.CLASSES[class]
    end

    sort(who)
    one.who = one.many >= 10 and "Every class" or concat(who, ", ")
    one.side = one.many >= 10 and "" or #who == 1 and who[1] or format("%d classes", #who)

    -- some are in Ebonhold's list twice, with everything about them the same
    local twin = one.low .. one.who .. one.quality .. tostring(one.echo.tome) .. one.echo.stacks

    if twins[twin] then
      seen[one.key] = twins[twin]
      table.remove(list, index)
    else
      twins[twin] = one
    end
  end

  return list, seen
end

function Make.affix()
  local list = {}

  for index, affix in ipairs(BN.Affixes()) do
    list[index] = New("affix", affix.family, affix.name, { affix = affix, icon = affix.icon, more = lower(affix.what), side = BN.SORTS[affix.sort] or "", sort = affix.sort })
  end

  return list
end

function Make.item()
  local list, data = {}, BN.Part("JournalData", "items")

  for id, one in pairs(type(data) == "table" and data or {}) do
    if type(one) == "table" and type(one[1]) == "string" then
      list[#list + 1] = New("item", id, one[1], { quality = max(0, (one[2] or 1) - 1), side = Sort(one), level = one[6], sort = (one[4] == 2 or one[4] == 4 or one[4] == 3 or one[4] == 7 or one[4] == 9) and one[4] or 0 })
    end
  end

  return list
end

function Make.boss()
  local list = {}

  for index, boss in ipairs(Journal().bosses) do
    list[index] = boss
  end

  return list
end

function Make.place()
  local list = {}

  for index, place in ipairs(Journal().places) do
    list[index] = place
  end

  return list
end

function Make.zone()
  local list = {}

  for id, zone in pairs(BN.ZONES) do
    list[#list + 1] = New("zone", id, zone.name, { zone = zone, icon = Book.KINDS[ORDER.zone][4], side = LANDS[zone.map] or "", sort = zone.map })
  end

  return list
end

function Make.creature()
  local list, seen = {}, {}

  for map, text in pairs(BN.CREATURES) do
    local levels, at = gsub(BN.CREATURE_LEVELS[map] or "", "\n", ""), 1

    for name, line in gmatch(text, "([^\n|]+)|([^\n]+)") do
      local kind = worth[byte(line)]
      local low, high = worth[byte(levels, at)] or 0, worth[byte(levels, at + 1)] or 0
      local one = seen[name]

      at = at + 2

      if not one then
        one = New("creature", name, name, { lines = {}, type = floor(kind / 5), rank = kind % 5, from = low, to = high, icon = Book.KINDS[ORDER.creature][4] })
        seen[name], list[#list + 1] = one, one
      end

      one.from, one.to = one.from > 0 and low > 0 and min(one.from, low) or max(one.from, low), max(one.to, high)
      one.lines[map] = line
      one.rare = one.rare or RARE[kind % 5]
      one.sort, one.side = one.rare and "rare" or one.type, (one.rare and BN.Tongue("rare") .. " " or "") .. (Levels(one.from, one.to) or "")
    end
  end

  return list, seen
end

function Make.thing()
  local list = {}

  for _, group in ipairs(BN.FARMS) do
    for index = 3, #group do
      list[#list + 1] = New("thing", group[index][1], group[index][2], { side = group[2], sort = group[1] })
    end
  end

  return list
end

-- all of one kind, sorted by name. While Ebonhold's own addon isn't there yet it's empty, and that isn't kept.
function Book.All(kind)
  if not lists[kind] then
    local list, seen = Make[kind]()

    if not seen then
      seen = {}

      for _, one in ipairs(list) do
        seen[one.key] = one
      end
    end

    sort(list, function(a, b)
      if a.low ~= b.low then
        return a.low < b.low
      end

      return tostring(a.key) < tostring(b.key)
    end)

    if not list[1] then
      return list
    end

    lists[kind], keys[kind] = list, seen
  end

  return lists[kind]
end

function Book.Entry(kind, key)
  if Make[kind] then
    Book.All(kind)
  end

  return key ~= nil and keys[kind] and (keys[kind][key] or keys[kind][tonumber(key)] or keys[kind][tostring(key)]) or nil
end

-- is that list there already? For numbers that nobody should have to wait for.
function Book.Ready(kind)
  return lists[kind] and #lists[kind] or nil
end

-- makes one list that's still missing, and says whether it did. Little by little while the page is open, so the first search doesn't have to wait.
function Book.Warm()
  for _, kind in ipairs(Book.KINDS) do
    if not lists[kind[1]] and not (kind.tried and GetTime() - kind.tried < 30) then
      kind.tried = GetTime()
      Book.All(kind[1])

      return true
    end
  end

  return false
end

-- the choices to narrow a kind down, or nil: { value, words }
function Book.Filters(kind)
  local list = { { "all", "All" } }

  if kind == "echo" or kind == "affix" then
    list[1][2] = "All classes"

    for class, name in pairs(BN.CLASSES) do
      list[#list + 1] = { class, name }
    end

    sort(list, function(a, b)
      if a[1] == "all" or b[1] == "all" then
        return a[1] == "all" and b[1] ~= "all"
      end

      return a[2] < b[2]
    end)
  elseif kind == "item" then
    for _, one in ipairs({ { 2, "Weapons" }, { 4, "Armor" }, { 9, "Recipes" }, { 3, "Gems" }, { 7, "Materials" }, { 0, "Other" } }) do
      list[#list + 1] = one
    end
  elseif kind == "boss" or kind == "place" then
    list[2], list[3] = { "raids", "Raids" }, { "dungeons", "Dungeons" }
  elseif kind == "zone" then
    for _, map in ipairs({ 0, 1, 530, 571 }) do
      list[#list + 1] = { map, LANDS[map] }
    end
  elseif kind == "creature" then
    list[2], list[3] = { "here", "The zone I'm in" }, { "rare", "Rare creatures" }

    for index, name in ipairs(TYPES) do
      list[#list + 1] = { index, name }
    end
  elseif kind == "thing" then
    for _, group in ipairs(BN.FARMS) do
      list[#list + 1] = { group[1], group[2] }
    end
  else
    return nil
  end

  return list
end

local Living                            -- who lives in a zone, see below

local function Passes(one, filter)
  if not filter or filter == "all" then
    return true
  elseif one.kind == "echo" then
    return one.classes[filter] or false
  elseif one.kind == "affix" then
    return BN.AffixFits(one.affix, filter)
  elseif one.kind == "creature" and filter == "here" then
    return BN.zone ~= nil and Living(BN.zone) ~= nil and BN.zone.lives[one] or false
  end

  return one.sort == filter
end

-- how well a name fits to all the words: 3 when it begins with them, 2 when a word of it does, 1 when they're somewhere in there, or nil
local function Fits(one, whole, words)
  for _, word in ipairs(words) do
    if not find(one.low, word, 1, true) then
      return one.more and #whole >= 4 and find(one.more, whole, 1, true) and 0 or nil
    end
  end

  return one.low == whole and 4 or find(one.low, whole, 1, true) == 1 and 3 or find(" " .. one.low, " " .. words[1], 1, true) and 2 or 1
end

-- kind: nil looks through all of them. Returns the list, and how many there are in all when that's more.
function Book.Find(kind, text, filter)
  local list, score, words = {}, {}, {}
  local whole = lower(strtrim(text or ""))

  for word in gmatch(whole, "%S+") do
    words[#words + 1] = word
  end

  for _, one in ipairs(kind and { { kind } } or Book.KINDS) do
    for _, entry in ipairs((kind or words[1]) and Book.All(one[1]) or {}) do
      local points = words[1] and Fits(entry, whole, words) or not words[1] and 0

      if points and Passes(entry, kind and filter) then
        list[#list + 1], score[entry] = entry, points
      end
    end
  end

  if words[1] then
    sort(list, function(a, b)
      if score[a] ~= score[b] then
        return score[a] > score[b]
      elseif a.kind ~= b.kind then
        return ORDER[a.kind] < ORDER[b.kind]
      elseif a.low ~= b.low then
        return a.low < b.low
      end

      return tostring(a.key) < tostring(b.key)
    end)
  end

  local count = #list

  for index = count, kind and count + 1 or MOST + 1, -1 do
    list[index] = nil
  end

  return list, count
end

function Book.Icon(one)
  if (one.kind == "item" or one.kind == "thing") and not one.icon then
    one.icon = GetItemIcon(one.key)
  end

  return one.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- the name in the color of its quality
function Book.Title(one)
  return one.quality and Echoes.Color(one.name, one.quality) or one.rare and "|cff9fc8ff" .. one.name .. "|r" or one.name
end

-- What a page says

local View = {}

local function Head(rows, words)
  rows[#rows + 1] = { head = words }
end

local function To(rows, entry, side, tip)
  if entry then
    rows[#rows + 1] = { to = entry, side = side, tip = tip }
  end
end

-- the door of a dungeon or a raid, as something that the pointer can lead to
local function Door(place)
  local raid = BN.RAIDS[place.map or 0]
  local door = raid and { map = raid[2], x = raid[3], y = raid[4], name = raid[1], hint = raid[5], stone = BN.GATES[place.map] } or BN.Dungeon(place.map, place.name)

  return door and door.x and door or nil
end

local function Lead(spot, name)
  return spot and { map = spot.map, x = spot.x, y = spot.y, stone = spot.stone, how = spot.how, who = spot.who, title = name } or nil
end

local function PlaceOf(number, name)
  return number and Book.Entry("place", tostring(number)) or name and Book.Entry("place", name) or nil
end

-- head: what stands above those of this Torment. Returns how many there are in all.
-- The bosses that have a thing, those that have it most often on this Torment first
local function Dropped(rows, id, torment, head)
  local list, other = {}, {}

  for _, one in ipairs(Journal().of[id] or {}) do
    local words, number = Book.Chance(one.row[2], torment)

    table.insert(words and list or other, { one.boss, words or "", number or 0, one.row })
  end

  sort(list, function(a, b)
    if a[3] ~= b[3] then
      return a[3] > b[3]
    end

    return a[1].key < b[1].key
  end)

  if list[1] and head then
    Head(rows, head)
  end

  for _, one in ipairs(list) do
    local late = Since(one[4])

    To(rows, one[1], one[2], late and format("From release %d of the realm on.", late) or nil)
  end

  if other[1] then
    Head(rows, list[1] and "On another Torment" or "Not on this Torment, but on another one")

    for _, one in ipairs(other) do
      local best

      for index in ipairs(STAGES) do
        best = best or Book.Chance(one[4][2], index - 1) and STAGES[index]
      end

      To(rows, one[1], best or "")
    end
  end

  return #list + #other
end

function View.echo(one, torment)
  local echo, rows = one.echo, {}
  local view = { rows = rows, sub = "Echo", text = BN.SpellText(echo.ids[echo.best]) }
  local words = { BN.Tongue(BN.QUALITY[echo.best] or ""), BN.Tongue(one.who) }

  words[3] = echo.stacks > 1 and BN.Speak("up to %d of them", echo.stacks) or nil
  words[#words + 1] = echo.level > 1 and BN.Speak("from level %d on", echo.level) or nil
  view.about = concat(words, ", ")

  local many = 0

  for _ in pairs(echo.ids) do
    many = many + 1
  end

  -- with only one quality the words at the top have said it all, as long as there's something else to list
  local all = many > 1 or not echo.tome

  if all then
    Head(rows, "Its qualities")
  end

  for quality = 4, 0, -1 do
    local id = all and echo.ids[quality]

    if id then
      rows[#rows + 1] = { name = Echoes.Color(BN.QUALITY[quality], quality), words = BN.SpellText(id), spell = id, echoid = id, quality = quality }
    end
  end

  if echo.tome then
    local id = OFFSET + Echoes.TomeOf(echo)
    local thing = Farm.Thing(id)

    Head(rows, "Where its tome drops")

    local before = #rows

    Dropped(rows, id, torment)

    if thing and thing.hint then
      rows[#rows + 1] = { words = format("Ebonhold says it can be found %s.", thing.hint) }

      for _, place in ipairs(thing.places or {}) do
        To(rows, Book.Entry("zone", place.zone.id), LevelWords(place.low, place.high))
      end
    elseif #rows == before then
      rows[#rows + 1] = { words = "Nobody has written down where this one drops." }
    end

    view.farm = id
  end

  return view
end

-- What's different from rank to rank: rank -> "100%, 20". nil when that's more than some numbers. Of a word like "(20%)," only what belongs to the number stays.
local function Changing(affix)
  local texts, most, out = {}, 0, {}

  for rank in pairs(affix.ranks) do
    local words = {}

    for word in gmatch(BN.AffixWords(affix, rank), "%S+") do
      words[#words + 1] = word
    end

    texts[rank], most = words, max(most, #words)
  end

  for at = 1, most do
    local first, same = nil, true

    for _, words in pairs(texts) do
      first = first or words[at]
      same = same and words[at] == first
    end

    for rank, words in pairs(same and {} or texts) do
      local number = words[at] and match(words[at], "[%+%-]?%d[%d%.,]*%%?")

      if not number then
        return nil
      end

      number = gsub(number, "[%.,]$", "")
      out[rank] = (out[rank] and out[rank] .. ", " or "") .. number
    end
  end

  return next(out) and out or nil
end

function View.affix(one)
  local affix, rows = one.affix, {}
  local view = { rows = rows, sub = "Affix", about = BN.Tongue(BN.SORTS[affix.sort] or "") .. ", " .. BN.Speak("For %s", BN.Tongue(BN.Drops.Who(affix))), text = affix.what, farm = "affix:" .. affix.family }

  Head(rows, "Its ranks")

  local changing = Changing(affix)

  for rank = 5, 1, -1 do
    if affix.ranks[rank] then
      local words = BN.AffixWords(affix, rank)

      rows[#rows + 1] = { name = BN.ROMAN[rank], words = changing and changing[rank] or BN.AffixShort(words, 350), full = words }
    end
  end

  local line, thing = BN.Drops.Line(affix), BN.Drops.Thing(affix.family)

  Head(rows, "Where it drops")
  rows[#rows + 1] = line and { words = line } or nil

  for _, site in ipairs(thing and thing.bosses or {}) do
    To(rows, PlaceOf(site.number, site.place), site.raid and "raid" or "dungeon")
  end

  return view
end

function View.item(one, torment)
  local kept, rows = Kept(one.key) or {}, {}
  local words = { BN.Tongue(one.side) }

  words[2] = (one.level or 0) > 0 and (kept[4] == 2 or kept[4] == 4) and BN.Speak("item level %d", one.level) or nil

  if Dropped(rows, one.key, torment, format("Who drops it, on %s", STAGES[torment + 1])) == 0 then
    rows[#rows + 1] = { words = "No boss in Ebonhold's journal has it." }
  end

  local echo = one.key > OFFSET and Book.Entry("echo", Echoes.Group(one.key - OFFSET))

  if echo then
    Head(rows, "The Echo that it teaches")
    To(rows, echo)
  end

  local thing = Book.Entry("thing", one.key)

  if thing then
    Head(rows, "Out in the world")
    To(rows, thing)
  end

  return { rows = rows, sub = "Item", about = concat(words, ", "), text = kept[8] and "On a Torment there are stronger ones of it, too." or "", stages = true, item = one.key }
end

function View.boss(one, torment)
  local rows, list = {}, {}

  Head(rows, "Where")
  To(rows, one.place, one.place.raid and "raid" or "dungeon")
  Head(rows, format("What it drops, on %s", STAGES[torment + 1]))

  for _, row in ipairs(one.loot) do
    local words, number = Book.Chance(row[2], torment)
    local item = words and Book.Entry("item", row[1])

    if item then
      list[#list + 1] = { item, words, number, Since(row) }
    end
  end

  sort(list, function(a, b)
    if a[1].quality ~= b[1].quality then
      return a[1].quality > b[1].quality
    elseif a[3] ~= b[3] then
      return a[3] > b[3]
    end

    return a[1].low < b[1].low
  end)

  for _, item in ipairs(list) do
    To(rows, item[1], item[2], item[4] and format("From release %d of the realm on.", item[4]) or nil)
  end

  if not list[1] then
    rows[#rows + 1] = { words = "Nothing is written down for it on this Torment." }
  end

  local door = Door(one.place)

  return { rows = rows, sub = "Boss", about = one.place.name .. (one.place.level and ", " .. BN.Speak("level %d", one.place.level) or ""), stages = true, go = Lead(door, one.place.name), map = door and Book.ZoneOf(door.map, door.x, door.y),
    dots = door and { { x = door.x, y = door.y, count = 1, map = door.map } } }
end

function View.place(one)
  local rows, door = {}, Door(one)
  local zone = door and Book.ZoneOf(door.map, door.x, door.y)
  local late, now = Farm.Locked({ raid = one.raid, release = one.release })

  Head(rows, format("Bosses: %d", #one.bosses))

  for _, boss in ipairs(one.bosses) do
    To(rows, boss, format("%d things", #boss.loot))
  end

  if zone then
    Head(rows, "Where its door is")
    To(rows, Book.Entry("zone", zone.id))
  end

  return { rows = rows, sub = one.raid and "Raid" or "Dungeon", about = one.level and BN.Speak("level %d", one.level) or "", text = late and format("It isn't open yet: it comes with release %d, and the realm is at %d.", late, now) or
    door and door.hint and BN.Tongue(door.hint) .. "." or "", go = Lead(door, one.name), map = zone, dots = door and { { x = door.x, y = door.y, count = 1, map = door.map } } }
end

-- the creatures of a zone: { entry, how many, its places there }
function Living(zone)
  if not zone.living then
    zone.living, zone.lives = {}, {}

    for _, one in ipairs(Book.All("creature")) do
      local near = false

      -- a quick look first, because most of them live somewhere else
      if one.lines[zone.map] and not one.homes then
        Groups(zone.map, one.lines[zone.map], function(x, y) near = near or In(zone, x, y) end)
      end

      for _, home in ipairs((near or one.homes) and Book.Homes(one) or {}) do
        if home.zone == zone then
          table.insert(zone.living, { one, home.count, home.spots })
          zone.lives[one] = true
        end
      end
    end
  end

  return zone.living
end

-- herbs, ore, chests and pools

local VALUE, CODE = {}, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-"

for index = 1, #CODE do
  VALUE[byte(CODE, index)] = index - 1
end

-- what can be gathered in a zone: number of the kind -> its places
local function Growing(zone)
  if not zone.growing then
    local data, list = BN.NODES, {}

    for key, text in pairs(data.places[zone.map] or {}) do
      local north, west = (floor(key / 1000) - 100) * data.cell, (key % 1000 - 100) * data.cell

      if north <= zone.top and north + data.cell >= zone.bottom and west <= zone.left and west + data.cell >= zone.right then
        for at = 1, #text - 4, 5 do
          local a, b, c, d, e = byte(text, at, at + 4)
          local class, spot = data.classes[VALUE[a] * 64 + VALUE[b] + 1], (VALUE[c] * 64 + VALUE[d]) * 64 + VALUE[e]
          local x, y = north + floor(spot / data.cell), west + spot % data.cell

          if class and In(zone, x, y) and Book.ZoneOf(zone.map, x, y) == zone then
            list[class[3]] = list[class[3]] or {}
            table.insert(list[class[3]], { map = zone.map, x = x, y = y, count = 1 })
          end
        end
      end
    end

    zone.growing = list
  end

  return zone.growing
end

-- the kind of a node that gives this item, or nil
local function NodeOf(id)
  for index, kind in ipairs(BN.NODES.kinds) do
    if kind[3] == id then
      return index
    end
  end
end

function View.zone(one)
  local rows, zone = {}, one.zone
  local living, rares, others, dots = Living(zone), {}, {}, {}
  local low = BN.ZoneLevel(zone)

  for _, place in ipairs(Book.All("place")) do
    local door = Door(place)

    if door and door.map == zone.map and Book.ZoneOf(door.map, door.x, door.y) == zone then
      if not rows[1] then
        Head(rows, "Dungeons and raids")
      end

      To(rows, place, place.raid and "raid" or "dungeon")
      dots[#dots + 1] = { map = door.map, x = door.x, y = door.y, count = 1, name = place.name }
    end
  end

  local stones = false

  for _, stone in ipairs(BN.Stones()) do
    if stone.zone == zone then
      if not stones then
        Head(rows, "Waystones")
        stones = true
      end

      rows[#rows + 1] = { name = stone.short, side = stone.open and "yours" or "not found yet", stone = stone.open and stone or nil, go = Lead(stone, stone.short), tip = stone.open and "A click teleports you there." or "A click leads you there." }
    end
  end

  for _, list in ipairs(living) do
    table.insert(list[1].rare and rares or others, list)
  end

  if rares[1] then
    Head(rows, "Rare creatures")

    for _, list in ipairs(rares) do
      To(rows, list[1], LevelWords(list[1].from, list[1].to))

      for _, spot in ipairs(list[3]) do
        dots[#dots + 1] = spot
      end
    end
  end

  local grows = {}

  for kind, list in pairs(Growing(zone)) do
    grows[#grows + 1] = { BN.NODES.kinds[kind], #list, kind }
  end

  sort(grows, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[3] < b[3]
  end)

  if grows[1] then
    Head(rows, "Herbs, ore, chests and pools")

    for _, grow in ipairs(grows) do
      local thing = grow[1][3] and Book.Entry("thing", grow[1][3])

      rows[#rows + 1] = { to = thing, name = BN.Nodes.Name(grow[3]), icon = BN.Nodes.Icon(grow[3]), side = BN.Plural(grow[2], "place") }
    end
  end

  sort(others, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1].low < b[1].low
  end)

  if others[1] then
    Head(rows, format("Creatures: %d", #others))

    for _, list in ipairs(others) do
      To(rows, list[1], (LevelWords(list[1].from, list[1].to) or "") .. "  x" .. list[2])
    end
  end

  return { rows = rows, sub = "Zone", about = BN.Tongue(LANDS[zone.map] or "") .. (low and ", " .. BN.Speak("from level %d on", low) or ""), map = zone, dots = dots,
    text = dots[1] and "On the map: doors of dungeons and raids, and where rare creatures can be." or "" }
end

local gives                             -- name of a creature -> { { thing, chance } }

local function Gives(name)
  if not gives then
    gives = {}

    for _, group in ipairs(BN.FARMS) do
      -- what comes out of gear isn't something that a creature has
      for index = 3, group[1] == "enchant" and 2 or #group do
        for at = 3, #group[index] do
          local chance, names = match(group[index][at], "^%d+;%d+;%d+;([%d%.]+);%d+;%d+;%d+;(.+)$")

          for who in gmatch(names or "", "[^~]+") do
            gives[who] = gives[who] or {}
            gives[who][group[index][1]] = max(gives[who][group[index][1]] or 0, tonumber(chance) or 0)
          end
        end
      end
    end
  end

  return gives[name] or {}
end

function View.creature(one)
  local rows, homes, all, things = {}, Book.Homes(one), 0, {}

  for _, home in ipairs(homes) do
    all = all + home.count
  end

  Head(rows, "Where it lives")

  for _, home in ipairs(homes) do
    To(rows, Book.Entry("zone", home.zone.id), one.rare and BN.Plural(#home.spots, "place") or "x" .. home.count)
    rows[#rows].home = home
  end

  for id, chance in pairs(Gives(one.name)) do
    things[#things + 1] = { id, chance }
  end

  sort(things, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  if things[1] then
    Head(rows, "What people farm it for")

    for _, thing in ipairs(things) do
      To(rows, Book.Entry("thing", thing[1]), thing[2] > 0 and (gsub(format("%.1f", thing[2]), "%.0$", "")) .. "%" or "")
    end
  end

  -- the closest group on your continent, or else the middle one of where most of them are
  local home, best, far = homes[1], nil, nil
  local x, y, _, map = BN.Here()

  for _, other in ipairs(homes) do
    for _, spot in ipairs(x and other.zone.map == map and other.spots or {}) do
      local yards = BN.Yards(x, y, spot.x, spot.y)

      if not far or yards < far then
        home, best, far = other, spot, yards
      end
    end
  end

  best = best or home and home.spots[1]

  return { rows = rows, sub = one.rare and "Rare creature" or "Creature", about = BN.Tongue(TYPES[one.type] or "Creature") .. (LevelWords(one.from, one.to) and ", " .. LevelWords(one.from, one.to) or "") .. (one.rank == 1 and ", "
    .. BN.Tongue("elite") or ""), text = one.rare and "It can be at any of these places, one at a time." or format("%d of them in the world.", all), homes = homes, home = home, map = home and home.zone, dots = home and home.spots,
    go = best and Lead({ map = best.map, x = best.x, y = best.y, how = "crowd", who = one.name }, one.name) or nil }
end

function View.thing(one, torment)
  local thing, rows, homes = Farm.Thing(one.key), {}, {}
  local node = NodeOf(one.key)
  local view = { rows = rows, sub = one.side, about = "", item = one.key, farm = one.key, homes = homes, text = thing and thing.words or "" }

  if not thing then
    return view
  end

  if thing.places[1] then
    Head(rows, node and "The best rounds" or "The best places")
  end

  for _, place in ipairs(Farm.Best(thing)) do
    local zone = Book.Entry("zone", place.zone.id)
    local home = { zone = place.zone, spots = place.stops and node and Growing(place.zone)[node] or place.stops or { { map = place.map, x = place.x, y = place.y, count = place.many } } }

    homes[#homes + 1] = home
    To(rows, zone, place.stops and BN.Plural(place.many, "place") or LevelWords(place.low, place.high))
    rows[#rows].home = home

    for index, name in ipairs(place.names or {}) do
      if index <= 3 then
        local who = Book.Entry("creature", name)

        To(rows, who, place.chance > 0 and (gsub(format("%.1f", place.chance), "%.0$", "")) .. "%" or "")

        if who then
          rows[#rows].deep = true
        end
      end
    end
  end

  if Journal().of[one.key] then
    Dropped(rows, one.key, torment, format("Who drops it, on %s", STAGES[torment + 1]))
    view.stages = true
  end

  view.home = homes[1]
  view.map, view.dots = homes[1] and homes[1].zone, homes[1] and homes[1].spots

  return view
end

-- torment: 0 for Normal, up to 10
function Book.View(one, torment)
  return View[one.kind](one, max(0, min(#STAGES - 1, torment or 0)))
end
