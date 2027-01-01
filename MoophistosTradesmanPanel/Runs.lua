-- Joining a run from the services list. Whoever wants one clicks "Ask for a slot", the host says yes or no, and the rest happens by itself: the invitation, taking it, and turning the party into a raid
-- when it's full. Only somebody who is in no other group gets an invitation, and only an invitation that you've asked for is taken.
--
-- These lines go straight from one panel to the other. The first number is the version, the second one the place of the post on its host's list:
--   1;join;<place>;<level>;<class>;<d, h or t: what he plays>     may I join?
--   1;turn;<place>      from the host: yes. Are you in no group?
--   1;ready;<place>     I'm in none, invite me
--   1;no;<place>        and 1;full, 1;gone, 1;cant: why there's no slot. cant: the host doesn't lead his group
--   1;drop;<place>      I don't want to any more, or I'm in another group by now

local _, TP = ...

local max, min = math.max, math.min
local format, lower, match = string.format, string.lower, string.match

local PREFIX = "MooRuns"
local ANSWER = 120                      -- seconds that a host has to answer
local INVITE = 120                      -- seconds in which you take the invitation of somebody who has said yes
local COMES = 90                        -- seconds in which somebody who has a yes should be in the group
local AGAIN = 30                        -- seconds until you can ask the same host again after a no
local CROWD = 10                        -- requests that wait at the same time
local PARTY, RAID = 5, 40
local DUNGEONS = 3                      -- the category that never needs a raid
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

TP.ROLES = { d = "damage", h = "healer", t = "tank" }

local asked = {}                        -- name of the host -> { place, at, state = "asked", "yes", "in" or "no", text }
local requests = {}                     -- who wants to join yours: { name, place, level, class, role, at }
local coming = {}                       -- name -> { place, at, invited }: has a yes, and isn't in the group yet
local riders = {}                       -- name -> place: came into your group that way

local function Members()
  return GetNumRaidMembers() > 0 and GetNumRaidMembers() or GetNumPartyMembers() + 1
end

local function Grouped()
  return Members() > 1
end

local function CanInvite()
  if GetNumRaidMembers() > 0 then
    return (IsRaidLeader() or IsRaidOfficer()) and true or false
  end

  return GetNumPartyMembers() == 0 or IsPartyLeader() and true or false
end

-- is he in your group?
local function Inside(name)
  local kind = GetNumRaidMembers() > 0 and "raid" or "party"

  for index = 1, kind == "raid" and GetNumRaidMembers() or GetNumPartyMembers() do
    if lower(UnitName(kind .. index) or "") == lower(name) then
      return true
    end
  end

  return false
end

local function Send(name, word, place, more)
  SendAddonMessage(PREFIX, format("1;%s;%d%s", word, place, more and ";" .. more or ""), "WHISPER", name)
end

local function Count(list, place)
  local count = 0

  for _, one in pairs(list) do
    count = count + (one.place == place and 1 or 0)
  end

  return count
end

-- your run at this place, when somebody can join it
local function Hosted(place)
  local post = TP.MyPosts()[place]

  return post and TP.Offered(post) and post.run and post.run.left and not TP.RunOver(post.run) and post or nil
end

-- Asking for a slot

-- can one ask for a slot in this run, as far as its post says?
function TP.Joinable(post)
  local run = not post.mine and not post.away and post.run

  return run and not run.look and (run.left or 0) > 0 and TP.IsPublic(post) and true or false
end

-- what the button says, and whether it can be clicked
function TP.JoinWords(post)
  local ask = asked[post.who]

  if ask and ask.place == post.place and ask.state == "asked" then
    return "Take it back", true
  elseif ask and ask.place == post.place and ask.state ~= "no" then
    return ask.state == "in" and "You're in" or "Invitation comes", false
  end

  return "Ask for a slot", true
end

function TP.AskForSlot(post)
  local ask, now = asked[post.who], GetTime()

  if ask and ask.place == post.place and ask.state == "asked" then
    asked[post.who] = nil
    Send(post.who, "drop", post.place)
    TP.Tell(format("You don't ask %s any more.", post.who))
  elseif Grouped() then
    return TP.Tell("You're in a group already. Leave it first, and then ask for a slot.", true)
  elseif ask and ask.state == "no" and now - ask.at < AGAIN then
    return TP.Tell(format("%s has just answered. Wait a moment before you ask again, or write a whisper.", post.who), true)
  else
    local class, number = select(2, UnitClass("player")), 0

    for index, token in ipairs(CLASSES) do
      number = token == class and index or number
    end

    -- a yes of the host for another run of his is over with that
    asked[post.who] = { place = post.place, at = now, state = "asked", text = post.text, tier = post.run.tier }
    Send(post.who, "join", post.place, format("%d;%d;%s", UnitLevel("player"), number, TP.ROLES[TP.opt.role] and TP.opt.role or "d"))
    TP.Tell(format("Asked %s for a slot as %s. After a yes the invitation comes by itself.", post.who, TP.ROLES[TP.opt.role] or "damage"))
  end

  TP.Changed()
end

-- Answering

-- "Greta, level 80 Mage, healer"
local function Words(request)
  local token = CLASSES[request.class]

  return format("%s, level %d%s, %s", request.name, request.level, token and " " .. (LOCALIZED_CLASS_NAMES_MALE[token] or token) or "", TP.ROLES[request.role])
end

local function Take(name)
  for index, one in ipairs(requests) do
    if one.name == name then
      return table.remove(requests, index)
    end
  end
end

-- room in the group itself
local function Room(post)
  local most = post.category == DUNGEONS and PARTY or RAID

  return Members() < most
end

local function Accept(request)
  local post = Hosted(request.place)

  Take(request.name)

  if not post then
    Send(request.name, "gone", request.place)
  elseif not CanInvite() then
    Send(request.name, "cant", request.place)
    TP.Tell("Only the leader of your group can invite somebody.", true)
  elseif post.run.left - Count(coming, request.place) <= 0 or not Room(post) then
    Send(request.name, "full", request.place)
    TP.Tell(format("There's no room for %s any more.", request.name), true)
  else
    coming[request.name] = { place = request.place, at = GetTime() }
    Send(request.name, "turn", request.place)
    TP.Tell(format("%s gets an invitation.", request.name))
  end
end

local function Decline(request)
  if Take(request.name) then
    Send(request.name, "no", request.place)
  end
end

-- Another question is open, or you're fighting: then this one waits.
local function Busy()
  for _, frame in ipairs(TP.UI.asking) do
    if frame:IsShown() then
      -- it has taken the place of this one, so this one comes again
      if requests[1] and frame.about ~= requests[1] then
        requests[1].shown = nil
      end

      return true
    end
  end

  return InCombatLockdown() or UnitAffectingCombat("player")
end

local function AskHost()
  local request = requests[1]

  if not request or Busy() then
    return
  elseif request.shown and request.closed then
    -- closed twice without an answer, and that's no yes
    return Decline(request)
  end

  -- once it may have been the panel that has closed it, together with its own window
  request.closed = request.shown

  local post = Hosted(request.place)

  if not post then
    Take(request.name)

    return Send(request.name, "gone", request.place)
  end

  request.shown = true
  TP.UI.Ask({ false, "Somebody wants a slot" }, format("%s\n\nYour run: %s\nFree slots: %d%s", Words(request), post.text, post.run.left, post.gold > 0 and format("\nYour price: %s gold%s", TP.Number(post.gold),
    post.each and " a slot" or "") or ""), "Invite", function() Accept(request) end, "No", request, function() Decline(request) end)
end

local got = {}

function got.join(sender, place, rest)
  local level, class, role = match(rest, "^(%d+);(%d+);([dht])$")
  local post = Hosted(place)

  if not level or Inside(sender) then
    return
  elseif not post then
    return Send(sender, "gone", place)
  elseif TP.IsHidden(sender) then
    return Send(sender, "no", place)
  elseif not CanInvite() then
    return Send(sender, "cant", place)
  elseif post.run.left - Count(coming, place) <= 0 or not Room(post) then
    return Send(sender, "full", place)
  end

  Take(sender)

  if #requests >= CROWD then
    return Send(sender, "no", place)
  end

  local request = { name = sender, place = place, level = max(1, min(tonumber(level), 80)), class = tonumber(class), role = role, at = GetTime() }

  requests[#requests + 1] = request
  PlaySound("TellMessage")
  TP.Say("%s wants a slot in your run: %s", Words(request), post.text)
  AskHost()
end

function got.drop(sender, place)
  local request = Take(sender)

  if request then
    TP.UI.CloseQuestion(request)
  end

  if coming[sender] and coming[sender].place == place then
    coming[sender] = nil
    TP.Say("%s doesn't take the slot after all.", sender)
  end
end

local function Invite(name)
  if coming[name] and CanInvite() and not Inside(name) then
    coming[name].invited = GetTime()
    InviteUnit(name)
  end
end

function got.ready(sender, place)
  local one = coming[sender]

  if not one or one.place ~= place or one.invited then
    return
  elseif GetNumRaidMembers() == 0 and GetNumPartyMembers() >= PARTY - 1 then
    -- the sixth one needs a raid
    one.invited = GetTime()
    ConvertToRaid()
    TP.After(2, function() Invite(sender) end)
  else
    Invite(sender)
  end
end

-- What the host says

function got.turn(sender, place)
  local ask = asked[sender]

  if ask and ask.place == place and ask.state == "asked" and not Grouped() then
    ask.state, ask.at = "yes", GetTime()
    Send(sender, "ready", place)
    TP.Say("%s has a slot for you: %s. The invitation comes now, and it's taken for you.%s", sender, ask.text, ask.tier and format(" The run is on Torment %d, and only players on the same Torment can group up.", ask.tier) or "")
    TP.Changed()
  else
    Send(sender, "drop", place)
  end
end

for word, text in pairs({ no = "%s has said no this time.", full = "The run of %s is full.", gone = "%s doesn't offer this run any more.", cant = "%s doesn't lead the group and can't invite you. Write a whisper instead." }) do
  got[word] = function(sender, place)
    local ask = asked[sender]

    if ask and ask.place == place and ask.state == "asked" then
      ask.state, ask.at = "no", GetTime()
      TP.Say(text, sender)
      TP.Changed()
    end
  end
end

TP.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "WHISPER" or type(text) ~= "string" or not MooHerd:Somebody(sender) or sender == TP.name then
    return
  end

  local word, place, rest = match(text, "^1;(%a+);([1-9]);?(.*)$")

  if word and got[word] then
    got[word](sender, tonumber(place), rest)
  end
end)

-- The game's question whether you want to join. It's a yes, because you've asked for it.
TP.On("PARTY_INVITE_REQUEST", function(name)
  local ask = asked[name or ""]

  if not ask or ask.state ~= "yes" or GetTime() - ask.at > INVITE then
    return
  end

  ask.state = "in"
  AcceptGroup()

  for index = 1, 4 do
    local dialog = _G["StaticPopup" .. index]

    if dialog and dialog:IsShown() and dialog.which == "PARTY_INVITE" then
      dialog.inviteAccepted = 1         -- closing it would be a no otherwise
      dialog:Hide()
    end
  end

  TP.Changed()
end)

-- Who has come, and who has gone again? Each one changes how many slots are free.
local looking = false

local function Look()
  looking = false

  for name, one in pairs(coming) do
    if Inside(name) then
      local post = TP.MyPosts()[one.place]

      coming[name], riders[name] = nil, one.place

      if post and post.run and post.run.left then
        TP.SetLeft(one.place, post.run.left - 1)
      end
    end
  end

  for name, place in pairs(riders) do
    if not Inside(name) then
      local post = TP.MyPosts()[place]

      riders[name] = nil

      if post and post.run and post.run.left then
        TP.SetLeft(place, post.run.left + 1)
      end
    end
  end

  if Grouped() then
    -- the others needn't answer any more
    for name, ask in pairs(asked) do
      if ask.state == "asked" and not Inside(name) then
        Send(name, "drop", ask.place)
        asked[name] = nil
      end
    end
  else
    for name, ask in pairs(asked) do
      asked[name] = ask.state ~= "in" and ask or nil
    end
  end

  TP.Changed()
end

local function Soon()
  if not looking then
    looking = true
    TP.After(1, Look)
  end
end

TP.On("PARTY_MEMBERS_CHANGED", Soon)
TP.On("RAID_ROSTER_UPDATE", Soon)

-- a post that's gone or has another run in it now has nothing to do with who came for the old one
function TP.ForgetRiders(place)
  for name, at in pairs(riders) do
    riders[name] = at ~= place and at or nil
  end
end

TP.Channel.OnLeft(function(name)
  for known, ask in pairs(asked) do
    if lower(known) == lower(name) then
      if ask.state == "asked" then
        TP.Say("%s isn't there any more.", known)
      end

      asked[known] = nil
      TP.Changed()
    end
  end

  for index = #requests, 1, -1 do
    if lower(requests[index].name) == lower(name) then
      TP.UI.CloseQuestion(table.remove(requests, index))
    end
  end

  for known in pairs(coming) do
    coming[known] = lower(known) ~= lower(name) and coming[known] or nil
  end
end)

-- what's late
local function Work()
  TP.After(2, Work)

  local now = GetTime()

  for name, ask in pairs(asked) do
    if ask.state == "asked" and now - ask.at > ANSWER then
      Send(name, "drop", ask.place)
      asked[name] = nil
      TP.Say("%s hasn't answered. You can ask again, or write a whisper.", name)
      TP.Changed()
    elseif ask.state == "yes" and now - ask.at > INVITE then
      asked[name] = nil
      TP.Changed()
    end
  end

  for index = #requests, 1, -1 do
    if now - requests[index].at > ANSWER then
      TP.UI.CloseQuestion(table.remove(requests, index))
    end
  end

  for name, one in pairs(coming) do
    if now - one.at > COMES then
      coming[name] = nil
      TP.Say("%s hasn't come into the group, so the slot is free again.", name)
    end
  end

  AskHost()

  for place, post in pairs(TP.MyPosts()) do
    if post.on and TP.RunOver(post.run) then
      TP.SwitchPost(place, false)
      TP.Say("Off the list: \"%s\" has started an hour ago. /mtp services puts it back.", post.text)
    end
  end
end

TP.OnStart(function()
  TP.After(3, Work)
end)
