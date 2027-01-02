-- The hidden channel. An addon can't reach the internet, so what players with this panel tell each other travels through a chat channel
-- of its own. Its lines never show up in the chat. As little as possible goes through it, because every line there makes the game of
-- everybody in it work. A line looks like this:
--   MTP1 <word>;<more>;?
--   MTP1 who;?                 somebody has opened a list: what is on it?
-- All the other words belong to the lists: Services.lua, Peers.lua, Market.lua and Reviews.lua. Whoever doesn't know a word leaves it alone, so
-- older versions of this panel get along with newer ones.
--
-- A post is a line that is said again every few minutes, as long as its owner is online and not away. When nobody has heard of it for a
-- while, its owner has gone. It stays on the list for some days then, see Held.lua.
--
-- This only goes into the channel when you open one of the lists, or while you have a post on one. The game remembers channels, so after
-- the next login it leaves again if there's no reason to be in it.

local _, TP = ...

local max, min, random = math.max, math.min, math.random
local find, gsub, lower, match, sub, upper = string.find, string.gsub, string.lower, string.match, string.sub, string.upper

-- The game allows ten channels and wants some of them for itself, so all of Moophisto's addons meet in one: Herd.lua goes in there, and knows which rooms that one has. Older versions had one here for the panel alone. As long as
-- there's plenty of room that one is used, too, so that they hear us and we hear them, and some weeks after everybody has a newer version that's over.
local CHANNEL, TAG = "MooServices", "MTP1"
local ROOM, CROWDED = 6, 8              -- with more channels than the first number nobody goes into the old one, and from the second one on it's left again
local UNTIL = 1801440000                -- February 1, 2027
local BOTH = 5                          -- seconds in which the same line comes out of both channels
local GAP = 2                           -- seconds between two lines of yours
local AGAIN = 300                       -- seconds until a post is said again, more when there are many
local CALM = 40                         -- seconds from one time to the next at least, more when there are many posts
local ASK = 600                         -- seconds between two questions of yours for all of the lists
local ANSWERS = 20                      -- seconds in which most of the answers come
local FAIR = 24                         -- lines a minute that are taken from one player
local JOIN_AFTER, JOIN_LATEST = 10, 30  -- seconds after login. The game brings your channels back first, and that takes a moment.
local TRIES, LATER = 5, 300             -- after so many tries it waits longer
local CHANNELS = 10                     -- the game's limit

local Channel = {}

TP.Channel = Channel

local words = {}                        -- word -> what to do with it
local kept = {}                         -- the lists with what others have said: key -> { who, heard, away = when he has gone, ... }
local witnesses = {}                    -- who wants to know about every line that was taken
local held                              -- the line that's being read again is from then, see Held.lua
local posts = {}                        -- yours: key -> { line, said, due }
local farewells = {}                    -- who wants to know when somebody has left
local lines = {}                        -- what waits for its turn in the channel
local senders = {}                      -- name -> { since, lines }
local here, arrived = {}, {}            -- name -> when we've last heard from them, and since when they're there
local arrivals = {}                     -- who wants to know when somebody shows up
local wanted, inside, full, tries, tryAt, startedAt = false, false, false, 0, 0, 0
local askedAt, lineAt, channels, calm, noSuch = nil, 0, nil, 0, nil
local shown                             -- the state that the pages have been told
local doubles, doubled = {}, 0          -- who has said what, and when: somebody who's in both channels hears it twice
local athome = {}                       -- name -> is in the common channel

-- Talking

-- a line, or a function that makes one when it's its turn, or nothing if it isn't needed any more
function Channel.Say(line)
  lines[#lines + 1] = line
end

-- a list with posts of others. What happens with it when somebody goes is in Held.lua.
function Channel.Keeps(list)
  kept[#kept + 1] = list
end

function Channel.Kept()
  return kept
end

-- how many posts are said again and again right now
local function Count()
  local count = 0

  for _, list in ipairs(kept) do
    for _, post in pairs(list) do
      count = count + (post.away and 0 or 1)
    end
  end

  return count
end

-- the more posts there are, the longer until each one is said again
function Channel.Again()
  return max(AGAIN, Count() * 2)
end

-- Something that is said again and again. line() makes the text, or nothing while it isn't on the list.
function Channel.Post(key, line)
  posts[key] = { line = line }
end

-- say it now
function Channel.Soon(key)
  posts[key].due = GetTime()
end

-- It isn't on the list any more. farewell: the line that says so. If nobody has heard of it, nobody has to forget it.
function Channel.Stop(key, farewell)
  local post = posts[key]

  post.due = nil

  if post.said then
    post.said = nil
    Channel.Say(farewell)
  end
end

local function SayPost(post)
  post.said = GetTime()
  post.due = GetTime() + Channel.Again() * (0.9 + 0.2 * random())
  Channel.Say(post.line)
end

-- there's a reason to be in the channel
function Channel.Want()
  wanted = true
end

-- How it stands: "in", "asked" when the answers are still coming, "full" when there are too many others, "shut" when it doesn't let you in, or
-- "wait"
function Channel.State()
  if inside then
    return askedAt and GetTime() - askedAt > ANSWERS and "in" or "asked"
  end

  return full and "full" or (tries > TRIES or tries == TRIES and tryAt - GetTime() < LATER - 5) and "shut" or "wait"
end

-- why nobody else can see your posts, or nil when they can
function Channel.Trouble()
  local state = Channel.State()

  return state == "full" and "You're in 10 chat channels, and the game doesn't allow more. This list needs one. /chatlist shows yours, and /leave 7 "
    .. "leaves number 7." or state == "shut" and "The hidden channel for this list doesn't let me in. I keep trying." or nil
end

-- While a character is drunk, every s it says in a channel becomes sh. So these two letters travel as other signs.
function Channel.Sober(text)
  return (gsub(text, "[sS]", { s = "^", S = "~" }))
end

function Channel.Unsober(text)
  return (gsub(text, "[%^~]", { ["^"] = "s", ["~"] = "S" }))
end

-- Listening

-- run(rest, sender): what to do when somebody says this word
function Channel.On(word, run)
  words[word] = run
end

-- run(name): somebody has left, or can't be reached
function Channel.OnLeft(run)
  farewells[#farewells + 1] = run
end

-- run(name): somebody is there, after we haven't heard from them for a while
function Channel.OnHere(run)
  arrivals[#arrivals + 1] = run
end

-- run(word, rest, sender, taken): somebody has said something. taken: it's on one of the lists now
function Channel.OnLine(run)
  witnesses[#witnesses + 1] = run
end

-- A line that somebody has said earlier, once more: he has gone since then, and at is when. Returns whether it's on its list now.
function Channel.Replay(word, rest, who, at)
  local _, taken

  held = at
  _, taken = pcall(words[word], rest, who)
  held = nil

  return taken == true
end

-- when the owner of the line that's being read right now has gone, or nil when he's there
function Channel.Away()
  return held
end

-- the time that counts for this line
function Channel.Time()
  return held or time()
end

-- has this player been heard lately?
function Channel.Here(name)
  return here[name] and GetTime() - here[name] < Channel.Again() * 2.6 or false
end

-- for how many seconds he has been there, or nil
function Channel.Since(name)
  return Channel.Here(name) and arrived[name] and GetTime() - arrived[name] or nil
end

function Channel.Seen(name)
  local new = not Channel.Here(name)

  here[name] = GetTime()
  arrived[name] = new and GetTime() or arrived[name]

  if new then
    for _, run in ipairs(arrivals) do
      TP.Safe(run, name)
    end
  end
end

-- is this player still within what's fair?
local function Fair(name)
  local now = GetTime()
  local one = senders[name]

  if not one or now - one.since > 60 then
    one = { since = now, lines = 0 }
    senders[name] = one
  end

  one.lines = one.lines + 1

  return one.lines <= FAIR
end

-- Somebody wants to see the lists. All who have a post answer, but not at the same moment, and not again and again when many people ask.
words.who = function()
  local count = Count()
  local soon = GetTime() + 2 + random() * max(12, count / 2)

  for _, post in pairs(posts) do
    if post.line() then
      post.due = min(post.due or soon, max(soon, (post.said or -CALM) + max(CALM, count)))
    end
  end
end

-- the game gives the channel's name alone, with its number ("5. MooServices"), or both, depending on the event
local function Is(wanted, channel, name)
  return type(name) == "string" and lower(name) == lower(wanted) or type(channel) == "string" and gsub(lower(channel), "^%d+%.%s*", "") == lower(wanted)
end

local function Ours(channel, name)
  return MooHerd:Ours(channel, name) or Is(CHANNEL, channel, name)
end

local function Twice(sender, line)
  local key, now = sender .. "\1" .. line, GetTime()

  if doubled > 400 then
    doubles, doubled = {}, 0
  end

  local before = doubles[key]

  doubles[key], doubled = now, doubled + (before and 0 or 1)

  return before ~= nil and now - before < BOTH
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  if not Ours(channel, name) or not MooHerd:Somebody(sender) or sender == TP.name then
    return
  end

  local word, rest = MooHerd:Read(text, TAG)

  -- the common channel has two rooms, and whoever is in both says everything twice
  if not word or not words[word] or not Is(CHANNEL, channel, name) and not MooHerd:Takes(sender, channel, name) then
    return
  end

  athome[sender] = athome[sender] or MooHerd:Ours(channel, name) or nil

  if not Twice(sender, word .. rest) and Fair(sender) then
    Channel.Seen(sender)

    local taken = MooHerd:Hand(words[word], word, rest, sender)

    for _, run in ipairs(witnesses) do
      TP.Safe(run, word, rest, sender, taken)
    end
  end
end

local function Joined(_, sender, _, channel, _, _, _, _, name)
  -- in the common one there's everybody with any of the addons
  if MooHerd:Somebody(sender) and sender ~= TP.name and Is(CHANNEL, channel, name) then
    Channel.Seen(sender)
  end
end

local function Forget(name)
  for known in pairs(here) do
    if lower(known) == lower(name) then
      here[known] = nil
    end
  end

  for _, run in ipairs(farewells) do
    TP.Safe(run, name)
  end
end

local function Left(_, sender, _, channel, _, _, _, _, name)
  -- whoever only leaves the old one is still there
  if MooHerd:Somebody(sender) and (MooHerd:Gone(sender, channel, name) or Is(CHANNEL, channel, name) and not athome[sender]) then
    athome[sender] = nil
    Forget(sender)
  end
end

-- the name in "No player named ... is currently playing", or nil
function Channel.NotThere(text)
  noSuch = noSuch or ERR_CHAT_PLAYER_NOT_FOUND_S and TP.Pattern(ERR_CHAT_PLAYER_NOT_FOUND_S)

  return noSuch and type(text) == "string" and match(text, noSuch) or nil
end

-- Addons ask each other things with whispers that nobody sees. When the other one has left, the game answers each of them in the chat, and that's of no use to anybody, whichever addon it was. Whoever has just
-- whispered to that player himself has to see it.
local LONG, AGAIN = 15, 60             -- for so many seconds an answer can still come, and the same one once more within so many is somebody's addon
local by = {}                           -- small name -> when any addon has whispered to him that way the last time
local own = {}                          -- small name -> { left = whispers of yours without an answer, til }
local answers = {}                      -- small name -> { at = the last "No player named ...", owed = it was for you, again = it was the second one in a short time }

-- Any addon, not only these: some go on asking players who have left, every few seconds, and the chat is full of the answers.
hooksecurefunc("SendAddonMessage", function(_, _, way, who)
  if type(way) == "string" and upper(way) == "WHISPER" and type(who) == "string" then
    by[lower(who)] = GetTime()
  end
end)
hooksecurefunc("SendChatMessage", function(_, kind, _, who)
  if type(kind) == "string" and upper(kind) == "WHISPER" and type(who) == "string" then
    local one = own[lower(who)]
    local now = GetTime()

    own[lower(who)] = { left = (one and now < one.til and one.left or 0) + 1, til = now + LONG }
  end
end)

-- Is the game's answer that's just coming in one to a whisper that you've written yourself? Then it has to be seen: one answer for each of them. All filters that hear the same answer get the same word.
function Channel.Owed(name)
  local key, now = lower(name), GetTime()
  local one, heard = own[key], answers[key]

  if not heard then
    heard = {}
    answers[key] = heard
  end

  if heard.at ~= now then
    heard.again = heard.at and now - heard.at < AGAIN
    heard.at, heard.owed = now, one ~= nil and one.left > 0 and now < one.til

    if heard.owed then
      one.left = one.left - 1
    end
  end

  return heard.owed
end

-- one of your whispers less: it has arrived, or it was the addon that has sent it
function Channel.Settled(name)
  local one = own[lower(name or "")]

  if one then
    one.left = max(0, one.left - 1)
  end
end

-- Is this line only the answer to an addon? An addon that has loaded before this one can whisper past us. Its first answer shows, and the ones after it don't.
local function Answers(_, _, text)
  local name = Channel.NotThere(text)

  if not name or Channel.Owed(name) then
    return false
  end

  return GetTime() - (by[lower(name)] or -99) < LONG or answers[lower(name)].again
end

-- nothing of this channel shows in the chat, not even who comes and goes
local function Filter(_, _, _, _, _, channel, _, _, _, _, name)
  return Ours(channel, name)
end

-- Going in and out

local function Index(name)
  local index = GetChannelName(name)

  return index and index > 0 and index or nil
end

-- your channels as one text, how many of the ten places are taken for sure, and how many may be, see Herd.lua
local function Channels()
  local list = { GetChannelList() }

  for index, value in ipairs(list) do
    list[index] = tostring(value)
  end

  return table.concat(list, ","), MooHerd:Places()
end

-- alone: the common one isn't there, so this is the only way to the others
local function Join(now, alone)
  local list, count, most = Channels()

  calm, channels = list == channels and calm + 1 or 0, list

  -- Some seconds after login the game brings your channels back by itself. Joining before that is over would take one of their numbers.
  if now - startedAt < JOIN_AFTER or calm < 4 and now - startedAt < JOIN_LATEST or now < tryAt then
    return
  elseif count >= CHANNELS then
    tryAt = now + 15

    if alone and not full then
      full = true
      TP.Changed()
    end

    return
  elseif not MooHerd:May(CHANNEL) then
    return
  elseif not alone and most > ROOM then
    return
  end

  full, tries = false, tries + 1
  tryAt = now + (tries < TRIES and 4 or LATER)
  MooHerd:Enter(CHANNEL)
end

-- once a second
local function Work()
  TP.After(1, Work)

  local now = GetTime()
  local rooms = MooHerd:Rooms()
  local home, old = rooms[1], Index(CHANNEL)

  if (home or old) and not inside or inside and not home and not old then
    inside, tries, full = not inside, 0, false
    TP.Changed()

    -- everybody who has just come in asks once for what's there
    if inside then
      askedAt = nil

      for _, post in pairs(posts) do
        post.due = post.line() and now + 1 or nil
      end
    end
  end

  if Channel.State() ~= shown then
    shown = Channel.State()
    TP.Changed()                        -- the pages say something else from now on
  end

  if old then
    -- nobody needs it, or it's only here because the game remembers it, or it takes the room away from others
    if (not wanted or time() > UNTIL or home and select(3, Channels()) >= CROWDED) and now - startedAt > JOIN_LATEST and now >= tryAt then
      tryAt = now + (wanted and LATER or 15)
      LeaveChannelByName(CHANNEL)
    end
  elseif wanted and (not home or time() <= UNTIL) then
    Join(now, not home)
  end

  -- a line would end your AFK, so nothing goes out while you're away
  if not home and not old or UnitIsAFK("player") then
    return
  end

  if wanted and (TP.Shows("home") or TP.Shows("services") or TP.Shows("market") or TP.Shows("peers")) and (not askedAt or now - askedAt > ASK) then
    askedAt = now
    Channel.Say("who;?")
    TP.AskHeld()
  end

  for _, post in pairs(wanted and posts or {}) do
    if post.due and now >= post.due then
      SayPost(post)
    end
  end

  while lines[1] and now - lineAt >= GAP do
    local line = table.remove(lines, 1)

    line = type(line) == "function" and line() or type(line) == "string" and line

    if line then
      lineAt = now

      if old then
        rooms[#rooms + 1] = old
      end

      for _, index in ipairs(rooms) do
        SendChatMessage(TAG .. " " .. line, "CHANNEL", nil, index)
      end
    end
  end
end

TP.OnStart(function()
  startedAt = GetTime()
  MooHerd:Gives(CHANNEL, 1, function()
    tryAt = GetTime() + LATER
    LeaveChannelByName(CHANNEL)
  end)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Filter)
  -- before Ebonhold's own one, which looks for web addresses in every line and takes very long for a code, see Herd.lua
  MooHerd:Front("CHAT_MSG_CHANNEL", Filter)

  for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE",
    "CHAT_MSG_CHANNEL_LIST" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end

  TP.On("CHAT_MSG_CHANNEL", Hear)
  TP.On("CHAT_MSG_CHANNEL_JOIN", Joined)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", Answers)
  TP.On("CHAT_MSG_WHISPER_INFORM", function(_, name) Channel.Settled(name) end)
  TP.On("CHAT_MSG_CHANNEL_LEAVE", Left)
  TP.On("CHAT_MSG_SYSTEM", function(text)
    local name = Channel.NotThere(text)

    if name then
      Forget(name)
    end
  end)
  TP.After(2, Work)
end)

TP.On("PLAYER_LOGOUT", function()
  if TP.me then
    TP.me.left = time()
  end
end)
