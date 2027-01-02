-- Getting into the right dungeon with the random dungeon finder. Below level 80 you can leave a random dungeon and join again as often as you
-- like, and every time it's another one. So this goes on until it is the one that you want. Before it leaves or joins it counts down where you
-- can see it, and one click stops it. The one click that the game wants from you is its own button Enter Dungeon.
--
-- At level 80 that doesn't work: whoever leaves twice there is a Deserter for 30 minutes. So there it only joins once.

local _, BN = ...

local format = string.format
local min = math.min

local LEAST = 15                        -- the finder opens at this level
local TOP = 80
local PATIENCE = 12                     -- seconds for each step before it asks you to help
local TIDY = 15                         -- so many seconds it waits at most until the last dungeon's contracts are back at the board
local TRIES = 10                        -- after so many wrong ones it waits outside and asks whether to go on
local QUESTION = "EBONHOLD_LFD_TORMENT_CONFIRM"  -- Ebonhold's own window that asks before every join above Normal

local TAKEN = { queued = true, rolecheck = true, proposal = true }  -- what the finder says when it has your request

local Finder = {}

BN.Finder = Finder

local GROUP = 5                         -- seconds until somebody who has accepted should be inside
local ANSWER = 6                        -- seconds for the server to say what's open to you
local LOOKS = 3                         -- so many times it looks whether the server has named the bosses
local PAYS, GROWS, FULL = 3, 1.3, 10    -- orbs for a dungeon on Normal, so many times as much with each Torment, and up to which one

local hunt                              -- { dungeon, tries, state, at, rest = tries until it asks, here = the wrong one, out = it's stuck inside }
local finished = false                  -- the finder has paid for its dungeon, so leaving costs nothing. Some bosses can still be alive then.

function Finder.On()
  return hunt ~= nil
end

-- The game says so when it doesn't let an addon do something without a click. From then on the bar waits for yours.
local blocked = {}

for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
  BN.On(event, function(addon, what)
    if addon == "BullNecessities" then
      what = string.gsub(tostring(what or ""), "%(%)$", "")
      blocked[what] = (blocked[what] or 0) + 1
      BN.Changed()
    end
  end)
end

-- how often it has said that about one of its functions, or about any of these
function BN.Blocked(...)
  local count = 0

  for index = 1, select("#", ...) do
    count = count + (blocked[select(index, ...)] or 0)
  end

  return count > 0 and count or false
end

-- joining and leaving have nothing to do with each other: when only one of them wants a click, the other one still goes by itself
local function NoJoin() return BN.Blocked("JoinLFG") end
local function NoLeave() return BN.Blocked("LFGTeleport", "LeaveParty") end
local function Barred() return BN.Blocked("JoinLFG", "LFGTeleport", "LeaveParty") end

local function Set(state)
  hunt.state, hunt.at, hunt.out = state, GetTime(), nil
  BN.Changed()
end

-- the window with that question, and what it asks. The game only gives the window's name.
local function Asked()
  local name = StaticPopup_Visible(QUESTION)
  local dialog = type(name) == "string" and _G[name] or nil

  return dialog, dialog and dialog.text and dialog.text.GetText and dialog.text:GetText() or nil
end

-- Ebonhold asks above Normal, so that nobody joins on a Torment that he has forgotten about. The finder follows yours, so that's answered here, also when you've clicked Find Group yourself. While it looks for
-- one dungeon your own yes counts for the next tries, too, as long as the question is the same.
local function Agree()
  local dialog, words = Asked()

  if dialog and (BN.Torment.Fits() or hunt and words and hunt.agreed == words) and not NoJoin() and type(StaticPopup_OnClick) == "function" then
    BN.Call(StaticPopup_OnClick, dialog, 1)
  end
end

if type(StaticPopup_Show) == "function" then
  hooksecurefunc("StaticPopup_Show", function(which)
    if which == QUESTION then
      BN.Safe(Agree)
    end
  end)
end

-- it needs your help, and says which. out: as soon as you're outside it goes on.
local function Stuck(why, out)
  Set("stuck")
  hunt.why, hunt.out = why, out
end

-- the group that the finder has made. Up to the next try it has to go.
local function Grouped()
  return IsPartyLFG and IsPartyLFG() and true or false
end

-- how many orbs it pays for a dungeon, on the Torment that it's on, and the name of that one, or nil for Normal
function Finder.Orbs()
  local tier = BN.FinderLevel() or 1

  return math.floor(PAYS * GROWS ^ math.min(FULL, tier - 1) + 0.5), tier > 1 and BN.Tongue(MooLadder.Name(tier)) or nil
end

-- until when the finder won't take you, or nil
function Finder.Wait()
  local til = 0

  for _, get in ipairs({ GetLFGDeserterExpiration or false, GetLFGRandomCooldownExpiration or false }) do
    til = math.max(til, get and tonumber((BN.Call(get))) or 0)
  end

  return til > GetTime() and til - GetTime() or nil
end

-- why it can't join, or nil
function Finder.No()
  local level = UnitLevel("player")

  if level < LEAST then
    return format("The dungeon finder opens at level %d.", LEAST)
  elseif UnitIsDeadOrGhost("player") then
    return "Not while you are dead."
  elseif Finder.Wait() then
    return format("The finder lets you in again in %s.", BN.Clock(Finder.Wait()))
  elseif GetNumPartyMembers() > 0 and not IsPartyLeader() then
    return "You're in a group. Only its leader can join, for everybody."
  elseif level >= TOP and Grouped() and GetNumPartyMembers() == 0 and not finished then
    return "You're still in the finder's last group. Leaving it before the last boss counts for Deserter, so I leave that to you."
  end
end

-- Can you roll again when it's the wrong one? Returns false and why not.
function Finder.Rolls()
  if UnitLevel("player") >= TOP then
    return false, "At level 80 whoever leaves twice gets Deserter for 30 minutes, so I join once and don't roll again."
  elseif GetNumPartyMembers() > 0 then
    return false, "In a group everybody would have to leave together, so I join once and don't roll again."
  end

  return true
end

-- Is a random dungeon open to you, as far as the game knows? It only looks that up when its own window opens. So after a level-up it still has the
-- answer for the level before, and at 15 it would say "You must advance to a higher level". That's why it's asked again first.
local function Opened()
  if not (IsLFGDungeonJoinable and GetNumRandomDungeons and GetLFGRandomDungeonInfo) then
    return true
  end

  local first

  for index = 1, GetNumRandomDungeons() or 0 do
    local id = GetLFGRandomDungeonInfo(index)

    first = first or id

    if id and IsLFGDungeonJoinable(id) then
      return true
    end
  end

  return false, first
end

local lookedAt = -99

local function AskOpened()
  if RequestLFDPlayerLockInfo and GetTime() - lookedAt > 2 then
    lookedAt = GetTime()
    RequestLFDPlayerLockInfo()

    if GetNumPartyMembers() > 0 and RequestLFDPartyLockInfo then
      RequestLFDPartyLockInfo()
    end
  end
end

-- why nothing is open to you, in the game's own words when it has some
local function Closed(id)
  local why = id and LFDConstructDeclinedMessage and BN.Call(LFDConstructDeclinedMessage, id)

  return why and "The game says: " .. why or "The game says that no random dungeon is open to you yet. Open the finder yourself once, then try again."
end

local function Join()
  if not hunt then
    return
  end

  local why = Finder.No()

  if why then
    BN.Say(why)
    Stuck(why)
    return
  elseif Grouped() and GetNumPartyMembers() == 0 and not IsInInstance() then
    -- outside, but still in the old group, and nobody else is in it. With others in it their leader joins for all of them.
    hunt.parted = (hunt.parted or 0) + 1

    if hunt.parted > 2 then
      hunt.parted = nil
      Stuck("You're still in the finder's last group. Leave it, then try again.")
      return
    end

    Set("leaving")
    LeaveParty()
    BN.After(1.5, function()
      if hunt and hunt.state == "leaving" and not IsInInstance() then
        hunt.next()
      end
    end)
    return
  end

  hunt.parted = nil

  if not Opened() then
    Set("looking")
    AskOpened()
    return
  end

  -- on the Torment that you're on, see Torment.lua
  if not BN.Torment.Fit() then
    Set("level")
    return
  end

  -- it would go on forever
  if not hunt.any and BN.Possible.Never(hunt.dungeon) then
    Stuck("At your level the dungeon finder never picks it.")
    return
  end

  hunt.tries, hunt.rest = hunt.tries + 1, hunt.rest - 1
  Set("queued")

  -- Ebonhold has its own version of this one. It picks the random dungeon for your level, and asks first above Normal.
  if type(LFDQueueFrame_Join) == "function" then
    BN.Call(LFDQueueFrame_Join)
  end

  if Asked() then
    hunt.asks = select(2, Asked())
    Set("question")
  end
end

local function Leave()
  if not hunt then
    return
  end

  Set("leaving")

  if IsInInstance() then
    BN.LeaveDungeon()
  else
    LeaveParty()
  end
end

-- Runs a step. Whoever has clicked for it has done all that he can, so when it still doesn't work the game's own window has to do it.
local function Step(run)
  return function(clicked)
    if hunt then
      hunt.clicked = clicked and Barred() or nil
      run()
    end
  end
end

local function JoinSoon()
  -- behind the next loading screen there's no time for what the last dungeon has left in your quest log
  if not IsInInstance() and GetTime() - hunt.at < TIDY and BN.GivingUp() then
    BN.After(0.2, function()
      if hunt then
        JoinSoon()
      end
    end)
    return
  end

  if hunt.any and hunt.tries > 0 then
    Stuck("The invitation has run out.")
    return
  elseif hunt.rest <= 0 then
    -- so many wrong ones: is somebody still there?
    Set("asking")
    return
  end

  Set("joining")
  BN.Soon({ key = "finder", text = hunt.any and "Next dungeon" or "Next try", why = hunt.any and "joins the dungeon finder" or format("joins the dungeon finder, try %d", hunt.tries + 1), seconds = BN.opt.pause, click = NoJoin(), run = Step(Join), stop =
    Finder.Enough })
end

-- Is it the same dungeon? Returns a second true when it is, but nobody knows yet which part of it, or it's only a guess that it's another one.
function Finder.Same(dungeon, other)
  if dungeon.id and dungeon.id == other.id then
    if not dungeon.wing or dungeon.wing == other.wing then
      return true
    end

    return false, not other.wing or BN.WingGuessed(other)
  end

  for _, name in ipairs(dungeon.names or {}) do
    if name == BN.Plain(other.name) then
      return true
    end
  end

  return false
end

-- after every loading screen
local Arrived

function Arrived()
  if not hunt then
    return
  end

  local here = BN.InDungeon()

  -- right behind the loading screen the game may not know yet where that is
  if not here and IsInInstance() and (hunt.blind or 0) < 10 then
    hunt.blind = (hunt.blind or 0) + 1
    BN.After(0.3, Arrived)
    return
  end

  hunt.blind = nil

  if here and hunt.any then
    hunt = nil
    BN.Changed()
  elseif here then
    -- a name that the list doesn't have, because the game runs in another language: only you can say whether it's the right one
    local same, part = Finder.Same(hunt.dungeon, here)
    local unsure = part or not here.id and not BN.NotDungeon(here.name, hunt.dungeon.id)

    -- the server's list of the bosses says it, and that comes a moment later
    if unsure and not same and not BN.BossList() and (hunt.looks or 0) < LOOKS then
      hunt.looks, hunt.here = (hunt.looks or 0) + 1, here.name
      Set("arrived")
      BN.After(1, Arrived)
      return
    end

    hunt.looks = nil

    if unsure and not same then
      hunt.here = here.name
      Set("which")
      return
    elseif same then
      local tries = hunt.tries

      BN.Say("This is %s, after %s.", hunt.dungeon.name, BN.Plural(tries, "try", "tries"))
      PlaySound("ReadyCheck")
      hunt = nil
      BN.StopSoon("finder")
      BN.Changed()
      return
    end

    local rolls, why = Finder.Rolls()

    if not rolls then
      BN.Say("This is %s, not %s. %s", here.name, hunt.dungeon.name, why)
      hunt = nil
      BN.Changed()
      return
    end

    hunt.here = here.name
    Set("wrong")
    BN.Soon({ key = "finder", text = "Leaving", why = format("%s isn't %s", BN.ShortName(here), BN.ShortName(hunt.dungeon)), seconds = BN.opt.pause, click = NoLeave(), run = Step(Leave), stop =
      Finder.Enough })
  elseif hunt.state == "leaving" or hunt.out then
    -- outside, but still in the group that the finder made
    Set("leaving")

    if Grouped() then
      LeaveParty()
    end

    -- the group is gone long before the bar for the next try has run down
    BN.After(0.2, function()
      if hunt and hunt.state == "leaving" then
        JoinSoon()
      end
    end)
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  BN.After(0.3, Arrived)
end)

-- your answer to "Is this Shadowfang Keep?"
local function Named(right)
  if hunt and hunt.state == "which" then
    if hunt.dungeon.wing then
      BN.TellWing(hunt.dungeon, right)
    else
      BN.NameDungeon(hunt.here, hunt.dungeon.id, right)
    end

    Arrived()
  end
end

-- the same question for somebody who has walked in, and what to say when the finder's dungeon is over
function Finder.Ask(dungeon, name)
  local function Answer(right)
    return function()
      if dungeon.wing then
        BN.TellWing(dungeon, right)
      else
        BN.NameDungeon(name, dungeon.id, right)
      end

      BN.Level.Look()
    end
  end

  return { title = format("Is this %s?", dungeon.name), line = name, button = { "Yes", Answer(true), dungeon.wing and "The server didn't say which part of it this is." or
    "I remember the name." }, other = { "No", Answer(false), dungeon.wing and "Then it's another part." or "I remember that it's another one." } }
end

-- the dungeon that the finder is looking for right now, or nil
function Finder.Goal()
  return hunt and hunt.dungeon or nil
end

-- has the finder paid for its dungeon already?
function Finder.Paid()
  return finished and Grouped()
end

function Finder.Over(here)
  local bosses = BN.Bosses()

  -- The finder can be content while two bosses are still alive, like in the Deadmines, and a contract wants all of them
  if bosses and #bosses.left > 0 or not bosses and not Finder.Paid() then
    return nil
  elseif not Grouped() then
    return { title = here.name .. " is done", line = "walk out, and it goes on" }
  end

  return { title = here.name .. " is done", line = "leave it, and it goes on", button = { "Leave dungeon", BN.LeaveDungeon,
    "Teleports you out, like the finder's eye at the minimap." } }
end

-- Out of a dungeon. The finder's group can be teleported out, see BN.Go. Whoever has walked in walks out, unless the waystones answer in there.
function BN.WayOut(view)
  local button = view and view.button

  if button and button[1] == "Teleport" and IsInInstance() and Grouped() then
    view.button = { "Out of here", button[2], "The finder's own way out, like its eye at the minimap. It works in a fight, too, with half of the dungeon behind you. From out there it goes on:\n" .. button[3] }
  elseif button and button[1] == "Teleport" and IsInInstance() and not BN.StonesInside() then
    view.button, view.stone, view.note = nil, nil, "Walk out of here first, then a waystone gets you there."
  end

  return view
end

BN.On("LFG_COMPLETION_REWARD", function() finished = true end)

-- The game's own Ready Check window, after your click on Enter Dungeon: one picture for each player, with who has said yes. Ebonhold hides every picture that has no name, and the server sends no names at all,
-- so the window was empty (Moophisto's report, January 2, 2027). The game knows how many there are and has already drawn them, so they only have to come back, in the middle. Once Ebonhold shows them itself
-- there's nothing to do here.
local SLOT, EDGE = 55, 15
local watched

local function Faces()
  local window = _G.LFDDungeonReadyStatus

  if not window or not window:IsShown() then
    return
  end

  local most, seen = _G.NUM_LFD_MEMBERS or GROUP, 0
  local count = min(tonumber((select(10, GetLFGProposal()))) or 0, most)

  for index = 1, most do
    local slot = _G["LFDDungeonReadyStatusPlayer" .. index]

    if not slot then
      return
    end

    seen = seen + (slot:IsShown() and 1 or 0)
  end

  if count == 0 or seen >= count then
    return
  end

  for index = 1, most do
    local slot = _G["LFDDungeonReadyStatusPlayer" .. index]

    if index <= count then
      slot:ClearAllPoints()
      slot:SetPoint("LEFT", window, "LEFT", EDGE + (most - count) * SLOT / 2 + (index - 1) * SLOT, -10)
      slot:Show()
    else
      slot:Hide()
    end
  end
end

-- Only now, because Ebonhold comes first then: it takes hold of the window when you enter the world.
local function Watch()
  if not watched and type(_G.LFDDungeonReadyPopup_Update) == "function" and type(_G.GetLFGProposal) == "function" then
    watched = true
    hooksecurefunc("LFDDungeonReadyPopup_Update", function() BN.Safe(Faces) end)
  end
end

BN.On("LFG_PROPOSAL_SHOW", function()
  Watch()
  finished = false

  if hunt then
    Set("asked")
  end
end)

BN.On("LFG_PROPOSAL_FAILED", function()
  if hunt and (hunt.state == "asked" or hunt.state == "queued") then
    JoinSoon()
  end
end)

-- the server has said what's open to you
for _, event in ipairs({ "LFG_UPDATE_RANDOM_INFO", "LFG_LOCK_INFO_RECEIVED" }) do
  BN.On(event, function()
    if hunt and hunt.state == "looking" and Opened() then
      Join()
    end
  end)
end

BN.On("PLAYER_LEVEL_UP", function() BN.After(2, AskOpened) end)

-- looks after steps that take too long
BN.Start(function()
  BN.After(9, function()
    if UnitLevel("player") >= LEAST and not Opened() then
      AskOpened()
    end
  end)
  BN.Every(1, function()
    if not hunt then
      return
    end

    local mode, more = GetLFGMode()
    local waited = GetTime() - hunt.at

    local barred = Barred() or 0

    if hunt.state == "level" then
      if BN.Torment.Fit() then
        Join()
      end
    elseif hunt.state == "looking" then
      local open, id = Opened()

      if open then
        Join()
      elseif waited > ANSWER then
        Stuck(Closed(id))
      end
    elseif hunt.state == "question" and not Asked() then
      -- you've clicked. After a yes the finder has the request in a moment.
      hunt.answered = true
      Set("queued")
    elseif hunt.state == "queued" and TAKEN[mode or ""] then
      hunt.agreed = hunt.answered and hunt.asks or hunt.agreed
      hunt.again, hunt.answered, hunt.clicked = nil, nil, nil
    elseif hunt.state == "queued" and hunt.answered and waited > 3 then
      hunt.answered = nil
      Stuck("You've said no in Ebonhold's window.")
    elseif hunt.state == "queued" and hunt.clicked and barred > hunt.clicked then
      Stuck("Use the game's own window: open the finder and click Find Group.")
    elseif hunt.state == "queued" and (waited > PATIENCE or BN.Blocked("JoinLFG") and not hunt.clicked) then
      if hunt.again then
        Stuck("The finder didn't take the request. Open it yourself once and click Find Group.")
      else
        -- once more, before it asks for your help
        hunt.again, hunt.tries, hunt.rest = true, hunt.tries - 1, hunt.rest + 1
        JoinSoon()
      end
    elseif hunt.state == "asked" and mode == "queued" and waited > 2 then
      -- somebody else has said no, and the finder looks on by itself
      Set("queued")
    elseif hunt.state == "asked" and mode ~= "proposal" and not IsInInstance() and waited > GROUP then
      -- accepted, but you were in the air or on something and it didn't take you along. Or the invitation has run out.
      if Grouped() then
        Set("outside")
      else
        JoinSoon()
      end
    elseif hunt.state == "outside" and not Grouped() then
      JoinSoon()
    elseif hunt.state == "stuck" and mode == "queued" then
      Set("queued")
    elseif hunt.state == "stuck" and mode == "proposal" and more == "unaccepted" then
      Set("asked")
    elseif hunt.state == "leaving" and IsInInstance() and hunt.clicked and barred > hunt.clicked then
      Stuck("Use the game's own way: right-click the finder's eye at the minimap and teleport out.", true)
    elseif hunt.state == "leaving" and IsInInstance() and NoLeave() and not hunt.clicked then
      -- it needs a click, so the bar comes again and waits for it
      Arrived()
    elseif hunt.state == "leaving" and waited > PATIENCE then
      if IsInInstance() then
        Stuck("I couldn't leave by myself. Right-click the finder's eye at the minimap and teleport out.", true)
      else
        JoinSoon()
      end
    end
  end)
end)

-- Why it joins again and again until it's one certain dungeon: only the finder pays orbs, and it picks at random. In the contract's own dungeon both count.
function Finder.Why()
  return format("Why: the finder pays %d orbs, walking in none", (Finder.Orbs()))
end

function Finder.Long()
  return BN.Speak("Why the finder: every dungeon through it pays %d Orbs of Lost Memories, and walking in pays none. It picks one at random, so it takes a few tries until it's the one where your "
    .. "contract counts, too.", (Finder.Orbs()))
end

-- "for Deadmines, it pays 3 orbs"
function Finder.For(dungeon)
  local orbs, torment = Finder.Orbs()

  if torment then
    return format("for %s on %s, it pays %d orbs", BN.ShortName(dungeon), torment, orbs)
  end

  return format("for %s, it pays %d orbs", BN.ShortName(dungeon), orbs)
end

local explained = false                 -- has the chat said it since the login?

local function Explain()
  if not explained and not hunt.any then
    explained = true
    BN.Say("I join the finder until it's %s. It pays %d Orbs of Lost Memories for every dungeon, and walking in pays none. It picks one at random, and in this one your contract counts, too. \"Walk in\" on the "
      .. "pointer goes there without the orbs.", hunt.dungeon.name, (Finder.Orbs()))
  end
end

-- joins once, whatever comes
function Finder.Any()
  local why = Finder.No()

  if why then
    BN.Say(why)
  else
    hunt = { dungeon = { name = "a random dungeon" }, any = true, tries = 0, rest = 1, state = "joining", at = GetTime(), next = JoinSoon }
    Join()
  end
end

-- The next random one, for whoever only wants to level fast. Out of a dungeon it leaves first. In a group its leader joins from inside.
function Finder.Next()
  if Finder.No() or not (BN.InDungeon() and Grouped() and GetNumPartyMembers() == 0) then
    Finder.Any()
    return
  end

  hunt = { dungeon = { name = "a random dungeon" }, any = true, tries = 0, rest = 1, state = "joining", at = GetTime(), next = JoinSoon }
  Leave()
end

-- Begins to look for a dungeon. Returns false and why not.
function Finder.Hunt(dungeon)
  local why = Finder.No()
  local here = BN.InDungeon()

  if here and Finder.Same(dungeon, here) then
    return false, "You're in it."
  elseif why then
    return false, why
  end

  hunt = { dungeon = dungeon, tries = 0, rest = TRIES, state = "joining", at = GetTime(), next = JoinSoon }
  Explain()

  -- who has walked into a dungeon has no group to leave, and can join from in there
  if here and Finder.Rolls() and (Grouped() or IsInLFGDungeon and IsInLFGDungeon()) then
    Arrived()
  else
    Join()
  end

  return true
end

function Finder.Stop()
  if hunt then
    local state = hunt.state

    hunt = nil
    BN.StopSoon("finder")

    if state == "queued" and GetLFGMode() == "queued" then
      LeaveLFG()
    end

    BN.Changed()
  end
end

-- Your own no. Moovelong doesn't look any more for this contract then, until "Use finder" starts it again.
function Finder.Enough()
  local taken = hunt and not hunt.any and BN.Healer.Taken()

  if taken then
    BN.me.noFind = taken.key
    BN.Say("I don't look any more. \"Use finder\" on the pointer starts it again.")
  elseif hunt and hunt.any and BN.Level.Fast() then
    BN.Level.OnFoot(true)
  end

  Finder.Stop()
end

-- the words for the pointer while it's at it: title, line, button
local function Words()
  local state, name, short = hunt.state, hunt.dungeon.name, BN.ShortName(hunt.dungeon)
  local try = hunt.any and "it takes a moment" or hunt.tries > 0 and format("%s so far", BN.Plural(hunt.tries, "try", "tries")) or nil
  local torment = select(2, Finder.Orbs())

  if torment and state == "queued" then
    try = try and format("%s: %s", torment, BN.Tongue(try)) or torment
  end

  local over = { "Stop", Finder.Enough, "Stops looking." }

  if state == "asked" then
    -- the game only lets its own button do this
    return { title = "Click Enter Dungeon", line = hunt.any and "in the game's window" or format("in the game's window. Maybe %s", short), other = over }
  elseif state == "outside" then
    return { title = "You're still outside", line = "stand still, then go in", button = { "Go in", function() LFGTeleport(false) end, "Teleports you into the finder's dungeon." }, other = over }
  elseif state == "arrived" then
    return { title = "This is " .. hunt.here, line = "one moment, is it the right one?", other = over }
  elseif state == "which" then
    local wing = hunt.dungeon.wing

    return { title = format("Is this %s?", name), line = hunt.here, button = { "Yes", function() Named(true) end, wing and "Then you stay in it." or "I remember the name, and stay." },
      other = { "No, go on", function() Named(false) end, wing and "Leaves it and looks on." or "I remember that it's another one, leave it and look on." } }
  elseif state == "question" then
    return { title = "Click Accept in Ebonhold's window", line = NoJoin() and "The game wants that click from you" or "Once is enough, the next tries go by themselves", other = { "Stop", Finder.Enough,
      "Stops looking. With the finder on Normal nothing asks." } }
  elseif state == "stuck" then
    return { title = format("Looking for %s", name), brief = format("Looking for %s", short), line = hunt.why, button = { "Try again", function()
      hunt.why = nil
      Join()
    end, "Joins the dungeon finder again." }, other = over }
  end

  local dungeon = hunt.dungeon

  if state == "asking" then
    return { title = "Still looking for " .. name, brief = "Still looking for " .. short, line = try, button = { "Keep looking", function()
      hunt.rest = TRIES
      JoinSoon()
    end, format("Ten more tries. It has been the wrong one %s.", BN.Plural(hunt.tries, "time")) }, other = { "Walk in", function() BN.Level.Walk(dungeon) end,
      "Moophisto shows the way to its entrance instead." } }
  end

  -- while a bar runs its own button is the one that stops
  local stop = not BN.HasSoon("finder") and { "Stop", Finder.Enough, "Stops looking, and leaves the finder's queue." } or nil

  local words = try and ", " .. try or ""

  if state == "wrong" then
    return { title = "This is " .. (hunt.here or "another one"), line = format("not %s%s", short, words), button = stop }
  end

  return { title = "Looking for " .. name, brief = "Looking for " .. short, line = state == "leaving" and "leaving this one" .. words or (state == "looking" or state == "level") and "one moment" or try or "", button = stop }
end

function Finder.Show()
  local view = hunt and Words() or nil

  if view and not hunt.any then
    view.note = view.note or Finder.Why()
  end

  return view
end
