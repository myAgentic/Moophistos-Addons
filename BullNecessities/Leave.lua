-- When you leave a dungeon, what the call board wanted from it and didn't get is given up. Otherwise it sits in your quest log for good. The bar
-- says it first, with a No. What's done isn't touched, it gets turned in (Board.lua), and what takes several visits keeps what it has.

local _, BN = ...

local find, format, lower = string.find, string.format, string.lower

local CALM = 8                          -- seconds to say no
local GAP = 0.6                         -- seconds between two of them
local SURE = 8                          -- seconds after which it doesn't wait any longer for the name of the part that you're in
local MOST = 5                          -- so many dungeons that you've left are remembered

local since = 0                         -- when the last loading screen was over

-- BN.me.visit is the dungeon that you're in, BN.me.visited are those that you've left with something open: { id = its map, wing, name, had = { number of
-- a contract = what it had when you came in }, bosses = { name = true }, over = everything there was done, back = it's not the first time }

local function Progress(quest)
  local sum = 0

  for _, part in ipairs(quest.parts) do
    sum = sum + (part.have or 0)
  end

  return sum
end

-- the board's contracts for dungeons that are in your quest log and not done
local function Open()
  local list = {}

  for id, quest in pairs(BN.Quests()) do
    local one = BN.Contract(id)

    if one and one.category == 1 and not quest.done and BN.State(one) == BN.TAKEN then
      list[#list + 1] = one
    end
  end

  table.sort(list, function(a, b) return a.questId < b.questId end)

  return list
end

local function Dungeon(visit)
  local whole = visit.id and BN.Dungeon(visit.id)

  return whole and (BN.Wings(whole) or {})[visit.wing or 0] or whole or { name = visit.name, names = { BN.Plain(visit.name) } }
end

-- is it about the dungeon of this visit? Some only name a boss, "Wanted: Loken".
local function About(one, visit)
  if BN.Level.About(one, Dungeon(visit)) then
    return true
  end

  local text = lower(format("%s %s", one.title or "", one.objectives or ""))

  for name in pairs(visit.bosses) do
    if find(text, lower(name), 1, true) then
      return true
    end
  end

  return false
end

-- Will you go in there again? For the Spirit Healer's contract, or because the finder looks for it.
local function Wanted(one, visit)
  local taken = BN.Healer.Taken()

  for _, goal in ipairs({ taken and BN.Healer.Dungeon(taken) or false, BN.Finder.Goal() or false }) do
    if goal and goal.id and goal.id == visit.id and (not goal.wing or BN.Level.About(one, goal)) then
      return true
    end
  end

  return false
end

-- What is given up for a dungeon that you've left. The second list has those that wait, because you want to go in again.
local function Unfinished(visit)
  local list, later = {}, {}

  for _, one in ipairs(Open()) do
    local have = Progress(BN.Quest(one.questId))

    -- it takes several visits when it had something before this one, or when there was nothing left to do and it still isn't done
    if About(one, visit) and (visit.had[one.questId] or 0) == 0 and not (visit.over and have > 0) then
      local goes = Wanted(one, visit) and later or list

      goes[#goes + 1] = one
    end
  end

  return list, later
end

local function Same(visit, here)
  return visit.id == here.id and (visit.id or visit.name == here.name) and ((visit.wing or 0) == 0 or (here.wing or 0) == 0 or visit.wing == here.wing)
end

-- you're inside: which one it is, and what's still open there
local function Inside(here)
  local visit, visited = BN.me.visit, BN.Under(BN.me, "visited")

  if BN.Wings(here) and GetTime() - since < SURE then
    -- a part of a dungeon that has no name yet
    return
  elseif visit and not Same(visit, here) then
    visit = nil
  end

  -- back in the one that you've just left
  for index = #visited, 1, -1 do
    if not visit and Same(visited[index], here) then
      visit = table.remove(visited, index)
      visit.back = true
    end
  end

  if not visit then
    visit = { id = here.id, name = here.name, had = {}, bosses = {} }

    for _, one in ipairs(Open()) do
      visit.had[one.questId] = Progress(BN.Quest(one.questId))
    end
  end

  local _, bosses = BN.BossList()
  local count = BN.Bosses(here)

  for _, boss in ipairs(bosses or {}) do
    if not here.bosses or here.bosses[BN.Plain(boss.name)] then
      visit.bosses[boss.name] = true
    end
  end

  -- the finder can be content while some are still alive, so the server's list goes first
  visit.over = count and count.cleared or not count and BN.Finder.Paid() or visit.over
  visit.wing = (here.wing or 0) > 0 and here.wing or visit.wing
  BN.me.visit = visit
end

local function Drop(list, index)
  local one = list[index]
  local quest = one and BN.Quest(one.questId)

  if not one then
    return BN.AskBoard(true)
  elseif quest and not quest.done then
    BN.giving = true
    BN.Call(BN.Part("Callboard", "Abandon"), one.questId)
    BN.giving = nil
  end

  BN.After(GAP, function() Drop(list, index + 1) end)
end

-- Your yes on the page Toolbelt: all of them go back to the board, one after the other. A route that's on leaves them out.
function BN.GiveUpAll(list)
  for _, one in ipairs(list) do
    BN.Routes.Drop(one.questId)
  end

  Drop(list, 1)
end

local function Outside()
  local visit, visited = BN.me.visit, BN.Under(BN.me, "visited")

  if visit then
    BN.me.visit = nil

    -- the finder has thrown you into the wrong one, and you go on to the next
    if visit.back or not BN.Finder.Goal() then
      table.insert(visited, 1, visit)
      visited[MOST + 1] = nil
    end
  end

  local list, name = {}, nil

  for index = #visited, 1, -1 do
    local now, later = Unfinished(visited[index])

    for _, one in ipairs(now) do
      list[#list + 1], name = one, Dungeon(visited[index]).name
    end

    if #now + #later == 0 then
      table.remove(visited, index)
    end
  end

  if #list == 0 or BN.Finder.Goal() then
    BN.StopSoon("leave")
  elseif not BN.HasSoon("leave") then
    BN.Soon({ key = "leave", text = "Giving up " .. BN.Plural(#list, "board contract"), why = format("you've left %s", name), seconds = CALM, can = function()
        return not UnitAffectingCombat("player"), "Not during a fight"
      end, run = function()
        BN.Say("Given up, because you've left %s: %s. The call board still has %s.", name, BN.Titles(list), #list == 1 and "it" or "them")
        BN.me.visited = {}
        Drop(list, 1)
      end, stop = function()
        BN.me.visited = {}
        BN.Say(#list == 1 and "It stays in your quest log." or "They stay in your quest log.")
      end })
  end
end

BN.On("PLAYER_ENTERING_WORLD", function() since = GetTime() end)

BN.Start(function()
  BN.Every(1, function()
    -- a ghost runs back to its body
    if UnitIsDeadOrGhost("player") or not BN.Board() then
      return
    end

    local here = BN.InDungeon()

    if here then
      BN.StopSoon("leave")
      Inside(here)
    elseif BN.opt.giveup then
      Outside()
    else
      BN.me.visit, BN.me.visited = nil, nil
    end
  end)
end)
