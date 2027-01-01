-- The way there. In the old world nobody flies, so a place behind a mountain can be far away although it looks close on the map. Data\Ways.lua has a net of points for
-- each continent along which one can ride. This file works out how long a ride is, and where Moophisto has to point so that he leads through the pass and not into the rock.

local _, BN = ...

local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt
local byte, format = string.byte, string.format

local CELL = 240                        -- yards: the squares in which the points are sorted
local AHEAD = 150                       -- yards of the way that he looks ahead
local BESIDE = 24                       -- so far the way may lie beside the straight line to where he points
local ON = 20                           -- yards: so close to a point you've reached it
local LEFT_IT = 70                      -- yards beside the road: you've left it, and a new one is needed
local BETTER, SAVES = 0.8, 60           -- beside the road he only takes another one that's shorter by so much: a part of the way, and yards. Or the arrow would turn to and fro between two that are about as long.
local KEEPS = 4                         -- seconds between two such looks
local LOST = 400                        -- yards from the net of ways: nobody knows a way there
local SIGHT, ROUGH = 300, 160           -- yards from which it goes straight to the target, when the way there isn't so much longer
local DETOUR = 1.3                      -- from so many times the straight line on it's worth a word
local TREES = 6                         -- so many searches are kept
local CROSS = 1.15                      -- off the net it's a bit longer than the straight line
local SHORT = 0.88                      -- and whoever rides cuts the corners
local LIFT = 90                         -- so many yards a lift counts
local NEAR = 50                         -- closer than that it's straight on when nobody knows how high you are

local Ways = {}

BN.Ways = Ways

local nets = {}                         -- continent -> the net, unpacked when it's needed for the first time

local function Unpack(map)
  local data = BN.WAYS[map]

  if not data then
    nets[map] = false
    return false
  end

  local worth, size = {}, #BN.CREATURE_ABC

  for index = 1, size do
    worth[byte(BN.CREATURE_ABC, index)] = index - 1
  end

  local low, cell = BN.CREATURE_LOW[map], BN.CREATURE_CELL
  local net = { map = map, x = {}, y = {}, z = {}, who = {}, side = {}, to = {}, grid = {}, lift = {} }
  local points, pairs_ = data.points, data.pairs
  local count = #points / 6

  for index = 1, count do
    local a, b, c, d, e, f = byte(points, index * 6 - 5, index * 6)
    local x, y, who = low[1] + (worth[a] * size + worth[b]) * cell, low[2] + (worth[c] * size + worth[d]) * cell, worth[f]
    local square = floor(x / CELL) * 1000 + floor(y / CELL)

    net.x[index], net.y[index], net.z[index] = x, y, BN.WAYS_DEEP + worth[e] * BN.WAYS_HIGH
    net.who[index], net.side[index] = who % 22 * 4, floor(who / 22)
    net.to[index] = {}
    net.grid[square] = net.grid[square] or {}
    net.grid[square][#net.grid[square] + 1] = index
  end

  -- behind each other: the point next to it, and the yards to that one
  local function Tie(one, two, yards)
    local list = net.to[one]

    list[#list + 1], list[#list + 2] = two, yards
  end

  for at = 1, #pairs_, 5 do
    local a, b, c, d, e = byte(pairs_, at, at + 4)
    local one, two = worth[a] * size + worth[b] + 1, worth[c] * size + worth[d] + 1
    local yards = max(4, sqrt((net.x[one] - net.x[two]) ^ 2 + (net.y[one] - net.y[two]) ^ 2)) * 2 ^ (worth[e] / 16)

    Tie(one, two, yards)
    Tie(two, one, yards)
  end

  for _, lift in ipairs(data.lifts) do
    Tie(lift[1], lift[2], lift[3])
    Tie(lift[2], lift[1], lift[3])
    net.lift[lift[1]], net.lift[lift[2]] = lift[2], lift[1]
  end

  net.count = count
  nets[map] = net

  return net
end

local function Net(map)
  local net = nets[map]

  if net == nil then
    net = Unpack(map)
  end

  return net
end

-- Flying

-- In the old world nobody does. In Outland and Northrend it counts on that you fly, and then every straight line is the way, unless you sit on a mount without a bonus for it (Moophisto's order, December 30,
-- 2026). Then it stays on the ground, also when you've climbed down for a fight, until you sit on one that flies.
local AIR = { [530] = true, [571] = true }

local function Walks()
  return BN.Under(BN.me, "walks")
end

function Ways.Flies(map)
  return AIR[map] and not Walks()[map] and true or false
end

BN.Start(function()
  local mounted                         -- what it was the last time: false, or true with a mount that's known

  BN.Every(0.5, function()
    local on = (IsMounted() or IsFlying()) and not UnitOnTaxi("player") and true or false

    if not on then
      mounted = false
    elseif not mounted then
      local map, flies = BN.map, BN.Stable.Flies()

      if AIR[map] and flies ~= nil then
        mounted = true

        if Walks()[map] ~= (not flies or nil) then
          Walks()[map] = not flies or nil
          BN.Changed()
        end
      end
    end
  end)
end)

-- The point of the net that's closest to a place, and how far off that is. z: the height, when it's known: then a point on top of the cliff isn't one at its foot.
local function Close(net, x, y, z)
  local best, far

  for _, wide in ipairs({ 1, 3 }) do
    local cx, cy = floor(x / CELL), floor(y / CELL)

    for i = -wide, wide do
      for j = -wide, wide do
        for _, index in ipairs(net.grid[(cx + i) * 1000 + cy + j] or {}) do
          local this = sqrt((net.x[index] - x) ^ 2 + (net.y[index] - y) ^ 2) + (z and max(0, abs(net.z[index] - z) - 16) * 3 or 0)

          if not best or this < far then
            best, far = index, this
          end
        end
      end
    end

    if best and far < CELL then
      break
    end
  end

  return best, far
end

-- Does it know the ways around this spot?
function Ways.Knows(spot)
  local net = Net(spot.map)

  return net and (select(2, Close(net, spot.x, spot.y)) or 9999) < LOST or false
end

-- How much more a stretch costs than its yards: creatures far above your level, and guards of the other side. Dying takes the bonus of a contract.
local function Danger(net, index, level, foe)
  local cost = 1
  local above = net.who[index] - level - 5

  if above > 0 then
    cost = 1 + min(3, above * 0.25)
  end

  return net.side[index] == foe and max(cost, 5) or cost
end

-- The search: from one place to all others, the closest first. It only goes as far as somebody asks, and goes on from there the next time.

local function Push(heap, cost, index)
  local at = #heap + 1

  while at > 1 do
    local up = floor(at / 2)

    if heap[up][1] <= cost then
      break
    end

    heap[at] = heap[up]
    at = up
  end

  heap[at] = { cost, index }
end

local function Pop(heap)
  local top, last = heap[1], table.remove(heap)
  local count = #heap

  if count > 0 then
    local at = 1

    while true do
      local down = at * 2

      if down > count then
        break
      elseif down < count and heap[down + 1][1] < heap[down][1] then
        down = down + 1
      end

      if heap[down][1] >= last[1] then
        break
      end

      heap[at] = heap[down]
      at = down
    end

    heap[at] = last
  end

  return top[1], top[2]
end

-- the point that a spot belongs to, and how far off that is. For the fixed places of this addon it's known.
local function Place(net, x, y, z)
  local fixed = not z and BN.WAYS_AT[net.map] and BN.WAYS_AT[net.map][format("%d:%d", x, y)]

  if fixed then
    return fixed, sqrt((net.x[fixed] - x) ^ 2 + (net.y[fixed] - y) ^ 2)
  end

  return Close(net, x, y, z)
end

local trees = {}                        -- the last searches, the newest first

-- the search that begins at a place, and how far that lies off the net
local function Tree(map, x, y, z)
  local net = Net(map)

  if not net then
    return nil
  end

  local level, side = UnitLevel("player"), UnitFactionGroup("player")
  local root, off = Place(net, x, y, z)

  if not root then
    return nil
  end

  for index, tree in ipairs(trees) do
    if tree.net == net and tree.root == root and tree.level == level then
      if index > 1 then
        table.remove(trees, index)
        table.insert(trees, 1, tree)
      end

      return tree, off
    end
  end

  -- cost: what the way counts. yards: how long it is. back: the next point on the way to the place that all of this is about.
  local tree = { net = net, root = root, level = level, foe = side == "Alliance" and 2 or 1, cost = { [root] = 0 }, yards = { [root] = 0 }, back = {}, done = {}, heap = { { 0, root } } }

  table.insert(trees, 1, tree)
  trees[TREES + 1] = nil

  return tree, off
end

-- the next point that it's sure about, or nil when there's nothing left
local function Step(tree)
  local net, cost, yards, done, heap = tree.net, tree.cost, tree.yards, tree.done, tree.heap

  while heap[1] do
    local now, index = Pop(heap)

    if not done[index] then
      done[index] = true

      local list, here = net.to[index], Danger(net, index, tree.level, tree.foe)

      for at = 1, #list, 2 do
        local other = list[at]

        if not done[other] then
          local this = now + list[at + 1] * (here + Danger(net, other, tree.level, tree.foe)) / 2

          if not cost[other] or this < cost[other] then
            cost[other], yards[other], tree.back[other] = this, yards[index] + list[at + 1], index
            Push(heap, this, other)
          end
        end
      end

      return index
    end
  end
end

-- Goes on until it knows the way from this point. Returns the yards, or nil when there's none. most: farther than that doesn't matter, then it's nil, too.
local function Reach(tree, index, most)
  while not tree.done[index] do
    if most and tree.heap[1] and tree.heap[1][1] > most or not Step(tree) then
      return nil
    end
  end

  return tree.yards[index]
end

-- How many yards it is from one place to another, both on this continent: by road, or straight when you fly or they're close. nil: nobody can ride there, or it's farther than most.
function Ways.Yards(map, x1, y1, x2, y2, z1, most)
  local straight = BN.Yards(x1, y1, x2, y2)

  if Ways.Flies(map) or not Net(map) then
    return straight
  end

  local tree, away = Tree(map, x2, y2)
  local from, off = Close(Net(map), x1, y1, z1)

  if not tree or not from or from == tree.root then
    return straight
  end

  local yards = Reach(tree, from, most)

  return yards and max(straight, (yards + (off + away) * CROSS) * SHORT) or nil
end

local known = setmetatable({}, { __mode = "k" }) -- a spot -> its point of the net and how far off, so that it isn't looked for again and again

-- The same from you to a spot. One search from where you are answers it for all spots, so this is for whoever compares many of them.
function Ways.Ride(map, x, y, z, spot, most)
  local straight = BN.Yards(x, y, spot.x, spot.y)
  local net = not Ways.Flies(map) and Net(map)

  if not net or straight < NEAR then
    return straight
  end

  local tree, away = Tree(map, x, y, z)
  local to, off

  if known[spot] and known[spot][3] == spot.x and known[spot][4] == spot.y then
    to, off = known[spot][1], known[spot][2]
  else
    to, off = Place(net, spot.x, spot.y, spot.z)
    known[spot] = { to, off, spot.x, spot.y }
  end

  if not tree or not to or to == tree.root then
    return straight
  end

  local yards = Reach(tree, to, most)

  return yards and max(straight, (yards + (off + away) * CROSS) * SHORT) or nil
end

-- The waystone with the shortest ride to a spot. usable(stone): does this one count? Returns it and the yards. stones: the list
local attached, attachedFrom = {}, nil  -- the number of a waystone -> { its point, how far off }

function Ways.StoneNear(spot, stones, usable)
  local net = Net(spot.map)
  local tree, away

  if net then
    tree, away = Tree(spot.map, spot.x, spot.y, spot.z)
  end

  if not tree then
    return nil
  end

  if attachedFrom ~= stones then
    attached, attachedFrom = {}, stones
  end

  local wanted, best, far = {}, nil, nil
  local left = 0

  for _, stone in ipairs(stones) do
    if stone.map == spot.map and usable(stone) then
      local at = attached[stone]

      if not at then
        at = { Close(net, stone.x, stone.y) }
        attached[stone] = at
      end

      if at[1] then
        wanted[at[1]] = wanted[at[1]] or {}
        table.insert(wanted[at[1]], stone)
        left = left + 1
      end
    end
  end

  local function Look(index)
    for _, stone in ipairs(wanted[index] or {}) do
      local this = max(BN.Yards(spot.x, spot.y, stone.x, stone.y), (tree.yards[index] + (attached[stone][2] + away) * CROSS) * SHORT)
      -- a waystone in the middle of creatures that are far too strong is no shortcut
      local cost = tree.cost[index] + (attached[stone][2] + away) * CROSS

      if not best or cost < best.cost then
        best, far = { stone = stone, cost = cost }, this
      end

      left = left - 1
    end
  end

  for index in pairs(wanted) do
    if tree.done[index] then
      Look(index)
    end
  end

  -- The search goes from close to far. So once it's farther out than the best one, no better one can come.
  while left > 0 and tree.heap[1] and (not best or tree.heap[1][1] < best.cost) do
    local index = Step(tree)

    if index then
      Look(index)
    end
  end

  return best and best.stone or nil, far
end

-- Leading

-- how far a point lies beside the line from a to b, and how much of that line lies before it, from 0 to 1
local function Off(px, py, ax, ay, bx, by)
  local dx, dy = bx - ax, by - ay
  local long = dx * dx + dy * dy
  local part = long > 0 and max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / long)) or 0

  return sqrt((px - ax - part * dx) ^ 2 + (py - ay - part * dy) ^ 2), part
end

-- The road from here to a target: one point after the other, the first one is where you've been when it was made. at = the piece of it that you're on, from that point to the next one.
local function Road(net, x, y, z, map, target)
  local tree, away = Tree(map, target.x, target.y, target.z)
  local mine, off = Close(net, x, y, z)

  if not tree or not mine or mine == tree.root or off > LOST or away > LOST then
    return { straight = true }
  elseif not Reach(tree, mine) then
    return { straight = true, none = true }
  end

  local road = { x = { x }, y = { y }, z = { z or net.z[mine] }, lift = {}, at = 1 }
  local index, after = mine, tree.back[mine]

  -- the first point can lie behind you already
  if after and net.lift[mine] ~= after and BN.Yards(x, y, net.x[after], net.y[after]) < BN.Yards(net.x[mine], net.y[mine], net.x[after], net.y[after]) + 12 then
    index = after
  end

  while index do
    local count = #road.x + 1
    local further = tree.back[index]

    road.x[count], road.y[count], road.z[count] = net.x[index], net.y[index], net.z[index]
    road.lift[count] = further and net.lift[index] == further or nil
    index = further
  end

  road.x[#road.x + 1], road.y[#road.y + 1], road.z[#road.z + 1] = target.x, target.y, net.z[tree.root]

  -- the yards that are left from each point on, and how far all of it lies beside the straight line
  local left, beside, count = { [#road.x] = 0 }, 0, #road.x

  for this = count - 1, 1, -1 do
    left[this] = left[this + 1] + (road.lift[this] and LIFT or BN.Yards(road.x[this], road.y[this], road.x[this + 1], road.y[this + 1]))
    beside = road.lift[this] and 9999 or max(beside, (Off(road.x[this], road.y[this], x, y, target.x, target.y)))
  end

  road.left, road.beside, road.count = left, beside, count

  return road
end

local road, roadTo                      -- the one that you're on, and { map, x, y, flies, level } of its target
local roadAt = -99

-- which piece of the road you're on now, and how far beside it. It only looks a few pieces ahead and one back, so that a bend or a path below doesn't count.
local function Follow(x, y, z)
  local best, off, part

  for this = max(1, road.at - 1), min(road.count - 1, road.at + 5) do
    local away, along = Off(x, y, road.x[this], road.y[this], road.x[this + 1], road.y[this + 1])

    -- beyond a lift you're only when you're at its other end
    if road.lift[this] then
      if not z or abs(z - road.z[this]) <= abs(z - road.z[this + 1]) then
        if away < ON or away < (off or 9999) - 1 then
          best, off, part = this, away, 0
        end

        break
      end

      -- and then nothing before it counts any more
      best = nil
    -- at the end of one piece the next one counts
    elseif not best or away < off - 1 or best == this - 1 and part > 0.99 and away < off + 1 then
      best, off, part = this, away, along
    end
  end

  if not best then
    best, off, part = road.at, 9999, 0
  end

  return best, off, part
end

-- The last bit goes straight to the target, when the road there isn't much longer. The net is too coarse to know every fence, so close by only a long detour counts. Once that's decided it stays like
-- this, or he would turn back and forth.
local function Last(this, straight, yards)
  if roadTo.near then
    roadTo.near = straight < SIGHT + 80
  elseif straight < SIGHT then
    local lift = false

    for index = this, road.count do
      lift = lift or road.lift[index] or false
    end

    roadTo.near = not lift and (yards < straight * 1.35 + 60 or straight < SIGHT / 2 and yards < straight * 1.5 + ROUGH)
  end

  return roadTo.near
end

-- Where to point for a target: x and y, how many yards it still is, and nil when that's straight on. Otherwise "way": along the road, "road": the same, and it's a real detour around something, "up" or "down": you're at a lift.
-- "none": nobody can ride there.
function Ways.Aim(x, y, z, map, target)
  local straight = BN.Yards(x, y, target.x, target.y)
  local flies = Ways.Flies(map)
  local net = not flies and Net(map)

  if not net or straight < NEAR and not z then
    return target.x, target.y, straight
  end

  local level = UnitLevel("player")

  -- a new one when it's about another place, or you've left the road
  if not road or roadTo[1] ~= map or roadTo[2] ~= target.x or roadTo[3] ~= target.y or roadTo[4] ~= level then
    road, roadTo, roadAt = Road(net, x, y, z, map, target), { map, target.x, target.y, level }, GetTime()
  end

  local this, off, part

  if not road.straight then
    this, off, part = Follow(x, y, z)

    if off > LEFT_IT and GetTime() - roadAt > KEEPS then
      local fresh = Road(net, x, y, z, map, target)
      local still = off + road.left[this] - part * (road.left[this] - road.left[this + 1])

      roadAt = GetTime()

      if off > LOST or fresh.straight and not fresh.none or fresh.left and fresh.left[1] < still * BETTER - SAVES then
        road = fresh

        if not road.straight then
          this, off, part = Follow(x, y, z)
        end
      end
    end
  elseif GetTime() - roadAt > 5 then
    road, roadAt = Road(net, x, y, z, map, target), GetTime()

    if not road.straight then
      this, off, part = Follow(x, y, z)
    end
  end

  if road.straight then
    return target.x, target.y, straight, road.none and straight > NEAR and "none" or nil
  end

  road.at = this

  local piece = road.left[this] - road.left[this + 1]
  local yards = max(straight, off + road.left[this] - part * piece)

  if road.lift[this] and not roadTo.near then
    return road.x[this], road.y[this], yards, road.z[this + 1] < road.z[this] and "down" or "up"
  elseif Last(this, straight, yards) then
    return target.x, target.y, straight
  elseif road.beside < BESIDE * 2 then
    return target.x, target.y, straight
  end

  -- The farthest point ahead to which the way is still a straight line. He never points back at one that's done with.
  local to = max(this + 1, road.to or 0)

  while to < road.count and not road.lift[to] and BN.Yards(x, y, road.x[to], road.y[to]) < ON do
    to = to + 1
  end

  local first = to

  while to < road.count and not road.lift[to] and road.left[this + 1] - road.left[to] < AHEAD do
    local fine = true

    for between = first, to do
      fine = fine and (Off(road.x[between], road.y[between], x, y, road.x[to + 1], road.y[to + 1])) <= BESIDE
    end

    if not fine then
      break
    end

    to = to + 1
  end

  road.to = to

  return road.x[to], road.y[to], yards, yards > straight * DETOUR + 60 and "road" or "way"
end

-- The whole way that's left, for a map: x, y, x, y, ... from here to the target, or nil when it's a straight line
function Ways.Line(x, y, z, map, target)
  local _, _, _, how = Ways.Aim(x, y, z, map, target)

  if not how or how == "none" then
    return nil
  end

  local list = { x, y }

  for index = road.at + 1, road.count do
    list[#list + 1], list[#list + 2] = road.x[index], road.y[index]
  end

  return list
end
