-- Moo's Map (Moophisto's order, January 1, 2027, after a player's wish): a world map of our own, in a window, for everything that this addon knows about places. This file knows what belongs on which map, PageAtlas.lua
-- draws it. The game's own map stays as it is, and nothing here touches it: the map key opens this one instead, and whoever doesn't want that takes it back with one click.
-- All positions are the game's own yards, like in World.lua: x goes north, y goes west.

local _, BN = ...
local CreateFrame = MooSize.Frame

local abs, max, min = math.abs, math.max, math.min
local find, format, lower = string.find, string.format, string.lower

local Atlas = {}

BN.Atlas = Atlas

-- { left, right, top, bottom, name, map }: the borders of the four continents on their own pictures
local LANDS = { Kalimdor = { 17066.6, -19733.2, 12799.9, -11733.3, "Kalimdor", 1 }, Azeroth = { 18171.97, -22569.21, 11176.34, -15973.34, "Eastern Kingdoms", 0 },
  Expansion01 = { 12996.04, -4468.04, 5821.36, -5821.36, "Outland", 530 }, Northrend = { 9217.15, -8534.25, 10593.38, -1240.89, "Northrend", 571 } }
local ORDER = { "Kalimdor", "Azeroth", "Expansion01", "Northrend" }
local CITY = { Dalaran = 2 }            -- zones whose picture has floors
local MOST = 300                        -- so many places with herbs, ore and so on at once
local LEAST = 2                         -- so many letters until the search begins
local FOUND = 60                        -- so many things that it finds at most
local PINS = 200                        -- so many pins of your own

-- What's on the map: { key, name, the sign in Places.tga, color, tip, off at first }. The order is that of the list, and what comes first lies on top of the others.
local LAYERS = {
  { "stones", "Waystones", 1, { 0.42, 0.76, 1 }, "All waystones. Those that you haven't found yet are gray." },
  { "contracts", "Contracts", 2, { 0.97, 0.75, 0.28 }, "What the call board has for each zone, and where it is." },
  { "quests", "Quests", 3, { 1, 0.89, 0.42 }, "Where the quests in your log lead to, as far as the game says it." },
  { "portals", "Demonic Portals", 4, { 0.78, 0.55, 1 }, "Those that are open right now. The server only says it for the continent that you're on." },
  { "doors", "Dungeons and raids", 5, { 1, 0.62, 0.38 }, "The doors of dungeons and raids. You can look inside of each one." },
  { "boards", "Call boards", 11, { 0.87, 0.74, 0.55 }, "Those that you or other players have found." },
  { "rares", "Rare creatures", 6, { 0.85, 0.89, 0.97 }, "Where rare creatures have their homes. Whether one is there right now only shows when you're close.", true },
  { "nodes", "Herbs, ore and more", 7, { 0.55, 0.88, 0.5 }, "Only on the map of a zone: herbs are round, ore is a diamond, pools are triangles and chests squares. Which kinds you see is up to the page for them in Moo's Farm.", true },
  { "healers", "Spirit Healers", 12, { 0.8, 0.95, 0.95 }, "Where you come back when you've died.", true },
  { "pins", "My pins", 14, { 1, 0.56, 0.78 }, "Places that you've marked yourself. Click anywhere on the map, and then on \"Pin on map\"." },
}
-- what isn't a layer, because it's always there
local GOAL = { "goal", "Where Moophisto leads you", 15, { 1, 0.8, 0.3 } }
local BOSS = { "bosses", "Bosses", 16, { 1, 0.62, 0.38 } }
local SORTS = { h = { 7, "nodeherb", 1 }, o = { 8, "nodeore", 2 }, f = { 9, "nodepool", 3 }, c = { 10, "nodechest", 4 } }

local by = { goal = GOAL, bosses = BOSS }
local views = {}                        -- key -> the map
local zones, halls = {}, nil            -- the lists for the two menus

for _, one in ipairs(LAYERS) do
  by[one[1]] = one
end

Atlas.LAYERS, Atlas.BY, Atlas.ORDER = LAYERS, by, ORDER

-- Is a layer switched on? Only what somebody has changed is kept.
function Atlas.On(key)
  local own = BN.Under(BN.opt, "atlaslayers")[key]

  if own == nil then
    return not (by[key] and by[key][6])
  end

  return own
end

function Atlas.Set(key, on)
  BN.Under(BN.opt, "atlaslayers")[key] = on and true or false
  BN.Changed()
end

-- The maps: { kind = "land", "zone" or "hall", key = the name of its pictures, name, map = the continent, left, right, top, bottom, zone, floors = { numbers } or nil }

function Atlas.Land(key)
  local one = LANDS[key]

  if one and not views[key] then
    views[key] = { kind = "land", key = key, name = one[5], map = one[6], left = one[1], right = one[2], top = one[3], bottom = one[4] }
  end

  return one and views[key]
end

function Atlas.LandOf(map)
  for key, one in pairs(LANDS) do
    if one[6] == map then
      return Atlas.Land(key)
    end
  end
end

function Atlas.Zone(zone)
  if not zone then
    return nil
  end

  -- the others have names
  local key = zone.id

  if not views[key] then
    local floors

    for index = 1, CITY[zone.key] or 0 do
      floors = floors or {}
      floors[index] = index
    end

    views[key] = { kind = "zone", key = zone.key, name = zone.name, map = zone.map, left = zone.left, right = zone.right, top = zone.top, bottom = zone.bottom, zone = zone, floors = floors }
  end

  return views[key]
end

local function Journal()
  local list = {}

  for _, part in ipairs({ BN.Part("Journal", "INSTANCES"), BN.Part("JournalData", "instances"), BN.Part("JournalData", "raids"), BN.Part("JournalData", "dungeons") }) do
    for _, one in ipairs(type(part) == "table" and part or {}) do
      list[#list + 1] = one
    end
  end

  return list
end

-- all dungeons and raids that have a picture, by their names
function Atlas.Halls()
  if halls and halls[1] then
    return halls
  end

  halls = {}

  local seen = {}

  for _, one in ipairs(Journal()) do
    if type(one) == "table" and type(one.file) == "string" and one.file ~= "" and type(one.name) == "string" and not seen[one.file] then
      local has, floors, known = {}, {}, BN.HALLS[one.file]

      for _, boss in ipairs(type(one.bosses) == "table" and one.bosses or {}) do
        has[type(boss.pin) == "table" and tonumber(boss.pin[1]) or 0] = true
      end

      for number in pairs(known and known.floors or {}) do
        has[number] = true
      end

      -- the picture without a number is only there when none has one
      for number in pairs(has) do
        if number > 0 then
          floors[#floors + 1] = number
        end
      end

      table.sort(floors)
      seen[one.file] = true
      halls[#halls + 1] = { kind = "hall", key = one.file, name = one.name, id = tonumber(one.map), floors = floors[2] and floors or nil, first = floors[1] or 0 }
    end
  end

  table.sort(halls, function(a, b) return a.name < b.name end)

  return halls
end

-- the inside of a dungeon, by the number of its map or the name of its pictures
function Atlas.Hall(what)
  for _, one in ipairs(Atlas.Halls()) do
    if one.id == what or one.key == what then
      return one
    end
  end
end

-- the zones of a continent, by their names
function Atlas.Zones(map)
  if not zones[map] then
    local list = {}

    for _, zone in pairs(BN.ZONES) do
      if zone.map == map then
        list[#list + 1] = zone
      end
    end

    table.sort(list, function(a, b) return a.name < b.name end)
    zones[map] = list
  end

  return zones[map]
end

-- the map that you're on right now, and its floor
function Atlas.Here()
  if IsInInstance() then
    local file = BN.Over.Goal and select(3, BN.Over.Goal())
    local hall = Atlas.Hall(file and file ~= "" and file or GetMapInfo() or "")

    if hall then
      local level = BN.Over.Floor()

      return hall, level > 0 and level or hall.first
    end
  end

  return Atlas.Zone(BN.zone) or Atlas.LandOf(BN.map) or Atlas.Land("Kalimdor")
end

-- the map above this one: a zone lies on its continent, and a dungeon where its door is
function Atlas.Above(view)
  local door = view.kind == "hall" and (BN.DUNGEONS[view.id] or BN.RAIDS and BN.RAIDS[view.id])

  if view.kind == "zone" then
    return Atlas.LandOf(view.map)
  elseif door then
    local map, x, y = type(door[3]) == "number" and door[3], door[4], door[5]

    if BN.RAIDS and door == BN.RAIDS[view.id] then
      map, x, y = door[2], door[3], door[4]
    end

    return Atlas.Zone(BN.ZoneAt(map, x, y)) or Atlas.LandOf(map)
  end
end

-- Where a place is on a map, both from 0 to 1, and back
function Atlas.Spot(view, x, y)
  return (view.left - y) / (view.left - view.right), (view.top - x) / (view.top - view.bottom)
end

function Atlas.Yards(view, px, py)
  return view.top - py * (view.top - view.bottom), view.left - px * (view.left - view.right)
end

-- what the map's pictures are called, without their number
function Atlas.File(view, level)
  return format("Interface\\WorldMap\\%s\\%s", view.key, (level or 0) > 0 and view.key .. level .. "_" or view.key)
end

-- What only the game knows about a zone, and only says about the map that's shown: what you've discovered, and where your quests are. So the map is turned there for a moment and back, and nobody notices, see Hold.lua.
-- Gives back { extras = { { texture, wide, high, left, top } }, quests = { { x, y from 0 to 1, title, done, what } } }.
function Atlas.Read(view)
  local seen = { extras = {}, quests = {} }

  if view.kind ~= "zone" then
    return seen
  end

  BN.Hold.Quiet(function()
    SetMapByID(view.zone.id)

    if GetMapInfo() ~= view.key then
      return
    end

    for index = 1, GetNumMapOverlays and GetNumMapOverlays() or 0 do
      local texture, wide, high, left, top = GetMapOverlayInfo(index)

      if texture and texture ~= "" and (wide or 0) > 0 and (high or 0) > 0 then
        seen.extras[#seen.extras + 1] = { texture, wide, high, left, top }
      end
    end

    if not (_G.QuestMapUpdateAllQuests and _G.QuestPOIUpdateIcons and _G.QuestPOIGetQuestIDByVisibleIndex and _G.QuestPOIGetIconInfo) then
      return
    end

    local count = _G.QuestMapUpdateAllQuests() or 0

    _G.QuestPOIUpdateIcons()

    for index = 1, count do
      local id, line = _G.QuestPOIGetQuestIDByVisibleIndex(index)
      local _, x, y = nil, nil, nil

      if id then
        _, x, y = _G.QuestPOIGetIconInfo(id)
      end

      if x and y and (x > 0 or y > 0) and line then
        local title, _, _, _, _, _, done = GetQuestLogTitle(line)
        local parts = {}

        for part = 1, not done and GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(line) or 0 do
          local text, _, over = GetQuestLogLeaderBoard(part, line)

          parts[#parts + 1] = not over and text or nil
        end

        seen.quests[#seen.quests + 1] = { x, y, title or "?", done == 1, table.concat(parts, "\n") }
      end
    end
  end)

  -- the game's list of them belongs to its own map again
  if _G.QuestMapUpdateAllQuests and _G.QuestPOIUpdateIcons then
    _G.QuestMapUpdateAllQuests()
    _G.QuestPOIUpdateIcons()
  end

  return seen
end

-- The parts of a zone that you haven't discovered: Ebonhold's own addon has a list of them all. { { texture, wide, high, left, top } }, or nil when that isn't there.
function Atlas.Fog(view, seen)
  local dragon = _G.DragonUI
  local data = type(dragon) == "table" and type(dragon.WorldMap) == "table" and dragon.WorldMap.FogData
  local own = view.kind == "zone" and type(data) == "table" and data[view.key]

  if type(own) ~= "table" then
    return nil
  end

  local there, list = {}, {}

  for _, one in ipairs(seen.extras) do
    there[lower(one[1])] = true
  end

  for name, number in pairs(own) do
    local texture = type(name) == "string" and format("Interface\\WorldMap\\%s\\%s", view.key, name)

    if texture and type(number) == "number" and not there[lower(texture)] then
      list[#list + 1] = { texture, number % 1024, math.floor(number / 1024) % 1024, math.floor(number / 1048576) % 1024, math.floor(number / 1073741824) % 1024 }
    end
  end

  return list
end

-- The zone on a continent's picture that the mouse is on, both from 0 to 1. The game knows the real borders, but again only for the map that's shown. { zone, texture, wide, high, left, top: its bright shape }
local lit = {}

function Atlas.Under(view, px, py)
  if view.kind ~= "land" or px < 0 or px > 1 or py < 0 or py > 1 then
    return nil
  end

  local key = format("%s:%d:%d", view.key, px * 200, py * 200)

  if lit[key] == nil then
    local one = false

    if _G.UpdateMapHighlight then
      BN.Hold.Quiet(function()
        for index, name in ipairs(ORDER) do
          if name == view.key then
            SetMapZoom(index)
          end
        end

        if GetMapInfo() == view.key then
          local _, file, wide, high, x, y, left, top = _G.UpdateMapHighlight(px, py)

          for _, zone in ipairs(file and Atlas.Zones(view.map) or {}) do
            if lower(zone.key) == lower(file) then
              one = { zone = zone, texture = format("Interface\\WorldMap\\%s\\%sHighlight", file, file), u = wide, v = high, wide = x, high = y, left = left, top = top }
            end
          end
        end
      end)
    else
      -- nobody says it: the one whose middle is the nearest, measured by how big it is
      local x, y = Atlas.Yards(view, px, py)
      local least

      for _, zone in ipairs(Atlas.Zones(view.map)) do
        local off = max(abs(x - (zone.top + zone.bottom) / 2) / (zone.top - zone.bottom), abs(y - (zone.left + zone.right) / 2) / (zone.left - zone.right))

        if off < 0.5 and (not least or off < least) then
          one, least = { zone = zone }, off
        end
      end
    end

    lit[key] = one
  end

  return lit[key] or nil
end

-- What's on a map. Each: { layer, sign, tint, x, y = its place on the picture from 0 to 1, name, line = more words, spot = where that is in the world, small, stone, contract, portal, node, hall, zone, pin, boss }

local function Say(...)
  return BN.Speak(...)
end

local function Count(list)
  return #list == 1 and BN.Tongue("1 contract") or Say("%d contracts", #list)
end

-- pause: is called with what each step costs, for whoever does it a bit at a time. seen: from Atlas.Read. quick: without herbs and ore, they take the longest. Gives back the pins and how many each layer has, also of those that are switched off.
function Atlas.Pins(view, level, seen, pause, quick)
  local list, count = {}, {}

  local function Add(key, pin)
    count[key] = (count[key] or 0) + 1

    if key == "bosses" or Atlas.On(key) then
      pin.layer, pin.sign, pin.tint = key, pin.sign or by[key][3], pin.tint or by[key][4]
      list[#list + 1] = pin
    end

    pause(2)
  end

  if view.kind == "hall" then
    local here = IsInInstance() and Atlas.Here() == view

    for _, boss in ipairs(BN.Over.Bosses(view.key)) do
      if boss.floor == level or not view.floors then
        local dead = here and BN.Over.Dead(boss)

        Add("bosses", { x = boss.x, y = boss.y, name = boss.name, line = dead and BN.Tongue("Defeated") or nil, faded = dead, boss = boss })
      end
    end

    return list, count
  end

  local zone = view.zone

  -- a place in the world, if it's on this map
  local function Put(key, map, x, y, pin)
    if map ~= view.map or not x or not y then
      return
    end

    local px, py = Atlas.Spot(view, x, y)

    if px < 0 or px > 1 or py < 0 or py > 1 then
      return
    end

    pin.x, pin.y = px, py
    pin.spot = pin.spot or { map = map, x = x, y = y, zone = zone }
    Add(key, pin)
  end

  -- below the streets of Dalaran there's nothing of this
  if view.floors and level > 1 then
    return list, count
  end

  for _, stone in ipairs(BN.Stones()) do
    Put("stones", stone.map, stone.x, stone.y, { name = stone.name, short = stone.short, stone = stone, faded = not stone.open, line = BN.Tongue(stone.open and "Waystone" or "You haven't found this waystone yet."),
      spot = { map = stone.map, x = stone.x, y = stone.y, zone = stone.zone } })
  end

  if zone then
    for _, item in ipairs(BN.Routes.List(zone)) do
      local one = item.one
      local x, y = tonumber(one.poiX) or 0, tonumber(one.poiY) or 0

      if (x ~= 0 or y ~= 0) and item.state ~= BN.OVER then
        local line = { one.objectives, BN.Speak("%s ashes", BN.Number(item.ashes)), item.state == BN.DONE and BN.Tongue("Done, take it to a call board") or item.state == BN.TAKEN and BN.Tongue("In your quest log") or nil }

        Put("contracts", zone.map, x, y, { name = one.title, line = table.concat(line, "\n", one.objectives and 1 or 2, line[3] and 3 or 2), contract = one, faded = item.state == BN.DONE })
      end
    end

    for _, quest in ipairs(seen.quests) do
      local x, y = Atlas.Yards(view, quest[1], quest[2])

      Put("quests", view.map, x, y, { name = quest[3], line = quest[4] and BN.Tongue("Done, turn it in here") or quest[5] ~= "" and quest[5] or nil })
    end
  else
    -- on a continent there's one sign for all contracts of a zone
    for _, one in ipairs(Atlas.Zones(view.map)) do
      local all, ashes = {}, 0

      for _, item in ipairs(BN.Routes.List(one)) do
        if item.state ~= BN.OVER and item.left > 0 then
          all[#all + 1], ashes = item, ashes + item.ashes
        end
      end

      pause(4 + #all)

      if all[1] then
        local x, y = BN.World(one, 50, 50)

        Put("contracts", view.map, x, y, { name = one.name, line = Count(all) .. "\n" .. BN.Speak("%s ashes", BN.Number(ashes)), zone = one, number = #all })
      end
    end
  end

  for _, one in ipairs(BN.Portals.State() == "known" and BN.Portals.Land() == view.map and BN.Portals.List() or {}) do
    Put("portals", one.map, one.x, one.y, { name = "Demonic Portal", translate = true, portal = one, line = BN.Tongue("Open right now"), spot = one })
  end

  for id, one in pairs(BN.DUNGEONS) do
    Put("doors", one[3], one[4], one[5], { name = one[1], line = BN.Speak("Dungeon, from level %d on", one[6] or 1) .. (one[8] and "\n" .. BN.Tongue(one[8]) or ""), hall = id })
  end

  for id, one in pairs(BN.RAIDS or {}) do
    Put("doors", one[2], one[3], one[4], { name = one[1], line = BN.Tongue("Raid") .. (one[5] and "\n" .. BN.Tongue(one[5]) or ""), hall = id, raid = true })
  end

  for _, one in pairs(BN.db.boards) do
    Put("boards", one.map, one.x, one.y, { name = "Call board", translate = true })
  end

  for _, one in ipairs(Atlas.Mine()) do
    Put("pins", one.map, one.x, one.y, { name = one.name, pin = one })
  end

  if not zone then
    return list, count
  end

  for _, one in ipairs(BN.Rares.OfMap(view.map) or {}) do
    for at = 1, #one, 2 do
      local px, py = Atlas.Spot(view, one[at], one[at + 1])

      if px >= 0 and px <= 1 and py >= 0 and py <= 1 and BN.ZoneAt(view.map, one[at], one[at + 1]) == zone then
        Put("rares", view.map, one[at], one[at + 1], { name = one.name, line = BN.Tongue("Rare creature") })
      end
    end

    pause(1)
  end

  for _, one in ipairs(BN.Healers()) do
    Put("healers", one.map, one.x, one.y, { name = "Spirit Healer", translate = true, line = one.name ~= "" and one.name or nil })
  end

  -- they're hundreds, so nobody reads them without need
  for _, place in ipairs(not quick and Atlas.On("nodes") and BN.Nodes.InZone(zone, MOST, pause) or {}) do
    local status, number = BN.Nodes.Status(place)
    local sort = BN.Nodes.Kind(BN.Nodes.What(place))[1]

    Put("nodes", view.map, place.north, place.west, { name = BN.Nodes.Names(place), line = BN.Tongue(BN.Nodes.Says(place, status, number)), node = place, sign = SORTS[sort][1], mark = SORTS[sort][3], tint = BN.Nodes.TINT[sort],
      faded = status == "gone", small = status ~= "there" })
  end

  return list, count
end

-- Your own pins, for the whole account: { map, x, y, name }

function Atlas.Mine()
  return BN.Under(BN.db, "atlaspins")
end

function Atlas.Pin(spot, name)
  local list = Atlas.Mine()

  if #list >= PINS then
    BN.Say("That's %d pins already. Remove one first.", PINS)
    return nil
  end

  local pin = { map = spot.map, x = BN.Round(spot.x), y = BN.Round(spot.y), name = name }

  list[#list + 1] = pin
  BN.Changed()

  return pin
end

function Atlas.Unpin(pin)
  local list = Atlas.Mine()

  for index, one in ipairs(list) do
    if one == pin then
      table.remove(list, index)
      BN.Changed()
      return
    end
  end
end

-- The search: run(list) when it has all. { { layer, sign, tint, name, where, view, spot, level } }. It yields after each part, because the list of all creatures is long.
function Atlas.Find(text, pause)
  local words, list = lower(BN.Plain(text)), {}

  if #words < LEAST then
    return list
  end

  local function Has(name)
    return name and #list < FOUND and find(lower(BN.Plain(name)), words, 1, true) ~= nil
  end

  local function Add(key, name, where, more)
    local plain = lower(name)

    -- a name that begins with the word, or has one that does, comes before those that only have it somewhere inside
    more.layer, more.name, more.where, more.place = key, name, where, #list
    more.rank = find(plain, lower(text), 1, true) == 1 and 0 or find(plain, " " .. lower(text), 1, true) and 1 or 2
    list[#list + 1] = more
  end

  for _, key in ipairs(ORDER) do
    local land = Atlas.Land(key)

    for _, zone in ipairs(Atlas.Zones(land.map)) do
      if Has(zone.name) then
        Add("zone", zone.name, land.name, { view = Atlas.Zone(zone) })
      end
    end
  end

  for _, stone in ipairs(BN.Stones()) do
    if Has(stone.name) then
      Add("stones", stone.short, stone.zone.name, { view = Atlas.Zone(stone.zone), spot = stone, faded = not stone.open })
    end
  end

  for _, doors in ipairs({ BN.DUNGEONS, BN.RAIDS or {} }) do
    for _, one in pairs(doors) do
      local other = doors == BN.DUNGEONS

      if Has(one[1]) or other and one[2] ~= "" and Has(one[2]) then
        local map, x, y = other and one[3] or one[2], other and one[4] or one[3], other and one[5] or one[4]
        local zone = BN.ZoneAt(map, x, y)

        Add("doors", one[1], zone and zone.name or "", { view = Atlas.Zone(zone) or Atlas.LandOf(map), spot = { map = map, x = x, y = y } })
      end
    end
  end

  for _, pin in ipairs(Atlas.Mine()) do
    if Has(pin.name) then
      local zone = BN.ZoneAt(pin.map, pin.x, pin.y)

      Add("pins", pin.name, zone and zone.name or "", { view = Atlas.Zone(zone) or Atlas.LandOf(pin.map), spot = pin })
    end
  end

  for _, item in ipairs((BN.Board() or {}).quests or {}) do
    local zone = Has(item.title) and BN.Routes.ZoneOf(item)

    if zone then
      Add("contracts", item.title, zone.name, { view = Atlas.Zone(zone), spot = (tonumber(item.poiX) or 0) ~= 0 and { map = zone.map, x = item.poiX, y = item.poiY } or nil })
    end
  end

  for _, key in ipairs(ORDER) do
    local map = LANDS[key][6]

    pause(1000)

    for _, one in ipairs(BN.Rares.OfMap(map) or {}) do
      if one[1] and Has(one.name) then
        local zone = BN.ZoneAt(map, one[1], one[2])

        if zone then
          Add("rares", one.name, zone.name, { view = Atlas.Zone(zone), spot = { map = map, x = one[1], y = one[2] } })
        end
      end
    end
  end

  table.sort(list, function(a, b)
    if a.rank ~= b.rank then
      return a.rank < b.rank
    end

    return a.place < b.place
  end)

  return list
end

-- The map key. It opens this map instead of the game's one, until somebody doesn't want that; the game's one still opens with its button, and with the key again as soon as the tick is gone. Nobody's key is changed for good: it's only laid over
-- the other one, and the game forgets it with the logout. In a fight it may not be touched, so it waits for the end.
local owner, laid, waits = nil, {}, false

function Atlas.Keys()
  if InCombatLockdown() then
    waits = true
    return
  end

  waits = false

  local want = {}

  if BN.ready and BN.opt.atlaskey and BN.Switch.On("atlas") then
    for _, key in ipairs({ GetBindingKey("TOGGLEWORLDMAP") }) do
      want[#want + 1] = key
    end
  end

  -- the game says that keys have changed for each one that's laid over another
  if table.concat(want, " ") == table.concat(laid, " ") then
    return
  end

  owner, laid = owner or CreateFrame("Frame"), want
  ClearOverrideBindings(owner)

  for _, key in ipairs(want) do
    SetOverrideBinding(owner, false, key, "BULLNECESSITIES_ATLAS")
  end
end

function Atlas.Key(on)
  BN.opt.atlaskey = on and true or false
  Atlas.Keys()
  BN.Changed()
end

-- the game's own map
function Atlas.Game()
  if InCombatLockdown() then
    BN.Say("The game doesn't let addons open its own map in a fight.")
  elseif not WorldMapFrame:IsShown() then
    ToggleFrame(WorldMapFrame)
  end
end

function Atlas.Toggle()
  if BN.PageOpen("atlas") then
    BN.ClosePage("atlas")
  else
    -- the first time it says on the map what the key does now, and how to get the game's map back
    if BN.opt.atlaskey and not BN.opt.atlastold then
      BN.opt.atlastold, Atlas.tells = true, true
    end

    BN.OpenPage("atlas")
  end
end

-- a small button on the game's map that leads here
local button

function Atlas.Button()
  local on = BN.opt.atlasbutton and BN.Switch.On("atlas")

  if not button and on then
    button = BN.UI.Button(WorldMapFrame, "Moo's Map", 0, 0, 84, function()
      local shown = GetMapInfo()        -- closed it's on your own zone again

      -- in a fight the game's map can't be closed by an addon, but this one can open over it
      if not InCombatLockdown() then
        HideUIPanel(WorldMapFrame)
      end

      BN.OpenPage("atlas", shown)
    end, "quiet", 20)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMRIGHT", WorldMapDetailFrame, "BOTTOMRIGHT", -6, 6)
    button:SetFrameLevel(WorldMapButton:GetFrameLevel() + 6)
    BN.UI.Tip(button, "Moo's Map", "The same place on the map of Bull Necessities, with waystones, contracts, portals and a search. This button can be switched off there.")
  end

  if button then
    BN.UI.Show(button, on)
  end
end

local function Look()
  Atlas.Keys()
  Atlas.Button()
end

Atlas.Look = Look

BN.On("UPDATE_BINDINGS", function()
  if BN.ready then
    Atlas.Keys()
  end
end)
BN.On("PLAYER_REGEN_ENABLED", function()
  if waits then
    Atlas.Keys()
  end
end)
-- also after every change in the settings; both only do something when it's really another choice
BN.View(Look)
BN.Start(Look)
