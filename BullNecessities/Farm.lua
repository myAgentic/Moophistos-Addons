-- Moo's Farm: where to get what you need. Cloth, leather, ore, herbs and the rest have places with creatures or a round from node to node, tomes and
-- Ebonhold's own things have a boss or a kind of enemy. The hand leads there, and then from one group of them to the next.

local _, BN = ...

local Farm = {}

BN.Farm = Farm

local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local find, format, gmatch, gsub, lower, match, sub = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local OFFSET = 100000                   -- a tome's item is the number of its Echo and this
local THEIRS = 56807                    -- everything from this number up is Ebonhold's own
local REACH = 240                       -- yards around the middle of a place: groups of its creatures that belong to it
local LOOKED, STAY, BACK = 22, 5, 210   -- you've been at a group: yards, seconds without a fight there, seconds until it's worth another look
local PASSED = 40                       -- yards from a stop of a round, so that you don't have to land
local HARD, EASY = 2, 12                -- levels above yours that are too hard, and below it that don't bring anything but the item
local SHORTCUT = 150                    -- yards that a waystone has to save
local NEWBIE = 30                       -- below this level nobody is sent into the home zones of the other side
-- those home zones, by the game's numbers for its maps
local HOMES = { Alliance = { [30] = true, [27] = true, [41] = true, [464] = true, [476] = true, [39] = true, [35] = true, [42] = true }, Horde = { [4] = true, [9] = true, [20] = true, [462] = true,
  [463] = true, [21] = true } }
-- What gathering needs: the profession, and spells that only somebody with it has. They say it in every language of the game.
local MINING, HERBS, SKINS = { "Mining", 2580 }, { "Herbalism", 2383 }, { "Skinning", 8613, 8617, 8618, 10768, 32678, 50305 }
local ENCHANTS = { "Enchanting", 13262, 7411 }
local SKILLS = { ore = MINING, herb = HERBS, leather = SKINS, enchant = ENCHANTS, [195000] = MINING, [195008] = HERBS, [195004] = SKINS }
-- what everybody begins with: the cloth for a level
local CLOTHS = { { 69, 33470 }, { 59, 21877 }, { 50, 14047 }, { 40, 4338 }, { 28, 4306 }, { 16, 2592 }, { 1, 2589 } }

local things, byId, byName              -- { id, name, group, places = texts, later places }, by item and by name
local groups                            -- { { key, title, things }, ... }
local tomes = {}                        -- Echo -> thing
local run

-- What there is

local function Load()
  if groups then
    return
  end

  groups, byId, byName = {}, {}, {}

  for _, group in ipairs(BN.FARMS) do
    local one = { key = group[1], title = group[2], things = {} }

    for index = 3, #group do
      local row = group[index]
      local thing = { id = row[1], name = row[2], group = one, texts = { select(3, unpack(row)) } }

      one.things[#one.things + 1], byId[thing.id], byName[lower(thing.name)] = thing, thing, thing
    end

    groups[#groups + 1] = one
  end
end

-- "30;5;7;30.7;58;399;808;Kobold Tunneler~Kobold Miner" is a place with creatures, "27;146;718529..." a round
local function Read(text)
  local zone, low, high, chance, many, x, y, names = match(text, "^(%d+);(%d+);(%d+);([%d%.]+);(%d+);(%d+);(%d+);(.+)$")

  if zone then
    local place = { zone = BN.ZONES[tonumber(zone)], low = tonumber(low), high = tonumber(high), chance = tonumber(chance), many = tonumber(many), names = {} }

    for name in gmatch(names, "[^~]+") do
      place.names[#place.names + 1] = name
    end

    if place.zone then
      place.map = place.zone.map
      place.x, place.y = BN.World(place.zone, x / 10, y / 10)

      return place
    end
  else
    local id, nodes, stops = match(text, "^(%d+);(%d+);(%d+)$")
    local one = BN.ZONES[tonumber(id)]

    if one then
      local place = { zone = one, map = one.map, many = tonumber(nodes), stops = {}, low = BN.ZoneLevel(one) or 1 }

      for px, py in gmatch(stops, "(%d%d%d)(%d%d%d)") do
        local wx, wy = BN.World(one, px / 10, py / 10)

        place.stops[#place.stops + 1] = { map = one.map, x = wx, y = wy }
      end

      place.high = place.low
      place.x, place.y = place.stops[1].x, place.stops[1].y

      return place
    end
  end
end

local function Places(texts)
  local list = {}

  for _, text in ipairs(texts) do
    list[#list + 1] = Read(text)
  end

  return list
end

Farm.Places = Places

-- What Ebonhold's own journal says about bosses: { boss, place, raid, chance on Normal, the best one on a Torment, dungeon }, the best one first

local drops, dropsFrom

-- 8.7, "30% x2" or "x1-2": the chance in percent
local function Chance(value)
  if type(value) == "table" then
    local best = 0

    for _, one in pairs(value) do
      best = max(best, (Chance(one)))
    end

    return Chance(value[1]), best
  end

  local number = type(value) == "number" and value or type(value) == "string" and (tonumber(match(value, "^([%d%.]+)%%")) or 100) or 0

  return number, number
end

-- a raid of a later release isn't open yet: which release it needs, and which one it is now
function Farm.Locked(drop)
  local now = drop.raid and drop.release and tonumber((BN.Call(BN.Part("RaidFinder", "GetRelease"))))

  if now and drop.release > now then
    return drop.release, now
  end
end

local function Drops(item)
  local data = BN.Part("JournalData")

  if type(data) ~= "table" then
    return {}
  end

  if dropsFrom ~= data then
    drops, dropsFrom = {}, data

    for _, kind in ipairs({ "dungeons", "raids" }) do
      for _, place in ipairs(type(data[kind]) == "table" and data[kind] or {}) do
        for _, boss in ipairs(type(place.bosses) == "table" and place.bosses or {}) do
          for _, row in ipairs(type(boss.loot) == "table" and boss.loot or {}) do
            local normal, best = Chance(row[2])

            drops[row[1]] = drops[row[1]] or {}
            -- "Hellfire Citadel: The Shattered Halls" is long, and everybody calls it by its own name
            table.insert(drops[row[1]], { boss = boss.name, place = gsub(place.name or "?", "^[^:]+: ", ""), number = tonumber(place.map), raid = kind == "raids", normal = normal, best = best,
              release = tonumber(place.release) })
          end
        end
      end
    end

    for _, list in pairs(drops) do
      table.sort(list, function(a, b)
        if a.best ~= b.best then
          return a.best > b.best
        end

        return tostring(a.boss) < tostring(b.boss)
      end)
    end
  end

  return drops[item] or {}
end

-- "Can be found on Mage-type enemies" -> the places with many of that kind, and what it's called
local function Foes(hint)
  local best

  for _, kind in ipairs(BN.FOES) do
    if find(hint, kind[1], 1, true) and (not best or #kind[1] > #best[1]) then
      best = kind
    end
  end

  if best then
    return Places({ select(2, unpack(best)) })
  end
end

-- where the door of a dungeon or raid is: { map, x, y, name, hint }, or nil
local function Door(number, name)
  local raid = BN.RAIDS[number or 0]

  if raid then
    return { map = raid[2], x = raid[3], y = raid[4], name = raid[1], hint = raid[5], stone = BN.GATES[number] }
  end

  return BN.Dungeon(number, name)
end

-- a tome, or something of Ebonhold's that bosses drop
local function Theirs(id)
  if tomes[id] then
    return tomes[id]
  end

  local bosses = Drops(id)
  local hints, tome = BN.Part("PerkDropSources"), BN.Part("PerkDatabase", id - OFFSET)
  local hint = type(hints) == "table" and hints[id - OFFSET]

  tome = type(tome) == "table" and tome.isTome

  if not bosses[1] and type(hint) ~= "string" and not tome then
    return nil
  end

  local kept = BN.Part("JournalData", "items", id)
  local name = GetItemInfo(id) or type(kept) == "table" and type(kept[1]) == "string" and kept[1] or nil
  local echo = id > OFFSET and GetSpellInfo(id - OFFSET)
  local thing = { id = id, name = name or echo and "Tome of Echo: " .. echo or "Item " .. id, tome = id - OFFSET > 200000, bosses = {}, places = {} }

  for _, drop in ipairs(bosses) do
    drop.dungeon = drop.dungeon or Door(drop.number, drop.place)
    thing.bosses[#thing.bosses + 1] = drop
  end

  if type(hint) == "string" then
    thing.hint = gsub(gsub(hint, "^Can be found ", ""), "%.$", "")
    thing.places = Foes(hint) or {}
  elseif not bosses[1] then
    thing.words = "Nobody has written down where this one drops. Other players may sell it at the auction house, or on the Player market in Moophisto's Tradesman Panel."
  end

  -- a name that isn't known yet comes with the next look
  if name or echo then
    tomes[id] = thing
  end

  return thing
end

-- the guide for an item, or for an affix with "affix:88", or nil
function Farm.Thing(id)
  if match(tostring(id), "^affix:%d+$") then
    return BN.Drops.Thing(match(id, "%d+"))
  end

  id = tonumber(id) or 0
  Load()

  local thing = byId[id]

  if thing then
    if not thing.places then
      thing.places, thing.bosses = Places(thing.texts), {}

      -- dust, essences and shards: nobody carries them, they're in the gear
      if thing.group.key == "enchant" then
        thing.gear = true
        thing.words = "It comes out of the gear that they drop: disenchant it. The chance is for a piece that gives it, as in the original game."
      end

      -- Ebonhold's own materials have places in the world, and bosses in its journal
      if id >= THEIRS then
        local theirs, panel = Theirs(id), _G.MoophistosTradesmanPanel
        local ok, words = pcall(type(panel) == "table" and panel.Reagent or tostring, id)

        thing.bosses = theirs and theirs.bosses or thing.bosses
        thing.words = ok and type(words) == "table" and words.words or nil
      end
    end

    return thing
  end

  return id >= THEIRS and Theirs(id) or nil
end

-- by the name that the call board uses
function Farm.Named(name)
  Load()

  local thing = byName[lower(name or "")]

  return thing and Farm.Thing(thing.id) or nil
end

-- The tomes in three groups: what the build that you follow still needs, what your class can use, and the rest. An Echo that comes without a tome isn't in them.
local shelf, shelfFrom                  -- the last two groups, and the data that they're made of

local function Tome(id, name, group, echo)
  group.things[#group.things + 1] = { id = id + OFFSET, name = "Tome of Echo: " .. name, short = lower(name), group = group, echo = echo }
end

local function Named(a, b)
  return a.short < b.short
end

local function Tomes()
  local data, build = BN.Part("PerkDatabase"), BN.Build()

  if type(data) ~= "table" then
    return {}
  end

  if shelfFrom ~= data or not shelf[1].things[1] then
    local mine, rest, seen = { key = "tomeclass", title = "Tomes for your class", things = {} }, { key = "tomes", title = "Tomes of other classes", things = {} }, {}

    for _, echo in ipairs(BN.Echoes.All().list) do
      if echo.tome then
        local id = BN.Echoes.TomeOf(echo)

        seen[id] = true
        Tome(id, echo.name, mine, echo)
      end
    end

    for id, one in pairs(data) do
      local name = type(one) == "table" and one.isTome and not one.disabled and not seen[id] and GetSpellInfo(id)

      if name then
        Tome(id, name, rest)
      end
    end

    table.sort(mine.things, Named)
    table.sort(rest.things, Named)
    shelf, shelfFrom = { mine, rest }, data
  end

  local wanted = { key = "tomebuild", title = "Tomes your build needs", things = {} }

  for _, wish in ipairs(build and build.class == BN.class and build.echoes or {}) do
    local echo = BN.Echoes.Echo(wish.g)

    if echo and echo.tome and not BN.Echoes.Unlocked(echo) then
      Tome(BN.Echoes.TomeOf(echo), echo.name, wanted, echo)
    end
  end

  return { wanted, shelf[1], shelf[2] }
end

local own

-- the groups for the page: { key, title, things }. The first one is what you need right now, the last one is Ebonhold's own.
function Farm.Groups()
  Load()

  if not own then
    local data = BN.Part("JournalData", "items")

    if type(data) == "table" then
      own = { key = "ebon", title = "More of Ebonhold's own", things = {} }

      for id, one in pairs(data) do
        -- 7 is the game's number for trade goods
        if id >= THEIRS and type(one) == "table" and one[4] == 7 and not byId[id] and Theirs(id) then
          own.things[#own.things + 1] = { id = id, name = one[1], group = own }
        end
      end

      table.sort(own.things, function(a, b) return a.id < b.id end)

      if own.things[1] then
        groups[#groups + 1] = own
      end
    end
  end

  local list = {}

  for _, from in ipairs({ groups, Tomes(), BN.Drops.Groups() }) do
    for _, group in ipairs(from) do
      list[#list + 1] = group.things[1] and group or nil
    end
  end

  return list
end

-- one of them by its key, or nil
function Farm.Group(key)
  for _, group in ipairs(Farm.Groups()) do
    if group.key == key then
      return group
    end
  end
end

-- everything with these words in its name, tomes too, and affixes also by what they do
function Farm.Search(text)
  local list, words, seen = {}, lower(text), {}

  for _, group in ipairs(Farm.Groups()) do
    for _, thing in ipairs(group.things) do
      if not seen[thing.id] and (find(lower(thing.name), words, 1, true) or thing.search and #words >= 3 and find(lower(thing.search), words, 1, true)) then
        list[#list + 1], seen[thing.id] = thing, true
      end
    end
  end

  -- every tome begins with the same words, so it's sorted by what comes after them
  table.sort(list, function(a, b) return (a.short or lower(a.name)) < (b.short or lower(b.name)) end)

  return list
end

-- How many you have: in your bags, and in all of your banks when Moophisto's Tradesman Panel is there. what: its number or its name
function BN.Have(what)
  local panel = _G.MoophistosTradesmanPanel
  local thing = type(what) == "string" and Farm.Named(what)
  local id = type(what) == "number" and what or thing and thing.id or tonumber(match(select(2, GetItemInfo(what)) or "", "item:(%d+)"))

  if id and type(panel) == "table" and type(panel.Have) == "function" then
    local ok, bags, banks = pcall(panel.Have, id)

    if ok and tonumber(bags) then
      return bags, tonumber(banks) or 0
    end
  end

  return GetItemCount(id or what) or 0, 0
end

-- What the call board's profession contracts want from you, and what the queue in Moophisto's Tradesman Panel still needs and you track there: { thing, need =
-- nil for as many as you like, have, from }
function Farm.Needs()
  local board, list, seen = BN.Board(), {}, {}

  local function Add(name, id, need, from)
    local thing = id and Farm.Thing(id) or Farm.Named(name)

    if thing and (need > 0 or from == "track") then
      local one = seen[thing.id]

      if not one then
        local bags, banks = BN.Have(thing.id)

        one = { thing = thing, need = 0, have = bags + banks, from = from }
        seen[thing.id], list[#list + 1] = one, one
      end

      one.need = one.need + need
    end
  end

  for _, one in ipairs(board and board.quests or {}) do
    local count, name = BN.Asks(one)
    local state = name and BN.State(one)

    if state == BN.FREE or state == BN.TAKEN then
      Add(name, nil, count, "contract")
    end
  end

  local panel = _G.MoophistosTradesmanPanel

  if type(panel) == "table" and type(panel.Needs) == "function" then
    local ok, needs = pcall(panel.Needs)

    for _, one in ipairs(ok and type(needs) == "table" and needs or {}) do
      Add(one.name, tonumber(one.id), tonumber(one.need) or 0, one.from == "wish" and "wishlist" or one.from == "track" and "track" or "queue")
    end
  end

  table.sort(list, function(a, b)
    if (a.have < a.need) ~= (b.have < b.need) then
      return a.have < a.need
    end

    return a.thing.name < b.thing.name
  end)

  return list
end

-- Which place

function Farm.TooHard(place)
  return (place.low or 0) > UnitLevel("player") + HARD
end

-- can you get there? Not without a waystone on another continent, and a beginner had better not try the other side's home zones
function Farm.Reaches(place)
  local homes = HOMES[UnitFactionGroup("player") == "Horde" and "Alliance" or "Horde"]

  if place.zone and UnitLevel("player") < NEWBIE and homes[place.zone.id] then
    return false
  end

  return place.map == BN.map or BN.StoneNear(place) ~= nil
end

-- how good a place is for you: what it brings, less when it's far below your level, and more when you're in that zone
local function Score(place)
  local level = UnitLevel("player")
  -- nobody knows the chance: about one in five, like in the raids
  local score = place.stops and place.many or ((place.chance or 0) > 0 and place.chance or 20) * min(place.many, 45)

  if Farm.TooHard(place) then
    return -place.low
  elseif not place.stops and place.high < level - EASY then
    score = score * 0.8
  end

  return place.zone ~= nil and place.zone == BN.zone and score * 3 or score
end

-- the places of a thing: the best one for you first, then those that you can't get to yet, and what's too hard last
function Farm.Best(thing)
  local list, score, class = {}, {}, {}

  for index, place in ipairs(thing.places) do
    place.at = index
    list[index], score[place] = place, Score(place)
    class[place] = Farm.TooHard(place) and 3 or Farm.Reaches(place) and 1 or 2
  end

  table.sort(list, function(a, b)
    if class[a] ~= class[b] then
      return class[a] < class[b]
    elseif score[a] ~= score[b] then
      return score[a] > score[b]
    end

    return a.at < b.at
  end)

  return list
end

-- the bosses that have it: the open ones first
function Farm.Bosses(thing)
  local list = {}

  for _, late in ipairs({ false, true }) do
    for _, drop in ipairs(thing.bosses) do
      if (Farm.Locked(drop) ~= nil) == late then
        list[#list + 1] = drop
      end
    end
  end

  return list
end

-- the profession that it needs, and whether you have it
function Farm.Skill(thing)
  local skill = SKILLS[thing.id] or SKILLS[thing.group and thing.group.key or ""]

  if not skill then
    return nil
  end

  for index = 2, #skill do
    if IsSpellKnown(skill[index]) then
      return skill[1], true
    end
  end

  return skill[1], false
end

-- something to begin with, when nothing is needed
function Farm.First()
  for _, one in ipairs(CLOTHS) do
    if UnitLevel("player") >= one[1] then
      return Farm.Thing(one[2])
    end
  end
end

-- how many you have, in your bags and in your banks
local function Count(id)
  if type(id) == "string" then
    return BN.Drops.InBags(id), 0
  end

  local bags, banks = BN.Have(id)

  return bags + banks, banks
end

-- "about 100 runs", or "nearly every time"
function Farm.Runs(drop)
  if drop.affix then
    return format("rank V %s", BN.Drops.Words((select(2, BN.Drops.Chance(drop.affix, BN.Drops.Torment())))))
  end

  local best = drop.best

  if best >= 99.5 then
    return "every time"
  elseif best <= 0 then
    return "nobody knows how often"
  end

  return format("about %s", BN.Plural(floor(100 / best + 0.5), "run"))
end

-- "1%", "8.7%", and "on Torment" for what doesn't drop on Normal
function Farm.Percent(drop)
  if drop.affix then
    return format("%s items", BN.Drops.Words((BN.Drops.Chance(drop.affix, BN.Drops.Torment()))))
  end

  local best = drop.best

  return (best >= 10 and format("%d%%", best + 0.5) or gsub(format("%.1f%%", best), "%.0%%", "%%")) .. (drop.normal <= 0 and best > 0 and " on Torment" or "")
end

-- On the way

-- the groups of creatures that belong to a place, by the names that bring the item
local function Spots(place)
  local list = {}

  for _, name in ipairs(place.names or {}) do
    for _, spot in ipairs(BN.Spawns(place.map, name) or {}) do
      if BN.Yards(place.x, place.y, spot.x, spot.y) <= REACH then
        list[#list + 1] = { map = place.map, x = spot.x, y = spot.y, count = spot.count, name = name }
      end
    end
  end

  if not list[1] then
    list[1] = { map = place.map, x = place.x, y = place.y, name = place.names and place.names[1] }
  end

  return list
end

function Farm.On()
  return run ~= nil
end

function Farm.Run()
  return run
end

-- Begins: thing, and one of its places or one of its bosses. goal: how many you want, or nil for as many as you like.
function Farm.Begin(thing, place, goal)
  if BN.Switch.Blocks("farm", function() Farm.Begin(thing, place, goal) end) then
    return
  end

  place = place or Farm.Best(thing)[1] or Farm.Bosses(thing)[1]

  if not place then
    return BN.Say("I don't know yet where to get %s.", thing.name)
  end

  -- what was on before comes back after it
  local before = run and run.before or nil

  if BN.Mode() == "routes" and BN.Routes.Run() then
    before = { "routes", BN.Routes.Run().zone.id }
  elseif BN.Mode() == "level" then
    before = { "level" }
  elseif BN.Mode() == "path" then
    before = { "path" }
  end

  run = { thing = thing, place = place, goal = goal and goal > 0 and goal or nil, began = GetTime(), had = (Count(thing.id)), visited = {}, stay = {}, kills = 0, before = before, names = {} }

  for _, name in ipairs(place.names or { place.boss }) do
    run.names[name] = true
  end

  if place.boss then
    run.spots = {}
  elseif place.stops then
    -- into the round where you are
    run.spots, run.at = place.stops, 1

    local x, y, z, map = BN.Here()
    local best

    for index, stop in ipairs(x and map == place.map and place.stops or {}) do
      local far = BN.Ways.Ride(map, x, y, z, { x = stop.x, y = stop.y }) or 99999

      if not best or far < best then
        best, run.at = far, index
      end
    end
  else
    run.spots = Spots(place)
  end

  local now = run

  BN.SetMode("farm")
  run = now
  -- for after the next login
  BN.me.farm = { id = thing.id, goal = run.goal, at = place.at, boss = place.boss, where = place.boss and place.place or nil, before = before }
  Farm.Think()
end

function Farm.End()
  run = nil
  BN.me.farm = nil
end

-- after a login or a /reload it goes on
function Farm.Resume()
  local kept = BN.me.farm
  local thing = kept and Farm.Thing(kept.id)
  local place = thing and kept.at and thing.places[kept.at]

  for _, drop in ipairs(thing and kept.boss and thing.bosses or {}) do
    place = place or drop.boss == kept.boss and (not kept.where or drop.place == kept.where) and drop or nil
  end

  if place then
    place.at = kept.at
    Farm.Begin(thing, place, kept.goal)
    run.before = kept.before
    BN.me.farm.before = kept.before
  else
    BN.me.farm = nil
  end
end

-- your click when it's done: what was on before goes on
local function Back()
  local before = run and run.before

  if before and before[1] == "routes" and BN.ZONES[before[2] or 0] then
    BN.Routes.Begin(BN.ZONES[before[2]])
  elseif before and before[1] == "level" then
    BN.Level.Begin()
  elseif before and before[1] == "path" then
    BN.Path.Begin()
  else
    Farm.End()
    BN.SetMode(nil)
  end
end

-- how many you've got since the start, and how many that is in an hour
function Farm.Got()
  local got = max(0, Count(run.thing.id) - run.had)
  local time = max(60, GetTime() - run.began)

  return got, floor(got * 3600 / time + 0.5)
end

local function Next(spot, rest)
  run.visited[spot] = GetTime() + (rest or BACK)
  run.target = nil
end

-- have you got what you came for?
function Farm.Full()
  return run ~= nil and run.full and true or false
end

-- /bull next
function Farm.Next()
  if run and run.at then
    run.at, run.target = run.at % #run.spots + 1, nil
  elseif run and run.target then
    Next(run.target)
  end

  Farm.Think()
  BN.Changed()
end

local function Resting(spot)
  return (run.visited[spot] or 0) > GetTime()
end

function Farm.Think()
  if not run then
    return
  end

  -- a tome that you've got, or that somebody has learned: there's nothing left to do
  local count = Count(run.thing.id)

  run.full = run.goal and count >= run.goal or (run.thing.tome or run.thing.affix) and count > run.had or run.path and not run.path() or false

  if run.place.boss then
    local dungeon = run.place.dungeon

    run.target = not IsInInstance() and dungeon and { map = dungeon.map, x = dungeon.x, y = dungeon.y, dungeon = dungeon } or nil
    return
  end

  local x, y, _, map = BN.Here()

  if not x then
    run.target = nil
    return
  end

  if run.at then
    local stop = run.spots[run.at]

    -- a stop that you ride past counts, and so does the next one when a shortcut leads there first
    for step = 0, 1 do
      local index = (run.at + step - 1) % #run.spots + 1
      local one = run.spots[index]

      if map == one.map and BN.Yards(x, y, one.x, one.y) <= PASSED then
        run.at = index % #run.spots + 1
        stop = run.spots[run.at]
        break
      end
    end

    run.target = stop
    return
  end

  local target = run.target

  if target and map == target.map and BN.Rounds.Over(run.stay, target, x, y, LOOKED, STAY) then
    Next(target)
  end

  target = run.target

  if not target or Resting(target) then
    local best, cost, soonest

    for _, spot in ipairs(run.spots) do
      local far = map == spot.map and BN.Yards(x, y, spot.x, spot.y) or 0

      if not Resting(spot) and (not best or far < cost) then
        best, cost = spot, far
      end

      if not soonest or (run.visited[spot] or 0) < (run.visited[soonest] or 0) then
        soonest = spot
      end
    end

    -- when all of them are resting, the one that has rested longest
    run.target = best or soonest
  end
end

-- "12 so far, 40 an hour"
local function Sum()
  local got, rate = Farm.Got()

  if run.thing.affix then
    local rank = select(2, BN.Drops.InBags(run.thing.id))
    local kills = run.kills > 0 and format("%s so far", BN.Plural(run.kills, "boss", "bosses")) or ""

    return rank > 0 and format("%s%sin your bags at rank %s", kills, kills ~= "" and ", " or "", BN.ROMAN[rank] or rank) or kills
  elseif run.thing.tome then
    return run.kills > 0 and format("%s so far", BN.Plural(run.kills, "kill")) or ""
  end

  return got > 0 and format("%d so far, %s an hour", got, BN.Number(rate)) or ""
end

-- The words for the pointer
function Farm.Show()
  if not run then
    return nil
  end

  local thing, place, target = run.thing, run.place, run.target
  local view = { target = target, title = thing.name, sign = "Head" }
  local count, banks = Count(thing.id)

  if run.goal then
    view.title = format("%s %d/%d", thing.name, min(count, run.goal), run.goal)
  end

  if run.full then
    view.target = nil
    view.line = (thing.tome or thing.affix) and "You've got it!" or "That's enough"
    view.note = banks > 0 and not thing.tome and format("%d of them are in your banks", banks) or nil
    view.button = { run.before and (run.before[1] == "routes" and "Back to the route" or run.before[1] == "path" and "Next step" or "Back to leveling") or "Done", Back, run.before and "Goes on with what was on before." or "Ends the farming." }

    if not thing.tome then
      view.other = { "Go on", function()
        run.goal, run.full = nil, false
        Farm.Think()
      end, "As many as you like." }
    end

    return view
  end

  view.note = Sum()

  -- a step on the way of a profession
  if run.path and run.path() then
    view.note = run.path() .. (view.note ~= "" and ", " .. view.note or "")
  end

  local late, now = Farm.Locked(place)
  local inside = IsInInstance()
  local here = inside and BN.InDungeon()

  if late then
    view.line, view.note = BN.Speak("%s isn't open yet", place.place), format("It comes with release %d, the realm is at %d", late, now)
    view.target = nil
    view.button = { "Other places", function() BN.OpenPage("farm", thing.id) end, "Shows who else has it." }

    return view
  elseif inside and (not place.boss or here and place.dungeon and here.map and place.dungeon.map ~= nil and here.name ~= place.dungeon.name and here.name ~= place.place) then
    -- nobody finds a kobold in a dungeon
    view.line, view.note = "Walk out of here first", place.boss and BN.Speak("then it goes on to %s", place.place) or BN.Speak("then it goes on in %s", place.zone.name)

    return view
  elseif place.boss then
    view.line = inside and format("%s, %s", place.boss, Farm.Percent(place)) or BN.Speak("%s in %s", place.boss, place.place)
    view.note = target and place.dungeon.hint or view.note ~= "" and view.note or format("%s, %s", Farm.Percent(place), Farm.Runs(place))
  elseif run.at then
    view.line = format("stop %d of %d", run.at, #run.spots)
    view.other = { "Next stop", Farm.Next, "Moophisto goes to the next stop of the round." }
  else
    view.line = target and target.name or place.names[1]

    if place.chance > 0 and place.chance < 100 then
      view.line = format("%s, %s%%", view.line, (gsub(format("%.1f", place.chance), "%.0$", "")))
    end

    view.other = { "Next group", Farm.Next, "Moophisto goes to another group of them. This one comes again in a few minutes." }
  end

  local x, _, _, map = BN.Here()

  if target and x and map ~= target.map and not BN.StoneNear(target) then
    -- no arrow and no waystone can lead there
    view.line = place.zone and BN.LANDS[target.map] and BN.Speak("%s, in %s", place.zone.name, BN.Tongue(BN.LANDS[target.map])) or view.line
    view.note = "You have no waystone there yet"
    view.button = { "Other places", function() BN.OpenPage("farm", thing.id) end, "Shows where else you can get it." }
    view.other = nil

    return view
  elseif place.zone and place.zone ~= BN.zone then
    -- which zone it means, as long as you're in another one
    view.note = BN.Speak("in %s", place.zone.name) .. (view.note ~= "" and ", " .. view.note or "")
  end

  local stone, far = nil, nil

  if target then
    stone, far = BN.Trip(target)
  end

  if stone and (BN.Ride(target, (far + SHORTCUT) * 4) or 99999) > far + SHORTCUT then
    view.button = { "Teleport", function() BN.Go(stone) end, format("To %s, only %d yards from there.", stone.name, far) }
  end

  return BN.WayOut(view)
end

-- What you and your group kill: only the ones that have it. In another language of the game their names are other ones, then all of them count.
BN.Log(function(_, _, _, _, _, _, name)
  if run and (run.names[name or ""] or sub(GetLocale(), 1, 2) ~= "en") then
    run.kills = run.kills + 1
  end
end, "PARTY_KILL")

BN.Start(function()
  local shown

  BN.Every(0.5, function()
    if not run then
      return
    end

    Farm.Think()

    -- the words change with the place, with what's in the bags and with the kills
    local now = format("%s:%s:%s:%d:%d:%d", tostring(run.target), tostring(run.full), tostring(IsInInstance()), (Count(run.thing.id)), run.kills, floor((GetTime() - run.began) / 60))

    if now ~= shown then
      shown = now
      BN.Changed()
    end
  end)
end)

-- For other addons: BullNecessities.Farm(item) opens the guide for an item, BullNecessities.CanFarm(item) says whether there is one, and
-- BullNecessities.Lead("Dalaran", 48.2, 39.1, "Tailoring: Torment Master") lets the hand lead to a place on a map of the game.
-- BullNecessities.BuildAffixes() says which affixes the build that you follow wants, as Ebonhold's numbers for their families, and the name of that build.
-- BullNecessities.Builds() says which build every character of yours on this realm follows, and the Echoes in it.
local door = {}

-- A whisper that's ready to go out, for Moophisto's Tradesman Panel and whoever else wants to. true when Moo Chat has taken it.
function door.Whisper(name, text)
  return BN.TakeWhisper and BN.TakeWhisper(name, text) or false
end

-- how big all windows should be that nobody has given a size of their own, in percent
function door.WindowSize()
  return BN.opt and tonumber(BN.opt.winsize) or 100
end

-- and their words
function door.TextSize()
  return BN.opt and tonumber(BN.opt.textsize) or 100
end

-- the gear lock, for the bag of Moophisto's Tradesman Panel: is it on, and is that something to wear? Then a right-click on it only asks.
function door.GearLocked(link)
  return BN.ready and BN.GearLock.Holds(link) or false
end

function door.TryGear(bag, slot)
  BN.GearLock.Try(bag, slot)
end

-- does this one have Moophisto's own key?
function door.Tester()
  return BN.ready and BN.Bell.CanRing() and true or false
end

-- does the Toolbelt's vendor sell by itself?
function door.SellsItself()
  return BN.opt and BN.Belt.Owns("vendor") and BN.Belt.SellsItself() or false
end

-- why this addon has put an item on Ebonhold's list of what's never sold: "better", "affix", "auction", "own", "board", "boe", "dust", "yours", "new", or nil
-- "learn", a tome or recipe that you can still learn, isn't told: the panel has no word for it and then says that it's protected
function door.Saves(id)
  local why = BN.db and BN.db.saved and BN.Belt.ReasonOf(id) or nil

  return why ~= "learn" and why or nil
end

-- Does the pointer have the button for what waits to be disenchanted? Whoever has switched that popup off doesn't want the panel's either.
function door.Dusts()
  return BN.opt and (BN.opt.strip or not BN.opt.dustask) and true or false
end

-- the question in the world or guild chat for affixes. family: Ebonhold's number of one, or nil for all that the build wants that you follow
function door.AskAffixes(family)
  BN.AskAffixes(tonumber(family))
end

-- when the Toolbelt's vendor has taken something by itself, in the seconds of GetTime()
function door.SoldAt()
  return BN.Belt.SoldAt()
end

_G.BullNecessities = door

function door.BuildAffixes()
  local build = BN.ready and BN.Build()

  if build then
    return BN.Copy(build.affixes or {}), build.name
  end
end

-- name of the character -> { id, at, name, class, echoes = { { number of the Echo, stacks }, ... } }, what counts most first. at: when it was changed for the last time
local told = {}                         -- the same, until something in the build changes

function door.Builds()
  local list, realm = {}, "-" .. GetRealmName()

  for key, one in pairs(BN.ready and BN.db.characters or {}) do
    local who = type(key) == "string" and string.sub(key, -#realm) == realm and string.sub(key, 1, -#realm - 1)
    local build = who and type(one) == "table" and one.build and BN.BuildById(one.build)

    if build and build.class == (key == BN.name .. realm and BN.class or one.class) then
      local old, echoes = told[who], {}

      if not old or old.id ~= build.id or old.at ~= build.at or old.name ~= build.name or old.count ~= #build.echoes then
        for _, wish in ipairs(build.echoes) do
          local echo = BN.Echoes.Echo(wish.g, build.class)

          echoes[#echoes + 1] = echo and { BN.Echoes.TomeOf(echo), wish.n or 0 } or nil
        end

        -- as long as the game doesn't know all of them it's asked again
        old = { id = build.id, at = build.at, name = build.name, class = build.class, echoes = echoes, count = #echoes }
        told[who] = old
      end

      list[who] = old
    end
  end

  return list
end

-- A message for somebody who's offline: it goes out as soon as he's back, see Later.lua. Without Moo Chat the panel does that itself.
function door.Later(name, text)
  if not BN.ready or not BN.Does("chat") or type(name) ~= "string" or type(text) ~= "string" or strtrim(text) == "" then
    return false
  end

  BN.Later.Keep(name, BN.Chat.Cut(strtrim(text)))

  return true
end

-- the first one that waits for a player, or nil
function door.LaterFor(name)
  local list = BN.ready and BN.Does("chat") and type(name) == "string" and BN.Later.For(name) or {}

  return list[1] and list[1].text or nil
end

function door.LaterDrop(name)
  if BN.ready and type(name) == "string" then
    BN.Later.Drop(name)
  end
end

function door.CanFarm(item)
  local thing = BN.ready and Farm.Thing(item)

  return thing ~= nil and thing ~= false and (thing.places[1] or thing.bosses[1]) ~= nil or false
end

-- go: the hand leads there right away, otherwise the page shows all places. boss: the name of the boss or of the zone that it should be.
function door.Farm(item, go, boss)
  local thing = BN.ready and Farm.Thing(item)

  if not thing then
    return false
  elseif go then
    local place

    -- a boss that has it often is better than looking for some kind of enemy
    for _, one in ipairs(Farm.Bosses(thing)) do
      if one.boss == boss or not boss and not place and not Farm.Locked(one) and (one.best >= 30 or not thing.places[1]) then
        place = one
      end
    end

    for _, one in ipairs(thing.places) do
      if boss and one.zone and one.zone.name == boss then
        place = one
      end
    end

    Farm.Begin(thing, place)
  else
    BN.OpenPage("farm", thing.id)
  end

  return true
end

function door.Lead(file, px, py, words)
  for _, zone in pairs(BN.ready and tonumber(px) and tonumber(py) and BN.ZONES or {}) do
    if zone.key == file then
      local x, y = BN.World(zone, px, py)

      BN.Lead.Begin({ map = zone.map, x = x, y = y, zone = zone }, tostring(words or zone.name))

      return true
    end
  end

  return false
end
