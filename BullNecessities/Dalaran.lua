-- One key that takes you to Dalaran, with its waystone: Ctrl-T, as long as that one does nothing else for you. The game's own list of keys has room for any other one.

local _, BN = ...
local CreateFrame = MooSize.Frame

local GetTime, InCombatLockdown = GetTime, InCombatLockdown

local KEY, COMMAND = "CTRL-T", "BULLNECESSITIES_DALARAN"
local STONE = 310                       -- its waystone

local Dalaran = {}

BN.Dalaran = Dalaran

local owner = CreateFrame("Frame")
local given = false                     -- does the key belong to it right now?

-- what the key does for you without this addon, in the game's words, or nil when that's nothing
function Dalaran.Other()
  local action = GetBindingAction(KEY)

  if action and action ~= "" and action ~= COMMAND then
    return _G["BINDING_NAME_" .. action] or action
  end
end

-- Nobody has said anything about it: then it takes the key when it's free, and leaves it alone when it isn't.
function Dalaran.On()
  if BN.opt.dalaran == "auto" then
    return not Dalaran.Other()
  end

  return BN.opt.dalaran == "yes"
end

-- The key only belongs to it as long as the addon is there. What you've chosen for it in the game isn't changed by that.
function Dalaran.Look()
  if InCombatLockdown() then
    return                              -- the game doesn't let anybody change keys during a fight
  end

  local on = Dalaran.On()

  if on ~= given then
    given = on
    ClearOverrideBindings(owner)

    if on then
      SetOverrideBinding(owner, false, KEY, COMMAND)
    end
  end
end

function Dalaran.Go()
  local stone = BN.StoneById(STONE)
  local why = BN.NoTrip()

  if not why and not (stone and stone.open) then
    why = "You haven't found Dalaran's waystone yet. Walk onto it once."
  end

  if not why then
    why = select(2, BN.Travel(stone))
  end

  if why then
    BN.Say(why)
  end
end

BN.Start(function()
  Dalaran.Look()
  BN.Every(1, Dalaran.Look)

  -- somebody uses the key for something else: it says so once, because one can't see that anywhere
  BN.After(25, function()
    local other = BN.opt.dalaran == "auto" and not BN.db.toldDalaran and Dalaran.Other()

    if other then
      BN.db.toldDalaran = true
      BN.Say("Ctrl-T could take you to Dalaran, but you use that key for something else: %s. The settings have a tick for it.", other)
    end
  end)
end)

BN.On("PLAYER_REGEN_ENABLED", function()
  if BN.ready then
    Dalaran.Look()
  end
end)
