-- One life after the other, as quickly as it goes: level and collect, offer the ashes at a Spirit Healer, who pays the contracts' bonus, end the run with Ebonhold's own skill for that, so that the contracts begin anew,
-- accept the death, spend the ashes, prestige when it's possible, and again. All of it only exists with Moophisto's own key (Bell.lua):
-- without it there's no page, no command, and nothing in here does anything.
--
-- What takes something away for good is announced with a No first, and the skill itself is a click of yours, because the game doesn't let an addon cast.

local _, BN = ...

local find, format, lower = string.find, string.format, string.lower
local max = math.max

local SKILL = "self%-execution"         -- what Ebonhold's skill is called, in small letters
local TOP = 80
local ACCEPT, PRESTIGE, REST = 4, 10, 900     -- seconds to say no to accepting the death and to the prestige, and how long a No counts
local BACK = 3                          -- seconds after coming back until the route begins
local SAFE = 12                         -- seconds after the click in which a death was that skill

local Quick = {}

BN.Quick = Quick

Quick.ROUTES = { { "bonus", "Moovelong, full bonus" }, { "fast", "Moovelong, only fast" }, { "routes", "Moo's Routes, where I am" }, { "off", "Nothing" } }

local knownKey, good                    -- the key that has been looked at, and whether it's his
local cast                              -- when you've ended a run yourself
local wasDead, backAt
local quiet = {}                        -- "accept" or "prestige" -> no question before that
local skill, skillAt = nil, -99

function Quick.Allowed()
  local key = BN.db and BN.db.bellkey

  if key ~= knownKey or good == nil then
    knownKey, good = key, BN.Bell.CanRing() and true or false
  end

  return good
end

-- is it going on?
function Quick.On()
  return BN.ready and BN.me.quick == true and Quick.Allowed() or false
end

function Quick.Set(on)
  if on and not Quick.Allowed() then
    return
  end

  BN.me.quick = on and true or nil
  BN.StopSoon("quickaccept")
  BN.StopSoon("quickprestige")
  BN.StopSoon("quickend")
  BN.LayoutPointer()

  if on and BN.opt.quickroute ~= "off" and not BN.Mode() and not UnitIsDeadOrGhost("player") then
    Quick.Route()
  end

  BN.Changed()
end

-- his red band and his sword, as long as it's on
function Quick.Dress()
  return Quick.On() and BN.SAMURAI or nil
end

-- the name of Ebonhold's skill in your spellbook, or nil
function Quick.Skill()
  if GetTime() - skillAt < 5 then
    return skill
  end

  skill, skillAt = nil, GetTime()

  local last = 0

  for tab = 1, GetNumSpellTabs() or 0 do
    local _, _, offset, count = GetSpellTabInfo(tab)

    last = max(last, (offset or 0) + (count or 0))
  end

  for slot = 1, last do
    local name = GetSpellName(slot, "spell")

    if name and find(lower(name), SKILL) then
      skill = name
      break
    end
  end

  return skill
end

-- What waits for the end of this life: ashes, shards, the contracts' bonus in percent, the ashes with it, and whether a Spirit Healer still takes an offering this week. Only he pays the bonus, the end of a run doesn't.
function Quick.Brings()
  local ashes, shards, bonus = BN.Purse.Life("ash"), BN.Purse.Life("shard"), BN.Healer.Bonus()

  return ashes, shards, bonus, ashes * (1 + bonus / 100), (BN.Healer.Offerings()) > 0
end

local function Can()
  return BN.Call(BN.Part("PrestigeService", "CanPrestige")) and true or false
end

-- Is everything done that should be done before? Returns the first thing that isn't. What has no button is only something to know, like shards that would make one more essence: that doesn't stop anybody.
function Quick.Before()
  for _, one in ipairs(BN.Prestige.Advice()) do
    if not one[1] and one[3] then
      return one
    end
  end
end

-- What's next: "accept", "prestige", "spend", "offer", "end" or "level"
function Quick.Step()
  local ashes, _, bonus, all, offers = Quick.Brings()

  if UnitIsDeadOrGhost("player") then
    return "accept"
  elseif Can() then
    return Quick.Before() and "spend" or "prestige"
  elseif BN.me.quickpaid then
    -- he has paid, so there's nothing left to wait for
    return "end"
  elseif bonus >= BN.opt.quickbonus and all >= BN.opt.quickashes and (UnitLevel("player") >= TOP or BN.opt.quickearly) then
    return offers and ashes > 0 and bonus > 0 and "offer" or "end"
  elseif (BN.Tree.Purse() or 0) > 0 and ashes == 0 then
    return "spend"
  end

  return "level"
end

-- Off you go

function Quick.Route()
  local way = BN.opt.quickroute

  if way == "bonus" or way == "fast" then
    BN.me.way = way
    BN.Level.Begin()
  elseif way == "routes" then
    BN.Routes.Begin()
  end
end

-- to a Spirit Healer with the ashes, Moovelong knows the way
function Quick.Offer()
  if not BN.Level.On() then
    BN.Level.Begin()
  end

  BN.Level.offering = true
  BN.Changed()
end

function Quick.Accept()
  if UnitIsDeadOrGhost("player") then
    BN.StopSoon("quickaccept")
    BN.Call(BN.Part("PlayerRunService", "AcceptDeath"), "")
    BN.Changed()
  end
end

-- Back at level 1 after a death: shall it be a prestige now? A small window asks that, see ViewQuick.lua. It comes when it's really possible, and that can take a while, because the server counts what the last run has
-- brought first. (Moophisto, December 31, 2026.) So the server gets asked for it every few seconds until then.
local EVERY, YOUNG = 4, 10              -- seconds between two of those, and from this level on nobody waits for it any more
local SURE = 7                          -- so many seconds after the last ashes have come it's clear whether there's a prestige
local askedAt = -99

-- does it begin by itself?
local function ByItself()
  return Quick.On() and BN.opt.quickprestige and (quiet.prestige or 0) < GetTime() and not Quick.Before()
end

-- What the skill tree has to wait for, see Regrow.lua: a prestige takes everything that isn't lasting, so there's nothing to rebuild before it. since: when the last ashes have come.
function Quick.Holds(since)
  if not Quick.Allowed() or not BN.me.quickback or not BN.opt.quickask and not ByItself() then
    return false
  end

  return Can() or GetTime() - since < SURE
end

-- What isn't spent goes into what stays first, and then it's done.
function Quick.Now()
  BN.Regrow.Before(function()
    if Can() and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") then
      BN.me.quickback = nil
      BN.Call(BN.Part("PrestigeService", "DoPrestige"))
    end

    BN.Changed()
  end)
end

-- not in this life any more
function Quick.NotNow()
  BN.me.quickback = nil
  BN.Changed()
end

-- once a second, also when the quick prestige isn't on
local function Back()
  local level, was = UnitLevel("player") or 0, BN.me.quicklast

  if level < 1 then
    return
  end

  BN.me.quicklast = level

  if was and level < was then
    BN.me.quickback = true
    askedAt = -99
  elseif level >= YOUNG then
    BN.me.quickback = nil
  end

  local waits = BN.me.quickback and (BN.opt.quickask or BN.opt.quickprestige) and not UnitIsDeadOrGhost("player") and not UnitAffectingCombat("player")
  local ready = waits and Can()

  if waits then
    BN.Tree.Wake()
  end

  if waits and not ready and GetTime() - askedAt >= EVERY then
    askedAt = GetTime()
    BN.Call(BN.Part("PrestigeService", "RequestPrestigeData"))
  end

  -- when it goes by itself, the bar with the ten seconds is enough. And it can only say what comes before it when the tree can be read.
  Quick.Window(ready and BN.opt.quickask and not BN.Tree.Waking() and not ByItself() and not BN.Regrow.Busy())
end

-- what the click on the skill does. Nothing during a fight, the skill doesn't work there.
function Quick.Macro()
  local name = Quick.Skill()

  return name and not UnitIsDeadOrGhost("player") and not UnitAffectingCombat("player") and "/cast " .. name or nil
end

function Quick.Clicked()
  cast = GetTime()
end

local function No(what)
  return function()
    quiet[what] = GetTime() + REST
    BN.Say("I ask again in fifteen minutes.")
  end
end

-- A Spirit Healer has paid: one offering less this week, and the ashes are gone. A new run forgets it.
local before

local function Paid()
  local left, ashes = BN.Healer.Offerings()

  if before and left < before.left and ashes < before.ashes then
    BN.me.quickpaid = before.ashes * (1 + before.bonus / 100)
  elseif BN.me.quickpaid and UnitLevel("player") < (BN.me.quicklevel or 0) then
    BN.me.quickpaid = nil
  end

  BN.me.quicklevel = UnitLevel("player")
  before = { left = left, ashes = ashes, bonus = BN.Healer.Bonus() }
end

-- once a second
local function Look()
  if not Quick.On() then
    return
  end

  local dead, now = UnitIsDeadOrGhost("player") and true or false, GetTime()

  if BN.Healer.Ready() then
    Paid()
  end

  -- back from the dead, wherever that is: on to the next one
  if wasDead and not dead then
    backAt = now + BACK
  end

  wasDead = dead

  if backAt and now >= backAt and not dead and not UnitAffectingCombat("player") then
    backAt = nil

    if not BN.Mode() then
      Quick.Route()
    end
  end

  -- your own click has ended the run, so the rest of it goes by itself
  if dead and BN.opt.quickaccept and cast and now - cast < 120 and (quiet.accept or 0) < now and not BN.HasSoon("quickaccept") then
    -- on the Fresh server your gear stays on (Moophisto, December 31), so your bags don't matter
    BN.Soon({ key = "quickaccept", seconds = ACCEPT, text = "Accept the death", why = "back to level 1, and the contracts begin anew", run = Quick.Accept, stop = No("accept") })
  elseif not dead then
    BN.StopSoon("quickaccept")
  end

  local step = Quick.Step()
  local calm = not dead and not UnitAffectingCombat("player") and not IsInInstance()

  if step == "prestige" and calm and BN.opt.quickprestige and (quiet.prestige or 0) < now and not BN.Regrow.Busy() then
    if not BN.HasSoon("quickprestige") then
      BN.Soon({ key = "quickprestige", seconds = PRESTIGE, text = "Prestige", why = "all ashes and the skill tree of all your characters go", run = Quick.Now, stop = function()
        -- that's a no for this life, so the skill tree can be rebuilt, and nothing asks once more
        No("prestige")()
        Quick.NotNow()
      end })
    end
  else
    BN.StopSoon("quickprestige")
  end

  if step == "end" and calm and Quick.Skill() and (quiet["end"] or 0) < now then
    if not BN.HasSoon("quickend") then
      BN.Soon({ key = "quickend", click = true, lazy = 3600, text = "End this run?", why = BN.me.quickpaid and format("it has brought %s ashes", BN.Short(BN.me.quickpaid)) or "the contracts begin anew", macro = Quick.Macro, clicked = Quick.Clicked, run = function() end, stop = No("end") })
    end
  else
    BN.StopSoon("quickend")
  end
end

-- The show: whoever ends a run, he draws his sword. Either he swings it so hard that he ends up flat on his face, or a bamboo pole pays for it. See ViewQuick.lua.

local function IsIt(name)
  return type(name) == "string" and find(lower(name), SKILL) ~= nil
end

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, name)
  if unit == "player" and Quick.Allowed() and IsIt(name) then
    local all = (BN.me.quickpaid or 0) + (Quick.Brings())

    cast = GetTime()
    Quick.Play(BN.name, UnitLevel("player"), all > 0 and format("It has brought %s ashes", BN.Short(all)) or nil)
  end
end)

BN.Log(function(_, _, source, name, _, _, _, _, _, spell)
  if IsIt(spell) and source ~= UnitGUID("player") and Quick.Allowed() and BN.opt.quickothers then
    Quick.Play(name, name and UnitLevel(name) or 0)
  end
end, "SPELL_CAST_SUCCESS")

BN.Start(function()
  BN.Every(1, function()
    if Quick.Allowed() then
      BN.Safe(Back)
    end

    Look()
  end)
end)
