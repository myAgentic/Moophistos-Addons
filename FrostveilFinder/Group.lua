-- Groups for the world bosses. Whoever leads a group, or is alone, can put it on the list, and everybody with the addon sees it.
-- A click asks to join, the leader says yes or no, and the rest happens by itself: the invitation, taking it, and turning the party
-- into a raid when the sixth player comes. Only somebody who is in no other group gets an invitation.
--
-- The bosses are only there in Normal, and the server only groups players who are on the same Torment level. So before anything else
-- the addon compares the levels, and offers to switch, see Torment.lua. What you see of all this is in GroupPage.lua.
--
-- In the channel, from the one who leads:
--   FV1 group;<boss>;<players>;<room for>;<Torment level, 0 when unknown>;<1: everybody gets in>;<minutes on the list>;?
--   FV1 group;0;?                           off the list
-- Whoever has just joined the channel gets the first one in a whisper, "group;<fields>". And between a player and a leader:
--   join;<level>;<class>;<role>;<Torment level>    may I join?
--   answer;<yes, no, full, gone or torment>;<level>
--   turn;                                   from the leader: yes, and it's your turn. Are you in no group?
--   ready;                                  I'm in none, invite me
--   cancel;<grouped>                        I don't want to any more, or I'm in another group by now

local _, FF = ...
local CreateFrame = MooSize.Frame

local concat, insert, remove, sort = table.concat, table.insert, table.remove, table.sort
local floor, max, min = math.floor, math.max, math.min
local format, lower, match = string.format, string.lower, string.match

local HEARTBEAT, GAP = 180, 15          -- seconds between two lines about the same group, and after a change
local EXPIRES = 480                     -- seconds without a word after which a group is off the list
local MOST = 60                         -- groups on the list
local ANSWER = 100                      -- seconds that a leader has to answer
local INVITE = 120                      -- seconds in which you take the invitation of somebody you asked
local PENDING = 45                      -- seconds in which somebody who was invited may still come
local FREE, AT_ONCE = 10, 5             -- seconds to answer that you are in no other group, and how many get asked at a time
local CROWD = 20                        -- requests that wait at the same time
local RESTORE = 600                     -- seconds after which a /reload doesn't bring your group back
local NEWS = 60                         -- seconds between two lines in chat about new groups
local PARTY, RAID = 5, 40
local LEVEL = 75                        -- below that new groups aren't worth a line in chat

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local ROLES = { d = "damage", h = "healer", t = "tank" }

local groups = {}                       -- by the name of who leads it
local asked = {}                        -- by the name of who leads it: { at, state, place }; state is "asked", "yes" or "in"
local mine                              -- your own on the list: { place, max, open, since, saidAt, said, warned }
local requests = {}                     -- who wants to join it
local queue, invited = {}, {}           -- whom to invite next: { name, asked }, see InviteNext; by name, when somebody was invited
local convertAt, newsAt = 0, 0

local function Me()
  return UnitName("player") .. "-" .. GetRealmName()
end

local function Members()
  local raid = GetNumRaidMembers()

  return raid > 0 and raid or GetNumPartyMembers() + 1
end

local function Grouped()
  return GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0
end

local function CanInvite()
  return not Grouped() or IsPartyLeader() or IsRaidLeader() or GetNumRaidMembers() > 0 and IsRaidOfficer()
end

local function Inside(name)
  return UnitInRaid(name) or UnitInParty(name)
end

FF.Grouped = Grouped

-- reading

function FF.Groups()
  local list = {}

  for _, group in pairs(groups) do
    if not FF.db.ignored[lower(group.name)] then
      insert(list, group)
    end
  end

  -- the fullest first, those have the best chance
  sort(list, function(one, other)
    if (one.members >= one.max) ~= (other.members >= other.max) then
      return other.members >= other.max
    elseif one.members ~= other.members then
      return one.members > other.members
    end

    return one.name < other.name
  end)

  return list
end

function FF.GroupCount(place)
  local count = mine and mine.place == place and 1 or 0

  for _, group in pairs(groups) do
    count = count + (group.place == place and not FF.db.ignored[lower(group.name)] and 1 or 0)
  end

  return count
end

function FF.MyGroup()
  return mine
end

function FF.Requests()
  return requests
end

function FF.AskedFor(name)
  return asked[name] and asked[name].state
end

FF.Members = Members

-- "Dora, 80 Mage, healer"
function FF.Applicant(request)
  local class = CLASSES[request.class]
  local color = class and RAID_CLASS_COLORS[class]

  return format("%s, %d %s, %s", request.name, request.level, class and (color
    and format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, LOCALIZED_CLASS_NAMES_MALE[class] or class)
    or class) or "", ROLES[request.role] or ROLES.d)
end

-- what you say you are when you ask: changes with a click

function FF.Role()
  local role = FF.db.roles[Me()]

  if not role then
    local _, tank, healer, damage = GetLFGRoles()

    role = damage and "d" or healer and "h" or tank and "t" or "d"
  end

  return role, ROLES[role]
end

function FF.NextRole()
  FF.db.roles[Me()] = ({ d = "h", h = "t", t = "d" })[FF.Role()]
end

-- your own group

local function Remember()
  FF.db.group[Me()] = mine and { mine.place.id, mine.max, mine.open, time() - floor(GetTime() - mine.since), time() } or nil
end

local function Fields()
  return format("%d;%d;%d;%d;%d;%d", mine.place.number, Members(), mine.max, FF.Tier() or 0, mine.open and 1 or 0,
    floor((GetTime() - mine.since) / 60))
end

-- a line for the others when something has changed, and now and then so that they know it is still there
local function Advertise(now)
  local state = concat({ mine.place.number, Members(), mine.max, FF.Tier() or 0, mine.open and 1 or 0 }, ";")
  local due = mine.said ~= state and GAP or HEARTBEAT

  if now - mine.saidAt < due or FF.Away() or FF.Alone() then
    return
  end

  mine.saidAt, mine.said = now, state
  Remember()
  FF.Line(function()
    return mine and format("%s group;%s;?", FF.TAG, Fields())
  end)
end

local function Reply(name, answer)
  FF.Whisper(name, "answer;" .. answer)
end

function FF.Unlist(why)
  if not mine then
    return
  end

  mine = nil
  Remember()
  FF.Line(FF.TAG .. " group;0;?")

  for _, list in ipairs({ requests, queue }) do
    for _, player in ipairs(list) do
      Reply(player.name, "gone")
    end
  end

  requests, queue = {}, {}
  FF.ShowRequest()

  if why then
    FF.Say(why)
  end
end

local function PutOnList(place, size, open)
  mine = { place = place, max = size, open = open, since = GetTime(), saidAt = -HEARTBEAT }
  Advertise(GetTime())
  FF.Say("your group for %s is on the list, %s. Everybody with this addon sees it.", place.name,
    open and "and everybody who asks gets in" or "you get a pop-up when somebody wants to join")
end

-- asks whether to switch Torment first. why: a sentence; what: "ask Anna to join"; run(done) comes after the switch.
local function SwitchFirst(tier, why, what, run)
  local blocked, inn = FF.TierBlocked()
  local name = FF.TierName(tier)

  FF.Ask("Switch to " .. name .. " first", format("%s\n\n%s", why, blocked
    and format("|cffffb040%s|r%s As soon as it works, the addon switches you to %s and then goes on to %s.", blocked,
      inn and " Go to one, or type |cffffd200/fv tp dalaran|r." or "", name, what)
    or format("The addon can switch you to %s now, and then %s. |cffffd200/fv torment|r takes you back afterwards.", name, what)),
    blocked and "Switch when it works" or "Switch now", "Cancel", function()
      FF.AfterSwitch(tier, what, run)
    end, nil, "switch")
end

function FF.ListGroup(place, size, open)
  local tier = FF.Tier()

  if not CanInvite() then
    FF.Say("only the leader of your group, or an assistant, can put it on the list.")
  elseif FF.Alone() then
    FF.Say("you aren't in the Frostveil channel yet, so nobody would see it. Try again in a moment.")
  elseif Members() >= size then
    FF.Say("you are %d players already. Pick a bigger group first.", Members())
  elseif tier and tier > 1 then
    SwitchFirst(1, format("The world bosses are only there in |cffffd100Normal|r, and you are in |cffff5545%s|r. The server only lets "
      .. "players of the same level into your group.", FF.TierName(tier)), "put your group on the list", function(done)
        if done then
          PutOnList(place, size, open)
        else
          FF.Say("you didn't get to an inn in time, so your group isn't on the list.")
        end
      end)
  else
    PutOnList(place, size, open)
  end
end

-- another boss, more room, or whether everybody gets in: the others hear of it with the next line
function FF.ChangeGroup(place, size, open)
  if mine then
    mine.place, mine.max, mine.open = place, size, open
    Remember()

    if open then
      while requests[1] do
        FF.Accept(requests[1].name)
      end
    end
  end
end

-- takes a player off the list of requests, or off the one of those who get invited next
local function Take(list, name)
  for index, player in ipairs(list) do
    if player.name == name then
      return remove(list, index)
    end
  end

  return nil
end

-- who was invited and may still come
local function Pending(now)
  local count = 0

  for name, at in pairs(invited) do
    if now - at > PENDING or Inside(name) then
      invited[name] = nil
    else
      count = count + 1
    end
  end

  return count
end

-- A player who was let in may have joined somebody else since he asked. So when it's his turn, his addon gets asked once more, and the
-- invitation only goes out when it says that he is in no group. A party has room for five, so before the sixth it has to become a raid.
local function InviteNext()
  local now = GetTime()
  local room = (GetNumRaidMembers() > 0 and RAID or PARTY) - Members() - Pending(now)
  local waiting = 0

  for index = #queue, 1, -1 do
    local player = queue[index]

    if Inside(player.name) then
      remove(queue, index)
    elseif player.asked and now - player.asked > FREE then
      remove(queue, index)
      FF.Say("%s doesn't answer any more, so there was no invitation.", player.name)
    elseif player.asked then
      room, waiting = room - 1, waiting + 1
    end
  end

  for _, player in ipairs(queue) do
    if not player.asked and room > 0 and waiting < AT_ONCE then
      player.asked, room, waiting = now, room - 1, waiting + 1
      FF.Whisper(player.name, "turn;")
    elseif not player.asked and room <= 0 and GetNumRaidMembers() == 0 and GetNumPartyMembers() > 0 and mine and mine.max > PARTY
      and now >= convertAt then
      convertAt = now + 5
      ConvertToRaid()
    end
  end
end

function FF.Accept(name)
  local request = Take(requests, name)

  if request and CanInvite() then
    local player = { name = name }

    insert(queue, player)
    InviteNext()

    -- it isn't his turn yet
    if not player.asked then
      Reply(name, "yes")
    end
  end

  FF.ShowRequest()
end

function FF.Decline(name)
  if Take(requests, name) then
    Reply(name, "no")
  end

  FF.ShowRequest()
end

-- he is dead: the group has done its work
function FF.GroupKill(place)
  if mine and mine.place == place then
    FF.Unlist(format("%s is dead, so your group is off the list. Pick the next boss to put it back on.", place.name))
  end

  for name, group in pairs(groups) do
    if group.place == place then
      group.dead = GetTime()
    end
  end
end

-- joining somebody else's

local function SendJoin(name)
  local group = groups[name]

  if not group then
    FF.Say("%s isn't looking for players any more.", name)
    return
  end

  asked[name] = { at = GetTime(), state = "asked", place = group.place }

  local class = select(2, UnitClass("player"))
  local number = 0

  for index, token in ipairs(CLASSES) do
    number = token == class and index or number
  end

  FF.Whisper(name, format("join;%d;%d;%s;%d", UnitLevel("player"), number, FF.Role(), FF.Tier() or 0))
  FF.Say("asked %s to let you into the group for %s.", name, group.place.name)
end

function FF.Join(name)
  local group = groups[name]
  local tier = FF.Tier()

  if not group then
    FF.Say("%s isn't looking for players any more.", name)
  elseif Grouped() then
    FF.Say("you are in a group already. Leave it first, then ask %s again.", name)
  elseif asked[name] then
    FF.Say(asked[name].state == "asked" and "you have asked %s already. Wait for the answer." or "%s has let you in already.", name)
  elseif group.members >= group.max then
    FF.Say("the group of %s is full right now.", name)
  elseif tier and group.tier and tier ~= group.tier then
    local locked = FF.TierLocked(group.tier)

    if locked then
      FF.Say("the group of %s plays in %s, and you can't go there: %s", name, FF.TierName(group.tier), locked)
      return
    end

    SwitchFirst(group.tier, format("The group of %s for %s plays in |cffffd100%s|r, and you are in |cffff5545%s|r. To join it you have "
      .. "to switch your Torment, because the server only groups players of the same level.%s", name, group.place.name,
      FF.TierName(group.tier), FF.TierName(tier), group.tier == 1 and " The world bosses are only there in Normal anyway." or ""),
      format("ask %s to let you in", name), function(done)
        if not done then
          FF.Say("you didn't get to an inn in time. Ask %s again when you are there.", name)
        elseif not Grouped() then
          SendJoin(name)
        end
      end)
  else
    SendJoin(name)
  end
end

function FF.CancelJoin(name)
  if asked[name] then
    asked[name] = nil
    FF.Whisper(name, "cancel;")
    FF.Say("no longer asking %s.", name)
  end
end

-- what others say

local function Read(rest, sender)
  local number, members, most, tier, open, minutes = match(rest, "^(%d+);(%d+);(%d+);(%d+);(%d);(%d+)")

  if match(rest, "^0;") then
    FF.GroupGone(sender)
    return nil
  end

  local place = number and FF.PlaceNumbered(tonumber(number))
  local isNew = not groups[sender]

  if not place or not FF.IsBoss(place) or isNew and #FF.Groups() >= MOST then
    return nil
  end

  members, most, tier = tonumber(members), tonumber(most), tonumber(tier)
  groups[sender] = { name = sender, place = place, max = max(2, min(most, RAID)), members = max(1, min(members, RAID)),
    tier = tier > 0 and tier or nil, open = open == "1", at = GetTime(), since = GetTime() - min(tonumber(minutes), 600) * 60 }

  return isNew and groups[sender]
end

FF.said.group = function(rest, sender)
  local group = Read(rest, sender)
  local now = GetTime()

  if group and FF.db.bossnews and now - newsAt > NEWS and UnitLevel("player") >= LEVEL and not Grouped() and not FF.Looted(group.place)
  then
    newsAt = now
    FF.Say("%s is looking for players for %s, %d of %d so far. |cffffd200/fv groups|r shows the list.", sender, group.place.name,
      group.members, group.max)
  end
end

FF.private.group = Read

-- off the list, out of the channel, or offline
function FF.GroupGone(name)
  groups[name] = nil

  if asked[name] and asked[name].state == "asked" then
    asked[name] = nil
    FF.Say("%s isn't looking for players any more.", name)
  end

  Take(queue, name)

  if Take(requests, name) then
    FF.ShowRequest()
  end
end

-- a newcomer hears of your group
function FF.GreetGroup(name)
  if mine and mine.said then
    FF.Whisper(name, "group;" .. Fields())
  end
end

FF.private.join = function(rest, sender)
  local level, class, role, tier = match(rest, "^(%d+);(%d+);(%a);(%d+)")
  local own = FF.Tier()

  if not level or Inside(sender) then
    return
  elseif not mine or not CanInvite() then
    Reply(sender, "gone")
  elseif Members() + Pending(GetTime()) + #queue >= mine.max then
    Reply(sender, "full")
  elseif own and tier ~= "0" and tonumber(tier) ~= own then
    Reply(sender, "torment;" .. own)
  else
    Take(requests, sender)
    Take(queue, sender)

    if #requests >= CROWD then
      return
    end

    insert(requests, { name = sender, level = min(tonumber(level), 80), class = tonumber(class), role = role, at = GetTime() })

    if mine.open then
      FF.Accept(sender)
    else
      FF.Sound()
      FF.Say("%s wants to join your group for %s. |cffffd200/fv groups|r, or the pop-up, lets them in.",
        FF.Applicant(requests[#requests]), mine.place.name)
      FF.ShowRequest()
    end
  end
end

FF.private.cancel = function(rest, sender)
  if Take(queue, sender) then
    FF.Say(match(rest, "^grouped") and "%s is in another group by now, so there was no invitation." or "%s doesn't want to join any more.",
      sender)
  elseif Take(requests, sender) then
    FF.ShowRequest()
  end
end

-- he is in no other group, so now he gets his invitation
FF.private.ready = function(_, sender)
  local player = Take(queue, sender)

  if player and player.asked and CanInvite() and not Inside(sender) then
    invited[sender] = GetTime()
    InviteUnit(sender)
    InviteNext()
  end
end

-- the leader has said yes
local function LetIn(name, ask)
  if ask.state == "asked" then
    FF.Say("%s lets you in. The addon takes the invitation for you.", name)
  end

  ask.state, ask.at = "yes", GetTime()
end

-- it's your turn
FF.private.turn = function(_, sender)
  local ask = asked[sender]

  if ask and ask.state ~= "in" and not Grouped() then
    LetIn(sender, ask)
    FF.Whisper(sender, "ready;")
  else
    FF.Whisper(sender, "cancel;" .. (Grouped() and "grouped" or ""))
  end
end

FF.private.answer = function(rest, sender)
  local word, number = match(rest, "^(%a+);?(%d*)")
  local ask, group = asked[sender], groups[sender]

  if not ask or ask.state == "in" then
    return
  end

  if word == "yes" then
    LetIn(sender, ask)
    return
  end

  asked[sender] = nil

  if word == "no" then
    FF.Say("%s said no this time.", sender)
  elseif word == "full" then
    if group then
      group.members = group.max
    end

    FF.Say("the group of %s is full by now.", sender)
  elseif word == "gone" then
    groups[sender] = nil
    FF.Say("%s isn't looking for players any more.", sender)
  elseif word == "torment" and group and tonumber(number) then
    group.tier = tonumber(number)
    FF.Join(sender)
  end
end

-- the game's question whether you want to join: a yes, because you asked for it
local function CloseInvitation()
  for index = 1, 4 do
    local dialog = _G["StaticPopup" .. index]

    if dialog and dialog:IsShown() and dialog.which == "PARTY_INVITE" then
      dialog.inviteAccepted = 1  -- closing it would be a no otherwise
      dialog:Hide()
    end
  end
end

local closeUntil = 0
local events = {}

function events.PARTY_INVITE_REQUEST(name)
  local ask = asked[name or ""]

  if ask and GetTime() - ask.at < INVITE then
    ask.state = "in"
    AcceptGroup()
    CloseInvitation()
    closeUntil = GetTime() + 2
  end
end

-- you are in: the others needn't answer any more, and the arrow goes to the boss
local function Joined()
  for name, ask in pairs(asked) do
    if ask.state == "in" then
      local hint = FF.TravelHint(ask.place)

      FF.Say("you are in the group of %s for %s.%s", name, ask.place.name, hint
        and format(" |cffffd200/fv tp|r takes you to the nearest waystone: %s from him.", hint) or "")

      if not FF.IsChosen(ask.place) then
        FF.db.pins[ask.place.id] = true
        FF.changed = FF.changed + 1
        FF.Choose(ask.place, true)
      end
    else
      FF.Whisper(name, "cancel;grouped")
    end
  end

  asked = {}
end

function events.PARTY_MEMBERS_CHANGED()
  if Grouped() and next(asked) then
    Joined()
  end
end

events.RAID_ROSTER_UPDATE = events.PARTY_MEMBERS_CHANGED

-- once a second, see Core.lua
function FF.GroupTick()
  local now = GetTime()

  if closeUntil > now then
    CloseInvitation()
  end

  for name, group in pairs(groups) do
    if now - group.at > EXPIRES or group.dead and now - group.dead > 60 then
      groups[name] = nil
    end
  end

  for name, ask in pairs(asked) do
    if ask.state == "asked" and now - ask.at > ANSWER then
      asked[name] = nil
      FF.Say("no answer from %s.", name)
    elseif now - ask.at > INVITE then
      asked[name] = nil

      if ask.state == "yes" then
        FF.Say("%s let you in, but the invitation didn't come. Ask again.", name)
      end
    end
  end

  for index = #requests, 1, -1 do
    if now - requests[index].at > ANSWER then
      remove(requests, index)
      FF.ShowRequest()
    end
  end

  if mine and not CanInvite() then
    FF.Unlist("you no longer lead this group, so it's off the list.")
  elseif mine then
    local tier = FF.Tier()

    if tier and tier > 1 and mine.warned ~= tier then
      FF.Say("your group is on the list for %s, but you are in %s, where he isn't. |cffffd200/fv torment normal|r switches back.",
        mine.place.name, FF.TierName(tier))
    end

    mine.warned = tier or mine.warned
    Advertise(now)
  end

  InviteNext()
end

function FF.StartGroups()
  local saved = FF.db.group[Me()]
  local place = saved and FF.PlaceById(saved[1])

  -- a /reload: the others still see it
  if place and time() - saved[5] < RESTORE and time() >= saved[5] then
    mine = { place = place, max = saved[2], open = saved[3], since = GetTime() - (time() - saved[4]), saidAt = -HEARTBEAT }
    FF.Say("your group for %s is still on the list. |cffffd200/fv groups|r takes it off.", place.name)
  else
    FF.db.group[Me()] = nil
  end

  local frame = CreateFrame("Frame")

  for event in pairs(events) do
    frame:RegisterEvent(event)
  end

  frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
  end)
end
