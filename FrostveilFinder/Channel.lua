-- Sharing. Every copy of this addon joins the chat channel "Frostveil2" and says there what you find. What you missed
-- while you were away comes from one other player, in whispers between the two addons that nobody sees. An addon can't
-- reach the internet, so that is how a find gets into everyone's list.
--
-- In the channel, and as little of it as possible, because every line there makes the chat of every player work:
--   FV1;<zone>;<type>;<x>;<y>;<height>      a live find, the share code from Code.lua. If you show the channel, it is a
--                                           line in chat that you can click.
--   FV1 news;<opened>;<wrong>;<finds>;<checksum>    at most one in two minutes: what you opened, too, where nothing is,
--                                           and finds that didn't go out live
--   FV1 hi;<version>                        after joining: who can tell me what I missed?
--   FV1 boss;<news>                         a world boss died, or is back, see Bosses.lua
--   FV1 group;<fields>                      a group that looks for players, see Group.lua
--
-- In whispers (addon messages with the prefix FV2), between two players A and B:
--   A: hi;<checksum>                        now and then: is your list the same as mine? No answer means yes.
--   B: zones;<checksums>                    if not: a checksum for every zone. After a "hi" in the channel about three
--                                           players send this, and A goes on with the first.
--   A: give;<zones>                         where the two lists differ
--   B: take;<part>/<parts>;<finds>          what B has there
--   A: rest;<part>/<parts>;<finds>          what B doesn't have. Now both lists are the same.
-- Zones, places and finds are packed, see Bundle.lua. What Bosses.lua and Group.lua whisper is described there.
--
-- Versions up to 1.3.1 used the channel "Frostveil" and sent whole lists there, which made the game stutter once many
-- players had the addon. This one leaves that channel. What people type in the new one is only talk.
--
-- Sharing has no switch: whoever uses what others find shares what he finds.

local _, FF = ...

local concat, insert, remove = table.concat, table.insert, table.remove
local find, format, gmatch, gsub, lower, match, sub = string.find, string.format, string.gmatch, string.gsub, string.lower,
  string.match, string.sub
local huge, max, min, random = math.huge, math.max, math.min, math.random

local CHANNEL, TAG, PRIVATE = "Frostveil2", FF.TAG, "FV2"
local OURS = { [lower(CHANNEL)] = true }
local OLD = { frostveil = true, frostveilfinder = true }  -- the channels of earlier versions

local GAP, PRIVATE_GAP = 2, 0.5         -- seconds between two lines in the channel, and between two whispers
local NEWS_AFTER, NEWS_EVERY = 20, 120  -- seconds until news go out, and at least between two such lines
local NEWS_ROOM, WRONG_MAX = 180, 10    -- characters of news in a line; reports in it that count
local PACKET = 29                       -- finds in a whisper
local SLICE = 5                         -- finds taken in per frame; a whole list at once would make the game stutter
local OFFERS = 3                        -- players who answer somebody who has just joined
local SETTLED = 45                      -- seconds after joining until your own list is worth offering
local SOON, LATE = 25, 1200             -- seconds until comparing with somebody else: soon while there is something new,
                                        -- then twice as long every time
local PATIENCE = 20                     -- seconds without a word until the partner is given up
local BUSY = 20                         -- waiting whispers with which nobody new gets an answer
local FAIR, FINDS = 40, 20              -- lines and live finds a minute that are taken from one player
local UNHEARD, HOUR = 5, 40             -- and how many places that nobody has heard of: in one line, and in an hour
local ZONE_MAX = 80                     -- finds per zone, far more than there are

local JOIN_AFTER, JOIN_LATEST = 10, 30  -- seconds after login
local CALM = 4                          -- seconds without a change in your channel list before joining
local JOIN_TRIES, JOIN_AGAIN, ROOM_CHECK = 6, 300, 15
local MAX_CHANNELS = 10                 -- the game's limit
local REPAIRS, REPAIR_AFTER = 5, 10     -- how often the channel goes back into a chat window per login, seconds between

FF.CHANNEL = CHANNEL

local lines, packets = {}, {}           -- what waits: lines for the channel { text, live }, whispers { text, name }
local news = { opened = {}, wrong = {}, found = {} }  -- spots by place, for the next bundled line
local newsAt, lastNews = nil, -huge
local inbox, firstIn, lastIn = {}, 1, 0 -- finds that are waiting to be taken in
local offers, partner = {}, nil         -- checksums of others to compare with; who I'm comparing with right now
local askAt, askedAt, askedWho, pause = nil, -huge, nil, SOON
local greeted = false                   -- whether I said hi in the channel
local offered, served, whispered = {}, {}, {}  -- by name: when I sent checksums, finds, or anything
local lastWhispered
local senders, newer = {}, {}
local joinIn, tries, inside, gaveUp, full = JOIN_AFTER, 0, false, false, false
local startedAt, joinedAt, channelList, calm = 0, nil, nil, 0
local sinceLine, sincePacket, sinceLook, sinceCheck = 0, 0, 0, 0
local names, censusAt, answeredAt = {}, nil, nil  -- who is in the channel; when that was asked and last answered
local repairs, repairedAt = 0, -REPAIR_AFTER

-- What to do with the words after "FV1 " in the channel and at the start of a whisper: run(rest, sender). Other files add theirs.
local said, private = {}, {}

FF.said, FF.private = said, private

local function Me()
  return UnitName("player")
end

local function Ignored(name)
  return FF.db.ignored[lower(name or "")] ~= nil
end

-- a sync line would end your AFK status, so nothing goes into the channel by itself while you are away
local function Away()
  return UnitIsAFK("player")
end

FF.Away = Away

local function Others()
  local count = 0

  for _ in pairs(names) do
    count = count + 1
  end

  return count - (names[Me()] and 1 or 0)
end

-- number and name of a channel you are in. Whoever opened it may have typed it in other letters.
local function Joined(which)
  local list = { GetChannelList() }

  for position = 2, #list do
    if type(list[position]) == "string" and which[lower(list[position])] then
      return list[position - 1], list[position]
    end
  end

  return nil
end

function FF.InChannel()
  local index = GetChannelName(CHANNEL)

  if index and index > 0 then
    return index, CHANNEL
  end

  return Joined(OURS)
end

-- sending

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

local function Whisper(name, text)
  packets[#packets + 1] = { text, name }
end

-- for the bosses and their groups: ahead of the lists of finds, because somebody waits for it
function FF.Whisper(name, text)
  local place = 1

  while packets[place] and packets[place][3] do
    place = place + 1
  end

  insert(packets, place, { text, name, true })
end

-- A line for the channel. A function gives it when it goes out, for what would be out of date by then.
function FF.Line(text)
  lines[#lines + 1] = { text }
end

-- where nobody would hear it
function FF.Alone()
  return not inside
end

function FF.Share(spot)
  lines[#lines + 1] = { FF.Encode(spot), true }
end

-- something for the next bundled line. what: "opened" a spot that somebody else had found, "wrong", or "found"
function FF.Spread(what, spot)
  if spot.code and spot.source ~= "noted" then
    news[what][FF.PackPlace(spot.zone[1], spot.code)] = spot
    newsAt = newsAt or max(GetTime() + NEWS_AFTER + random() * NEWS_AFTER, lastNews + NEWS_EVERY)
  end
end

-- takes something back that hasn't gone out yet
function FF.Unspread(what, spot)
  if spot.code then
    news[what][FF.PackPlace(spot.zone[1], spot.code)] = nil
  end
end

-- While your character is drunk, every s you say in a channel becomes sh. So these two letters travel as other signs.
local function Sober(text)
  return (gsub(text, "[sS]", { s = "-", S = "=" }))
end

local function Unsober(text)
  return (gsub(text, "[-=]", { ["-"] = "s", ["="] = "S" }))
end

local function Checksum(text)
  return FF.Write(FF.Hash(text) % 4096, 2)
end

-- packed text for a line in the channel, and back; nothing when it got damaged. The game's language filter may have found a bad
-- word in there.
function FF.Seal(text)
  return Sober(text .. Checksum(text))
end

function FF.Unseal(text)
  local packed, sum = match(Unsober(match(text, "^[%w+/=-]*")), "^([%w+/]*)([%w+/][%w+/])$")

  return sum and sum == Checksum(packed) and packed or nil
end

local function SendNews()
  local parts, room = {}, NEWS_ROOM

  for index, what in ipairs({ "opened", "wrong", "found" }) do
    local list, size = {}, what == "found" and FF.FIND or FF.PLACE

    for place, spot in pairs(news[what]) do
      if room < size then
        break
      end

      news[what][place] = nil
      -- it may be listed under somebody else's coordinates by now
      spot = FF.Find(spot.zone[1], spot.code) or FF.Known(spot.m, spot.x, spot.y, spot.z, spot.kind)

      if spot and spot.code then
        local id, code = spot.zone[1], spot.code

        list[#list + 1] = what == "found" and FF.PackFind(id, code, FF.db.spots[id][code]) or FF.PackPlace(id, code)
        room = room - size

        if what == "wrong" then
          FF.Doubt(spot, Me())
        end
      end
    end

    parts[index] = concat(list)
  end

  local text = concat(parts, ";")

  lastNews = GetTime()
  newsAt = (next(news.opened) or next(news.wrong) or next(news.found)) and lastNews + NEWS_EVERY or nil
  lines[#lines + 1] = { format("%s news;%s;?", TAG, Sober(text .. ";" .. Checksum(text))) }
end

-- catching up, as described at the top

local function Sums()
  local sums = {}

  for id = 1, #FF.zones do
    sums[id] = FF.Write(FF.sums[id] or 0, 3)
  end

  return concat(sums)
end

local function SendFinds(name, word, list)
  local parts = max(1, math.ceil(#list / PACKET))

  for part = 1, parts do
    Whisper(name, format("%s;%d/%d;%s", word, part, parts, concat(list, "", (part - 1) * PACKET + 1,
      min(part * PACKET, #list))))
  end
end

local function Offer(name)
  offered[name] = GetTime()
  Whisper(name, "zones;" .. Sums())
end

-- my list changed or may do so: who else has something?
local function AskSoon()
  pause = SOON

  if greeted then
    askAt = min(askAt or huge, GetTime() + SOON * (1 + random()))
  end
end

local Compare

-- the partner has nothing more for me: what is missing there?
local function SendRest()
  local list = {}

  for id in pairs(partner.zones) do
    for code, saved in pairs(FF.db.spots[id] or {}) do
      if saved[2] ~= "noted" then
        local packed = FF.PackFind(id, code, saved)

        if (partner.has[sub(packed, 1, FF.PLACE)] or -1) < saved[5] then
          list[#list + 1] = packed
        end
      end
    end
  end

  if list[1] then
    SendFinds(partner.name, "rest", list)
  end

  Compare()
end

-- goes on with the next one who sent checksums, until none of them has anything else
function Compare()
  partner = nil

  while offers[1] do
    local offer = remove(offers, 1)
    local differ, want = {}, {}

    for id = 1, #FF.zones do
      local theirs = sub(offer.sums, id * 3 - 2, id * 3)

      if theirs ~= FF.Write(FF.sums[id] or 0, 3) then
        differ[id] = true

        if #theirs == 3 and theirs ~= "AAA" then
          want[#want + 1] = FF.Write(id, 2)
        end
      end
    end

    if next(differ) then
      partner = { name = offer.name, zones = differ, has = {}, parts = {}, left = nil, at = GetTime() }
      AskSoon()

      if want[1] then
        Whisper(offer.name, "give;" .. concat(want))
      else
        SendRest()
      end

      return
    end
  end
end

local function Queue(entry)
  lastIn = lastIn + 1
  inbox[lastIn] = entry
end

local function Learn(packed)
  local zone, kind, px, py, z, state = FF.UnpackFind(packed)

  return FF.Take(zone, kind, px, py, z, nil, state)
end

local function TakeIn()
  for _ = 1, SLICE do
    local entry = inbox[firstIn]

    if not entry then
      return
    end

    inbox[firstIn] = nil
    firstIn = firstIn + 1

    if type(entry) == "string" then
      Learn(entry)
    else
      entry()
    end
  end
end

-- part, parts and the finds of a whisper, or nothing when it is damaged
local function Finds(rest)
  local part, parts, finds = match(rest, "^(%d+)/(%d+);([%w+/]*)$")

  if finds and #finds % FF.FIND == 0 then
    return tonumber(part), tonumber(parts), finds
  end

  return nil
end

function private.hi(rest, sender)
  if rest ~= Checksum(Sums()) and #packets < BUSY then
    Offer(sender)
  end
end

function private.zones(rest, sender)
  if GetTime() - askedAt > 60 or #offers >= OFFERS * 2 or find(rest, "[^%w+/]") then
    return
  end

  offers[#offers + 1] = { name = sender, sums = rest }

  if not partner then
    Compare()
  end
end

function private.give(rest, sender)
  if not offered[sender] or find(rest, "[^%w+/]") or #rest % 2 == 1 then
    return
  end

  local list = {}

  for at = 1, #rest, 2 do
    local id = FF.Number(rest, at, 2)

    for code, saved in pairs(FF.db.spots[id] or {}) do
      if saved[2] ~= "noted" then
        list[#list + 1] = FF.PackFind(id, code, saved)
      end
    end
  end

  offered[sender], served[sender] = nil, GetTime()
  SendFinds(sender, "take", list)
end

function private.take(rest, sender)
  local part, parts, finds = Finds(rest)

  if not part or not partner or partner.name ~= sender or partner.parts[part] then
    return
  end

  partner.parts[part], partner.at = true, GetTime()
  partner.left = (partner.left or parts) - 1

  for at = 1, #finds, FF.FIND do
    local packed = sub(finds, at, at + FF.FIND - 1)

    partner.has[sub(packed, 1, FF.PLACE)] = FF.Number(packed, FF.PLACE + 1, 2) % 4
    Queue(packed)
  end

  if partner.left == 0 then
    local from = partner

    Queue(function()
      if partner == from then
        SendRest()
      end
    end)
  end
end

function private.rest(rest, sender)
  local part, parts, finds = Finds(rest)

  if not part or not (served[sender] or offered[sender]) then
    return
  end

  -- A few finds that I didn't have are news for the others as well. Many mean that I'm the one who is behind.
  local spread = parts == 1 and inside and GetTime() - joinedAt > SETTLED

  AskSoon()

  for at = 1, #finds, FF.FIND do
    local packed = sub(finds, at, at + FF.FIND - 1)

    Queue(spread and function()
      local spot, isNew = Learn(packed)

      if isNew then
        FF.Spread("found", spot)
      end
    end or packed)
  end
end

-- somebody to compare lists with
local function Somebody()
  local count, me, chosen = 0, Me(), nil

  for name in pairs(names) do
    if name ~= me and not Ignored(name) then
      count = count + 1
      chosen = random() * count < 1 and name or chosen
    end
  end

  return chosen
end

local function Ask()
  local name = Somebody()

  askAt = GetTime() + pause * (1 + random() / 2)
  pause = min(pause * 2, LATE)

  if name and not partner then
    askedAt, askedWho = GetTime(), name
    Whisper(name, "hi;" .. Checksum(Sums()))
  end
end

-- offline, or on a side that can't be whispered to
local function Gone(name)
  names[name], offered[name], served[name] = nil, nil, nil

  for index = #packets, 1, -1 do
    if packets[index][2] == name then
      remove(packets, index)
    end
  end

  if partner and partner.name == name then
    Compare()
  end

  if askedWho == name then
    askedWho, askAt = nil, GetTime() + 1  -- then somebody else
  end

  FF.GroupGone(name)
end

-- receiving

-- nobody needs to send that much; whoever does is ignored for a while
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

-- A place that nobody has heard of can be a joke. Nobody opens forty new ones in an hour, so more aren't taken from one player.
local function Believed(sender)
  local seen = senders[sender]

  if not seen.hour or GetTime() - seen.hour > 3600 then
    seen.hour, seen.unheard = GetTime(), 0
  end

  seen.unheard = seen.unheard + 1

  return seen.unheard <= HOUR
end

-- adds a find that somebody else reported; also returns whether it is news
function FF.Take(zone, kind, px, py, z, finder, state)
  if not zone or FF.Bogus(px, py)
    or (FF.counts[zone[1]] or 0) >= ZONE_MAX and not FF.Find(zone[1], FF.Fields(kind, px, py)) then
    return nil, false
  end

  return FF.Put(zone, kind, px, py, z, "shared", finder, time(), state)
end

local function Value(version)
  local major, minor, patch = match(version or "", "^(%d+)%.(%d+)%.?(%d*)$")

  return major and tonumber(major) * 1e6 + tonumber(minor) * 1e3 + (tonumber(patch) or 0) or 0
end

-- "a newer version is out", once two players have it. With EbonAPI there's a window for that, see Updates.lua.
local function Hear(version, sender)
  if not newer.told and #version < 9 and Value(version) > Value(FF.VERSION) then
    if newer.name and newer.name ~= sender then
      newer.told = true

      if not FF.Told() then
        FF.Say("version %s is out, you have %s. Get it in #addons on the Ebonhold Discord or at "
          .. "github.com/myAgentic/Moophistos-Addons", version, FF.VERSION)
      end
    end

    newer.name = sender
  end
end

-- the spot that a packed place means, on the list or not
local function SpotAt(text, at)
  local zone, kind, px, py = FF.UnpackPlace(text, at)

  if not zone then
    return nil
  end

  local x, y = FF.World(zone, px, py)

  return FF.Find(zone[1], FF.Fields(kind, px, py)) or FF.Known(zone[3], x, y, nil, kind), zone, kind, px, py
end

function said.hi(rest, sender)
  local version = match(rest, "^[%d.]*")

  Hear(version, sender)

  if not inside or #packets >= BUSY then
    return
  end

  local chosen = GetTime() - joinedAt > SETTLED and random() * Others() < OFFERS

  if chosen then
    Offer(sender)
  end

  -- older versions know neither timers nor groups
  if Value(version) >= 2e6 then
    FF.GreetGroup(sender)

    if chosen then
      FF.GreetBosses(sender)
    end
  end
end

function said.news(rest, sender)
  local opened, wrong, finds, sum = match(Unsober(rest), "^([%w+/]*);([%w+/]*);([%w+/]*);([%w+/][%w+/])")

  -- the game's language filter may have found a bad word in there
  if not sum or sum ~= Checksum(opened .. ";" .. wrong .. ";" .. finds) then
    return
  end

  local unheard = 0

  for at = 1, #opened - FF.PLACE + 1, FF.PLACE do
    local spot, zone, kind, px, py = SpotAt(opened, at)

    if spot then
      FF.Confirm(spot, sender)
      FF.Alive()
    elseif zone and unheard < UNHEARD and Believed(sender) then
      -- I missed that one. With the name of who says so, it takes somebody else to confirm it.
      unheard = unheard + 1
      FF.Take(zone, kind, px, py, nil, sender)
    end
  end

  for at = 1, min(#wrong, WRONG_MAX * FF.PLACE) - FF.PLACE + 1, FF.PLACE do
    local spot = SpotAt(wrong, at)

    if spot then
      FF.Doubt(spot, sender)
    end
  end

  for at = 1, #finds - FF.FIND + 1, FF.FIND do
    local packed = sub(finds, at, at + FF.FIND - 1)

    news.found[sub(packed, 1, FF.PLACE)] = nil  -- no need to say that again
    Queue(packed)
  end
end

local function Receive(text, sender)
  text = FF.Own(text)

  if not text then
    return
  end

  local me = sender == Me()
  local word, rest = match(text, "^" .. TAG .. " (%a+);(.*)$")

  if word then
    local run = said[gsub(word, "sh+", "s")]

    if run and not me and not Ignored(sender) and Fair(sender) then
      run(rest, sender)
    end

    return
  end

  local zone, kind, px, py, z = FF.Decode(text)

  if zone and (me or Fair(sender, true) and (FF.Find(zone[1], FF.Fields(kind, px, py)) or Believed(sender))) then
    local spot, isNew = FF.Take(zone, kind, px, py, z, sender)

    if not spot or Ignored(sender) then
      return  -- on the list like everyone's, but hidden, see FF.Wrong
    elseif isNew then
      FF.Alive()
      FF.Announce(spot, sender, me)
    elseif not me then
      FF.Confirm(spot, sender)  -- found it without knowing that it's on the list
    end
  end
end

local function ReceivePrivate(text, sender)
  local word, rest = match(text, "^(%a+);(.*)$")
  local run = word and private[word]

  if run and sender ~= Me() and not Ignored(sender)
    and (word == "take" or word == "rest" or Fair(sender)) then
    run(rest, sender)
  end
end

-- Chat: what goes on in the channel never shows in the General tab, only in a tab of its own, see Tab.lua. What the addons
-- tell each other shows nowhere.

-- the game gives the name alone, with its number ("5. Frostveil2"), or both, depending on the event
local function Is(which, channelString, name)
  return which[lower(name or "")] or which[(gsub(lower(channelString or ""), "^%d+%.%s*", ""))] or false
end

function FF.Link(zone, kind, px, py)
  return format("|cffffd200|Hfrostveil:%d;%s|h[%s %.1f, %.1f]|h|r", zone[1], FF.Fields(kind, px, py), zone[2], px, py)
end

local function FilterChat(frame, _, text, sender, language, channelString, ...)
  local name = select(5, ...)

  if not Is(OURS, channelString, name) then
    return Is(OLD, channelString, name)
  end

  local own = FF.Own(text)

  if frame == DEFAULT_CHAT_FRAME or Ignored(sender) or own and match(own, "^" .. TAG .. " %a+;") then
    return true
  end

  local zone, kind, px, py, z = FF.Decode(own or "")

  if zone then
    local x, y = FF.World(zone, px, py)
    local beside = FF.Beside({ kind = kind, m = zone[3], x = x, y = y, z = z })

    return false, format("found a %s%s|r: %s%s", FF.COLORS[kind], FF.WORDS[kind], FF.Link(zone, kind, px, py),
      beside and ", " .. beside or ""), sender, language, channelString, ...
  end

  return false
end

-- who comes and goes would only fill the chat; that you joined or left is worth a line in a window of your own
local function FilterNotice(frame, event, text, _, _, channelString, _, _, _, _, name)
  if not Is(OURS, channelString, name) then
    return Is(OLD, channelString, name)
  end

  if event == "CHAT_MSG_CHANNEL_LIST" then
    return censusAt ~= nil and GetTime() - censusAt < 5  -- hidden only when the addon asked for it
  end

  return frame == DEFAULT_CHAT_FRAME or find(text or "", "^YOU_") == nil
end

-- "No player named X is currently playing" after a whisper of the addon
local missing = "^" .. gsub(gsub(ERR_CHAT_PLAYER_NOT_FOUND_S, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"), "%%%%s", "(.+)") .. "$"

local function FilterSystem(_, _, text)
  local name = match(text or "", missing)

  if not name and lastWhispered and text == ERR_PLAYER_WRONG_FACTION and GetTime() - whispered[lastWhispered] < 2 then
    name = lastWhispered
  end

  if name and whispered[name] and GetTime() - whispered[name] < 10 then
    Gone(name)
    return true
  end

  return false
end

function FF.Talk(text)
  local index = FF.InChannel()

  if text == "" then
    FF.Say("type something after it: /fv say anyone in Tanaris?")
  elseif index then
    SendChatMessage(text, "CHANNEL", nil, index)

    if not FF.db.tab then
      FF.Say("sent. |cffffd200/fv chat|r opens the tab where you see what people answer.")
    end
  else
    FF.Say("not in the %s channel right now.", CHANNEL)
  end
end

-- joining

-- which channel of ours this character is in; the game then brings it back at the next login
local function Remember(name)
  FF.db.member[Me() .. "-" .. GetRealmName()] = name
end

local function WasIn()
  return FF.db.member[Me() .. "-" .. GetRealmName()]
end

-- your channels as one text, and how many there are
local function Channels()
  local list, count = { GetChannelList() }, 0

  for index, value in ipairs(list) do
    count = count + (type(value) == "string" and 1 or 0)
    list[index] = tostring(value)
  end

  return concat(list, ","), count
end

-- somebody who closes the tab takes the channel out of the last window that had it, and then no find arrives any more
local function KeepInWindow(name)
  if repairs == REPAIRS or GetTime() - repairedAt < REPAIR_AFTER or FF.InWindow(name) then
    return
  end

  repairs, repairedAt = repairs + 1, GetTime()
  FF.db.tab = false
  FF.PlaceChannel(name)

  if repairs == 1 then
    FF.Say("live finds no longer show in your chat, but they still arrive. |cffffd200/fv chat|r opens the tab for them again.")
  end
end

local function TellTab(tab)
  FF.Say("live finds show in the chat tab %s. |cffffd200/fv chat|r closes it.", tab)
end

function FF.ShowTab(on)
  local _, name = FF.InChannel()

  FF.db.tab = on

  if not name then
    FF.Say(on and "the chat tab opens as soon as you are in the channel." or "no chat tab for live finds.")
  elseif on then
    local tab = FF.PlaceChannel(name)

    if tab then
      TellTab(tab)
    else
      FF.db.tab = false
      FF.Say("all your chat windows are in use. Close one, then type |cffffd200/fv chat|r again.")
    end
  else
    FF.CloseTab(name)
    FF.Say("live finds no longer show in your chat, but they still arrive. |cffffd200/fv chat|r opens the tab for them again.")
  end
end

-- returns whether there was one
local function LeaveOld()
  local _, name = Joined(OLD)

  if name then
    FF.AdoptTab(name)
    LeaveChannelByName(name)
  end

  return name ~= nil
end

local function SayHi()
  greeted, askedAt, askAt = true, GetTime(), nil
  AskSoon()
  -- A version that only a few try out names the public one in its .toc. Otherwise everybody who has that would hear of a new one, and find nothing.
  lines[#lines + 1] = { format("%s hi;%s;?", TAG, GetAddOnMetadata("FrostveilFinder", "X-Public") or FF.VERSION) }
end

local function Enter()
  local _, name = FF.InChannel()

  if name then
    joinIn, tries, inside, joinedAt, gaveUp, full = nil, 0, true, GetTime(), false, false
    askAt, greeted = GetTime() + 2 + random() * 4, false
    Remember(CHANNEL)
    FF.Census(true)

    -- last, because other addons for the chat may have changed what this calls
    local tab, isNew = FF.PlaceChannel(name)

    if isNew then
      TellTab(tab)
    end

    return
  end

  if LeaveOld() then
    Remember(nil)
    joinIn, calm = 1, 0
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
      askAt, greeted = GetTime() + 2, false
    end

    joinIn, tries, gaveUp, full = ROOM_CHECK, 0, true, true
    return
  end

  full = false

  if tries == JOIN_TRIES then
    -- guild and group it is; once more later, in case the server was only busy
    askAt, greeted = GetTime() + 2, false
    joinIn, tries, gaveUp = not gaveUp and JOIN_AGAIN or nil, 0, true
    return
  end

  tries, joinIn = tries + 1, 3
  JoinChannelByName(CHANNEL, nil, DEFAULT_CHAT_FRAME:GetID())
end

-- who is in the channel; the answer comes as chat lines with the names
function FF.Census(now)
  local _, name = FF.InChannel()

  if name and (now or not censusAt or GetTime() - censusAt > 600) then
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
  if FF.InChannel() then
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

-- once a second
local function Look()
  if inside then
    local _, name = FF.InChannel()

    if name then
      KeepInWindow(name)
      LeaveOld()  -- in case the game was late bringing it back
    else
      -- left by hand
      inside, gaveUp, joinIn, names = false, true, JOIN_AGAIN, {}
      Remember(nil)
      FF.Say("you left the channel %s. Without it you don't get what others find, and they don't get what you find, so the "
        .. "addon goes back in after %d minutes.", CHANNEL, JOIN_AGAIN / 60)
    end
  end

  if joinIn then
    local list = Channels()

    calm, channelList = list ~= "" and list == channelList and calm + 1 or 0, list
  end
end

local function Work()
  local now = GetTime()

  if partner and now - partner.at > PATIENCE then
    Compare()
  end

  if askAt and now >= askAt and (inside or gaveUp) then
    if greeted then
      Ask()
    elseif not Away() then
      SayHi()
    end
  end

  if newsAt and now >= newsAt and (inside or gaveUp) and not Away() then
    SendNews()
  end

  if lines[1] and sinceLine >= GAP and (inside or gaveUp) then
    local line = remove(lines, 1)
    local text = type(line[1]) == "function" and line[1]() or line[1]

    if type(text) == "string" then
      sinceLine = 0
      Send(text, line[2])
    end
  end

  if packets[1] and sincePacket >= PRIVATE_GAP then
    local packet = remove(packets, 1)

    sincePacket, lastWhispered, whispered[packet[2]] = 0, packet[2], now
    SendAddonMessage(PRIVATE, packet[1], "WHISPER", packet[2])
  end
end

local function Update(_, elapsed)
  if inbox[firstIn] then
    TakeIn()
  end

  sinceLine, sincePacket = sinceLine + elapsed, sincePacket + elapsed
  sinceLook, sinceCheck = sinceLook + elapsed, sinceCheck + elapsed

  if joinIn then
    joinIn = joinIn - elapsed

    if joinIn <= 0 then
      Enter()
    end
  end

  if sinceCheck >= 1 then
    sinceCheck = 0
    Look()
  end

  if sinceLook >= 0.2 then
    sinceLook = 0
    Work()
  end
end

function FF.StartChannel()
  startedAt = GetTime()
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", FilterChat)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", FilterSystem)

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

  local events = {}

  function events.CHAT_MSG_ADDON(prefix, text, kind, sender)
    if prefix == TAG then
      Receive(text, sender)
    elseif prefix == PRIVATE and kind == "WHISPER" then
      ReceivePrivate(text, sender)
    end
  end

  function events.CHAT_MSG_CHANNEL(text, sender, _, channelString, _, _, _, _, name)
    if Is(OURS, channelString, name) then
      names[sender] = true
      Receive(text, sender)
    end
  end

  function events.CHAT_MSG_CHANNEL_LIST(text, _, _, channelString, _, _, _, _, name)
    if Is(OURS, channelString, name) then
      Counted(text)
    end
  end

  function events.CHAT_MSG_CHANNEL_JOIN(_, who, _, channelString, _, _, _, _, name)
    if Is(OURS, channelString, name) then
      names[who] = true
    end
  end

  function events.CHAT_MSG_CHANNEL_LEAVE(_, who, _, channelString, _, _, _, _, name)
    if Is(OURS, channelString, name) then
      names[who] = nil
      FF.GroupGone(who)
    end
  end

  local frame = CreateFrame("Frame")

  for event in pairs(events) do
    frame:RegisterEvent(event)
  end

  frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
  end)
  frame:SetScript("OnUpdate", Update)
end
