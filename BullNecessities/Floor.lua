-- Walking around in the Cowsino. The floor is a grid, and whoever clicks somewhere walks there around the tables. This file knows the ways and who stands where, ViewFloor.lua shows it, and what stands on
-- the floor comes from Data/Floor.lua.

local _, BN = ...

local Floor = BN.Floor
local abs, atan2, ceil, floor, huge, max, min, pi, sqrt = math.abs, math.atan2, math.ceil, math.floor, math.huge, math.max, math.min, math.pi, math.sqrt

local STEP = 0.4                        -- how big a field of the grid is
local ROOM = 0.26                       -- so much room somebody needs to each side
local SPEED = 2.5                       -- units in a second
local COLUMNS, ROWS = floor(Floor.WIDE / STEP), floor(Floor.DEEP / STEP)
local AROUND = { { 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 }, { 1, 1, 1.4142 }, { 1, -1, 1.4142 }, { -1, 1, 1.4142 }, { -1, -1, 1.4142 } }

Floor.SPEED = SPEED

-- is something in the way there?
local function Blocked(x, z)
  if x < ROOM or z < 0.75 or x > Floor.WIDE - ROOM or z > Floor.DEEP - 0.05 then
    return true
  end

  for _, stand in ipairs(Floor.STANDS) do
    local thing = Floor.THINGS[stand[1]]

    if abs(x - stand[2]) < thing[9] + ROOM and abs(z - stand[3] - thing[11]) < thing[10] + ROOM * 0.7 then
      return true
    end
  end

  return false
end

Floor.Blocked = Blocked

local grid                              -- number of a field -> true: one can't stand there

local function Build()
  grid = {}

  for row = 0, ROWS - 1 do
    for column = 0, COLUMNS - 1 do
      grid[row * COLUMNS + column] = Blocked((column + 0.5) * STEP, (row + 0.5) * STEP) or nil
    end
  end
end

local function Field(x, z)
  return max(0, min(COLUMNS - 1, floor(x / STEP))), max(0, min(ROWS - 1, floor(z / STEP)))
end

-- the nearest field where one can stand
local function Free(column, row)
  if not grid[row * COLUMNS + column] then
    return column, row
  end

  for ring = 1, 14 do
    local best, bestc, bestr

    for dr = -ring, ring do
      for dc = -ring, ring do
        local c, r = column + dc, row + dr

        if max(abs(dc), abs(dr)) == ring and c >= 0 and r >= 0 and c < COLUMNS and r < ROWS and not grid[r * COLUMNS + c] and (not best or dc * dc + dr * dr < best) then
          best, bestc, bestr = dc * dc + dr * dr, c, r
        end
      end
    end

    if best then
      return bestc, bestr
    end
  end

  return column, row
end

-- can one walk straight from here to there?
local function Straight(ax, az, bx, bz)
  local long = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  local steps = ceil(long / 0.18)

  for index = 1, steps - 1 do
    local t = index / steps

    if Blocked(ax + (bx - ax) * t, az + (bz - az) * t) then
      return false
    end
  end

  return true
end

-- The way from one place to another: { x, z, x, z, ... }, and how long it is. exact: the last step goes right there, also when something stands close to it.
function Floor.Path(ax, az, bx, bz, exact)
  if not grid then
    Build()
  end

  local ac, ar = Free(Field(ax, az))
  local bc, br = Free(Field(bx, bz))

  if not exact and Blocked(bx, bz) then
    bx, bz = (bc + 0.5) * STEP, (br + 0.5) * STEP
  end

  local points = { ax, az }

  if not Straight(ax, az, bx, bz) then
    -- A*: a heap with the fields to look at next, the most promising one at the top
    local from, goal = ar * COLUMNS + ac, br * COLUMNS + bc
    local cost, before, closed, heap, rank = { [from] = 0 }, {}, {}, { from }, { [from] = 0 }

    local function Push(field)
      local at = #heap + 1

      heap[at] = field

      while at > 1 do
        local up = floor(at / 2)

        if rank[heap[up]] <= rank[heap[at]] then
          break
        end

        heap[up], heap[at] = heap[at], heap[up]
        at = up
      end
    end

    local function Pop()
      local top, last = heap[1], table.remove(heap)

      if heap[1] then
        heap[1] = last

        local at = 1

        while true do
          local left, right, least = at * 2, at * 2 + 1, at

          least = heap[left] and rank[heap[left]] < rank[heap[least]] and left or least
          least = heap[right] and rank[heap[right]] < rank[heap[least]] and right or least

          if least == at then
            break
          end

          heap[least], heap[at] = heap[at], heap[least]
          at = least
        end
      end

      return top
    end

    while heap[1] do
      local field = Pop()

      if field == goal then
        break
      end

      if not closed[field] then
        closed[field] = true

        local column, row = field % COLUMNS, floor(field / COLUMNS)

        for _, way in ipairs(AROUND) do
          local c, r = column + way[1], row + way[2]
          local next_ = r * COLUMNS + c

          -- not across a corner
          if c >= 0 and r >= 0 and c < COLUMNS and r < ROWS and not grid[next_] and not closed[next_] and (way[3] == 1 or not grid[row * COLUMNS + c] and not grid[r * COLUMNS + column]) then
            local much = cost[field] + way[3]

            if much < (cost[next_] or huge) then
              local dc, dr = abs(c - bc), abs(r - br)

              cost[next_], before[next_] = much, field
              rank[next_] = much + max(dc, dr) + 0.4142 * min(dc, dr)
              Push(next_)
            end
          end
        end
      end
    end

    local list, field = {}, before[goal] and goal or nil

    while field and field ~= from do
      list[#list + 1] = field
      field = before[field]
    end

    -- what one can see from here one can walk to straight away
    local x, z, index = ax, az, #list

    while index >= 1 do
      local far

      for try = 1, index do
        local tx, tz = (list[try] % COLUMNS + 0.5) * STEP, (floor(list[try] / COLUMNS) + 0.5) * STEP

        if try == index or Straight(x, z, tx, tz) then
          far, x, z = try, tx, tz
          break
        end
      end

      points[#points + 1], points[#points + 2] = x, z
      index = far - 1

      if index >= 1 and Straight(x, z, bx, bz) then
        break
      end
    end
  end

  points[#points + 1], points[#points + 2] = bx, bz

  local long = 0

  for index = 3, #points, 2 do
    long = long + sqrt((points[index] - points[index - 2]) ^ 2 + (points[index + 1] - points[index - 1]) ^ 2)
  end

  return points, long
end

-- which of the 64 sides one sees of somebody who walks into this direction
function Floor.Way(dx, dz)
  return floor(atan2(-dx, -dz) / (2 * pi) * 64 + 0.5) % 64
end

-- Somebody who can walk. Where he is follows from the time, so nobody has to watch him.
local Walker = {}

function Walker:Go(x, z, way)
  local ax, az = self:Where()
  local points, long = Floor.Path(ax, az, x, z, way ~= nil)

  self.points, self.long, self.since, self.goal, self.place, self.spot = points, long, GetTime(), way, nil, nil

  if long < 0.05 then
    self.x, self.z, self.points = x, z, nil
    self.way = way or self.way
  end
end

-- where he is right now: x, z, which way he looks, does he walk, and how far he has come
function Walker:Where()
  local points = self.points

  if not points then
    return self.x, self.z, self.way, false, 0
  end

  local gone = (GetTime() - self.since) * SPEED * (self.pace or 1)
  local left = gone

  for index = 3, #points, 2 do
    local dx, dz = points[index] - points[index - 2], points[index + 1] - points[index - 1]
    local long = sqrt(dx * dx + dz * dz)

    if left < long then
      local t = left / long

      return points[index - 2] + dx * t, points[index - 1] + dz * t, Floor.Way(dx, dz), true, gone
    end

    left = left - long
    self.way = long > 0.02 and Floor.Way(dx, dz) or self.way
  end

  self.x, self.z, self.points = points[#points - 1], points[#points], nil
  self.way = self.goal or self.way

  return self.x, self.z, self.way, false, 0
end

function Walker:Moves()
  local _, _, _, moves = self:Where()

  return moves
end

function Floor.Walker(x, z, way)
  local one = { x = x, z = z, way = way or 32 }

  for name, run in pairs(Walker) do
    one[name] = run
  end

  return one
end

-- Yourself. You come in through the door.
local me

function Floor.Me()
  if not me then
    me = Floor.Walker(Floor.DOOR[1], Floor.DOOR[2], 0)
  end

  return me
end

-- on the dance floor?
function Floor.Dances(x, z)
  local dance = Floor.DANCE

  return abs(x - dance[1]) < dance[3] / 2 and abs(z - dance[2]) < dance[4] / 2
end

-- A free spot at a place: its number and { x, z, way }. taken(place, spot) says whether somebody is there.
function Floor.Spot(place, taken, x, z)
  local best, number, far

  for index, spot in ipairs(Floor.PLACES[place] or {}) do
    local long = (spot[1] - x) ^ 2 + (spot[2] - z) ^ 2

    if not taken(place, index) and (not best or long < far) then
      best, number, far = spot, index, long
    end
  end

  -- all of them taken: then behind somebody
  return number or 1, best or Floor.PLACES[place][1]
end
