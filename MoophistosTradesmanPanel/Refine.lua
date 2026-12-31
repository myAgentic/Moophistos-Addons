-- Raw materials against what's made of them: ore and bars, cloth and bolts, scraps and leather, motes and primals, and every recipe that one of your characters knows. What it costs, what's left of the price after the
-- auction house's fee, and how many have really sold in the last 24 hours (Sold.lua). PageRefine.lua shows it. It only works with Moophisto's own key, see TP.Tester.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, gmatch, match = string.format, string.gmatch, string.match

-- what comes out, x how many, : what goes in * how many. What one of your characters can make counts with the numbers that the game itself has shown.
local STEPS = {
  { "Mining", "2840:2770*1 3576:2771*1 2841x2:2840*1,3576*1 2842:2775*1 3575:2772*1 3577:2776*1 3859:3575*1,3857*1 3860:3858*1 6037:7911*1 12359:10620*1 11371:11370*8 23445:23424*2 23446:23425*2 23447:23427*2 23449:23426*2 "
    .. "23448:23445*3,23447*2 23573:23446*10 36916:36909*1 36913:36912*2 41163:36910*2" },
  { "Tailoring", "2996:2589*2 2997:2592*3 4305:4306*4 4339:4338*4 14048:14047*4 21840:21877*5 41510:33470*5" },
  { "Leatherworking", "2318:2934*3 2319:2318*4 4234:2319*5 4304:4234*6 8170:4304*6 21887:25649*5 23793:21887*5 33568:33567*5 38425:33568*6" },
  { "Anybody, with a right-click", "22451:22572*10 22452:22573*10 21884:22574*10 21886:22575*10 22457:22576*10 22456:22577*10 21885:22578*10 35623:37700*10 35624:37701*10 36860:37702*10 35625:37704*10 35627:37703*10 35622:37705*10 "
    .. "10939:10938*3 11082:10998*3 11135:11134*3 11175:11174*3 16203:16202*3 22446:22447*3 34055:34056*3 34052:34053*3" },
}

local Refine = {}

TP.Refine = Refine

-- Is this Moophisto himself? Bull Necessities by Moophisto has his key and checks it.
function TP.Tester()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.Tester) == "function" and suite.Tester() == true
end

local function Set()
  if type(TP.realm.refine) ~= "table" then
    TP.realm.refine = {}
  end

  local set = TP.realm.refine

  set.profit, set.sold, set.want = tonumber(set.profit) or 50, tonumber(set.sold) or 100, tonumber(set.want) or 200

  return set
end

Refine.Set = Set

-- Every way to make something: { item, count = how many come out, parts = { { item, how many }, ... }, how = the profession, who = which of your characters can do it }
local function Ways()
  local ways, known = {}, {}

  local function Add(item, count, parts, how, who)
    local id = item .. ":"

    for _, part in ipairs(parts) do
      id = id .. part[1] .. ","
    end

    if not item or item == 0 or count <= 0 or not parts[1] then
      return
    elseif known[id] then
      known[id].who = known[id].who or who
      return
    end

    known[id] = { item = item, count = count, parts = parts, how = how, who = who }
    ways[#ways + 1] = known[id]
  end

  local function Parts(text)
    local parts = {}

    for id, need in gmatch(text or "", "(%d+)%*(%d+)") do
      parts[#parts + 1] = { tonumber(id), tonumber(need) }
    end

    return parts
  end

  for name, person in pairs(TP.realm.people) do
    for trade, book in pairs(type(person) == "table" and type(person.crafts) == "table" and person.crafts or {}) do
      for _, text in pairs(type(book) == "table" and type(book.list) == "table" and book.list or {}) do
        local item, low, high, _, parts = match(tostring(text), "^(%d+)|(%d+)|(%d+)|([^|]*)|([^|]*)|")

        if item then
          Add(tonumber(item), (tonumber(low) + tonumber(high)) / 2, Parts(parts), type(book.title) == "string" and book.title or trade, name)
        end
      end
    end
  end

  for index, trade in ipairs(STEPS) do
    for item, count, parts in gmatch(trade[2], "(%d+)x?(%d*):(%S+)") do
      Add(tonumber(item), tonumber(count) or 1, Parts(parts), trade[1], index == #STEPS and TP.name or nil)
    end
  end

  return ways
end

-- What comes out of it with the prices of right now: the same with cost, price, real = that's what it really sells for, net = what's left for all that comes out, profit, percent, sold = in 24 hours, and
-- fits. most: number of a raw material -> the most that one of them may cost, so that the profit is still big enough.
local function Look(way)
  local set = Set()
  local cost, one = 0, { way = way, item = way.item, most = {}, raw = way.parts[1][1] }

  for _, part in ipairs(way.parts) do
    local each, vendor = TP.MaterialCost(part[1])

    if not each then
      one.unknown = part[1]
      return one
    end

    cost = cost + each * part[2]
    part[3], part[4] = each, vendor
  end

  local key = tostring(way.item)
  local real = TP.Really(key)
  local price = real and real.price or TP.Costs(key)

  one.cost, one.sold, one.price, one.real = cost, real and real.day or 0, price, real

  if not price or cost <= 0 then
    one.unknown = way.item
    return one
  end

  one.net = TP.Net(price * way.count)
  one.profit, one.percent = one.net - cost, (one.net - cost) / cost * 100
  one.fits = one.percent >= set.profit and one.sold >= set.sold

  -- so much may all of it cost together. What a vendor has always costs the same, and the others share the rest like they do now.
  local all, fixed = one.net / (1 + set.profit / 100), 0

  for _, part in ipairs(way.parts) do
    fixed = fixed + (part[4] and part[3] * part[2] or 0)
  end

  for _, part in ipairs(way.parts) do
    if not part[4] and cost > fixed and all > fixed then
      one.most[part[1]] = floor(part[3] * (all - fixed) / (cost - fixed))
    end
  end

  return one
end

-- The list, the best one first. all: also those that don't fit, or whose price nobody knows. mine: only what one of your characters can make.
function Refine.List(all, mine)
  local list = {}

  for _, way in ipairs(Ways()) do
    local one = (way.who or not mine) and Look(way)

    if one and (one.fits or all) then
      list[#list + 1] = one
    end
  end

  table.sort(list, function(a, b)
    if (a.fits or false) ~= (b.fits or false) then
      return a.fits or false
    elseif (a.unknown == nil) ~= (b.unknown == nil) then
      return a.unknown == nil
    elseif (a.percent or 0) ~= (b.percent or 0) then
      return (a.percent or 0) > (b.percent or 0)
    end

    return a.item * 1000000 + a.raw < b.item * 1000000 + b.raw
  end)

  return list
end

-- Lies in wait for the raw materials of these: whatever costs less than its share gets bought with one click each, like with every lasso. Returns how many kinds.
function Refine.Snipe(list)
  local most, count = {}, 0

  for _, one in ipairs(list) do
    for item, copper in pairs(one.most) do
      most[item] = max(most[item] or 0, copper)
    end
  end

  for item, copper in pairs(most) do
    local name = GetItemInfo(item)
    local ware = name and TP.WareLasso(name)

    -- what a contract of yours waits for keeps its own lasso
    if name and copper > 0 and (not ware or ware.refine) then
      TP.SetWare(name, copper, Set().want, nil, true)
      count = count + 1
    end
  end

  return count
end

-- the lassos that come from here: { { name, ware }, ... }
function Refine.Snipes()
  local list = {}

  for name, ware in pairs(TP.me.wares) do
    if ware.refine then
      list[#list + 1] = { name = name, ware = ware }
    end
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list
end

function Refine.Stop(name)
  for _, one in ipairs(Refine.Snipes()) do
    if not name or one.name == name then
      TP.SetWare(one.name)
    end
  end
end
