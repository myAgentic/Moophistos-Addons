-- Where you are, how far it is, and how to get there: zones, waystones, Spirit Healers and the places where creatures stand.
-- All positions are the game's own yards: x goes north, y goes west.

local _, BN = ...

local floor, max, sqrt = math.floor, math.max, math.sqrt
local byte, find, format, gmatch = string.byte, string.find, string.format, string.gmatch
local gsub, match, sub = string.gsub, string.match, string.sub

local CONTINENTS = { Azeroth = 0, Kalimdor = 1, Expansion01 = 530, Northrend = 571 }
local ACHERUS = 315                     -- hangs high up in the air, nothing is near it
local AGAIN = 3                         -- seconds between two trips
local WORTH = 120                       -- yards that a trip has to save
local LONG = 2500                       -- a place is worth half as much when it's so many yards from the next waystone
local SHUT = 7 * 86400                  -- so long it's remembered that waystones don't answer inside of a dungeon

local byKey, byArea = {}, {}            -- the zones by the name of their pictures, and by the number that the contracts use
local askedAt = -AGAIN

for id, zone in pairs(BN.ZONES) do
  local one = { id = id, key = zone[1], name = zone[2], map = zone[3], area = zone[4], left = zone[5], right = zone[6], top = zone[7],
    bottom = zone[8] }

  BN.ZONES[id], byKey[one.key], byArea[one.area] = one, one, one
end

function BN.ZoneByArea(area)
  return byArea[area or 0]
end

function BN.ZoneNamed(text)
  local plain = BN.Plain(text)

  for _, zone in pairs(BN.ZONES) do
    if BN.Plain(zone.name) == plain then
      return zone
    end
  end
end

function BN.Percent(zone, x, y)
  return (zone.left - y) / (zone.left - zone.right) * 100, (zone.top - x) / (zone.top - zone.bottom) * 100
end

function BN.World(zone, px, py)
  return zone.top - py / 100 * (zone.top - zone.bottom), zone.left - px / 100 * (zone.left - zone.right)
end

function BN.Yards(x1, y1, x2, y2)
  return sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end

local function Inside(zone, x, y)
  return x <= zone.top and x >= zone.bottom and y <= zone.left and y >= zone.right
end

-- The zone of a point. The borders are rectangles and overlap, so the one where you are counts first, then the smallest.
function BN.ZoneAt(map, x, y)
  if BN.zone and BN.zone.map == map and Inside(BN.zone, x, y) then
    return BN.zone
  end

  local best, size

  for _, zone in pairs(BN.ZONES) do
    -- Dalaran hangs in the air above Crystalsong Forest. Only somebody who is up there means Dalaran.
    if zone.map == map and zone.key ~= "Dalaran" and Inside(zone, x, y) then
      local this = (zone.left - zone.right) * (zone.top - zone.bottom)

      if not best or this < size then
        best, size = zone, this
      end
    end
  end

  return best
end

-- "Defias Pillager and Defias Looter": the names stay, only the word between them is in your language
function BN.Both(names)
  local whole = names and BN.Tongue(names)

  return whole and (whole ~= names and whole or gsub(names, " and ", BN.Tongue(" and ")))
end

-- "Westfall 41.7, 78.5"
function BN.Where(spot)
  local zone = spot.zone or BN.ZoneAt(spot.map, spot.x, spot.y)

  if not zone then
    return ""
  end

  return format("%s %.1f, %.1f", zone.name, BN.Percent(zone, spot.x, spot.y))
end

-- Which map you're on is something that the game only says for the map that it would show, so its map has to be put there first. Each time it tells everybody that the world map has changed, and then the list of your quests
-- and every addon with something on that map work all of it out again. That's a short stop, and with one each second the game stutters. So nobody hears of it, except when it really is another map.
local MAP = "WORLD_MAP_UPDATE"
local told                              -- the map that everybody has heard of: its name and its floor

function BN.AskMap()
  local list = GetFramesRegisteredForEvent and { GetFramesRegisteredForEvent(MAP) } or {}

  for _, frame in ipairs(list) do
    frame:UnregisterEvent(MAP)
  end

  local ok, problem = pcall(SetMapToCurrentZone)

  for _, frame in ipairs(list) do
    frame:RegisterEvent(MAP)
  end

  if not ok then
    geterrorhandler()(problem)
  end

  local now = format("%s:%d", GetMapInfo() or "", GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0)

  if now ~= told then
    told = now
    SetMapToCurrentZone()
  end
end

-- Which zone the game shows. The map has to stand on your zone for this, so it waits while you're looking at it.
local function Look()
  if WorldMapFrame:IsShown() and WorldMapFrame:GetAlpha() > 0.05 then
    return
  end

  BN.AskMap()

  local file = GetMapInfo()
  local zone = byKey[file or ""]

  if zone ~= BN.zone then
    BN.zone = zone
    BN.Changed()
  end

  BN.map = zone and zone.map or CONTINENTS[file or ""] or BN.map
end

BN.On("ZONE_CHANGED_NEW_AREA", Look)
BN.On("ZONE_CHANGED", Look)
BN.On("PLAYER_ENTERING_WORLD", Look)
BN.Start(function()
  Look()
  WorldMapFrame:HookScript("OnHide", Look)
end)

-- the zone that the world map shows right now, whatever the player has picked there
function BN.ZoneOnMap()
  return byKey[GetMapInfo() or ""]
end

-- x, y, height, continent. nil in dungeons, where there's no position.
function BN.Here()
  if IsInInstance() or not BN.map then
    return nil
  end

  if EbonholdGetPlayerPosition then
    local x, y, z = EbonholdGetPlayerPosition()

    if type(x) == "number" and type(y) == "number" and (x ~= 0 or y ~= 0) then
      return x, y, z, BN.map
    end
  end

  local px, py = GetPlayerMapPosition("player")

  if BN.zone and not (WorldMapFrame:IsShown() and WorldMapFrame:GetAlpha() > 0.05) and (px > 0 or py > 0) then
    local x, y = BN.World(BN.zone, px * 100, py * 100)

    return x, y, nil, BN.map
  end

  return nil
end

-- how far away a spot is, or nil when it's on another continent
function BN.Far(spot)
  local x, y, _, map = BN.Here()

  return x and spot and spot.map == map and BN.Yards(x, y, spot.x, spot.y) or nil
end

-- How many yards it is to ride to a spot, around the mountains, see Ways.lua. nil when it's on another continent, or nobody can ride there. most: farther than that doesn't matter.
function BN.Ride(spot, most)
  local x, y, z, map = BN.Here()

  return x and spot and spot.map == map and BN.Ways.Ride(map, x, y, z, spot, most) or nil
end

-- Waystones. Ebonhold's own: your account finds one by walking onto it, and from then on you can go there from anywhere.

local function Service()
  local service = BN.Part("CheckpointService")

  return type(service) == "table" and type(service.GetCheckpoints) == "function" and type(service.UseCheckpoint) == "function" and service
    or nil
end

-- Nearly every dungeon and raid has a waystone at its door. The nearest one on the map can be another one's: at Utgarde the door of the Pinnacle lies 180 yards above that of the Keep, and on the map that's a
-- distance of 32. So each of them knows its own. Number of the map -> number of the waystone
BN.GATES = {
  [389] = 10006, [36] = 10007, [43] = 10008, [33] = 10009, [48] = 10010, [34] = 10011, [90] = 10012, [129] = 10013, [189] = 10014, [47] = 10015, [70] = 10016, [349] = 10017, [429] = 10018, [209] = 10019,
  [329] = 10020, [109] = 10021, [289] = 10023, [309] = 10024, [532] = 10026, [580] = 10027, [564] = 10028, [568] = 10030, [565] = 10033, [585] = 10034, [574] = 10036, [575] = 10037, [600] = 10038,
  [604] = 10042, [533] = 10043, [249] = 10046,
  [230] = 10022, [229] = 10022, [409] = 10022, [469] = 10022,                         -- Blackrock Mountain has one for all four
  [509] = 10025, [531] = 10025,                                                       -- Ahn'Qiraj
  [550] = 10029, [552] = 10029, [553] = 10029, [554] = 10029,                         -- Tempest Keep
  [560] = 10031, [269] = 10031, [595] = 10031, [534] = 10031,                         -- the Caverns of Time
  [545] = 10032, [546] = 10032, [547] = 10032, [548] = 10032,                         -- Coilfang Reservoir
  [555] = 10035, [556] = 10035, [557] = 10035, [558] = 10035,                         -- Auchindoun
  [576] = 10039, [578] = 10039, [616] = 10039,                                        -- the Nexus
  [599] = 10040, [602] = 10040, [603] = 10040,                                        -- Ulduar
  [601] = 10041, [619] = 10041,                                                       -- Azjol-Nerub
  [615] = 10044, [724] = 10044,                                                       -- the Chamber of Aspects below Wyrmrest Temple
  [631] = 10047, [632] = 10047, [658] = 10047, [668] = 10047,                         -- Icecrown Citadel
}

local PINNACLE = 10037                  -- on top of a castle, so it's only good for the dungeon up there
local TOP = "Utgarde Pinnacle"          -- what the game calls the place at that door

local stones, stonesFrom

-- All of them: { id, name, short, open, map, x, y }. Ebonhold makes a new list whenever you've found one.
function BN.Stones()
  local service = Service()
  local list = service and BN.Call(service.GetCheckpoints)

  if type(list) ~= "table" then
    return {}
  elseif stonesFrom == list then
    return stones
  end

  stones, stonesFrom = {}, list

  for _, node in ipairs(list) do
    local zone = BN.ZONES[(tonumber(node.mapId) or 0) - 1]

    if zone and tonumber(node.x) and tonumber(node.y) and node.id and node.name and node.id ~= ACHERUS then
      local x, y = BN.World(zone, node.x * 100, node.y * 100)

      stones[#stones + 1] = { id = node.id, name = node.name, short = match(node.name, "^([^,]+)") or node.name, open = node.unlocked and true
        or false, map = zone.map, x = x, y = y, zone = zone }
    end
  end

  return stones
end

function BN.StoneById(id)
  for _, stone in ipairs(BN.Stones()) do
    if stone.id == id then
      return stone
    end
  end
end

local near, nearFrom, nearLevel = {}, nil, nil -- what has been worked out already: place -> { waystone, yards, the other one, yards }

-- The waystone with the shortest ride to a spot that you can use, and one with a shorter ride that you haven't found yet. Both know how many yards it is. Where you can fly it's the nearest one.
function BN.StoneNear(spot)
  local best, bestFar, other, otherFar
  local own = spot.stone and BN.StoneById(spot.stone)

  -- the guide knows which one has the better way
  if own and own.open then
    return own, BN.Ways.Yards(spot.map, own.x, own.y, spot.x, spot.y) or BN.Yards(spot.x, spot.y, own.x, own.y)
  end

  local list, level = BN.Stones(), UnitLevel("player")
  -- Dalaran hangs in the air above Crystalsong Forest, so no road leads there
  local flies = BN.Ways.Flies(spot.map) or spot.map == 571 and (not spot.zone or spot.zone.key == "Dalaran") and BN.Yards(spot.x, spot.y, 5804, 624) < 420

  if not flies then
    local key = format("%d:%d:%d:%s", spot.map, floor(spot.x / 8), floor(spot.y / 8), tostring(own and own.id))

    if nearFrom ~= list or nearLevel ~= level then
      near, nearFrom, nearLevel = {}, list, level
    end

    if not near[key] then
      local function Counts(stone)
        return stone.id ~= PINNACLE or stone == own
      end

      best, bestFar = BN.Ways.StoneNear(spot, list, function(stone) return stone.open and Counts(stone) end)
      other, otherFar = BN.Ways.StoneNear(spot, list, function(stone) return not stone.open and Counts(stone) end)
      near[key] = { best, bestFar, other and (not best or otherFar < bestFar) and other or nil, otherFar }
    end

    -- where nobody can ride to, like up on a plateau, no waystone helps either
    if near[key][1] or near[key][3] or BN.Ways.Knows(spot) then
      return unpack(near[key], 1, 4)
    end
  end

  for _, stone in ipairs(list) do
    if stone.map == spot.map and (stone.id ~= PINNACLE or stone == own) then
      local far = BN.Yards(spot.x, spot.y, stone.x, stone.y)

      if stone.open and (not best or far < bestFar) then
        best, bestFar = stone, far
      elseif not stone.open and (not other or far < otherFar) then
        other, otherFar = stone, far
      end
    end
  end

  return best, bestFar, other and (not best or otherFar < bestFar) and other or nil, otherFar
end

-- the words for a button that teleports you to a place: which waystone it is, and how far it is from there
function BN.StoneWords(spot)
  local stone, far

  if spot then
    stone, far = BN.StoneNear(spot)
  end

  if not stone then
    return "You haven't found a waystone there yet."
  end

  return far and format("To %s. From there it's %s yards.", stone.name, BN.Number(floor(far / 10 + 0.5) * 10)) or format("To %s.", stone.name)
end

-- why you can't travel right now, or nil. out: you leave a dungeon first.
function BN.NoTrip(out)
  if not Service() then
    return "Ebonhold's own addon isn't loaded, so I can't use the waystones."
  elseif UnitIsDeadOrGhost("player") then
    return "Not while you are dead."
  elseif UnitAffectingCombat("player") then
    return "Not during a fight."
  elseif not out and IsInInstance() and not BN.StonesInside() then
    return "The waystones don't answer in here. Leave the dungeon first."
  end
end

-- Do the waystones answer inside of a dungeon? Ebonhold doesn't say, so the first try shows it: when no cast begins it's a no. That's remembered for
-- a while, and then it's tried again.
local castAt = -99                      -- when your last cast has begun

-- Are you on your way somewhere else right now? What the server says during a loading screen can get lost, so whatever needs an answer waits until you're there.
local HOME = { 8690, 556, 18960, 3561, 3562, 3563, 3565, 3566, 3567, 32271, 32272, 33690, 35715, 49358, 49359, 53140 } -- Hearthstone, Astral Recall, the teleports
local ARRIVED, OFF = 2.5, 4             -- seconds of calm after a loading screen, and between a cast that takes you away and the loading screen

local homes                             -- the names of these spells in the game's language
local trip                              -- the name of the cast that takes you away
local leaving, arrivedAt, offAt, stoneAt = false, -99, -99, -99
local last                              -- the number of the waystone that you've used last

local function TakesAway(name)
  if not homes then
    homes = {}

    for _, id in ipairs(HOME) do
      homes[GetSpellInfo(id) or ""] = true
    end
  end

  return name and name ~= "" and (homes[name] or GetTime() - stoneAt < 3) and true or false
end

function BN.Traveling()
  return leaving or trip ~= nil and UnitCastingInfo("player") == trip or GetTime() - arrivedAt < ARRIVED or GetTime() - offAt < OFF
end

BN.On("UNIT_SPELLCAST_START", function(unit, name)
  if unit == "player" then
    castAt = GetTime()
    name = name or UnitCastingInfo("player")
    trip = TakesAway(name) and name or nil
  end
end)

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, name)
  if unit == "player" and trip and name == trip then
    trip, offAt = nil, GetTime()
  end
end)

BN.On("PLAYER_LEAVING_WORLD", function() leaving = true end)
BN.On("PLAYER_ENTERING_WORLD", function() leaving, trip, arrivedAt, offAt = false, nil, GetTime(), -99 end)

BN.Start(function()
  local service = BN.Part("CheckpointService")

  if type(service) == "table" and type(service.UseCheckpoint) == "function" then
    hooksecurefunc(service, "UseCheckpoint", function(id) stoneAt, last = GetTime(), tonumber(id) end)
  end
end)

function BN.StonesInside()
  return time() - (BN.db.shutInside or 0) > SHUT
end

local still = false                     -- did you stand still when you asked? Nobody can cast while running.

local function Answered()
  if IsInInstance() and castAt < askedAt and still and GetUnitSpeed("player") == 0 then
    BN.db.shutInside = time()
    BN.Say("The waystones don't answer inside of a dungeon. Leave it first.")
    BN.Changed()
  end
end

function BN.Travel(stone)
  local why = not stone and "You haven't found that waystone yet. Walk onto it once." or BN.NoTrip()

  if why then
    return false, why
  elseif GetTime() - askedAt < AGAIN then
    return false, "One moment, you have just asked for a trip."
  end

  askedAt, still = GetTime(), GetUnitSpeed("player") == 0
  BN.Call(Service().UseCheckpoint, stone.id)
  BN.Say("Traveling to %s. Stand still until the cast is done.", stone.name)

  if IsInInstance() then
    BN.After(2.5, Answered)
  end

  return true
end

-- Are you at the wrong height for a dungeon at Utgarde? The name of the place says it, and whoever has just come with the right waystone is where he should be.
local function Above(spot, stone)
  if stone.id ~= spot.stone or stone.id == last or spot.id ~= 574 and spot.id ~= 575 then
    return false
  end

  return (GetSubZoneText() == TOP) == (spot.id == 574)
end

-- The trip that brings you closer to a spot: the waystone and how far it is from there, or nil when walking is as good
function BN.Trip(spot)
  if not spot or not Service() then
    return nil
  end

  local stone, far = BN.StoneNear(spot)

  if not stone then
    return nil
  end

  local now = BN.Far(spot) and BN.Ride(spot, (far + WORTH) * 4)

  if now and now < far + WORTH and not Above(spot, stone) then
    return nil
  end

  return stone, far
end

-- How many yards are left to walk to a spot: from here, or from the best waystone that you have. nil when there's no way, because it's on another
-- continent and you have no waystone there.
function BN.Walk(spot)
  local stone, from = BN.StoneNear(spot)
  local far = BN.Ride(spot, stone and Service() and from * 4 or nil)

  if stone and Service() and (not far or from < far) then
    return from
  end

  return far
end

BN.LANDS = { [0] = "the Eastern Kingdoms", [1] = "Kalimdor", [530] = "Outland", [571] = "Northrend" }

-- Spirit Healers

local healers, strangers                -- those of your side and of nobody's, and those at the graveyards of the other side

local function Healers(other)
  local data = BN.Part("GraveyardData")

  if healers or type(data) ~= "table" then
    return (other and strangers or not other and healers) or {}
  end

  healers, strangers = {}, {}

  local seen, side = {}, UnitFactionGroup("player")

  for id, zone in pairs(data) do
    local own = BN.ZONES[(tonumber(id) or 0) - 1]

    for _, one in ipairs(own and type(zone) == "table" and type(zone.graveyards) == "table" and zone.graveyards or {}) do
      local list = (one.faction == 0 or one.faction == (side == "Alliance" and 469 or 67)) and healers or strangers

      if one.id and not seen[one.id] and tonumber(one.x) and tonumber(one.y) then
        seen[one.id] = true
        list[#list + 1] = { map = own.map, x = one.x, y = one.y, zone = own, name = match(one.name or "", ", (.+)$") or one.name or "" }
      end
    end
  end

  return other and strangers or healers
end

BN.Healers = Healers

-- the one nearest to a spot, and how far it is. other: the healers at the graveyards of the other side
function BN.HealerNear(map, x, y, other)
  local best, bestFar

  for _, healer in ipairs(Healers(other)) do
    if healer.map == map then
      local far = BN.Yards(x, y, healer.x, healer.y)

      if not best or far < bestFar then
        best, bestFar = healer, far
      end
    end
  end

  return best, bestFar
end

-- the level of the creatures in a zone: the lowest one at its good places, or nil when nobody fights there
local levels = {}

function BN.ZoneLevel(zone)
  if levels[zone.id] == nil then
    local low

    for _, spot in ipairs(BN.SPOTS[zone.id] or {}) do
      low = (not low or spot[4] < low) and spot[4] or low
    end

    levels[zone.id] = low or false
  end

  return levels[zone.id] or nil
end

-- Where you go for a Spirit Healer when none is around you, in Moophisto's order. Kharanos comes first, because an inn is next to it, and only in an
-- inn or in a capital can you change your Torment. Everlook has one, too. Waystones belong to no side, and a Spirit Healer talks to everybody.
local HOMES = { { 10101, "Kharanos", true }, { 52, "Everlook", true }, { 384, "The Bulwark" } }
local BESIDE = 300                      -- yards from such a waystone to its healer, at most

BN.HOMES = HOMES

-- the one that you've chosen in the settings comes first. 0 there means: the nearest one, wherever that is.
local function Order()
  local list = {}

  for _, home in ipairs(HOMES) do
    table.insert(list, home[1] == BN.opt.home and 1 or #list + 1, home)
  end

  return list
end

-- That waystone, the healer next to it, and whether there's an inn. nil when you have none of them, or want the nearest healer.
function BN.Home()
  if BN.opt.home == 0 or not Service() then
    return nil
  end

  for _, home in ipairs(Order()) do
    local stone = BN.StoneById(home[1])

    if stone and stone.open then
      local healer, far = BN.HealerNear(stone.map, stone.x, stone.y)
      local other, away = BN.HealerNear(stone.map, stone.x, stone.y, true)

      if other and (not healer or away < far) then
        healer, far = other, away
      end

      if healer and far < BESIDE then
        return stone, healer, home[3] or false
      end
    end
  end
end

-- The one to get when you have none of them: every contract is only one trip away then. nil when you have one, or nobody knows yet. For the Horde that's
-- The Bulwark first, because on the way to Kharanos the guards attack, and dying takes the bonus.
function BN.HomeToGet()
  if BN.opt.home == 0 or BN.Home() then
    return nil
  end

  local list = Order()

  if UnitFactionGroup("player") == "Horde" and list[1] == HOMES[1] then
    list = { HOMES[3], HOMES[1], HOMES[2] }
  end

  for _, home in ipairs(list) do
    local stone = BN.StoneById(home[1])

    if stone and not stone.open then
      return stone, home[3] or false
    end
  end
end

local WALK = 130                        -- a healer this close is quicker on foot than any waystone
local trips, tripsFrom                  -- the waystones with a healer close by

-- The healer that you reach first: on foot when one is close, or the waystone from above, or any other one that has a healer next to it. goal: where
-- you go after that, so that it's on the way. Returns the healer, and the waystone when you should take one. Apart from those above it never sends
-- you into a zone that's far above your level.
function BN.NearHealer(goal)
  local x, y, _, map = BN.Here()
  local home, keeper = BN.Home()
  local near, far

  if x then
    near, far = BN.HealerNear(map, x, y)

    if home and home.map == map and (not near or BN.Yards(x, y, keeper.x, keeper.y) < far) then
      near, far = keeper, BN.Yards(x, y, keeper.x, keeper.y)
    end

    if near and far < (home and WALK or 450) then
      return near
    end
  end

  if home then
    return keeper, home
  end

  local list = BN.Stones()

  if tripsFrom ~= list then
    trips, tripsFrom = {}, list

    for _, stone in ipairs(list) do
      local healer, away = BN.HealerNear(stone.map, stone.x, stone.y)

      if stone.open and healer and away < 700 and stone.id ~= PINNACLE then
        trips[#trips + 1] = { stone = stone, healer = healer, far = away }
      end
    end
  end

  local best, cost
  local level = UnitLevel("player")

  for _, trip in ipairs(trips) do
    local danger = (BN.ZoneLevel(trip.stone.zone) or 1) > level + 6
    local this = trip.far + (goal and (goal.map == trip.stone.map and BN.Yards(goal.x, goal.y, trip.stone.x, trip.stone.y) * 0.04 or 500) or map ~= trip.stone.map
      and 200 or 0)

    if not danger and (not best or this < cost) then
      best, cost = trip, this
    end
  end

  if best and (not near or best.far + WORTH < far) and Service() then
    return best.healer, best.stone
  end

  return near
end

-- Creatures. Data\Creatures.lua has the places of all of them on one continent in one long text, and a line of it looks like this:
-- Name|kxxyyn, with one sign for its type and rank, and then five signs for each group of them.

local ABC, CELL = BN.CREATURE_ABC, BN.CREATURE_CELL
local worth = {}

for index = 1, #ABC do
  worth[byte(ABC, index)] = index - 1
end

local spawns = {}                       -- "571:Snowblind Follower" -> list

local function Decode(map, line, list, zone)
  local low, size = BN.CREATURE_LOW[map], #ABC

  for at = 2, #line - 4, 5 do
    local a, b, c, d, n = byte(line, at, at + 4)
    local x, y = low[1] + (worth[a] * size + worth[b]) * CELL, low[2] + (worth[c] * size + worth[d]) * CELL

    if not zone or Inside(zone, x, y) then
      list[#list + 1] = { map = map, x = x, y = y, count = worth[n] }
    end
  end

  return list
end

-- where creatures of this name stand on a continent: { map, x, y, count }, ... or nil
function BN.Spawns(map, name)
  local key = map .. ":" .. name

  if spawns[key] ~= nil then
    return spawns[key] or nil
  end

  local text = BN.CREATURES[map]
  local _, last = find(text or "", "\n" .. name .. "|", 1, true)

  if not last then
    spawns[key] = false
    return nil
  end

  spawns[key] = Decode(map, sub(text, last + 1, find(text, "\n", last, true) - 1), {})

  return spawns[key]
end

local TYPES = { beast = 1, dragonkin = 2, demon = 3, elemental = 4, giant = 5, undead = 6, humanoid = 7, critter = 8, mechanical = 9 }
local RARE = { [2] = true, [4] = true }

-- "Beasts" or "Undead" is a type, "Rare creatures" is one here, too. Returns its number, or nil.
function BN.TypeNamed(word)
  word = string.lower(word or "")

  if find(word, "^rare") then
    return "rare"
  end

  return TYPES[word] or TYPES[(gsub(word, "s$", ""))]
end

-- All creatures of one type in a zone, by the same groups. This looks at every line, so it's done once for each.
function BN.SpawnsOfType(zone, type)
  local key = zone.id .. "#" .. type

  if spawns[key] == nil then
    local list = {}

    for sign, line in gmatch(BN.CREATURES[zone.map] or "", "|(.)([^\n]*)") do
      local kind = worth[byte(sign)]
      local rank = kind % 5

      if type == "rare" and RARE[rank] or type ~= "rare" and floor(kind / 5) == type and rank == 0 then
        Decode(zone.map, sign .. line, list, zone)
      end
    end

    spawns[key] = list
  end

  return spawns[key][1] and spawns[key] or nil
end

-- "Snowblind Followers" in an objective is "Snowblind Follower" in the game
function BN.SpawnsLike(map, name)
  local list = BN.Spawns(map, name)

  if not list and match(name, "ves$") then
    list = BN.Spawns(map, sub(name, 1, -4) .. "f") or BN.Spawns(map, sub(name, 1, -4) .. "fe")
  end

  if not list and match(name, "ies$") then
    list = BN.Spawns(map, sub(name, 1, -4) .. "y")
  end

  if not list and match(name, "es$") then
    list = BN.Spawns(map, sub(name, 1, -3))
  end

  if not list and match(name, "s$") then
    list = BN.Spawns(map, sub(name, 1, -2))
  end

  if not list and match(name, "men$") then
    list = BN.Spawns(map, sub(name, 1, -4) .. "man")
  end

  return list
end

-- The best place in a zone for killing many creatures at your level: { map, x, y, count, low, high, back, who, own, door }, or nil. It wants many of
-- them close together, not above your level, a short way from a waystone, and those that are back soon count more. Moophisto's own places come first. door: the way into a mine.
-- plain: for comparing zones, so the way doesn't count yet.
function BN.Crowd(zone, level, choice, plain)
  local list = zone and BN.SPOTS[zone.id]
  local ranked = {}

  for index, spot in ipairs(list or {}) do
    local x, y, count, low, high, back, who, own, doorX, doorY = unpack(spot)
    local stone = own ~= 0 and own or nil
    local score = count * (back <= 120 and 1.8 or 1)

    if own and (not plain or low <= level + 3) then
      -- the guide's own places, in its order
      score = 10000 - index
    elseif high > level + 3 then
      score = score * 0.25
    elseif high > level + 1 then
      score = score * 0.7
    end

    local one = { map = zone.map, x = x, y = y, name = spot.name, count = count, low = low, high = high, back = back, who = who, own = own and true,
      stone = stone, zone = zone, score = score, door = doorX and { map = zone.map, x = doorX, y = doorY, zone = zone, stone = stone, who = who, reach = 10 } or nil }

    if not own and not plain then
      one.score = score / (1 + (select(2, BN.StoneNear(one)) or LONG) / LONG)
    end

    ranked[#ranked + 1] = one
  end

  table.sort(ranked, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end

    return a.x < b.x
  end)

  return ranked[((choice or 1) - 1) % max(1, #ranked) + 1], #ranked
end

function BN.Round(number)
  return floor(number + 0.5)
end
