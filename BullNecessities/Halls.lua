-- The ways inside of dungeons and raids, for the map over the screen (Over.lua). What Data\Paths.lua has are ways that somebody can really walk, from boss to boss and from the door, with their height. So a
-- way never goes through a wall, and never jumps to another level that only lies above or below you. Everything is in yards of the world, and it only becomes a place on a map when something is drawn there.
--
-- How big a map is and where it lies in the world isn't known for each floor. That measures itself: after a few steps two of your places on the map and in the world are enough.
--
-- Ebonhold has changed some dungeons. Where you walk and no way is known, your steps are remembered and belong to the net from then on, for all of your characters.

local _, BN = ...

local byte, format, gmatch, sub = string.byte, string.format, string.gmatch, string.sub
local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local OWN, REAL, PATROL, GUESS = 1, 1, 1.15, 3 -- how long a yard counts on your own steps, on a way, on a patrol, and where it's only a guess
local TALL = 2.5                        -- and a yard of height
local NEAR, SURE, ROOM = 120, 15, 28              -- further away from every known way than this nobody knows how to go on, and from here on the piece in between is only a guess, or to a boss in his room
local ABOUT = 4                         -- of all ways that are hardly further away than the nearest one it's the one that gets there first
local OTHER = 30                        -- a way on another floor counts as so much further away when nobody says how high you are
local STEP, KNOWN = 7, 6                -- yards between two of your steps that are remembered, and how close a way has to be so that they needn't be
local TIE, LEAP, FALL, MOST = 12, 40, 9, 500 -- your steps are tied to a way that's so close; further or deeper than that in one go was no walk; and so many of them for one map
local ROW, WIDE, CREATURE, STAND, HOLE = 1.5, 18, 13, 22, 12 -- for the picture: yards for each row, so far to both sides of a way, around creatures and around you, and gaps that are filled
local ALIKE = 12                        -- yards up or down that still are the same level
local APART = 25                        -- yards between two places that say how big a map is
local WRONG = 0.02                      -- a known size that's so far off is wrong

local Halls = {}

BN.Halls = Halls

local file                              -- the map that's loaded
local data                              -- what the addon knows about it
local net, edges = {}, {}               -- { x, y, z, floor, next = { { point, yards, kind } } } and { point, point, kind }
local spots = {}                        -- creatures in rooms next to the ways: { x, y, z, floor }
local steps                             -- yours: { points = { { x, y, z, floor } }, pairs = { { a, b } } }, first = where they begin in the net
local far, to, which = {}, {}, {}       -- from each point to the goal that's nearest: how far, the next point, and which goal it is
local goals, aimed = {}, nil            -- where it goes: { x, y, z, boss, edge, part, gap }, and for what that was worked out
local aimedWith, aimedAt = 0, 0         -- with which ways, and when
local LEARNS = 3                        -- seconds until new ways of yours count for that
local changed = 0                       -- goes up whenever there's a new way
local tour = {}                         -- the set way: key = for which bosses it was worked out, next = the one that comes now, rest = the others behind him in their order, at = when it was looked at
local WHERE

local function Letters(text, at)
  if not WHERE then
    WHERE = {}

    local abc = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"

    for index = 1, 64 do
      WHERE[byte(abc, index)] = index - 1
    end
  end

  return (WHERE[byte(text, at)] or 0) * 64 + (WHERE[byte(text, at + 1)] or 0)
end

-- The net

local COST = { real = REAL, patrol = PATROL, guess = GUESS, own = OWN }

local function Tie(a, b, kind)
  local one, two = net[a], net[b]
  local long = sqrt((one[1] - two[1]) ^ 2 + (one[2] - two[2]) ^ 2 + (one[3] - two[3]) ^ 2)
  local edge = { a, b, kind, long }

  edges[#edges + 1] = edge
  one.next[#one.next + 1] = { b, long * COST[kind], kind, edge }
  two.next[#two.next + 1] = { a, long * COST[kind], kind, edge }

  return edge
end

local function Point(x, y, z, level)
  net[#net + 1] = { x, y, z, level, next = {} }

  return #net
end

-- The way that's nearest to a place: which one, how far along on it, and how far away. z: how high it is, or nil. level: the floor. not_: a kind of way that doesn't count. gaps and parts: get the same for all
-- of them, by their number.
local function Onto(x, y, z, level, not_, gaps, parts)
  local best, part, gap, score

  for index, edge in ipairs(edges) do
    if edge[3] ~= not_ then
      local a, b = net[edge[1]], net[edge[2]]
      local ux, uy, uz = b[1] - a[1], b[2] - a[2], z and (b[3] - a[3]) * TALL or 0
      local vx, vy, vz = x - a[1], y - a[2], z and (z - a[3]) * TALL or 0
      local long = ux * ux + uy * uy + uz * uz
      local t = long > 0 and (ux * vx + uy * vy + uz * vz) / long or 0

      t = t < 0 and 0 or t > 1 and 1 or t

      local dx, dy, dz = vx - t * ux, vy - t * uy, vz - t * uz
      local this = sqrt(dx * dx + dy * dy + dz * dz)
      local now = this + (not z and level and a[4] ~= level and b[4] ~= level and OTHER or 0)

      if gaps then
        gaps[index], parts[index] = now, t
      end

      if not score or now < score then
        best, part, gap, score = edge, t, this, now
      end
    end
  end

  return best, part, gap
end

-- a new point in the middle of a way
local function Split(edge, part)
  local a, b = net[edge[1]], net[edge[2]]

  if part < 0.05 then
    return edge[1]
  elseif part > 0.95 then
    return edge[2]
  end

  local new = Point(a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part, part < 0.5 and a[4] or b[4])

  for index = #edges, 1, -1 do
    if edges[index] == edge then
      table.remove(edges, index)
      break
    end
  end

  for _, one in ipairs({ a, b }) do
    for index = #one.next, 1, -1 do
      if one.next[index][4] == edge then
        table.remove(one.next, index)
      end
    end
  end

  Tie(edge[1], new, edge[3])
  Tie(new, edge[2], edge[3])

  return new
end

-- one of your steps belongs to the way next to it
local function Moor(index)
  local one = net[index]
  local edge, part, gap = Onto(one[1], one[2], one[3], one[4], "own")

  if edge and gap < TIE then
    Tie(index, Split(edge, part), "own")
  end
end

local function Saved()
  return BN.Under(BN.Under(BN.db, "steps"), file)
end

-- { points = "x,y,z,floor;...", pairs = "a,b;..." }. The first time all of it is written down, and from then on only what's new.
local function Save()
  local saved, points, pairs_ = Saved(), {}, {}
  local first, second = steps.saved and steps.saved[1] or 0, steps.saved and steps.saved[2] or 0

  for index = first + 1, #steps.points do
    local one = steps.points[index]

    points[#points + 1] = format("%d,%d,%d,%d", one[1], one[2], one[3], one[4])
  end

  for index = second + 1, #steps.pairs do
    pairs_[#pairs_ + 1] = steps.pairs[index][1] .. "," .. steps.pairs[index][2]
  end

  local function With(before, list, known)
    return known > 0 and (list[1] and before .. ";" .. table.concat(list, ";") or before) or table.concat(list, ";")
  end

  saved.points, saved.pairs = With(saved.points, points, first), With(saved.pairs, pairs_, second)
  steps.saved = { #steps.points, #steps.pairs }
end

-- Gets the ways of a map. false when nobody knows anything about it yet.
function Halls.Load(name)
  if file == name then
    return edges[1] ~= nil
  end

  file, data = name, BN.HALLS[name]
  tour = {}
  net, edges, spots, steps, aimed, goals = {}, {}, {}, { points = {}, pairs = {}, first = 0 }, nil, {}
  changed = changed + 1

  if data then
    local x, y, z, unit = data.low[1], data.low[2], data.low[3], data.unit
    local text = data.points

    for at = 1, #text, 7 do
      Point(x + Letters(text, at + 1) * unit, y + Letters(text, at + 3) * unit, z + Letters(text, at + 5) * unit, tonumber(sub(text, at, at)) or 0)
    end

    text = data.pairs

    for at = 1, #text, 4 do
      local count = (at + 3) / 4

      Tie(Letters(text, at) + 1, Letters(text, at + 2) + 1, count <= data.real and "real" or count <= data.walked and "patrol" or "guess")
    end

    text = data.spots

    for at = 1, #text, 6 do
      local spot = { x + Letters(text, at) * unit, y + Letters(text, at + 2) * unit, z + Letters(text, at + 4) * unit }
      local edge = Onto(spot[1], spot[2], spot[3])

      spot[4] = edge and net[edge[1]][4] or 0
      spots[#spots + 1] = spot
    end
  end

  local saved = type(BN.db.steps) == "table" and BN.db.steps[name] or {}

  steps.first = #net

  for a, b, c, d in gmatch(type(saved.points) == "string" and saved.points or "", "(%-?%d+),(%-?%d+),(%-?%d+),(%d+)") do
    local one = { tonumber(a), tonumber(b), tonumber(c), tonumber(d) }

    steps.points[#steps.points + 1] = one
    Point(one[1], one[2], one[3], one[4])
  end

  for a, b in gmatch(type(saved.pairs) == "string" and saved.pairs or "", "(%d+),(%d+)") do
    a, b = tonumber(a), tonumber(b)

    if steps.points[a] and steps.points[b] and a ~= b then
      steps.pairs[#steps.pairs + 1] = { a, b }
      Tie(steps.first + a, steps.first + b, "own")
    end
  end

  for index = 1, #steps.points do
    Moor(steps.first + index)
  end

  return edges[1] ~= nil
end

-- Which map it is, and a number that's another one whenever there are new ways
function Halls.State()
  return file, changed
end

-- Learning

-- the place in the net of one of your steps. New points can stand between those that were loaded and those that came later.
local function Mine(number)
  return steps.at and steps.at[number] or steps.first + number
end

local last                              -- the step before: { x, y, z, at = when, point = its number among yours, or nil on a known way }

-- the floor that the game shows is right, and what lies around you at the same height is on the same one
local function Relabel(edge, z, level)
  if not data or data.many < 2 then
    return
  end

  local open, seen = { { edge[1], 0 }, { edge[2], 0 } }, {}

  while open[1] do
    local one = table.remove(open)
    local point = net[one[1]]

    if not seen[one[1]] and one[2] < 60 and math.abs(point[3] - z) < ALIKE / 2 then
      seen[one[1]] = true

      if point[4] ~= level then
        point[4], changed = level, changed + 1
      end

      for _, next in ipairs(point.next) do
        open[#open + 1] = { next[1], one[2] + next[4][4] }
      end
    end
  end
end

-- a step of yours, in yards of the world
function Halls.Step(x, y, z, level)
  if not file or not z then
    return
  elseif UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
    last = nil
    return
  end

  local before = last

  if before then
    local way, down = sqrt((x - before[1]) ^ 2 + (y - before[2]) ^ 2), before[3] - z

    if way > LEAP or down > FALL and way < down then
      before = nil
    elseif way < STEP then
      return
    end
  end

  local edge, part, gap = Onto(x, y, z, level)

  if edge and gap < KNOWN then
    -- on a way that's known. Whoever comes from somewhere else has found a new one.
    if before and before.point then
      Tie(Mine(before.point), Split(edge, part), "own")
      changed = changed + 1
    end

    Relabel(edge, z, level)
    last = { x, y, z }

    return
  elseif #steps.points >= MOST or before == nil and last ~= nil then
    last = { x, y, z }
    return
  end

  local function New(north, west, high)
    steps.points[#steps.points + 1] = { floor(north + 0.5), floor(west + 0.5), floor(high + 0.5), level }
    steps.at = steps.at or {}
    steps.at[#steps.points] = Point(north, west, high, level)

    return #steps.points
  end

  -- the first one of them begins where you've left the known way
  if before and not before.point then
    before.point = New(before[1], before[2], before[3])
    Moor(Mine(before.point))
  end

  local now = New(x, y, z)

  if before then
    steps.pairs[#steps.pairs + 1] = { before.point, now }
    Tie(Mine(before.point), Mine(now), "own")
  else
    Moor(Mine(now))
  end

  last = { x, y, z, point = now }
  changed = changed + 1
  Save()
end

-- How big a map is

local marks = {}                        -- map and floor -> a place of yours on it: { x, y on the map, north, west }

-- west, north and width of a floor in yards, or nil
function Halls.Scale(level)
  local measured = file and type(BN.db.scales) == "table" and BN.db.scales[file .. level]

  if type(measured) == "table" then
    return measured[1], measured[2], measured[3]
  end

  local size = data and data.floors[level]

  if size then
    return size[1], size[2], size[3]
  end
end

-- a place in the world on the map of a floor, from 0 to 1
function Halls.OnMap(x, y, level)
  local west, north, wide = Halls.Scale(level)

  if west then
    return (west - y) / wide, (north - x) / (wide / 1.5)
  end
end

-- and back
function Halls.InWorld(px, py, level)
  local west, north, wide = Halls.Scale(level)

  if west then
    return north - py * wide / 1.5, west - px * wide
  end
end

-- you're at px, py on the map, and there in the world
function Halls.Measure(level, px, py, x, y)
  if not file then
    return
  end

  local key = file .. level
  local mark = marks[key]
  local fx, fy = Halls.OnMap(x, y, level)
  local right = fx and math.abs(fx - px) < WRONG and math.abs(fy - py) < WRONG * 1.5

  if right then
    marks[key] = nil
    return
  elseif not mark then
    marks[key] = { px, py, x, y }
    return
  end

  local onMap, inWorld = sqrt((px - mark[1]) ^ 2 + ((py - mark[2]) / 1.5) ^ 2), sqrt((x - mark[3]) ^ 2 + (y - mark[4]) ^ 2)

  if inWorld < APART or onMap < 0.005 then
    return
  end

  local wide = inWorld / onMap

  -- both sides have to say the same, or you've been somewhere else in between
  if math.abs(px - mark[1] - (mark[4] - y) / wide) > WRONG / 2 or math.abs(py - mark[2] - (mark[3] - x) / (wide / 1.5)) > WRONG then
    marks[key] = { px, py, x, y }
    return
  end

  BN.Under(BN.db, "scales")[key] = { floor((y + px * wide) * 10 + 0.5) / 10, floor((x + py * wide / 1.5) * 10 + 0.5) / 10, floor(wide * 10 + 0.5) / 10 }
  marks[key] = nil
  changed = changed + 1
end

-- Finding the way

-- where a boss is in the world: as it's known, or from his place on the map
function Halls.Place(boss)
  local at = data and data.bosses[boss.name]

  if at then
    return at[1], at[2], at[3]
  end

  local x, y = Halls.InWorld(boss.x, boss.y, boss.floor)

  if x then
    local edge, part = Onto(x, y, nil, boss.floor)
    local a, b = edge and net[edge[1]], edge and net[edge[2]]

    return x, y, edge and a[3] + (b[3] - a[3]) * part or nil
  end
end

-- the smallest one of a heap comes out first
local function Up(heap, one)
  local at = #heap + 1

  heap[at] = one

  while at > 1 do
    local above = floor(at / 2)

    if heap[above][1] <= heap[at][1] then
      break
    end

    heap[above], heap[at], at = heap[at], heap[above], above
  end
end

local function Out(heap)
  local first, count, at = heap[1], #heap, 1
  local last = heap[count]

  heap[count] = nil
  count = count - 1

  if count > 0 then
    heap[1] = last
  end

  while true do
    local least = at

    for below = at * 2, at * 2 + 1 do
      if below <= count and heap[below][1] < heap[least][1] then
        least = below
      end
    end

    if least == at then
      return first
    end

    heap[least], heap[at], at = heap[at], heap[least], least
  end
end

-- From these places outward over the whole net. starts: { edge, part = how far along on it, gap = how far beside it }. Returns for each point how far the nearest of them is, the next point on the way there,
-- and which one it is.
local function Flow(starts)
  local long, next_, whose = {}, {}, {}
  local heap = {}

  for index, one in ipairs(starts) do
    for side = 1, 2 do
      local point = one.edge[side]
      local this = one.gap + one.edge[4] * COST[one.edge[3]] * (side == 1 and one.part or 1 - one.part)

      if not long[point] or this < long[point] then
        long[point], whose[point], next_[point] = this, index, nil
        Up(heap, { this, point })
      end
    end
  end

  while heap[1] do
    local one = Out(heap)
    local now = one[2]

    if one[1] <= long[now] then
      for _, tie in ipairs(net[now].next) do
        local this = one[1] + tie[2]

        if not long[tie[1]] or this < long[tie[1]] - 1e-6 then
          long[tie[1]], next_[tie[1]], whose[tie[1]] = this, now, whose[now]
          Up(heap, { this, tie[1] })
        end
      end
    end
  end

  return long, next_, whose
end

-- where a boss stands next to the ways
local function Beside(boss)
  local x, y, z = Halls.Place(boss)

  if x then
    local edge, part, gap = Onto(x, y, z, boss.floor)

    if edge and gap < NEAR then
      return { x, y, z or net[edge[1]][3], boss = boss, edge = edge, part = part, gap = gap }
    end
  end
end

-- Where it should go: to the nearest one of these bosses, on foot. That's worked out once, from all of them outward, and then every place knows its way until something changes.
function Halls.Aim(bosses)
  local key = ""

  for _, boss in ipairs(bosses) do
    key = key .. ";" .. boss.name
  end

  -- where you find new ways there's one every second, and they don't change where it goes
  if key == aimed and (changed == aimedWith or GetTime() - aimedAt < LEARNS) then
    return
  end

  aimed, aimedWith, aimedAt, goals = key, changed, GetTime(), {}

  for _, boss in ipairs(bosses) do
    goals[#goals + 1] = Beside(boss)
  end

  far, to, which = Flow(goals)
end

-- The set way: from the door to the first boss, from there to the second one, and so on up to the last. It has been worked out ahead of time and comes with the addon, so it's always the same one, wherever you are
-- on it. Which boss comes next only changes when one of them has died, or when you stand before another one.
local CLOSE, AGAIN = 60, 4              -- so few yards on foot from another one that it's him you've come for, and so many seconds until that's looked at again

-- the number of a boss on the set way
local function Rank(boss)
  local at = data and data.bosses[boss.name]

  return at and at[4] or 99
end

-- How many yards it is on foot from here to each of these bosses, by their names. Nothing for those that nobody can get to from here.
local function OnFoot(bosses, x, y, z, level)
  local list = {}
  local edge, part, gap = Onto(x, y, z, level)

  if not edge or gap > NEAR then
    return list
  end

  local long = Flow({ { edge = edge, part = part, gap = gap } })

  for _, boss in ipairs(bosses) do
    local at = Beside(boss)

    if at then
      local whole = at.edge[4] * COST[at.edge[3]]
      local a, b = long[at.edge[1]], long[at.edge[2]]

      if at.edge == edge then
        list[boss.name] = math.abs(at.part - part) * whole
      elseif a or b then
        list[boss.name] = min(a and a + whole * at.part or 1e9, b and b + whole * (1 - at.part) or 1e9)
      end
    end
  end

  return list
end

local function Follow(next, alive)
  tour.next, tour.rest = next, {}

  for _, boss in ipairs(alive) do
    if next and Rank(boss) > Rank(next) and Rank(boss) < 99 then
      tour.rest[#tour.rest + 1] = boss
    end
  end

  table.sort(tour.rest, function(one, two) return Rank(one) < Rank(two) end)
end

-- Which of the living ones comes next, and those that come after him. Whoever was left behind comes when he's nearer than the next one, or when nobody else is left.
function Halls.Next(alive, dead, x, y, z, level)
  local key, now = tostring(file), GetTime()

  for _, boss in ipairs(alive) do
    key = key .. ";" .. boss.name
  end

  if key == tour.key then
    if now - tour.at < AGAIN then
      return tour.next, tour.rest
    end

    local before

    tour.at = now

    for _, boss in ipairs(alive) do
      local north, west, high = Halls.Place(boss)

      before = before or tour.next and boss.name ~= tour.next.name and north ~= nil and sqrt((x - north) ^ 2 + (y - west) ^ 2 + (z and high and (z - high) * TALL or 0) ^ 2) < CLOSE
    end

    if before then
      local foot = OnFoot(alive, x, y, z, level)
      local other

      for _, boss in ipairs(alive) do
        if (foot[boss.name] or 1e9) < min(CLOSE, (foot[tour.next.name] or 1e9) * 0.6, other and foot[other.name] or 1e9) then
          other = boss
        end
      end

      if other then
        Follow(other, alive)
      end
    end

    return tour.next, tour.rest
  end

  tour.key, tour.at = key, now

  local foot, top = OnFoot(alive, x, y, z, level), 0
  local ahead, behind, any

  for _, boss in ipairs(dead) do
    top = Rank(boss) < 99 and max(top, Rank(boss)) or top
  end

  for _, boss in ipairs(alive) do
    local yards = foot[boss.name]

    if yards or next(foot) == nil then
      if Rank(boss) > top and (not ahead or Rank(boss) < Rank(ahead)) then
        ahead = boss
      elseif Rank(boss) < top and (not behind or (yards or 1e9) < (foot[behind.name] or 1e9)) then
        behind = boss
      end
    end

    any = any or boss
  end

  if behind and ahead and (foot[behind.name] or 1e9) < (foot[ahead.name] or 1e9) then
    ahead = nil
  end

  Follow(ahead or behind or any, alive)

  return tour.next, tour.rest
end

-- from one boss to another one, when others between them on the set way are dead already: points of the net
local function Walk(one, other)
  local from, till = Beside(one), Beside(other)
  local list = {}

  if from and till and from.edge ~= till.edge then
    local long, next_ = Flow({ till })
    local a, b = from.edge[1], from.edge[2]
    local whole = from.edge[4] * COST[from.edge[3]]
    local point = (long[a] or 1e9) + whole * from.part <= (long[b] or 1e9) + whole * (1 - from.part) and a or b

    while point and long[point] do
      list[#list + 1] = net[point]
      point = next_[point]
    end
  end

  return list
end

-- the set way from the boss that comes next past all others that are still alive, up to the last one: points of the net. One on floor -1 stands for a gap.
function Halls.Trail()
  local list = {}
  local tours, before = data and data.tours, tour.next

  if not tours or not before or Rank(before) == 99 then
    return list
  end

  for _, boss in ipairs(tour.rest) do
    local rank = Rank(boss)
    local text = tours[rank]

    if rank == Rank(before) + 1 and sub(text, 1, 2) == sub(tours[rank - 1], -2) then
      for at = 1, #text, 2 do
        list[#list + 1] = net[Letters(text, at) + 1]
      end
    else
      local piece = Walk(before, boss)

      if not piece[1] then
        list[#list + 1] = { 0, 0, 0, -1 }
      end

      for _, point in ipairs(piece) do
        list[#list + 1] = point
      end
    end

    before = boss
  end

  return list
end

-- how far it is from a place on a way, and over which end of it, or right there with a goal that stands next to the same way
local function Rest(edge, part)
  local best, point, goal

  for _, one in ipairs(goals) do
    local yards = one.edge == edge and math.abs(one.part - part) * edge[4] + one.gap

    if yards and (not best or yards < best) then
      best, goal = yards, one
    end
  end

  for side = 1, 2 do
    local this = far[edge[side]] and far[edge[side]] + edge[4] * COST[edge[3]] * (side == 1 and part or 1 - part)

    if this and (not best or this < best) then
      best, point, goal = this, edge[side], nil
    end
  end

  return best, point, goal
end

local gaps, parts = {}, {}

-- The way from a place to the nearest goal: points { x, y, z, floor, guess = the piece up to here is only a guess }, the boss, and how many yards it is. nil when nobody knows one.
function Halls.Way(x, y, z, level)
  -- he's right there: the last few yards are no way any more
  for _, one in ipairs(goals) do
    local yards = sqrt((x - one[1]) ^ 2 + (y - one[2]) ^ 2 + ((z or one[3]) - one[3]) ^ 2)

    if yards <= one.gap + 3 then
      return { { x, y, z or one[3], level }, { one[1], one[2], one[3], level } }, one.boss, yards
    end
  end

  local edge, part, gap = Onto(x, y, z, level, nil, gaps, parts)

  if not edge or gap > NEAR then
    return nil
  end

  -- Two ways often lie next to each other, and one of them leads back. So it isn't always the nearest one, and never one that leads nowhere.
  local least, point, goal = NEAR, nil, nil
  local best

  for index, one in ipairs(edges) do
    if gaps[index] < least and (far[one[1]] or far[one[2]]) then
      least = gaps[index]
    end
  end

  for index, one in ipairs(edges) do
    if gaps[index] <= least + ABOUT then
      local rest, over, to_ = Rest(one, parts[index])

      if rest and (not best or rest + gaps[index] < best) then
        best, edge, part, gap, point, goal = rest + gaps[index], one, parts[index], gaps[index], over, to_
      end
    end
  end

  if not best then
    return nil
  end

  local a, b = net[edge[1]], net[edge[2]]
  local at = { a[1] + (b[1] - a[1]) * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part, part < 0.5 and a[4] or b[4] }
  local list, long = { { x, y, z or at[3], level } }, gap

  if gap > 2 then
    list[2] = at
    at.guess = gap > SURE or nil
  end

  if goal then
    list[#list + 1] = { goal[1], goal[2], goal[3], at[4], guess = goal.gap > ROOM or nil }

    return list, goal.boss, best
  end

  local before, one = at, goals[which[point]]
  local guess = edge[3] == "guess"

  while point do
    local now = net[point]

    -- a goal that stands next to the last piece isn't run past
    list[#list + 1] = { now[1], now[2], now[3], now[4], guess = guess or nil }
    long = long + sqrt((now[1] - before[1]) ^ 2 + (now[2] - before[2]) ^ 2 + (now[3] - before[3]) ^ 2)
    before = now

    local next = to[point]

    guess = false

    for _, tie in ipairs(next and now.next or {}) do
      guess = guess or tie[1] == next and tie[3] == "guess"
    end

    point = next
  end

  local p, q = net[one.edge[1]], net[one.edge[2]]

  list[#list + 1] = { p[1] + (q[1] - p[1]) * one.part, p[2] + (q[2] - p[2]) * one.part, p[3] + (q[3] - p[3]) * one.part, before[4] }
  list[#list + 1] = { one[1], one[2], one[3], one.boss.floor, guess = one.gap > ROOM or nil }

  for index = #list - 1, #list do
    long = long + sqrt((list[index][1] - before[1]) ^ 2 + (list[index][2] - before[2]) ^ 2)
    before = list[index]
  end

  return list, one.boss, long
end

-- What belongs to the dungeon

-- From where to where a row lies within so many yards of a piece of a way. It's asked thousands of times for one picture, so it doesn't make any lists.
local function Band(row, a, b, wide)
  local low, high = 1e9, -1e9
  local up, over = row - a[1], row - b[1]

  if up * up < wide * wide then
    local half = sqrt(wide * wide - up * up)

    low, high = a[2] - half, a[2] + half
  end

  if over * over < wide * wide then
    local half = sqrt(wide * wide - over * over)

    low, high = min(low, b[2] - half), max(high, b[2] + half)
  end

  local ux, uy = b[1] - a[1], b[2] - a[2]
  local long = sqrt(ux * ux + uy * uy)

  if long > 0.1 then
    ux, uy = ux / long, uy / long

    -- the four sides of the piece: how far along it, from 0 to its length, and how far to its side
    local from, till, along, side = -1e9, 1e9, ux * up, uy * up

    if uy > 1e-6 or uy < -1e-6 then
      local one, two = -along / uy, (long - along) / uy

      from, till = min(one, two), max(one, two)
    elseif along < 0 or along > long then
      from, till = 1, 0
    end

    if ux > 1e-6 or ux < -1e-6 then
      local one, two = (side - wide) / ux, (side + wide) / ux

      from, till = max(from, min(one, two)), min(till, max(one, two))
    elseif side < -wide or side > wide then
      from, till = 1, 0
    end

    if from < till then
      low, high = min(low, from + a[2]), max(high, till + a[2])
    end
  end

  if low < high then
    return low, high
  end
end

-- The rooms and corridors of a floor around you, as rows from north to south: { { north, height, { { east, west }, ... } }, ... }. x, y and z: where you are, high and wide: how many yards of it are needed to
-- the north and the south, and to both sides, less: so many yards narrower. nil when nobody knows them.
-- rest: it's a lot of work, so it asks again and again whether it's time for a break, see Over.lua.
function Halls.Rooms(level, x, y, z, high, wide, less, rest)
  if not edges[1] or not Halls.Scale(level) then
    return nil
  end

  -- during a break another map may come up
  local net, edges, spots, data = net, edges, spots, data

  local rows = {}
  local all = not data or data.many < 2
  local top, bottom, left, right = x + high, x - high, y + wide, y - wide

  local function Here(one)
    return all or one[4] == level or z ~= nil and math.abs(one[3] - z) < ALIKE
  end

  local function Add(a, b, reach)
    reach = reach - less

    if max(a[1], b[1]) + reach < bottom or min(a[1], b[1]) - reach > top or max(a[2], b[2]) + reach < right or min(a[2], b[2]) - reach > left then
      return
    end

    for row = floor(max(bottom, min(a[1], b[1]) - reach) / ROW), floor(min(top, max(a[1], b[1]) + reach) / ROW) do
      local low, up = Band((row + 0.5) * ROW, a, b, reach)

      if low then
        rows[row] = rows[row] or {}
        rows[row][#rows[row] + 1] = { max(low, right), min(up, left) }
      end
    end
  end

  for _, edge in ipairs(edges) do
    if Here(net[edge[1]]) and Here(net[edge[2]]) then
      Add(net[edge[1]], net[edge[2]], WIDE)
    end

    if rest then
      rest()
    end
  end

  for _, spot in ipairs(spots) do
    if Here(spot) then
      Add(spot, spot, CREATURE)
    end

    if rest then
      rest()
    end
  end

  Add({ x, y }, { x, y }, STAND)

  local list = {}

  for row, parts in pairs(rows) do
    local whole = {}

    table.sort(parts, function(one, two) return one[1] < two[1] end)

    for _, part in ipairs(parts) do
      local before = whole[#whole]

      if part[2] <= part[1] then
        before = before
      elseif before and part[1] < before[2] + HOLE + less * 2 then
        before[2] = max(before[2], part[2])
      else
        whole[#whole + 1] = { part[1], part[2] }
      end
    end

    list[#list + 1] = { (row + 1) * ROW, ROW, whole }

    if rest then
      rest()
    end
  end

  table.sort(list, function(one, two) return one[1] > two[1] end)

  return list
end

-- for tests
function Halls.Parts()
  return net, edges, steps, goals, far
end
