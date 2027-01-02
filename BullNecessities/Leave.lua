-- When you leave a dungeon, what the call board wanted from it and didn't get is given up, however far it was. Otherwise it sits in your quest log for good. When this addon takes you out it goes back
-- before that, because behind the loading screen the next dungeon may be on already. When you've left by yourself the bar says it first, with a No that counts for good, and gives way to whatever is more
-- urgent. The finder waits for it before it joins again. What's done isn't touched, it gets turned in (Board.lua).
--
-- A raid is left and entered again in one evening, and some of its contracts take several bosses. So there only what you haven't begun with goes back, half a minute after you've left, and it comes again in there.

local _, BN = ...

local max = math.max
local format = string.format

local CALM = 3                          -- seconds to say no
local GAP = 0.25                        -- seconds between two of them
local SURE = 8                          -- seconds after which it doesn't wait any longer for the name of the part that you're in
local MOST = 5                          -- so many dungeons that you've left are remembered
local PATIENT = 12                      -- so many seconds long everything else that the pointer wants to do goes first
local FIGHT = 30                        -- and so long it waits for the end of a fight
local LATER = 1.5                       -- seconds until it looks whether one is really gone
local TRIES = 5                         -- how often it tries, because in a loading screen that can get lost
local SETTLED, FOUND = 8, 40            -- seconds after a loading screen: things have settled, and nothing more comes to light
local OUTSIDE = 30                      -- so many seconds outside of a raid, because you may only be on your way back in
local DUNGEON, RAID = 1, 2              -- the board's kinds

local since = 0                         -- when the last loading screen was over
local first                             -- since when something waits to be given up
local busy = 0                          -- until when some of them are on their way back to the board
local going = {}                        -- number of a contract -> until when it's one of those

-- BN.me.visit is the dungeon that you're in, BN.me.visited are those that you've left with something open: { id = its map, wing, name, bosses = { name = true }, back = it's not the first
-- time }. BN.me.raid is the raid that you're in or that you've left, see Raids.Now. BN.me.kept[number of a contract] = you've said that it stays.

-- the board's contracts for dungeons, or for raids, that are in your quest log and not done
local function Open(kind)
  local list, quests, kept = {}, BN.Quests(), BN.Under(BN.me, "kept")

  -- right after the login the game can say that you have none
  for id in pairs(next(quests) and kept or {}) do
    kept[id] = quests[id] and kept[id] or nil
  end

  for id, quest in pairs(quests) do
    local one = BN.Contract(id)

    if one and one.category == (kind or DUNGEON) and not quest.done and not kept[id] and (going[id] or 0) < GetTime() and BN.State(one) == BN.TAKEN then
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

  local text = format("%s %s", one.title or "", one.objectives or "")

  for name in pairs(visit.bosses) do
    if BN.Names(text, name) then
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

-- this dungeon as a visit. visit: what's known of it already
local function Visit(here, visit)
  visit = visit or { id = here.id, name = here.name, bosses = {} }

  local _, bosses = BN.BossList()

  for _, boss in ipairs(bosses or {}) do
    if not here.bosses or here.bosses[BN.Plain(boss.name)] then
      visit.bosses[boss.name] = true
    end
  end

  visit.wing = (here.wing or 0) > 0 and not BN.WingGuessed(here) and here.wing or visit.wing

  return visit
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

  BN.me.visit = Visit(here, visit)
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
  busy = max(busy, GetTime() + (#list - 1) * GAP + 0.3)

  for index, one in ipairs(list) do
    going[one.questId] = GetTime() + index * GAP + LATER + 1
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

-- The finder has thrown you into the wrong one, and you go on to the next. Whoever has a call board in the Toolbelt can take its contracts again when he comes here once more. Everybody else would have to go
-- back to a board for that, so there it costs nothing.
local function Spared()
  local goal = BN.Finder.Goal()

  return goal ~= nil and goal.id ~= nil and not BN.Owns("callboard")
end

-- the call board's contracts are a matter of two modules
local function Gives()
  return BN.opt.board and BN.opt.giveup and (BN.Switch.May("routes") or BN.Switch.May("level"))
end

-- Out of the finder's dungeon. What the board wanted from here goes back first.
function BN.LeaveDungeon()
  local here = Gives() and BN.Board() and not Spared() and BN.InDungeon()
  local visit = here and Visit(here, BN.me.visit and Same(BN.me.visit, here) and BN.me.visit or nil)
  local list = visit and Unfinished(visit) or {}

  local function Out()
    if IsInInstance() then
      LFGTeleport(true)
    end
  end

  if list[1] then
    BN.Say("Given up, because you've left %s: %s. The call board still has %s.", Dungeon(visit).name, BN.Titles(list), #list == 1 and "it" or "them")
    Drop(list, 1)
  end

  -- a game that wants a click for it doesn't wait
  if list[1] and not BN.Blocked("LFGTeleport") then
    BN.After(busy - GetTime(), Out)
  else
    Out()
  end
end

-- you're outside: the dungeon that you were in is one that you've left
local function Outside()
  local visit, visited = BN.me.visit, BN.Under(BN.me, "visited")

  BN.me.visit = nil

  if visit and (visit.back or not Spared()) then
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

  BN.Soon({ key = "leave", lazy = not BN.Finder.On() and max(0, first + PATIENT - GetTime()) or nil, text = text, why = why, more = BN.Titles(list) .. ".", seconds = CALM, can = function()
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

-- Those that you haven't begun with. Only somebody with a call board in the Toolbelt gets them again in there.
local function Untouched(kind)
  local list = {}

  for _, one in ipairs(BN.Owns("callboard") and Open(kind) or {}) do
    local begun = BN.OnlyOnce(one)

    for _, part in ipairs(BN.Quest(one.questId).parts) do
      begun = begun or part.done or (part.have or 0) > 0
    end

    list[#list + 1] = not begun and one or nil
  end

  return list
end

-- Until 1.3.1 this addon took every contract that the board had for a dungeon, wherever you were, and until 1.3.6 those for raids. As long as you haven't begun with one of those it goes back, once, and
-- comes again by itself when you're in there.
local EARLY = {
  { key = "early", tick = "dungeons", kind = DUNGEON, what = "dungeon contract", say = "Given back to the call board: %s. From now on a dungeon's contracts only come once you're in that dungeon." },
  { key = "earlyRaids", tick = "raids", kind = RAID, what = "raid contract", say = "Given back to the call board: %s. From now on a raid's contracts only come once you're in that raid." },
}

local function Early(it)
  local waited = GetTime() - since

  if BN.me[it.key] or IsInInstance() or waited < SETTLED or not BN.Does(it.tick) then
    BN.StopSoon(it.key)
    return
  end

  local list = Untouched(it.kind)

  if #list == 0 then
    BN.StopSoon(it.key)
    BN.me[it.key] = waited > FOUND or nil
    return
  end

  local text = "Giving back " .. BN.Plural(#list, it.what)

  if BN.HasSoon(it.key) then
    BN.SoonText(it.key, text, "you get them again in there")
    return
  end

  BN.Soon({ key = it.key, lazy = 0, text = text, why = "you get them again in there", more = BN.Titles(list) .. ".", seconds = 2 * CALM, can = function()
    return not UnitAffectingCombat("player"), "Not during a fight"
  end, run = function()
    BN.me[it.key] = true
    BN.Say(it.say, BN.Titles(list))
    Drop(list, 1)
  end, stop = function()
    BN.me[it.key] = true
    BN.Say("They stay in your quest log.")
  end })
end

-- What's still open for the raid that you've left, as far as you haven't begun with it
local function OfRaid(raid)
  local list = {}

  for _, one in ipairs(Untouched(RAID)) do
    list[#list + 1] = BN.Raids.About(one, raid) and one or nil
  end

  return list
end

local function AfterRaid()
  local raid, waited = BN.me.raid, GetTime() - since

  if not raid or IsInInstance() or waited < OUTSIDE or not BN.me.earlyRaids then
    BN.StopSoon("raid")
    return
  end

  local list = OfRaid(raid)

  if #list == 0 then
    BN.StopSoon("raid")
    BN.me.raid = waited < OUTSIDE + FOUND and raid or nil
    return
  end

  local text, why = "Giving back " .. BN.Plural(#list, "raid contract"), format("you've left %s", raid.name)

  if BN.HasSoon("raid") then
    BN.SoonText("raid", text, why)
    return
  end

  BN.Soon({ key = "raid", lazy = 0, text = text, why = why, more = BN.Titles(list) .. ".", seconds = CALM, can = function()
    return not UnitAffectingCombat("player"), "Not during a fight"
  end, run = function()
    list, BN.me.raid = OfRaid(raid), nil

    if list[1] then
      BN.Say("Given back, because you've left %s: %s. You get them again in there.", raid.name, BN.Titles(list))
      Drop(list, 1)
    end
  end, stop = function()
    for _, one in ipairs(OfRaid(raid)) do
      BN.Under(BN.me, "kept")[one.questId] = true
    end

    BN.me.raid = nil
    BN.Say("They stay in your quest log.")
  end })
end

BN.On("PLAYER_ENTERING_WORLD", function() since = GetTime() end)

local function Look()
  -- a ghost runs back to its body
  if UnitIsDeadOrGhost("player") or not BN.Board() then
    return
  end

  local here = BN.InDungeon()

  if here then
    Inside(here)
  end

  BN.me.raid = BN.Raids.Now(BN.me.raid) or BN.me.raid

  if not Gives() then
    BN.StopSoon("leave")
    BN.StopSoon("raid")
    BN.me.visited, BN.me.raid = nil, nil
    return
  elseif not here then
    Outside()
  end

  Offer()
  AfterRaid()

  for _, it in ipairs(EARLY) do
    Early(it)
  end
end

-- Is something of the last dungeon still on its way back to the board, or about to be? The finder waits for that.
function BN.GivingUp()
  BN.Safe(Look)

  return BN.HasSoon("leave") or GetTime() < busy
end

BN.Start(function()
  BN.Every(1, Look)
end)
