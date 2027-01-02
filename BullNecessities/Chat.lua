-- Moo Chat: whispers in a window of their own, one talk per player, with everything that was said before. What's said around you, guild, party, raid, the world chat and all other channels
-- can be in there, too, and "Game" has whatever else the game's own chat window says: loot, experience, messages of the server and of other addons. "Main" has all of it in one, the world
-- chat, too, and only the other channels have nothing but their own tabs. So it can take the place of the game's chat.
-- This file knows and remembers the talks, PageChat.lua shows them.
--
-- Whispers are kept for 30 days on this computer, for each of your characters. What groups say is only kept until you log out. A talk can be with all characters of a player instead of one, and
-- then all of yours have it, see People.lua.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub

local PEOPLE, LINES = 60, 150           -- so many talks, and so many lines of each
local MOST = 400                        -- the same for "Main", where a lively world chat shouldn't push everything else out
local OLD = 30 * 86400                  -- and for how long
local LONG = 240                        -- letters that fit into one message. The game takes 255, but Ebonhold's world chat only let 244 through.
local ATONCE, PAUSE = 4, 1.2             -- so many messages go out at once, and the seconds between the others
local ANSWER = 12                       -- seconds in which "is not online" belongs to your last whisper

local Chat = {}

BN.Chat = Chat

-- the ones that aren't about a single player: { key, title, how to send there, its events, quiet = there's always something new }
local GROUPS = {
  { "#herd", "The Herd", "CHANNEL", {} },            -- right after Main: here players help each other with this addon (Moophisto's wish)
  { "#say", "Nearby", "SAY", { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE" }, quiet = true },
  { "#guild", "Guild", "GUILD", { "CHAT_MSG_GUILD" } },
  { "#officer", "Officers", "OFFICER", { "CHAT_MSG_OFFICER" } },
  { "#party", "Party", "PARTY", { "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER" } },
  { "#raid", "Raid", "RAID", { "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING" } },
  { "#battle", "Battleground", "BATTLEGROUND", { "CHAT_MSG_BATTLEGROUND", "CHAT_MSG_BATTLEGROUND_LEADER" } },
  { "#world", "World", "CHANNEL", {}, quiet = true },
}
-- these two only show, nobody can write there
local MAIN = { "#main", "Main", nil, {}, quiet = true }
local GAME = { "#game", "Game", nil, {}, quiet = true }
local ABOUT = { ["#main"] = "All in one: whispers, what's said around you, your guild, your group and the world chat. Trade and other channels only have their own tabs, and so does what the game says, as long as you want that.",
  ["#say"] = "What's said, yelled and done around you.", ["#guild"] = "Your guild.", ["#officer"] = "The officers of your guild.", ["#party"] = "Your party.", ["#raid"] = "Your raid.",
  ["#battle"] = "Everybody on your side of the battleground.", ["#world"] = "The world chat of the server.",
  ["#herd"] = "Ask about this addon here, and help others with it. Everybody in here has Bull Necessities by Moophisto, so links to its windows, builds and places work for all of them. The tab flashes until you've read what's new.", ["#game"] =
  "What the game says: loot, experience, messages of the server and of addons, Moophisto's too. A tick under Choices brings that into Main as well." }
local KIND = { CHAT_MSG_YELL = "yell", CHAT_MSG_EMOTE = "emote", CHAT_MSG_TEXT_EMOTE = "sentence" }
-- what has a talk of its own doesn't show up in "Game" as well
local ELSEWHERE = { "SAY", "YELL", "EMOTE", "TEXT_EMOTE", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "WHISPER",
  "WHISPER_INFORM", "AFK", "DND" }

local group = { ["#main"] = MAIN, ["#game"] = GAME }    -- key -> its line in GROUPS, or one like that for a channel

for _, one in ipairs(GROUPS) do
  group[one[1]] = one
end

local rooms = {}                        -- key -> its talk, for groups: { key, title, lines, unread, at }
local wrote = {}                        -- name in small letters -> when you've whispered there last
local tolds = {}                        -- run(key, line): who wants to know about every new line
local classes = {}                      -- name -> class
local away = {}                         -- name -> "AFK" or "DND"
local filtering = false                 -- this addon asks the filters itself right now
local spoken = {}                       -- key of a channel -> somebody has said something in it that one may see
local askedAt = -9999                   -- when you've typed the last command
local REPLY = 4                         -- so many seconds the game has for the answer

-- The talks that are saved: BN.me.chat[name] = { at, class, "time|who|text", ... }, who: 1 = you, 0 = the other one, 2 = the game, and 0@Zug = another character of the same player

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
  return key ~= nil and sub(key, 1, 1) == "#"
end


function Chat.Title(key)
  return group[key] and group[key][2] or key
end

-- what a tab is for
function Chat.About(key)
  return ABOUT[key] or nil
end

-- is it a channel, whose name is the game's and stays as it is?
function Chat.IsChannel(key)
  return group[key] ~= nil and group[key][3] == "CHANNEL" and key ~= "#world" and key ~= "#herd"
end

-- You've just asked for something with a command, so the answer comes to where you are, also when the lines of the game stay in their own tab
function Chat.Asks()
  askedAt = GetTime()
end

-- does "Main" have what's said there?
function Chat.InMain(key)
  if key == "#world" then
    return BN.opt.chatworld and true or false
  elseif key == "#game" then
    return BN.opt.chatgame or GetTime() - askedAt < REPLY
  end

  return not Chat.IsGroup(key) or key == "#herd" or group[key] ~= nil and group[key][3] ~= "CHANNEL" and key ~= "#main"
end

-- The ticks for that. Without it, what "Main" already has from there goes, too, but not what you've said there yourself.
local function Only(key, on)
  if on or not rooms["#main"] then
    return
  end

  local kept = {}

  for _, line in ipairs(rooms["#main"].lines) do
    if line.from ~= key or line.who == "me" or line.social then
      kept[#kept + 1] = line
    end
  end

  rooms["#main"].lines = kept
end

function Chat.WorldInMain(on)
  BN.opt.chatworld = on and true or false
  Only("#world", on)
end

-- Loot, experience, lines of the server and of addons, those of Moophisto's, too: out of the way, in a tab of their own (Moophisto's wish)
function Chat.GameInMain(on)
  BN.opt.chatgame = on and true or false
  Only("#game", on)
end

-- the game's own name for that kind of chat, which has its color
function Chat.Kind(key)
  local one = group[key]

  if not one then
    return "WHISPER"
  elseif one[3] == "CHANNEL" then
    return "CHANNEL" .. (key == "#world" and Chat.World() or key == "#herd" and BN.HerdChat.Number() or Chat.IsChannel(key) and Chat.Number(key) or 1)
  end

  return one[3] or "SYSTEM"
end

function Chat.Class(name)
  return classes[name] or type(Store()[name]) == "table" and Store()[name].class or nil
end

function Chat.Away(name)
  return away[name]
end

-- What the server says about a player with everything that he says: the mark of his prestige, "PR07", for which Ebonhold has a picture, and in front of his words the Torment that he's on. Both belong to his
-- name and not to what he has said.
local ranks = {}                        -- name -> that mark
local levels = {}                       -- name -> the Torment that he was on when he has said something the last time

-- his words without the Torment in front of them, and its number, or nil
local function Bare(text)
  local roman, rest = match(text, "^|c%x%x%x%x%x%x%x%x%[Torment ([IVXLC]+)%]|r%s*(.*)$")

  if not roman then
    roman, rest = match(text, "^%[Torment ([IVXLC]+)%]%s*(.*)$")
  end

  local torment = roman and MooLadder.FromRoman(roman)

  return torment and rest or text, torment or nil
end

-- flag: what the game says about him with a line. While he's away it says that instead.
local function Standing(name, flag, text)
  local _, torment = Bare(text or "")

  levels[name] = torment or levels[name]
  BN.Meet.Back(name)

  if type(flag) == "string" and (flag == "" or find(flag, "^PR")) then
    ranks[name] = find(flag, "^PR%a*%d%d$") and flag or nil

    if type(Store()[name]) == "table" then
      Store()[name].rank = ranks[name]
    end
  end
end

-- the Torment that he was on when he has spoken the last time, or nil
function Chat.Torment(name)
  return levels[name]
end

-- the picture of his prestige, with a space behind it, or "". link: the mouse on it says which rank that is, see NameTip.lua.
function Chat.Rank(name, link)
  local mark = ranks[name] or type(Store()[name]) == "table" and Store()[name].rank
  local picture = mark and _G["CHAT_FLAG_" .. mark]

  if type(picture) ~= "string" then
    return ""
  end

  return link and gsub(picture, "^(|T.-|t)", "|Hbnrank:" .. tonumber(match(mark, "%d+$")) .. ":" .. name .. "|h%1|h") or picture
end


-- The lines of a talk, the oldest one first: { { at, who = "me", "them" or "game", name, text, class }, ... }
function Chat.Lines(key)
  local list = {}

  if group[key] then
    return rooms[key] and rooms[key].lines or list
  end

  local talk = Store()[key]

  for index, line in ipairs(type(talk) == "table" and talk.lines or {}) do
    local at, who, from, text = match(line, "^(%d+)|(%d)@?([^|]*)|(.*)$")

    if at then
      local words, torment = Bare(text)

      from = from ~= "" and from or key
      list[#list + 1] = { at = tonumber(at), who = who == "1" and "me" or who == "0" and "them" or "game", name = who == "1" and BN.name or from, text = words, torment = torment, class = who == "1" and
        BN.class or Chat.Class(from) }
    end
  end

  -- what goes out as soon as he's online (Later.lua) stands below everything else
  local how = BN.Later.How(key)

  for _, one in ipairs(BN.Later.For(key)) do
    list[#list + 1] = { at = one.at, who = "game", kind = "raw", name = key, text = format("|cffa79cae%s|r |cff8fc7ff|Hbnlater:%s:%d|h[%s]|h|r", BN.Speak(how == "soon" and
      "%s is in a loading screen or so. This goes out in a moment: %s" or how == "carry" and "Whispers don't reach %s, so this goes through the hidden channel, locked: %s" or "Goes out when %s is online: %s",
      BN.People.Called(key), one.text), key, one.at, BN.Tongue("Take it back")) }
  end

  -- somebody asks whether you two want to reach each other on all characters
  local asks = BN.People.Question(key)

  if asks then
    list[#list + 1] = { at = time(), who = "game", kind = "raw", name = key, text = format("|cffffd9a0%s|r |cff60e070|Hbnperson:yes:%s|h[%s]|h|r |cffff8b57|Hbnperson:no:%s|h[%s]|h|r", BN.Speak(
      "%s would like to reach you on all of your characters. Then you both see the names of each other's characters, and your messages find the one that's online.", asks), asks, BN.Tongue("Yes"), asks,
      BN.Tongue("No")) }
  elseif BN.People.Choice(key) then
    list[#list + 1] = { at = time(), who = "game", kind = "raw", name = key, text = format("|cffffd9a0%s|r |cff60e070|Hbnperson:always:%s|h[%s]|h|r |cffff8b57|Hbnperson:never:%s|h[%s]|h|r", BN.Speak(
      "%s has Bull Necessities by Moophisto, too. Should your talks with such players go on by themselves with all characters, theirs and yours? Whoever you write to then sees the names of your characters on "
      .. "this realm.", key), key, BN.Tongue("Yes, always"), key, BN.Tongue("No")) }
  end

  return list
end

-- does a group chat belong into the list right now?
local function Here(key)
  if key == "#main" or key == "#say" or key == "#game" then
    return true
  elseif key == "#guild" or key == "#officer" then
    return IsInGuild() and (key == "#guild" or (rooms[key] and rooms[key].lines[1]) ~= nil or CanEditOfficerNote ~= nil and CanEditOfficerNote()) and true or false
  elseif key == "#party" then
    return (GetNumPartyMembers() or 0) > 0
  elseif key == "#raid" then
    return (GetNumRaidMembers() or 0) > 0
  elseif key == "#battle" then
    return select(2, IsInInstance()) == "pvp"
  elseif key == "#world" then
    return Chat.World() ~= nil
  elseif key == "#herd" then
    return BN.HerdChat.Number() ~= nil
  end

  return Chat.Number(key) ~= nil
end

-- can one write there right now?
function Chat.Writes(key)
  return key ~= nil and key ~= "#main" and key ~= "#game" and (not Chat.IsGroup(key) or group[key] ~= nil and BN.opt.chatgroups and Here(key)) and true or false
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

-- "General - Dalaran" is "General" wherever you are
local function Base(name)
  return match(name, "^(.-) %- .+$") or name
end

-- Does one of the game's own chat windows have this channel? Addons talk to each other in channels of their own, and nobody wants to read those. Whoever asks for every line there gets the
-- same answer for a few seconds.
local visible = {}                      -- name in small letters -> { yes or no, until when that's true }

local function Visible(channel)
  local base = lower(Base(channel))
  local known = visible[base]

  if known and GetTime() < known[2] then
    return known[1]
  end

  local on = false

  for _, one in ipairs(BN.Channels()) do
    on = on or lower(Base(one[2])) == base and not one.hidden
  end

  visible[base] = { on, GetTime() + 10 }

  return on
end

-- The other channels that you're in: Trade, General and whatever else you've joined, as long as the game's own chat shows them. The first two are always there, and the others from the
-- moment on when somebody says something.
local function Channels()
  local found, servers = {}, {}

  for _, name in ipairs(EnumerateServerChannels and { EnumerateServerChannels() } or {}) do
    servers[name] = true
  end

  for _, one in ipairs(BN.Channels()) do
    local number, name = one[1], one[2]
    local base = Base(name)
    local key = "#c:" .. lower(base)

    if not one.hidden and lower(name) ~= BN.HerdChat.ROOM and not match(lower(name), "^world%-?%a?%a?$") and (number <= 2 and servers[base] or spoken[key]) then
      group[key] = group[key] or { key, base, "CHANNEL", {}, quiet = true }
      found[#found + 1] = group[key]
    end
  end

  return found
end

-- the number that such a channel has right now, or nil when you aren't in it
function Chat.Number(key)
  local list = { GetChannelList() }

  for index = 1, #list - 1 do
    if type(list[index]) == "number" and type(list[index + 1]) == "string" and "#c:" .. lower(Base(list[index + 1])) == key then
      return list[index]
    end
  end
end

-- the talk of the channel with this number, as in "/2 hello"
function Chat.Numbered(number)
  if Chat.World() == number then
    return "#world"
  elseif BN.HerdChat.Number() == number then
    return "#herd"
  end

  for key, one in pairs(group) do
    if Chat.IsChannel(key) and Chat.Number(key) == number then
      return key
    end
  end
end

-- All talks for the list: players with something new first, then the groups, then the other players, and the last one that wrote on top. words: only the ones that have them in the
-- name or in what was said.
-- { { key, title, class, unread, at, last = the last line, group }, ... }
function Chat.List(words)
  local list, people, groups = {}, {}, {}

  words = lower(words or "")

  local all = {}

  for _, from in ipairs(BN.opt.chatgroups and { { MAIN }, GROUPS, Channels(), { GAME } } or {}) do
    for _, one in ipairs(from) do
      all[#all + 1] = one
    end
  end

  for _, one in ipairs(all) do
    -- what your group has said can still be read when it's gone, and The Herd has its tab as long as you want to be in there, also while you aren't
    if Here(one[1]) or one[1] == "#herd" and BN.HerdChat.Wanted() or rooms[one[1]] and rooms[one[1]].lines[1] and (one[1] == "#party" or one[1] == "#raid" or one[1] == "#battle") then
      local room = Room(one[1])
      local last = room.lines[#room.lines]
      local has = words == "" or find(lower(one[2]), words, 1, true) ~= nil

      for index = #room.lines, 1, -1 do
        if has then
          break
        end

        has = find(lower(room.lines[index].text), words, 1, true) ~= nil
      end

      groups[#groups + 1] = has and { key = one[1], title = one[2], unread = one.quiet and 0 or room.unread, at = room.at, last = last and ((last.kind == "sentence" or last.kind == "raw") and
        "" or last.name .. ": ") .. last.text or "", group = true } or nil
    end
  end

  for name, talk in pairs(Store()) do
    if type(talk) == "table" and type(talk.lines) == "table" and (talk.lines[1] or talk.open) then
      local called = BN.People.Called(name)
      local has = words == "" or find(lower(name), words, 1, true) ~= nil or find(lower(called), words, 1, true) ~= nil

      for index = #talk.lines, 1, -1 do
        if has then
          break
        end

        has = find(lower(match(talk.lines[index], "^%d+|%d[^|]*|(.*)$") or ""), words, 1, true) ~= nil
      end

      if has then
        people[#people + 1] = { key = name, title = called, class = Chat.Class(name), unread = talk.unread or 0, at = talk.at or 0, last = (Bare(match(talk.lines[#talk.lines] or "", "^%d+|%d[^|]*|(.*)$") or "")) }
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

-- how many lines in one of the chats with many
function Chat.New(key)
  return rooms[key] and rooms[key].unread or 0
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
  line.from = key

  -- what you say yourself is in "Main", too, wherever it went
  if BN.opt.chatgroups and (Chat.InMain(key) or line.who == "me" or line.social) then
    local main = Room("#main")

    line.main = true
    main.lines[#main.lines + 1], main.at = line, line.at

    while #main.lines > MOST do
      table.remove(main.lines, 1)
    end
  end

  for _, run in ipairs(tolds) do
    BN.Safe(run, key, line)
  end

  -- a busy channel that nobody looks at right now changes nothing on the screen
  if not (group[key] and group[key].quiet) then
    BN.Changed()
  end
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

-- a new line of a talk with a player. who: "1" = you, "0" = the other one, "2" = the game. from: the character that has said it, when the talk is with all of them
local function Write(name, who, text, class, from)
  local talk = Talk(name)

  from = from or name
  classes[from] = class or classes[from]
  talk.class, talk.rank = classes[name] or talk.class, ranks[name] or talk.rank
  talk.at, talk.open = time(), true
  talk.lines[#talk.lines + 1] = format("%d|%s%s|%s", time(), who, who == "0" and from ~= name and "@" .. from or "", text)

  while #talk.lines > LINES do
    table.remove(talk.lines, 1)
  end

  -- whoever answers has read it
  if who == "0" then
    talk.unread = (talk.unread or 0) + 1
  elseif who == "1" then
    talk.unread = nil
  end

  local words, torment = Bare(text)

  Tell(name, { at = time(), who = who == "1" and "me" or who == "0" and "them" or "game", name = who == "1" and BN.name or from, text = words, torment = torment, class = who == "1" and BN.class or
    Chat.Class(from) or talk.class })
end

-- the game says something in a talk
function Chat.Note(name, text)
  Write(name, "2", text)
end

-- A line that hasn't come as a whisper but through the hidden channel (Carry.lua), and one of yours that has gone out like that. who: the character of theirs
function Chat.Came(key, text, who)
  Write(key, "0", text, nil, who)
end

function Chat.Went(key, text, who)
  Write(key, "1", text, nil, who)
end

-- there's something new in a talk, though nobody has said a word
function Chat.Poke(name)
  local talk = Talk(name)

  talk.at, talk.open, talk.unread = time(), true, (talk.unread or 0) + 1
end

-- kind: "yell", "emote" for "Moobert scratches his head", "sentence" when the name is in it, or "raw" for a line of the game with its color
local function WriteGroup(key, name, text, class, kind, color, social)
  local room = Room(key)
  local words, torment = Bare(text)
  local line = { at = time(), who = name == BN.name and "me" or "them", name = name, text = words, torment = torment, class = class, kind = kind, color = color, social = social }

  if name ~= "" then
    classes[name] = class or classes[name]
    line.class = classes[name]
  end

  room.lines[#room.lines + 1], room.at = line, time()

  while #room.lines > LINES do
    table.remove(room.lines, 1)
  end

  room.unread = room.unread + (line.who == "them" and 1 or 0)
  Tell(key, line)
end

-- Sending

-- long texts, see Pieces.lua
local Cut = BN.Pieces.Cut

Chat.Cut, Chat.Measure, Chat.LONG = Cut, BN.Pieces.Measure, LONG

-- Why it can't go there right now, or the number of the channel when it can. key: the name of a player, or of a group chat.
local function Way(key)
  local one = group[key]

  if not key or key == "#main" or key == "#game" then
    return false, "Nobody can write there. It only shows what the game says."
  elseif key == "#world" then
    return Chat.World() or false, "You aren't in the world chat."
  elseif key == "#herd" then
    return BN.HerdChat.Number() or false, BN.HerdChat.Why() or "You aren't in The Herd right now."
  elseif one and one[3] == "CHANNEL" then
    return Chat.Number(key) or false, "You aren't in this channel any more."
  elseif not Chat.Writes(key) then
    return false, "You aren't in this group any more."
  end

  return 0
end

-- Too many at once, and the server doesn't let you talk for a while. So the first few go out right away, and the rest one after the other.
local waiting, pouring = {}, false      -- { key = for whom, to = the character of theirs that's online, or loud = "YELL" and the like, text }

local function Out(one)
  if one.loud then
    SendChatMessage(one.text, one.loud)
    return true
  end

  local number, why = Way(one.key)

  if not number then
    return false, why
  elseif group[one.key] then
    SendChatMessage(one.text, group[one.key][3], nil, number > 0 and number or nil)
  else
    wrote[lower(one.to or one.key)] = GetTime()
    SendChatMessage(one.text, "WHISPER", nil, one.to or one.key)
  end

  return true
end

local function Pour()
  local one = table.remove(waiting, 1)

  if one then
    local ok, why = Out(one)

    if not ok then
      Chat.Unsent(one.key)
      BN.Say(why)
    end
  end

  pouring = waiting[1] ~= nil

  if pouring then
    BN.After(PAUSE, Pour)
  end
end

-- the parts for somebody that haven't gone out yet. They don't, any more.
function Chat.Unsent(key)
  local list = {}

  for index = #waiting, 1, -1 do
    if waiting[index].key and lower(waiting[index].key) == lower(key) then
      table.insert(list, 1, table.remove(waiting, index).text)
    end
  end

  return list
end

local function Line(list, key, loud, to)
  for index, text in ipairs(list) do
    local one = { key = key, loud = loud, to = to, text = text }

    -- what's still on its way comes first
    if index <= ATONCE and not pouring then
      Out(one)
    else
      waiting[#waiting + 1] = one
    end
  end

  if waiting[1] and not pouring then
    pouring = true
    BN.After(PAUSE, Pour)
  end
end

-- key: the name of a player or of a group chat. Returns false and why when it can't.
function Chat.Send(key, text)
  -- gsub says how often as well, and strtrim would take that number for the letters that it cuts off: "I pay 2000" became "I pay 2"
  text = strtrim((gsub(text or "", "\n", " ")))

  if text == "" then
    return false
  end

  local number, why = Way(key)

  if not number then
    return false, why
  end

  if BN.People.Of(key) then
    Chat.SendTo(key, Cut(text))
  elseif not group[key] and BN.Later.Busy(key) then
    BN.Later.Soon(key, Cut(text))
  else
    Line(Cut(text), key)
  end

  return true
end

-- For a talk with all characters of a player: to the one that's online. When none is, it asks whether it should wait.
function Chat.SendTo(key, list)
  -- the ones before this one aren't there yet, or they had to take another way
  if BN.Carry.Apart(key) then
    return BN.Later.Around(key, list)
  elseif BN.Later.Busy(key) then
    return BN.Later.Soon(key, list)
  end

  BN.People.Reach(key, function(name)
    if name then
      Line(list, key, nil, name)
    elseif BN.Later.Lately(key) then
      BN.Later.Soon(key, list)
    else
      Chat.Note(key, format("%s isn't online with any character.", BN.People.Called(key)))
      BN.Later.Offer(key, list)
    end
  end)
end

-- what you yell, what you do ("/me waves"), and warnings for the raid: kind is "YELL", "EMOTE" or "RAID_WARNING"
function Chat.Loud(kind, text)
  Line(Cut(text), nil, kind)
end

-- Listening

local function ClassOf(guid)
  if type(guid) == "string" and guid ~= "" and guid ~= "0x0000000000000000" and GetPlayerInfoByGUID then
    local _, class = GetPlayerInfoByGUID(guid)

    return class
  end
end

-- Other addons get every line before the game shows it. Some hide it, a filter against gold sellers for example, and then it isn't shown here, either. Others change its words: Ebonhold's own one makes links
-- out of codes like {boss:12}. Returns the words, or nil when nobody should see them.
-- ElvUI's own ones only dress the words up, with links and smileys out of its own folder, so they're left out.
local function Dresses(filter, event)
  local chat = BN.Elv("Chat")

  return chat ~= nil and (filter == chat[event] or filter == chat.FindURL)
end

local function Sift(event, text, ...)
  local filters = ChatFrame_GetMessageEventFilters and ChatFrame_GetMessageEventFilters(event)

  if type(filters) ~= "table" then
    return text
  end

  local gone = false

  filtering, MooHerd.asking = true, true

  for _, filter in ipairs(filters) do
    local ok, hide, words = false, nil, nil

    if not Dresses(filter, event) then
      ok, hide, words = pcall(filter, DEFAULT_CHAT_FRAME, event, text, ...)
    end

    if ok and hide then
      -- like the game: after a no it doesn't ask the others any more
      gone = true
      break
    elseif ok and type(words) == "string" and words ~= "" then
      text = words
    end
  end

  filtering, MooHerd.asking = false, nil

  return not gone and text or nil
end

-- is Moo Chat asking the filters right now? What it writes down are the words, not how they look.
function Chat.Filtering()
  return filtering
end

BN.On("CHAT_MSG_WHISPER", function(text, name, ...)
  text = BN.Does("chat") and name and name ~= "" and Sift("CHAT_MSG_WHISPER", text, name, ...)

  if text then
    local flag = select(4, ...)

    away[name] = nil
    Standing(name, flag, text)
    Write(BN.People.Key(name), "0", (flag == "GM" and "|cff56a3ff<GM>|r " or "") .. text, ClassOf(select(10, ...)), name)
  end
end)
BN.On("CHAT_MSG_WHISPER_INFORM", function(text, name, ...)
  text = BN.Does("chat") and name and name ~= "" and Sift("CHAT_MSG_WHISPER_INFORM", text, name, ...)

  if text then
    wrote[lower(name)] = GetTime()
    Write(BN.People.Key(name), "1", text, ClassOf(select(10, ...)), name)
  end
end)

for _, one in ipairs({ { "CHAT_MSG_AFK", "AFK", "is away" }, { "CHAT_MSG_DND", "DND", "doesn't want to be disturbed" } }) do
  BN.On(one[1], function(text, name)
    -- the game says it again after each whisper, once is enough
    if BN.Does("chat") and name and type(Store()[BN.People.Key(name)]) == "table" and away[name] ~= one[2] then
      away[name] = one[2]
      Write(BN.People.Key(name), "2", format("%s %s%s", name, one[3], text and text ~= "" and ": " .. text or ""))
    end
  end)
end

BN.On("CHAT_MSG_SYSTEM", function(text)
  local name = BN.Does("chat") and BN.Channel.NotThere(text)

  -- a player with several characters can still be there with another one, see Later.lua
  if name and GetTime() - (wrote[lower(name)] or -99) < ANSWER and not BN.Later.Looking(name) and not BN.Later.Lately(name) and not BN.People.Of(name) then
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
      text = BN.Does("chat") and BN.opt.chatgroups and name and name ~= "" and Sift(event, text, name, ...)

      if text then
        Standing(name, (select(4, ...)), text)
        WriteGroup(one[1], name, text, ClassOf(select(10, ...)), KIND[event])
      end
    end)
  end
end

BN.On("CHAT_MSG_CHANNEL", function(...)
  local text, name, _, _, _, _, _, _, channel, _, _, guid = ...

  if BN.Does("chat") and BN.opt.chatgroups and type(channel) == "string" and channel ~= "" and type(name) == "string" and name ~= "" and type(text) == "string" and #text <= 1000 then
    local world, ours = match(lower(channel), "^world%-?%a?%a?$"), lower(channel) == BN.HerdChat.ROOM

    text = (world or ours or Visible(channel)) and Sift("CHAT_MSG_CHANNEL", ...)

    if not text then
      return
    end

    Standing(name, (select(6, ...)), text)

    if world then
      WriteGroup("#world", name, text, ClassOf(guid))
    elseif ours then
      WriteGroup("#herd", name, text, ClassOf(guid))
    else
      local base = Base(channel)
      local key = "#c:" .. lower(base)

      group[key] = group[key] or { key, base, "CHANNEL", {}, quiet = true }

      -- the first time it gets its tab
      if not spoken[key] then
        spoken[key] = true
        BN.Changed()
      end

      WriteGroup(key, name, text, ClassOf(guid))
    end
  end
end)

-- "Game": whatever the game's own chat windows say, except for what has a talk of its own. The combat log stays out.
local LOG = 2                           -- the window that it's in
local elsewhere = {}                    -- the game's numbers for the kinds of lines that have a talk of their own
local before = {}                       -- the last line, because the same one can be in several windows
local writing = false
local shared = {}                       -- the game's numbers for what's about the others around you: that isn't spam, so "Main" always has it
local ROLL = BN.Pattern(RANDOM_ROLL_RESULT or "%s rolls %d (%d-%d)")

local function Raw(frame, text, red, green, blue, id)
  -- when something goes wrong in here, that's written into the chat, too
  if writing or type(text) ~= "string" or text == "" or not BN.Does("chat") or not BN.opt.chatgroups or id and elsewhere[id] then
    return
  end

  local now = GetTime()

  if before.text == text and before.frame ~= frame and now - before.at < 0.05 then
    return
  end

  writing, before.text, before.frame, before.at = true, text, frame, now
  BN.Safe(WriteGroup, "#game", "", text, nil, "raw", { red or 1, green or 1, blue or 1 }, id and shared[id] or find(text, ROLL) and true or nil)
  writing = false
end

BN.Start(function()
  for _, kind in ipairs(ELSEWHERE) do
    local info = ChatTypeInfo and ChatTypeInfo[kind]

    elsewhere[info and info.id or 0] = true
  end

  for index = 1, 10 do
    local info = ChatTypeInfo and ChatTypeInfo["CHANNEL" .. index]

    elsewhere[info and info.id or 0] = true
  end

  elsewhere[0] = nil

  for _, kind in ipairs({ "ACHIEVEMENT", "GUILD_ACHIEVEMENT" }) do
    local info = ChatTypeInfo and ChatTypeInfo[kind]

    shared[info and info.id or 0] = true
  end

  shared[0] = nil

  for index = 1, NUM_CHAT_WINDOWS or 1 do
    local frame = index == 1 and DEFAULT_CHAT_FRAME or _G["ChatFrame" .. index]

    if index ~= LOG and type(frame) == "table" and frame.AddMessage then
      hooksecurefunc(frame, "AddMessage", Raw)
    end
  end
end)

-- The normal chat can do without whispers, but only while this one shows them. In a fight for example it doesn't, and nobody should miss one.
local function Filter()
  return not filtering and BN.Does("chat") and BN.opt.chatown and Chat.Shows() and true or false
end

BN.Start(function()
  Tidy()
  BN.Every(3600, Tidy)

  for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_AFK", "CHAT_MSG_DND" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end
end)

-- A letter to somebody, from his talk: in the window of Moophisto's Tradesman Panel, or in the game's own when that one isn't there. The Toolbelt's mailbox opens by itself for whoever has it.
local letter                            -- who gets the letter that waits for a mailbox

local function Theirs(name)
  local frame = _G.MailFrame

  if not (frame and frame:IsShown()) then
    return false
  end

  _G.MailFrameTab_OnClick(nil, 2)
  _G.SendMailNameEditBox:SetText(name)
  _G.SendMailSubjectEditBox:SetFocus()

  return true
end

function BN.MailTo(name)
  local panel = _G.MoophistosTradesmanPanel
  local belt = BN.Belt.Owns("mail")

  if type(name) ~= "string" or name == "" then
    return
  end

  if type(panel) == "table" and type(panel.Letter) == "function" then
    BN.Safe(panel.Letter, name)

    if belt and not panel.AtMail() then
      BN.Belt.Use("mail")
    end
  elseif not Theirs(name) then
    if belt then
      letter = { name, GetTime() }
      BN.Belt.Use("mail")
    else
      BN.Say("Go to a mailbox and click that again. With the Mailbox from Ebonhold's shop it works anywhere.")
    end
  end
end

BN.On("MAIL_SHOW", function()
  local one = letter

  letter = nil

  if one and GetTime() - one[2] < 10 then
    BN.After(0.2, function() Theirs(one[1]) end)
  end
end)
