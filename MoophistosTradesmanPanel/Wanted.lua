-- How much builds want a tome. Players publish their builds in Ebonhold's Echo journal, and the server sends all of them to whoever asks. This
-- counts in how many of them each tome is. One that many builds want is worth something, even when somebody gives it away for a copper, and one
-- that no build has in it isn't, whatever it's up for.

local _, TP = ...

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local Part, Call = TP.Part, TP.Call

local GOLD = 10000
local OLD = 3 * 86400                   -- seconds until the builds are counted again
local AGAIN = 600                       -- and until the server is asked again when no answer has come
local ANSWER = 40                       -- seconds that an answer may take. It's long, because there are many builds.
local LEAST, FEW = 10, 6                -- builds that are needed to say anything, and those of one class to say something about that class
local SAME = 3                          -- somebody who has published many counts so many times
local REAL = TP.LITTLE                  -- what usually costs less than this is given away, so that price says nothing
local STEPS = 10                        -- so many tomes with a real price make a scale
local TOP = 0.9                         -- the few most expensive ones aren't a measure for others
local PLAIN = { 0.15, 0.3, 0.7, 1.4, 3 }                    -- without a scale: hours of farming for the most wanted one of each quality
local LEASTWORTH = 10 * GOLD            -- and for one that hardly anybody wants
local ROOM = 4                          -- so many sellers don't make it any cheaper

local askedAt, asking = -AGAIN, false
local places, placesFrom = {}, nil      -- item -> how much more it's wanted than others, from 0 to 1
local scale, scaleAt = {}, -9

-- { at, count: how many builds, classes = { MAGE = 30, ... }, tomes = { [item] = { builds, class that wants it most, builds of that class,
-- weight } } }
local function Data()
  local data = TP.realm.wanted

  return type(data) == "table" and type(data.tomes) == "table" and type(data.classes) == "table" and (tonumber(data.count) or 0) >= LEAST
    and data or nil
end

-- Counts the builds of a list. An Echo that a build refuses doesn't count. One that a build wants up to five times weighs up to twice as much as
-- one that it wants once.
local function Count(list)
  local count, classes, all, tomes, authors = 0, {}, {}, {}, {}

  for _, build in ipairs(list) do
    local real = type(build) == "table" and type(build.echoes) == "table" and #build.echoes > 0
    local author = real and tostring(build.author or "")

    if real and author ~= "" then
      authors[author] = (authors[author] or 0) + 1
    end

    if real and (authors[author] or 0) <= SAME then
      local class = type(build.class) == "string" and build.class or "?"
      local items, times = TP.TomesFor(build.echoes)

      count, classes[class] = count + 1, (classes[class] or 0) + 1

      for _, item in ipairs(items) do
        local one = all[item] or { sum = 0, by = {}, weight = 0 }

        all[item] = one
        one.sum, one.by[class] = one.sum + 1, (one.by[class] or 0) + 1
        one.weight = one.weight + 1 + (min(times[item], 5) - 1) / 4
      end
    end
  end

  for item, one in pairs(all) do
    local best, share

    for class, number in pairs(one.by) do
      local part = number / classes[class]

      if classes[class] >= FEW and (not best or part > share or part == share and class < best) then
        best, share = class, part
      end
    end

    tomes[item] = { one.sum, best or false, best and one.by[best] or 0, one.weight }
  end

  return { at = time(), count = count, classes = classes, tomes = tomes }
end

-- Asks for the builds of all classes, when the last count is some days old. What the Echo journal has loaded can be those of one class only, so
-- only a new list with several classes counts.
function TP.CountBuilds()
  local service, data = Part("PerkService"), Data()

  if asking or data and time() - (data.at or 0) < OLD and time() >= (data.at or 0) or GetTime() - askedAt < AGAIN or type(service) ~= "table"
    or type(service.RequestSharedEchoLoadouts) ~= "function" or type(service.GetSharedEchoLoadouts) ~= "function" or #TP.Tomes() == 0 then
    return
  end

  local before = Call(service.GetSharedEchoLoadouts)

  asking, askedAt = true, GetTime()
  Call(service.RequestSharedEchoLoadouts, "")
  TP.Wait(ANSWER, function()
    local now = Call(service.GetSharedEchoLoadouts)

    if type(now) == "table" and now ~= before then
      return true
    end
  end, function(there)
    local list = there and Call(service.GetSharedEchoLoadouts)
    local fresh = type(list) == "table" and Count(list)
    local classes = 0

    for _ in pairs(fresh and fresh.classes or {}) do
      classes = classes + 1
    end

    asking = false

    if fresh and fresh.count >= LEAST and classes > 2 then
      TP.realm.wanted, placesFrom = fresh, nil
      TP.Turn()
    end

    TP.Changed()
  end)
end

-- is the count still on its way?
function TP.Counting()
  return asking and not Data()
end

-- how much more each one is wanted than the others: 1 for the most wanted one
local function Places(data)
  if placesFrom == data then
    return places
  end

  local list = {}

  places, placesFrom = {}, data

  for _, one in pairs(data.tomes) do
    list[#list + 1] = one[4] or one[1]
  end

  table.sort(list)

  local last = {}                       -- weight -> the last place in the row that has it

  for index, weight in ipairs(list) do
    last[weight] = index
  end

  for item, one in pairs(data.tomes) do
    places[item] = last[one[4] or one[1]] / #list
  end

  return places
end

-- In how many builds a tome is: { count, of: how many builds there are, place: from 0 to 1, class: who wants it most, share: how many of those builds
-- have it, from 0 to 1 }. nil for something that isn't a tome, and as long as nobody has counted.
function TP.Wanted(item)
  local data = TP.Tome(item) and Data()
  local one = data and data.tomes[tonumber(item)]

  if not data then
    return nil
  elseif not one then
    return { count = 0, of = data.count, place = 0 }
  end

  local class = one[2] or nil

  return { count = one[1], of = data.count, place = Places(data)[tonumber(item)] or 0, class = class, share = class and one[3] / data.classes[class] or nil }
end

-- What tomes really cost on this realm, the cheapest first. Without those that are given away, and those that a boss always drops.
local function Scale()
  if GetTime() - scaleAt > 5 then
    scale, scaleAt = {}, GetTime()

    for _, tome in ipairs(TP.Tomes()) do
      local price = TP.Price(tostring(tome.item))
      local kind = price and price.usual and price.usual >= REAL and TP.Worth(tome.item)

      if kind == "rare" or kind == "world" then
        scale[#scale + 1] = price.usual
      end
    end

    table.sort(scale)
  end

  return scale
end

-- it's an estimate, so two digits say enough: 3,582g is about 3,600g
local function Rough(copper)
  local step = 10 ^ max(0, floor(math.log10(copper)) - 1)

  return floor(copper / step + 0.5) * step
end

-- What a tome is worth by how many builds want it, in copper. The realm's own prices are the measure: one that's wanted more than eight of ten
-- others is worth what a tome costs that is more expensive than eight of ten. But never more than it takes to get it yourself, see TP.Effort.
-- sellers: how many have one up, because many of them make it cheaper. Returns 0 for one that no build wants, and nil when nobody has counted.
-- Also returns TP.Wanted(item).
function TP.TomeWorth(item, sellers)
  local wanted = TP.Wanted(item)

  if not wanted or wanted.count == 0 then
    return wanted and 0 or nil, wanted
  end

  local steps, _, drop = Scale(), TP.Worth(item)
  local copper = #steps >= STEPS and steps[max(1, ceil(wanted.place * TOP * #steps))]
    or (PLAIN[TP.Tome(item).quality] or PLAIN[3]) * TP.HOUR * max(wanted.place * wanted.place, 0.05)

  if drop then
    copper = min(copper, (select(2, TP.Effort(drop))))
  end

  return Rough(max(LEASTWORTH, copper * min(1, ROOM / max(1, sellers or 1)))), wanted
end

-- "34 of 187 builds want it"
function TP.WantedWords(wanted)
  return wanted.count == 0 and "no build wants it" or format("%d of %d builds %s it", wanted.count, wanted.of, wanted.count == 1 and "wants" or "want")
end

-- "61% of the Mage builds", or nil when no class stands out
function TP.WantedBy(wanted)
  local name = wanted.class and (LOCALIZED_CLASS_NAMES_MALE[wanted.class] or wanted.class)

  return name and wanted.share >= 0.15 and format("%d%% of the %s builds", floor(wanted.share * 100 + 0.5), name) or nil
end
