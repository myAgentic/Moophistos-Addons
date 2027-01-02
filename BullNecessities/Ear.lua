-- Listening to what other players say. Many of them have an addon that tells the others their Echo builds, and at level 80 their talents and glyphs, in a chat channel that everybody can
-- join. Who has that addon, too, gets all of it at its door, see Api.lua and Heard.lua. For everybody else this sits in the channel, says nothing, and keeps what goes by. A line looks like
-- this, and a long one comes in up to sixteen parts:
--   EA1:<who>:E:<number>/<part>/<parts>:<class>:<slot>:<sum>:<Echoes>:<locked ones>
--   EA1:<who>:T:<number>/<part>/<parts>:<class and role>:<talents>,<glyphs>
-- Two more lines go with the builds: which slots somebody has at all, so that what he has thrown away goes here, too, and everything that he has in one piece, whenever he changes something.
-- Everybody says a build once when it's new or when a new session begins, so the list fills up while you play.

local _, BN = ...

local floor, max = math.floor, math.max
local find, gsub, lower, match, sub = string.find, string.gsub, string.lower, string.match, string.sub

local CHANNEL, TAG, WHO = lower(BN.OTHER), "EA1:", BN.OTHER
local JOIN_AFTER = 45                   -- seconds after login. The game and our own channels come first.
local TRIES, LATER = 3, 600             -- after so many tries it waits longer
local LIMIT = 10                        -- the game's limit
local ROOM, CROWDED = 6, 9              -- With more channels than the first number there's no room for this one, and from the second one on it's left again. The game allows ten, and wants some for itself.
local PARTS, PATIENCE = 16, 30          -- how many parts a line can have, and how many seconds they may take
local LONG = 800                        -- signs of a build at most
local KEPT, OTHERS, OLD = 250, 100, 30  -- players of your class and of each other one, and days
local AHEAD, TIDY = 1, 60               -- A day that's further ahead than that isn't one. After so many new ones from others the oldest of too many go.
local LINE, WAITING = 600, 200           -- letters of one line with what the server puts in front, and so many half lines at once
local SLOTS = 10                        -- builds that are kept of one player, as many as one can have
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local Ear = {}

BN.Ear = Ear

local halves, waits = {}, 0             -- sender and number -> { at, parts, have, all }, and how many there are
local tries, tryAt = 0, 0
local news = {}                         -- class -> goes up with everything that's new

-- class -> name -> "day|slot,Echoes,locked;slot,Echoes,locked"
local function Store(class)
  return BN.Under(BN.Under(BN.db, "ear"), class)
end

-- is it needed? Only without that addon, and only for those who want to see what others play.
function Ear.On()
  return _G[BN.OTHER] == nil and BN.opt.ear and true or false
end

local function Today()
  return floor(time() / 86400)
end

-- what's too old goes, and then the oldest of too many
function Ear.Clean(class)
  local store, list = Store(class), {}

  for name, text in pairs(store) do
    local day = tonumber(match(type(text) == "string" and text or "", "^(%d+)|"))

    if not day or Today() - day > OLD then
      store[name] = nil
    else
      list[#list + 1] = { name, day }
    end
  end

  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  for index = (class == BN.class and KEPT or OTHERS) + 1, #list do
    store[list[index][1]] = nil
  end
end

-- slot, Echoes and locked ones of each build in such a text
local function Each(text)
  return string.gmatch(match(type(text) == "string" and text or "", "|(.*)$") or "", "(%d+),([^,;]*),([^,;]*)")
end

local function Sound(slot, echoes, locked)
  return #slot <= 2 and #echoes > 0 and #echoes % 5 == 0 and #echoes <= LONG and #locked % 4 == 0 and #locked <= LONG
end

-- Everything that a player has: list = { { slot, Echoes, locked ones }, ... }, and what isn't in there is gone. day: when he has said it. Returns whether that's news.
function Ear.Keep(class, name, day, list)
  local store, parts = Store(class), {}

  for _, one in ipairs(list) do
    if #parts < SLOTS and Sound(one[1], one[2], one[3]) then
      parts[#parts + 1] = table.concat(one, ",")
    end
  end

  local before = type(store[name]) == "string" and store[name] or nil
  local text = parts[1] and day .. "|" .. table.concat(parts, ";") or nil

  if before == text or before and (tonumber(match(before, "^%d+")) or 0) > day then
    return false
  end

  store[name], news[class] = text, (news[class] or 0) + 1

  return true
end

local sure = {}                         -- class and name -> the day on which he has said it himself in this session
local came = 0

-- What somebody else has heard, see Relay.lua. His own word counts for more, then the newer day, and on the same day whoever knows more of them. Returns whether that's news.
function Ear.Take(class, name, day, text)
  local before, list = Store(class)[name], {}
  local had, at = 0, tonumber(match(type(before) == "string" and before or "", "^%d+")) or 0

  for slot, echoes, locked in Each("|" .. text) do
    list[#list + 1] = { slot, echoes, locked }
  end

  for _ in Each(before) do
    had = had + 1
  end

  if not list[1] or day > Today() + AHEAD or day < Today() - OLD or (sure[class .. name] or 0) >= day or day < at or day == at and #list <= had then
    return false
  end

  came = came + 1

  if came % TIDY == 0 then
    Ear.Clean(class)
  end

  return Ear.Keep(class, name, day, list)
end

-- run(class, name, day, text) for everybody whose builds are known
function Ear.Everybody(run)
  for _, class in ipairs(BN.db and CLASSES or {}) do
    for name, text in pairs(Store(class)) do
      local day, builds = match(type(text) == "string" and text or "", "^(%d+)|(.+)$")

      if day then
        run(class, name, tonumber(day), builds)
      end
    end
  end
end

-- a build: the new one of a slot takes the place of the old one
local function Build(sender, body)
  local number, slot, echoes, locked = match(body, "^(%d+):(%d+):[%w%-_]+:([%w%-_]+):([%w%-_]*)$")
  local class = CLASSES[tonumber(number) or 0]

  if not class or not Sound(slot, echoes, locked) then
    return
  end

  local list = { { slot, echoes, locked } }

  for other, more, kept in Each(Store(class)[sender]) do
    if other ~= slot then
      list[#list + 1] = { other, more, kept }
    end
  end

  sure[class .. sender] = Today()
  Ear.Keep(class, sender, Today(), list)
end

-- the slots that he has: a build in any other one is gone
local function Slots(sender, body)
  local number, slots = match(body, "^(%d+):([%d%.]*)$")
  local class = CLASSES[tonumber(number) or 0]
  local before = class and Store(class)[sender]
  local list = {}

  for slot, echoes, locked in Each(before) do
    if find("." .. slots .. ".", "." .. slot .. ".", 1, true) then
      list[#list + 1] = { slot, echoes, locked }
    end
  end

  if before then
    sure[class .. sender] = Today()
    Ear.Keep(class, sender, tonumber(match(before, "^%d+")) or Today(), list)
  end
end

-- All of his builds in one piece. Only what somebody says about himself counts. Signs that the chat doesn't take travel as numbers.
local function All(sender, body)
  local text = match(body, "^EbonBuilds%.p_%x+:%d+:(.*)$")

  text = text and gsub(text, "`(%x%x)", function(number) return string.char(tonumber(number, 16)) end) or ""

  local name, number, builds = match(text, "^3|([^|]+)|(%d+)|(.*)$")
  local class, list = CLASSES[tonumber(number) or 0], {}

  for slot, locked, echoes in string.gmatch(builds or "", "(%d+),[^,;]*,[^,;]*,([^,;]*),([^,;]*)") do
    list[#list + 1] = { slot, echoes, locked }
  end

  if class and name == sender then
    sure[class .. sender] = Today()
    Ear.Keep(class, sender, Today(), list)
  end
end

local WORDS = { E = Build, P = Slots, U = All, T = function(sender, body) BN.Heard.Listen(sender, body) end }

-- The builds that it has heard of a class: { { by, slot, day, echoes = text, locked = text }, ... }, and a number that goes up when there are new ones
function Ear.Builds(class)
  local list = {}

  for name, text in pairs(BN.db and Store(class) or {}) do
    for slot, echoes, locked in Each(text) do
      list[#list + 1] = { by = name, slot = tonumber(slot), day = tonumber(match(text, "^%d+")), echoes = echoes, locked = locked }
    end
  end

  table.sort(list, function(a, b)
    if a.by ~= b.by then
      return a.by < b.by
    end

    return a.slot < b.slot
  end)

  return list, news[class] or 0
end

local function Ours(channel, name)
  return type(name) == "string" and lower(name) == CHANNEL or type(channel) == "string" and gsub(lower(channel), "^%d+%.%s*", "") == CHANNEL
end

-- a dot and an exclamation mark travel as two signs each
local SIGNS = { ["!0"] = ".", ["!1"] = "!" }

local function Hear(text, sender, _, channel, _, _, _, _, name)
  if type(text) ~= "string" or #text > LINE or not Ear.On() or not Ours(channel, name) or not MooHerd:Somebody(sender) or sender == BN.name then
    return
  end

  -- Ebonhold's server puts "[Torment IV]" in front of what a player on a Torment says
  local at = find(text, TAG, 1, true)
  local who, word, number, part, parts, body = match(at and at < 90 and sub(text, at) or "", "^EA1:([%w_]+):(%w+):(%d+)/(%d+)/(%d+):(.*)$")
  local run = who == WHO and WORDS[word]

  part, parts = tonumber(part), tonumber(parts)

  if not run or part < 1 or part > parts or parts > PARTS then
    return
  end

  if parts > 1 then
    local key = sender .. ":" .. word .. number
    local one = halves[key]

    if not one or one.all ~= parts or GetTime() - one.at > PATIENCE then
      -- somebody who begins one line after the other and never ends one doesn't fill the memory
      if not one and waits >= WAITING then
        return
      end

      waits = waits + (one and 0 or 1)
      one = { at = GetTime(), have = 0, all = parts, list = {} }
      halves[key] = one
    end

    one.have, one.list[part] = one.have + (one.list[part] and 0 or 1), body

    if one.have < parts then
      return
    end

    halves[key], waits, body = nil, waits - 1, table.concat(one.list)
  end

  MooHerd:Hand(function() run(sender, (gsub(body, "![01]", SIGNS))) end, word, body, sender)
end

-- nothing of it shows in the chat
local function Filter(_, _, _, _, _, channel, _, _, _, _, name)
  return Ear.On() and Ours(channel, name)
end

-- how many channels you're in, without The Herd and the second room of the hidden one, which is only there for some weeks, and how many with them
local function Channels()
  local count, _, all = 0, MooHerd:Places()

  for _, value in ipairs({ GetChannelList() }) do
    if type(value) == "string" then
      count = count + (lower(value) ~= "theherd" and 1 or 0)
    end
  end

  return count - max(0, #MooHerd:Rooms() - 1), all
end

-- Going in, and out again when it isn't wanted any more. Where that addon is, it does it all.
local function Work()
  local index = GetChannelName(CHANNEL)
  local inside = index and index > 0
  local now = GetTime()

  waits = 0

  for key, one in pairs(halves) do
    halves[key] = now - one.at <= PATIENCE and one or nil
    waits = waits + (halves[key] and 1 or 0)
  end

  if not Ear.On() then
    if inside and _G[BN.OTHER] == nil and now >= tryAt then
      tryAt = now + 15
      LeaveChannelByName(CHANNEL)
    end
  elseif inside then
    tries = 0

    local count, all = Channels()

    if (count >= CROWDED or all >= LIMIT) and now >= tryAt then
      tryAt = now + LATER
      LeaveChannelByName(CHANNEL)
    end
  elseif now >= tryAt and Channels() <= ROOM and select(2, Channels()) < LIMIT - 1 and MooHerd:May(CHANNEL) then
    tries, tryAt = tries + 1, now + (tries < TRIES and 10 or LATER)
    MooHerd:Enter(CHANNEL)
  end
end

BN.Start(function()
  for _, class in ipairs(CLASSES) do
    Ear.Clean(class)
  end

  if _G[BN.OTHER] ~= nil then
    return
  end

  for _, event in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }) do
    ChatFrame_AddMessageEventFilter(event, Filter)
  end

  MooHerd:Front("CHAT_MSG_CHANNEL", Filter)
  BN.On("CHAT_MSG_CHANNEL", Hear)
  tryAt = GetTime() + JOIN_AFTER
  MooHerd:Gives(CHANNEL, 4, function()
    tryAt = GetTime() + LATER
    LeaveChannelByName(CHANNEL)
  end)
  BN.Every(5, Work)
end)
