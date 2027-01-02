-- The scan for rare creatures (a player's wish, December 31, 2026): out in the world it looks out for every rare one that lives around you, and as soon as one of them is close there's a sound, a line in the chat and
-- the same small note as for a boss. A click on that targets it, and so does the key for bosses. How it finds out that somebody is close is in Spotter.lua, and where they live is in Data\Creatures.lua.
--
-- The game only says that somebody with that name is close. That can be a corpse, too, or a player who's called like one of them. Such a player is found out with the first click, and then there's silence about that name.

local _, BN = ...

local byte, concat, gmatch, lower, min, sqrt = string.byte, table.concat, string.gmatch, string.lower, math.min, math.sqrt

local REACH = 1000                      -- yards: who lives this close counts, too, when that's across the border of the zone
local FAR = 2500                        -- and in your zone it's so far, because the Barrens alone are almost six miles long
local EVERY, BURST = 0.25, 4            -- so often it looks, and for so many names each time
local AROUND = 8                        -- after so many looks it finds out again who lives around you
local LOOKS = 15                        -- seconds until a name that's close is looked for again
local AGAIN = 300                       -- it has to be gone for so many seconds before there's another note about it
local QUIET = 1800                      -- and so long there's none when it was a player, or a pet with such a name
local FIRST = 60                        -- seconds that the key takes the one that was just found before all others
local RANKS = { [2] = true, [4] = true } -- rare elite and rare, see Data\Creatures.lua
-- these have the rank of a rare one, but stand around in crowds
local CROWDS = { ["Brittle Skeleton"] = true, ["Frail Construct"] = true }

local Rares = {}

BN.Rares = Rares

local maps = {}                         -- continent -> { { name, key, x1, y1, x2, y2, ... }, ... }
local near = {}                         -- those around you, the nearest home first
local seen = {}                         -- small name -> { last = when it was close, looked = when it was looked for, quiet = until when }
local found, foundAt                    -- the one that the last note was about
local turn, round = 0, 0
local worth = {}

for index = 1, #BN.CREATURE_ABC do
  worth[byte(BN.CREATURE_ABC, index)] = index - 1
end

-- all rare creatures of a continent, with their homes
local function OfMap(map)
  if not maps[map] then
    local list, low, size, cell = {}, BN.CREATURE_LOW[map], #BN.CREATURE_ABC, BN.CREATURE_CELL

    for name, sign, line in gmatch(low and BN.CREATURES[map] or "", "([^\n|]+)|(.)([^\n]*)") do
      if RANKS[worth[byte(sign)] % 5] and not CROWDS[name] then
        local one = { name = name, key = lower(name) }

        for at = 1, #line - 4, 5 do
          local a, b, c, d = byte(line, at, at + 3)

          one[#one + 1] = low[1] + (worth[a] * size + worth[b]) * cell
          one[#one + 1] = low[2] + (worth[c] * size + worth[d]) * cell
        end

        list[#list + 1] = one
      end
    end

    maps[map] = list
  end

  return maps[map]
end

Rares.OfMap = OfMap

local function Nearer(one, other)
  if one.far ~= other.far then
    return one.far < other.far
  end

  return one.name < other.name
end

-- Who lives around you, in your zone and close behind its border. Without a place, like in some caves, it's everybody of the zone.
local function Around()
  local x, y, _, map = BN.Here()
  local zone, list = BN.zone, {}

  for _, one in ipairs(OfMap(map or BN.map)) do
    local home = false

    one.far = 99999

    for at = 1, #one, 2 do
      if x then
        one.far = min(one.far, sqrt((x - one[at]) ^ 2 + (y - one[at + 1]) ^ 2))
      end

      if zone and not home then
        local px, py = BN.Percent(zone, one[at], one[at + 1])

        home = px >= 0 and px <= 100 and py >= 0 and py <= 100
      end
    end

    if one.far <= REACH or home and (not x or one.far <= FAR) then
      list[#list + 1] = one
    end
  end

  table.sort(list, Nearer)

  return list
end

-- does it look right now?
function Rares.On()
  return BN.opt.rarescan and BN.map ~= nil and not IsInInstance()
end

-- For the key: the one that was just found, and then the nearest ones
function Rares.Keys()
  local names = {}

  if Rares.On() then
    if found and GetTime() - foundAt < FIRST then
      names[1] = found
    end

    for _, one in ipairs(near) do
      if one.name ~= names[1] then
        names[#names + 1] = one.name
      end
    end
  end

  return names
end

-- Somebody that you see already: "player" when that's a player or a pet with this name, "it" when it's your target
local function Known(key)
  local raid = GetNumRaidMembers()

  for index = -2, raid > 0 and raid or GetNumPartyMembers() do
    local unit = index == -2 and "target" or index == -1 and "mouseover" or index == 0 and "pet" or (raid > 0 and "raidpet" or "partypet") .. index

    if UnitExists(unit) and lower(UnitName(unit) or "") == key then
      if UnitPlayerControlled(unit) then
        return "player"
      elseif unit == "target" then
        return "it"
      end
    end
  end
end

-- Looks for one of them. Returns false when there was nothing to do, because that costs the game nothing.
local function Try(one, own)
  local now, was = GetTime(), seen[one.key]

  -- who's on your own list gets a note from there
  if own[one.key] or was and (now - was.looked < LOOKS or now < (was.quiet or 0)) then
    return false
  end

  local who = Known(one.key)

  if who or BN.Spotter.IsClose(one.name) then
    local fresh = not who and (not was or now - was.last > AGAIN)

    seen[one.key] = { last = now, looked = now, quiet = who == "player" and now + QUIET or nil }

    if fresh then
      found, foundAt = one.name, now
      BN.Spotter.Prepare(Rares.Keys())
      BN.Spotter.Show(one.name, false, true)
      BN.Say("A rare creature is close to you: %s.", one.name)
    end
  elseif was then
    -- gone, so from now on it's its turn as often as everybody else's
    was.looked = 0
  end

  return true
end

local function Look()
  if not Rares.On() or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
    return
  end

  if round % AROUND == 0 then
    near = Around()
    BN.Spotter.Prepare(Rares.Keys())
  end

  round = round + 1

  local own, left = {}, BURST

  for _, name in ipairs(BN.Spotter.Names()) do
    own[lower(name)] = true
  end

  for _ = 1, #near do
    turn = turn % #near + 1
    left = left - (Try(near[turn], own) and 1 or 0)

    if left == 0 then
      return
    end
  end
end

function Rares.Set(on)
  BN.opt.rarescan = on and true or false
  near, round = {}, 0
  BN.Spotter.Prepare({})
  BN.Changed()
end

-- /bull rare: on and off. /bull rare list: who it looks out for right here.
function Rares.Command(word)
  if lower(word or "") ~= "list" then
    Rares.Set(not BN.opt.rarescan)
    BN.Say(BN.opt.rarescan and "The scan for rare creatures is on: a note comes up as soon as one is close to you. /bull rare list says who lives around here." or "The scan for rare creatures is off.")
  elseif not BN.opt.rarescan then
    BN.Say("The scan for rare creatures is off.")
  else
    local names = {}

    for index, one in ipairs(Rares.On() and Around() or {}) do
      names[index] = one.name
    end

    if names[1] then
      BN.Say("Rare creatures that live around here: %s.", concat(names, ", "))
    else
      BN.Say("No rare creatures live around here, as far as it's known.")
    end
  end
end

-- a player with such a name, or somebody's pet: the note was wrong, and there's no second one
BN.On("PLAYER_TARGET_CHANGED", function()
  local name = UnitName("target")
  local was = name and seen[lower(name)]

  if was and not was.quiet and UnitPlayerControlled("target") then
    was.quiet = GetTime() + QUIET
    BN.Say("That %s belongs to a player or is one. No more notes about this name for half an hour.", name)
  end
end)

BN.Start(function()
  BN.Every(EVERY, Look)
end)
