-- Moovelong: from level 1 to 80 with as much contract bonus on the way as possible. It's Moophisto's own way of leveling, and it never is a
-- list to read: there's always one thing to do next, with the hand to it. What is next comes from your level, your contract, your quests and
-- the dungeon that you're in, so it can begin anywhere and goes on after a break.

local _, BN = ...

local max = math.max
local find, format, lower = string.find, string.format, string.lower

local RUNS = 10                         -- so many dungeons an hour at level 80, for all characters together
local HOLD = 608                        -- the Violet Hold
local DEADMINES = 36
local HILL, HILL_TIL = 4, 25            -- the waystone of Sentinel Hill with a Spirit Healer next to it, and up to which level the guide goes there
local CLOSE = 150                       -- yards that you walk rather than take a waystone
local BESIDE = 350                      -- yards around a waystone in which nobody is brought to it
local INSIDE = 90                       -- so many yards around the middle of a mine you're in it
local AGAIN = 25                        -- seconds until it tries a trip again that didn't happen
local HALF_DAY = 43200
local NEARBY = 400                      -- yards that are worth it for a call board
local TOO_FAR, AROUND = 1500, 2000      -- yards: so far nobody below level 15 is sent to Moonbrook, and so far around you it looks for another place

local Level = {}

BN.Level = Level

-- what the button is called that begins it
function Level.StartWord()
  return UnitLevel("player") < 80 and "Start leveling" or "Start Moovelong"
end

local on = false
local offered = false                   -- has it asked for a build since the login?
local choice = 1                        -- which of the good places for killing the hand shows
local current                           -- what to do now, made fresh twice a second
local completed                         -- quests that the server says are done

-- The road, for the page: name, from which level, title, what happens there
Level.ROAD = {
  { "tree", 1, "Spend your ashes", "Your skill tree makes the start easy. Last Resort in it saves your bonus when you'd die." },
  { "mines", 1, "Level to 15 in Moonbrook", "Defias Pillagers and Looters, next to the waystone of the Deadmines. Without that waystone it begins near you." },
  { "contracts", 15, "Contracts and dungeons", "The Deadmines first, then always the highest bonus. The contracts are from the Spirit Healer.", "Dungeons, one after the other",
    "With the finder, whichever comes, for experience and orbs. Creatures in between. No contracts." },
  { "arena", 65, "Ring of Blood in Nagrand", "Six fights in a row, for a lot of experience. In the second one kill both twins: the quest is complete after one of them, but the next fight only comes when both are dead. No quest at Gurgthock? Then somebody has left a boss alive there, mostly one of the twins. Kill it, and it goes on." },
  { "north", 71, "Valiance Keep and Warsong Hold", "Four short quests, all within a few steps." },
  { "dalaran", 74, "The way to Dalaran", "Two quests that are done in minutes." },
  { "last", 75, "Not 80 yet?", "A small chain right next to Warsong Hold." },
  { "top", 80, "Level 80", "Fill the bonus to 400%, one run with the finder for ten times the orbs, the Violet Hold ten times, then offer your ashes." },
}

-- There are two ways to level 80: with contracts from the Spirit Healer for the full bonus, or only fast, without them. BN.me.way: "bonus", "fast", or nil as long as you haven't said.
function Level.Fast()
  return BN.me.way == "fast" and UnitLevel("player") < 80
end

function Level.SetWay(way)
  BN.me.way, BN.me.byFoot = way, nil
  BN.Finder.Stop()

  for _, key in ipairs({ "find", "trip", "contract" }) do
    BN.StopSoon(key)
  end

  Level.Look()
  BN.Changed()
end

-- a step of the road on your way: its title, and what happens there
function Level.Words(step)
  if step[5] and Level.Fast() then
    return step[5], step[6]
  end

  return step[3], step[4]
end

function Level.On()
  return on
end

local function Steps()
  return BN.me.steps
end

function Level.IsDone(name)
  return Steps()[name] ~= nil
end

function Level.SetDone(name, value)
  Steps()[name] = value
  BN.Changed()
end

-- A new run: you're at a lower level than before, so everything begins again
local function NewRun()
  local level = UnitLevel("player")

  if (BN.me.level or 0) > level + 1 then
    BN.me.steps, BN.me.chosen, BN.me.noContract, BN.me.quests, BN.me.offers, Level.gift, Level.offering = {}, nil, nil, nil, nil, nil, nil
    BN.me.noFind, BN.me.noBoard, BN.me.askedBuild, BN.me.nearMe = nil, nil, nil, nil
    completed = nil
  end

  BN.me.level = level
end

-- Traveling: the button that goes with a place

local function Trip(spot)
  local stone, far = BN.Trip(spot)

  return stone and { "Teleport", function() BN.Go(stone) end, format("To %s, %s from there.", stone.name, BN.Plural(BN.Round(far), "yard")) } or nil, stone
end

local after                             -- { stone, at }: the waystone for as soon as you're out of the finder's dungeon
local went, wentTo, wentInside = -99, nil, false -- when the last trip has begun, to which waystone, and whether that was in a dungeon
local due                               -- { tries, at }: it's time for a trip by itself, see below

-- The finder has its own way out of its dungeon, the eye at the minimap. It works in a fight and on the run, too, with half of the dungeon behind you, and a waystone doesn't.
local LOOT = 4                          -- seconds to loot the last boss when something else still fights you
local refused                           -- when the eye's way has been tried in a fight, and you're still in there

local function ByTheEye()
  return IsInInstance() and IsPartyLFG and IsPartyLFG() and not UnitIsDeadOrGhost("player") and true or false
end

-- are you there already? As long as nobody knows where you are it's a no.
local function AtStone(stone)
  return (BN.Far(stone) or 9999) < BESIDE
end

function BN.Go(stone)
  after, went, wentTo, wentInside = nil, GetTime(), stone and stone.id, IsInInstance() and true or false
  BN.StopSoon("trip")

  -- the finder's group is teleported out first, that always works
  if ByTheEye() and (not BN.NoTrip(true) or UnitAffectingCombat("player")) then
    after, refused = { stone = stone, at = GetTime() }, UnitAffectingCombat("player") and GetTime() or nil
    BN.Say("Out of here first, then on to %s.", stone.name)
    BN.LeaveDungeon()

    return true
  end

  local ok, why = BN.Travel(stone)

  if not ok then
    BN.Say(why)
  end

  return ok
end

BN.On("PLAYER_ENTERING_WORLD", function()
  refused = nil

  -- a waystone that didn't answer inside is worth another try out here
  if wentInside and not after and not IsInInstance() then
    wentTo, wentInside = nil, false
  end

  -- The finder puts you back where you were when you joined it. That's often the place where the trip would go, so it only goes on when it isn't.
  if after and not IsInInstance() then
    BN.After(3, function()
      local trip = after

      if trip and not IsInInstance() then
        after = nil

        if GetTime() - trip.at >= 180 then
          return
        elseif on and due then
          -- things are looked at again first: maybe the healer is right here
          due.tries, due.since, wentTo = 0, GetTime(), nil
          Level.Look()
        elseif not AtStone(trip.stone) then
          BN.Go(trip.stone)
        end
      end
    end)
  end
end)

-- Quests of the guide

local OTHER = { [12791] = { "Magister Dath'omere", 571, 2273, 5194 } }  -- who gives it to the Alliance
local WHAT = {
  [9962] = "Defeat Brokentoe in the arena", [9967] = "Defeat both Blue Brothers in the arena", [9970] = "Defeat Rokdar in the arena",
  [9972] = "Defeat Skra'gath in the arena", [9973] = "Defeat the Warmaul Champion in the arena", [9977] = "Defeat Mogor in the arena",
  [12790] = "Use the teleport crystal behind her, then the one there back to Dalaran", [11598] = "Kill the Nerub'ar in the quarry" }
local WHERE = { [11598] = { "Mightstone Quarry", 571, 2660, 6150 } }   -- what's done somewhere else than at the one who gives it
local BROTHERS, TWIN = 9967, 18399      -- their quest is complete when one of them is dead, but the next fight only comes when both are
local BOTH = "Kill both twins, or the next fight won't come"
local BESIDE_GIVER = 12                 -- yards: you stand in front of whoever gives a quest
local ASK_AGAIN = 60                    -- seconds until the server is asked again which quests are done
local askedAt = -ASK_AGAIN

local function QuestDone(step)
  local mine = BN.Under(BN.me, "quests")

  for _, id in ipairs(step[1]) do
    if mine[id] or completed and completed[id] then
      return true
    end
  end

  return false
end

local function InLog(step)
  for _, id in ipairs(step[1]) do
    if BN.Quest(id) then
      return BN.Quest(id)
    end
  end

  -- a server can give a quest another number, but not another name
  for index = 1, GetNumQuestLogEntries() do
    local title, _, _, _, header, _, _, _, id = GetQuestLogTitle(index)

    if title == step[2] and not header then
      return BN.Quest(id or 0)
    end
  end
end

-- the same for Gem.lua and Discs.lua, whose quests aren't on the road
function Level.QuestDone(step)
  return QuestDone(step)
end

function Level.Trip(spot)
  return (Trip(spot))
end

function Level.InLog(step)
  return InLog(step)
end

-- In the arena each fight only comes after the one before, and the chain next to Warsong Hold is like that, too. So whoever has a later one in the log, or behind them, is done with all before it, also when the server didn't say so.
local function FirstOpen(name)
  if name == "arena" or name == "last" then
    for index = #BN.CHAINS[name], 1, -1 do
      local step = BN.CHAINS[name][index]

      if QuestDone(step) then
        return index + 1
      elseif InLog(step) then
        return index
      end
    end
  end

  return 1
end

-- where a chain is: the step, its number and the quest in your log. nil when it's done.
local function ChainAt(name)
  local first = FirstOpen(name)

  for index, step in ipairs(BN.CHAINS[name]) do
    if index >= first and not QuestDone(step) then
      return step, index, InLog(step)
    end
  end
end

-- has a step of the road quests, and are all of them done?
function Level.ChainDone(name)
  return BN.CHAINS[name] ~= nil and ChainAt(name) == nil
end

-- the quests of a step of the road and who gives them, for its tooltip
function Level.Quests(name)
  local text = ""

  for index, step in ipairs(BN.CHAINS[name] or {}) do
    text = text .. format("\n%d. %s, from %s%s", index, step[2], step[3][1], QuestDone(step) and " (done)" or "")
  end

  return text ~= "" and "\n" .. text or ""
end

local function Person(who)
  return { name = who[1], map = who[2], x = who[3], y = who[4] }
end

local function ChainView(name)
  local step, index, quest = ChainAt(name)

  if not step then
    return nil
  end

  local view = { step = name, part = format("%d of %d", index, #BN.CHAINS[name]) }
  local id = step[1][1]

  if not quest then
    local giver = step[3]

    if OTHER[id] and UnitFactionGroup("player") == "Alliance" then
      giver = OTHER[id]
    end

    view.target = Person(giver)
    view.title = "Talk to " .. giver[1]
    view.line = format("Take \"%s\"", step[2])

    -- Right in front of them, and the quest still isn't in the log: maybe it's done already, and nobody else knows that but the server. It's asked again, and there's a way on.
    if (BN.Far(view.target) or BESIDE_GIVER) < BESIDE_GIVER then
      if QueryQuestsCompleted and GetTime() - askedAt > ASK_AGAIN then
        askedAt = GetTime()
        QueryQuestsCompleted()
      end

      -- in the arena a boss that somebody has left alive stops the quests for everybody, mostly one of the twins
      view.note = name == "arena" and "No quest? Kill the boss left here" or "Not offered? Then skip it"
      view.other = { "Skip it", function() Level.Skip() end, "Goes on with what comes after it." }
    end
  elseif quest.done or #quest.parts == 0 and not WHAT[id] then
    view.target = Person(step[4])
    view.title = "Talk to " .. step[4][1]
    view.line = format("Turn in \"%s\"", step[2])
  else
    view.target = Person(WHERE[id] or step[3])
    view.title = WHAT[id] or step[2]
    view.line = quest.parts[1] and quest.parts[1].text or step[2]
  end

  view.button = Trip(view.target)
  view.note = id == BROTHERS and quest and BOTH or view.note

  if not BN.Walk(view.target) then
    return { step = name, title = "Go to " .. BN.LANDS[view.target.map], line = "You have no waystone there yet", note = "Moophisto goes on when you arrive.", other = {
      "Skip it", function() Level.Skip() end, "Goes on with what comes after it." } }
  end

  return view
end

local CHAINS = { { "arena", 65, 71 }, { "north", 71, 78 }, { "dalaran", 74, 80 }, { "last", 75, 80 } }

-- The windows of quests: takes and turns in exactly the quests of the guide, and only while it's on

local function Ours(title)
  if not on or not BN.opt.quests or not title then
    return false
  end

  local gem = BN.Gem.Is(title) or BN.Discs.Is(title)

  if gem then
    return gem
  end

  for _, chain in ipairs(CHAINS) do
    if UnitLevel("player") >= chain[2] and not Level.IsDone(chain[1]) then
      for _, step in ipairs(BN.CHAINS[chain[1]]) do
        if step[2] == title then
          return step
        end
      end
    end
  end

  return false
end

-- Every so many-th value of a function's results. There are holes between them, so they have to be counted by select.
local function Each(run, width, ...)
  for index = 1, select("#", ...), width do
    local title, _, _, fourth = select(index, ...)

    if run((index - 1) / width + 1, title, fourth) then
      return true
    end
  end
end

BN.On("GOSSIP_SHOW", function()
  if not on then
    return
  end

  if not Each(function(index, title, complete)
    if Ours(title) and complete then
      SelectGossipActiveQuest(index)
      return true
    end
  end, 4, GetGossipActiveQuests()) then
    Each(function(index, title)
      local step = Ours(title)

      if step and not QuestDone(step) and index ~= step.skip then
        if step.open then
          step.open(index)
        end

        SelectGossipAvailableQuest(index)
        return true
      end
    end, 5, GetGossipAvailableQuests())
  end
end)

BN.On("QUEST_GREETING", function()
  if not on then
    return
  end

  for index = 1, GetNumActiveQuests() do
    local title, complete = GetActiveTitle(index)

    if Ours(title) and complete then
      SelectActiveQuest(index)
      return
    end
  end

  for index = 1, GetNumAvailableQuests() do
    local step = Ours(GetAvailableTitle(index))

    if step and not QuestDone(step) and index ~= step.skip then
      if step.open then
        step.open(index)
      end

      SelectAvailableQuest(index)
      return
    end
  end
end)

-- Quests of the guide are taken and turned in at once: you've come for them. Only when you want to click for each step yourself it asks, as long as the window
-- shows this page.
local function QuestSoon(words, run)
  local title = GetTitleText()

  if not BN.opt.ask then
    BN.Safe(run)
    return
  end

  BN.Soon({ key = "quest", text = words, why = title, seconds = 0, run = function()
    if GetTitleText() == title and QuestFrame:IsShown() then
      run()
    end
  end })
end

BN.On("QUEST_DETAIL", function()
  -- Discs.lua may have put it back already
  if Ours(GetTitleText()) and not BN.Discs.NotThis() then
    QuestSoon("Taking this quest", AcceptQuest)
  end
end)

BN.On("QUEST_PROGRESS", function()
  if Ours(GetTitleText()) and IsQuestCompletable() then
    CompleteQuest()
  end
end)

local turning                           -- the step that is being turned in

BN.On("QUEST_COMPLETE", function()
  local step = Ours(GetTitleText())

  turning = step or nil

  -- with a choice of things it's your turn, unless it hardly matters
  if step and (GetNumQuestChoices() <= 1 or step.pick) then
    QuestSoon("Turning in this quest", function() GetQuestReward(GetNumQuestChoices() > 1 and step.pick or GetNumQuestChoices()) end)
  end
end)

BN.On("QUEST_FINISHED", function()
  local step = turning

  BN.StopSoon("quest")

  if step then
    turning = nil
    BN.After(1, function()
      if not InLog(step) then
        BN.Under(BN.me, "quests")[step[1][1]] = true
        BN.Changed()
      end
    end)
  end
end)

local twins, twinAt = 0, -999           -- how many of them are dead, and when the last one died

BN.Log(function(_, _, _, _, _, guid)
  if on and type(guid) == "string" and tonumber(guid:sub(9, 12), 16) == TWIN and BN.Quest(BROTHERS) then
    -- the fight can begin again, then they're alive again, too
    twins = GetTime() - twinAt < 180 and twins % 2 + 1 or 1
    twinAt = GetTime()

    if twins == 1 then
      BN.Say("That was one of the twins. Your quest says complete, but kill the other one, too: only then the next fight comes.")
    end
  end
end, "UNIT_DIED")

BN.On("QUEST_QUERY_COMPLETE", function()
  completed = {}
  BN.Call(GetQuestsCompleted, completed)
  BN.Changed()
end)

-- Dungeons

-- Is a contract of the call board about this dungeon, or about one of its parts? A text like "Kill Herod." doesn't name the dungeon.
function Level.About(one, dungeon)
  local text = format("%s %s", one.title or "", one.objectives or "")
  local fits = false

  for _, name in ipairs({ dungeon.whole and dungeon.whole.name or dungeon.name, unpack(dungeon.names or {}) }) do
    fits = fits or BN.Mentions(text, name)
  end

  local part = BN.WingIn(text, dungeon.whole or dungeon, fits)

  if part then
    return not dungeon.wing or part.wing == dungeon.wing
  end

  return fits
end

-- contracts of the call board for a dungeon, and the ones about the dungeon finder
function Level.BoardFor(dungeon)
  local list = {}

  for _, one in ipairs(BN.Board() and BN.Board().quests or {}) do
    if one.category == 1 or one.category == 6 then
      local text = lower(format("%s %s", one.title or "", one.objectives or ""))
      local fits = find(text, "dungeon finder", 1, true) ~= nil or find(text, "random dungeon", 1, true) ~= nil or dungeon and Level.About(one, dungeon)

      if fits and BN.State(one) ~= BN.OVER and (one.minLevel or 0) <= UnitLevel("player") and (one.payPct or 100) > 0 and (one.cost or 0) == 0 then
        list[#list + 1] = one
      end
    end
  end

  return list
end

-- Takes what belongs to a dungeon, where a board can be reached. With one in the Toolbelt there's time for it until you're in there. Returns how many are waiting for a board.
local function BoardWork(dungeon)
  local waiting, can = 0, BN.CanBoard() and (IsInInstance() or not BN.Owns("callboard"))

  for _, one in ipairs(BN.Does("boardtoo") and Level.BoardFor(dungeon) or {}) do
    if BN.State(one) == BN.FREE and not BN.Refused(one.questId) then
      waiting = waiting + 1

      if can and not BN.LogFull() then
        BN.Queue("accept", one.questId)
      end
    end
  end

  return waiting
end

-- Turns in what is done, whatever comes next. Returns how many are waiting for a board.
local function TurnIn()
  local list = on and BN.Does("boardtoo") and BN.Finished() or {}

  for _, one in ipairs(list) do
    if BN.CanBoard() then
      BN.Queue("claim", one.questId)
    end
  end

  return #list
end

-- the dungeons of the last hour, for all your characters, and how it stands with the next one: see Hour.lua
Level.Runs, Level.Hour = BN.Hour.Runs, BN.Hour.Now

-- Is this dungeon set to heroic? Below level 80 nobody expects that, but the harder ones in Northrend are.
function Level.Heroic()
  local _, kind, difficulty = GetInstanceInfo()

  return kind == "party" and (tonumber(difficulty) or 1) > 1
end

-- says it once when you go into a dungeon that's heroic although you aren't 80 yet
local heroic

local function Harder()
  local here = Level.Heroic() and UnitLevel("player") < 80 and BN.InDungeon()

  if here and heroic ~= here.name then
    heroic = here.name
    BN.Say("Careful: %s is set to heroic. Everything in there hits a lot harder than your level says.", here.name)
  elseif not here then
    heroic = nil
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  BN.After(3, Harder)
end)

-- What to do now

-- Dying takes the contract bonus. Coming back costs a part of the run, or somebody helps you up, or you begin a new one: that's all in Ebonhold's own window.
function BN.DeadView()
  return { step = "dead", title = "You died", line = "Choose in Ebonhold's window, then it goes on", note = "Your contract bonus may be lost" }
end

local held                              -- the place for the contract that's on: it stays the same, whatever your level does
local near                              -- the place near you, for somebody without waystones
local IDLE = 3                          -- so many fights without a count, and it proposes another place

local function Elsewhere(count)
  choice = choice % count + 1
  BN.Changed()
end

-- "Splithoof Hold: Galak Mauler and Galak Marauder"
local function Whom(spot)
  return spot.name and spot.name .. ": " .. BN.Both(spot.who) or nil
end

-- somewhere outdoors with many creatures
local function Crowd(zone, title, line, key)
  local spot, count = BN.Crowd(zone, UnitLevel("player"), choice)

  if key and held and held.key == key and held.choice == choice then
    spot, count = held.spot, held.count
  elseif key and spot then
    held = { key = key, choice = choice, spot = spot, count = count, idle = 0 }
  end

  if not spot then
    return nil
  end

  spot.how = "crowd"

  local button, stone = Trip(spot)
  local far = spot.door and BN.Far(spot)

  -- a mine lies behind rock, so the way leads to its entrance first
  return { title = title, line = line, target = spot.door and (not far or far > INSIDE) and spot.door or spot, button = button, stone = key and stone or nil, more = count > 1 and function() Elsewhere(count) end or nil, who = Whom(spot) or BN.Both(spot.who),
    note = key and held.idle >= IDLE and "Nothing counts here. Try another place?" or nil, other = count > 1 and { "Another place", function()
      Elsewhere(count)
      BN.Level.Look()
    end, format("Shows another good place in %s. There are %d.", zone.name, count) } or nil }
end

-- a fight at the place is over: did it count?
BN.On("PLAYER_REGEN_ENABLED", function()
  local far = on and held and BN.Far(held.spot)

  if far and far < 200 then
    local one = held

    BN.After(3, function()
      local taken = BN.Healer.Taken()

      if held == one and taken and taken.key == one.key then
        one.idle = taken.progress == one.progress and one.idle + 1 or 0
        one.progress = taken.progress
      end
    end)
  end
end)

local function Kill(one)
  local zone = BN.ZoneByArea(one.zoneId)
  local left = BN.Healer.TimeLeft(one)
  local line = BN.Speak("%d of %d", one.progress or 0, one.required or 50) .. (left and BN.Speak(", %s left", BN.Clock(left)) or one.duration and one.duration > 0
    and BN.Speak(", you get %s", BN.Tongue(BN.Long(one.duration))) or "")
  local view = zone and Crowd(zone, format("Kill %d in %s", one.required or 50, one.name), line, one.key) or { title = BN.Healer.Name(one), line = line }

  local low = BN.Healer.TooLow(one)

  if held and held.key == one.key then
    held.progress = held.progress or one.progress
  end

  view.step, view.bonus, view.late = "contracts", one.bonus, left and one.duration and left < one.duration * 0.2 or low
  view.note = low or view.note
  view.bar = (one.progress or 0) / max(1, one.required or 50)

  return view
end

-- something to do while the dungeons are shut
local function Meanwhile()
  local count = BN.zone and BN.Board() and BN.Routes.Count(BN.zone)

  return count and count.left > 0 and { "Start the route", function() BN.Routes.Begin() end, format("%s wait in %s meanwhile. /bull level brings you back here.", BN.Plural(count.left,
    "contract"), BN.zone.name) } or nil
end

-- and for those who'd rather sit down for a while: a table in the Cowsino
local function Cowsino()
  return BN.Switch.On("casino") and { "Cowsino", function() BN.OpenPage("casino") end, "Roulette, blackjack, craps, slots or poker for free cowpies, until the next dungeon is free." } or nil
end

-- In a dungeon: who is still alive, as the server says it. In the Deadmines the finder is content before Captain Greenskin and VanCleef are dead.
local function Alive(view, about)
  local left = BN.BossesLeft(about)
  local bosses = BN.Bosses(about)

  -- as long as nothing in there is dead you can still turn around
  if Level.Heroic() and UnitLevel("player") < 80 and (not bosses or bosses.dead == 0) then
    view.note = BN.UI.EMBER .. "Heroic: everything here hits a lot harder|r"
  end

  view.note = view.note or left and "Still alive: " .. left or nil

  return view
end

local function Clear(one)
  local dungeon = BN.Healer.Dungeon(one)
  local here = BN.InDungeon()
  local same, maybe

  if here and dungeon then
    same, maybe = BN.Finder.Same(dungeon, here)
  end

  -- In another dungeon only what's for that one gets taken. What's for the one of your contract waits until you're out, or it would be given up when you leave. And when the finder has thrown you in there
  -- it's left again in a moment, so nothing gets taken.
  local elsewhere = here and not same and not maybe
  local waiting = elsewhere and BN.Finder.On() and 0 or BoardWork(elsewhere and here or dungeon)
  local left = BN.Healer.TimeLeft(one)
  local time = left and ", " .. BN.Clock(left) .. " left" or ""

  if not dungeon then
    return { step = "contracts", title = BN.Healer.Name(one), line = "a raid" .. time, bonus = one.bonus }
  elseif here and BN.Finder.Same(dungeon, here) then
    local bosses = BN.Bosses(dungeon)
    local dead, all = bosses and bosses.dead or one.progress or 0, bosses and bosses.all or one.required or 1

    return Alive({ step = "contracts", title = "Kill every boss of " .. dungeon.name, brief = "Kill every boss of " .. BN.ShortName(dungeon), line = all > 1 and format("%d of %d%s", dead, all, time) or "in any order" .. time, bonus =
      one.bonus }, dungeon)
  elseif here and (select(2, BN.Finder.Same(dungeon, here)) or not here.id and not BN.NotDungeon(here.name, dungeon.id)) then
    -- the game runs in another language, or nobody knows which part of it this is
    local view = BN.Finder.Ask(dungeon, here.name)

    view.step, view.bonus = "contracts", one.bonus

    return view
  elseif here then
    return { step = "contracts", title = format("This is %s", here.name), line = "Your contract is for " .. dungeon.name, less = "Your contract: " .. BN.ShortName(dungeon), bonus = one.bonus, button =
      BN.Finder.Rolls() and { "Use finder", function() Level.Find(dungeon) end, format("Leaves and joins again until it's %s.", dungeon.name) } or nil }
  end

  local walking = BN.me.walk == dungeon.id

  -- The call board has something for this dungeon, too, and you know one that's quick to reach. The clock of the contract only starts with the first kill.
  if waiting > 0 and not walking and BN.me.noBoard ~= one.key and not BN.CanBoard() and not BN.LogFull() then
    local board, stone = BN.NextBoard()

    if board and (stone or (BN.Far(board) or 9999) < NEARBY) then
      return { step = "contracts", bonus = one.bonus, title = format("Take %s for it, too", BN.Plural(waiting, "contract")), line = "at the call board" .. (stone and " near "
        .. stone.short or ""), target = BN.ToBoard(board, stone), button = stone and { "Teleport", function() BN.Go(stone) end,
        format("To %s. The board is close to it.", stone.name) } or nil, other = { "Not now", function()
          BN.me.noBoard = one.key
          BN.Changed()
        end, format("Goes on to %s without them.", dungeon.name) } }
    end
  end

  local careful = select(2, BN.Healer.Warning(one))
  local view = { step = "contracts", bonus = one.bonus, title = "Clear " .. dungeon.name, note = BN.Healer.TooLow(one) or careful and BN.UI.EMBER .. careful .. "|r" }
  local _, wait = Level.Hour()

  -- at level 80 no dungeon at all lets you in after ten in an hour
  if UnitLevel("player") >= 80 and wait then
    view.line = format("the next dungeon opens in %s", BN.Clock(wait))
    view.note = "Ten an hour for your whole account."
    view.button, view.other = Cowsino(), Meanwhile()

    return view
  end

  if waiting > 0 and not BN.CanBoard() and not view.note then
    view.note = format("%s for it at the call board", BN.Plural(waiting, "contract"))
  end

  local rolls, why = BN.Finder.Rolls()

  -- a contract can come before the finder has its dungeon, or stay longer
  if BN.NotInFinder(dungeon) then
    rolls, why = false, BN.NotInFinder(dungeon)
    view.note = view.note or why
  end

  local find = { "Use finder", function() Level.Find(dungeon) end, rolls and format(
    "Joins the random dungeon finder, and leaves and joins again until it's %s. You only click Enter Dungeon.\n\n%s", dungeon.name, BN.Finder.Long()) or why }
  local walk = { "Walk in", function() Level.Walk(dungeon) end, "Moophisto shows the way to its entrance, and a waystone makes it short. There are no orbs for that, only the finder pays them." }

  if walking then
    view.target, view.button, view.other = dungeon, Trip(dungeon), find
    view.line = dungeon.hint or "Moophisto points to its entrance"
  elseif rolls then
    view.button, view.other, view.find = find, walk, dungeon
    view.line, view.note = "It takes a few tries", view.note or BN.Finder.Why()
  else
    view.button, view.other = walk, find
    view.line = "Walk in, or try your luck"
  end

  return view
end

function Level.Walk(dungeon)
  BN.me.walk = dungeon and dungeon.id or nil
  BN.Finder.Stop()

  if dungeon then
    local stone = BN.Trip(dungeon)

    if stone then
      BN.Go(stone)
    end
  end

  BN.Changed()
end

function Level.Find(dungeon)
  BN.me.walk, BN.me.noFind = nil, nil

  local ok, why = BN.Finder.Hunt(dungeon)

  if not ok then
    BN.Say(why)
  end

  BN.Changed()
end

-- so close that you only have to talk to him
local function AtHealer(healer)
  return (BN.Far(healer) or 99) < 15
end

-- What a waystone is good for, for its button: "To Kharanos. A Spirit Healer is close, and an inn for changing your Torment."
local function Good(stone)
  local home, _, inn = BN.Home()

  return format("To %s. A Spirit Healer is close%s.", stone.name, home and home.id == stone.id and inn and ", and an inn for changing your Torment" or "")
end

-- Puts the way to a healer into a view: one next to you, or the one in Kharanos, see BN.Home. Without such a waystone it's the one at Sentinel Hill at
-- the beginning and after the Deadmines, and later the one that you reach first.
local function Visit(view, goal)
  local hill = (UnitLevel("player") <= HILL_TIL or BN.me.last == DEADMINES) and not BN.Home() and BN.StoneById(HILL)
  local healer, far, stone

  if hill and hill.open then
    healer, far = BN.HealerNear(hill.map, hill.x, hill.y)
    stone = healer and (BN.Far(healer) or 9999) > far + CLOSE and hill or nil
  end

  if not healer then
    healer, stone = BN.NearHealer(goal)
  end

  view.target = healer and { map = healer.map, x = healer.x, y = healer.y, healer = true } or nil
  view.line = healer and format("at the Spirit Healer%s", stone and ", " .. healer.name or "") or "at any Spirit Healer"
  view.less = stone and healer and "healer at " .. healer.name or nil
  view.button = stone and { "Teleport", function() BN.Go(stone) end, Good(stone) } or nil
  view.stone = stone

  if healer and AtHealer(healer) then
    view.line, view.less, view.bonus = "Right-click the Spirit Healer", nil, nil
  end

  -- without the best waystone for it there's a button that brings you there
  local get, inn = BN.HomeToGet()

  if get then
    view.other = { "Get " .. get.short, function() Level.Fetch(get) end, format("Moophisto shows the way to the waystone in %s. Walk onto it once, and it's open for your whole account. From "
      .. "then on every contract is one trip away, because a Spirit Healer is next to it%s.", get.short, inn and ", and an inn for changing your Torment" or "") }
  end
end

local LAND = { [0] = "Eastern Kingdoms", [1] = "Kalimdor", [530] = "Outland", [571] = "Northrend" }

-- to a waystone that you don't have yet
function Level.Fetch(stone)
  BN.me.fetch = stone and stone.id or nil
  BN.Changed()
end

local function Fetching()
  local stone = BN.me.fetch and BN.StoneById(BN.me.fetch)

  if not stone then
    return nil
  elseif stone.open then
    BN.me.fetch = nil
    BN.Say("%s is open now, for your whole account. From here on that's where the next contract comes from.", stone.name)

    return nil
  end

  -- "The Bulwark, Tirisfal Glades"
  local zone = string.match(stone.name or "", ", (.+)$") or (BN.ZoneAt(stone.map, stone.x, stone.y) or {}).name
  local view = { step = "contracts", title = "Get the waystone in " .. stone.short, brief = "Get " .. stone.short .. "'s waystone", line = "walk onto its rune once", target = { map = stone.map,
    x = stone.x, y = stone.y }, note = "A Spirit Healer is next to it", other = { "Not now", function() Level.Fetch(nil) end, "Goes on without it. The button comes back." } }

  -- on another continent there's no distance, so it says where that is
  if zone and select(4, BN.Here()) ~= stone.map then
    view.line = format("in %s, %s", zone, LAND[stone.map] or "")
  end

  if UnitFactionGroup("player") == "Horde" and stone.id == BN.HOMES[1][1] then
    view.note = "Horde: the guards on the way may attack"
  end

  view.button = Trip(view.target)

  return view
end

-- Only a Spirit Healer says which contracts there are for your level, and the first ones come at level 15.
local function ToLook()
  local first = BN.Healer.FirstWaits()
  local view = { step = "contracts", title = first and "Take the Deadmines contract" or "No active contract" }

  Visit(view)

  if not first then
    view.note = "and take your next contract"

    if not (view.target and AtHealer(view.target)) then
      view.line, view.less = "visit a Spirit Healer" .. (view.stone and ", " .. view.stone.short or ""), "visit a Spirit Healer"
    end
  end

  view.more = function()
    BN.Healer.Pass()
    BN.Say("Skipped. Whenever you open a Spirit Healer's window I look what's in it for you.")
  end

  return view
end

-- to the healer for a contract
local function ToHealer(one, note)
  local careful = select(2, BN.Healer.Warning(one))
  local view = { step = "contracts", bonus = one.bonus, title = format("Take \"%s\"", BN.Healer.Name(one)), brief = format("Take \"%s\"", BN.Healer.Name(one, true)),
    note = careful and BN.UI.EMBER .. careful .. "|r" or note }

  if BN.Healer.Open() then
    view.line = "from the Spirit Healer"
    view.button = { "Take it", function() BN.Healer.Take(one) end, format("+%d%% bonus for this run when it's done.", one.bonus or 0) }

    return view
  end

  local zone = one.kind == 1 and BN.ZoneByArea(one.zoneId)

  -- the finder takes you to a dungeon from anywhere, so then the way there doesn't matter
  Visit(view, zone and BN.Crowd(zone, UnitLevel("player")) or not BN.Finder.Rolls() and BN.Healer.Dungeon(one) or nil)
  view.more = function()
    BN.Under(BN.me, "noContract")[one.key] = true
    BN.Healer.Choose(nil)
    BN.Say("Skipped: %s. You can still choose it on the page Moovelong.", BN.Healer.Name(one))
  end

  return view
end

-- Past its level a contract is only in the way. A Spirit Healer takes it back, and has the next one, too.
local function GiveBack(one)
  local view = { step = "contracts", title = "This contract has ended", line = format("%s, up to level %d", BN.Healer.Name(one), one.levelMax) }

  if BN.Healer.Open() then
    view.button = { "Give it back", function() BN.Healer.Give(one) end, "Then you can take another one." }
    return view
  end

  local healer, stone = BN.NearHealer()

  view.note = healer and AtHealer(healer) and "Right-click the Spirit Healer to give it back." or "Give it back at a Spirit Healer."
  view.target = healer and { map = healer.map, x = healer.x, y = healer.y, healer = true } or nil
  view.button = stone and { "Teleport", function() BN.Go(stone) end, Good(stone) } or nil

  return view
end

-- Somewhere near for somebody who can't get to Moonbrook yet: creatures of about your level, the strongest of those, and the nearest place with them
local function Near()
  local level, list = UnitLevel("player"), {}

  for id, spots in pairs(BN.SPOTS) do
    for _, spot in ipairs(spots) do
      local x, y, count, low, high, _, who = unpack(spot)
      local place = low <= level + 2 and high <= level + 3 and { map = BN.ZONES[id].map, x = x, y = y } or nil
      local far = place and (BN.Far(place) or 99999) <= AROUND and BN.Ride(place, AROUND * 2)

      if far and far <= AROUND * 1.5 then
        list[#list + 1] = { map = BN.ZONES[id].map, x = x, y = y, count = count, low = low, high = high, who = who, far = far, zone = BN.ZONES[id], how = "crowd" }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.high ~= b.high then
      return a.high > b.high
    end

    return a.far < b.far
  end)

  -- the place stays the same while you're there, although others get nearer
  local spot = list[(choice - 1) % max(1, #list) + 1]

  if near and near.level == level and near.choice == choice then
    spot = near.spot
  elseif spot then
    near = { level = level, choice = choice, spot = spot }
  end

  return { step = "mines", title = "Level to 15 here", line = spot and format("level %d to %d", spot.low, spot.high) or "Do the quests around you", who = spot and BN.Both(spot.who), target =
    spot, more = #list > 1 and function() Elsewhere(#list) end or nil, other = #list > 1 and { "Another place", function()
      Elsewhere(#list)
      BN.Level.Look()
    end, "Shows another place near you with creatures of your level." } or nil }
end

-- Moonbrook, right next to the waystone of the Deadmines. Not in the mine below it: Ebonhold's portal is at the entrance of the barn already.
local function Mines()
  local westfall = BN.ZONES[39]
  local x, y, _, low, high, _, who = unpack(BN.SPOTS[39][1])
  local view = { step = "mines", title = "Level to 15 in Moonbrook", line = format("creatures of level %d to %d", low, high), less = format("level %d to %d", low, high), who = BN.Both(who), target = { map =
    westfall.map, x = x, y = y, zone = westfall, how = "crowd", who = who } }

  view.button = Trip(view.target)

  -- too far to walk for somebody who has just begun, or no way at all, or you'd rather stay where you are
  if BN.me.nearMe or (BN.Walk(view.target) or TOO_FAR) >= TOO_FAR then
    return Near()
  end

  view.other = { "Near me", function()
    BN.me.nearMe = true
    Level.Look()
  end, "Shows creatures of your level around you instead. A click on \"Level to 15 in Moonbrook\" on the page Moovelong brings you back here." }

  -- a contract for the same creatures is a gift
  for _, item in ipairs(BN.Healer.Choices()) do
    if item.one.kind == 1 and item.one.zoneId == westfall.area then
      if Level.gift then
        return ToHealer(item.one)
      end

      view.note = format("\"%s\" would count here, +%d%%", BN.Healer.Name(item.one), item.one.bonus)
      view.other = { "Take it first", function()
        Level.gift = true
        BN.Healer.Choose(item.one)
      end, "Moophisto goes to the Spirit Healer first. What you kill in Moonbrook counts for this contract, too." }
    end
  end

  return view
end

local anywhere                          -- the best place for your level: { spot, level, zone, at }. Looking through all zones takes a moment, so it's kept.
local KEPT = 30                         -- seconds
local MOST = 14                         -- so many places are looked at closely
local FAR_OUT = 2500                    -- yards to ride after which a place is worth half as much

local function Best(level)
  if anywhere and anywhere.level == level and anywhere.zone == BN.zone and GetTime() - anywhere.at < KEPT then
    return anywhere.spot
  end

  local best
  local list = {}

  for id in pairs(BN.SPOTS) do
    local spot = BN.Crowd(BN.ZONES[id], level, 1, true)

    if spot and spot.high <= level + 1 and spot.low >= level - 8 then
      list[#list + 1] = spot
    end
  end

  table.sort(list, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end

    return a.x < b.x
  end)

  -- of the first ones the way there counts, too: nobody likes to ride for ten minutes
  local looked = 0

  for _, spot in ipairs(list) do
    local walk = looked < MOST and BN.Walk(spot)

    looked = looked + 1

    if walk then
      spot.score = spot.score / (1 + walk / FAR_OUT)

      if not best or spot.score > best.score then
        best = spot
      end
    end
  end

  anywhere = { spot = best, level = level, zone = BN.zone, at = GetTime() }

  return best
end

-- the way to the healer with your ashes, as a button
local function Offer()
  local left, ashes = BN.Healer.Offerings()

  return left > 0 and ashes > 0 and { "Offer ashes", function() Level.offering = true BN.Changed() end, format("Moophisto shows the way to a Spirit Healer. Your ashes, %s, are paid with +%d%%.",
    BN.Number(ashes), BN.Healer.Bonus()) } or nil
end

-- leveling on, at the best place anywhere for your level
local function Grind()
  local level = UnitLevel("player")
  local here = BN.InDungeon()

  if here then
    local bosses = BN.Bosses()
    local view = BN.Finder.Over(here) or { title = "Clear " .. here.name, line = bosses and format("%d of %d bosses", bosses.dead, bosses.all) or "then it goes on" }

    view.step = "contracts"

    if BN.BossesLeft() and BN.Finder.Paid() then
      view.other = { "Leave dungeon", BN.LeaveDungeon, "The finder has paid for it already. Those that are left only matter for a contract." }
    end

    return Alive(view)
  end

  local best = Best(level)
  local full = BN.Healer.Full()
  local later = not full and BN.Healer.Later()[1]
  local view = { step = "contracts", title = full and "The bonus is full" or "No active contract", line = full and "Level on, or offer your ashes now" or later
    and format("At level %d: %s, +%d%%", later.comes, BN.Healer.Name(later, true), later.bonus) or "level on, the healer has nothing new" }
  local find = { "Use finder", BN.Finder.Any, "Joins the random dungeon finder once. Every dungeon gives orbs and good experience." }

  if best then
    best.how = "crowd"
    view.target, view.button, view.other, view.who = best, Trip(best), find, Whom(best) or "Many here: " .. BN.Both(best.who)
  else
    view.button = find
  end

  if full then
    view.other, view.note = Offer() or view.other, not BN.Ward.Left() and "Dying loses the bonus" or nil
  end

  return view
end

-- creatures instead of the finder. no: you've said no to it, so it's told how it comes back.
function Level.OnFoot(no)
  BN.me.byFoot = true

  if no then
    BN.Say("Creatures, then. \"Use finder\" on the pointer brings the dungeons back.")
  end

  Level.Look()
  BN.Changed()
end

-- Only fast: one random dungeon after the other, whichever comes, and creatures when that doesn't work or when you'd rather have those. No contracts.
local function Dash()
  local here = BN.InDungeon()
  local over = here and BN.Finder.Over(here)

  if here then
    local bosses = BN.Bosses()
    local view = over or { title = "Clear " .. here.name, line = bosses and format("%d of %d bosses", bosses.dead, bosses.all) or "then the next one" }

    view.step = "contracts"

    if over and not BN.Finder.No() then
      view.line, view.any = "on to the next one", not BN.me.byFoot
      view.button = { "Next dungeon", BN.Finder.Next, "Leaves this one and joins the finder again." }
    elseif not over and BN.Finder.Rolls() and not BN.Finder.No() then
      view.other = { "Another one", BN.Finder.Next, "Leaves this one and joins the finder again. Below level 80 that costs nothing, but its orbs only come for a dungeon that's done." }
    end

    return Alive(view)
  end

  local level, no = UnitLevel("player"), BN.Finder.No()
  local best = Best(level)

  if not (BN.me.byFoot or no) or not best then
    return { step = "contracts", title = "A random dungeon", line = "one after the other, for experience and orbs", note = no, any = not no and not BN.me.byFoot, button = { "Use finder", function()
      BN.me.byFoot = nil
      BN.Finder.Any()
    end, "Joins the random dungeon finder, and again after each dungeon." }, other = best and { "Creatures", function() Level.OnFoot() end, "Shows the best place with creatures of your level instead." } }
  end

  best.how = "crowd"

  return { step = "contracts", title = "Level on", line = format("creatures of level %d to %d", best.low, best.high), target = best, who = "Many here: " .. BN.Both(best.who), note = no, button = Trip(best) or not no and
    { "Use finder", function() BN.me.byFoot = nil BN.Finder.Any() end, "One random dungeon after the other instead." } or nil, other = Trip(best) and not no and { "Use finder", function()
      BN.me.byFoot = nil
      BN.Finder.Any()
    end, "One random dungeon after the other instead." } or nil }
end

local function Top()
  local bonus = BN.Healer.Bonus()
  local left, ashes = BN.Healer.Offerings()
  local runs, wait = Level.Hour()
  local hold = BN.Dungeon(HOLD)
  local here = BN.InDungeon()
  local offer = Offer()
  local can = offer ~= nil

  -- without ashes, or with all offerings of the week made, there's nothing to do at the healer
  if not can then
    Level.offering = nil
  end

  -- below 80 this is only about the offering
  if not can and UnitLevel("player") < 80 then
    return Grind()
  end

  local day, week = BN.FinderBonus()

  local over = here and BN.Finder.Over(here)

  if over and not Level.offering then
    over.step, over.other = "top", over.other or wait and offer or nil

    return over
  elseif here and not over and (here.id ~= HOLD or IsPartyLFG()) then
    return Alive({ step = "top", title = "Clear " .. here.name, line = IsPartyLFG() and "the finder pays its orbs at the end" or "then it goes on" })
  elseif (day or week) and not here and not wait and not Level.offering and time() > (BN.me.noBonus or 0) and not BN.Finder.No() then
    -- the first one of a day with the finder pays ten times the orbs, and the first one of a week a cache
    return { step = "top", title = "One random dungeon first", line = "ten times the orbs, " .. (week and "and the weekly cache" or "once a day"), button = { "Use finder", BN.Finder.Any,
      "Joins the random dungeon finder once. Leaving it early costs you, so stay to the end." }, other = { "Skip it", function()
        BN.me.noBonus = time() + HALF_DAY
        BN.Level.Look()
      end, "On to the Violet Hold. It's offered again tomorrow." } }
  end

  if here and not Level.offering then
    -- nobody can tell from outside whether the last boss is dead, so the offering is only a button in here
    return Alive({ step = "top", title = "Clear the Violet Hold", line = format("%d of %d this hour", runs, RUNS), note = wait and not can and format(
      "The next dungeon opens in %s.", BN.Clock(wait)) or nil, other = wait and offer or nil })
  elseif wait and not can then
    return { step = "top", title = "Ten dungeons this hour", line = format("the next one opens in %s", BN.Clock(wait)), note = "Below 80 there's no limit, so an alt can go on.", button =
      Cowsino(), other = Meanwhile() }
  elseif Level.offering or wait then
    local healer, stone = BN.NearHealer()
    local view = { step = "top", title = format("Offer %s ashes", BN.Short(ashes)), line = format("+%d%%, %s left this week", bonus, BN.Plural(left,
      "offering")), target = healer and { map = healer.map, x = healer.x, y = healer.y, healer = true } or nil }

    view.button = stone and { "Teleport", function() BN.Go(stone) end, Good(stone) } or nil
    view.note = wait and format("Next dungeon in %s, below 80 there's no limit", BN.Clock(wait)) or nil

    if BN.Healer.Open() then
      view.title, view.line, view.button = BN.Speak("Click \"%s\"", BN.Theirs("Offer your soul")), "your level and your gear stay", nil
      view.note = format("Not \"%s\", that costs you the ashes", BN.Theirs("Anchor your soul"))
    elseif healer and AtHealer(healer) then
      view.line = "Right-click the Spirit Healer to offer them"
    end
    view.other = not wait and { "Not yet", function() Level.offering = nil BN.Changed() end, "Back to the dungeons." } or Meanwhile()

    return view
  end

  local view = { step = "top", title = "The Violet Hold on Normal", line = format("%d of %d this hour", runs, RUNS), target = hold, button = Trip(hold), other =
    offer }
  local list = Level.Runs()

  if list[#list] and not list[#list].left and list[#list].name == hold.name then
    view.title, view.line = "Reset the Violet Hold", format("%d of %d this hour", runs, RUNS)
    view.button = { "Reset", function() BN.ResetAll() end, "Gives you a new one, and tries until it has worked. That only works outside of it." }
  end

  return view
end

-- Inside of a dungeon that's done, and no waystone to take you to what's next: then the next thing is to leave.
local function Out(view)
  local here = BN.InDungeon()
  local over = here and not view.stone and not BN.Healer.Open() and BN.Finder.Over(here)

  if not over then
    return view
  end

  over.step, over.more, over.note = view.step, view.more, "Then: " .. (view.brief or view.title)

  return over
end

local late                              -- a contract whose time has run out: { title, til }
local LATE = 60                         -- seconds that the pointer says so

local function TooLate()
  if not late or GetTime() > late.til then
    late = nil
    return nil
  end

  local view = { step = "contracts", title = late.title }

  Visit(view)
  view.note = "Maybe the Spirit Healer has it again"

  return view
end

local function Now()
  local level, fast = UnitLevel("player"), Level.Fast()
  local taken = BN.Healer.Taken()

  -- only fast: no contracts but the one that you've picked yourself
  taken = taken and (not fast or taken.key == BN.me.chosen) and taken or nil

  if UnitIsDeadOrGhost("player") then
    return BN.DeadView()
  end

  -- the two quests that are worth a stop in a dungeon
  local gem = BN.Gem.View() or BN.Discs.View()

  if gem then
    return gem
  end

  local search = BN.Finder.Show()

  if search then
    search.step = "contracts"
    search.bonus = taken and taken.bonus
    return search
  end

  local discs = BN.Discs.Carry()

  if discs then
    return discs
  end

  if taken then
    if BN.Healer.Outgrown(taken) then
      return GiveBack(taken)
    end

    return taken.kind == 1 and Kill(taken) or Clear(taken)
  end

  local fetch = Fetching()

  if fetch then
    return fetch
  end

  -- the ashes come first, they make the start easy
  local tree = BN.Tree.Show()

  if tree then
    return tree
  end

  if level < 15 then
    local view = Level.IsDone("mines") and Near() or Mines()

    if view then
      return view
    end
  end

  for _, chain in ipairs(CHAINS) do
    -- past its level only what you've begun is finished
    if level >= chain[2] and (level < chain[3] or select(3, ChainAt(chain[1]))) and not Level.IsDone(chain[1]) then
      local view = ChainView(chain[1])

      if view then
        return view
      end
    end
  end

  local full = BN.Healer.Full()
  local one, note = nil, nil

  if not full and not Level.offering then
    one, note = BN.Healer.Next()
    note = level < 80 and note or nil
  end

  if fast and not Level.offering and not (one and one.key == BN.me.chosen) then
    return Dash()
  end

  -- in a dungeon with bosses that are still alive you finish that one first
  local busy = BN.BossesLeft() ~= nil

  if late and not busy and TooLate() then
    return Out(TooLate())
  elseif one and not busy then
    return Out(ToHealer(one, note))
  elseif not BN.Healer.Ready() then
    return { step = "contracts", title = "Asking for the Spirit Healer's list", line = "One moment" }
  elseif not full and not Level.offering and not busy and BN.Healer.Unseen() then
    return Out(ToLook())
  elseif level >= 80 or Level.offering then
    return Top()
  end

  return Grind()
end

function Level.Now()
  return current
end

-- The trip to the next Spirit Healer happens by itself: once a contract or a dungeon is done, and at level 15. So does the one to the place of a
-- contract that you've just taken. In a dungeon there's time for the loot first. It never begins while you walk, loot, cast or fight.
local before = {}                       -- how things were half a second ago
local looting = false

BN.On("LOOT_OPENED", function() looting = true end)
BN.On("LOOT_CLOSED", function() looting = false end)

local function CanGo()
  if UnitAffectingCombat("player") then
    return false, "Not during a fight"
  elseif UnitIsDeadOrGhost("player") then
    return false, "Not while you are dead"
  elseif looting then
    return false, "Loot first"
  elseif GetUnitSpeed("player") > 0 or UnitOnTaxi("player") then
    return false, "Stand still for it"
  elseif UnitCastingInfo("player") or UnitChannelInfo("player") or BN.Traveling() then
    return false, "One moment"
  end

  return true
end

BN.CanGo = CanGo

-- Out of the finder's dungeon it goes in a fight, too, but not before you've had a moment to loot. When the server doesn't let you out like that it waits for the end of the fight.
local function CanLeave()
  if not ByTheEye() or not UnitAffectingCombat("player") and not looting and GetUnitSpeed("player") == 0 then
    return CanGo()
  elseif looting or UnitAffectingCombat("player") and due and GetTime() - due.since < LOOT then
    return false, "Loot first"
  elseif UnitAffectingCombat("player") and refused then
    return false, "Not during a fight"
  elseif BN.Traveling() then
    return false, "One moment"
  end

  return true
end

local function Due()
  local taken, bosses, level = BN.Healer.Taken(), BN.Bosses(), UnitLevel("player")
  local cleared = bosses and bosses.cleared or false

  if cleared and not before.cleared then
    BN.me.last = (BN.InDungeon() or {}).id
  end

  if on and before.level then
    if before.taken and not taken and BN.Healer.IsDone(before.taken) or cleared and not before.cleared or before.level < 15 and level == 15 or taken and taken.kind == 1 and
      not before.taken then
      due = { tries = 0, at = 0, since = GetTime() }
    end
  end

  -- its time has run out, or almost, and now it's gone although it wasn't done
  local one = before.one

  if on and one and not taken and one.left and one.left < 3 and not BN.Healer.IsDone(one.key) then
    late = { title = format("Time ran out at %d of %d", one.progress, one.required), til = GetTime() + LATE }
    BN.Say("%s: time ran out at %d of %d. Maybe the Spirit Healer has it again.", one.name, one.progress, one.required)
  elseif taken then
    late = nil
  end

  before = { taken = taken and taken.key, cleared = cleared, level = level, one = taken and { key = taken.key, left = BN.Healer.TimeLeft(taken), progress = taken.progress or 0, required =
    taken.required or 0, name = BN.Healer.Name(taken) } or nil }
end

-- you're being asked which way you want to go
local function Asking()
  return not BN.me.way and UnitLevel("player") < 80 and BN.UI.Asking()
end

local function Travel()
  local stone = due and on and BN.opt.travel and current and current.stone and not Asking() and current.stone
  local inside = IsInInstance()

  if inside and not BN.InDungeon() then
    -- a raid or a battleground: nobody wants to be taken out of that
    BN.StopSoon("trip")
    return
  elseif not inside and stone and not BN.Here() then
    -- right after a trip nobody knows for a moment where you are, and then every place looks far away
    return
  elseif not stone or due.tries >= 2 or not inside and AtStone(stone) then
    -- you're there, it doesn't work, or there's nowhere to go. Whoever walks out of a dungeon needs his time.
    if due and not inside and (due.tries > 0 and GetTime() - due.at > 3 or GetTime() - due.since > 60) then
      due = nil
    elseif due and inside then
      due.tries, due.since = 0, GetTime()
    end

    BN.StopSoon("trip")
    return
  end

  local why = current.target and current.target.healer and "to the Spirit Healer" or "for your contract"

  why = inside and "out of here, then " .. why or why

  if BN.HasSoon("trip") then
    BN.SoonText("trip", "Teleporting to " .. stone.short, why)
  elseif (wentTo ~= stone.id or GetTime() - went > AGAIN) and not BN.BoardBusy() then
    BN.Soon({ key = "trip", keep = true, text = "Teleporting to " .. stone.short, why = why, seconds = BN.opt.pause, can = CanLeave, click = inside and BN.Blocked("LFGTeleport") and true or nil, run = function()
        if due and current and current.stone then
          due.tries, due.at = due.tries + 1, GetTime()
          BN.Go(current.stone)
        end
      end, stop = function()
        due = nil
      end })
  end
end

-- With a contract for a dungeon the finder is joined by itself, so the only click left is the game's own Enter Dungeon. Whoever says no to that is asked
-- by the button on the pointer from then on, until the next contract.
local function Queue()
  local taken = BN.Healer.Taken()
  local dungeon = on and BN.opt.find and current and not Asking() and current.find

  if on and BN.opt.find and current and current.any and not Asking() and not BN.Finder.On() and not BN.BoardBusy() then
    -- only fast: any of them
    if not BN.HasSoon("find") then
      BN.Soon({ key = "find", keep = true, text = IsInInstance() and "Next dungeon" or "Joining the dungeon finder", why = "a random one, for experience", seconds = BN.opt.pause, can = CanGo, run = function()
        if IsInInstance() then
          BN.Finder.Next()
        else
          BN.Finder.Any()
        end
      end, stop = function() Level.OnFoot(true) end })
    end
  elseif not dungeon or not taken or BN.me.noFind == taken.key or BN.Finder.On() or due or BN.HasSoon("trip") or BN.BoardBusy() or IsInInstance() and not BN.InDungeon() then
    BN.StopSoon("find")
  elseif not BN.HasSoon("find") and not BN.Finder.No() then
    BN.Soon({ key = "find", keep = true, text = "Joining the dungeon finder", why = BN.Finder.For(dungeon), more = BN.Finder.Long(), seconds = BN.opt.pause, can = CanGo, run = function()
      Level.Find(dungeon)
    end, stop = function()
      BN.me.noFind = taken.key
      BN.Say("I don't look any more. \"Use finder\" on the pointer starts it again.")
      BN.Changed()
    end })
  end
end

local function Think()
  -- the offering is made: nothing is left to offer
  if Level.offering and BN.Healer.Ready() and BN.Healer.Bonus() == 0 and select(2, BN.Healer.Offerings()) == 0 then
    Level.offering = nil
  end

  local ready = TurnIn()
  local fresh = BN.Safe(function()
    current = BN.WayOut(Now())

    -- in a camp he leads from one group to the next
    if current and current.target then
      current.target = BN.Rounds.Stop(current.target)
    end
  end)

  if current and not current.note and ready > 0 and not BN.CanBoard() then
    current.note = format("%s to turn in at a call board", BN.Plural(ready, "contract"))
  end

  Due()
  Travel()
  Queue()

  if fresh and on then
    BN.Changed()
  end
end

-- works out what comes next right away
Level.Look = Think

function Level.Begin()
  if BN.Switch.Blocks("level", Level.Begin) then
    return
  end

  on, choice = true, 1
  BN.SetMode("level")

  if QueryQuestsCompleted and not completed then
    QueryQuestsCompleted()
  end

  BN.Healer.Ask()
  BN.AskBoard()

  if not BN.me.way and UnitLevel("player") < 80 and not BN.UI.Asking() then
    BN.UI.Ask("How do you want to level?", "Full bonus: contracts from the Spirit Healer on the way up, for up to +400% on the ashes that you offer at the end. That takes trips to the healer and certain "
      .. "dungeons.\n\nOnly fast: nothing but experience. One random dungeon after the other, and creatures in between. No contracts before level 80.\n\nThe page Moovelong changes it at any time.", "Full bonus",
      function() Level.SetWay("bonus") end, "Only fast", nil, function() Level.SetWay("fast") end)
  end

  Think()

  -- without a build nobody knows which Echoes to take, so it asks, once per run
  if not offered and UnitLevel("player") < 80 and not BN.Build() and not BN.me.askedBuild and BN.Switch.On("tomes") then
    local began = GetTime()

    offered = true
    BN.AskEbonholdBuilds()

    -- the list of builds takes a moment, and the game shouldn't stand still for it
    local function Offer()
      if not on or BN.Build() or BN.me.askedBuild then
        return
      elseif not BN.Know.Ready() and GetTime() - began < 8 or BN.UI.Asking() or BN.opt.first then
        BN.After(0.5, Offer)
        return
      end

      BN.me.askedBuild = true
      BN.Know.Offer()
    end

    BN.After(1.5, Offer)
  end
end

function Level.End()
  if on then
    on, Level.offering, due, before = false, nil, nil, {}
    BN.Finder.Stop()
    BN.StopSoon("contract")
    BN.StopSoon("find")
    BN.StopSoon("trip")
    BN.StopSoon("quest")
    BN.StopBoard()
    BN.Changed()
  end
end

-- the parts of the road that can be left out as a whole
local WHOLE = { tree = true, mines = true, arena = true, north = true, dalaran = true, last = true }

-- Skipping leaves out this part of the road, or this contract. At a place for killing it only goes to another one.
function Level.Skip()
  if not current then
    return
  elseif current.more then
    current.more()
  elseif WHOLE[current.step] then
    Level.SetDone(current.step, "skip")

    for _, step in ipairs(Level.ROAD) do
      if step[1] == current.step then
        BN.Say("Skipped: %s. A click on it on the page Moovelong brings it back.", step[3])
      end
    end
  end

  Think()
end

function Level.CanSkip()
  return current and (current.more or WHOLE[current.step]) and true or false
end

-- Before the first contract for a dungeon that hits harder than it should you hear why, and can leave all of them out. true: it's asking
local function Advise(one)
  local extra, warned = BN.Healer.Extra(one), BN.Under(BN.me, "warned")
  local why = BN.Healer.Warning(one)

  if not why or warned[extra] then
    return false
  end

  local name = extra == "northrend" and "Northrend" or "Outland"

  BN.UI.Ask({ "careful", format("%s: careful", name) }, format("%s\n%s\n\nTake \"%s\" for +%d%%?", why, BN.Ward.Known() and BN.Ward.Name() .. " saves your bonus when you'd die in there." or "Dying in there loses your bonus. Get Last Resort in your skill tree first, it saves it.",
    BN.Healer.Name(one), one.bonus or 0), "Take it", function()
      warned[extra] = true
      BN.Healer.Take(one)
    end, format("No dungeons in %s", name), nil, function()
      warned[extra], BN.opt[extra] = true, false
      BN.Say("Dungeons in %s are left out from now on. The tick on the page Moovelong brings them back.", name)
      BN.Changed()
    end)

  return true
end

-- the healer's window has opened while the guide is on: takes the contract that the pointer has named on the way
BN.Start(function()
  BN.Healer.OnOpen(function()
    -- not with a full bonus, and not when you've come to offer your ashes
    local one = on and BN.opt.take and not Asking() and not BN.Healer.Taken() and not BN.Healer.Full() and not Level.offering and BN.Healer.Next()

    if one and (not Level.Fast() or one.key == BN.me.chosen) and not (current and current.step == "top") and not Advise(one) then
      local why = format("taking %s, +%d%%", BN.Healer.Name(one), one.bonus or 0)

      if BN.opt.ask then
        BN.Soon({ key = "contract", text = "Spirit Healer contract", why = why, seconds = 0, run = function() BN.Healer.Take(one) end, can = BN.Healer.Open })
      elseif BN.Healer.Take(one) then
        BN.Say("Spirit Healer contract: %s.", BN.Tongue(why))
      end
    end
  end)
  BN.Every(0.5, function()
    NewRun()

    if on or BN.PageOpen("level") then
      Think()
    end
  end)
end)

BN.On("PLAYER_LEVEL_UP", function()
  choice = 1
end)

function Level.Show()
  local search = on and BN.Finder.Show()

  -- the search for a dungeon is faster than the clock here
  if search then
    search.bonus = current and current.bonus
    return search
  end

  return on and current or nil
end

-- which part of the road you're at, for the page
function Level.At()
  local level = UnitLevel("player")

  if current and current.step ~= "dead" then
    return current.step
  end

  return level >= 80 and "top" or level < 15 and "mines" or "contracts"
end
