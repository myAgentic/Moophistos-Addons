-- The raid lockouts of all your characters. On Ebonhold raids have no ID: everybody can go along with any group at any time, but a character only gets the loot of each boss once a week, until Tuesday,
-- 3:00 in the morning, UTC. The server says which bosses the character that you play has had: at login, after each boss, and when it's asked. That's kept for each of them, so that every other one can
-- look it up. The page is in PageRaids.lua.

local _, BN = ...

local gmatch = string.gmatch

local WEEK = 604800
local TUESDAY = 5 * 86400 + 3 * 3600    -- the first Tuesday, 3:00, that computers know of, in the seconds that they count
local TOP = 80
local CALM = 10                         -- seconds between two questions to the server
local HEARD = "1292"                    -- the number of the server's message

local Week = { TOP = TOP }

BN.Week = Week

local asked = -99
local early                             -- it came before what's saved was there

-- When everything is open again, in the seconds that computers count
function Week.Reset()
  return time() + WEEK - (time() - TUESDAY) % WEEK
end

local function Realm()
  return GetRealmName() or ""
end

-- what's known of the character that you play
local function Mine()
  local all = BN.Under(BN.db, "raids")
  local key = Realm() .. "/" .. BN.name

  if type(all[key]) ~= "table" then
    all[key] = {}
  end

  local me = all[key]

  me.name, me.class, me.realm, me.level = BN.name, BN.class, Realm(), UnitLevel("player")
  me.locks = type(me.locks) == "table" and me.locks or {}

  return me
end

-- "673:431999;677:431999": the bosses that have been looted this week, by the game's numbers, and the seconds until they count again. Nothing at all: none of them.
local function Hear(text)
  if not BN.ready then
    early = text

    return
  end

  local me = Mine()

  me.at, me.locks = time(), {}

  for boss, seconds in gmatch(text, "(%d+):(%d+)") do
    me.locks[tonumber(boss)] = time() + tonumber(seconds)
  end

  BN.Changed()
end

BN.Hear(HEARD, Hear)

-- the raids as Ebonhold's own addon lists them, the best gear first: { name, title = in your language, gear = item level, release, bosses = { { id, name }, ... } }
local raids

local function All()
  local data = BN.Part("RaidLockoutData")

  if raids and #raids > 0 or type(data) ~= "table" then
    return raids or {}
  end

  raids = {}

  for index, one in ipairs(data) do
    if type(one) == "table" and type(one.name) == "string" and type(one.bosses) == "table" and one.bosses[1] then
      raids[#raids + 1] = { name = one.name, title = BN.Theirs(one.name), gear = tonumber(one.ilvl), release = tonumber(one.release), bosses = one.bosses, place = index }
    end
  end

  table.sort(raids, function(a, b)
    if (a.gear or 0) ~= (b.gear or 0) then
      return (a.gear or 0) > (b.gear or 0)
    end

    return a.place < b.place
  end)

  return raids
end

-- how far the server's raids are open, or nil when it hasn't said that yet
local function Release()
  return tonumber(BN.Call(BN.Part("RaidFinder", "GetRelease")) or nil)
end

Week.Release = Release

-- How a character stands with a raid: how many of its bosses are done this week, how many there are
function Week.Count(who, raid)
  local done = 0

  for _, boss in ipairs(raid.bosses) do
    done = done + (Week.Done(who, boss.id) and 1 or 0)
  end

  return done, #raid.bosses
end

-- has this character had the loot of this boss this week?
function Week.Done(who, boss)
  return (who.locks[boss] or 0) > time()
end

-- A raid by its name, as the server says it. nil when Ebonhold's list doesn't have it.
function Week.Raid(name)
  for _, raid in ipairs(name and All() or {}) do
    if BN.Plain(raid.name) == BN.Plain(name) then
      return raid
    end
  end
end

-- The same as Week.Count for the character that you play. nil when the server hasn't said anything since login.
function Week.Own(raid)
  if Week.Known() then
    return Week.Count(Mine(), raid)
  end
end

-- How many seconds the loot of a boss is locked for the character that you play. nil when it isn't, or when nobody knows him.
function Week.Left(place, boss)
  for _, one in ipairs((Week.Raid(place) or {}).bosses or {}) do
    if BN.Plain(one.name) == BN.Plain(boss) then
      local left = (Mine().locks[one.id] or 0) - time()

      return left > 0 and left or nil
    end
  end
end

-- The characters of this realm that can raid, or have. The one that you play comes first, and for the others it's level and name.
function Week.People()
  local list = {}

  for key, one in pairs(BN.Under(BN.db, "raids")) do
    if type(one) == "table" and one.name and one.realm == Realm() and type(one.locks) == "table" then
      local some

      for boss, ends in pairs(one.locks) do
        if type(ends) ~= "number" or ends <= time() then
          one.locks[boss] = nil
        else
          some = true
        end
      end

      if some or (one.level or 0) >= TOP then
        one.key, one.me = key, one.name == BN.name
        list[#list + 1] = one
      end
    end
  end

  table.sort(list, function(a, b)
    if a.me ~= b.me then
      return a.me
    elseif (a.level or 0) ~= (b.level or 0) then
      return (a.level or 0) > (b.level or 0)
    end

    return a.name < b.name
  end)

  return list
end

-- the raids that are open on the server, and those that somebody of yours has a boss of
function Week.Raids()
  local list, people, release = {}, Week.People(), Release()

  for _, raid in ipairs(All()) do
    local some = raid.release and raid.release <= (release or 1)

    for _, who in ipairs(people) do
      some = some or Week.Count(who, raid) > 0
    end

    if some then
      list[#list + 1] = raid
    end
  end

  return list
end

-- a deleted character goes off the list. When it still exists it's back at its next login.
function Week.Forget(who)
  BN.Under(BN.db, "raids")[who.key] = nil
  BN.Changed()
end

-- the server says it again, and how far its raids are open
function Week.Ask()
  if GetTime() - asked < CALM then
    return
  end

  asked = GetTime()

  if RequestRaidInfo then
    RequestRaidInfo()
  end

  if not Release() and BN.Part("CS", "REQUEST_RAID_FINDER_DATA") then
    BN.Call(BN.Part("sendToServer"), BN.Part("CS", "REQUEST_RAID_FINDER_DATA"), "")
  end
end

-- has the server said it for the character that you play since login?
function Week.Known()
  return Mine().at ~= nil
end

BN.Start(function()
  -- the small addon with only the timer has its own list. What only that one knows comes along.
  local other = _G["DungeonLockout" .. "CountdownDB"]
  local own, theirs = BN.Under(BN.db, "raids"), type(other) == "table" and other ~= BN.db and other.raids

  for key, one in pairs(type(theirs) == "table" and theirs or {}) do
    if type(one) == "table" and one.name and type(one.locks) == "table" and (tonumber(one.at) or 0) > (type(own[key]) == "table" and tonumber(own[key].at) or 0) then
      own[key] = one
    end
  end

  Mine()

  if early then
    Hear(early)
    early = nil
  end

  BN.After(8, function()
    if UnitLevel("player") >= TOP and not Week.Known() then
      Week.Ask()
    end
  end)
end)
