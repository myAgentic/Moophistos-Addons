-- Back at level 1 the skill tree fills itself, as far as the ashes go. (Moophisto, December 31, 2026: "when i come back to level one it will automatically rebuild to the max possible, my soul ash tree".) It's a
-- tick that's off at first, because nothing that has been bought in there can ever be taken back.
--
-- What a life has brought comes some time after its end, so this waits for it and asks the server. Then it buys, and says so five seconds before, with a No: the steps of your saved tree in their order, what you've
-- picked on the map, your goals, what a prestige doesn't take, and then always the cheapest one that can come next. What's left goes into the Endless ones, because their ranks stay for good. Only ashes are spent. The
-- shards stay in the bank, where a prestige turns them into Soul Essence.
--
-- A prestige takes all ashes, spent or not. So right before one, what isn't spent goes into what stays.

local _, BN = ...

local Tree = BN.Tree
local concat, format, insert, sort = table.concat, string.format, table.insert, table.sort

local ASKS = { 3, 10, 25, 60, 120 }     -- so many seconds after you're back it asks the server how many ashes there are
local LONG = 30                         -- and so many seconds after the last time it doesn't wait for more
local CALM = 2                          -- seconds in which nothing more has come
local SAY, MORE, NOW = 5, 2, 0.5       -- seconds for a No: the first time in a life, when more ashes have come, and after a click of yours
local AGAIN, TRIES = 8, 3               -- seconds until it tries once more when something has interrupted it, and how often
local ASH = { ash = true }

local Regrow = {}

BN.Regrow = Regrow

Regrow.TIP = "When a life has ended and its ashes are there: first the steps of your saved tree, then always the cheapest one, and the rest goes into the Endless ones. Only ashes, no shards. You see it five seconds before, with a No."

local began, asked = nil, 0             -- since when it waits in this life, and how often it has asked
local purse, since = nil, 0             -- the ashes that aren't spent, and since when there are so many
local wait = SAY                        -- see there
local sent                              -- what's being bought: { steps, run(worked) = what comes after that }
local busy = false                      -- a prestige waits for it
local fails, failedAt, lost = 0, -99, 0
local plans = {}                        -- true or false -> { mark, plan }, see Regrow.Plan

-- Is it on? "auto" means off, and only on for whoever has Moophisto's key.
function Regrow.On()
  local how = BN.opt.regrow

  return BN.ready and BN.Switch.On("tree") and (how == "on" or how == "auto" and BN.Quick.Allowed()) or false
end

function Regrow.Switch(on)
  if on and not BN.db.askedRegrow then
    BN.UI.Ask("Fill your skill tree at level 1?", "When a life has ended and its ashes are there, I spend them in your skill tree: first the steps of your saved tree, then always the cheapest one, and the rest goes into the "
      .. "Endless ones. Your shards stay for the next prestige. You see it five seconds before, with a No.\n\nWhat has been bought in the skill tree can never be taken back. That's Ebonhold's rule, not mine.", "Yes, fill it",
      function()
        BN.opt.regrow, BN.db.askedRegrow = "on", true
        BN.Changed()
      end, "No")
  else
    BN.opt.regrow = on and "on" or "off"
  end

  BN.Changed()
end

-- Is it waiting for the ashes of the last life, or about to spend them? Then nothing else buys steps, and the pointer doesn't offer any.
function Regrow.Waits()
  return BN.ready and (busy or BN.me.regrow and Regrow.On()) and true or false
end

-- does a prestige wait for what it buys?
function Regrow.Busy()
  return busy
end

-- What to buy

-- the steps that a prestige doesn't take, the cheapest one first. Nothing but others of them is in front of them.
local function Lasting(Try, have)
  local list, again = {}, true

  for _, node in ipairs(Tree.Nodes()) do
    if node.permanent and not node.infinite and not node.classId and (node.currency or "ash") == "ash" and type(node.soulPointsCosts) == "table" then
      insert(list, node)
    end
  end

  sort(list, function(a, b)
    local one, other = tonumber(a.soulPointsCosts[1]) or 0, tonumber(b.soulPointsCosts[1]) or 0

    if one ~= other then
      return one < other
    end

    return a.id < b.id
  end)

  while again do
    again = false

    for _, node in ipairs(list) do
      while Try(node.id, (have[node.id] or 0) + 1) do
        again = true
      end
    end
  end
end

-- The Endless ones for what's left: those that are your goals, then those that you've begun with. When there are none of them, or when nothing is worth saving any more, also the ones for everybody.
local function Endless(all)
  local tiers, goals = BN.Part("SkillTree", "InfiniteTiers"), {}
  local owner = type(tiers) == "table" and type(tiers.CLASS_NODE) == "table" and tiers.CLASS_NODE or {}
  local applied, mine = Tree.Applied() or {}, Tree.CLASS[BN.class]
  local wished, begun, others = {}, {}, {}

  for _, id in ipairs(Tree.Goals()) do
    goals[id] = true
  end

  for _, node in ipairs(Tree.Nodes()) do
    local class = owner[node.id]

    if node.infinite and not node.classId and (node.currency or "ash") == "ash" and (not class or class == mine) then
      if goals[node.id] then
        insert(wished, node.id)
      elseif (applied[node.id] or 0) > 0 then
        insert(begun, node.id)
      elseif not class then
        insert(others, node.id)
      end
    end
  end

  return { wished, begun, (all or not wished[1] and not begun[1]) and others or nil }
end

-- your saved tree, what you've picked, and your goals
local function Yours(Try, path)
  local again = path ~= nil

  -- the way of one can come later in the list
  while again do
    again = false

    for _, step in ipairs(path.steps) do
      again = Try(step[1], step[2]) or again
    end
  end

  for _, step in ipairs(Tree.ChosenState().pay) do
    Try(step[1], step[2])
  end

  for _, goal in ipairs(Tree.Goals()) do
    local _, _, _, node = Tree.Node(goal)

    -- one that never ends gets what's left
    for _, step in ipairs(not (node and node.infinite) and Tree.Toward(goal) or {}) do
      Try(step[1], step[2])
    end
  end
end

local function Mark(path)
  return format("%s:%d:%d:%s", tostring(Tree.Mark()), path and path.id or 0, path and #path.steps or 0, concat(Tree.Goals(), ","))
end

-- What the ashes pay for right now, see Tree.CheapPlan. stays: only what a prestige doesn't take. nil as long as nobody can read the tree.
function Regrow.Plan(stays)
  if not Tree.Ready() then
    return nil
  end

  stays = stays and true or false

  local path, kept = Tree.Path(), plans[stays]

  if kept and kept.mark == Mark(path) then
    return kept.plan
  end

  local plan = Tree.CheapPlan(ASH, { last = Endless(stays), only = stays and function() return false end or nil, first = function(Try, have)
    if not stays then
      Yours(Try, path)
    end

    Lasting(Try, have)
  end })

  -- looking at what's picked can take something off it that's bought by now, so the mark comes after it
  plans[stays] = { mark = Mark(path), plan = plan }

  return plan
end

-- how many steps a plan has, and what they cost, in words
local function Words(plan)
  return BN.Tongue(BN.Plural(#plan.steps, "step")), BN.Tongue(Tree.CostText(plan.cost, true))
end

-- What a prestige puts into steps that stay before it takes the rest: the plan, or nil when there's nothing
function Regrow.Saves()
  local plan = BN.Switch.On("tree") and Regrow.Plan(true) or nil

  return plan and plan.steps[1] and plan or nil
end

-- Buying

local function Can()
  local why = Tree.No()

  return why == nil, why
end

local function Send(plan, run)
  sent = { steps = plan.steps, run = run }
  Tree.Send(plan.steps, plan.steps[1][1])
end

-- has the server taken what was sent?
local function Settle()
  local one = sent

  if not one or Tree.Buying() then
    return
  end

  local applied, all = Tree.Applied() or {}, true

  for _, step in ipairs(one.steps) do
    all = all and (applied[step[1]] or 0) >= step[2]
  end

  sent = nil
  one.run(all)
end

-- Right before a prestige: what isn't spent would be gone, so it goes into what stays, and then comes run().
function Regrow.Before(run)
  local plan = Regrow.Saves()

  -- when it doesn't work at all, that's no reason not to prestige
  if not plan or lost >= TRIES then
    lost = 0
    return run()
  elseif busy then
    return
  end

  local steps, cost = Words(plan)

  busy = true
  BN.Soon({ key = "stays", text = "First into what stays", why = BN.Speak("%s for %s, and then the prestige", steps, cost), seconds = 1, can = Can, run = function()
    local now = Regrow.Saves()

    if not now then
      busy = false
      return run()
    end

    Send(now, function(worked)
      busy, lost = false, worked and 0 or lost + 1

      if worked then
        run()
      else
        BN.Say("Something has interrupted it, and buying is a cast. Stand still, and click once more.")
      end

      BN.Changed()
    end)
  end, stop = function()
    busy = false
    BN.Changed()
  end })
  BN.Changed()
end

-- your click: not a prestige, but the tree, and right now
function Regrow.Now()
  wait = NOW
end

local function Over(words)
  BN.me.regrow = nil

  if words then
    BN.Say(words)
  end

  BN.Changed()
end

local function Announce(plan)
  local steps, cost = Words(plan)

  BN.Soon({ key = "regrow", text = "Filling your skill tree", why = BN.Speak("%s for %s, that's final", steps, cost), seconds = wait, can = Can, run = function()
    local now = Regrow.Plan()

    if not now or not now.steps[1] then
      return
    end

    Send(now, function(worked)
      fails = worked and 0 or fails + 1

      if worked then
        wait = MORE
      elseif fails >= TRIES then
        Over("Filling your skill tree hasn't worked three times in a row. It's a cast, so stand still for it. \"Buy all I can pay\" on the map of the skill tree does it with one click.")
      else
        failedAt = GetTime()
      end
    end)
  end, stop = function()
    Over("Then it stays as it is in this life. \"Buy all I can pay\" on the map of the skill tree does it with one click.")
  end })
end

-- twice a second
local function Look()
  Settle()

  local level, was, now = UnitLevel("player") or 0, BN.me.regrowlast, GetTime()

  if level < 1 then
    return
  end

  BN.me.regrowlast = level

  if was and level < was then
    BN.me.regrow, began, asked, purse, fails, wait = true, now, 0, nil, 0, SAY
  end

  if not Regrow.On() then
    BN.me.regrow = nil
  end

  if not BN.me.regrow or busy then
    BN.StopSoon("regrow")
    return
  elseif sent or UnitIsDeadOrGhost("player") or UnitAffectingCombat("player") then
    return
  end

  -- after a /reload it begins to wait once more
  began = began or now

  if not Tree.Ready() then
    Tree.Wake()
  end

  if ASKS[asked + 1] and now - began >= ASKS[asked + 1] then
    asked = asked + 1
    Tree.Ask()
  end

  local ashes = Tree.Purse()

  if ashes ~= purse then
    purse, since = ashes, now
  end

  -- first it has to be clear whether there's a prestige now, because that takes all of it
  local holds = BN.Quick.Holds(since)
  local ready = ashes and asked > 0 and not holds and now - since >= CALM and now - failedAt >= AGAIN and not Tree.Buying() and not BN.Rival("tree")
  local plan = ready and Regrow.Plan() or nil

  if plan and plan.steps[1] then
    if not BN.HasSoon("regrow") then
      Announce(plan)
    end

    return
  end

  BN.StopSoon("regrow")

  if not holds and asked >= #ASKS and now - began > ASKS[#ASKS] + LONG then
    Over()
  end
end

BN.Start(function()
  BN.Every(0.5, Look)
end)
