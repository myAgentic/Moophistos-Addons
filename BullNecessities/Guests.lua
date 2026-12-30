-- Who's in the Cowsino right now, where they stand and what they say. Everybody who opens it goes into a hidden chat channel of its own, so nobody else is bothered with who walks where, and leaves it
-- again when it's closed. Like in the other hidden channel (Channel.lua) nothing of this ever shows up in the chat. Its lines look like this:
--   MC1 i;<how one looks>;<x>;<z>;<place>;<spot>;<debt>;<purse>;<net winnings>;?    I've just come in. The others answer with the same behind an h. The purse: see Riches.lua
--   MC1 w;<x>;<z>;<place>;<spot>;?                           I walk there
--   MC1 e;<emote>;?   MC1 m;<mood>;?   MC1 l;<how one looks>;<debt>;<purse>;<net winnings>;?
--   MC1 c;<room>;<text>                                      I say something: at one of the games, or to the whole Cowsino
--   MC1 a;<1 or 0>;?                                         my window is closed, or open again. In the lines with i and h the same number stands at the end.
-- x and z are in tenths of a unit, see Data/Floor.lua.

local _, BN = ...

local Channel, Floor, Wardrobe = BN.Channel, BN.Floor, BN.Wardrobe
local floor, max, min, random = math.floor, math.max, math.min, math.random
local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub

local ROOM, TAG = "MooCowsino", "MC1"
local CHANNELS = 10                     -- the game's limit
local JOIN_AFTER = 12                   -- seconds after login, because the game brings your channels back first
local GAP = 1.5                         -- seconds between two lines of yours
local STAY = 600                        -- so long you stay in there after the window is closed, with a sign above your head. As long as you sit at a poker table you stay in any case.
local AGAIN, GONE = 240, 640            -- seconds until you say once more that you're there, and until somebody who doesn't is forgotten
local FAIR = 70                         -- lines a minute that are taken from one player
local MOST = 24                         -- so many guests are shown at once
local LETTERS = 215                     -- of what one says in one line
local KEEP = 120                        -- lines of each room

local Guests = { MOST = MOST, LETTERS = LETTERS }

BN.Guests = Guests

-- the rooms, and their letters in a line
Guests.ROOMS = { C = "cowsino", R = "roulette", B = "blackjack", S = "slots", P = "poker" }

local LETTER = {}

for letter, room in pairs(Guests.ROOMS) do
  LETTER[room] = letter
end

local guests = {}                       -- name -> { name, letters, walker, debt, heard }
local lines, says = {}, {}              -- what waits to be said: in this order, and what only counts in its newest form (kind -> line)
local said = {}                         -- room -> what was said there
local tells = { chat = {}, come = {}, go = {}, emote = {}, mood = {}, walk = {}, look = {}, away = {}, gone = {} }
local senders = {}
local open, closedAt, startedAt, tryAt, tries, inside, full = false, nil, 0, 0, 0, false, false
local lineAt, saidAt, answerAt = 0, 0, nil

-- run: what's to be done when something happens: "chat" (room, name, text), "come" (guest), "go" (guest), "emote" (guest, which), "mood" (guest, which), "walk" (guest), "look" (guest)
function Guests.On(what, run)
  table.insert(tells[what], run)
end

local function Tell(what, ...)
  for _, run in ipairs(tells[what]) do
    BN.Safe(run, ...)
  end
end

-- How it stands: "in", "wait", or "full" when there are too many other channels
function Guests.State()
  return inside and "in" or full and "full" or "wait"
end

function Guests.Trouble()
  return full and "You're in 10 chat channels, and the game doesn't allow more. So you can't see the others here. /chatlist shows yours, and /leave 7 leaves number 7." or nil
end

function Guests.All()
  return guests
end

function Guests.Get(name)
  return guests[name]
end

function Guests.Count()
  local count = 0

  for _ in pairs(guests) do
    count = count + 1
  end

  return count
end

function Guests.Said(room)
  said[room] = said[room] or {}

  return said[room]
end

local function Keep(room, name, text)
  local list = Guests.Said(room)

  list[#list + 1] = { name = name, text = text, at = time() }

  if #list > KEEP then
    table.remove(list, 1)
  end

  Tell("chat", room, name, text)
end

-- a line of the house, in the language of the game
function Guests.Note(room, text)
  Keep(room, nil, text)
end

-- Saying

local function Mine()
  local me = Floor.Me()
  local x, z = me:Where()

  return format("%s;%d;%d;%s;%d;%d;%s;%s;%d;%s", Wardrobe.Of(BN.name), floor(x * 10 + 0.5), floor(z * 10 + 0.5), me.place or "-", me.spot or 0, BN.Tokens.Debt(), BN.Riches.Words(), BN.Riches.NetWords(), open and 0 or 1,
    BN.Riches.Minus())
end

local function Queue(line)
  lines[#lines + 1] = line
end

-- you walk somewhere. Whoever clicks quickly only tells the last one.
function Guests.Walk(x, z, place, spot)
  says.w = format("w;%d;%d;%s;%d;?", floor(x * 10 + 0.5), floor(z * 10 + 0.5), place or "-", spot or 0)
end

function Guests.Emote(which)
  says.e = "e;" .. which .. ";?"
end

function Guests.Mood(which)
  says.m = "m;" .. which .. ";?"
end

-- you look different, or owe something else
function Guests.Look()
  if inside then
    says.l = format("l;%s;%d;%s;%s;%s;?", Wardrobe.Of(BN.name), BN.Tokens.Debt(), BN.Riches.Words(), BN.Riches.NetWords(), BN.Riches.Minus())
  end
end

-- The game doesn't let a line with a broken link into a channel. So the strokes that make one travel as another sign, and only what's really a link becomes one again on the other side.
local LINK = "`(c%x%x%x%x%x%x%x%x)`(H[^`]+)`(h%[[^`]+%])`h`r"

local function Pack(text)
  return Channel.Sober((gsub(gsub(text, "`", "'"), "|", "`")))
end

local function Unpack(text)
  return (gsub(gsub(gsub(Channel.Unsober(text), "|", "/"), LINK, "|%1|%2|%3|h|r"), "`", "/"))
end

-- Says something in a room. A long text goes out in several lines.
function Guests.Say(room, text)
  text = strtrim((gsub(text or "", "[\r\n]", " ")))

  if text == "" or not LETTER[room] then
    return false
  end

  for _, piece in ipairs(BN.Pieces.Cut(text, LETTERS)) do
    Queue("c;" .. LETTER[room] .. ";" .. Pack(piece))
    Keep(room, BN.name, piece)
  end

  return true
end

-- Listening

local function Is(channel, name)
  return lower(name or "") == lower(ROOM) or gsub(lower(channel or ""), "^%d+%.%s*", "") == lower(ROOM)
end

local function Fair(name)
  local now, one = GetTime(), senders[name]

  if not one or now - one.since > 60 then
    one = { since = now, lines = 0 }
    senders[name] = one
  end

  one.lines = one.lines + 1

  return one.lines <= FAIR
end

local function Spot(place, spot)
  local list = Floor.PLACES[place or ""]
  local one = list and list[tonumber(spot) or 0]

  return one and place or nil, one and tonumber(spot) or nil, one
end

local function Clamp(x, z)
  return max(0.3, min(Floor.WIDE - 0.3, (tonumber(x) or 110) / 10)), max(0.8, min(Floor.DEEP - 0.2, (tonumber(z) or 140) / 10))
end

-- somebody says that he's here
local function Come(rest, sender)
  local letters, x, z, place, spot, debt, purse, net, away, minus = match(rest, "^(%w+);(%-?%d+);(%-?%d+);([%a%-]+);(%d+);(%d+);?([%w%.]*);?([%w%.]*);?(%d?);?([%w%.]*)")

  if not letters or not Wardrobe.Read(letters) then
    return nil
  end

  local one = guests[sender]
  local new = not one

  x, z = Clamp(x, z)
  one = one or { name = sender }
  one.letters, one.debt, one.heard = letters, min(tonumber(debt) or 0, 99999999), GetTime()

  local where, number, at = Spot(place, spot)

  if new then
    if Guests.Count() >= MOST then
      return nil
    end

    one.walker = Floor.Walker(x, z, at and at[3] or 32)
    guests[sender] = one
  elseif math.abs(select(1, one.walker:Where()) - x) + math.abs(select(2, one.walker:Where()) - z) > 1.5 and not one.walker:Moves() then
    one.walker:Go(x, z, at and at[3])
  end

  one.walker.place, one.walker.spot = where, number
  one.away = away == "1" and (one.away or GetTime()) or nil
  Wardrobe.Hear(sender, letters)
  BN.Tokens.Heard(sender, one.debt)
  BN.Riches.Heard(sender, purse .. "." .. letters, one.debt, net, minus)
  Tell(new and "come" or "look", one)

  return new
end

-- whose window is closed. Somebody who walks around has opened it again.
local function Away(one, away)
  if (one.away ~= nil) ~= away then
    one.away = away and GetTime() or nil
    Tell("away", one)
  end
end

local words = {}

function words.i(rest, sender)
  Come(rest, sender)
  -- everybody answers once, but not all at the same moment, and one answer is enough for several who come in
  answerAt = answerAt or GetTime() + 1 + random() * max(3, Guests.Count() * 1.2)
end

function words.h(rest, sender)
  Come(rest, sender)
end

function words.w(rest, sender)
  local one = guests[sender]
  local x, z, place, spot = match(rest, "^(%-?%d+);(%-?%d+);([%a%-]+);(%d+)")

  if one and x then
    x, z = Clamp(x, z)

    local where, number, at = Spot(place, spot)

    one.heard = GetTime()
    one.walker:Go(at and at[1] or x, at and at[2] or z, at and at[3])
    one.walker.place, one.walker.spot = where, number
    Away(one, false)
    Tell("walk", one)
  end
end

function words.a(rest, sender)
  local one = guests[sender]

  if one then
    one.heard = GetTime()
    Away(one, sub(rest, 1, 1) == "1")
  end
end

function words.e(rest, sender)
  local one, which = guests[sender], match(rest, "^(%a+);")

  if one and which and BN.Emote.LIST[which] then
    one.heard = GetTime()
    Tell("emote", one, which)
  end
end

function words.m(rest, sender)
  local one, which = guests[sender], match(rest, "^(%a+);")

  if one and which and BN.Doll.MOODS[which] then
    one.heard = GetTime()
    Tell("mood", one, which)
  end
end

function words.l(rest, sender)
  local one = guests[sender]
  local letters, debt, purse, net, minus = match(rest, "^(%w+);(%d+);?([%w%.]*);?([%w%.]*);?([%w%.]*)")

  if one and letters and Wardrobe.Read(letters) then
    one.letters, one.debt, one.heard = letters, min(tonumber(debt), 99999999), GetTime()
    Wardrobe.Hear(sender, letters)
    BN.Tokens.Heard(sender, one.debt)
    BN.Riches.Heard(sender, purse .. "." .. letters, one.debt, net, minus)
    Tell("look", one)
  end
end

function words.c(rest, sender)
  local letter, text = match(rest, "^(%u);(.+)$")
  local room = Guests.ROOMS[letter or ""]

  -- whoever you ignore doesn't come through: the server keeps those lines back
  if room then
    if guests[sender] then
      guests[sender].heard = GetTime()
    end

    Keep(room, sender, Unpack(text))
  end
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  if not (open or closedAt) or not Is(channel, name) or not sender or sender == "" or sender == BN.name then
    return
  end

  -- the server puts "[Torment IV]" in front of what somebody says
  local at = type(text) == "string" and find(text, TAG .. " ", 1, true)
  local word, rest = match(at and at < 90 and sub(text, at) or "", "^" .. TAG .. " (%a);(.*)$")

  if word and words[word] and Fair(sender) then
    BN.Safe(words[word], rest, sender)
  end
end

local function Gone(name)
  local one = guests[name]

  if one then
    guests[name] = nil
    Tell("go", one)
  end
end

local function Left(_, sender, _, channel, _, _, _, _, name)
  if sender and Is(channel, name) then
    Gone(sender)
  end
end

local function Filter(_, _, _, _, _, channel, _, _, _, _, name)
  return Is(channel, name)
end

-- Going in and out

local function Index()
  local index = GetChannelName(ROOM)

  return index and index > 0 and index or nil
end

local function Channels()
  local count = 0

  for _, value in ipairs({ GetChannelList() }) do
    count = count + (type(value) == "string" and 1 or 0)
  end

  return count
end

function Guests.Enter()
  if not open then
    local back = closedAt and inside

    open, closedAt = true, nil

    -- only a moment away: they all still know you
    if back then
      says.a = "a;0;?"
    elseif inside then
      saidAt, says.i = 0, "i;" .. Mine() .. ";?"
    end
  end
end

-- the window has closed. The others still see you for a while, with a sign that you don't look.
function Guests.Leave()
  if open then
    open, closedAt = false, GetTime()
    lines, says, answerAt = {}, { a = inside and "a;1;?" or nil }, nil
  end
end

-- really gone: nobody is there any more for the next time, until they've said so again
local function Forget()
  closedAt, says, answerAt = nil, {}, nil

  for name in pairs(guests) do
    guests[name] = nil
  end

  Tell("gone")
end

-- since when the window is closed while you're still in there, or nil
function Guests.Resting()
  return not open and inside and closedAt or nil
end

local function Work()
  local now, index = GetTime(), Index()

  if (index ~= nil) ~= inside then
    inside, tries, full = index ~= nil, 0, false

    if inside and open then
      says.i, saidAt = "i;" .. Mine() .. ";?", now
    end

    BN.Changed()
  end

  if not index then
    if open and now >= tryAt and now - startedAt > JOIN_AFTER then
      if Channels() >= CHANNELS then
        tryAt = now + 10

        if not full then
          full = true
          BN.Changed()
        end
      else
        full, tries = false, tries + 1
        tryAt = now + (tries < 5 and 4 or 60)
        JoinChannelByName(ROOM, nil, DEFAULT_CHAT_FRAME:GetID())
      end
    end

    return
  elseif not open and (not closedAt or now - closedAt > STAY and not BN.Poker.Where() or Channels() >= CHANNELS or not BN.Switch.On("casino")) then
    -- the game remembers channels, too, so after a login one is in there again. Whoever has ten of them needs the place, and with the Cowsino switched off nobody is in there.
    if now - (closedAt or startedAt) > 20 and now >= tryAt then
      tryAt = now + 20
      Forget()
      LeaveChannelByName(ROOM)
    end

    return
  end

  for name, one in pairs(guests) do
    if now - one.heard > GONE then
      Gone(name)
    end
  end

  if answerAt and now >= answerAt or now - saidAt > AGAIN then
    answerAt, saidAt = nil, now
    says.h = not says.i and "h;" .. Mine() .. ";?" or nil
  end

  if now - lineAt < GAP or UnitIsAFK("player") then
    return
  end

  local line

  for _, kind in ipairs({ "i", "a", "w", "l", "e", "m", "h" }) do
    -- what somebody says goes out before the answers
    if kind == "e" and lines[1] then
      break
    elseif says[kind] then
      line, says[kind] = says[kind], nil
      break
    end
  end

  line = line or table.remove(lines, 1)

  if line then
    lineAt = now
    SendChatMessage(TAG .. " " .. line, "CHANNEL", nil, index)
  end
end

BN.Start(function()
  startedAt = GetTime()

  for _, event in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end

  BN.On("CHAT_MSG_CHANNEL", Hear)
  BN.On("CHAT_MSG_CHANNEL_LEAVE", Left)
  BN.Every(0.25, Work)
  Wardrobe.OnNew(Guests.Look)
end)
