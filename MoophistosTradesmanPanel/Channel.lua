-- The hidden channel. An addon can't reach the internet, so what players with this panel tell each other travels through a chat channel
-- of its own. Its lines never show up in the chat. As little as possible goes through it, because every line there makes the game of
-- everybody in it work. A line looks like this:
--   MTP1 <word>;<more>;?
--   MTP1 who;?                 somebody has opened a list: what is on it?
-- All the other words belong to the lists: Services.lua, Peers.lua, Market.lua and Reviews.lua. Whoever doesn't know a word leaves it alone, so
-- older versions of this panel get along with newer ones.
--
-- A post is a line that is said again every few minutes, as long as its owner is online and not away. When nobody has heard of it for a
-- while, it's gone.
--
-- This only goes into the channel when you open one of the lists, or while you have a post on one. The game remembers channels, so after
-- the next login it leaves again if there's no reason to be in it.

local _, TP = ...

local max, min, random = math.max, math.min, math.random
local find, gsub, lower, match, sub = string.find, string.gsub, string.lower, string.match, string.sub

local CHANNEL, TAG = "MooServices", "MTP1"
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
local counters = {}                     -- how many posts of others each list has
local posts = {}                        -- yours: key -> { line, said, due }
local farewells = {}                    -- who wants to know when somebody has left
local lines = {}                        -- what waits for its turn in the channel
local senders = {}                      -- name -> { since, lines }
local here = {}                         -- name -> when we've last heard from them
local arrivals = {}                     -- who wants to know when somebody shows up
local wanted, inside, full, tries, tryAt, startedAt = false, false, false, 0, 0, 0
local askedAt, lineAt, channels, calm, noSuch = nil, 0, nil, 0, nil
local shown                             -- the state that the pages have been told

-- Talking

-- a line, or a function that makes one when it's its turn, or nothing if it isn't needed any more
function Channel.Say(line)
  lines[#lines + 1] = line
end

-- how many posts of others are known
local function Count()
  local count = 0

  for _, counter in ipairs(counters) do
    count = count + counter()
  end

  return count
end

function Channel.Counts(counter)
  counters[#counters + 1] = counter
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

-- has this player been heard lately?
function Channel.Here(name)
  return here[name] and GetTime() - here[name] < Channel.Again() * 2.6 or false
end

function Channel.Seen(name)
  local new = not Channel.Here(name)

  here[name] = GetTime()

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
local function Ours(channel, name)
  return lower(name or "") == lower(CHANNEL) or gsub(lower(channel or ""), "^%d+%.%s*", "") == lower(CHANNEL)
end

-- Ebonhold's server puts "[Torment IV]" in front of everything that a player on a Torment says, in hidden channels, too. So a line begins where its tag is.
local function Line(text)
  local at = type(text) == "string" and find(text, TAG .. " ", 1, true)

  return at and at < 90 and sub(text, at) or ""
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  local word, rest = match(Line(text), "^" .. TAG .. " (%a+);(.*)$")

  if word and words[word] and Ours(channel, name) and sender and sender ~= "" and sender ~= TP.name and Fair(sender) then
    Channel.Seen(sender)
    words[word](rest, sender)
  end
end

local function Joined(_, sender, _, channel, _, _, _, _, name)
  if sender and sender ~= "" and sender ~= TP.name and Ours(channel, name) then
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
  if sender and Ours(channel, name) then
    Forget(sender)
  end
end

-- the name in "No player named ... is currently playing", or nil
function Channel.NotThere(text)
  noSuch = noSuch or ERR_CHAT_PLAYER_NOT_FOUND_S and TP.Pattern(ERR_CHAT_PLAYER_NOT_FOUND_S)

  return noSuch and type(text) == "string" and match(text, noSuch) or nil
end

-- nothing of this channel shows in the chat, not even who comes and goes
local function Filter(_, _, _, _, _, channel, _, _, _, _, name)
  return Ours(channel, name)
end

-- Going in and out

local function Index()
  local index = GetChannelName(CHANNEL)

  return index and index > 0 and index or nil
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

local function Join(now)
  local list, count = Channels()

  calm, channels = list == channels and calm + 1 or 0, list

  -- Some seconds after login the game brings your channels back by itself. Joining before that is over would take one of their numbers.
  if now - startedAt < JOIN_AFTER or calm < 4 and now - startedAt < JOIN_LATEST or now < tryAt then
    return
  elseif count >= CHANNELS then
    full, tryAt = true, now + 15
    TP.Changed()
    return
  end

  full, tries = false, tries + 1
  tryAt = now + (tries < TRIES and 4 or LATER)
  JoinChannelByName(CHANNEL, nil, DEFAULT_CHAT_FRAME:GetID())
end

-- once a second
local function Work()
  TP.After(1, Work)

  local now = GetTime()
  local index = Index()

  if (index ~= nil) ~= inside then
    inside, tries, full = index ~= nil, 0, false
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

  if not inside then
    if wanted then
      Join(now)
    end

    return
  elseif not wanted then
    -- it's only here because the game remembers it
    if now - startedAt > JOIN_LATEST and now >= tryAt then
      tryAt = now + 15
      LeaveChannelByName(CHANNEL)
    end

    return
  end

  -- a line would end your AFK, so nothing goes out while you're away
  if UnitIsAFK("player") then
    return
  end

  if (TP.Shows("home") or TP.Shows("services") or TP.Shows("market") or TP.Shows("peers")) and (not askedAt or now - askedAt > ASK) then
    askedAt = now
    Channel.Say("who;?")
  end

  for _, post in pairs(posts) do
    if post.due and now >= post.due then
      SayPost(post)
    end
  end

  while lines[1] and now - lineAt >= GAP do
    local line = table.remove(lines, 1)

    line = type(line) == "function" and line() or type(line) == "string" and line

    if line then
      lineAt = now
      SendChatMessage(TAG .. " " .. line, "CHANNEL", nil, index)
    end
  end
end

TP.OnStart(function()
  startedAt = GetTime()
  ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Filter)

  for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE",
    "CHAT_MSG_CHANNEL_LIST" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end

  TP.On("CHAT_MSG_CHANNEL", Hear)
  TP.On("CHAT_MSG_CHANNEL_JOIN", Joined)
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
