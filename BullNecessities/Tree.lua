-- The skill tree that remembers the way. While you build your tree this writes down every step in the order in which you take it. After a
-- prestige the tree is empty and the ashes come back slowly. Then this buys the same steps again, in the same order, as soon as each one can be
-- paid.
--
-- Ebonhold's own addon does the buying: this marks the steps like clicks would, and applies them. A step that has been applied can never be
-- taken back, so nothing is bought by itself before you've said yes to that once.

local _, BN = ...

local max, min = math.max, math.min
local format, gmatch, match = string.format, string.gmatch, string.match

local CALM = 5                          -- seconds to say no before something is bought
local PATIENCE = 12                     -- seconds for the server to answer
local MOST = 60                         -- steps that are bought at once
local SEVERAL, COLLECT = 4, 300         -- by itself it buys so many at least, or after so many seconds whatever there is
local AGAIN = 600                       -- seconds until it tries again after two purchases in a row that didn't work
local GOALS = 6                         -- what one can want on top of the own steps
local ENDLESS = 20                      -- ranks of an endless one that are looked at in one go
local NAME = 28

local Tree = {}

BN.Tree = Tree

local ranks                             -- the ranks as we've last seen them, with the ones that aren't applied yet
local clicked = {}                      -- steps that you've clicked but not applied: { node, rank }, in order
local buying                            -- { steps, at }
local failedAt, boughtAt = -99, -9999
local fails = 0                         -- purchases in a row that didn't work. After two it waits for a while.
local stuck = setmetatable({}, { __mode = "k" }) -- steps whose way isn't in their tree, so they can never be bought
local book                              -- see Book
local plans = {}                        -- what can be bought now, for each saved tree that somebody has asked about: { plan, money = for how much money }

local function Bridge()
  local bridge = BN.Part("SkillTree", "RebuildBridge")

  return type(bridge) == "table" and type(bridge.Rank) == "function" and type(bridge.ValidatedRanks) == "function" and bridge or nil
end

local function Nodes()
  local tree = type(_G.TalentDatabase) == "table" and _G.TalentDatabase[0]

  return type(tree) == "table" and type(tree.nodes) == "table" and tree.nodes or {}
end

-- what the server has applied: node -> rank, or nil as long as it hasn't said
local function Applied()
  local bridge = Bridge()
  local list = bridge and BN.Call(bridge.ValidatedRanks)

  return type(list) == "table" and list or nil
end

Tree.Applied, Tree.Nodes, Tree.Bridge = Applied, Nodes, Bridge

-- Ebonhold builds the tree's window bit by bit after the login. Its last node says that it's all there.
function Tree.Ready()
  local nodes, bridge = Nodes(), Bridge()

  return bridge ~= nil and #nodes > 0 and Applied() ~= nil and BN.Call(bridge.NodeButton, nodes[#nodes].id) ~= nil
end

-- Ebonhold builds its tree when its window opens for the first time after a login. Without that nothing of it can be read or bought, so this lets it
-- do that without showing the window.
local woken

function Tree.Wake()
  local frame = _G.skillTreeFrame
  local show = not woken and type(frame) == "table" and frame.GetScript and not frame:IsShown() and Bridge() and not Tree.Ready() and frame:GetScript("OnShow")

  if show then
    woken = GetTime()
    BN.Safe(show, frame)
  end
end

-- it's on its way
function Tree.Waking()
  return woken ~= nil and GetTime() - woken <= 20 and not Tree.Ready()
end

-- it should be there by now, but it isn't, so you have to open it yourself
function Tree.Asleep()
  return woken ~= nil and GetTime() - woken > 20 and Bridge() ~= nil and not Tree.Ready()
end

local names = {}

-- the name, the picture and the number of the spell of a node
function Tree.Node(id, rank)
  if not names[id] then
    for _, node in ipairs(Nodes()) do
      names[node.id] = node
    end
  end

  local node = names[id]
  local spells = node and type(node.spells) == "table" and node.spells or {}
  local spell = spells[min(max(1, rank or 1), max(1, #spells))]
  local name, _, icon

  if spell then
    name, _, icon = GetSpellInfo(spell)
  end

  return name or format("Step %d", id), icon or "Interface\\Icons\\INV_Misc_QuestionMark", spell, node
end

-- Paths

local function Paths()
  return BN.db.paths
end

function Tree.Paths()
  return Paths()
end

function Tree.PathById(id)
  for _, path in ipairs(Paths()) do
    if path.id == id then
      return path
    end
  end
end

-- Before, every character had its own notes about it. The one with the longest tree counts from now on.
local function Moved(realm)
  local best, most, looked = {}, -1, nil

  for who, one in pairs(BN.db.characters) do
    if type(one) == "table" and who:sub(-#realm - 1) == "-" .. realm then
      local path = one.path and Tree.PathById(one.path)

      looked = looked or one.looked

      if path and #path.steps > most then
        best, most = { path = one.path, buy = one.buy, buyAsked = one.buyAsked, bought = one.bought, boughtOf = one.boughtOf }, #path.steps
      end

      one.path, one.buy, one.buyAsked, one.bought, one.boughtOf, one.looked = nil, nil, nil, nil, nil, nil
    end
  end

  best.looked = looked

  return best
end

-- What you've said about your skill tree: { path = the number of the saved tree that you follow, buy = by itself, buyAsked = you've said yes to that, bought = you've said yes to
-- buying your own one, boughtOf = and which of others, looked = the tree that was there has been written down }. The tree belongs to the whole account, a prestige empties it for
-- all of its characters, so this does, too. Every realm has its own.
local function Book()
  if not book then
    local realm = GetRealmName()

    if type(BN.db.trees[realm]) ~= "table" then
      BN.db.trees[realm] = Moved(realm)
    end

    book = BN.db.trees[realm]
  end

  return book
end

Tree.Book = Book

-- the path that you follow
function Tree.Path()
  local id = Book().path

  return id and Tree.PathById(id) or nil
end

-- Your yes to buying by itself was one for the tree that you've followed so far, not for another one.
function Tree.Follow(path)
  local other = path and Book().path ~= path.id

  Book().path, plans = path and path.id or nil, {}

  if other and Book().buy then
    Book().buy = false
    BN.StopSoon("tree")
    BN.Say("You follow \"%s\" now. Buying by itself is off until you tick it again.", path.name)
  end

  BN.Changed()
end

-- who: your character who has built it. Codes from others don't have one.
function Tree.AddPath(name, steps, who)
  local id = 1

  for _, path in ipairs(Paths()) do
    id = max(id, (tonumber(path.id) or 0) + 1)
  end

  local path = { id = id, name = BN.Clean(name, NAME), steps = steps or {}, at = time(), who = who }

  if path.name == "" then
    path.name = "My path"
  end

  Paths()[#Paths() + 1] = path
  BN.Changed()

  return path
end

function Tree.DropPath(path)
  for index, one in ipairs(Paths()) do
    if one == path then
      table.remove(Paths(), index)
    end
  end

  plans = {}
  BN.Changed()
end

-- which steps a path has: node -> highest rank
local function Reach(path)
  if path.reach and path.reachOf == #path.steps then
    return path.reach
  end

  local reach = {}

  for _, step in ipairs(path.steps) do
    reach[step[1]] = max(reach[step[1]] or 0, step[2])
  end

  -- not saved: every session makes it again
  path.reach, path.reachOf = reach, #path.steps

  return reach
end

-- adds a step, if the path doesn't have it already
local function Add(path, node, rank)
  local reach = Reach(path)

  for level = (reach[node] or 0) + 1, rank do
    path.steps[#path.steps + 1] = { node, level }
    reach[node] = level
  end

  path.reachOf = #path.steps
end

-- A finished tree (node -> rank) as steps. Nobody knows in which order it was built, so it goes from the middle to the outside, and what is cheap
-- comes first.
local function Steps(applied)
  local bridge = Bridge()
  local depth, steps = {}, {}

  local function Depth(id, guard)
    if depth[id] then
      return depth[id]
    elseif guard > 200 or bridge.IsStart(id) then
      depth[id] = 0
      return 0
    end

    local deep = 0

    for _, parent in ipairs(bridge.ParentsOf(id) or {}) do
      if (applied[parent] or 0) > 0 then
        deep = max(deep, Depth(parent, guard + 1) + 1)
      end
    end

    depth[id] = deep

    return deep
  end

  local list = {}

  for _, node in ipairs(Nodes()) do
    local rank = applied[node.id] or 0

    if rank > 0 and not node.classId then
      -- the Endless ones have no parents in the tree, but they're the last that anybody buys
      list[#list + 1] = { id = node.id, rank = rank, deep = node.infinite and 999 or Depth(node.id, 0), cost = type(node.soulPointsCosts) == "table" and
        node.soulPointsCosts[1] or 0 }
    end
  end

  table.sort(list, function(a, b)
    if a.deep ~= b.deep then
      return a.deep < b.deep
    elseif a.cost ~= b.cost then
      return a.cost < b.cost
    end

    return a.id < b.id
  end)

  for _, one in ipairs(list) do
    for rank = 1, one.rank do
      steps[#steps + 1] = { one.id, rank }
    end
  end

  return steps
end

-- the same for a tree of an earlier life. nil as long as Ebonhold's tree isn't loaded.
function Tree.StepsOf(ranks)
  return Tree.Ready() and Steps(ranks) or nil
end

function Tree.Parents(id)
  local bridge = Bridge()
  local parents = bridge and BN.Call(bridge.ParentsOf, id)

  return type(parents) == "table" and parents or {}
end

-- The tree that you have now as steps. without: steps that are left out, because their order is known.
function Tree.StepsNow(without)
  local applied, before = Applied(), {}

  if not Bridge() or not applied then
    return nil
  end

  for id, rank in pairs(applied) do
    before[id] = rank
  end

  for _, step in ipairs(without or {}) do
    before[step[1]] = min(before[step[1]] or 0, step[2] - 1)
  end

  return Steps(before)
end

-- a path of your own, and you follow it
local function Own(steps)
  local count = 1

  for _, path in ipairs(Paths()) do
    count = count + (path.who and 1 or 0)
  end

  local path = Tree.AddPath(count > 1 and format("%s's tree %d", BN.name, count) or BN.name .. "'s tree", steps, BN.name)

  Book().path = path.id

  return path
end

-- one of your own trees that is just like these steps
local function Same(steps)
  for _, path in ipairs(Paths()) do
    local reach, same = Reach(path), path.who and #path.steps == #steps

    for _, step in ipairs(same and steps or {}) do
      same = same and (reach[step[1]] or 0) >= step[2]
    end

    if same then
      return path
    end
  end
end

-- Saves the tree that you have now. Returns it, or nil and why not. And true when it was saved before.
function Tree.FromNow()
  local steps = Tree.StepsNow()

  if not steps then
    return nil, "Open your skill tree once, then I can read it."
  elseif #steps == 0 then
    return nil, "Your skill tree is empty. As soon as you build it, I write down the way."
  elseif Same(steps) then
    return Same(steps), nil, true
  end

  return Own(steps)
end

-- How far a goal goes: to its highest rank. An endless one goes on as long as there are ashes, so there it's always the next ones.
local function Top(id)
  local bridge = Bridge()
  local button = bridge and BN.Call(bridge.NodeButton, id)

  if button and button.infinite then
    return ((Applied() or {})[id] or 0) + ENDLESS, true
  end

  return bridge and tonumber((BN.Call(bridge.MaxRank, id))) or 1, false
end

-- Everything that's still missing up to a node, its parents first: steps, and what they cost. nil as long as the tree isn't there. one: only the next rank of an endless one
local function Toward(id, one)
  local bridge, applied = Bridge(), Applied()

  if not Tree.Ready() then
    return nil
  end

  local steps, cost, seen = {}, {}, {}

  local function Get(node, rank, guard)
    if seen[node] or guard > 200 then
      return
    end

    seen[node] = true

    for _, parent in ipairs(not bridge.IsStart(node) and bridge.ParentsOf(node) or {}) do
      Get(parent, bridge.MaxRank(parent) or 1, guard + 1)
    end

    local button = BN.Call(bridge.NodeButton, node)

    for level = (applied[node] or 0) + 1, button and rank or 0 do
      local currency = BN.Call(bridge.Currency, button) or "ash"

      steps[#steps + 1] = { node, level }
      cost[currency] = (cost[currency] or 0) + (tonumber((BN.Call(bridge.Cost, button, level))) or 0)
    end
  end

  local top, endless = Top(id)

  Get(id, one and endless and top - ENDLESS + 1 or top, 0)

  return steps, cost
end

Tree.Toward = Toward

-- What a node costs with everything in front of it, in words. nil when nobody knows, or when you have it. short: "1.2M ashes"
function Tree.PriceOf(id, short)
  local steps, cost = Toward(id, true)

  return steps and steps[1] and Tree.CostText(cost, short) or nil
end

-- What you want on top of your own steps, one after the other, each with everything that's in front of it. They aren't your steps: they come after all of them, also after
-- the ones that you add later, so that buying your tree back never has to wait for them. When one is bought it becomes a part of your steps.
-- Choosing goals instead of clicking every step is an idea from Alandessa's CherryPicker.
local function Goals(path)
  -- the ones that you've picked on the map go before them, see Chosen.lua
  if type(path.goals) ~= "table" then
    path.goals = {}
  end

  -- there was only one of them before
  if path.wish then
    path.goals[#path.goals + 1], path.wish = path.wish, nil
  end

  return path.goals
end

-- the ones of the tree that you follow, as numbers of nodes
function Tree.Goals()
  local path = Tree.Path()

  return path and Goals(path) or {}
end

local function GoalAt(id)
  for index, one in ipairs(Tree.Goals()) do
    if one == id then
      return index
    end
  end
end

-- is it a part of the tree that you follow, or do you want it after that?
function Tree.Wants(id)
  local path = Tree.Path()

  return path ~= nil and (GoalAt(id) ~= nil or (Reach(path)[id] or 0) > 0)
end

function Tree.Want(id)
  if not Tree.Ready() then
    return false, "Open your skill tree once, then I can read it."
  end

  local path = Tree.Path() or Own(Tree.StepsNow() or {})
  local goals = Goals(path)

  if GoalAt(id) then
    return true
  elseif #goals >= GOALS then
    return false, "Six goals are enough for now. Take one off first."
  end

  -- one that never ends would let all of those after it wait
  local place = #goals + 1

  while place > 1 and select(2, Top(goals[place - 1])) and not select(2, Top(id)) do
    place = place - 1
  end

  table.insert(goals, place, id)
  plans = {}
  BN.Changed()

  return true
end

-- one place up
function Tree.GoalUp(id)
  local goals, at = Tree.Goals(), GoalAt(id)

  if at and at > 1 then
    goals[at - 1], goals[at] = goals[at], goals[at - 1]
    plans = {}
    BN.Changed()
  end
end

-- Those that you have now are goals no more.
local function Reached()
  local goals, applied = Tree.Goals(), Applied() or {}

  for index = #goals, 1, -1 do
    local top, endless = Top(goals[index])

    if not endless and (applied[goals[index]] or 0) >= top then
      table.remove(goals, index)
      plans = {}
      BN.Changed()
    end
  end
end

-- What you can still want: { id, name, icon, endless }, sorted by name. words: a part of the name
function Tree.Wishes(words)
  local bridge, applied, list = Bridge(), Applied(), {}

  words = string.lower(words or "")

  for _, node in ipairs(Tree.Ready() and Nodes() or {}) do
    local button = BN.Call(bridge.NodeButton, node.id)

    if button and not button.classId and not button.isMultipleChoice and not GoalAt(node.id) then
      local name, icon, spell = Tree.Node(node.id, (applied[node.id] or 0) + 1)
      local top, endless = Top(node.id)

      if (applied[node.id] or 0) < top and (words == "" or string.find(string.lower(name), words, 1, true)) then
        list[#list + 1] = { id = node.id, name = name, icon = icon, spell = spell, endless = endless }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  return list
end

-- Not any more. The first version put all steps up to it into the tree itself, so those go, too: as far as nothing else needs them and you don't have them.
function Tree.Unwant(id)
  local path, applied = Tree.Path(), Applied() or {}

  if not path then
    return
  end

  if GoalAt(id) then
    table.remove(Goals(path), GoalAt(id))
  end

  local family = { [id] = true }

  local function Up(node)
    for _, parent in ipairs(Tree.Parents(node)) do
      if not family[parent] then
        family[parent] = true
        Up(parent)
      end
    end
  end

  Up(id)

  local at

  for index, step in ipairs(path.steps) do
    at = step[1] == id and index or at
  end

  while at and at > 0 and family[path.steps[at][1]] and (applied[path.steps[at][1]] or 0) < path.steps[at][2] do
    local node, needed = path.steps[at][1], false

    for index, step in ipairs(path.steps) do
      for _, parent in ipairs(index ~= at and Tree.Parents(step[1]) or {}) do
        needed = needed or parent == node
      end

      needed = needed or index ~= at and step[1] == node and step[2] > path.steps[at][2]
    end

    if needed then
      break
    end

    table.remove(path.steps, at)
    at = at - 1
  end

  path.reach, path.reachOf, path.tidy, plans = nil, nil, nil, {}
  BN.Changed()
end

-- After the login: a tree that was there before this addon, or that has grown while it was switched off, is written down, too.
local function CatchUp()
  local path, steps = Tree.Path(), Tree.StepsNow()

  Book().looked = true

  if not path then
    if steps and #steps > 0 and not Book().path then
      Own(steps)
      BN.Say("I've written down your skill tree, %s. After a prestige you get it back with one click, under \"My saved trees\".", BN.Plural(#steps, "step"))
    end
  elseif path.who then
    for _, step in ipairs(steps or {}) do
      Add(path, step[1], step[2])
    end
  end
end

-- Watching

-- what is in the tree now, with the steps that aren't applied yet
local function Look()
  local bridge, now = Bridge(), {}

  for _, node in ipairs(Nodes()) do
    if not node.classId then
      local rank = tonumber((BN.Call(bridge.Rank, node.id))) or 0

      if rank > 0 then
        now[node.id] = rank
      end
    end
  end

  return now
end

-- You've said that you don't want the old tree back, and now you build one yourself: that's a new one, and the old one stays the way it was.
local function Fresh()
  if BN.me.steps.tree ~= "skip" or not Tree.Path() then
    return nil
  end

  local path = Own(Tree.StepsNow(clicked) or {})

  BN.me.steps.tree = "own"
  BN.Say("This is a new saved tree, \"%s\". The old one is still there.", path.name)

  return path
end

local caught = false                    -- has the tree of the login been looked at?

local function Watch()
  local frame = _G.skillTreeFrame
  local open = type(frame) == "table" and frame.IsVisible and frame:IsVisible()

  if not Tree.Ready() or buying then
    return
  elseif not caught then
    caught = true
    CatchUp()
  end

  -- you may close the window while the steps are still being applied
  if open or not ranks or #clicked > 0 then
    local now, applied = Look(), Applied()

    if ranks then
      for node, rank in pairs(now) do
        for level = (ranks[node] or 0) + 1, rank do
          clicked[#clicked + 1] = { node, level }
        end
      end

      -- taken back before it was applied
      for index = #clicked, 1, -1 do
        if (now[clicked[index][1]] or 0) < clicked[index][2] then
          table.remove(clicked, index)
        end
      end
    end

    ranks = now

    -- applied: these steps are part of the way
    local path

    for index = 1, #clicked do
      local step = clicked[index]

      if step and (applied[step[1]] or 0) >= step[2] then
        path = path or Fresh() or Tree.Path() or Own(Tree.StepsNow(clicked) or {})
        Add(path, step[1], step[2])
        step.done = true
      end
    end

    if path then
      for index = #clicked, 1, -1 do
        if clicked[index].done then
          table.remove(clicked, index)
        end
      end

      plans = {}
      BN.Changed()
    end
  end
end

-- What can be bought

local function Money(bridge)
  local parts = {}

  for _, currency in ipairs(type(bridge.CurrencyOrder) == "table" and bridge.CurrencyOrder or { "ash", "shard", "essence", "artisan" }) do
    parts[#parts + 1] = tostring(BN.Call(bridge.Pool, currency) or 0)
  end

  return table.concat(parts, ",")
end

local function Allowed(bridge, id, have)
  if bridge.IsStart(id) then
    return true
  end

  local parents = bridge.ParentsOf(id)

  if type(parents) ~= "table" or #parents == 0 then
    return false
  end

  for _, parent in ipairs(parents) do
    local rank = have[parent] or 0

    if rank <= 0 or rank < (bridge.MaxRank(parent) or 1) then
      return false
    end
  end

  return true
end

-- Endless nodes have locks of their own, on top of that. Ebonhold's own addon knows them. Returns why, too.
local function Locked(button, id, rank, have)
  local why = button.infinite and BN.Call(BN.Part("SkillTree", "InfiniteTiers", "BlockReason"), id, rank, function(other) return have[other] or 0 end) or nil

  return why ~= nil, why
end

Tree.Allowed, Tree.Locked = Allowed, Locked

-- Brings the steps of a path into an order that the tree allows: a node needs its parents at their highest rank. One click on a locked node buys the
-- whole way to it, and nobody can see in which order. Otherwise the order stays as it was. This is only done when the path has changed.
local function Tidy(path, bridge)
  if path.tidy == #path.steps then
    return
  end

  local have, open, sorted, again = {}, {}, {}, true

  for index, step in ipairs(path.steps) do
    open[index] = step
  end

  while again do
    again = false

    for index = 1, #path.steps do
      local step = open[index]

      if step and (have[step[1]] or 0) == step[2] - 1 and Allowed(bridge, step[1], have) then
        sorted[#sorted + 1], have[step[1]], open[index], again = step, step[2], false, true
      end
    end
  end

  -- what can't be reached any more comes last
  for index = 1, #path.steps do
    if open[index] then
      sorted[#sorted + 1] = open[index]
      stuck[open[index]] = true
    end
  end

  path.steps, path.tidy, path.reach = sorted, #sorted, nil
end

-- The next steps of a path that can be paid: { steps = { { node, rank, cost, currency } }, cost = { currency -> sum }, next = the one that can't
-- be paid yet, later = the ones after it, bought = the ones that you have, done, all, wish = the goal that the steps lead to }. It keeps to
-- the order: when a step is too expensive the ones after it wait, too, unless they cost something else.
local function Work(path)
  local bridge, applied = Bridge(), Applied()

  if not bridge or not applied then
    return nil
  end

  Tidy(path, bridge)

  local result = { steps = {}, later = {}, bought = {}, cost = {}, done = 0, all = #path.steps, missing = 0 }
  local have, pool, shut = {}, {}, {}

  for id, rank in pairs(applied) do
    have[id] = rank
  end

  local function Take(step, wish)
    local id, rank = step[1], step[2]

    if (have[id] or 0) >= rank then
      result.done = result.done + (wish and 0 or 1)
      result.bought[#result.bought + 1] = { id, rank }
    else
      local button = BN.Call(bridge.NodeButton, id)

      if not button or button.classId or button.isMultipleChoice or rank > (BN.Call(bridge.MaxRank, id) or 0) then
        -- the tree has changed since then
        result.missing = result.missing + 1
      else
        local currency = BN.Call(bridge.Currency, button) or "ash"
        local cost = tonumber((BN.Call(bridge.Cost, button, rank))) or 0
        local locked = Locked(button, id, rank, have)
        local allowed = not locked and (have[id] or 0) == rank - 1 and Allowed(bridge, id, have)

        pool[currency] = pool[currency] or tonumber((BN.Call(bridge.Pool, currency))) or 0

        if allowed and not shut[currency] and #result.steps < MOST and pool[currency] >= cost then
          pool[currency] = pool[currency] - cost
          have[id] = rank
          result.steps[#result.steps + 1] = { id, rank, cost, currency }
          result.cost[currency] = (result.cost[currency] or 0) + cost
        else
          -- only a step that's too expensive makes the others wait. One that isn't allowed yet has to wait for its parent anyway.
          if allowed then
            shut[currency] = true
          end

          if allowed and not result.next then
            result.next = { id, rank, cost, currency, short = max(0, cost - pool[currency]) }
          end

          result.later[#result.later + 1] = { id, rank, cost, currency, locked = locked, wish = wish, stuck = stuck[step] and not allowed and not locked }
        end
      end
    end
  end

  for _, step in ipairs(path.steps) do
    Take(step)
  end

  -- what you want on top comes when all of your own steps are there, first what you've picked on the map
  if #result.steps == 0 and #result.later == 0 and path == Tree.Path() then
    for _, step in ipairs(Tree.ChosenSteps(MOST)) do
      Take(step, true)
    end

    result.wish = #result.steps + #result.later > 0 and Tree.ChosenFirst() or nil
  end

  if #result.steps == 0 and #result.later == 0 then
    local seen = {}

    for _, goal in ipairs(Goals(path)) do
      for _, step in ipairs(Toward(goal) or {}) do
        -- two goals can have the same steps in front of them
        if (have[step[1]] or 0) < step[2] and (seen[step[1]] or 0) < step[2] then
          seen[step[1]] = step[2]
          Take(step, true)
        end
      end

      result.wish = result.wish or #result.steps + #result.later > 0 and goal or nil
    end
  end

  return result
end

-- what the server has applied, as one number: a prestige or a purchase makes another one
local function Mark()
  local mark = 0

  for id, rank in pairs(Applied() or {}) do
    mark = mark + (id % 9973 + 1) * rank
  end

  return mark
end

-- for the tree that you follow, or for another one that you only look at
function Tree.Plan(path)
  local bridge = Bridge()

  path = path or Tree.Path()

  if not path or not bridge or not Tree.Ready() then
    return nil
  end

  local money = format("%d:%s:%s:%s:%s", #path.steps, Money(bridge), Mark(), table.concat(Goals(path), ","), Tree.ChosenMark())
  local kept = plans[path.id]

  if not kept or kept.money ~= money then
    kept = { Work(path), money = money }
    plans[path.id] = kept
  end

  return kept[1]
end

-- how many ashes you have for it, or nil when nobody knows
function Tree.Purse()
  local bridge = Bridge()

  return bridge and Tree.Ready() and tonumber((BN.Call(bridge.Pool, "ash"))) or nil
end

local WORDS = { ash = "ashes", shard = "shards", essence = "essence", artisan = "artisan souls" }
local ONE = { ash = "ash", shard = "shard", artisan = "artisan soul" }

-- "ashes", or "ash" when it's one
function Tree.Currency(currency, count)
  return count == 1 and ONE[currency] or WORDS[currency] or currency
end

function Tree.CostText(cost, short)
  local parts = {}

  for _, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
    if (cost[currency] or 0) > 0 then
      parts[#parts + 1] = (short and BN.Short or BN.Number)(cost[currency]) .. " " .. Tree.Currency(currency, cost[currency])
    end
  end

  return parts[1] and table.concat(parts, ", ") or "nothing"
end

-- how many steps can be bought now, what they cost in words, and which goal they lead to, or false when they're your own steps
function Tree.Offer()
  local now = Tree.Plan()

  if not now or #now.steps == 0 then
    return 0, "", false
  end

  return #now.steps, Tree.CostText(now.cost), now.wish or false
end

-- Buying

-- why it can't buy right now, or nil
function Tree.No()
  if not Bridge() or type(_G.ValidateAndSendLoadout) ~= "function" then
    return "Ebonhold's skill tree isn't there yet. Open it once."
  elseif not Tree.Ready() then
    return "The server hasn't sent your skill tree yet. Open it once."
  elseif UnitIsDeadOrGhost("player") then
    return "Not while you are dead."
  elseif UnitAffectingCombat("player") then
    return "Not during a fight."
  elseif GetUnitSpeed("player") > 0 then
    return "Stand still for a moment."
  elseif UnitCastingInfo("player") or UnitChannelInfo("player") then
    return "Not while you're casting."
  elseif #clicked > 0 or BN.Call(BN.Part("ClassTree", "HasPending")) then
    -- applying would buy those, too
    return "You've marked steps in your skill tree yourself. Apply them or take them back first."
  end
end

-- Asks the server how many ashes there are. Never while you're building the tree yourself, because its answer takes back what isn't applied yet.
function Tree.Ask()
  local frame = _G.skillTreeFrame

  if Tree.Ready() and not buying and #clicked == 0 and not (type(frame) == "table" and frame:IsVisible()) and not BN.Call(BN.Part("ClassTree", "HasPending")) then
    BN.Call(type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.RequestLoadoutFromServer)
  end
end

-- Ebonhold only asks the server for your ranks when its tree opens for the first time. Whoever hasn't done that since the login has none here, so this asks for them without the tree.
local fetchedAt = -99

function Tree.Fetch()
  local frame = _G.skillTreeFrame

  if Bridge() and not Applied() and GetTime() - fetchedAt > 20 and #clicked == 0 and not (type(frame) == "table" and frame:IsVisible()) then
    fetchedAt = GetTime()
    BN.Call(type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.RequestLoadoutFromServer)
  end
end

-- Marks these steps like clicks would, and applies them: { { node, rank, cost, currency }, ... }. wish: they aren't your own steps yet, so they become that when they're bought.
function Tree.Send(steps, wish)
  local bridge = Bridge()

  buying = { steps = steps, at = GetTime(), wish = wish }

  for _, step in ipairs(steps) do
    BN.Call(bridge.PoolAdd, step[4], -step[3])
    BN.Call(bridge.SetRank, step[1], step[2])
  end

  BN.Call(bridge.AfterChange)

  if not BN.Call(_G.ValidateAndSendLoadout) then
    failedAt = GetTime()
  end

  BN.Changed()

  return true
end

-- most: not more steps than that, because so many have been announced
function Tree.Buy(most)
  local why = Tree.No()
  local now = Tree.Plan()

  if why then
    BN.Say(why)
    return false
  elseif not now or #now.steps == 0 then
    return false
  end

  local steps = {}

  for index = 1, min(#now.steps, most or MOST) do
    steps[index] = now.steps[index]
  end

  return Tree.Send(steps, now.wish)
end

-- Your click on "Buy". The first time, and whenever it's another one's path, it asks, because nobody can undo it.
function Tree.AskBuy()
  local why, path = Tree.No(), Tree.Path()
  local count, cost = Tree.Offer()

  fails = 0

  if why then
    BN.Say(why)
  elseif count == 0 then
    return
  elseif (Book().bought and path.who or BN.Under(Book(), "boughtOf")[path.id] == (path.at or 0)) and (Tree.Buys() or Book().offered) then
    Tree.Buy(count)
  else
    -- The same question offers the rest, too. For your own tree the tick is there from the start: it's the way that you've gone before.
    BN.UI.Ask({ "buysteps", format("Buy %s?", BN.Plural(count, "step")) }, format("%s of \"%s\" for %s.\n\nWhat's bought in the skill tree can never be taken back.", BN.Plural(count, "step"),
      path.name, cost), "Buy them", function(more)
      Book().bought, Book().offered = true, true
      BN.Under(Book(), "boughtOf")[path.id] = path.at or 0

      if more then
        Book().buy, Book().buyAsked = true, true
      end

      Tree.Buy(count)
    end, "Not now", true, nil, not Tree.Buys() and { "And the next ones by itself, 5 seconds before with a No", path.who ~= nil } or nil)
  end
end

-- What the pointer says as long as there's something to buy, above all after a prestige. Not when it's bought for you anyway, and not after a "Not now". New ashes come with
-- an offering or a death, so from level 15 on it waits until they're enough for several steps.
function Tree.Show()
  if not BN.Switch.On("tree") then
    return nil
  end

  local rival = (Tree.Path() and Tree.Buys() or BN.Regrow.On()) and BN.RivalView("tree", "adds nodes", function()
    Book().buy, BN.opt.regrow = false, "off"
  end)

  if rival then
    return rival
  elseif BN.Regrow.Waits() and not Tree.Asleep() then
    return nil
  elseif not Tree.Path() or BN.me.steps.tree or Tree.Buys() or buying then
    return nil
  end

  local later = { "Not now", function()
    BN.me.steps.tree = "skip"
    BN.Changed()
  end, "\"My saved trees\" has the same button whenever you want it." }
  local count, cost, wish = Tree.Offer()

  if count > 0 and not wish and (UnitLevel("player") < 15 or count >= SEVERAL or #Tree.Plan().later == 0) then
    -- your own tree only has steps that you've bought once
    return { step = "tree", title = Tree.Path().who and "Buy back your skill tree" or "Buy the next steps of your tree", line = format("%s for %s", BN.Plural(count, "step"), cost),
      sign = "Head", button = { "Buy", Tree.AskBuy, "Buys them in the order of your saved tree." }, other = later }
  elseif Tree.Asleep() and UnitLevel("player") < 15 then
    return { step = "tree", title = "Open your skill tree once", line = "then one click buys it back", sign = "Head", other = later }
  end
end

-- has the server taken what was bought?
local function Check()
  if not buying then
    return
  end

  local applied, all = Applied() or {}, true

  for _, step in ipairs(buying.steps) do
    all = all and (applied[step[1]] or 0) >= step[2]
  end

  if all then
    BN.Say("%s of your skill tree bought.", BN.Plural(#buying.steps, "step"))

    -- the way to a goal is a part of your own way from now on
    local path = buying.wish and (Tree.Path() or Own(Tree.StepsNow(buying.steps) or {}))

    for _, step in ipairs(path and buying.steps or {}) do
      Add(path, step[1], step[2])
    end

    buying, plans, ranks, boughtAt, fails = nil, {}, nil, GetTime(), 0
    BN.Changed()
  elseif GetTime() - buying.at > PATIENCE then
    -- interrupted, or the server has said no. Ebonhold has put everything back.
    buying, plans, ranks, failedAt = nil, {}, nil, GetTime()
    fails = fails + 1

    if fails == 2 and Tree.Buys() and not BN.Regrow.Waits() then
      BN.Say("Buying your skill tree hasn't worked twice in a row. It's a cast, so stand still for it. I try again in ten minutes, or click \"Buy\" on the page Skill tree.")
    end

    BN.Changed()
  end
end

function Tree.Buying()
  return buying ~= nil
end

-- Lets it buy by itself, or not. The first time it asks, because nothing of it can be taken back.
function Tree.Switch(on)
  if on and not Book().buyAsked then
    Book().buy = false
    BN.UI.Ask("Buy the next steps for you?", "Whenever your ashes, shards, essence or artisan souls are enough for the next steps, I buy them in your order. You see it five seconds before, "
      .. "with a No.\n\nWhat has been bought in the skill tree can never be taken back. That's Ebonhold's rule, not mine.", "Yes, buy them", function()
      Book().buy, Book().buyAsked = true, true
      BN.Changed()
    end, "No")
  else
    Book().buy, fails = on, 0
  end

  BN.Changed()
end

-- does it buy by itself?
function Tree.Buys()
  return BN.Switch.On("tree") and Book().buy or false
end

local function Auto()
  -- you're building it yourself right now
  if #clicked > 0 then
    BN.StopSoon("tree")
  end

  if fails >= 2 and GetTime() - failedAt > AGAIN then
    fails = 0
  end

  -- back at level 1 it goes by another plan, see Regrow.lua
  if BN.Regrow.Waits() then
    BN.StopSoon("tree")
    return
  end

  if not Tree.Buys() or fails >= 2 or buying or BN.HasSoon("tree") or GetTime() - failedAt < 45 or not Tree.Path() or Tree.No() or BN.Rival("tree") then
    return
  end

  local count, cost, wish = Tree.Offer()

  -- every purchase is a cast, so single steps are collected for a while
  if count >= SEVERAL or count > 0 and GetTime() - boughtAt > COLLECT then
    BN.Soon({ key = "tree", text = "Buying " .. BN.Plural(count, "step"), why = wish and format("toward %s, for %s, that's final", (Tree.Node(wish)), cost) or format("of \"%s\", for %s, that's final",
      Tree.Path().name, cost), seconds = CALM, run = function()
      Tree.Buy(count)
    end, stop = function()
      failedAt = GetTime() + 600
      BN.Say("Not now. I ask again in ten minutes.")
    end, can = function()
      local why = Tree.No()

      return why == nil, why
    end })
  end
end

BN.Start(function()
  local loggedAt, warned, offered = GetTime(), false, 0

  for index = #Paths(), 1, -1 do
    local path = Paths()[index]

    if type(path) ~= "table" or type(path.steps) ~= "table" or not tonumber(path.id) then
      table.remove(Paths(), index)
    else
      path.reach, path.reachOf = nil, nil
    end
  end

  -- Only when it's needed: to buy your path, to offer it to you, or once to write down the tree that's there
  BN.Every(5, function()
    if GetTime() - loggedAt > 10 and not UnitAffectingCombat("player") and (Tree.Path() and (Tree.Buys() or not BN.me.steps.tree) or not Tree.Path() and not Book().looked) then
      Tree.Wake()
    end

    if not warned and Tree.Asleep() and Tree.Buys() and Tree.Path() then
      warned = true
      BN.Say("Open your skill tree once, then I can buy the next steps for you.")
    end
  end)
  -- the pointer offers to buy it back and the page shows it, so both have to hear when the tree is there, and when there are ashes for more
  BN.Every(1, function()
    local count = Tree.Ready() and (Tree.Path() and Tree.Offer() or 0) or -1

    if Tree.Ready() and Tree.Path() then
      Reached()
    end

    if count ~= offered then
      offered = count
      BN.Changed()
    end
  end)
  BN.Every(0.4, Watch)
  BN.Every(0.5, Check)
  BN.Every(4, Auto)
end)
BN.On("PLAYER_LOGOUT", function()
  for _, path in ipairs(BN.db and BN.db.paths or {}) do
    path.reach, path.reachOf = nil, nil
  end
end)

-- Codes: "BULLT1:My path:" and then the steps. A node's further ranks follow after a point: "a4,b7.3" is a4 once, and b7 up to rank 3.

function Tree.Code(path)
  local parts, index = {}, 1

  while path.steps[index] do
    local id, rank = path.steps[index][1], path.steps[index][2]
    local from = rank

    while path.steps[index + 1] and path.steps[index + 1][1] == id and path.steps[index + 1][2] == rank + 1 do
      index, rank = index + 1, rank + 1
    end

    parts[#parts + 1] = BN.Pack(id) .. (rank > 1 and "." .. BN.Pack(rank) .. (from > 1 and "." .. BN.Pack(from) or "") or "")
    index = index + 1
  end

  return format("BULLT1:%s:%s", path.name, table.concat(parts, ","))
end

-- How far somebody is in the Endless ones, as words: "Endless Harvest 119, Endless Growth 40", the highest ones first. text: the code of a tree. Then how many steps the tree has.
local endless = {}                      -- code -> { words, steps }

function Tree.Endless(text, most)
  if not text or text == "" then
    return nil, 0
  end

  local key = text .. (most or "")

  if not endless[key] then
    local path = Tree.Read(text)
    local top, list = {}, {}

    for _, step in ipairs(path and path.steps or {}) do
      top[step[1]] = max(top[step[1]] or 0, step[2])
    end

    for _, node in ipairs(Nodes()) do
      if node.infinite and (top[node.id] or 0) > 0 then
        local name = GetSpellInfo(type(node.spells) == "table" and node.spells[1] or 0)

        list[#list + 1] = name and { name, top[node.id] } or nil
      end
    end

    table.sort(list, function(a, b)
      if a[2] ~= b[2] then
        return a[2] > b[2]
      end

      return a[1] < b[1]
    end)

    for index, one in ipairs(list) do
      list[index] = (most or 99) >= index and one[1] .. " " .. one[2] or nil
    end

    -- the tree of the game may still be on its way
    if #Nodes() == 0 then
      return nil, path and #path.steps or 0
    end

    endless[key] = { list[1] and table.concat(list, ", ") or nil, path and #path.steps or 0 }
  end

  return endless[key][1], endless[key][2]
end

-- A link of the Skill Tree Builder on project-ebonhold.com: "...skill-tree-builder-v2?b=90-2000.3" is node 90 once, and node 2000 up to rank 3. It says
-- nothing about the order.
function Tree.Link(path)
  local parts, seen = {}, {}

  for _, step in ipairs(path.steps) do
    if not seen[step[1]] then
      seen[step[1]] = true
      parts[#parts + 1] = step[1]
    end
  end

  local reach = Reach(path)

  for index, id in ipairs(parts) do
    parts[index] = id .. (reach[id] > 1 and "." .. reach[id] or "")
  end

  return "https://www.project-ebonhold.com/tools/skill-tree-builder-v2?b=" .. table.concat(parts, "-")
end

local function ReadLink(text)
  local list = match(text, "skill%-tree%-builder[%w%-]*/?%?%S-b=([%d%.%-]+)")
  local ranks = {}

  for id, rank in gmatch((list or "") .. "-", "(%d+)%.?(%d*)%-") do
    ranks[tonumber(id)] = max(1, min(1000, tonumber(rank) or 1))
  end

  return next(ranks) and ranks or nil
end

-- A tree out of a text: { name, steps }, or nil and why not
function Tree.Read(text)
  local ranks = ReadLink(tostring(text or ""))

  if ranks then
    if not Bridge() or #Nodes() == 0 then
      return nil, "Open your skill tree once, then I can read this link."
    end

    local steps = Steps(ranks)

    return steps[1] and { name = "Skill Tree Builder", steps = steps } or nil
  end

  local name, list = match(tostring(text or ""), "BULLT1:([^:\r\n]*):([%w%.,]+)")

  if not list then
    return nil
  end

  local steps, seen = {}, {}

  for one in gmatch(list, "[^,]+") do
    local id, rank, from = match(one, "^(%w+)%.?(%w*)%.?(%w*)$")

    id, rank, from = BN.Unpack(id), BN.Unpack(rank) or 1, BN.Unpack(from) or 1

    -- the nodes without an end can have a high rank
    if id and rank <= 1000 then
      for level = from, rank do
        if (seen[id] or 0) == level - 1 and #steps < 4000 then
          steps[#steps + 1] = { id, level }
          seen[id] = level
        end
      end
    end
  end

  return #steps > 0 and { name = BN.Clean(name, NAME), steps = steps } or nil
end
