-- The Herd: a chat channel for everybody who plays with this addon. You're in there by yourself after the login, and Moo Chat has a tab for it (Chat.lua, "#herd"). It's a normal channel of the game, so the
-- game's own chat shows it, too, and one can leave it with /leave. It has a password, so nobody gets in by accident and no other addon writes in there. Everybody can read that password here, so it only keeps
-- the channel clean and is no secret.

local _, BN = ...

local lower, match = string.lower, string.match

local NAME, WORD = "TheHerd", "MooTogether"
local JOIN_AFTER, LATEST = 35, 75       -- seconds after login: the game's own channels come first, and then the hidden one that all of Moophisto's addons share
local CHANNELS = 10                     -- the game's limit
local TRIES, SOON, LATER = 3, 20, 600   -- after so many tries it waits longer
local STILL = 5                         -- so many looks at your channels without a change until it goes in there

local Room = { NAME = NAME, ROOM = lower(NAME) }

BN.HerdChat = Room

local startedAt, tryAt, tries = 0, 0, 0
local number                            -- of the channel in your list, at the last look
local leaving = false                   -- it's this addon that leaves, and not you
local before, still = nil, 0
local full = false                      -- ten channels, so there's no place for this one

MooHerd.locks[lower(NAME)] = WORD

-- the number that it has in your list right now, or nil
function Room.Number()
  local index = GetChannelName(NAME)

  return type(index) == "number" and index > 0 and index or nil
end

-- do you want to be in there? Without Moo Chat or its tabs for groups nobody goes in.
local function Wanted()
  return BN.Does("chat") and BN.opt.chatgroups and BN.opt.chatherd and true or false
end

Room.Wanted = Wanted

-- Why you aren't in there although you want to be, or nil when you are. Its tab stays and says so: a tab that goes away without a word looks broken.
function Room.Why()
  if Room.Number() or not Wanted() then
    return nil
  end

  if not MooHerd:May(NAME) then
    return "The Herd made room for another channel of yours. It comes back when two of your ten places are free."
  end

  return full and "You're in ten channels already, and the game doesn't allow more. Leave one of them, and you join The Herd automatically." or tries >= TRIES and
    "The Herd didn't let you in. It tries again every ten minutes." or "You're joining The Herd. After a login that takes about a minute."
end

function Room.Want(on)
  BN.opt.chatherd = on and true or false
  tries, tryAt = 0, 0
  BN.Changed()
end

local function Work()
  local now, was = GetTime(), number

  number = Room.Number()

  if number ~= was then
    BN.Changed()
  end

  if number then
    tries, full = 0, false

    if not Wanted() and now >= tryAt then
      tryAt, leaving = now + SOON, true
      LeaveChannelByName(NAME)
      leaving = false
    end

    return
  elseif not Wanted() then
    return
  end

  local list, count = { GetChannelList() }, MooHerd:Places()

  for index, value in ipairs(list) do
    list[index] = tostring(value)
  end

  -- it has made room for a channel of yours
  if not MooHerd:May(NAME) then
    count = CHANNELS
  end

  local now_ = table.concat(list, ",")

  before, still = now_, now_ == before and still + 1 or 0

  if full ~= (count >= CHANNELS) then
    full = not full
    BN.Changed()
  end

  if now - startedAt < JOIN_AFTER or still < STILL and now - startedAt < LATEST or not MooHerd:Inside() and now - startedAt < LATEST or now < tryAt or count >= CHANNELS then
    return
  end

  tries = tries + 1
  tryAt = now + (tries < TRIES and SOON or LATER)
  MooHerd:Enter(NAME, WORD)

  if tries == TRIES then
    BN.Changed()
  end
end

-- Whoever leaves it himself, with /leave or in the game's window, doesn't want to be in there, and that's how it stays.
local function Left(which)
  if leaving or not BN.opt then
    return
  end

  local text = type(which) == "string" and lower(which) or which
  local at = tonumber(text)
  -- the number is from the last look, and by now another channel can have it
  local _, name = GetChannelName(at or NAME)

  if text == lower(NAME) or at and at == number and (type(name) ~= "string" or lower(name) == lower(NAME)) then
    Room.Want(false)
  end
end

-- Who comes and goes, who owns it, that it has a password: nobody wants to read that. That you're in there yourself, or may not talk, still shows.
local QUIET = { WRONG_PASSWORD = true, PASSWORD_CHANGED = true, OWNER_CHANGED = true, MODE_CHANGE = true, SET_MODERATOR = true, UNSET_MODERATOR = true, CHANNEL_OWNER = true }

local function Is(channel, name)
  return type(name) == "string" and lower(name) == lower(NAME) or type(channel) == "string" and match(lower(channel), "^%d*%.?%s*(.-)$") == lower(NAME)
end

local function Comes(_, _, _, _, _, channel, _, _, _, _, name)
  return Is(channel, name)
end

local function Notice(_, _, what, _, _, channel, _, _, _, _, name)
  return QUIET[what or ""] and Is(channel, name) or false
end

BN.Start(function()
  startedAt = GetTime()
  hooksecurefunc("LeaveChannelByName", Left)
  MooHerd:Gives(NAME, 6, function()
    tryAt, leaving = GetTime() + SOON, true
    LeaveChannelByName(NAME)
    leaving = false
  end)

  for _, event in ipairs({ "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE" }) do
    ChatFrame_AddMessageEventFilter(event, Comes)
  end

  for _, event in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }) do
    ChatFrame_AddMessageEventFilter(event, Notice)
  end

  BN.Every(2, Work)
end)
