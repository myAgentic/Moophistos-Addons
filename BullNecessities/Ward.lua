-- Last Resort, a skill of the skill tree: a ward for two hours. When something would kill you, you're taken out of it instead, so you don't die and
-- the contract bonus stays. Without it one mistake costs the whole bonus. This says when it isn't on you, with a button that casts it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = nil                          -- comes later than this file
local format = string.format

local SPELL, NODE = 101830, 654         -- the number of the spell, and its place in Ebonhold's skill tree
local SIZE = 34
local SOON = 600                        -- seconds before it ends that it's worth a new one, as long as nothing's going on

local Ward = {}

BN.Ward = Ward

local button

function Ward.Name()
  return GetSpellInfo(SPELL) or "Last Resort"
end

-- is it in your spell book?
function Ward.Known()
  local name = GetSpellInfo(SPELL)

  return name ~= nil and GetSpellInfo(name) ~= nil
end

-- the seconds that it's still on you, or nil
function Ward.Left()
  local name = Ward.Name()

  for index = 1, 40 do
    local buff, _, _, _, _, _, ends = UnitBuff("player", index)

    if not buff then
      return nil
    elseif buff == name then
      return (ends or 0) > 0 and ends - GetTime() or 7200
    end
  end
end

-- what there is to lose: a contract that you've taken, or a bonus that hasn't been paid out yet
local function Stakes()
  return BN.Healer.Bonus() > 0 or BN.Healer.Taken() ~= nil
end

-- should it be cast now?
function Ward.Missing()
  if not Ward.Known() or not Stakes() or UnitIsDeadOrGhost("player") then
    return false
  end

  local start, long = GetSpellCooldown(Ward.Name())

  return (Ward.Left() or 0) < SOON and ((start or 0) == 0 or (long or 0) <= 1.5)
end

-- For somebody who doesn't have it: what it costs with everything that's in front of it, or nil when the tree isn't there yet.
function Ward.Price(short)
  return BN.Tree.PriceOf(NODE, short)
end

function Ward.Icon()
  return select(3, GetSpellInfo(SPELL)) or "Interface\\Icons\\Spell_Holy_LastingDefense"
end

Ward.WHY = "When something would kill you, it takes you out instead, for two hours. You don't die, so your contract bonus stays."

-- it comes after all other steps of your skill tree, as soon as your ashes are enough
function Ward.Plan()
  return BN.Tree.Want(NODE)
end

function Ward.Unplan()
  BN.Tree.Unwant(NODE)
end

function Ward.Planned()
  return BN.Tree.Wants(NODE)
end

Ward.NODE = NODE

-- The button. Only the game's own kind of button may cast a spell, and that kind can't be shown, hidden or moved during a fight. So it isn't a part
-- of the pointer, it only sits next to it, and it's gone before a fight begins.

local function Build()
  button = CreateFrame("Button", "BullNecessitiesWard", UIParent, "SecureActionButtonTemplate")
  button:SetWidth(SIZE)
  button:SetHeight(SIZE)
  button:SetFrameStrata("MEDIUM")
  button:RegisterForClicks("LeftButtonUp")
  button:SetAttribute("type", "spell")
  button:SetAttribute("spell", Ward.Name())
  UI.Fill(button, 0.075, 0.057, 0.1, 0.95)
  button.icon = UI.Icon(button, 2, -2, SIZE - 4)
  button.icon:SetTexture(Ward.Icon())
  -- ember and with words, because an icon with a gold frame looks like something that you have
  UI.Edge(button, 1, { 1, 0.55, 0.34 })
  button.words = UI.Line(button, "GameFontHighlightSmall", -8, -SIZE - 2, SIZE + 16, "CENTER")
  button.words:SetText(UI.EMBER .. "cast it|r")

  local lit = button:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.9, 0.7, 0.2)
  lit:SetAllPoints()
  UI.Tip(button, function() return Ward.Name() .. " isn't on you" end, "Click to cast it.\n\n" .. Ward.WHY)
  button:Hide()
end

-- next to the pointer, on the side where there's room
local function Seat()
  local strip = _G.BullNecessitiesPointer
  local scale = strip:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local left, right, top = (strip:GetLeft() or 0) * scale, (strip:GetRight() or 0) * scale, (strip:GetTop() or 0) * scale
  local x = right + 4 + SIZE <= UIParent:GetWidth() and right + 4 or left - 4 - SIZE

  if x ~= button.x or top ~= button.y then
    button.x, button.y = x, top
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, top)
  end
end

local function Check()
  if InCombatLockdown() then
    return
  end

  local strip = _G.BullNecessitiesPointer
  local on = BN.opt.ward and BN.Mode() ~= nil and strip and strip:IsShown() and Ward.Missing() or false

  if on and not button then
    Build()
  end

  if button then
    if on then
      Seat()
    end

    UI.Show(button, on)
  end
end

BN.Start(function()
  UI = BN.UI
  BN.Every(0.5, Check)
end)

-- a fight begins: this is the last moment at which it can go away
BN.On("PLAYER_REGEN_DISABLED", function()
  if button then
    button:Hide()
  end
end)

function Ward.Say()
  local cost = Ward.Price()

  return format("%s: %s%s", Ward.Name(), Ward.WHY, cost and format(" It costs %s.", cost) or "")
end
