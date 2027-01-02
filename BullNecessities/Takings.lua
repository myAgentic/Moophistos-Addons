-- What pays how much: the ashes, shards, orbs and gold that a character gets out of dungeons, raids, Demonic Portals, the call board and the open world, and the time that it took. That's how Moo's Goals can say
-- which way is the best one with your own numbers, and not with somebody else's. Each way has a line for each Torment in the character's file. You get stronger all the time, so after some hours the older half
-- of a line counts only half.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local match = string.match

local LOOK = 1                          -- seconds between two looks
local LATE = 90                         -- what comes so long after you've left a place still belongs to it
local SALE = 1800                       -- and what a vendor pays for it, so long
local LONG = 14400                      -- with more seconds than that on a line the old ones count half
local GONE = 30 * 86400                 -- a line that nothing was added to for so long goes
local AGAIN = 60                        -- whoever has been out of a dungeon for so long begins another run
local SHORT = 120                       -- so many seconds on the way from one place to the next don't count as a place
local SURE, RUNS = 900, 3               -- so many seconds or so many runs until it says a number
local HOUR, MOST, WALK = 3600, 10, 40   -- ten dungeons an hour at level 80, and so many seconds from one to the next
local BANK = 1000000                    -- a hundred gold: whole pieces of gold from there on come out of a bank, nobody has earned them
local WHAT = { "ash", "shard", "orb", "gold" }

local Takings = { WAYS = { "dungeon", "raid", "portal", "board", "world" } }

BN.Takings = Takings

local here                              -- { way, name, line } where you are, or nil in a city
local before, beforeAt                  -- the last place where you've earned something, and when you've left it
local left                              -- the last dungeon or raid: { way, name, torment, at = when you've left it }
local last                              -- what you had at the last look
local lookedAt = 0
local shut = {}                         -- open windows that give gold which nobody has earned: the mail, a trade, a bank
local vendor                            -- a vendor's window is open

local function Store()
  return BN.Under(BN.me, "takings")
end

-- the line of a way on the Torment that you're on
local function Line(way)
  local key = way .. ";" .. BN.Setups.Torment()
  local store = Store()
  local line = type(store[key]) == "table" and store[key] or { sec = 0, runs = 0 }

  store[key], line.at = line, time()

  return line
end

-- which way it is that you're on right now, and the name of the place
local function Where()
  local inside, kind = IsInInstance()

  if kind == "party" then
    return "dungeon", GetRealZoneText() or ""
  elseif kind == "raid" then
    return "raid", GetRealZoneText() or ""
  elseif inside then
    return nil
  elseif BN.Portals.On() or BN.Portals.Fight() then
    return "portal", ""
  elseif BN.Routes.On() then
    return "board", ""
  elseif not IsResting() then
    return "world", ""
  end
end

local function Have()
  local run = BN.Run()

  return { ash = tonumber(run.soulPoints), shard = tonumber(run.soulShards), orb = BN.Echoes.Orbs(), gold = GetMoney() }
end

-- was it earned?
local function Earned(what, much)
  return what ~= "gold" or vendor or not next(shut) and not (much >= BANK and much % 10000 == 0)
end

local function Look()
  if not BN.me or UnitLevel("player") < 1 then
    return
  end

  local now = GetTime()
  local passed = min(now - lookedAt, 5)
  local way, name = Where()
  local torment = BN.Setups.Torment()

  lookedAt = now

  if (here and here.way) ~= way or here and (here.name ~= name or here.torment ~= torment) then
    local deep = here and (here.way == "dungeon" or here.way == "raid")

    if here and (here.way ~= "world" or now - here.since > SHORT) then
      before, beforeAt = here, now
    end

    left = deep and { way = here.way, name = here.name, torment = here.torment, at = now } or left
    here = way and { way = way, name = name, torment = torment, line = Line(way), since = now } or nil

    -- another run, and not the way back to where you've just died
    if here and (way == "dungeon" or way == "raid") and not (left and left.way == way and left.name == name and left.torment == torment and now - left.at < AGAIN) then
      here.line.runs = here.line.runs + 1
    end
  end

  if here and not UnitIsAFK("player") then
    here.line.sec, here.line.at = here.line.sec + passed, time()
  end

  local have = Have()

  for _, what in ipairs(WHAT) do
    local much = have[what] and last and last[what] and have[what] - last[what] or 0

    -- what has just been left behind still pays, and a vendor even later. Everything else belongs to the place where you are.
    local to = before and now - beforeAt < LATE and (before.way == "dungeon" or before.way == "raid") and before or here or before and now - beforeAt < (what == "gold" and vendor and SALE or LATE) and before or nil

    if much > 0 and to and Earned(what, much) then
      to.line[what] = (to.line[what] or 0) + much
    end
  end

  last = have

  if here and here.line.sec > LONG then
    for key, value in pairs(here.line) do
      here.line[key] = key ~= "at" and value / 2 or value
    end
  end
end

-- What a line pays in an hour, or nil as long as nobody can say it yet. At level 80 there are only ten dungeons an hour, however quick you are.
local function Rate(way, line, what)
  local much = tonumber(line[what]) or 0
  local runs = tonumber(line.runs) or 0

  if (tonumber(line.sec) or 0) < SURE and not (way == "dungeon" and runs >= RUNS and line.sec > 0) then
    return nil
  elseif way == "dungeon" and runs > 0 then
    local each = line.sec / runs + WALK

    return much / runs * min(UnitLevel("player") >= BN.Hour.TOP and MOST or HOUR, HOUR / each)
  end

  return much / line.sec * HOUR
end

-- The best that a way has paid you: how much in an hour, on which Torment, and how long that was measured in seconds and in runs. nil when nothing is known.
function Takings.Best(way, what)
  local best, on, sec, runs

  for key, line in pairs(BN.me and Store() or {}) do
    local one, torment = match(key, "^(%a+);(%d+)$")
    local rate = one == way and type(line) == "table" and Rate(way, line, what)

    if rate and rate > 0 and rate > (best or 0) then
      best, on, sec, runs = rate, tonumber(torment), line.sec, line.runs
    end
  end

  return best, on, sec, runs
end

-- How long it takes to earn so much, the best way that you've measured so far: seconds, and which way that is. nil when nothing is known.
function Takings.Time(much, what)
  local best, by

  for _, way in ipairs(Takings.WAYS) do
    local rate = Takings.Best(way, what)

    if rate and rate > (best or 0) then
      best, by = rate, way
    end
  end

  return best and much / best * HOUR, by
end

-- "1.2M an hour", with the Torment that it was on, and only the number
function Takings.Words(way, what)
  local rate, torment = Takings.Best(way, what)

  if not rate then
    return nil
  end

  local much = what == "gold" and BN.Money(floor(rate / 10000 + 0.5) * 10000) or BN.Number(rate >= 100000 and floor(rate / 1000 + 0.5) * 1000 or rate >= 1000 and floor(rate / 10 + 0.5) * 10 or floor(rate + 0.5))

  return BN.Speak("%s an hour", much), torment and torment > 0 and "Torment " .. MooLadder.Roman(torment) or BN.Tongue("Normal"), much
end

function Takings.Clear()
  if BN.me then
    BN.me.takings = {}
  end

  here, before, left = nil, nil, nil
end

-- for tests
function Takings.Inside()
  return { look = Look, here = function() return here end, store = Store, shut = shut }
end

for name, events in pairs({ mail = { "MAIL_SHOW", "MAIL_CLOSED" }, trade = { "TRADE_SHOW", "TRADE_CLOSED" }, bank = { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, guild = { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" } }) do
  BN.On(events[1], function()
    -- what came until now was earned
    BN.Safe(Look)
    shut[name] = true
  end)
  BN.On(events[2], function()
    -- the gold of the last click comes a bit later
    BN.After(2, function()
      BN.Safe(Look)
      shut[name] = nil
    end)
  end)
end

BN.On("MERCHANT_SHOW", function()
  BN.Safe(Look)
  vendor = true
end)

BN.On("MERCHANT_CLOSED", function()
  BN.After(1, function()
    BN.Safe(Look)
    vendor = nil
  end)
end)

BN.Start(function()
  lookedAt = GetTime()

  for key, line in pairs(Store()) do
    if type(key) ~= "string" or type(line) ~= "table" or type(line.sec) ~= "number" or type(line.runs) ~= "number" or time() - (tonumber(line.at) or 0) > GONE then
      Store()[key] = nil
    end
  end

  BN.Every(LOOK, function() BN.Safe(Look) end)
end)
