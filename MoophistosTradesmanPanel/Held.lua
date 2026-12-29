-- Offers and requests of players who have logged off. They stay on the lists for three days, and that's also how long they come back by themselves when their owner does. Everybody keeps what they've
-- heard, and whoever comes in later gets from the others what they've missed. These lines go through the hidden channel, see Channel.lua:
--   missed;<minutes>;?                          what have those had on the lists who have gone in that time?
--   held;<player>;<minutes>;<word>;<line>       this player had that on a list, so many minutes ago. The line is one of his own, see Services.lua, Peers.lua, Vees.lua and Market.lua.
--   held;<player>;<minutes>;none;?              and he had nothing
-- What you've heard from a player himself counts more than what others tell about him, and nobody can tell you about a time when you were there yourself.

local _, TP = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local find, format, lower, match, sub = string.find, string.format, string.lower, string.match, string.sub

local Channel = TP.Channel
local KEEP = 3 * 86400                  -- seconds that a post stays after its owner has gone
local MOST = 300                        -- players
local SLACK = 300                       -- seconds that two clocks can be apart
local LEAST = 3                         -- minutes. Whoever was away for less hasn't missed anything.
local LINES, VOICES = 20, 6             -- for one question: lines that one player passes on, and how many of those who know a thing tell it
local LONG = 240                        -- bytes in one line
local BACK = 45                         -- seconds after which somebody who's back has said again whatever he still has
-- the words that put something on a list, what tells two of them apart, and the place of the minutes in them
local WORDS = { offer = { "^([1-9]);", 5 }, item = { "^([1-9]);", 6 }, dp = { "", 3 }, want = { "", 2 }, affix = { "", 2 } }
local GONE = { gone = "offer", itemgone = "item", dpgone = "dp", wantgone = "want", affixgone = "affix" }

local since                             -- when this session has begun to listen
local before                            -- and when the last one has stopped
local asked = false
local toldAt = {}                       -- player -> when somebody has last told what he had

-- player -> { at = when he was here last, own = you've heard it from him, posts = { [word and place] = { word, line, when he has said it } } }
local function All()
  return TP.realm.held
end

local function Key(word, rest)
  local one = WORDS[word]

  return one and word .. (match(rest, one[1]) or "") or nil
end

-- the same line, said so many seconds later
local function Later(word, rest, seconds)
  local from = 1

  for _ = 2, WORDS[word][2] do
    from = (find(rest, ";", from, true) or #rest) + 1
  end

  local to = find(rest, ";", from, true)
  local minutes = to and tonumber(sub(rest, from, to - 1))

  return minutes and format("%s%d%s", sub(rest, 1, from - 1), min(99999, minutes + max(0, floor(seconds / 60))), sub(rest, to)) or rest
end

-- those who are here come first, then the ones that were here last
function TP.Sooner(a, b)
  if (a.away == nil) ~= (b.away == nil) then
    return a.away == nil
  end

  return (a.away or 0) > (b.away or 0)
end

local function Of(name)
  local all = All()

  if not all[name] then
    local oldest, count = nil, 0

    for known, one in pairs(all) do
      oldest, count = (not oldest or one.at < all[oldest].at) and known or oldest, count + 1
    end

    if count >= MOST then
      all[oldest] = nil
    end

    all[name] = { at = time(), posts = {} }
  end

  return all[name]
end

-- somebody doesn't have this any more
function TP.DropHeld(name, key)
  local one = All()[name]

  if one then
    one.posts[key] = nil
  end
end

-- takes everything of a player who is offline off the lists
local function Clear(name)
  for _, list in ipairs(Channel.Kept()) do
    for key, post in pairs(list) do
      if post.who == name and post.away then
        list[key] = nil
      end
    end
  end
end

-- What players say themselves

Channel.OnLine(function(word, rest, sender, taken)
  local key, one = taken and Key(word, rest), All()[sender]

  if key then
    one = Of(sender)
    one.posts[key] = { word, rest, time() }
  elseif one and GONE[word] then
    one.posts[GONE[word] .. (match(rest, "^(%d);") or "")] = nil
  end

  if one then
    one.at, one.own = time(), true
  end

  -- One offer of DP and one request belong to a whole account. When another character of the same player says his, the old one is over.
  if key == "dp" or key == "want" then
    for name in pairs(TP.Kin(sender)) do
      if All()[name] and All()[name].posts[key] and not Channel.Here(name) then
        TP.DropHeld(name, key)
        TP.DropTrader(key, name)
      end
    end
  end
end)

Channel.OnLeft(function(name)
  for _, list in ipairs(Channel.Kept()) do
    for _, post in pairs(list) do
      if not post.away and lower(post.who) == lower(name) then
        post.away = time()
        TP.Changed()
      end
    end
  end

  for known, one in pairs(TP.realm and All() or {}) do
    if one.own and lower(known) == lower(name) then
      one.at = max(one.at, time() - 1)
    end
  end
end)

local function Sweep()
  TP.After(5, Sweep)

  local now, again = GetTime(), Channel.Again()

  -- He's back and hasn't said this one again. So he doesn't have it any more.
  local function Over(name, heard)
    local here = Channel.Since(name)

    return here ~= nil and here > BACK and now - here > heard
  end

  for _, list in ipairs(Channel.Kept()) do
    for key, post in pairs(list) do
      if not post.away and post.heard < now - again * 2.6 then
        post.away = time() - floor(now - post.heard)
        TP.Changed()
      elseif post.away and (time() - post.away > KEEP or Over(post.who, post.heard)) then
        list[key] = nil
        TP.Changed()
      end
    end
  end

  for name, one in pairs(All()) do
    if time() - one.at > KEEP then
      All()[name] = nil
    else
      for key, post in pairs(one.posts) do
        if Over(name, now - (time() - post[3])) then
          one.posts[key] = nil
        end
      end
    end
  end

  local state = Channel.State()

  if state == "in" or state == "asked" then
    since = since or time()
    TP.realm.listened = time()
  end
end

-- What others tell

-- asks for what you've missed, once after each login
function TP.AskHeld()
  local minutes = floor(min(KEEP, time() - (before or 0)) / 60)

  if not asked then
    asked = true

    if minutes >= LEAST then
      Channel.Say(format("missed;%d;?", minutes))
    end
  end
end

-- tells what a player had when he was here last
local function Tell(name)
  local one = All()[name]

  if not one or Channel.Here(name) then
    return
  end

  toldAt[name] = GetTime()

  local function Line(post)
    return function()
      local now = All()[name]

      -- it's its turn, and meanwhile he may be back
      if now ~= one or Channel.Here(name) then
        return nil
      end

      local head = format("held;%s;%d;", Channel.Sober(name), max(1, floor((time() - one.at) / 60)))
      local line = head .. (post and post[1] .. ";" .. Later(post[1], post[2], one.at - post[3]) or "none;?")

      return #line <= LONG and line or nil
    end
  end

  for _, post in pairs(one.posts) do
    Channel.Say(Line(post))
  end

  if not next(one.posts) then
    Channel.Say(Line())
  end
end

Channel.On("missed", function(rest)
  local minutes, now, list, left = tonumber(match(rest, "^(%d+);")), GetTime(), {}, LINES
  local others = max(1, (MooHerd:Live("T") or 1) - 1)

  for name, one in pairs(minutes and All() or {}) do
    if next(one.posts) and not Channel.Here(name) and time() - one.at <= min(KEEP, minutes * 60 + 2 * SLACK) then
      list[#list + 1] = { name, one.at }
    end
  end

  table.sort(list, function(a, b) return a[2] > b[2] end)

  for _, one in ipairs(list) do
    if left > 0 and random() * others < VOICES then
      left = left - 1
      TP.After(1 + random() * max(8, #list * 1.5), function()
        if (toldAt[one[1]] or -1) < now then
          Tell(one[1])
        end
      end)
    end
  end
end)

Channel.On("held", function(rest, sender)
  local name, minutes, word, line = match(rest, "^([^;]+);(%d+);(%a+);(.*)$")

  name, minutes = name and Channel.Unsober(name), tonumber(minutes)

  if not name or #name > 40 or find(name, "[%s%d%p%c]") or name == sender or name == TP.name or TP.realm.people[name] or minutes * 60 > KEEP or Channel.Here(name) then
    return
  end

  local at, one = time() - minutes * 60, All()[name]

  if one and one.at > at + SLACK then
    -- He was here after that. Somebody who knows it says so.
    local now = GetTime()

    TP.After(2 + 6 * random(), function()
      if (toldAt[name] or -1) < now then
        Tell(name)
      end
    end)

    return
  end

  toldAt[name] = GetTime()

  if one and one.own and one.at >= at - SLACK or since and at > since + SLACK then
    return
  elseif not one or one.at < at - SLACK then
    Clear(name)
    one = Of(name)
    one.at, one.own, one.posts = at, nil, {}
  end

  local key = Key(word, line)

  if key and Channel.Replay(word, line, name, one.at) then
    one.posts[key] = { word, line, one.at }
  end

  TP.Changed()
end)

TP.OnStart(function()
  before = tonumber(TP.realm.listened)

  for name, one in pairs(All()) do
    if type(name) ~= "string" or type(one) ~= "table" or type(one.at) ~= "number" or type(one.posts) ~= "table" or time() - one.at > KEEP or TP.realm.people[name] then
      All()[name] = nil
    else
      for key, post in pairs(one.posts) do
        if type(post) ~= "table" or not WORDS[post[1]] or type(post[2]) ~= "string" or type(post[3]) ~= "number" or
          not Channel.Replay(post[1], Later(post[1], post[2], one.at - post[3]), name, one.at) then
          one.posts[key] = nil
        end
      end
    end
  end

  TP.After(5, Sweep)
end)
