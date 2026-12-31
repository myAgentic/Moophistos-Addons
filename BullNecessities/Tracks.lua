-- What the minimap shows: the game only finds one kind of thing at a time, herbs or ore or fish. So the ones that you know take turns by themselves (Moophisto's order, December 30, 2026), the more often the
-- faster you move. Each turn is a spell with the global cooldown, so it waits whenever that would be in your way: in a fight, with an enemy in front of you, while you cast, eat, sneak or aim.

local _, BN = ...

local max, min = math.max, math.min

local Tracks = {}

BN.Tracks = Tracks

-- the spells that find things for a profession: option, spell
local FINDS = { { "trackherb", 2383 }, { "trackore", 2580 }, { "trackfish", 43308 }, { "trackchest", 2481 } }
local SLOW, FAST = 5, 1.6               -- seconds for each: standing around, and the least that the game's cooldown allows
local FAR = 42                          -- in between: so many yards
local AFTER = 2.5                       -- seconds of peace after a spell of yours, or after a fight
local EATS = { 433, 430, 43180, 44166 } -- what's on somebody who eats or drinks
local FAILS = 4                         -- so often in a row it didn't work: then it stops until the next login

local turnAt, busyAt, fails = -99, -99, 0
local wanted                            -- the name of the one that it has switched to
local paused = false                    -- you've picked something else yourself, so it stays
local eats

-- all that this character can find: { index, name, icon, on, spell = it's a skill of yours }
function Tracks.List()
  local list = {}

  for index = 1, GetNumTrackingTypes and GetNumTrackingTypes() or 0 do
    local name, icon, on, kind = GetTrackingInfo(index)

    if name then
      list[#list + 1] = { index = index, name = name, icon = icon, on = on and true or false, spell = kind == "spell" }
    end
  end

  return list
end

-- the names of those for professions -> the option that belongs to it
local function Finds()
  local names = {}

  for _, one in ipairs(FINDS) do
    local name = GetSpellInfo(one[2])

    if name then
      names[name] = one[1]
    end
  end

  return names
end

-- those of them that you know, and that are ticked: { one of the list, ... }, and all that you know: { option, name }
function Tracks.Mine()
  local names, mine, all = Finds(), {}, {}

  for _, one in ipairs(Tracks.List()) do
    local option = names[one.name]

    if option then
      all[#all + 1] = { option, one.name }

      if BN.opt[option] then
        mine[#mine + 1] = one
      end
    end
  end

  return mine, all
end

-- the one that's on: its name and picture, or nil
function Tracks.Now()
  for _, one in ipairs(Tracks.List()) do
    if one.on then
      return one.name, one.icon, one.spell
    end
  end
end

-- your own choice. One for a profession lets it take turns, everything else stays until you pick another one. nil: none.
function Tracks.Pick(index)
  local names = Finds()
  local one

  for _, other in ipairs(Tracks.List()) do
    one = other.index == index and other or one
  end

  paused = not (one and names[one.name])
  wanted, turnAt = one and one.name or nil, GetTime()
  SetTracking(index)
  BN.Changed()
end

function Tracks.Paused()
  return paused
end

-- how many seconds each one has right now
function Tracks.Pace()
  local own = tonumber(BN.opt.trackpace)

  if own then
    return max(FAST, own)
  end

  local speed = GetUnitSpeed and GetUnitSpeed("player") or 0

  return speed < 1 and SLOW or max(FAST, min(SLOW - 1, FAR / speed))
end

local function Eating()
  if not eats then
    eats = {}

    for _, id in ipairs(EATS) do
      eats[GetSpellInfo(id) or "?"] = true
    end
  end

  for index = 1, 40 do
    local name = UnitBuff("player", index)

    if not name then
      return false
    elseif eats[name] then
      return true
    end
  end
end

-- would it be in your way right now?
local function Busy()
  return UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") or IsStealthed() or UnitCastingInfo("player") or UnitChannelInfo("player") or SpellIsTargeting()
    or CursorHasItem() or CursorHasSpell() or LootFrame and LootFrame:IsShown() or UnitCanAttack("player", "target") and not UnitIsDead("target") or IsResting() or GetTime() - busyAt < AFTER or Eating()
end

local function Turn()
  if not BN.opt.trackturns or not SetTracking or paused or fails >= FAILS or GetTime() - turnAt < FAST or GetTime() - turnAt < Tracks.Pace() or Busy() then
    return
  end

  local mine, names, now = Tracks.Mine(), Finds(), Tracks.Now()

  -- nothing to find, or something else is on that you've picked in the game's own list
  if not mine[1] or now and not names[now] then
    turnAt = GetTime()
    return
  end

  local at

  for index, one in ipairs(mine) do
    at = one.name == now and index or at
  end

  if at and #mine == 1 then
    return
  end

  local next = mine[(at or 0) % #mine + 1]
  local start, long = GetSpellCooldown(next.name)

  if (start or 0) > 0 and (long or 0) > 0 then
    return
  end

  -- the last one never came on
  fails = wanted and wanted ~= now and fails + 1 or 0
  wanted, turnAt = next.name, GetTime()
  SetTracking(next.index)
end

-- the list for a button: { index, name, tip, on }
function Tracks.Menu()
  local list = {}
  local mine, all = Tracks.Mine()

  for _, one in ipairs(Tracks.List()) do
    list[#list + 1] = { one.index, one.name, nil, one.on }
  end

  list[#list + 1] = { 0, "None" }

  if #all > 1 then
    list[#list + 1] = { -1, "Take turns by themselves", "Herbs, ore and fish: the game only finds one kind at a time. The ones that you know take turns, the more often the faster you move.", BN.opt.trackturns and not paused }
  end

  return list, #mine
end

function Tracks.Chosen(index)
  if index == -1 then
    BN.opt.trackturns = paused or not BN.opt.trackturns
    paused, fails, wanted = false, 0, nil

    local mine, now = Tracks.Mine(), Tracks.Now()

    -- something else is on, so the first one takes its place
    if BN.opt.trackturns and mine[1] and now and not Finds()[now] then
      Tracks.Pick(mine[1].index)
    end
  elseif index == 0 then
    Tracks.Pick(nil)
  else
    Tracks.Pick(index)
  end

  BN.Changed()
end

BN.On("PLAYER_REGEN_ENABLED", function() busyAt = GetTime() end)
BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
  if unit == "player" and spell and not Finds()[spell] then
    busyAt = GetTime()
  end
end)
BN.On("MINIMAP_UPDATE_TRACKING", function() BN.Changed() end)

BN.Start(function()
  BN.Every(0.3, Turn)
  -- once, for everybody who has more than one of them
  BN.After(30, function()
    local mine = Tracks.Mine()

    if #mine > 1 and BN.opt.trackturns and not BN.db.tracktold then
      BN.db.tracktold = true
      BN.Say("%s and the others take turns on your minimap now, so you find all of it. /bull track switches that off.", mine[1].name)
    end
  end)
end)
