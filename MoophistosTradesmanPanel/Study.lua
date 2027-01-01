-- With a bank open, a right-click on something in your bags puts it away. That's how the game does it. But this panel's bank opens anywhere and stays there, and then nobody expects it of a tome that he wants to
-- learn. So as long as a bank is open, a button of the game's own kind lies on top of a tome that this character doesn't know yet, while the mouse is on it. Its right-click closes the bank first, learns the tome,
-- and brings the Toolbelt's bank back after that. A left click does what it always does. It's there in the game's own bags, in those of other addons, and in One bag.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local LONG = 8                          -- seconds until nobody waits any more for a tome to be learned
local SOON = 0.6                        -- seconds after that until the bank comes back, because Ebonhold wants a moment between two things
local LINE = "Right-click: learns it. The bank closes for a moment."

local cover
-- { owner = the button that it lies on, bag, slot, link, left = what a left click does, or nil in the game's own bags, use = it isn't about a tome: the right-click uses what lies there, first = what a click with Ctrl or Alt does,
-- still = does its owner still show the same thing?, aimed = a spell like Disenchant waits for a thing, and any click gives it this one }
local on
local learning                          -- { item, count = how many of it were in the bags, till, back = the Toolbelt's bank comes back }
local guild = false                     -- is the guild's bank open?

-- a tome that this character could learn right now
function TP.Unlearnt(link)
  local id = link and TP.Id(TP.Key(link))
  local tome = id and TP.Tome(id)

  return tome ~= nil and tome ~= false and TP.Suits(tome, select(2, UnitClass("player"))) and TP.Knows(id) == false
end

-- A spell like Disenchant, Milling or a sharpening stone is on the cursor and waits for a thing. Only a button of the game's own kind may give it one.
function TP.Aiming()
  return (SpellCanTargetItem or SpellIsTargeting)() and true or false
end

local function Away()
  if cover and cover:IsShown() and not InCombatLockdown() then
    on = nil
    cover:Hide()
    GameTooltip:Hide()
  end
end

local function Tip(self)
  GameTooltip:SetOwner(self, (self:GetCenter() or 0) * self:GetEffectiveScale() > GetScreenWidth() * UIParent:GetEffectiveScale() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
  GameTooltip:SetBagItem(on.bag, on.slot)

  if on.left then
    GameTooltip:AddLine(on.note, 0.71, 0.68, 0.64, 1)
  end

  if on.aimed then
    GameTooltip:AddLine("Click: your spell goes on this.", 0.5, 0.86, 0.55)
  elseif not on.use then
    GameTooltip:AddLine(LINE, 0.5, 0.86, 0.55)
  end

  GameTooltip:Show()
end

-- a bank that the Toolbelt has opened can come back by itself, one at a banker can't
local function Shut()
  local item = TP.Id(TP.Key(on.link))

  learning = { item = item, count = GetItemCount(item), link = on.link, till = GetTime() + LONG, back = not guild and TP.AtBank() and TP.Owns("bank") }

  if guild then
    CloseGuildBankFrame()
  end

  if TP.AtBank() then
    CloseBankFrame()
  end
end

local function Build()
  cover = CreateFrame("Button", "MoophistosTradesmanStudy", UIParent, "SecureActionButtonTemplate")
  cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cover:RegisterForDrag("LeftButton")
  cover:SetAttribute("type2", "macro")
  cover:SetScript("PreClick", function(_, which)
    if which == "RightButton" and on and not on.use and not on.aimed then
      Shut()
    end
  end)
  cover:HookScript("OnClick", function(_, which)
    local one = on

    if which == "RightButton" or not one or one.aimed then
      return Away()
    elseif one.use and (one.first() or TP.UI.LinkItem(one.link)) then
      return Away()
    elseif one.left then
      one.left()
      TP.Changed()
    elseif not (IsModifiedClick() and HandleModifiedItemClick(one.link)) then
      PickupContainerItem(one.bag, one.slot)
    end

    Away()
  end)
  cover:SetScript("OnDragStart", function()
    PickupContainerItem(on.bag, on.slot)
    Away()
  end)
  cover:SetScript("OnReceiveDrag", function()
    PickupContainerItem(on.bag, on.slot)
    Away()
  end)
  cover:SetScript("OnEnter", Tip)
  cover:SetScript("OnLeave", Away)
  -- the bank has closed, or something else lies there now
  cover:SetScript("OnUpdate", function()
    if not on or not on.owner:IsVisible() or TP.Aiming() ~= (on.aimed or false) or not on.aimed and ((TP.AtBank() or guild) and true or false) == (on.use or false) or GetContainerItemLink(on.bag, on.slot) ~= on.link or on.still and not on.still() then
      Away()
    end
  end)
end

local function Lay(owner, bag, slot, link)
  if not cover then
    Build()
  end

  local scale = owner:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local x, y = owner:GetCenter()

  if not x then
    on = nil
    return false
  end

  on.owner, on.bag, on.slot, on.link = owner, bag, slot, link
  cover:SetAttribute("macrotext2", format("/use %d %d", bag, slot))
  cover:SetAttribute("type1", on.aimed and "macro" or nil)
  cover:SetAttribute("macrotext1", on.aimed and format("/use %d %d", bag, slot) or nil)
  cover:SetFrameStrata("TOOLTIP")
  cover:SetWidth(owner:GetWidth() * scale)
  cover:SetHeight(owner:GetHeight() * scale)
  cover:ClearAllPoints()
  cover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
  cover:Show()
  Tip(cover)

  return true
end

-- left: what a left click on it does, note: what the tooltip says about that, and still(): whether the owner still shows the same thing. Without them it's one of the game's own.
function TP.Study(owner, bag, slot, left, note, still)
  local link = bag and slot and bag >= 0 and bag <= 4 and GetContainerItemLink(bag, slot)

  if not link or owner == cover or InCombatLockdown() or not (TP.AtBank() or guild) or CursorHasItem() or TP.Aiming() or not TP.Unlearnt(link) then
    return false
  end

  on = { left = left, note = note, still = still }

  return Lay(owner, bag, slot, link)
end

-- The gear lock of Bull Necessities: what one wears stays on, and nothing goes on without a yes. Returns the suite when it's on and this is something to wear.
function TP.GearLock(link)
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.GearLocked) == "function" and link and suite.GearLocked(link) and suite or nil
end

-- The same button for One bag while no bank is open: a right-click uses what lies there, like in the game's own bags, and the game only lets a button of its own kind do that.
function TP.UseCover(owner, bag, slot, note, left, first, still)
  local link = GetContainerItemLink(bag, slot)

  -- a piece of gear with the gear lock on: then the click goes to the cell below, and that one asks
  if not link or owner == cover or InCombatLockdown() or TP.AtBank() or guild or CursorHasItem() or TP.GearLock(link) then
    return false
  end

  on = { left = left, note = note, use = true, first = first, still = still }

  return Lay(owner, bag, slot, link)
end

-- And for One bag while a spell waits for a thing, with a bank open or without one. The gear lock has nothing to say here, because nothing goes on.
function TP.AimCover(owner, bag, slot, still)
  local link = GetContainerItemLink(bag, slot)

  if not link or owner == cover or InCombatLockdown() or CursorHasItem() or not TP.Aiming() then
    return false
  end

  on = { aimed = true, still = still }

  return Lay(owner, bag, slot, link)
end

if GameTooltip.SetBagItem then
  hooksecurefunc(GameTooltip, "SetBagItem", function(self, bag, slot)
    local owner = self:GetOwner()

    if owner and owner ~= cover and owner ~= UIParent then
      TP.Safe(TP.Study, owner, bag, slot)
    end
  end)
end

-- When it's learned, or when that hasn't worked, the bank comes back.
local function Wait()
  local one = learning

  if not one or UnitCastingInfo("player") then
    return
  end

  local gone = GetItemCount(one.item) < one.count

  if not gone and GetTime() < one.till then
    return
  end

  learning = nil

  if one.back and not TP.AtBank() then
    TP.After(SOON, function()
      if not TP.AtBank() and not UnitAffectingCombat("player") then
        TP.OpenPart("bank", true)
      end
    end)
  elseif gone then
    TP.Say("Learned. The bank had to close for that, so open it again when you need it.")
  end
end

TP.OnStart(function()
  local watch, since = CreateFrame("Frame"), 0

  watch:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since > 0.25 then
      since = 0
      TP.Safe(Wait)
    end
  end)
end)

TP.On("GUILDBANKFRAME_OPENED", function() guild = true end)
TP.On("GUILDBANKFRAME_CLOSED", function() guild = false end)
TP.On("PLAYER_REGEN_DISABLED", Away)
