-- Sharing: your builds with everybody who has this addon, and the places of call boards with everybody who doesn't know them yet.
--
-- In the hidden channel, see Channel.lua:
--   b;<number>;<class, goal, role>;<Echoes>;<affixes>;<when>;<name>;<talents, like 0.13.58>;<armor>;?     somebody shares this build
--   off;<number>;?                                                        and doesn't any more
--   set;<class, role>;<Torment>;<level of the gear>;<prestige>;<when>;?   somebody at level 80 shares everything that he has, see Setups.lua
--   at;<places>;?                                                         where call boards stand
--   ask;?                                                                 who knows call boards?
--   bld;<name>;<number>;?                                                 a whisper doesn't get to him: may he say his build in here?
--   bldbit;<number>;<number of the piece>;<of so many>;<piece>;?          his answer. Everybody hears it, so nobody has to ask for it again.
-- A build itself is too long for a line, so it's sent as a whisper between the two addons when somebody wants it: "get;3" asks for build 3, "get;0" for
-- everything that this player has, "part;3;1;4;..." is a piece of the answer, "none;0" says that there isn't any, and "busy;0" that too many others wait already.

local _, BN = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local format, gmatch, gsub, lower, match, sub = string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local PLACES = 5                        -- builds that a player can share
local TOLD = 10                         -- places of call boards that are taken from one player, until you log in again
local LIST = 300                        -- shared builds that are kept
local PREFIX = "BULLN"                  -- of the whispers
local PIECE = 200                       -- letters of a build in one of them
local GAP = 1                           -- seconds between two
local WAIT = 20                         -- seconds for an answer
local SLOW, RARELY = 6, 600             -- seconds between two builds that are fetched without a click, and until one of them is tried again
local MOST = 20                         -- pieces of one that are taken. A player with every node of the skill tree needs 18.
local FULL, LINE = 60, 36               -- pieces that may wait to be sent, and of those for somebody who wants everything that you have
local AROUND, NEXT = 26, 9              -- seconds until the first piece has to be there when it comes through the channel, and from one to the next
local QUIET, LINES = 60, 12             -- so long nobody says the same build in there again, and so many lines at most
local MAPS = { [0] = "a", [1] = "b", [530] = "c", [571] = "d" }
local BACK = { a = 0, b = 1, c = 530, d = 571 }

local Channel = BN.Channel
local Share = {}

BN.Share = Share

local offers = {}                       -- "Name:3" -> { by, number, class, goal, role, echoes, affixes, at, name, talents, armor, heard }
local asked = {}                        -- "Name:3" -> { til, parts, count, run }
local outbox = {}                       -- whispers that wait: { name, text }
local later = {}                        -- the same, for everything that you have. Many ask for that by themselves, so it waits for those who have clicked on something.
local pieces = {}                       -- "Name:3" -> { count, til, parts }: what's coming in through the channel
local said = {}                         -- number of a build -> when you've said it in there
local wants = {}                        -- "Name:3" -> when somebody got it last
local known = {}                        -- "Name:3" -> { at = the state of the build, build }: the ones that have been fetched
local tried = {}                        -- "Name:3" -> when it was asked for without a click
local wrote = {}                        -- name in small letters -> when the last whisper went there
local fetchedAt = -9999
local saidAt = 0
local boardsAt = -9999
local heardBoards = 0

local function Count()
  local count = 0

  for _ in pairs(offers) do
    count = count + 1
  end

  return count
end

Channel.Counts(Count)

-- Your own builds. What you share stays shared while the window with the builds only rests.

local function Mine()
  local list = {}

  for _, build in ipairs(BN.db and BN.Switch.May("tomes") and BN.db.builds or {}) do
    if build.shared and #list < PLACES then
      list[#list + 1] = build
    end
  end

  return list
end

for place = 1, PLACES do
  Channel.Post("build" .. place, function()
    local build = Mine()[place]

    return build and format("b;%d;%s;%d;%d;%d;%s;%s;%s;?", build.id, match(BN.BuildCode(build), "^BULL1:[^:]*:(%w+):"), #build.echoes, #build.affixes, build.at
      or 0, Channel.Sober(build.name), build.talents and gsub(BN.Talents.Short(build.talents), "/", ".") or "", sub(build.armor or "", 1, 1)) or nil
  end)
end

-- the builds that you share right now
Share.Mine = Mine

local function SayAll()
  for place = 1, PLACES do
    if Mine()[place] then
      Channel.Soon("build" .. place)
    end
  end
end

-- shares a build, or stops that. Returns false and why not.
function Share.Set(build, on)
  if on and #build.echoes + #build.affixes + #build.stats == 0 and not build.talents then
    return false, "It's still empty."
  elseif on and #Mine() >= PLACES then
    return false, format("You share %d builds already, that's the most.", PLACES)
  end

  if on then
    build.shared = true
    Channel.Want()
    SayAll()
  elseif build.shared then
    build.shared = nil
    Channel.Say(format("off;%d;?", build.id))
  end

  BN.Changed()

  return true
end

function Share.Drop(build)
  if build.shared then
    Share.Set(build, false)
  end
end

function Share.Touch(build)
  if build.shared then
    SayAll()
  end
end

-- What others share

local function Fresh(offer)
  return GetTime() - offer.heard < Channel.Again() * 2.6
end

-- is there room for one more of this player? The ones that nobody shares any more go first.
local function Room(name)
  local his, all = 0, 0

  for key, offer in pairs(offers) do
    if not Fresh(offer) then
      offers[key] = nil
    else
      all, his = all + 1, his + (offer.by == name and 1 or 0)
    end
  end

  return his < PLACES and all < LIST
end

Channel.On("b", function(rest, sender)
  local number, letters, echoes, affixes, at, name = match(rest, "^(%d+);(%a%a%a);(%d+);(%d+);(%d+);([^;]+);")

  if not number then
    return
  end

  local points, armor = match(rest, "^%d+;%a+;%d+;%d+;%d+;[^;]+;(%d*%.?%d*%.?%d*);(%a?);")
  local read = BN.ReadBuild(format("BULL1:x:%s:::::::%s:", letters, armor or ""))

  if not read or not offers[sender .. ":" .. number] and not Room(sender) then
    return
  end

  offers[sender .. ":" .. number] = { by = sender, number = tonumber(number), class = read.class, goal = read.goal, role = read.role, echoes = min(80,
    tonumber(echoes)), affixes = min(24, tonumber(affixes)), at = tonumber(at), name = BN.Clean(Channel.Unsober(name), 28), talents =
      points and points ~= "" and gsub(points, "%.", "/") or nil, armor = read.armor, heard = GetTime() }
  BN.Changed()
end)

Channel.On("off", function(rest, sender)
  local number = match(rest, "^(%d+)")

  if number and offers[sender .. ":" .. number] then
    offers[sender .. ":" .. number] = nil
    BN.Changed()
  end
end)

Channel.OnLeft(function(name, still)
  -- he's there, only whispers don't get to him
  if still then
    return
  end

  for key, offer in pairs(offers) do
    if offer.by == name then
      offers[key] = nil
    end
  end

  BN.Changed()
end)

-- all that are shared right now, the ones for your class first
function Share.List()
  local list = {}

  for _, offer in pairs(offers) do
    if Fresh(offer) then
      list[#list + 1] = offer
    end
  end

  table.sort(list, function(a, b)
    local mineA, mineB = a.class == BN.class, b.class == BN.class

    if mineA ~= mineB then
      return mineA
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.by < b.by
  end)

  return list
end

-- Whispers between two addons

local function Whisper(name, text)
  if #outbox < FULL then
    outbox[#outbox + 1] = { name, text }
  end
end

Share.Whisper = Whisper

-- Asks for a shared build: run(build) when it's here, or run(nil). click: somebody waits for it, so when a whisper doesn't get there the channel is asked, too.
function Share.Get(offer, run, click)
  local key = offer.by .. ":" .. offer.number

  asked[key] = { til = GetTime() + WAIT, parts = {}, run = run, offer = click and offer or nil }
  Whisper(offer.by, format("get;%d", offer.number))
end

function Share.Waiting(offer)
  return asked[offer.by .. ":" .. offer.number] ~= nil
end

-- the build itself, when it has been fetched before and is still the same
function Share.Known(offer)
  local one = known[offer.by .. ":" .. offer.number]

  return one and one.at == offer.at and one.build or nil
end

-- Fetches a build so that it can be rated, slowly, and each one only once in a while. Returns whether it's on its way.
function Share.Fetch(offer)
  local key = offer.by .. ":" .. offer.number

  if asked[key] then
    return true
  elseif GetTime() - fetchedAt < SLOW or GetTime() - (tried[key] or -9999) < RARELY then
    return false
  end

  fetchedAt, tried[key] = GetTime(), GetTime()
  Share.Get(offer, function(build)
    if build then
      BN.Know.Forget()
    end
  end)

  return true
end

local function Give(name, number)
  local key = name .. ":" .. number

  if wants[key] and GetTime() - wants[key] < 15 then
    return
  end

  wants[key] = GetTime()

  -- the levels for the tooltip of a name
  if number == BN.NameTip.ASKS then
    return BN.NameTip.Tell(name)
  end

  -- number 0 is everything that you have
  local code = number == 0 and BN.Setups.Answer() or nil

  for _, build in ipairs(Mine()) do
    code = build.id == number and BN.BuildCode(build) or code
  end

  local count = code and floor((#code - 1) / PIECE) + 1 or 0
  local queue = number == 0 and later or outbox

  -- Half of an answer is of no use to anybody, so it's all of it or a word that there are too many right now.
  if count > 0 and count <= MOST and #queue > 0 and #queue + count > (number == 0 and LINE or FULL) then
    wants[key] = nil

    return table.insert(outbox, 1, { name, format("busy;%d", number) })
  end

  if count == 0 or count > MOST then
    -- somebody only wants to know whether this addon is here (Meet.lua), and which one it is
    if number == BN.Meet.ASKS then
      Whisper(name, "ver;" .. BN.Meet.Mine())
    end

    return Whisper(name, format("none;%d", number))
  end

  for index = 1, count do
    queue[#queue + 1] = { name, format("part;%d;%d;%d;%s", number, index, count, sub(code, (index - 1) * PIECE + 1, index * PIECE)) }
  end
end

-- Asks a player for everything that he has: run(code), or run(nil, why). why is "none" when he has this addon but doesn't tell, and nil when nobody has
-- answered. "busy" is when too many others ask him.
function Share.GetSetup(name, run)
  asked[name .. ":0"] = { til = GetTime() + WAIT + MOST, parts = {}, raw = run }
  Whisper(name, "get;0")
end

-- have the first pieces of that arrived?
function Share.Coming(name)
  local wait = asked[name .. ":0"]

  return wait ~= nil and next(wait.parts) ~= nil
end

-- Somebody has clicked on a build, and its player is there, but the whisper hasn't brought anything. Then the channel does it. Returns whether that can be tried.
local function Around(key, wait, why)
  local state = Channel.State()

  if not wait.offer or wait.around or why == "none" or Channel.Gone(wait.offer.by) or state ~= "in" and state ~= "asked" then
    return false
  end

  wait.around, wait.parts, wait.til = true, {}, GetTime() + AROUND
  Channel.Say(format("bld;%s;%d;?", Channel.Sober(wait.offer.by), wait.offer.number))

  return true
end

-- there won't be an answer
local function Fail(key, why)
  local wait = asked[key]

  if wait and not (wait.around and why) and not Around(key, wait, why) then
    asked[key] = nil
    BN.Safe(wait.run or wait.raw, nil, why)
    BN.Changed()
  end
end

-- somebody isn't online any more: whoever waits for him doesn't have to
Channel.OnLeft(function(name)
  for key in pairs(asked) do
    if lower(match(key, "^(.*):%d+$") or "") == lower(name) then
      Fail(key, "gone")
      return
    end
  end
end)

-- a build that has come in: kept until its player changes it. nil when it can't be read.
local function Keep(key, by, code)
  local build = BN.ReadBuild(code)

  if build then
    build.by = by
    known[key] = { at = (offers[key] or {}).at, build = BN.Mend(BN.Copy(build)) }
  end

  return build
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "WHISPER" or type(text) ~= "string" or sender == BN.name then
    return
  end

  local wanted = match(text, "^get;(%d+)$")

  if wanted then
    Give(sender, tonumber(wanted))
    return
  end

  local none, no = match(text, "^(%l+);(%d+)$")

  if none == "none" or none == "busy" then
    Fail(sender .. ":" .. no, none)
    return
  end

  local number, index, count, piece = match(text, "^part;(%d+);(%d+);(%d+);(.*)$")
  local key = number and sender .. ":" .. number
  local wait = key and asked[key]

  index, count = tonumber(index), tonumber(count)

  -- only what was asked for
  if not wait or count > MOST or index < 1 or index > count then
    return
  end

  -- one comes every second, and a long build has twenty of them
  wait.parts[index], wait.til = piece, max(wait.til, GetTime() + WAIT)

  for part = 1, count do
    if not wait.parts[part] then
      return
    end
  end

  asked[key] = nil

  if wait.raw then
    BN.Safe(wait.raw, table.concat(wait.parts))
    BN.Changed()
    return
  end

  BN.Safe(wait.run, Keep(key, sender, table.concat(wait.parts)))
  BN.Changed()
end)

-- The same through the channel, for those whom a whisper doesn't get to, see Far.lua

Channel.On("bld", function(rest)
  local name, number = match(rest, "^([^;]+);(%d+);")

  if not name or lower(Channel.Unsober(name)) ~= lower(BN.name) then
    return
  end

  number = tonumber(number)

  for _, build in ipairs(Mine()) do
    if build.id == number and GetTime() - (said[number] or -QUIET) >= QUIET then
      local text, count

      -- without the macros when it's too long with them
      for turn = 1, 2 do
        local copy = BN.Copy(build)

        copy.macros = turn == 1 and copy.macros or nil
        text = BN.Beyond.Wrap(BN.BuildCode(copy))
        count = floor((#text - 1) / BN.Beyond.PIECE) + 1

        if count <= LINES then
          break
        end
      end

      if count <= LINES then
        said[number] = GetTime()

        for index = 1, count do
          Channel.Say(format("bldbit;%d;%d;%d;%s;?", number, index, count, sub(text, (index - 1) * BN.Beyond.PIECE + 1, index * BN.Beyond.PIECE)))
        end
      end
    end
  end
end)

Channel.On("bldbit", function(rest, sender)
  local number, index, count, piece = match(rest, "^(%d+);(%d+);(%d+);(.*);%?$")
  local key = number and sender .. ":" .. number

  index, count = tonumber(index), tonumber(count)

  -- only builds that he shares
  if not key or not offers[key] and not asked[key] or count > LINES or index < 1 or index > count then
    return
  end

  local one, now = pieces[key], GetTime()

  if not one or one.count ~= count or now > one.til then
    one = { count = count, parts = {} }
    pieces[key] = one
  end

  one.parts[index], one.til = piece, now + NEXT

  if asked[key] then
    asked[key].til = max(asked[key].til, one.til)
  end

  for part = 1, count do
    if not one.parts[part] then
      return
    end
  end

  pieces[key] = nil

  local build, wait = Keep(key, sender, BN.Beyond.Unwrap(table.concat(one.parts, "", 1, count))), asked[key]

  if build then
    BN.Know.Forget()
  end

  if build and wait then
    asked[key] = nil
    BN.Safe(wait.run, build)
  end

  BN.Changed()
end)

-- Call boards. A place is seven letters: the continent, and three each for x and y.

local OFFSET, SIZE = 20000, 3

local function Fill(text)
  return string.rep("0", SIZE - #text) .. text
end

local told = {}                         -- who has told us how many

local function PlaceCode(board)
  return MAPS[board.map] .. Fill(BN.Pack(board.x + OFFSET)) .. Fill(BN.Pack(board.y + OFFSET))
end

function BN.ShareBoard(map, x, y)
  if MAPS[map] then
    Channel.Want()
    Channel.Say("at;" .. PlaceCode({ map = map, x = BN.Round(x), y = BN.Round(y) }) .. ";?")
  end
end

Channel.On("at", function(rest, sender)
  local list = match(rest, "^(%w+);")

  heardBoards = GetTime()

  for map, x, y in gmatch(sub(list or "", 1, 224), "(%a)(%w%w%w)(%w%w%w)") do
    x, y = BN.Unpack(x) - OFFSET, BN.Unpack(y) - OFFSET

    -- only places that are on a map
    if BACK[map] and (told[sender] or 0) < TOLD and BN.ZoneAt(BACK[map], x, y) then
      local _, far = BN.BoardNear(BACK[map], x, y)

      if (not far or far > 60) and BN.AddBoard(BACK[map], x, y, sender) then
        told[sender] = (told[sender] or 0) + 1
      end
    end
  end
end)

Channel.On("ask", function()
  local list = {}

  -- only the ones that you've used yourself
  for _, board in pairs(BN.db.boards) do
    if board.sure and MAPS[board.map] and #list < TOLD then
      list[#list + 1] = PlaceCode(board)
    end
  end

  -- one answer is enough, so everybody waits a bit, and stays quiet when somebody else was faster
  if #list > 0 then
    local since = GetTime()

    BN.After(2 + random() * 16, function()
      if heardBoards < since then
        Channel.Say("at;" .. table.concat(list) .. ";?")
      end
    end)
  end
end)

-- asks the others where boards are
function BN.AskForBoards()
  if GetTime() - boardsAt > 600 then
    boardsAt = GetTime()
    Channel.Want()
    Channel.Say("ask;?")
  end
end

BN.Start(function()
  -- "No player named ... is currently playing" after one of these whispers is of no use to anybody
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = Channel.NotThere(text)

    return name ~= nil and Channel.Hides(name, wrote[lower(name)], 15)
  end)

  if #Mine() > 0 then
    Channel.Want()
    SayAll()
  end

  BN.Every(0.5, function()
    local now = GetTime()

    if (outbox[1] or later[1]) and now - saidAt >= GAP then
      local one = table.remove(outbox[1] and outbox or later, 1)

      saidAt, wrote[lower(one[1])] = now, now
      SendAddonMessage(PREFIX, one[2], "WHISPER", one[1])
    end

    for key, wait in pairs(asked) do
      if now > wait.til then
        Fail(key)
        break
      end
    end

    for key, one in pairs(pieces) do
      pieces[key] = now <= one.til and one or nil
    end
  end)
end)
