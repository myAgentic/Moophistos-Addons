-- Your Torment level: reading it, and switching it. Both go through Ebonhold's own addon, ProjectEbonhold, which talks to the
-- server. Level 1 is Normal, 2 is Torment I, and so on.
--
-- The server only lets you switch in the open world, out of a fight, and in an inn or a capital city (up to level 10
-- everywhere). And it only groups players who are on the same level, so whoever wants to join a group may have to switch first.

local _, FF = ...

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local LAST = 255                        -- Torment CCLIV, the last one of all. From XI on they're for dungeons and raids.
local ASK_AGAIN = 10                    -- seconds between two questions to the server
local PATIENCE = 900                    -- seconds that a switch waits for you to reach an inn

local askedAt = -ASK_AGAIN
local plan                              -- what waits for a switch: { tier, what, run, ends, tried }

local function Me()
  return UnitName("player") .. "-" .. GetRealmName()
end

-- nil where the game runs without Ebonhold's addon, or with a very old one
local function Service()
  local main = _G.ProjectEbonhold
  local service = type(main) == "table" and main.HardmodeService

  return type(service) == "table" and type(service.GetCurrentDifficulty) == "function" and service or nil
end

function FF.HasTorment()
  return Service() ~= nil
end

function FF.TierName(tier)
  return MooLadder.Name(tier)
end

-- Ebonhold's own table: what each level brings
local function Table()
  local main = Service() and _G.ProjectEbonhold

  return main and type(main.TormentTierData) == "table" and main.TormentTierData or {}
end

-- the last level that there is
function FF.TopTier()
  local count = #Table()

  return max(2, min(LAST, count > 1 and count or LAST))
end

function FF.TierBrings(tier)
  local lines = MooLadder.Brings(tier, Table()[tier])

  lines[#lines + 1] = tier <= 1 and "The world bosses of the event are only there in Normal." or nil

  return lines
end

-- your level, or nil while it isn't known. After a /reload it takes the server a moment to say it again.
function FF.Tier()
  local service = Service()

  if not service then
    return nil
  end

  if service.IsDifficultyKnown and not service.IsDifficultyKnown() then
    if service.RequestHardmodeData and GetTime() - askedAt >= ASK_AGAIN then
      askedAt = GetTime()
      service.RequestHardmodeData()
    end

    return nil
  end

  return tonumber(service.GetCurrentDifficulty()) or nil
end

-- why it can't be this level for you at all, or nil
function FF.TierLocked(tier)
  local service = Service()

  if not service or tier <= 1 or tier == FF.Tier() then
    return nil
  end

  local run = _G.EbonholdPlayerRunData

  if type(run) == "table" and run.hasReachedMaxLevel == false then
    return "Torment opens once one of your characters is level 80."
  elseif service.IsTierUnlocked and not service.IsTierUnlocked(tier) then
    local needs = service.GetAchievementName and service.GetAchievementName(tier) or ""

    return needs ~= "" and format("Not unlocked yet, it needs the achievement %s.", needs) or "Not unlocked yet."
  end

  return nil
end

-- why you can't switch right now, or nil. The second one is true when all it takes is to go to an inn.
function FF.TierBlocked()
  if not Service() then
    return "Ebonhold's own addon isn't loaded, so this one can't switch your Torment."
  elseif IsInInstance() then
    return "You can't switch in a dungeon or raid."
  elseif UnitAffectingCombat("player") then
    return "You can't switch during a fight."
  elseif UnitLevel("player") > 10 and not IsResting() then
    return "You can only switch in an inn or a capital city.", true
  end

  return nil
end

-- asks the server to switch; returns false and why not
function FF.SetTier(tier)
  local now = FF.Tier()
  local why = FF.TierLocked(tier) or FF.TierBlocked()

  if why then
    return false, why
  elseif now == tier then
    return false, format("You are in %s already.", FF.TierName(tier))
  end

  -- the way back after a boss
  if now then
    FF.db.tiers[Me()] = now
  end

  Service().SetDifficulty(tier)

  return true
end

-- the level you were on before the last switch
function FF.LastTier()
  local last = FF.db.tiers[Me()]

  return last and last ~= FF.Tier() and last <= FF.TopTier() and last or nil
end

-- /fv torment, /fv torment 3, /fv torment normal: without a number it goes back and forth
function FF.TormentCommand(rest)
  local now = FF.Tier()
  local wanted

  if rest == "" then
    wanted = now and now > 1 and 1 or FF.LastTier()
  else
    wanted = MooLadder.Read(rest)
  end

  if not Service() then
    FF.Say(FF.TierBlocked())
  elseif not wanted or wanted < 1 or wanted > FF.TopTier() then
    FF.Say("you are in %s. /fv torment 2 switches to Torment II, /fv torment normal to Normal.", FF.TierName(now))
  else
    local done, why = FF.SetTier(wanted)

    FF.Say(done and "switching to %s." or "%s", done and FF.TierName(wanted) or why)
  end
end

-- Does something as soon as you are on that level, and switches by itself once you are where that works. what: "ask Anna".
-- run gets to know how it ended: true, or false when you took too long.
function FF.AfterSwitch(tier, what, run)
  plan = { tier = tier, what = what, run = run, ends = GetTime() + PATIENCE, tried = -ASK_AGAIN }
  FF.TormentTick()
end

-- Your click in the list with all levels. It happens at once, or as soon as you're somewhere where it works.
function FF.PickTier(tier)
  local now, locked = FF.Tier(), FF.TierLocked(tier)
  local blocked, inn = FF.TierBlocked()

  if tier == now then
    FF.DropPlan()
  elseif locked then
    FF.Say("%s", locked)
  elseif not Service() then
    FF.Say("%s", blocked)
  elseif blocked then
    FF.Say("%s Switching to %s as soon as %s.", blocked, FF.TierName(tier), inn and "you're in one" or "it works")
    FF.AfterSwitch(tier, nil, function(done)
      if not done then
        FF.Say("that took too long, so you stay in %s.", FF.TierName(FF.Tier()))
      end
    end)
  else
    plan = nil
    FF.SetTier(tier)
    FF.Say("switching to %s.", FF.TierName(tier))
  end
end

function FF.DropPlan(quiet)
  if plan and not quiet then
    FF.Say(plan.what and "no longer waiting to %s." or "you stay in %s.", plan.what or FF.TierName(FF.Tier()))
  end

  plan = nil
end

-- what is waiting for a switch, in words
function FF.Plan()
  if not plan then
    return nil
  end

  local blocked, inn = FF.TierBlocked()

  if not plan.what then
    return blocked and format("Waiting to switch to %s%s.", FF.TierName(plan.tier), inn and ", in any inn or city" or "")
      or format("Switching to %s.", FF.TierName(plan.tier))
  end

  return blocked and format("Waiting to switch to %s and %s.", FF.TierName(plan.tier), plan.what)
    or format("Switching to %s to %s.", FF.TierName(plan.tier), plan.what)
end

-- once a second, see Core.lua
function FF.TormentTick()
  if not plan then
    return
  end

  local now, current = GetTime(), plan

  if FF.Tier() == plan.tier then
    plan = nil
    current.run(true)
  elseif now > plan.ends then
    plan = nil
    current.run(false)
  elseif now - plan.tried >= ASK_AGAIN and not FF.TierBlocked() then
    plan.tried = now
    FF.SetTier(plan.tier)
  end
end
