-- The button "Invite" in Moo Chat and in the window for friends. The game only says in its own chat what becomes of an invitation, and whoever has Moo Chat instead of it saw and heard nothing at all. So
-- the game's words stand in the talk that you've clicked in, and each step has its sound.

local _, BN = ...

local Chat = BN.Chat
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local LONG = 90                         -- seconds that what the game says still belongs to your invitation
local QUIET = 6                         -- so many without a word, and something is wrong

local asked = {}                        -- the name in small letters -> { name, key = the talk that it's from, at, heard }
local last                              -- the newest one of them
local mine                              -- is it this file that invites right now?

local INVITED, YES, NO = "igPlayerInvite", "igPlayerInviteAccept", "igPlayerInviteDecline"

-- "%s declines your group invitation." as something to look for. Some languages write %1$s.
local function Pattern(name)
  local text = _G[name]

  if type(text) ~= "string" then
    return nil
  end

  text = gsub(gsub(text, "%%%d?%$?s", "\1"), "([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")

  return "^" .. gsub(text, "\1", "(.+)") .. "$"
end

-- What the game can say, with a name in it, the sound for it, whether that's the end of it, and whether it also says so about whispers. Then it's only about an invitation that has just gone out.
local WITH = {}
local NOBODY = Pattern("ERR_BAD_PLAYER_NAME_S")
-- and without one: then it's about the last one
local WITHOUT = {}

for _, one in ipairs({ { "ERR_INVITE_PLAYER_S", INVITED, false }, { "ERR_JOINED_GROUP_S", YES, true }, { "ERR_RAID_MEMBER_ADDED_S", YES, true }, { "ERR_DECLINE_GROUP_S", NO, true }, { "ERR_ALREADY_IN_GROUP_S",
  NO, true }, { "ERR_BAD_PLAYER_NAME_S", NO, true, true }, { "ERR_IGNORING_YOU_S", NO, true, true } }) do
  local pattern = Pattern(one[1])

  if pattern then
    WITH[#WITH + 1] = { pattern, one[2], one[3], one[4] }
  end
end

for _, name in ipairs({ "ERR_NOT_LEADER", "ERR_GROUP_FULL", "ERR_PLAYER_WRONG_FACTION", "ERR_INVITE_RESTRICTED", "ERR_INVITE_IN_COMBAT", "ERR_INVITE_SELF", "ERR_NOT_IN_GROUP" }) do
  if type(_G[name]) == "string" then
    WITHOUT[_G[name]] = true
  end
end

local function Tell(one, text)
  one.heard = true

  if one.key and BN.Does("chat") then
    Chat.Note(one.key, text)
  end
end

local function Refuse(name, key, text)
  PlaySound(NO)
  Tell({ name = name, key = key }, BN.Tongue(text))

  if not key then
    BN.Say(text)
  end
end

local function InGroup(name)
  return (UnitInParty(name) or UnitInRaid(name)) and true or false
end

-- may you invite at all?
local function May()
  if GetNumRaidMembers() > 0 then
    return (IsRaidLeader() or IsRaidOfficer()) and true or false
  end

  return GetNumPartyMembers() == 0 or IsPartyLeader() and true or false
end

-- name: the character that's online. key: the talk that the click was in, or nil. again: the character before that wasn't there.
function BN.Invite(name, key, again)
  if not name or name == BN.name then
    return
  elseif InGroup(name) then
    return Refuse(name, key, "Already in your group.")
  elseif not May() then
    return Refuse(name, key, "Only the leader of your group can invite.")
  end

  local one = { name = name, key = key, at = GetTime(), again = again }

  asked[lower(name)], last = one, one
  PlaySound(INVITED)
  mine = true
  InviteUnit(name)
  mine = nil
  BN.After(QUIET, function()
    if not one.heard then
      one.heard = true
      Refuse(name, key, "The game hasn't said a word about your invitation. Try it again.")
    end
  end)
end

-- Whoever is one talk with all characters gets it on the one that he plays right now, whatever the talk is called (Moophisto's report, December 31). When nobody knows which one that is, it looks first.
function BN.InvitePerson(name, key)
  if not name or not BN.People.Of(name) then
    return BN.Invite(name, key)
  elseif not BN.People.Where(name) then
    Tell({ key = key }, BN.Speak("Looking which character %s is on...", BN.People.Called(name)))
  end

  BN.People.Reach(name, function(found)
    if found then
      BN.Invite(found, key)
    else
      Refuse(name, key, BN.Speak("%s isn't online on any character that I know.", BN.People.Called(name)))
    end
  end)
end

-- "No player named 'X' is currently playing": is he on another one of his by now? Returns whether it looks.
local function Elsewhere(one)
  if one.again or not BN.People.Of(one.name) then
    return false
  end

  BN.People.Instead(one.name, function(other)
    if other and lower(other) ~= lower(one.name) then
      BN.Invite(other, one.key, true)
    else
      Refuse(one.name, one.key, BN.Speak("%s isn't online on any character that I know.", BN.People.Called(one.name)))
    end
  end)

  return true
end

local function Heard(text)
  if type(text) ~= "string" or not last or GetTime() - last.at > LONG then
    return
  elseif WITHOUT[text] then
    if not last.heard then
      PlaySound(NO)
      Tell(last, text)
    end

    return
  end

  for _, one in ipairs(WITH) do
    local name = match(text, one[1])
    -- names are links here and there
    local found = name and asked[lower(match(name, "|h%[(.-)%]|h") or name)]

    if found and GetTime() - found.at < (one[4] and QUIET or LONG) and not (one[4] and found.heard) then
      if one[1] == NOBODY and Elsewhere(found) then
        found.heard, asked[lower(found.name)] = true, nil

        return
      end

      -- the sound for "invited" has been there with your click
      if one[2] ~= INVITED then
        PlaySound(one[2])
      end

      Tell(found, text)

      if one[3] then
        asked[lower(found.name)] = nil
      end

      return
    end
  end
end

-- /invite, or "Invite" in the game's own menu: when that name is somebody with several characters, and this one isn't there, the one that he plays gets it, too
hooksecurefunc("InviteUnit", function(name)
  if not mine and BN.ready and type(name) == "string" and BN.People.Of(name) then
    local one = { name = name, key = BN.People.Key(name), at = GetTime() }

    asked[lower(name)], last = one, one
  end
end)

BN.On("CHAT_MSG_SYSTEM", Heard)
BN.On("UI_ERROR_MESSAGE", Heard)
