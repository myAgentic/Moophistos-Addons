-- On the way to creatures the pointer goes on by itself: when you've been at one place for a while and the fight there is over, it leads to the next one. That's the same on Moo's Routes, with Moovelong, on Moo's
-- Farm and at the places for the slayers. (Moophisto, December 31, 2026: "when you follow any route to kill mobs, it should automatically move you to the next spawn point after 10-20 seconds".)
--
-- A camp with many creatures is one single place for Moovelong. In here it's a round, from one group of them to the next.

local _, BN = ...

local format, gmatch, gsub, match = string.format, string.gmatch, string.gsub, string.match
local insert, max, min, sort = table.insert, math.max, math.min, table.sort

local LOOKED = 28                       -- yards: close enough to see whether anything is left there
local AWAY = 12                         -- so many yards further out you've left it
local PASSED = 4                        -- and after so many seconds there you've seen it, also without a fight
local CAMP = 120                        -- yards around the middle of a camp that belong to it
local INTO, OUT = 90, 260               -- this close to its middle the round begins, and this far away it's over
local TOGETHER = 25                     -- groups this close to each other are one place
local HERE = 20                         -- yards: there the pointer says "here"
local REST, SOONEST, LATEST = 150, 90, 240 -- seconds until a place in a camp is worth another look, as long as there are others: when nobody knows how soon they're back, at least, and at the most

local Rounds = {}

BN.Rounds = Rounds

-- for the settings: seconds at one place at the most. When nobody fights there half of it is enough.
Rounds.CHOICES = { { 20, "After 10 to 20 seconds" }, { 10, "After 5 to 10 seconds" }, { 40, "After 20 to 40 seconds" }, { 90, "After 45 to 90 seconds" }, { 0, "Only with my click" } }

-- Asked every second or so for the place that the pointer leads to. one: a table that belongs to the route and remembers how it stands. quiet: seconds without a fight that are enough, when it isn't half of
-- the time. longer: so many times as long. Returns true when it's time for the next place: nobody has fought there for a while, or the time is up and the fight is over, or you've gone on yourself.
function Rounds.Over(one, spot, x, y, reach, quiet, longer)
  local most, now = (BN.opt.onward or 0) * (longer or 1), GetTime()
  local far = BN.Yards(x, y, spot.x, spot.y)

  if one.x ~= spot.x or one.y ~= spot.y then
    one.x, one.y, one.there, one.quiet, one.fought = spot.x, spot.y, nil, nil, nil
  end

  if most <= 0 then
    return false
  end

  local fights = UnitAffectingCombat("player")

  reach = reach or LOOKED

  if far <= reach then
    one.there = one.there or now

    if fights then
      one.quiet, one.fought = nil, true
    else
      one.quiet = one.quiet or now
    end

    return not fights and (now - one.quiet >= min(quiet or most, most / 2) or now - one.there >= most)
  elseif one.there and far > reach + AWAY then
    local seen = one.fought or now - one.there >= PASSED

    one.there, one.quiet, one.fought = nil, nil, nil

    return seen and true or false
  end

  return false
end

-- Camps

-- The creatures that such words name: "Vile Familiar and Felstalker", or all that are called like the first word, for "Kurzen's men, in the cave"
local function Names(map, who)
  local list = {}

  for name in gmatch(gsub(who or "", " and ", ", ") .. ",", "%s*(.-),") do
    if name ~= "" and BN.Spawns(map, name) then
      insert(list, name)
    end
  end

  local first = not list[1] and match(who or "", "^([^%s,]+)")

  if first and #first > 3 then
    first = gsub(gsub(first, "'s$", ""), "%p", "%%%0")

    for name in gmatch(BN.CREATURES[map] or "", "\n(" .. first .. "[^|\n]*)|") do
      insert(list, name)
    end
  end

  return list
end

-- What stands close to each other becomes one place. The biggest group stays where it is.
local function Merge(spots)
  local list = {}

  sort(spots, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    elseif a.x ~= b.x then
      return a.x < b.x
    end

    return a.y < b.y
  end)

  for _, spot in ipairs(spots) do
    local with

    for _, one in ipairs(list) do
      with = with or BN.Yards(one.x, one.y, spot.x, spot.y) <= TOGETHER and one or nil
    end

    if with then
      with.count = with.count + spot.count
    else
      insert(list, { map = spot.map, x = spot.x, y = spot.y, count = spot.count })
    end
  end

  return list
end

local known = {}                        -- "571:3952:-2507:Entropic Ooze" -> its groups

-- the groups of a camp: { { map, x, y, count }, ... }. kind: instead of names one kind of creature, with the zone that they're in
function Rounds.Groups(map, x, y, who, kind, zone)
  local key = format("%d:%d:%d:%s", map, x, y, who or tostring(kind))

  if not known[key] then
    local spots = {}

    local function Near(list)
      for _, spot in ipairs(list or {}) do
        if BN.Yards(x, y, spot.x, spot.y) <= CAMP then
          insert(spots, spot)
        end
      end
    end

    if kind then
      Near(zone and BN.SpawnsOfType(zone, kind))
    else
      for _, name in ipairs(Names(map, who)) do
        Near(BN.Spawns(map, name))
      end
    end

    known[key] = Merge(spots)
  end

  return known[key]
end

local camp                              -- the one that you're in: { key, groups, at = the group that he leads to, seen = group -> when, rest = seconds, stay = see Rounds.Over }

-- the one that's closest to you, or, when you've just been at all of them, the one that's longest ago
local function Next(x, y)
  local now, best, cost, oldest = GetTime(), nil, nil, nil

  for _, one in ipairs(camp.groups) do
    local far = BN.Yards(x, y, one.x, one.y)

    if (camp.seen[one] or -LATEST) <= now - camp.rest and (not best or far < cost) then
      best, cost = one, far
    end

    if one ~= camp.at and (not oldest or (camp.seen[one] or 0) < (camp.seen[oldest] or 0)) then
      oldest = one
    end
  end

  return best or oldest
end

-- Where to go in a camp: the pointer's target, or the group whose turn it is once you're in there. Every other target stays as it is.
function Rounds.Stop(spot)
  spot = spot and spot.camp or spot

  if not spot or spot.how ~= "crowd" or (BN.opt.onward or 0) <= 0 then
    return spot
  end

  local x, y, _, map = BN.Here()

  if not x or map ~= spot.map then
    return spot
  end

  local key, far = format("%d:%d:%d", spot.map, spot.x, spot.y), BN.Yards(x, y, spot.x, spot.y)

  if camp and (camp.key ~= key or far > OUT) then
    camp = nil
  end

  if not camp then
    if far > INTO then
      return spot
    end

    camp = { key = key, groups = Rounds.Groups(spot.map, spot.x, spot.y, spot.who, spot.kind, spot.zone), seen = {}, stay = {}, rest = max(SOONEST, min(LATEST, spot.back or REST)) }
  end

  if #camp.groups < 2 then
    return spot
  end

  if camp.at and Rounds.Over(camp.stay, camp.at, x, y) then
    camp.seen[camp.at] = GetTime()
    camp.at = Next(x, y)

    if BN.opt.sound then
      PlaySound("igMiniMapOpen")
    end

    BN.Changed()
  end

  camp.at = camp.at or Next(x, y)

  -- the same table as long as it's the same group, so that the pointer doesn't begin anew each time
  if not camp.target or camp.target.x ~= camp.at.x or camp.target.y ~= camp.at.y then
    camp.target = { map = spot.map, x = camp.at.x, y = camp.at.y, count = camp.at.count, zone = spot.zone, reach = HERE, camp = spot }
  end

  return camp.target
end

-- "Another place", as long as you're in a camp: its next group. Returns false when there's none.
function Rounds.Skip()
  local x, y = BN.Here()

  if not camp or not camp.at or not x or #camp.groups < 2 then
    return false
  end

  camp.seen[camp.at] = GetTime()
  camp.at = Next(x, y)
  BN.Changed()

  return true
end

-- how many groups the camp has that you're in, for the checks
function Rounds.Camp()
  return camp
end
