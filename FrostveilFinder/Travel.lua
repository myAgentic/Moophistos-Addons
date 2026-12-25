-- Travelling to the waystone that is nearest to where the arrow points. The waystones are Ebonhold's: your account discovers one by
-- walking onto it, and from then on you can go there from anywhere. Ebonhold's own addon, ProjectEbonhold, knows where they are and
-- which ones you have, and this uses the same request as a click on one of them on the world map.

local _, FF = ...

local find, format, gsub, lower, match = string.find, string.format, string.gsub, string.lower, string.match
local floor = math.floor

local WORTH = 100                       -- yards that the trip has to save
local AGAIN = 3                         -- seconds between two requests
local ACHERUS = 315                     -- hangs high up in the air, nothing is near it

-- the numbers that GetCurrentMapAreaID() gives the maps, which is how ProjectEbonhold says where a waystone is
local MAPS = {
  [5] = "Durotar", [10] = "Mulgore", [12] = "Barrens", [16] = "Alterac", [17] = "Arathi", [18] = "Badlands", [20] = "BlastedLands",
  [21] = "Tirisfal", [22] = "Silverpine", [23] = "WesternPlaguelands", [24] = "EasternPlaguelands", [25] = "Hilsbrad",
  [27] = "Hinterlands", [28] = "DunMorogh", [29] = "SearingGorge", [30] = "BurningSteppes", [31] = "Elwynn", [33] = "DeadwindPass",
  [35] = "Duskwood", [36] = "LochModan", [37] = "Redridge", [38] = "Stranglethorn", [39] = "SwampOfSorrows", [40] = "Westfall",
  [41] = "Wetlands", [42] = "Teldrassil", [43] = "Darkshore", [44] = "Ashenvale", [62] = "ThousandNeedles",
  [82] = "StonetalonMountains", [102] = "Desolace", [122] = "Feralas", [142] = "Dustwallow", [162] = "Tanaris", [182] = "Aszhara",
  [183] = "Felwood", [202] = "UngoroCrater", [242] = "Moonglade", [262] = "Silithus", [282] = "Winterspring", [302] = "Stormwind",
  [322] = "Ogrimmar", [342] = "Ironforge", [363] = "ThunderBluff", [382] = "Darnassis", [383] = "Undercity",
  [463] = "EversongWoods", [464] = "Ghostlands", [465] = "AzuremystIsle", [466] = "Hellfire", [468] = "Zangarmarsh",
  [472] = "TheExodar", [474] = "ShadowmoonValley", [476] = "BladesEdgeMountains", [477] = "BloodmystIsle", [478] = "Nagrand",
  [479] = "TerokkarForest", [480] = "Netherstorm", [481] = "SilvermoonCity", [482] = "ShattrathCity", [487] = "BoreanTundra",
  [489] = "Dragonblight", [491] = "GrizzlyHills", [492] = "HowlingFjord", [493] = "IcecrownGlacier", [494] = "SholazarBasin",
  [496] = "TheStormPeaks", [497] = "ZulDrak", [500] = "Sunwell", [502] = "LakeWintergrasp", [511] = "CrystalsongForest",
}

local askedAt = -AGAIN

local function Service()
  local main = _G.ProjectEbonhold
  local service = type(main) == "table" and main.CheckpointService

  return type(service) == "table" and type(service.GetCheckpoints) == "function" and type(service.UseCheckpoint) == "function"
    and service or nil
end

-- "Everlook" for "Everlook, Winterspring"
local function Short(name)
  return match(name, "^([^,]+)") or name
end

-- calls found(node, m, x, y) for every waystone
local function Each(found)
  for _, node in ipairs(Service().GetCheckpoints() or {}) do
    local zone = FF.ZONES[MAPS[node.mapId or 0] or ""]

    if zone and tonumber(node.x) and tonumber(node.y) and node.id and node.name and node.id ~= ACHERUS then
      local x, y = FF.World(zone, node.x * 100, node.y * 100)

      found(node, zone[3], x, y)
    end
  end
end

-- The nearest waystone to a spot that you can use: { node, yards, name, short }, or nil. Also returns a nearer one that you haven't
-- discovered yet.
function FF.Waystone(spot)
  local best, other

  if not Service() then
    return nil
  end

  Each(function(node, m, x, y)
    if m == spot.m then
      local yards = FF.Yards(spot, x, y)
      local one = { node = node, yards = yards, name = node.name, short = Short(node.name) }

      if node.unlocked and (not best or yards < best.yards) then
        best = one
      elseif not node.unlocked and (not other or yards < other.yards) then
        other = one
      end
    end
  end)

  return best, other and (not best or other.yards < best.yards) and other or nil
end

-- why it makes no sense to travel there, or nil. The second one is for a tooltip: true when it's only that you are close already.
local function Reason(spot, stone)
  if not Service() then
    return "Ebonhold's own addon isn't loaded, so this one can't use the waystones."
  elseif not stone then
    return "you haven't discovered any waystone on that continent yet. Walk onto one, then all your characters can travel there."
  end

  local x, y, _, m = FF.Here()

  if x and m == spot.m and FF.Yards(spot, x, y) < stone.yards + WORTH then
    return format("no waystone would get you closer: %s is %d yd from it, you are %d yd away.", stone.short, stone.yards + 0.5,
      FF.Yards(spot, x, y) + 0.5), true
  end

  return nil
end

local function Name(spot)
  return spot.name or FF.Where(spot)
end

local function Use(node)
  if IsInInstance() then
    return "not from inside a dungeon or raid."
  elseif UnitAffectingCombat("player") then
    return "not during a fight."
  elseif GetTime() - askedAt < AGAIN then
    return "one moment, you have just asked for a trip."
  end

  askedAt = GetTime()
  Service().UseCheckpoint(node.id)

  return nil
end

-- to the waystone nearest to a spot. The arrow then leads you the rest of the way.
function FF.TravelNear(spot)
  if not spot then
    FF.Say("the arrow has no target. /fv scan turns it on.")
    return false
  end

  local stone, nearer = FF.Waystone(spot)
  local why = Reason(spot, stone) or Use(stone.node)

  if why then
    FF.Say(why)
    return false
  end

  FF.Say("travelling to %s, %d yd from %s. Stand still until the cast is done.%s", stone.name, stone.yards + 0.5, Name(spot),
    nearer and format(" %s would be nearer, but you haven't discovered it yet.", nearer.short) or "")

  return true
end

-- the lines of a tooltip about that
function FF.TipTravel(tooltip, spot)
  local stone, nearer = FF.Waystone(spot)
  local why, close = Reason(spot, stone)

  if stone then
    tooltip:AddLine(format("Nearest waystone: %s, %d yd from it.", stone.name, stone.yards + 0.5), 1, 0.82, 0.45, 1)
  end

  if why and not close then
    tooltip:AddLine(gsub(why, "^%l", string.upper), 0.7, 0.7, 0.7, 1)
  elseif close then
    tooltip:AddLine("You are as close already.", 0.7, 0.7, 0.7)
  elseif nearer then
    tooltip:AddLine(format("%s would be nearer (%d yd), but you haven't discovered it yet.", nearer.short, nearer.yards + 0.5), 0.7,
      0.7, 0.7, 1)
  end

  return not why
end

-- a waystone by a part of its name, the town before the zone
local function Named(wanted)
  local best, rank, locked

  Each(function(node)
    local at = find(lower(node.name), wanted, 1, true)

    if at and node.unlocked and (not rank or at < rank) then
      best, rank = node, at
    elseif at and not node.unlocked then
      locked = node
    end
  end)

  return best, locked
end

-- /fv tp, /fv tp krampus, /fv tp dalaran
function FF.TravelCommand(rest)
  local wanted = lower(rest)

  if wanted == "" then
    FF.TravelNear(FF.target)
    return
  elseif not Service() then
    FF.Say(Reason())
    return
  end

  local place = FF.PlaceNamed(wanted)

  if place then
    if FF.TravelNear(place) and not FF.IsChosen(place) then
      FF.PickPlace(place)
    end

    return
  end

  local node, locked = Named(wanted)
  local why = node and Use(node)

  if why then
    FF.Say(why)
  elseif node then
    FF.Say("travelling to %s. Stand still until the cast is done.", node.name)
  elseif locked then
    FF.Say("you haven't discovered %s yet. Walk onto that waystone once, then all your characters can travel there.", locked.name)
  else
    FF.Say("I know no waystone or boss called %s. /fv tp alone goes near the arrow's target.", rest)
  end
end

-- nil, or how far the waystone nearest to a spot is from it: for the window
function FF.TravelHint(spot)
  local stone = spot and FF.Waystone(spot)

  return stone and not Reason(spot, stone) and format("%s, %d yd", stone.short, floor(stone.yards + 0.5)) or nil
end
