-- Moo Chat: whispers in a window of their own, one talk per player, with everything that was said before. Guild, party, raid and the world chat can be in there, too.
-- This file knows and remembers the talks, PageChat.lua shows them.
--
-- Whispers are kept for 30 days on this computer, for each of your characters. What groups say is only kept until you log out.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub

local PEOPLE, LINES = 60, 150           -- so many talks, and so many lines of each
local OLD = 30 * 86400                  -- and for how long
local LONG = 250                        -- letters that fit into one message
local ANSWER = 12                       -- seconds in which "is not online" belongs to your last whisper

local Chat = {}

BN.Chat = Chat

-- the ones that aren't about a single player: key -> { title, how to send there, its events, option }
local GROUPS = {
  { "#guild", "Guild", "GUILD", { "CHAT_MSG_GUILD" } },
  { "#officer", "Officers", "OFFICER", { "CHAT_MSG_OFFICER" } },
  { "#party", "Party", "PARTY", { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" } },
  { "#raid", "Raid", "RAID", { "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING" } },
  { "#world", "World", "CHANNEL", {} },
}

local group = {}                        -- key -> its line in GROUPS

for _, one in ipairs(GROUPS) do
  group[one[1]] = one
end

local rooms = {}                        -- key -> its talk, for groups: { key, title, lines, unread, at }
local wrote = {}                        -- name in small letters -> when you've whispered there last
local tolds = {}                        -- run(key, line): who wants to know about every new line
local classes = {}                      -- name -> class
local away = {}                         -- name -> "AFK" or "DND"
local filtering = false                 -- this addon asks the filters itself right now

-- The talks that are saved: BN.me.chat[name] = { at, class, "time|who|text", ... }, who: 1 = you, 0 = the other one, 2 = the game

local function Store()
  return BN.Under(BN.me, "chat")
end

local function Talk(name)
  local talk = Store()[name]

  if type(talk) ~= "table" then
    talk = { at = 0, lines = {} }
    Store()[name] = talk
  end

  talk.lines = type(talk.lines) == "table" and talk.lines or {}

  return talk
end

local function Room(key)
  rooms[key] = rooms[key] or { key = key, title = group[key][2], lines = {}, unread = 0, at = 0 }

  return rooms[key]
end

-- a name like the game writes it
function Chat.Name(text)
  local name = match(strtrim(text or ""), "^([^%s%d%p]+)$")

  return name and sub(name, 1, 1):upper() .. lower(sub(name, 2)) or nil
end

function Chat.IsGroup(key)
  return group[key] ~= nil
end

function Chat.Title(key)
  return group[key] and group[key][2] or key
end

function Chat.Class(name)
  return classes[name] or type(Store()[name]) == "table" and Store()[name].class or nil
end

function Chat.Away(name)
  return away[name]
end

-- The lines of a talk, the oldest one first: { { at, who = "me", "them" or "game", name, text, class }, ... }
function Chat.Lines(key)
  local list = {}

  if group[key] then
    return rooms[key] and rooms[key].lines or list
  end

  local talk = Store()[key]

  for index, line in ipairs(type(talk) == "table" and talk.lines or {}) do
    local at, who, text = match(line, "^(%d+)|(%d)|(.*)$")

    if at then
      list[#list + 1] = { at = tonumber(at), who = who == "1" and "me" or who == "0" and "them" or "game", name = who == "1" and BN.name or key, text = text, class = who == "1" and
        BN.class or Chat.Class(key) }
    end
  end

  return list
end

-- does a group chat belong into the list right now?
local function Here(key)
  if key == "#guild" or key == "#officer" then
    return IsInGuild() and (key == "#guild" or (rooms[key] and rooms[key].lines[1]) ~= nil)
  elseif key == "#party" then
    return (GetNumPartyMembers() or 0) > 0
  elseif key == "#raid" then
    return (GetNumRaidMembers() or 0) > 0
  end

  return Chat.World() ~= nil
end

-- the number and the name of the world chat that you're in, or nil
function Chat.World()
  local list = { GetChannelList() }

  for index = 1, #list - 1 do
    if type(list[index]) == "number" and type(list[index + 1]) == "string" and match(lower(list[index + 1]), "^world%-?%a?%a?$") then
      return list[index], list[index + 1]
    end
  end
end

-- All talks for the list: players with something new first, then the groups, then the other players, and the last one that wrote on top. words: only the ones that have them in the
-- name or in what was said.
-- { { key, title, class, unread, at, last = the last line, group }, ... }
function Chat.List(words)
  local list, people, groups = {}, {}, {}

  words = lower(words or "")

  for _, one in ipairs(BN.opt.chatgroups and GROUPS or {}) do
    if Here(one[1]) then
      local room = Room(one[1])
      local last = room.lines[#room.lines]
      local has = words == "" or find(lower(one[2]), words, 1, true) ~= nil

      for index = #room.lines, 1, -1 do
        if has then
          break
        end

        has = find(lower(room.lines[index].text), words, 1, true) ~= nil
      end

      -- the world chat always has something new
      groups[#groups + 1] = has and { key = one[1], title = one[2], unread = one[1] == "#world" and 0 or room.unread, at = room.at, last = last and last.name .. ": " .. last.text or "",
        group = true } or nil
    end
  end

  for name, talk in pairs(Store()) do
    if type(talk) == "table" and type(talk.lines) == "table" and (talk.lines[1] or talk.open) then
      local has = words == "" or find(lower(name), words, 1, true) ~= nil

      for index = #talk.lines, 1, -1 do
        if has then
          break
        end

        has = find(lower(match(talk.lines[index], "^%d+|%d|(.*)$") or ""), words, 1, true) ~= nil
      end

      if has then
        people[#people + 1] = { key = name, title = name, class = Chat.Class(name), unread = talk.unread or 0, at = talk.at or 0, last = match(talk.lines[#talk.lines] or "", "^%d+|%d|(.*)$") or "" }
      end
    end
  end

  table.sort(people, function(a, b)
    if (a.unread > 0) ~= (b.unread > 0) then
      return a.unread > 0
    elseif a.at ~= b.at then
      return a.at > b.at
    end

    return a.key < b.key
  end)

  for _, one in ipairs(people) do
    list[#list + 1] = one.unread > 0 and one or nil
  end

  for _, one in ipairs(groups) do
    list[#list + 1] = one
  end

  for _, one in ipairs(people) do
    list[#list + 1] = one.unread == 0 and one or nil
  end

  return list
end

-- how many lines of players you haven't seen yet
function Chat.Unread()
  local count = 0

  for _, talk in pairs(BN.me and Store() or {}) do
    count = count + (type(talk) == "table" and tonumber(talk.unread) or 0)
  end

  return count
end

function Chat.Seen(key)
  if group[key] then
    Room(key).unread = 0
  elseif type(Store()[key]) == "table" then
    Store()[key].unread = nil
  end
end

-- a talk with somebody that you haven't talked to yet, or one that you want to see again
function Chat.Begin(name)
  Talk(name).open = true

  if Talk(name).at == 0 then
    Talk(name).at = time()
  end
end

function Chat.Forget(key)
  if group[key] then
    rooms[key] = nil
  else
    Store()[key] = nil
  end

  BN.Changed()
end

function Chat.OnLine(run)
  tolds[#tolds + 1] = run
end

local function Tell(key, line)
  for _, run in ipairs(tolds) do
    BN.Safe(run, key, line)
  end

  BN.Changed()
end

-- the oldest talks go, and the ones that are too old
local function Tidy()
  local names = {}

  for name, talk in pairs(Store()) do
    if type(talk) ~= "table" or type(talk.lines) ~= "table" or time() - (tonumber(talk.at) or 0) > OLD then
      Store()[name] = nil
    else
      names[#names + 1] = { name, talk.at }
    end
  end

  table.sort(names, function(a, b) return a[2] > b[2] end)

  for index = PEOPLE + 1, #names do
    Store()[names[index][1]] = nil
  end
end

-- a new line of a talk with a player. who: "1" = you, "0" = the other one, "2" = the game
local function Write(name, who, text, class)
  local talk = Talk(name)

  classes[name] = class or classes[name]
  talk.class = classes[name] or talk.class
  talk.at, talk.open = time(), true
  talk.lines[#talk.lines + 1] = format("%d|%s|%s", time(), who, text)

  while #talk.lines > LINES do
    table.remove(talk.lines, 1)
  end

  -- whoever answers has read it
  if who == "0" then
    talk.unread = (talk.unread or 0) + 1
  elseif who == "1" then
    talk.unread = nil
  end

  Tell(name, { at = time(), who = who == "1" and "me" or who == "0" and "them" or "game", name = who == "1" and BN.name or name, text = text, class = who == "1" and BN.class or talk.class })
end

local function WriteGroup(key, name, text, class)
  local room = Room(key)
  local line = { at = time(), who = name == BN.name and "me" or "them", name = name, text = text, class = class }

  classes[name] = class or classes[name]
  line.class = classes[name]
  room.lines[#room.lines + 1], room.at = line, time()

  while #room.lines > LINES do
    table.remove(room.lines, 1)
  end

  room.unread = room.unread + (line.who == "them" and 1 or 0)
  Tell(key, line)
end

-- Sending

-- cuts a text that's too long at a space, but never inside of a link
local function Cut(text)
  local list = {}

  while #text > LONG do
    local at = LONG

    for index = LONG, 100, -1 do
      if sub(text, index, index) == " " and not find(sub(text, 1, index), "|c[^|]*|H[^|]*$") and select(2, gsub(sub(text, 1, index), "|H", "")) == floor(select(2, gsub(sub(text, 1, index), "|h",
        "")) / 2) then
        at = index
        break
      end
    end

    list[#list + 1] = strtrim(sub(text, 1, at))
    text = strtrim(sub(text, at + 1))
  end

  if text ~= "" then
    list[#list + 1] = text
  end

  return list
end

-- key: the name of a player or of a group chat. Returns false and why when it can't.
function Chat.Send(key, text)
  -- gsub says how often as well, and strtrim would take that number for the letters that it cuts off: "I pay 2000" became "I pay 2"
  text = strtrim((gsub(text or "", "\n", " ")))

  if text == "" then
    return false
  end

  local one, number = group[key], nil

  if key == "#world" then
    number = Chat.World()

    if not number then
      return false, "You aren't in the world chat."
    end
  end

  for _, part in ipairs(Cut(text)) do
    if one then
      SendChatMessage(part, one[3], nil, number)
    else
      wrote[lower(key)] = GetTime()
      SendChatMessage(part, "WHISPER", nil, key)
    end
  end

  return true
end

-- Listening

local function ClassOf(guid)
  if type(guid) == "string" and guid ~= "" and guid ~= "0x0000000000000000" and GetPlayerInfoByGUID then
    local _, class = GetPlayerInfoByGUID(guid)

    return class
  end
end

-- Does something else hide this line, a filter against gold sellers for example? Then it isn't shown here, either.
local function Hidden(event, ...)
  local filters = ChatFrame_GetMessageEventFilters and ChatFrame_GetMessageEventFilters(event)

  if type(filters) ~= "table" then
    return false
  end

  local gone = false

  filtering = true

  for _, filter in ipairs(filters) do
    local ok, hide = pcall(filter, DEFAULT_CHAT_FRAME, event, ...)

    gone = gone or ok and hide and true or false
  end

  filtering = false

  return gone
end

BN.On("CHAT_MSG_WHISPER", function(text, name, ...)
  if BN.opt.chat and name and name ~= "" and not Hidden("CHAT_MSG_WHISPER", text, name, ...) then
    local flag = select(4, ...)

    away[name] = nil
    Write(name, "0", (flag == "GM" and "|cff56a3ff<GM>|r " or "") .. text, ClassOf(select(10, ...)))
  end
end)
BN.On("CHAT_MSG_WHISPER_INFORM", function(text, name, ...)
  if BN.opt.chat and name and name ~= "" and not Hidden("CHAT_MSG_WHISPER_INFORM", text, name, ...) then
    wrote[lower(name)] = GetTime()
    Write(name, "1", text, ClassOf(select(10, ...)))
  end
end)

for _, one in ipairs({ { "CHAT_MSG_AFK", "AFK", "is away" }, { "CHAT_MSG_DND", "DND", "doesn't want to be disturbed" } }) do
  BN.On(one[1], function(text, name)
    -- the game says it again after each whisper, once is enough
    if BN.opt.chat and name and type(Store()[name]) == "table" and away[name] ~= one[2] then
      away[name] = one[2]
      Write(name, "2", format("%s %s%s", name, one[3], text and text ~= "" and ": " .. text or ""))
    end
  end)
end

BN.On("CHAT_MSG_SYSTEM", function(text)
  local name = BN.opt.chat and BN.Channel.NotThere(text)

  if name and GetTime() - (wrote[lower(name)] or -99) < ANSWER then
    for known in pairs(Store()) do
      if lower(known) == lower(name) then
        Write(known, "2", known .. " isn't online.")
        return
      end
    end
  end
end)

for _, one in ipairs(GROUPS) do
  for _, event in ipairs(one[4]) do
    BN.On(event, function(text, name, ...)
      if BN.opt.chat and BN.opt.chatgroups and name and name ~= "" and not Hidden(event, text, name, ...) then
        WriteGroup(one[1], name, text, ClassOf(select(10, ...)))
      end
    end)
  end
end

BN.On("CHAT_MSG_CHANNEL", function(...)
  local text, name, _, _, _, _, _, _, channel, _, _, guid = ...

  if BN.opt.chat and BN.opt.chatgroups and type(channel) == "string" and match(lower(channel), "^world%-?%a?%a?$") and name and name ~= "" and text and not Hidden(
    "CHAT_MSG_CHANNEL", ...) then
    WriteGroup("#world", name, text, ClassOf(guid))
  end
end)

-- The normal chat can do without whispers, but only while this one shows them. In a fight for example it doesn't, and nobody should miss one.
local function Filter()
  return not filtering and BN.opt.chat and BN.opt.chatown and Chat.Shows() and true or false
end

BN.Start(function()
  Tidy()
  BN.Every(3600, Tidy)

  for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_AFK", "CHAT_MSG_DND" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end
end)
