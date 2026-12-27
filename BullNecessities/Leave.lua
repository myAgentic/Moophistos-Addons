-- When you leave a dungeon, what the call board wanted from it and didn't get is given up, however far it was. Otherwise it sits in your quest log for good. The bar says it first, with a No
-- that counts for good, and gives way to whatever is more urgent. What's done isn't touched, it gets turned in (Board.lua).

local _, BN = ...

local max = math.max
local find, format, lower = string.find, string.format, string.lower

local CALM = 5                          -- seconds to say no
local GAP = 0.6                         -- seconds between two of them
local SURE = 8                          -- seconds after which it doesn't wait any longer for the name of the part that you're in
local MOST = 5                          -- so many dungeons that you've left are remembered
local PATIENT = 12                      -- so many seconds long everything else that the pointer wants to do goes first
local FIGHT = 30                        -- and so long it waits for the end of a fight
local LATER = 1.5                       -- seconds until it looks whether one is really gone
local TRIES = 5                         -- how often it tries, because in a loading screen that can get lost

local since = 0                         -- when the last loading screen was over
local first                             -- since when something waits to be given up

-- BN.me.visit is the dungeon that you're in, BN.me.visited are those that you've left with something open: { id = its map, wing, name, bosses = { name = true }, back = it's not the first
-- time }. BN.me.kept[number of a contract] = you've said that it stays.

-- the board's contracts for dungeons that are in your quest log and not done
local function Open()
  local list, quests, kept = {}, BN.Quests(), BN.Under(BN.me, "kept")

  -- right after the login the game can say that you have none
  for id in pairs(next(quests) and kept or {}) do
    kept[id] = quests[id] and kept[id] or nil
  end

  for id, quest in pairs(quests) do
    local one = BN.Contract(id)

    if one and one.category == 1 and not quest.done and not kept[id] and BN.State(one) == BN.TAKEN then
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
    if About(one, visit) then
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

  visit = visit or { id = here.id, name = here.name, bosses = {} }

  local _, bosses = BN.BossList()

  for _, boss in ipairs(bosses or {}) do
    if not here.bosses or here.bosses[BN.Plain(boss.name)] then
      visit.bosses[boss.name] = true
    end
  end

  visit.wing = (here.wing or 0) > 0 and here.wing or visit.wing
  BN.me.visit = visit
end

-- which of them are still in your quest log, and not done
local function Left(list)
  local left = {}

  for _, one in ipairs(list) do
    local quest = BN.Quest(one.questId)

    if quest and not quest.done then
      left[#left + 1] = one
    end
  end

  return left
end

local function Drop(list, try)
  for index, one in ipairs(list) do
    BN.After((index - 1) * GAP, function()
      if Left({ one })[1] then
        -- so that it isn't taken again the next moment (Raids.lua)
        BN.Under(BN.me, "left")[one.questId] = time()
        BN.giving = true
        BN.Call(BN.Part("Callboard", "Abandon"), one.questId)
        BN.giving = nil
      end
    end)
  end

  BN.After(#list * GAP, function() BN.AskBoard(true) end)
  BN.After((#list - 1) * GAP + LATER, function()
    local left = Left(list)

    if left[1] and try < TRIES then
      Drop(left, try + 1)
    end
  end)
end

-- Your yes on the page Toolbelt: all of them go back to the board, one after the other. A route that's on leaves them out.
function BN.GiveUpAll(list)
  for _, one in ipairs(list) do
    BN.Routes.Drop(one.questId)
  end

  Drop(list, 1)
end

-- you're outside: the dungeon that you were in is one that you've left
local function Outside()
  local visit, visited = BN.me.visit, BN.Under(BN.me, "visited")

  BN.me.visit = nil

  -- the finder has thrown you into the wrong one, and you go on to the next: that costs nothing
  if visit and (visit.back or not BN.Finder.Goal()) then
    table.insert(visited, 1, visit)
    visited[MOST + 1] = nil
  end
end

-- everything that goes back to the board, and the name of the dungeon that you've left last
local function Gather()
  local visited, list, name = BN.Under(BN.me, "visited"), {}, nil
  local here = BN.InDungeon()

  for index = #visited, 1, -1 do
    local now, later = Unfinished(visited[index])
    -- you're in there again, or in another part of it
    local again = here and here.id and here.id == visited[index].id

    for _, one in ipairs(again and {} or now) do
      list[#list + 1], name = one, Dungeon(visited[index]).name
    end

    if #now + #later == 0 then
      table.remove(visited, index)
    end
  end

  return list, name
end

-- That can happen anywhere, also while you look for the next dungeon or when you're in it already
local function Offer()
  local list, name = Gather()

  if #list == 0 then
    first = nil
    BN.StopSoon("leave")
    return
  end

  first = first or GetTime()

  local text, why = "Giving up " .. BN.Plural(#list, "board contract"), format("you've left %s", name)

  if BN.HasSoon("leave") then
    BN.SoonText("leave", text, why)
    return
  end

  BN.Soon({ key = "leave", lazy = max(0, first + PATIENT - GetTime()), text = text, why = why, more = BN.Titles(list) .. ".", seconds = CALM, can = function()
    if UnitAffectingCombat("player") and GetTime() - (first or 0) < FIGHT then
      return false, "Not during a fight"
    end

    return not BN.Traveling(), "Goes on after the trip"
  end, run = function()
    list, name = Gather()

    if list[1] then
      BN.Say("Given up, because you've left %s: %s. The call board still has %s.", name, BN.Titles(list), #list == 1 and "it" or "them")
      Drop(list, 1)
    end

    BN.me.visited = {}
  end, stop = function()
    list = Gather()

    for _, one in ipairs(list) do
      BN.Under(BN.me, "kept")[one.questId] = true
    end

    BN.me.visited = {}
    BN.Say(#list == 1 and "It stays in your quest log." or "They stay in your quest log.")
  end })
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
      Inside(here)
    end

    if not BN.opt.giveup then
      BN.StopSoon("leave")
      BN.me.visited = nil
      return
    elseif not here then
      Outside()
    end

    Offer()
  end)
end)
