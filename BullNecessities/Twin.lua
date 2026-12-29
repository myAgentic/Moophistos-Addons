-- The standalone "Dungeon Lockout Countdown" has the same timer and the same Cowsino. In the suite its folder is a module that does nothing itself, but it makes the game read what the standalone has saved.
-- So whoever comes from there has all cowpies, clothes and debts in here, too, and finds them again there when they go back to it.

local _, BN = ...

local next, pairs, random, time, tonumber, type = next, pairs, math.random, time, tonumber, type

local NAME = "DungeonLockoutCountdown"

-- what the standalone has saved, or nil
local function Saved()
  local saved = _G[NAME .. "DB"]

  return type(saved) == "table" and saved or nil
end

-- what's really yours in a purse
local function Worth(one)
  return (tonumber(one.chips) or 0) - (tonumber(one.debt) or 0) - (tonumber(one.minted) or 0)
end

-- did anybody ever play with it?
local function Played(one)
  return one.ever or type(one.games) == "table" and next(one.games) ~= nil
end

-- twin = when the suite wrote its purse over there, with a bit of chance behind it. As soon as somebody plays with it there, that becomes from, see solo/Base.lua.
local function Take(saved)
  local other, own = BN.Till.Read(saved.casino), BN.Under(BN.db, "casino")

  if not other or other.twin and other.twin == own.twin then
    return
  end

  -- It goes on where it has gone on over there. When both were played with for themselves, the richer one wins.
  if other.from and other.from == own.twin or not Played(own) or Played(other) and Worth(other) > Worth(own) then
    BN.db.casino = BN.Copy(other)
    own, other = BN.db.casino, own
  end

  own.twin, own.from = nil, nil

  -- what's bought stays in any case
  for thing, at in pairs(type(other.wear) == "table" and other.wear or {}) do
    local wear = BN.Under(own, "wear")

    wear[thing] = wear[thing] or at
  end
end

local function Me()
  return BN.name .. "-" .. GetRealmName()
end

BN.Start(function()
  local saved = Saved()

  if not saved then
    return
  end

  Take(saved)

  local me = type(saved.characters) == "table" and saved.characters[Me()]

  -- the figure of this character
  if not BN.me.paper and type(me) == "table" and type(me.paper) == "string" then
    BN.me.paper = me.paper
  end
end)

BN.On("PLAYER_LOGOUT", function()
  if not BN.ready then
    return
  end

  local saved, casino = Saved() or IsAddOnLoaded(NAME) and {}, BN.Under(BN.db, "casino")

  casino.twin, casino.from = time() + random(9999) / 10000, nil

  if not saved then
    BN.Till.Save()
    return
  end

  -- Till.lua has just saved this one, but without the new mark
  _G[NAME .. "DB"] = saved
  BN.Till.Save()
  saved.casino = BullNecessitiesDB.casino

  local me = BN.Under(BN.Under(saved, "characters"), Me())

  me.paper, me.class = BN.me.paper, BN.class
end)
