-- The steps for what's in the queue: what to take out of the banks, what to buy, and what to make first. A player's wish. When a bar is missing, it looks for ore in your bags and banks before it's about the
-- auction house, and there it takes what's cheaper: the bar, or the ore for it. The same goes for cloth and bolts, leather, pigments and inks, and for parts that are made of parts.
--
-- Only recipes that this character knows count, and none with a cooldown, because that's yours to spend. Whoever wants it another way says so for each thing: make it, or buy it.

local _, TP = ...

local ceil, floor, huge, max, min = math.ceil, math.floor, math.huge, math.max, math.min
local format = string.format

local DEEP = 5                          -- a part of a part of a part
local PLACES = { "made", "bags", "banks", "mail" }

-- { [number] = "make" or "buy" }: what you've decided about a thing yourself
local function Picks()
  return TP.lists.planpick
end

-- the recipes of yours that make a thing and can be made as often as one likes
local function Makers(id)
  local list = {}

  for _, recipe in ipairs(TP.opt.makeparts and TP.MakersOf(id) or {}) do
    if not TP.IsSlow(recipe.spell) and not TP.Cooldown(recipe.spell) then
      list[#list + 1] = recipe
    end
  end

  return list
end

-- What a plan knows while it's made: pool = number -> { made, bags, banks, mail }, how much of a thing is still there. fetch, mail and buy: number -> how many. order: { { recipe, how often }, ... } one after the
-- other, what makes a part before what needs it. path: what it's just looking for, so that nothing is made out of itself.

local function Pool(plan, id)
  local one = plan.pool[id]

  if not one then
    local have, stored = TP.Have(id)
    local name = TP.Thing(tostring(id))

    one = { made = 0, bags = have, banks = stored, mail = name and TP.Coming(name) or 0 }
    plan.pool[id] = one
  end

  return one
end

-- Does what's there cover so many of a thing, perhaps by making it? left: number -> what of it is still there. It's only changed when the answer is yes.
local function Covers(plan, left, id, count, deep, path)
  local there = left[id]

  if not there then
    local one = Pool(plan, id)

    there = one.made + one.bags + one.banks + one.mail
  end

  if there >= count then
    left[id] = there - count
    return true
  elseif deep <= 0 or path[id] or Picks()[id] == "buy" then
    return false
  end

  path[id] = true

  for _, recipe in ipairs(Makers(id)) do
    local try, times, fine = {}, ceil((count - there) / recipe.low), true

    for item, many in pairs(left) do
      try[item] = many
    end

    try[id] = 0

    for _, part in ipairs(recipe.parts) do
      fine = fine and Covers(plan, try, part[1], part[2] * times, deep - 1, path)
    end

    if fine then
      for item, many in pairs(try) do
        left[item] = many
      end

      left[id] = (left[id] or 0) + there + times * recipe.low - count
      path[id] = nil

      return true
    end
  end

  path[id] = nil

  return false
end

-- how often a recipe can be made out of what's there, so often at most
local function Often(plan, recipe, most, deep, path)
  local low, high = 0, most

  while low < high do
    local try, left, fine = ceil((low + high) / 2), {}, true

    for _, part in ipairs(recipe.parts) do
      fine = fine and Covers(plan, left, part[1], part[2] * try, deep, path)
    end

    if fine then
      low = try
    else
      high = try - 1
    end
  end

  return low
end

-- What one piece of a thing costs when nothing of it is there: bought, or made out of what's bought. nil when nobody knows. Also returns whether that's the last word: it isn't when something was in its own way.
local function Cheapest(plan, id, deep, path)
  local known = plan.costs[id]

  if known ~= nil then
    return known or nil, true
  end

  local best, sure = TP.MaterialCost(id), true

  if deep <= 0 or path[id] then
    return best, false
  end

  path[id] = true

  for _, recipe in ipairs(Makers(id)) do
    local sum = 0

    for _, part in ipairs(recipe.parts) do
      local cost, fine = Cheapest(plan, part[1], deep - 1, path)

      sure = sure and fine
      sum = sum and cost and sum + cost * part[2] or nil
    end

    sum = sum and sum / recipe.low
    best = sum and best and min(sum, best) or best or sum
  end

  path[id] = nil

  if sure then
    plan.costs[id] = best or false
  end

  return best, sure
end

-- what making one piece costs, whatever buying it costs
local function MakingCost(plan, recipe)
  local sum = 0

  for _, part in ipairs(recipe.parts) do
    local cost = (Cheapest(plan, part[1], DEEP - 1, { [recipe.item] = true }))

    if not cost then
      return nil
    end

    sum = sum + cost * part[2]
  end

  return sum / recipe.low
end

local Get

local function Make(plan, recipe, times, deep, path)
  for _, part in ipairs(recipe.parts) do
    Get(plan, part[1], part[2] * times, deep, path)
  end

  plan.order[#plan.order + 1] = { recipe, times }
end

-- makes a part, and what's left over of it stays there. Returns how many are still missing.
local function MakePart(plan, recipe, times, count, deep, path)
  local id = recipe.item

  path[id] = true
  Make(plan, recipe, times, deep - 1, path)
  path[id] = nil
  count = count - times * recipe.low

  if count < 0 then
    Pool(plan, id).made = Pool(plan, id).made - count
  end

  return max(0, count)
end

function Get(plan, id, count, deep, path)
  local one, pick = Pool(plan, id), Picks()[id]

  for _, place in ipairs(PLACES) do
    local use = min(one[place], count)

    if use > 0 then
      one[place], count = one[place] - use, count - use

      if place == "banks" then
        plan.fetch[id] = (plan.fetch[id] or 0) + use
      elseif place == "mail" then
        plan.mail[id] = (plan.mail[id] or 0) + use
      end
    end
  end

  if count <= 0 then
    return
  end

  local makers = deep > 0 and not path[id] and pick ~= "buy" and Makers(id) or {}

  -- first out of what you have
  for _, recipe in ipairs(makers) do
    path[id] = true

    local times = Often(plan, recipe, ceil(count / recipe.low), deep - 1, path)

    path[id] = nil

    if times > 0 then
      plan.own[id] = (plan.own[id] or 0) + min(count, times * recipe.low)
      count = MakePart(plan, recipe, times, count, deep, path)
    end

    if count <= 0 then
      return
    end
  end

  -- the rest costs something: the thing itself, or what it's made of?
  local price = TP.MaterialCost(id)
  local best, cost = nil, nil

  for _, recipe in ipairs(makers) do
    local sum = MakingCost(plan, recipe)

    if sum and (not cost or sum < cost) or not best and not sum then
      best, cost = recipe, sum
    end
  end

  if best and (pick == "make" or cost and (not price or cost < price)) then
    plan.why[id] = { price = price, cost = cost, count = (plan.why[id] and plan.why[id].count or 0) + count, made = true, pick = pick }
    MakePart(plan, best, ceil(count / best.low), count, deep, path)
  else
    plan.why[id] = { price = price, cost = cost, count = (plan.why[id] and plan.why[id].count or 0) + count, other = best or pick == "buy" and TP.MakersOf(id)[1] or nil, pick = pick }
    plan.buy[id] = (plan.buy[id] or 0) + count
  end
end

-- can all of it be made in this order, with what's in the bags, what comes out of the banks and the mail, and what's bought?
local function Works(plan, list)
  local bags = {}

  for _, one in ipairs(list) do
    for _, part in ipairs(one[1].parts) do
      local id = part[1]

      bags[id] = (bags[id] or TP.Have(id) + (plan.fetch[id] or 0) + (plan.mail[id] or 0) + (plan.buy[id] or 0)) - part[2] * one[2]

      if bags[id] < 0 then
        return false
      end
    end

    local item = one[1].item

    if item then
      bags[item] = (bags[item] or TP.Have(item) + (plan.fetch[item] or 0) + (plan.mail[item] or 0) + (plan.buy[item] or 0)) + floor(one[2] * TP.Average(one[1]))
    end
  end

  return true
end

-- Each recipe only once, all of its times together. That's shorter to read and quicker to do. It isn't possible when two things can be made out of each other, then it stays as it is.
local function Sorted(plan)
  local list, seen, by, times = {}, {}, {}, {}

  for _, one in ipairs(plan.order) do
    local item = one[1].item

    times[one[1]] = (times[one[1]] or 0) + one[2]

    if item then
      by[item] = by[item] or {}
      table.insert(by[item], one[1])
    end
  end

  local function Visit(recipe)
    if seen[recipe] then
      return
    end

    seen[recipe] = true

    for _, part in ipairs(recipe.parts) do
      for _, maker in ipairs(by[part[1]] or {}) do
        Visit(maker)
      end
    end

    list[#list + 1] = { recipe, times[recipe] }
  end

  for _, one in ipairs(plan.order) do
    Visit(one[1])
  end

  return Works(plan, list) and list or plan.order
end

local function ByName(a, b)
  return a.name < b.name
end

-- goals: { { recipe, count }, ... }. Returns { steps, fetch, mail, buy, make, cost, unknown }. A step is { kind = "fetch", "mail", "buy" or "make", id, name, count, price, vendor, recipe, goal, why, own }: price for
-- one piece, goal = it's in the queue itself, why = { price, cost, made, other, pick } about making it or buying it, own = so many of them come out of what you have.
function TP.Plan(goals)
  local plan = { pool = {}, costs = {}, fetch = {}, mail = {}, buy = {}, own = {}, why = {}, order = {}, goal = {} }
  local makes, seen = {}, {}

  for _, goal in ipairs(goals) do
    if goal.recipe.item then
      makes[goal.recipe.item] = goal
    end

    plan.goal[goal.recipe] = (plan.goal[goal.recipe] or 0) + goal.count
  end

  -- a thing in the queue that another one there needs comes first, and then it's there for that one
  local function Do(goal)
    if seen[goal] then
      return
    end

    seen[goal] = true

    for _, part in ipairs(goal.recipe.parts) do
      if makes[part[1]] then
        Do(makes[part[1]])
      end
    end

    Make(plan, goal.recipe, goal.count, DEEP, goal.recipe.item and { [goal.recipe.item] = true } or {})

    if goal.recipe.item then
      local one = Pool(plan, goal.recipe.item)

      one.made = one.made + floor(goal.count * TP.Average(goal.recipe))
    end
  end

  for _, goal in ipairs(goals) do
    Do(goal)
  end

  local out = { steps = {}, fetch = plan.fetch, mail = plan.mail, buy = {}, make = {}, cost = 0, unknown = false }

  local function Things(kind, from)
    local list = {}

    for id, count in pairs(from) do
      local price, vendor = TP.MaterialCost(id)

      list[#list + 1] = { kind = kind, id = id, name = TP.Thing(tostring(id)) or "Item " .. id, count = count, price = price, vendor = vendor, why = plan.why[id] }
    end

    table.sort(list, ByName)

    for _, step in ipairs(list) do
      out.steps[#out.steps + 1] = step
    end

    return list
  end

  Things("fetch", plan.fetch)
  Things("mail", plan.mail)
  out.buy = Things("buy", plan.buy)

  for _, step in ipairs(out.buy) do
    out.cost, out.unknown = out.cost + (step.price or 0) * step.count, out.unknown or not step.price
  end

  for _, one in ipairs(Sorted(plan)) do
    local recipe = one[1]
    local step = { kind = "make", id = recipe.item, name = recipe.item and TP.Thing(tostring(recipe.item)) or recipe.name, count = one[2], recipe = recipe, goal = plan.goal[recipe] ~= nil, why = recipe.item and not plan.goal[recipe] and plan.why[recipe.item] or nil,
      own = recipe.item and plan.own[recipe.item] or nil }

    out.make[#out.make + 1], out.steps[#out.steps + 1] = step, step
  end

  return out
end

local plans, plansAt = nil, nil

-- the one for the queue
function TP.QueuePlan()
  if plansAt ~= TP.turn or not plans then
    local goals = {}

    for _, one in ipairs(TP.Queue()) do
      goals[#goals + 1] = { recipe = one.recipe, count = one.count }
    end

    plans, plansAt = TP.Plan(goals), TP.turn
  end

  return plans
end

-- everything that the steps use up, also what comes out of one step and goes into the next: number -> how many
function TP.QueueUses()
  local plan = TP.QueuePlan()

  if not plan.uses then
    plan.uses = {}

    for _, step in ipairs(plan.make) do
      for _, part in ipairs(step.recipe.parts) do
        plan.uses[part[1]] = (plan.uses[part[1]] or 0) + part[2] * step.count
      end
    end
  end

  return plan.uses
end

-- What all of the steps begin with, that's what one can farm: { { id, name, need }, ... }. Not what comes out of one of them.
function TP.QueueStuff()
  local made, list = {}, {}

  for _, step in ipairs(TP.QueuePlan().make) do
    made[step.id or 0] = true
  end

  for id, count in pairs(TP.QueueUses()) do
    if not made[id] then
      list[#list + 1] = { id = id, name = TP.Thing(tostring(id)) or "Item " .. id, need = count }
    end
  end

  table.sort(list, ByName)

  return list
end

local FRESH = 600                       -- a price from so many seconds ago is good enough to compare
local MORE = 1.5                        -- a piece may cost so many times what the cheapest one does

-- The most that one piece of a material may cost at the auction house. What it usually costs counts, when that's known, so that a day with only dear ones doesn't make them fair, and never more than a vendor wants for it.
-- price: what it costs right now, as far as anybody knows. nil when nobody knows anything.
function TP.FairMost(id, price)
  local usual, vendor = TP.Usual(tostring(id)), TP.AtVendors(id)
  local from = usual and price and min(usual, price) or usual or price

  return from and min(ceil(from * MORE), vendor or huge) or nil
end

-- what the steps want from the auction house, for Basket.lua: { { name, left, most }, ... }
function TP.PlanWants()
  local list = {}

  for _, step in ipairs(TP.QueuePlan().buy) do
    if not step.vendor then
      list[#list + 1] = { name = step.name, left = step.count, most = TP.FairMost(step.id, step.price) }
    end
  end

  return list
end

-- The names of everything whose price decides between making and buying, as far as nobody has looked at it just now: what's missing, and what that could be made of
function TP.PlanNames()
  local list, seen = {}, {}

  local function Add(id, deep)
    local name = TP.Thing(tostring(id))

    if seen[id] or not name then
      return
    end

    seen[id] = true

    if not TP.AtVendors(id) and time() - TP.CheckedAt(tostring(id)) > FRESH then
      list[#list + 1] = name
    end

    for _, recipe in ipairs(deep > 0 and TP.PlanPicked(id) ~= "buy" and Makers(id) or {}) do
      for _, part in ipairs(recipe.parts) do
        Add(part[1], deep - 1)
      end
    end
  end

  local plan = TP.QueuePlan()

  for _, step in ipairs(plan.buy) do
    Add(step.id, 2)
  end

  for _, step in ipairs(plan.make) do
    if step.why then
      Add(step.id, 2)
    end
  end

  return list
end

-- What you've decided about a thing: "make", "buy", or nil for whatever is cheaper
function TP.PlanPick(id, how)
  Picks()[id] = how
  TP.Turn()
end

function TP.PlanPicked(id)
  return Picks()[id]
end

-- "10 Copper Bar, 2 Weak Flux": what goes into so many of a recipe
function TP.PartsWords(recipe, times)
  local words = {}

  for index, part in ipairs(recipe.parts) do
    words[index] = format("%d %s", part[2] * times, TP.Thing(tostring(part[1])) or "?")
  end

  return table.concat(words, ", ")
end
