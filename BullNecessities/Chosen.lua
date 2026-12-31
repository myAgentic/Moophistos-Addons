-- The steps of the skill tree that you pick on its map, one after the other. Each click adds the next rank of a node, with everything that's still missing in front of it, and the numbers on the map
-- say in which order they come. They're bought in that order as far as your ashes go, and the rest waits for the next ashes. Nothing is bought by picking.

local _, BN = ...

local Tree = BN.Tree
local max, min = math.max, math.min
local format, insert, remove = string.format, table.insert, table.remove

local ENTRIES = 1200                    -- so many can be picked, that's more than the tree has
local LONG = 5000                       -- ranks of one endless node in one go
local SEND = 1500                       -- steps that are bought at once

local version = 0                       -- goes up with every change, so that others know when to look again
local later, laterOf                    -- node -> the nodes behind it

-- { { node, from, to, only }, ... }: the ranks of a node in a row are one entry, and so one number on the map. only: it's just there because something behind it was picked, see Limbs.lua.
-- The list belongs to the account like the tree itself.
local function List()
  local book = Tree.Book()

  if type(book.chosen) ~= "table" then
    book.chosen = {}
  end

  return book.chosen
end

Tree.ChosenList = List

local function Changed()
  version = version + 1
  BN.Changed()
end

function Tree.ChosenMark()
  return version
end

-- what there would be after all of them: node -> rank
local function After()
  local have = {}

  for id, rank in pairs(Tree.Applied() or {}) do
    have[id] = rank
  end

  for _, one in ipairs(List()) do
    have[one[1]] = max(have[one[1]] or 0, one[3])
  end

  return have
end

Tree.ChosenAfter = After

-- the ones that you have now, or that can't be bought any more after others are gone, leave the list
local function Mend()
  local list, have, changed = List(), {}, false
  local bridge = Tree.Bridge()

  if not Tree.Ready() then
    return
  end

  for id, rank in pairs(Tree.Applied() or {}) do
    have[id] = rank
  end

  local index = 1

  while list[index] do
    local one = list[index]
    local button = BN.Call(bridge.NodeButton, one[1])
    local now = have[one[1]] or 0

    if now >= one[3] or not button or one[2] > now + 1 or not Tree.Allowed(bridge, one[1], have) then
      remove(list, index)
      changed = true
    else
      changed = changed or one[2] ~= now + 1
      one[2] = now + 1
      have[one[1]] = one[3]
      index = index + 1
    end
  end

  if changed then
    version = version + 1
  end

  return changed
end

local function Put(id, from, to)
  local list = List()
  local last = list[#list]

  if last and last[1] == id and last[3] == from - 1 then
    last[3] = to
  elseif #list < ENTRIES then
    list[#list + 1] = { id, from, to }
  end
end

-- what one rank costs: a number, and of what
local function Price(bridge, id, rank)
  local button = BN.Call(bridge.NodeButton, id)

  return tonumber((BN.Call(bridge.Cost, button, rank))) or 0, BN.Call(bridge.Currency, button) or "ash"
end

-- what's left of each currency when all of the picked ones are bought
local function Left()
  local bridge, left = Tree.Bridge(), {}

  for _, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
    left[currency] = tonumber((BN.Call(bridge.Pool, currency))) or 0
  end

  for _, one in ipairs(List()) do
    for rank = one[2], one[3] do
      local cost, currency = Price(bridge, one[1], rank)

      left[currency] = (left[currency] or 0) - cost
    end
  end

  return left
end

Tree.ChosenLeft = Left

-- Picks a node: its next rank, with everything that's missing in front of it. count: so many ranks, "all": as many as you can pay. Returns false and why not.
function Tree.Choose(id, count)
  local bridge = Tree.Bridge()

  if not Tree.Ready() then
    return false, "Open your skill tree once, then I can read it."
  end

  Mend()

  local button, have, added = BN.Call(bridge.NodeButton, id), After(), 0

  if not button or button.classId then
    return false, "The stars of the classes are bought in Ebonhold's own window. The button for it is below."
  elseif button.isMultipleChoice then
    return false, "This one is a choice between several. Make it in Ebonhold's own window, the button for it is below."
  end

  local top = tonumber((BN.Call(bridge.MaxRank, id))) or 1

  if (have[id] or 0) >= top then
    return false, "You have all of it."
  end

  local why

  -- everything in front of it, up to its highest rank
  local function Get(node, rank, guard)
    if (have[node] or 0) >= rank or guard > 200 or why then
      return
    end

    for _, parent in ipairs(not bridge.IsStart(node) and bridge.ParentsOf(node) or {}) do
      Get(parent, tonumber((BN.Call(bridge.MaxRank, parent))) or 1, guard + 1)
    end

    if why then
      return
    end

    local one = BN.Call(bridge.NodeButton, node)
    local locked, reason = Tree.Locked(one or {}, node, (have[node] or 0) + 1, have)

    if not one or one.classId or one.isMultipleChoice or not Tree.Allowed(bridge, node, have) then
      why = "Something in front of it can only be bought in Ebonhold's own window."
    elseif locked then
      why = Tree.WhyLocked(reason, node, have)
    else
      Put(node, (have[node] or 0) + 1, rank)
      have[node], added = rank, added + 1
    end
  end

  local before = BN.Copy(List())
  local to = (have[id] or 0) + 1

  if count == "all" then
    -- first what's in front of it, then as many ranks as there's money for
    Get(id, to, 0)

    if not why then
      local left = Left()

      while to < top and to - (have[id] or 0) < LONG do
        local cost, currency = Price(bridge, id, to + 1)

        if (left[currency] or 0) < cost or Tree.Locked(button, id, to + 1, have) then
          break
        end

        left[currency], to = left[currency] - cost, to + 1
      end

      if to > (have[id] or 0) then
        Put(id, (have[id] or 0) + 1, to)
      end
    end
  else
    Get(id, min(top, to + max(1, tonumber(count) or 1) - 1), 0)
  end

  if why then
    Tree.Book().chosen = before
    return false, why
  end

  Changed()

  return added > 0
end

-- What so many more ranks of a node take, from what you have now, with everything that's missing in front of it. That picks nothing, and what's picked already doesn't count. { id, from, to, top, currency, cost = its
-- own ranks, before = the steps in front of it, costs = { currency -> sum of all of it }, why = why it can't be bought yet }, or nil
function Tree.Estimate(id, count)
  local bridge = Tree.Bridge()
  local button = Tree.Ready() and BN.Call(bridge.NodeButton, id)

  if not button then
    return nil
  end

  local have = {}

  for node, rank in pairs(Tree.Applied() or {}) do
    have[node] = rank
  end

  local top, from = tonumber((BN.Call(bridge.MaxRank, id))) or 1, have[id] or 0
  local one = { id = id, from = from, to = min(top, from + max(1, count or 1)), top = top, currency = BN.Call(bridge.Currency, button) or "ash", cost = 0, before = 0, costs = {} }

  local function Add(node, rank)
    local cost, currency = Price(bridge, node, rank)

    one.costs[currency] = (one.costs[currency] or 0) + cost

    return cost
  end

  local function Parents(node, guard)
    for _, parent in ipairs(guard < 200 and not bridge.IsStart(node) and bridge.ParentsOf(node) or {}) do
      local all = tonumber((BN.Call(bridge.MaxRank, parent))) or 1

      if (have[parent] or 0) < all then
        Parents(parent, guard + 1)

        for rank = (have[parent] or 0) + 1, all do
          Add(parent, rank)
          one.before = one.before + 1
        end

        have[parent] = all
      end
    end
  end

  if from < top then
    local locked, reason = Tree.Locked(button, id, from + 1, have)

    one.why = locked and Tree.WhyLocked(reason, id, have) or nil
    Parents(id, 0)
  end

  for rank = from + 1, one.to do
    one.cost = one.cost + Add(id, rank)
  end

  return one
end

-- Takes the last picked rank of a node off again, or all of them, and everything that needs it.
function Tree.Unchoose(id, all)
  local list = List()

  for index = #list, 1, -1 do
    if list[index][1] == id then
      if not all and list[index][3] > list[index][2] then
        list[index][3] = list[index][3] - 1
      else
        remove(list, index)
      end

      if not all then
        break
      end
    end
  end

  Mend()
  Changed()
end

-- takes all picks of these nodes off, and what needs them. set: node -> true
function Tree.UnchooseIf(set)
  local list = List()

  for index = #list, 1, -1 do
    if set[list[index][1]] then
      remove(list, index)
    end
  end

  Mend()
  Changed()
end

-- the last click back: the last entry, or its last rank
function Tree.ChosenBack()
  local list = List()

  if list[1] then
    remove(list)
    Changed()
  end
end

function Tree.ChosenClear()
  Tree.Book().chosen = {}
  Changed()
end

-- the first ones as single steps: { { node, rank }, ... }
function Tree.ChosenSteps(most)
  local steps = {}

  for _, one in ipairs(List()) do
    for rank = one[2], one[3] do
      if #steps >= most then
        return steps
      end

      steps[#steps + 1] = { one[1], rank }
    end
  end

  return steps
end

function Tree.ChosenFirst()
  local one = List()[1]

  return one and one[1] or nil
end

-- For the map: { count = how many entries, steps = how many steps, cost = { currency -> sum }, place = { node -> { number, from, to, paid } }, pay = steps that can be paid now, in this order,
-- payCost = what those cost }. It stops at the first step that's too expensive, the ones of another currency go on.
function Tree.ChosenState()
  local result = { count = 0, steps = 0, cost = {}, place = {}, pay = {}, payCost = {} }
  local bridge, pool, shut = Tree.Bridge(), {}, {}

  if not Tree.Ready() then
    return result
  end

  Mend()

  for index, one in ipairs(List()) do
    local paid = 0

    result.count = index

    for rank = one[2], one[3] do
      local cost, currency = Price(bridge, one[1], rank)

      result.steps = result.steps + 1
      result.cost[currency] = (result.cost[currency] or 0) + cost
      pool[currency] = pool[currency] or tonumber((BN.Call(bridge.Pool, currency))) or 0

      -- a step needs everything in front of it, so when that waits it waits, too
      local ready = not shut[currency] and #result.pay < SEND

      for _, parent in ipairs(ready and not bridge.IsStart(one[1]) and bridge.ParentsOf(one[1]) or {}) do
        ready = ready and not (result.place[parent] and not result.place[parent][4])
      end

      if ready and pool[currency] >= cost then
        pool[currency] = pool[currency] - cost
        result.pay[#result.pay + 1] = { one[1], rank, cost, currency }
        result.payCost[currency] = (result.payCost[currency] or 0) + cost
        paid = paid + 1
      elseif ready then
        shut[currency] = true
      end
    end

    result.place[one[1]] = result.place[one[1]] or { index, one[2], one[3], paid > one[3] - one[2] }
    result.place[one[1]][3] = max(result.place[one[1]][3], one[3])
  end

  return result
end

-- Picks everything that's still missing, always the cheapest one that can come next, so it grows from the middle to the outside. Without the classes, choices between several, and the endless ones.
-- all: also what costs shards, essence and artisan souls, otherwise only what costs ashes. only: nothing but these nodes, node -> true
function Tree.ChooseAll(all, only)
  local bridge = Tree.Bridge()

  if not Tree.Ready() then
    return false
  end

  Mend()

  local have, open = After(), {}

  if not later or laterOf ~= #Tree.Nodes() then
    later, laterOf = {}, #Tree.Nodes()

    for _, node in ipairs(Tree.Nodes()) do
      for _, parent in ipairs(not node.classId and bridge.ParentsOf(node.id) or {}) do
        later[parent] = later[parent] or {}
        insert(later[parent], node.id)
      end
    end
  end

  local seen = {}

  local function Open(id)
    local button = not seen[id] and BN.Call(bridge.NodeButton, id)

    if button and not button.classId and not button.isMultipleChoice and not button.infinite and Tree.Allowed(bridge, id, have) then
      local top = tonumber((BN.Call(bridge.MaxRank, id))) or 1

      seen[id] = true

      if (have[id] or 0) < top then
        local cost, currency = Price(bridge, id, (have[id] or 0) + 1)

        if (all or currency == "ash") and (not only or only[id]) then
          open[#open + 1] = { id = id, top = top, cost = cost }
        end
      else
        for _, child in ipairs(later[id] or {}) do
          Open(child)
        end
      end
    end
  end

  for _, node in ipairs(Tree.Nodes()) do
    if not node.classId then
      Open(node.id)
    end
  end

  local count = 0

  while open[1] do
    local best = 1

    for index = 2, #open do
      if open[index].cost < open[best].cost or open[index].cost == open[best].cost and open[index].id < open[best].id then
        best = index
      end
    end

    local one = remove(open, best)

    Put(one.id, (have[one.id] or 0) + 1, one.top)
    have[one.id], count = one.top, count + 1

    for _, child in ipairs(later[one.id] or {}) do
      Open(child)
    end
  end

  Changed()

  return count > 0
end

-- Buys the picked ones, in their order, as far as the money goes. It asks, because nobody can undo it.
function Tree.BuyChosen()
  local why, state = Tree.No(), Tree.ChosenState()

  if why then
    BN.Say(why)
    return
  elseif #state.pay == 0 then
    return
  end

  local count = #state.pay

  BN.UI.Ask({ "buysteps", format("Buy %s?", BN.Plural(count, "step")) }, format("In the order of the numbers, for %s.%s\n\nWhat's bought in the skill tree can never be taken back.", Tree.CostText(state.payCost), count < state.steps and
    " The rest waits until you can pay it." or ""), "Buy them", function()
    local now = Tree.ChosenState()

    if not Tree.No() and #now.pay > 0 then
      Tree.Send(now.pay, now.pay[1][1])
    else
      BN.Say(Tree.No() or "There's nothing that you can pay right now.")
    end
  end, "Not yet", true)
end

BN.Start(function()
  -- what's bought leaves the list
  BN.Every(1, function()
    if List()[1] and Tree.Ready() and Mend() then
      BN.Changed()
    end
  end)
end)
