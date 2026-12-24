-- The shared channel. Every copy of this addon joins the chat channel "Frostveil", and anyone else can /join it too.
-- An addon can't reach the internet, so this is how a find gets into everyone's list.
--
-- What travels in it:
--   FV1;<zone>;<type>;<x>;<y>;<height>        a live find, the share code from Code.lua. If you show the channel, it is
--                                             a line in chat that you can click.
--   FV1 have;<part>/<parts>;<zone number>=<count>.<checksum>;...   "this is what I have", after joining
--   FV1 want;<part>/<parts>;<zone number>=<count>.<checksum>;...   "send me these zones"
--   FV1 list;<zone>;<part>/<parts>;<type>;<x>;<y>;<height>;...     all finds of a zone
--   FV1 more;<zone>;<type>;<x>;<y>;<height>;...                    finds that a list just sent didn't have
--   FV1 vote;<zone>;<type>;<x>;<y>;<+ or ->;...                    "I opened these" (+) or "they aren't there" (-). Only
--                                                                  ever your own, so nobody can vote in another name.
-- The last five never show up in chat. Whoever answers first answers for everyone, the others drop theirs.
--
-- A line that somebody types, like "gift in bloodmyst isle 52.7 53.2", counts as a find as well.

local _, FF = ...

local find, format, gmatch, gsub, lower, match = string.find, string.format, string.gmatch, string.gsub, string.lower,
  string.match
local min, random = math.min, math.random

local CHANNEL, OLD_CHANNEL, TAG = "Frostveil", "FrostveilFinder", FF.TAG
local ITEM = "(%a+);([%d.]+);([%d.]+);(%-?%d*)"
local LINE, GAP = 230, 1.6              -- characters per line, seconds between lines
local JOIN_AFTER, JOIN_LATEST = 10, 30  -- seconds after login
local CALM = 4                          -- seconds without a change in your channel list before joining
local JOIN_TRIES, JOIN_AGAIN, ROOM_CHECK = 6, 300, 15
local MAX_CHANNELS = 10                 -- the game's limit
local REPAIRS, REPAIR_AFTER = 5, 10     -- how often the channel goes back into a chat window per login, seconds between
local TELL_EVERY = 1800                 -- seconds between two "have" lines, in case something got lost
local QUEUE, FAIR, FINDS = 80, 60, 20   -- lines kept waiting; lines and live finds a minute taken from one player
local ZONE_MAX = 80                     -- finds per zone, far more than there are

local urgent, queue = {}, {}            -- live finds go first
local due, wanted, extra = {}, {}, {}   -- by zone number: when to send its list, what to ask for, what a list missed
local wantAt, tellAt
local heard, senders = {}, {}
local joinIn, tries, inside, gaveUp, full = JOIN_AFTER, 0, false, false, false
local startedAt, channelList, calm = 0, nil, 0
local since, sinceCheck = GAP, 0
local names, censusAt, answeredAt = {}, nil, nil  -- who is in the channel; when that was asked and last answered
local digests = {}
local repairs, repairedAt = 0, -REPAIR_AFTER

-- per zone: how many finds, and a checksum over them. Two players with the same digest have the same list.
local function Digests()
  for id in pairs(FF.dirty) do
    local count, sum = 0, 0

    for code, saved in pairs(FF.db.spots[id] or {}) do
      if saved[2] ~= "noted" then
        count, sum = count + 1, (sum + FF.Hash(code)) % FF.PRIME
      end
    end

    digests[id] = count > 0 and count .. "." .. sum or nil
    FF.dirty[id] = nil
  end

  return digests
end

local function Count(digest)
  return tonumber(match(digest or "", "^%d+") or 0)
end

-- the channel's number and its name, or nil
function FF.InChannel()
  local index = GetChannelName(CHANNEL)

  if index and index > 0 then
    return index, CHANNEL
  end

  -- whoever opened it may have typed it in other letters
  local list = { GetChannelList() }

  for position = 2, #list do
    if type(list[position]) == "string" and lower(list[position]) == lower(CHANNEL) then
      return list[position - 1], list[position]
    end
  end

  return nil
end

-- live finds go to guild and group as well, for those who can't get into the channel
local function Send(line, live)
  local index = FF.InChannel()

  if index then
    SendChatMessage(line, "CHANNEL", nil, index)

    if not live then
      return
    end
  end

  if IsInGuild() then
    SendAddonMessage(TAG, line, "GUILD")
  end

  if GetNumRaidMembers() > 0 then
    SendAddonMessage(TAG, line, "RAID")
  elseif GetNumPartyMembers() > 0 then
    SendAddonMessage(TAG, line, "PARTY")
  end
end

-- zone and part only for lists, so that the rest of one can be dropped
local function Push(line, zone, part)
  if FF.db.share and #queue < QUEUE then
    queue[#queue + 1] = { line = line, zone = zone, part = part }
  end
end

-- a sync line would end your AFK status, so nothing of that kind is sent while you are away
local function Away()
  return UnitIsAFK("player")
end

function FF.Share(spot)
  if FF.db.share then
    urgent[#urgent + 1] = FF.Encode(spot)
  end
end

local function VoteLine(zone, votes)
  return format("%s vote;%s;%s", TAG, zone[2], votes)
end

function FF.ShareVote(spot, opened)
  if FF.db.share then
    urgent[#urgent + 1] = VoteLine(spot.zone, spot.code .. ";" .. (opened and "+" or "-"))
  end
end

-- tell everyone what you have, so the differences get sent both ways
function FF.Tell()
  tellAt = GetTime() + 2 + random() * 4
end

local function Join(items, room)
  local parts, line = {}, nil

  for _, item in ipairs(items) do
    if line and #line + #item + 1 > room then
      parts[#parts + 1] = line
      line = nil
    end

    line = line and line .. ";" .. item or item
  end

  parts[#parts + 1] = line or ""

  return parts
end

local function PushSummary(word, ids)
  local own, items = Digests(), {}

  for id in pairs(ids) do
    items[#items + 1] = id .. "=" .. (own[id] or "0.0")
  end

  local parts = Join(items, LINE - 20)

  for index, part in ipairs(parts) do
    Push(format("%s %s;%d/%d;%s", TAG, word, index, #parts, part))
  end
end

local function PushFinds(word, zone, codes)
  local saved, items = FF.db.spots[zone[1]] or {}, {}

  for code in pairs(codes) do
    if saved[code] and saved[code][2] ~= "noted" then
      items[#items + 1] = code .. ";" .. FF.Height(saved[code][1] or nil)
    end
  end

  if #items == 0 then
    return
  end

  local parts = Join(items, LINE - #zone[2] - 20)

  for index, part in ipairs(parts) do
    if word == "list" then
      Push(format("%s list;%s;%d/%d;%s", TAG, zone[2], index, #parts, part), zone[1], index)
    else
      Push(format("%s more;%s;%s", TAG, zone[2], part))
    end
  end
end

-- your votes again, for those who weren't online. An opening only matters where somebody else found nothing.
local function PushVotes()
  local me, zones = UnitName("player"), {}

  for key, name in pairs(FF.db.voted) do
    local _, missing = FF.Votes(key)

    if name == me and missing > 0 then
      local id, code = match(key, "^(%d+);(.+)$")

      id = tonumber(id)
      zones[id] = zones[id] or {}
      table.insert(zones[id], code .. ";" .. (FF.db.votes[key][me] > 0 and "+" or "-"))
    end
  end

  for id, items in pairs(zones) do
    for _, part in ipairs(Join(items, LINE - #FF.zones[id][2] - 20)) do
      Push(VoteLine(FF.zones[id], part))
    end
  end
end

-- receiving

-- nobody needs to send more than a line a second or a find every few seconds; whoever does is ignored for a while
local function Fair(sender, isFind)
  local now = GetTime()
  local seen = senders[sender]

  if not seen or now - seen.since > 60 then
    seen = { since = now, lines = 0, finds = 0 }
    senders[sender] = seen
  end

  seen.lines = seen.lines + 1
  seen.finds = seen.finds + (isFind and 1 or 0)

  return seen.lines <= FAIR and seen.finds <= FINDS
end

-- adds a find that somebody else reported; also returns whether it is news
function FF.Take(zone, kind, px, py, z, finder)
  if not zone or Count(Digests()[zone[1]]) >= ZONE_MAX then
    return nil, false
  end

  local missing = extra[zone[1]]

  if missing then
    missing.codes[FF.Fields(kind, px, py)] = nil
  end

  return FF.Put(zone, kind, px, py, z, "shared", finder, time())
end

local function TakeAll(zone, body)
  for word, px, py, z in gmatch(body, ITEM) do
    FF.Take(FF.Item(zone, word, px, py, z))
  end
end

local function Others()
  local count = 0

  for name in pairs(names) do
    count = count + (name ~= UnitName("player") and 1 or 0)
  end

  return count
end

-- how long to wait for somebody else to answer first; with many players around the answers need more room
local function Pause()
  return 1 + random() * (4 + min(Others() / 5, 20))
end

-- several lines that belong together: returns them as one once all have arrived
local function Collect(key, part, parts, body)
  local now = GetTime()
  local set = heard[key]

  part, parts = tonumber(part), tonumber(parts)

  if parts < 1 or parts > 30 or part < 1 or part > parts then
    return nil
  end

  if not set or set.parts ~= parts or now - set.at > 60 then
    set = { parts = parts, count = 0, lines = {} }
    heard[key] = set
  end

  set.at = now
  set.count = set.count + (set.lines[part] and 0 or 1)
  set.lines[part] = body

  if set.count < parts then
    return nil
  end

  heard[key] = nil

  return table.concat(set.lines, ";")
end

-- all: a complete summary, where a zone that isn't named has nothing
local function Compare(summary, all)
  if Away() then
    return
  end

  local own, theirs, now, rank = Digests(), {}, GetTime(), 0

  for id, digest in gmatch(summary, "(%d+)=([%d.]+)") do
    theirs[tonumber(id)] = digest
  end

  for id = 1, #FF.zones do
    local mine, others = Count(own[id]), Count(theirs[id])

    if (all or theirs[id]) and (own[id] or "0.0") ~= (theirs[id] or "0.0") then
      if mine > 0 and (not all or mine >= others) then
        -- one zone after the other, or a full list would come from everyone at once
        due[id] = due[id] or now + rank + Pause()
        rank = rank + 1
      elseif all and others > mine then
        wanted[id] = true
        wantAt = wantAt or now + Pause()
      end
    end
  end
end

-- Somebody else is sending the list of a zone that I have in my queue: mine isn't needed. Unless we both started at
-- the same moment, then one has to go on.
local function KeepSending(id, sender)
  for _, entry in ipairs(queue) do
    if entry.zone == id then
      return entry.part > 1 and UnitName("player") < sender
    end
  end

  return false
end

local ops = {}

function ops.have(rest, sender)
  local part, parts, body = match(rest, "^(%d+)/(%d+);(.*)$")
  local summary = part and Collect("have" .. sender, part, parts, body)

  if summary then
    Compare(summary, true)
  end
end

function ops.want(rest, sender)
  local part, parts, body = match(rest, "^(%d+)/(%d+);(.*)$")
  local summary = part and Collect("want" .. sender, part, parts, body)

  if summary then
    -- the answer goes to everybody, so there is no need to ask for the same
    for id in gmatch(summary, "(%d+)=") do
      wanted[tonumber(id)] = nil
    end

    Compare(summary, false)
  end
end

function ops.list(rest, sender)
  local name, part, parts, body = match(rest, "^([^;]+);(%d+)/(%d+);(.*)$")
  local zone = name and FF.ZoneNamed(name)

  if not zone then
    return
  end

  local id = zone[1]

  due[id], wanted[id] = nil, nil

  if not KeepSending(id, sender) then
    for index = #queue, 1, -1 do
      if queue[index].zone == id then
        table.remove(queue, index)
      end
    end
  end

  TakeAll(zone, body)

  local all = Collect("list" .. id .. sender, part, parts, body)

  if not all or Away() then
    return
  end

  local theirs, missing = {}, {}

  for word, px, py, z in gmatch(all, ITEM) do
    local known, kind, x, y = FF.Item(zone, word, px, py, z)

    if known then
      theirs[FF.Fields(kind, x, y)] = true
    end
  end

  for code, saved in pairs(FF.db.spots[id] or {}) do
    if saved[2] ~= "noted" and not theirs[code] then
      missing[code] = true
    end
  end

  if next(missing) then
    extra[id] = { at = GetTime() + Pause(), codes = missing }
  end
end

function ops.more(rest)
  local name, body = match(rest, "^([^;]+);(.*)$")
  local zone = name and FF.ZoneNamed(name)

  if zone then
    TakeAll(zone, body)
  end
end

function ops.vote(rest, sender)
  local name, body = match(rest, "^([^;]+);(.*)$")
  local zone = name and FF.ZoneNamed(name)

  for word, px, py, sign in gmatch(zone and body or "", "(%a+);([%d.]+);([%d.]+);([+-])") do
    local known, kind, x, y = FF.Item(zone, word, px, py)

    if known then
      local wx, wy = FF.World(zone, x, y)
      local spot = FF.Find(zone[1], FF.Fields(kind, x, y)) or FF.Known(zone[3], wx, wy, nil, kind)

      if spot and spot.code then
        FF.Vote(spot, sender, sign == "+")
      end
    end
  end
end

-- typed by a person: only if it clearly tells where something is, not a question or a score like "3/5 gifts"
local function ReadTyped(text)
  if (find(text, "%d%.%d") or find(text, "%d,%d+%s+%d+,%d")) and not find(text, "?", 1, true) then
    return FF.Read(text)
  end

  return nil
end

local function Receive(text, sender)
  if not FF.db.share then
    return
  end

  local me = sender == UnitName("player")
  local word, rest = match(text, "^" .. TAG .. " (%a+);(.*)$")

  if word then
    local run = ops[gsub(word, "sh+", "s")]

    if run and not me and Fair(sender) then
      run(rest, sender)
    end

    return
  end

  local zone, kind, px, py, z = FF.Decode(text)

  if not zone then
    zone, kind, px, py = ReadTyped(text)
  end

  if zone and kind and (me or Fair(sender, true)) then
    local spot, news = FF.Take(zone, kind, px, py, z, sender)

    if news then
      FF.Announce(spot, sender, me)
    end
  end
end

-- Chat: the channel has to belong to a chat window or the game doesn't deliver it, so its lines are filtered out
-- there instead. FF.db.visible shows them.

-- the game gives the name alone, with its number ("5. Frostveil"), or both, depending on the event
local function IsOurs(channelString, name)
  return lower(name or "") == lower(CHANNEL) or gsub(lower(channelString or ""), "^%d+%.%s*", "") == lower(CHANNEL)
end

function FF.Link(zone, kind, px, py)
  return format("|cffffd200|Hfrostveil:%d;%s|h[%s %.1f, %.1f]|h|r", zone[1], FF.Fields(kind, px, py), zone[2], px, py)
end

local function FilterChat(_, _, text, sender, language, channelString, ...)
  local name = select(5, ...)

  if not IsOurs(channelString, name) then
    return false
  end

  if not FF.db.visible or match(text, "^" .. TAG .. " %a+;") then
    return true
  end

  local zone, kind, px, py = FF.Decode(text)

  if zone then
    return false, format("found a %s%s|r: %s", FF.COLORS[kind], FF.WORDS[kind], FF.Link(zone, kind, px, py)), sender, language, channelString, ...
  end

  return false
end

-- who comes and goes would only fill the chat; that you joined or left is worth a line if you see the channel at all
local function FilterNotice(_, event, text, _, _, channelString, _, _, _, _, name)
  if not IsOurs(channelString, name) then
    return false
  end

  if event == "CHAT_MSG_CHANNEL_LIST" then
    return censusAt ~= nil and GetTime() - censusAt < 5  -- hidden only when the addon asked for it
  end

  return not FF.db.visible or find(text or "", "^YOU_") == nil
end

function FF.Talk(text)
  local index = FF.InChannel()

  if text == "" then
    FF.Say("type something after it: /fv say anyone in Tanaris?")
  elseif index then
    SendChatMessage(text, "CHANNEL", nil, index)

    if not FF.db.visible then
      FF.Say("sent. The channel is hidden from your chat, /fv chat shows what people answer.")
    end
  else
    FF.Say("not in the %s channel right now.", CHANNEL)
  end
end

-- joining

-- whether this character is in the channel; the game then brings it back at the next login
local function Remember(member)
  FF.db.member[UnitName("player") .. "-" .. GetRealmName()] = member or nil
end

local function WasIn()
  return FF.db.member[UnitName("player") .. "-" .. GetRealmName()]
end

-- your channels as one text, and how many there are
local function Channels()
  local list, count = { GetChannelList() }, 0

  for index, value in ipairs(list) do
    count = count + (type(value) == "string" and 1 or 0)
    list[index] = tostring(value)
  end

  return table.concat(list, ","), count
end

-- The game only delivers a channel that belongs to a chat window. So it always does, and what shouldn't be seen is left
-- to FilterChat.
local function InWindow(name)
  for window = 1, NUM_CHAT_WINDOWS do
    local list = { GetChatWindowChannels(window) }

    -- name, number of its zone, name, number of its zone, ...
    for index = 1, #list, 2 do
      if lower(tostring(list[index])) == lower(name) then
        return true
      end
    end
  end

  return false
end

-- somebody who wants it out of the way takes it out of the chat tab, and then no find arrives any more
local function KeepInWindow(name)
  if repairs == REPAIRS or GetTime() - repairedAt < REPAIR_AFTER or InWindow(name) then
    return
  end

  repairs, repairedAt = repairs + 1, GetTime()
  FF.db.visible = false
  ChatFrame_AddChannel(DEFAULT_CHAT_FRAME, name)

  if repairs == 1 then
    FF.Say("the channel %s has to stay in one of your chat tabs, or the game stops delivering finds. It is back in there, "
      .. "but hidden, so you won't see it.", CHANNEL)
  end
end

local function Enter()
  -- version 1.0 used a hidden channel of its own, which the game would rejoin at every login
  if tries == 0 and (GetChannelName(OLD_CHANNEL) or 0) > 0 then
    LeaveChannelByName(OLD_CHANNEL)
  end

  local _, name = FF.InChannel()

  if name then
    joinIn, tries, inside, gaveUp, full = nil, 0, true, false, false

    if not InWindow(name) then
      ChatFrame_AddChannel(DEFAULT_CHAT_FRAME, name)
    end

    Remember(true)
    FF.Tell()
    FF.Census(true)
    return
  end

  -- Some seconds after login the game brings your channels back by itself. Joining before that is over takes one of
  -- their numbers, and joining this one while it is on its way back breaks the sending.
  if (WasIn() or calm < CALM) and GetTime() - startedAt < JOIN_LATEST then
    joinIn = 1
    return
  end

  if select(2, Channels()) >= MAX_CHANNELS then
    if not full then
      FF.Say("you are in %d chat channels, more isn't possible. Until you leave one, finds only go to your guild and "
        .. "group. /chatlist shows your channels, /leave 7 leaves number 7.", MAX_CHANNELS)
      FF.Tell()
    end

    joinIn, tries, gaveUp, full = ROOM_CHECK, 0, true, true
    return
  end

  full = false

  if tries == JOIN_TRIES then
    -- guild and group it is; once more later, in case the server was only busy
    joinIn, tries, gaveUp = not gaveUp and JOIN_AGAIN or nil, 0, true
    FF.Tell()
    return
  end

  tries, joinIn = tries + 1, 3
  JoinChannelByName(CHANNEL, nil, DEFAULT_CHAT_FRAME:GetID())
end

function FF.SetSharing(on)
  FF.db.share = on

  if on then
    joinIn, tries, gaveUp, full = 0, 0, false, false
    return
  end

  urgent, queue, due, wanted, extra = {}, {}, {}, {}, {}
  joinIn, tellAt, wantAt, inside, names = nil, nil, nil, false, {}
  Remember(false)

  local _, name = FF.InChannel()

  if name then
    LeaveChannelByName(name)
  end
end

-- who is in the channel; the answer comes as chat lines with the names
function FF.Census(now)
  local _, name = FF.InChannel()

  if name and (now or not censusAt or GetTime() - censusAt > 60) then
    censusAt = GetTime()
    ListChannelByName(name)
  end
end

local function Counted(text)
  if not censusAt or GetTime() - censusAt > 5 then
    return
  end

  if answeredAt ~= censusAt then
    names, answeredAt = {}, censusAt
  end

  for name in gmatch(text, "[^%s,]+") do
    names[gsub(name, "^[%*@%+#]+", "")] = true
  end
end

function FF.SharingState()
  if not FF.db.share then
    return "sharing is off", false
  elseif FF.InChannel() then
    local others = Others()

    return others > 0 and format("live with %d other %s", others, others == 1 and "player" or "players")
      or "live, nobody else is here yet", true
  elseif full then
    return "all 10 chat channels taken: guild and group only", true
  elseif gaveUp then
    return "live with your guild and group only", true
  end

  return "joining the channel", false
end

local function Update(_, elapsed)
  if not FF.db.share then
    return
  end

  local now = GetTime()

  if joinIn then
    joinIn = joinIn - elapsed

    if joinIn <= 0 then
      Enter()
    end
  end

  sinceCheck = sinceCheck + elapsed

  if sinceCheck >= 1 then
    sinceCheck = 0

    -- left by hand: stay out of it until sharing is switched on again or the next login
    if inside then
      local _, name = FF.InChannel()

      if name then
        KeepInWindow(name)
      else
        inside, gaveUp = false, true
        Remember(false)
      end
    end

    if joinIn then
      local list = Channels()

      calm, channelList = list ~= "" and list == channelList and calm + 1 or 0, list
    end
  end

  if tellAt and now >= tellAt and not Away() and (inside or gaveUp) then
    tellAt = now + TELL_EVERY + random() * 600
    PushSummary("have", Digests())
    PushVotes()
  end

  if wantAt and now >= wantAt then
    wantAt = nil

    if next(wanted) then
      PushSummary("want", wanted)
      wanted = {}
    end
  end

  if #queue < 10 then
    for id, at in pairs(due) do
      if now >= at then
        due[id] = nil
        PushFinds("list", FF.zones[id], FF.db.spots[id] or {})
        break
      end
    end

    for id, missing in pairs(extra) do
      if now >= missing.at then
        extra[id] = nil
        PushFinds("more", FF.zones[id], missing.codes)
        break
      end
    end
  end

  since = since + elapsed

  if since >= GAP and (inside or gaveUp) then
    if urgent[1] then
      since = 0
      Send(table.remove(urgent, 1), true)
    elseif queue[1] and not Away() then
      since = 0
      Send(table.remove(queue, 1).line)
    end
  end
end

function FF.StartChannel()
  startedAt = GetTime()

  for id in pairs(FF.db.spots) do
    FF.dirty[id] = true
  end

  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", FilterChat)

  for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN",
    "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }) do
    ChatFrame_AddMessageEventFilter(event, FilterNotice)
  end

  -- a click on a find in chat
  local original = SetItemRef

  function SetItemRef(link, ...)
    local id, code = match(link, "^frostveil:(%d+);(.+)$")

    if not id then
      return original(link, ...)
    end

    local zone = FF.zones[tonumber(id)]
    local kind, px, py = FF.Unfields(code)
    local x, y = FF.World(zone, px, py)
    local spot = FF.Known(zone[3], x, y, nil, kind)

    if spot then
      FF.Choose(spot)
    end
  end

  local frame = CreateFrame("Frame")

  frame:RegisterEvent("CHAT_MSG_CHANNEL")
  frame:RegisterEvent("CHAT_MSG_CHANNEL_LIST")
  frame:RegisterEvent("CHAT_MSG_ADDON")
  frame:SetScript("OnEvent", function(_, event, ...)
    if event == "CHAT_MSG_ADDON" then
      local prefix, text, _, sender = ...

      if prefix == TAG then
        Receive(text, sender)
      end

      return
    end

    local text, sender, _, channelString, _, _, _, _, name = ...

    if IsOurs(channelString, name) then
      if event == "CHAT_MSG_CHANNEL_LIST" then
        Counted(text)
      else
        names[sender] = true
        Receive(text, sender)
      end
    end
  end)
  frame:SetScript("OnUpdate", Update)
end
