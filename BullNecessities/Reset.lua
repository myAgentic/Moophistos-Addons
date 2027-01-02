-- When every boss of a dungeon is dead and you've left it, all instances are reset by itself, so that you get a new one the next time you walk in. It's the same as "Reset all instances" on your own portrait. The
-- dungeon finder makes a new one every time, so after one of its dungeons there's nothing to do.
--
-- The server refuses it as long as somebody is still in there, and tells everybody inside that you've tried. So it waits until all players of your party or raid are out, and does it right then. See Mates.At for
-- how one knows that. When the server says no all the same, because somebody is offline or just going through a door, it's tried again a bit later. What ends it: success, your No, the door of the next dungeon,
-- or an hour. /bull instances begins it by hand, whenever you want.
--
-- A reset starts all of them over. So when you've begun with another one that isn't done yet, it only happens with your click. In a group only the leader can do it.

local _, BN = ...

local format, match = string.format, string.match

local OLD = 3600                        -- so many seconds after you've left one nobody asks about it any more
local GAP, SLOW, QUICK = 10, 30, 18     -- seconds between two tries, and between two later ones, after so many quick ones
local ANSWER, MORE = 4, 1               -- seconds for the server to say something, and after each word of it until there are no others
local AFTER = 30                        -- so many seconds long everything else goes first: contracts that have to be given up, the way to the Spirit Healer
local CALM = 0.5                        -- seconds after the door until the bar comes. They count as part of its time, so that the new one is there SOON seconds after you're out
local SOON, USUAL = 1.5, 2               -- seconds until it happens, as long as "Seconds to say no" isn't more than it is for a new player
local LEAST = 1                         -- seconds that the bar is there at least, for a No
local SAY = 0.5                         -- seconds for the names of all that are new, before the group hears about it
local LEFT = 8                          -- seconds for a No when the dungeon wasn't done
local SILENT = 2                        -- so often it's tried when the server doesn't say a word
local KNOWN = 10                        -- so many seconds after the door the game says the right name of where you are

local tried, again, silent = 0, 0, 0    -- how often it has tried, when the next time is, and how often there was no answer
local waiting                           -- until when the server may answer
local fresh, refused = 0, {}            -- what it has said to this try: so many are new, and the names of the others -> why
local problem                           -- the same in words
local news                              -- the names of those that are new and that the party hasn't heard about yet
local door = 0                          -- when the last loading screen was over
local hand                              -- { at } when you've started it yourself
local within                            -- the dungeon that you're in, for the moment when you leave it
local since                             -- when you've come in there
local said                              -- it has said who's still inside
local away                              -- the server has said that somebody is offline
local mute = {}                         -- name -> true: it hasn't said a word to that one, so it's one that can't be reset, like a heroic one

-- what the server says to it, and what that means
local REFUSED = { { "INSTANCE_RESET_FAILED", "Somebody is still in %s" }, { "INSTANCE_RESET_FAILED_OFFLINE", "Somebody in your group is offline" },
  { "INSTANCE_RESET_FAILED_ZONING", "Somebody is just going into %s" } }

-- BN.me.cleared = { name, at, left }: the dungeon that's done, and when you've been in it the last time. left: it isn't done, but you want new ones after each of them. BN.me.begun = { [name] = when }: those where
-- one boss is dead and another one isn't.

-- the game's own rules for it, see its menu on your portrait
local function May()
  local alone = GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0

  return (alone or IsPartyLeader()) and not (HasLFGRestrictions and HasLFGRestrictions()) and true or false
end

-- one that you've begun with and that isn't done
local function Other(name)
  local begun = BN.Under(BN.me, "begun")

  for other, at in pairs(begun) do
    if time() - at > OLD then
      begun[other] = nil
    elseif other ~= name then
      return other
    end
  end
end

-- from the beginning
local function Fresh()
  tried, again, silent, waiting, problem, fresh, refused = 0, 0, 0, nil, nil, 0, {}
  said, away = nil, nil
end

-- Everybody whose zone has one of these names is still inside of a dungeon: the names of those that you've been in yourself, as the game says them in its lists. name -> true
local function Halls()
  return BN.Under(BN.db, "halls")
end

local function Inside()
  local _, list = BN.BossList()
  local name = GetInstanceInfo()

  BN.StopSoon("reset")
  Fresh()
  hand, within = nil, nil
  since = since or GetTime()

  if GetTime() - since > KNOWN then
    for _, zone in ipairs({ GetRealZoneText() or "", name or "" }) do
      Halls()[zone] = zone ~= "" or nil
    end
  end

  -- the server hasn't said anything yet, or it's one of the finder's
  if not list or not name or name == "" or IsPartyLFG and IsPartyLFG() then
    return
  end

  local begun, dead, alive = BN.Under(BN.me, "begun"), 0, 0

  for _, boss in ipairs(list) do
    dead, alive = dead + (boss.dead and 1 or 0), alive + (boss.dead and 0 or 1)
  end

  within = name

  if list.cleared or alive == 0 then
    BN.me.cleared, begun[name] = { name = name, at = time() }, nil
  else
    begun[name] = dead > 0 and time() or nil

    if BN.me.cleared and BN.me.cleared.name == name then
      BN.me.cleared = nil
    end
  end
end

local function Run()
  tried, waiting, problem, fresh, refused = tried + 1, GetTime() + ANSWER, nil, 0, {}
  ResetInstances()
end

local function Can()
  if UnitIsDeadOrGhost("player") then
    return false, "When you're alive again"
  end

  return GetTime() >= again, problem or "One moment"
end

local function Done()
  BN.me.cleared, hand = nil, nil
  BN.StopSoon("reset")
  Fresh()
end

-- everything that the server has to say to a try is there
local function Judge()
  local name, why = next(refused)

  waiting = nil

  if name then
    away = why == REFUSED[2][2] or nil
    problem, again, silent = BN.Speak(why, name), GetTime() + (tried < QUICK and GAP or SLOW), 0
  elseif fresh > 0 then
    if hand or tried > 1 then
      BN.Say(fresh == 1 and "Your dungeon is a new one now." or "All %d dungeons are new ones now.", fresh)
    end

    BN.me.begun = {}
    Done()
  else
    -- Not a word. Maybe it has got lost, so one more time. After that there was nothing to reset.
    silent = silent + 1

    if silent < SILENT then
      again = GetTime() + GAP
    else
      if hand then
        BN.Say("There's nothing to reset.")
      elseif BN.me.cleared then
        mute[BN.me.cleared.name] = true
      end

      Done()
    end
  end
end

-- How long the bar runs. Right after the door the time since then is taken off. When it had to wait for somebody it's all of it.
local function Pause()
  local passed = GetTime() - door
  local full = BN.opt.pause > USUAL and BN.opt.pause or SOON

  return passed < full and math.max(LEAST, full - passed) or full
end

-- The leader tells the group which ones are new, also when it was done in the menu on the portrait. The server names them one after another, so it's a moment later and one line for all. In English, because nobody
-- knows what the others speak. At level 80 it also says how many dungeons of this hour the leader has used, the same number as on the timer.
local function Tell()
  local names = table.concat(news, ", ")
  local text = #news == 1 and format("%s has been reset.", names) or format("%d dungeons have been reset: %s.", #news, names)
  local count, most = BN.Hour.Clock()
  local raid = GetNumRaidMembers() > 0

  text = count and format("%s Dungeon lockout: %d/%d.", text, count, most) or text

  news = nil

  if BN.opt.resettell and (raid and IsRaidLeader() or not raid and GetNumPartyMembers() > 0 and IsPartyLeader()) then
    SendChatMessage(text:sub(1, 255), raid and "RAID" or "PARTY")
  end
end

local function Stop()
  Done()
  BN.Say("They stay as they are. /bull instances resets them later, or \"Reset all instances\" in the menu on your portrait.")
end

local function Offer()
  if waiting and GetTime() < waiting then
    return
  elseif waiting then
    Judge()
  end

  local done = BN.me.cleared

  if done and time() - done.at > OLD then
    BN.me.cleared, done = nil, nil
  end

  if hand and GetTime() - hand.at > OLD then
    hand = nil
  end

  if not hand and (not done or not BN.opt.reset or mute[done.name]) or not May() then
    BN.StopSoon("reset")
    return
  end

  -- as long as somebody is still in there it would only be refused
  local inside = BN.Mates.At(Halls())

  if inside[1] then
    if not said then
      said = true
      BN.Say("All instances get reset as soon as everybody is out. Still inside: %s.", table.concat(inside, ", "))
    end

    again = 0
    BN.StopSoon("reset")
    return
  elseif away and BN.Mates.Away()[1] then
    BN.StopSoon("reset")
    return
  end

  local other = not hand and Other(done.name)
  local text = tried > 0 and BN.Speak("Resetting all instances, try %d", tried + 1) or "Resetting all instances"
  local why = other and format("%s isn't done and starts over, too", other) or hand and "All of them start over" or format(done.left and "You've left %s" or "%s is done", done.name)

  if BN.HasSoon("reset") then
    BN.SoonText("reset", text, why)
    return
  elseif BN.SoonNow() or GetTime() - door < CALM then
    return
  end

  BN.Soon({ key = "reset", text = text, why = why, seconds = (tried > 0 or hand) and 0 or done.left and math.max(LEFT, BN.opt.pause) or Pause(), click = other and tried == 0 or nil, lazy = AFTER, can = Can, run = Run,
    stop = Stop })
end

-- By hand: /bull instances, the menu on the timer, or the pointer's button.
function BN.ResetAll()
  if IsInInstance() then
    BN.Say("That only works outside of a dungeon.")
  elseif not May() then
    BN.Say("In a group only the leader can do that.")
  else
    Done()
    hand = { at = GetTime() }
    Offer()
  end
end

local function Look()
  local inside, kind = IsInInstance()

  since = inside and since or nil

  if not inside then
    -- Out of one that isn't done, and you want new ones in any case. A ghost only runs back to its body.
    if within and BN.opt.resetleft and not BN.me.cleared and not UnitIsDeadOrGhost("player") then
      BN.me.cleared, BN.Under(BN.me, "begun")[within] = { name = within, at = time(), left = true }, nil
    end

    if not UnitIsDeadOrGhost("player") then
      within = nil
    end

    Offer()
  elseif kind == "party" then
    Inside()
  end
end

BN.On("CHAT_MSG_SYSTEM", function(text)
  local done = BN.me.cleared
  local name = INSTANCE_RESET_SUCCESS and match(text or "", BN.Pattern(INSTANCE_RESET_SUCCESS))

  if name then
    BN.Under(BN.me, "begun")[name], mute[name], refused[name] = nil, nil, nil
    fresh = fresh + 1

    if not news then
      news = {}
      BN.After(SAY, Tell)
    end

    news[#news + 1] = name

    -- more of them can follow. When it was somebody else who has done it, there's nothing left to do.
    if waiting then
      waiting = GetTime() + MORE
    elseif done and done.name == name then
      Done()
    end

    return
  end

  for _, one in ipairs(waiting and REFUSED or {}) do
    name = _G[one[1]] and match(text or "", BN.Pattern(_G[one[1]]))

    if name then
      refused[name], waiting = one[2], GetTime() + MORE

      return
    end
  end
end)

-- right after the loading screen, because the door is only a step away
BN.On("PLAYER_ENTERING_WORLD", function()
  door = GetTime()
  BN.After(CALM, Look)
end)

BN.Start(function()
  BN.Every(1, Look)
end)
