-- Which contracts there are at which level. The Spirit Healer writes two levels in front of a name: "[62-72] The Blood Furnace". The second one is
-- the last level at which it counts. The first one is how strong the place is, and not from when on you can have it: Moophisto's pictures of his
-- window at 15, 16, about 59 and 66 all show contracts whose first number is one to five levels above the character's, and no others. So one
-- comes five levels before its first number. Moophisto has written down some of them, and every visit to a healer adds what isn't known yet. So
-- the guide knows what comes next, and which ones you'd outgrow first.

local _, BN = ...

local Healer = BN.Healer
local format, max = string.format, math.max

local SAME = 80                         -- at level 80 contracts have a Torment instead of levels
local AHEAD = 8                         -- what comes so many levels later is worth a word
local BEFORE = 5                        -- a contract comes so many levels before its first number
local FIRST = 15                        -- below this level nobody gets one

-- kind (1 creatures in a zone, 2 a dungeon), number of its area or map, name, first level, last level, bonus in percent, minutes
local POOLS = {
  { 2, 36, "The Deadmines", 20, 30, 45, 23 },
  { 2, 43, "Wailing Caverns", 20, 30, 40, 19 },
  { 1, 331, "Ashenvale", 18, 34, 10, 5 },
  { 1, 267, "Hillsbrad Foothills", 18, 34, 10, 5 },
  { 1, 11, "Wetlands", 18, 34, 10, 4 },
  { 1, 10, "Duskwood", 18, 34, 10, 4 },
  { 2, 329, "Stratholme - Service Entrance", 60, 70, 45, 23 },
  { 2, 289, "Scholomance", 60, 70, 40, 19 },
  { 2, 543, "Hellfire Ramparts", 61, 71, 20, 11 },
  { 2, 542, "The Blood Furnace", 62, 72, 30, 15 },
  { 2, 547, "The Slave Pens", 63, 73, 30, 15 },
  { 2, 546, "The Underbog", 64, 74, 40, 19 },
  { 1, 3519, "Terokkar Forest", 60, 68, 15, 7 },
  { 1, 3518, "Nagrand", 62, 70, 15, 8 },
  { 1, 3522, "Blade's Edge Mountains", 63, 71, 15 },
  -- the healer writes only one number when it counts up to level 80
  { 2, 553, "The Botanica", 70, 80, 45, 23 },
  { 2, 555, "Shadow Labyrinth", 70, 80, 40, 19 },
  { 2, 552, "The Arcatraz", 70, 80, 40, 19 },
  { 2, 540, "The Shattered Halls", 70, 80, 40, 19 },
  { 2, 574, "Utgarde Keep", 71, 80, 40, 19 },
  { 2, 556, "Sethekk Halls", 68, 78, 30, 15 },
  { 2, 545, "The Steamvault", 70, 80, 30, 15 },
  { 2, 554, "The Mechanar", 69, 79, 20, 11 },
  { 1, 4080, "Isle of Quel'Danas", 69, 72, 25, 13 },
  { 1, 65, "Dragonblight", 71, 75, 20, 11 },
  { 1, 3537, "Borean Tundra", 68, 72, 15, 7 },
  { 1, 495, "Howling Fjord", 68, 72, 15, 7 },
  { 1, 394, "Grizzly Hills", 70, 74, 15, 8 },
}

local pools, count = nil, nil           -- all of them by their name here, and how many there are

local function Name(kind, id, name)
  return format("pool:%d:%d:%s", kind, id or 0, BN.Plain(name or ""))
end

-- the name of a contract from the server in this list
function Healer.PoolOf(one)
  return Name(one.kind or 0, one.kind == 1 and one.zoneId or one.mapId, one.name)
end

local function All()
  if pools then
    return pools
  end

  pools, count = {}, 0

  local function Add(one)
    local key = Name(one[1], one[2], one[3])

    count = count + (pools[key] and 0 or 1)
    pools[key] = { key = key, kind = one[1], state = 0, torment = 0, required = one[1] == 1 and 50 or 1, progress = 0, bonus = one[6] or 15, name = one[3], mapId = one[1] == 2
      and one[2] or 0, zoneId = one[1] == 1 and one[2] or 0, level = one[4], levelMax = one[5], duration = (one[7] or 0) * 60, comes = max(FIRST, one[4] - BEFORE), unseen = true }
  end

  for _, one in ipairs(POOLS) do
    Add(one)
  end

  -- what a healer has shown is newer
  for _, one in pairs(BN.Under(BN.db, "pools")) do
    if type(one) == "table" and tonumber(one[1]) and tonumber(one[2]) and type(one[3]) == "string" and tonumber(one[4]) and tonumber(one[5]) then
      Add(one)
    end
  end

  return pools
end

-- remembers the levels of a contract that a healer has shown, for all characters
function Healer.Learn(one)
  local from, til = tonumber(one.level) or 0, tonumber(one.levelMax) or 0

  if (one.kind ~= 1 and one.kind ~= 2) or one.level80 or (one.torment or 0) > 0 or from < 1 or til < from or til > SAME or from >= SAME then
    return
  end

  local key = Healer.PoolOf(one)
  local old = All()[key]

  if not old or old.level ~= from or old.levelMax ~= til or old.bonus ~= one.bonus then
    BN.Under(BN.db, "pools")[key] = { one.kind, one.kind == 1 and one.zoneId or one.mapId, one.name, from, til, one.bonus, math.floor((one.duration or 0) / 60 + 0.5) }
    pools = nil
  end
end

-- Does a healer still have it for somebody of your level, as far as anybody knows? One without levels, or for level 80, always.
function Healer.Offered(one)
  local first, level = tonumber(one.level) or 0, UnitLevel("player")

  return first < 1 or one.level80 or level >= SAME or first > level and first - BEFORE <= level
end

-- Those that have come since your last visit to a healer. known: the names of the ones that are on his list anyway
function Healer.Opened(since, known)
  local list = {}

  for key, one in pairs(All()) do
    if not known[key] and one.comes > since and Healer.Offered(one) then
      list[#list + 1] = one
    end
  end

  table.sort(list, function(a, b) return a.key < b.key end)

  return list
end

-- Those that come during the next levels, the first one first.
function Healer.Later()
  local level, list, done = UnitLevel("player"), {}, {}

  for _, one in ipairs(Healer.List()) do
    done[Healer.PoolOf(one)] = true
  end

  for key, one in pairs(All()) do
    if one.comes > level and one.comes <= level + AHEAD and not done[key] then
      list[#list + 1] = one
    end
  end

  table.sort(list, function(a, b)
    if a.comes ~= b.comes then
      return a.comes < b.comes
    elseif a.bonus ~= b.bonus then
      return a.bonus > b.bonus
    end

    return a.key < b.key
  end)

  return list
end

-- how many levels are left for a contract: 0 on the last one, nil when that doesn't matter
function Healer.LevelsLeft(one)
  local til = tonumber(one.levelMax) or 0

  return til > 0 and til < SAME and til - UnitLevel("player") or nil
end

-- up to which level it counts, or nil when that doesn't matter
function Healer.Til(one)
  local til = tonumber(one.levelMax) or 0

  return til > 0 and til < SAME and til or nil
end

function Healer.CountPools()
  All()

  return count
end
