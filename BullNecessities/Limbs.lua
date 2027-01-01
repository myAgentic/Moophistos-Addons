-- The skill tree as whole branches. Ebonhold's tree is a web of hundreds of small nodes, and what one has missed hides somewhere on a side twig. Here
-- all that grows together is one branch with one end, and that end stands for everything on it: the way there and all of the twigs beside it. One
-- click on it picks whatever is still missing. Ashes and shards, Soul Essence and Artisan Souls are kept apart, and the Endless nodes, too.
-- Nothing is bought by picking, see Chosen.lua, and "Max all" asks before it buys.

local _, BN = ...

local Tree = BN.Tree
local max, min = math.max, math.min
local format, gsub, match, sub = string.format, string.gsub, string.match, string.sub
local insert, remove = table.insert, table.remove

local LONG = 7                          -- a side branch of so many nodes is one of its own, a shorter one belongs to the branch that it grows out of
local SMALL, NEAR = 2, 270              -- branches of so few nodes that lie this close to each other are one
local SEND = 1500                       -- steps that are bought at once
local TITLE, LETTERS = 3, 46            -- so many names are enough for one branch, and so many letters
local MANY = 999                        -- ranks of an Endless one that are counted

-- what belongs together, and in this order
local KINDS = {
  { "soul", "Ashes and shards", { ash = true, shard = true } },
  { "essence", "Soul Essence", { essence = true } },
  { "artisan", "Artisan Souls", { artisan = true } },
}

Tree.KINDS = KINDS

-- each currency has a color of its own, on the map and in words
Tree.MONEY = { ash = { 1, 0.78, 0.35 }, shard = { 0.45, 0.76, 1 }, essence = { 0.82, 0.5, 1 }, artisan = { 0.5, 0.9, 0.55 } }

local kinds = {}

for _, one in ipairs(KINDS) do
  kinds[one[1]] = one[3]
end

local made, madeOf = {}, nil            -- the branches of each kind, and of how many nodes they've been made
local states = {}                       -- kind -> { mark, list }: how far each branch is

-- the numbers that Ebonhold's tree has for the classes
Tree.CLASS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

-- The same thing comes many times on one branch, with "(Rank 3)" or "Milestone" behind it
local function Family(name)
  name = gsub(gsub(name, " %(Rank %d+%)$", ""), " Milestone$", "")

  return name
end

-- "Essence of Might" is only "Might" where there's no room
local function Brief(name)
  return (gsub(name, "^Essence of ", ""))
end

-- "2.1M ashes, 340 shards", each in its own color
function Tree.Priced(cost)
  local parts = {}

  for _, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
    if (cost[currency] or 0) > 0 then
      local color = Tree.MONEY[currency]

      parts[#parts + 1] = format("|cff%02x%02x%02x%s %s|r", color[1] * 255, color[2] * 255, color[3] * 255, BN.Short(cost[currency]), BN.Tongue(Tree.Currency(currency, cost[currency])))
    end
  end

  return table.concat(parts, ", ")
end

-- one that can be bought with a click of ours: no star of a class, no choice between several, and none that never ends
local function Plain(bridge, node)
  local button = node.x and not node.classId and not node.infinite and BN.Call(bridge.NodeButton, node.id)

  return button and not button.isMultipleChoice and not button.infinite and button or nil
end

-- Branches of one or two nodes come in swarms, and a swarm is one thing to click. Its end is the one of them that's closest to its middle.
local function Swarm(limbs, nodes)
  local small, rest = {}, {}

  for _, limb in ipairs(limbs) do
    insert(#limb.nodes <= SMALL and small or rest, limb)
  end

  while small[1] do
    local swarm, index = { remove(small, 1) }, 1

    while swarm[index] do
      for other = #small, 1, -1 do
        local dx, dy = small[other].x - swarm[index].x, small[other].y - swarm[index].y

        if dx * dx + dy * dy <= NEAR * NEAR then
          swarm[#swarm + 1] = remove(small, other)
        end
      end

      index = index + 1
    end

    local one, x, y = swarm[1], 0, 0

    if #swarm > 1 then
      one = { nodes = {}, kind = one.kind }

      for _, limb in ipairs(swarm) do
        x, y = x + limb.x / #swarm, y + limb.y / #swarm

        for _, id in ipairs(limb.nodes) do
          insert(one.nodes, id)
        end
      end

      table.sort(one.nodes)

      for _, id in ipairs(one.nodes) do
        local far = (nodes[id].x - x) ^ 2 + (nodes[id].y - y) ^ 2

        if not one.id or far < one.far then
          one.id, one.far, one.x, one.y = id, far, nodes[id].x, nodes[id].y
        end
      end
    end

    rest[#rest + 1] = one
  end

  return rest
end

-- makes the branches of one kind
local function Make(kind)
  local bridge, wanted = Tree.Bridge(), kinds[kind]
  local nodes, parent, children, high, many = {}, {}, {}, {}, {}
  local limbs, roots = {}, {}

  for _, node in ipairs(Tree.Nodes()) do
    if wanted[node.currency or "ash"] and Plain(bridge, node) then
      nodes[node.id] = node
    end
  end

  for id in pairs(nodes) do
    for _, before in ipairs(Tree.Parents(id)) do
      if nodes[before] and not parent[id] then
        parent[id] = before
        children[before] = children[before] or {}
        insert(children[before], id)
      end
    end
  end

  -- how long the longest way behind a node is, and how much there is behind it
  local function Measure(id, guard)
    local long, count = 0, 1

    for _, child in ipairs(guard < 300 and children[id] or {}) do
      Measure(child, guard + 1)
      long, count = max(long, high[child]), count + many[child]
    end

    high[id], many[id] = long + 1, count
  end

  for id in pairs(nodes) do
    if not parent[id] then
      roots[#roots + 1] = id
    end
  end

  table.sort(roots)

  for _, id in ipairs(roots) do
    Measure(id, 1)
  end

  local function Later(a, b)
    if high[a] ~= high[b] then
      return high[a] > high[b]
    elseif many[a] ~= many[b] then
      return many[a] > many[b]
    end

    return a < b
  end

  local function Grow(root)
    local limb = { nodes = {}, way = {} }
    local at = root

    -- a short twig, with all that's on it
    local function Twig(id)
      limb.nodes[#limb.nodes + 1] = id

      for _, child in ipairs(children[id] or {}) do
        Twig(child)
      end
    end

    limbs[#limbs + 1] = limb

    while at do
      limb.nodes[#limb.nodes + 1], limb.way[#limb.way + 1] = at, at

      local behind = children[at] or {}

      table.sort(behind, Later)

      for index = 2, #behind do
        if high[behind[index]] >= LONG then
          Grow(behind[index])
        else
          Twig(behind[index])
        end
      end

      at = behind[1]
    end

    local last = nodes[limb.way[#limb.way]]

    limb.id, limb.x, limb.y, limb.kind = last.id, last.x, last.y, kind
  end

  for _, id in ipairs(roots) do
    Grow(id)
  end

  return Swarm(limbs, nodes)
end

-- What there is on a branch: { { name, icon, spell, ids }, ... }, what comes most often first. That's asked once for each, because the names come from the game.
local function Parts(limb)
  if limb.parts then
    return limb.parts
  end

  local by, parts, sure = {}, {}, true

  for _, id in ipairs(limb.nodes) do
    local name, icon, spell = Tree.Node(id, 1)
    local family = Family(name or "?")
    local one = by[family]

    sure = sure and name ~= nil

    if not one then
      one = { name = family, icon = icon, spell = spell, ids = {} }
      by[family], parts[#parts + 1] = one, one
    end

    one.ids[#one.ids + 1] = id
  end

  table.sort(parts, function(a, b)
    if #a.ids ~= #b.ids then
      return #a.ids > #b.ids
    end

    return a.name < b.name
  end)

  limb.parts = sure and parts or nil

  return parts
end

Tree.LimbParts = Parts

-- "Might, Strength, Agility" or "Flame, Frost, Nature Resilience"
function Tree.LimbName(limb)
  if limb.name then
    return limb.name
  end

  local names, parts, long = {}, Parts(limb), 0

  for index = 1, min(TITLE, #parts) do
    local name = Brief(parts[index].name)

    -- a name that only comes once says nothing about a long branch
    if index == 1 or (#parts[index].ids > 1 or #limb.nodes < LONG) and long + #name < LETTERS then
      names[#names + 1], long = name, long + #name + 2
    end
  end

  -- the same last word only stands once, at the end
  local last = match(names[#names] or "", " (%S+)$")

  for index = 1, last and #names > 1 and #names - 1 or 0 do
    last = last and match(names[index], " (%S+)$") == last and last or nil
  end

  for index = 1, last and #names - 1 or 0 do
    names[index] = sub(names[index], 1, -#last - 2)
  end

  local name = table.concat(names, ", ")

  -- as long as the game doesn't know all of the names it's asked again
  limb.name = limb.parts and name or nil

  return name
end

-- the branches of a kind, or nil as long as the tree isn't there
function Tree.Limbs(kind)
  if not Tree.Ready() then
    return nil
  end

  if madeOf ~= #Tree.Nodes() then
    made, madeOf, states = {}, #Tree.Nodes(), {}
  end

  made[kind] = made[kind] or Make(kind)

  return made[kind]
end

-- another number whenever something has changed: what you have, what you've picked, or how much you can spend
local function Mark()
  local bridge, mark = Tree.Bridge(), Tree.ChosenMark()

  for id, rank in pairs(Tree.Applied() or {}) do
    mark = mark + (id % 9973 + 1) * rank * 7
  end

  for index, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
    mark = mark + (tonumber((BN.Call(bridge.Pool, currency))) or 0) * (index * 13 + 0.5)
  end

  return mark
end

Tree.Mark = Mark

-- What's missing of these nodes with everything in front of them, which can be on another branch: a set of nodes
local function Whole(ids)
  local bridge, applied, need = Tree.Bridge(), Tree.Applied() or {}, {}

  local function Add(id, guard)
    if need[id] or guard > 300 or (applied[id] or 0) >= (tonumber((BN.Call(bridge.MaxRank, id))) or 1) then
      return
    end

    need[id] = true

    for _, before in ipairs(not bridge.IsStart(id) and Tree.Parents(id) or {}) do
      Add(before, guard + 1)
    end
  end

  for _, id in ipairs(ids) do
    Add(id, 1)
  end

  return need
end

-- How far these nodes are: { have, all (in ranks), left = of these, missing = with what's in front of them, cost = { currency -> sum }, picked, now = something can be paid right now }
local function Count(ids, after)
  local bridge, applied = Tree.Bridge(), Tree.Applied() or {}
  local one = { have = 0, all = 0, missing = 0, picked = 0, cost = {} }

  for _, id in ipairs(ids) do
    local top = tonumber((BN.Call(bridge.MaxRank, id))) or 1
    local rank = applied[id] or 0

    one.have, one.all = one.have + min(rank, top), one.all + top
    one.picked = one.picked + max(0, min(after[id] or 0, top) - rank)
  end

  one.left = one.all - one.have

  for id in pairs(Whole(ids)) do
    local button = BN.Call(bridge.NodeButton, id)
    local currency = BN.Call(bridge.Currency, button) or "ash"

    for rank = (applied[id] or 0) + 1, tonumber((BN.Call(bridge.MaxRank, id))) or 1 do
      local cost = tonumber((BN.Call(bridge.Cost, button, rank))) or 0

      if not one.now and rank == (applied[id] or 0) + 1 and cost <= (tonumber((BN.Call(bridge.Pool, currency))) or 0) and Tree.Allowed(bridge, id, applied) then
        one.now = true
      end

      one.missing = one.missing + 1
      one.cost[currency] = (one.cost[currency] or 0) + cost
    end
  end

  return one
end

-- How far each branch of a kind is. The ones with the fewest left to pay come first, the finished ones last: { { limb, have, all, left, missing, cost, picked, now }, ... }
function Tree.LimbStates(kind)
  local limbs = Tree.Limbs(kind)

  if not limbs then
    return {}
  end

  local mark = Mark()

  if not states[kind] or states[kind].mark ~= mark then
    local after, list = Tree.ChosenAfter(), {}

    for index, limb in ipairs(limbs) do
      local one = Count(limb.nodes, after)

      one.limb, list[index] = limb, one
    end

    local function Dear(one)
      -- a shard, an essence and a soul are all worth much more than an ash
      return (one.cost.ash or 0) + ((one.cost.shard or 0) + (one.cost.essence or 0) + (one.cost.artisan or 0)) * 1000
    end

    table.sort(list, function(a, b)
      if (a.missing > 0) ~= (b.missing > 0) then
        return a.missing > 0
      elseif Dear(a) ~= Dear(b) then
        return Dear(a) < Dear(b)
      end

      return a.limb.id < b.limb.id
    end)

    states[kind] = { mark = mark, list = list }
  end

  return states[kind].list
end

-- the same for a part of a branch
function Tree.PartState(part)
  return Count(part.ids, Tree.ChosenAfter())
end

-- Picks all that's missing of these nodes, with what's in front of them: always the cheapest one that can come next. Returns false when there was nothing, and why.
function Tree.ChooseSet(ids)
  local mine, known = {}, {}

  for _, id in ipairs(ids) do
    mine[id] = true
  end

  for _, one in ipairs(Tree.ChosenList()) do
    known[one[1]] = true
  end

  local some = Tree.ChooseAll(true, Whole(ids))

  -- what only stands in front of them leaves the list again together with them
  for _, one in ipairs(Tree.ChosenList()) do
    if mine[one[1]] then
      one[4] = nil
    elseif not known[one[1]] then
      one[4] = true
    end
  end

  if some then
    return true
  end

  return false, "Something in front of it can only be bought in Ebonhold's own window."
end

-- Takes all of them off again, with what needs them, and with what was only picked because it stands in front of them.
function Tree.UnchooseSet(ids)
  local drop = {}

  for _, id in ipairs(ids) do
    drop[id] = true
  end

  repeat
    Tree.UnchooseIf(drop)

    local needed = {}

    for _, one in ipairs(Tree.ChosenList()) do
      for _, before in ipairs(Tree.Parents(one[1])) do
        needed[before] = true
      end
    end

    drop = {}

    for _, one in ipairs(Tree.ChosenList()) do
      if one[4] and not needed[one[1]] then
        drop[one[1]] = true
      end
    end
  until not next(drop)
end

-- As much as can be paid right now, always the cheapest one that can come next. wanted: only what costs one of these currencies. more: { first = function(Try) that takes steps before that: Try(node, rank) returns
-- whether it has worked, only = function(node) that says whether one may be taken, last = lists of nodes that never end, for what's left }. Returns { steps = { { node, rank, cost, currency }, ... }, cost = { currency ->
-- sum }, missing = steps that you don't have yet, next = { currency -> the cheapest one that's too expensive } }.
function Tree.CheapPlan(wanted, more)
  local result = { steps = {}, cost = {}, missing = 0, picked = 0, next = {} }
  local bridge = Tree.Bridge()

  if not Tree.Ready() or not wanted then
    return result
  end

  local have, pool, open, seen, behind = {}, {}, {}, {}, {}

  local function Take(id, rank, cost, currency)
    pool[currency] = pool[currency] - cost
    result.steps[#result.steps + 1] = { id, rank, cost, currency }
    result.cost[currency] = (result.cost[currency] or 0) + cost
    have[id] = rank
  end

  for id, rank in pairs(Tree.Applied() or {}) do
    have[id] = rank
  end

  for currency in pairs(wanted) do
    pool[currency] = tonumber((BN.Call(bridge.Pool, currency))) or 0
  end

  more = more or {}

  for _, node in ipairs(Tree.Nodes()) do
    if wanted[node.currency or "ash"] and Plain(bridge, node) and (not more.only or more.only(node)) then
      result.missing = result.missing + max(0, (tonumber((BN.Call(bridge.MaxRank, node.id))) or 1) - (have[node.id] or 0))
    end
  end

  -- one that somebody wants first can stand behind something of another kind, which isn't bought here
  local function Try(id, rank)
    local button = BN.Call(bridge.NodeButton, id)
    local currency = button and (BN.Call(bridge.Currency, button) or "ash")

    if not button or button.classId or button.isMultipleChoice or not wanted[currency] or #result.steps >= SEND or (have[id] or 0) ~= rank - 1 or rank > (tonumber((BN.Call(bridge.MaxRank, id))) or 0) then
      return false
    end

    local cost = tonumber((BN.Call(bridge.Cost, button, rank))) or 0

    if cost > pool[currency] or not Tree.Allowed(bridge, id, have) or Tree.Locked(button, id, rank, have) then
      return false
    end

    Take(id, rank, cost, currency)

    return true
  end

  if more.first then
    more.first(Try, have)
  end

  for _, node in ipairs(Tree.Nodes()) do
    for _, before in ipairs(not node.classId and not node.infinite and Tree.Parents(node.id) or {}) do
      behind[before] = behind[before] or {}
      insert(behind[before], node)
    end
  end

  local function Open(node)
    local id = node.id

    if seen[id] or not Plain(bridge, node) or more.only and not more.only(node) or not Tree.Allowed(bridge, id, have) then
      return
    end

    local top = tonumber((BN.Call(bridge.MaxRank, id))) or 1

    if (have[id] or 0) >= top then
      seen[id] = true

      for _, child in ipairs(behind[id] or {}) do
        Open(child)
      end
    elseif wanted[node.currency or "ash"] then
      local button = BN.Call(bridge.NodeButton, id)

      seen[id] = true
      open[#open + 1] = { node = node, id = id, top = top, button = button, currency = node.currency or "ash", cost = tonumber((BN.Call(bridge.Cost, button, (have[id] or 0) + 1))) or 0 }
    end
  end

  for _, node in ipairs(Tree.Nodes()) do
    Open(node)
  end

  while #result.steps < SEND do
    local best

    for index, one in ipairs(open) do
      if one.cost <= pool[one.currency] and (not best or one.cost < open[best].cost or one.cost == open[best].cost and one.id < open[best].id) then
        best = index
      end
    end

    if not best then
      break
    end

    local one = open[best]
    local rank = (have[one.id] or 0) + 1

    Take(one.id, rank, one.cost, one.currency)

    if rank < one.top then
      one.cost = tonumber((BN.Call(bridge.Cost, one.button, rank + 1))) or 0
    else
      remove(open, best)

      for _, child in ipairs(behind[one.id] or {}) do
        Open(child)
      end
    end
  end

  for _, one in ipairs(open) do
    local known = result.next[one.currency]

    result.next[one.currency] = known and min(known, one.cost) or one.cost
  end

  -- What's left goes into those that never end, evenly, because each rank costs more than the one before. One list after the other.
  for _, list in ipairs(more.last or {}) do
    local shut = {}

    while true do
      local best, cost

      for _, id in ipairs(list) do
        local button = not shut[id] and BN.Call(bridge.NodeButton, id)
        local this = button and tonumber((BN.Call(bridge.Cost, button, (have[id] or 0) + 1))) or nil

        if this and (not best or this < cost) then
          best, cost = id, this
        end
      end

      if not best then
        break
      elseif not Try(best, (have[best] or 0) + 1) then
        shut[best] = true
      end
    end
  end

  return result
end

-- "Max all", for one kind: first what's been picked. picked: so many of its steps were.
local function Plan(kind)
  if not kinds[kind] then
    return { steps = {}, cost = {}, missing = 0, picked = 0, next = {} }
  end

  local picked = 0
  local plan = Tree.CheapPlan(kinds[kind], { first = function(Try)
    for _, step in ipairs(Tree.ChosenState().pay) do
      picked = picked + (Try(step[1], step[2]) and 1 or 0)
    end
  end })

  plan.picked = picked

  return plan
end

local plans = {}                        -- kind -> { mark, plan }

function Tree.MaxPlan(kind)
  local mark = Mark()

  if not plans[kind] or plans[kind].mark ~= mark then
    plans[kind] = { mark = mark, plan = Plan(kind) }
    -- looking at what's picked can take something off it that's bought by now
    plans[kind].mark = Mark()
  end

  return plans[kind].plan
end

-- what the steps are, in words: "Might x9, Strength x8 and 4 more"
function Tree.StepWords(steps, most)
  local by, list = {}, {}

  for _, step in ipairs(steps) do
    local name = Brief(Family((Tree.Node(step[1], 1)) or "?"))

    if not by[name] then
      by[name] = { name = name, count = 0 }
      list[#list + 1] = by[name]
    end

    by[name].count = by[name].count + 1
  end

  table.sort(list, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end

    return a.name < b.name
  end)

  local words = {}

  for index = 1, min(most, #list) do
    words[index] = list[index].name .. (list[index].count > 1 and " x" .. list[index].count or "")
  end

  return table.concat(words, ", ") .. (#list > most and BN.Speak(" and %d more", #list - most) or "")
end

-- Your click on "Max all". It asks each time, because nobody can undo it.
function Tree.BuyMax(kind)
  local why, plan = Tree.No(), Tree.MaxPlan(kind)

  if why then
    BN.Say(why)
    return
  elseif #plan.steps == 0 then
    return
  end

  BN.UI.Ask({ "buymax", format("Buy %s?", BN.Plural(#plan.steps, "step")) }, BN.Speak(plan.picked > 0 and "As much as you can pay right now, first what you've picked and then always the cheapest one, for %s:" or
    "As much as you can pay right now, always the cheapest one first, for %s:", Tree.Priced(plan.cost)) .. "\n\n" .. Tree.StepWords(plan.steps, 8) .. "\n\n" ..
    BN.Tongue("What's bought in the skill tree can never be taken back."), "Buy them", function()
    local now = Tree.MaxPlan(kind)

    if not Tree.No() and #now.steps > 0 then
      Tree.Send(now.steps, now.steps[1][1])
    else
      BN.Say(Tree.No() or "There's nothing that you can pay right now.")
    end
  end, "Not yet", true)
end

-- why an Endless one is still locked, in Ebonhold's own words
function Tree.WhyLocked(why, id, have)
  local text = BN.Call(BN.Part("SkillTree", "InfiniteTiers", "BlockText"), why, id, function(other) return have[other] or 0 end)

  return type(text) == "string" and text or "This one is still locked."
end

-- What one rank of an Endless one gives, in Ebonhold's own words, or nil: "Increases your Stamina by 5."
local function Gives(node)
  local words, gain = node.computedDesc, type(node.gainsPerRank) == "table" and node.gainsPerRank[1]
  local amount = type(gain) == "table" and (tonumber((BN.Call(BN.Part("SkillTree", "InfiniteTiers", "FreshPctPerRank"), node.id))) or tonumber(gain.amount))
  local _, holes = gsub(gsub(type(words) == "string" and words or "", "%%%%", ""), "%%s", "")

  if not amount or holes ~= 1 then
    return nil
  end

  -- "While Arms is your main talent tree, increases ..." is a lot of words for "Arms: increases ..."
  return (gsub(format(words, amount), "^While (.-) is your main talent tree, ", "%1: "))
end

-- The Endless ones: those for everybody and those of your own class. { { id, name, icon, spell, gives, rank, picked, cost, currency, can = ranks that can be paid, why = why not }, ... }
function Tree.EndlessList()
  local bridge, tiers = Tree.Bridge(), BN.Part("SkillTree", "InfiniteTiers")
  local list, after, mine = {}, Tree.ChosenAfter(), Tree.CLASS[BN.class]

  if not Tree.Ready() then
    return list
  end

  local owner = type(tiers) == "table" and type(tiers.CLASS_NODE) == "table" and tiers.CLASS_NODE or {}
  local left = Tree.ChosenLeft()

  for _, node in ipairs(Tree.Nodes()) do
    local button = node.infinite and not node.classId and BN.Call(bridge.NodeButton, node.id)
    local class = owner[node.id]

    if button and (not class or class == mine) then
      local rank = (Tree.Applied() or {})[node.id] or 0
      local now, top = after[node.id] or 0, tonumber((BN.Call(bridge.MaxRank, node.id))) or 0
      local name, icon, spell = Tree.Node(node.id, max(1, rank))
      local locked, why = Tree.Locked(button, node.id, now + 1, after)
      local one = { id = node.id, name = type(node.title) == "string" and node.title or name, icon = icon, spell = spell, gives = Gives(node), rank = rank, picked = now - rank, class = class, can = 0,
        currency = BN.Call(bridge.Currency, button) or "ash" }

      if now < top then
        one.cost = tonumber((BN.Call(bridge.Cost, button, now + 1))) or 0
        one.why = locked and Tree.WhyLocked(why, node.id, after) or nil

        local purse, to = left[one.currency] or 0, now

        while not locked and to < top and to - now < MANY do
          local cost = tonumber((BN.Call(bridge.Cost, button, to + 1))) or 0

          if cost > purse or cost <= 0 or Tree.Locked(button, node.id, to + 1, after) then
            break
          end

          purse, to = purse - cost, to + 1
        end

        one.can = to - now
      end

      list[#list + 1] = one
    end
  end

  -- those that are open come first, then the ones for everybody
  table.sort(list, function(a, b)
    if (a.why == nil) ~= (b.why == nil) then
      return a.why == nil
    elseif (a.class == nil) ~= (b.class == nil) then
      return a.class == nil
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  return list
end
