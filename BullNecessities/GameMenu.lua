-- Two buttons in the game's own menu, the one that Escape opens (Moophisto's wish): "Bull Necessities", and "MooUI", which starts moving the pieces of your layout. They hang above "Logout", like those of other addons, and
-- whoever comes later finds the row whole: every button hangs from the one above it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local GAP = 1                           -- between two buttons, like the game has it
local MOST = 40                         -- so many buttons in a row are looked at

local mine                              -- { "MooUI", "Bull Necessities" }, from the top down

local function Above(button)
  return button.GetPoint and select(2, button:GetPoint(1)) or nil
end

-- does it hang from that one, over as many others as there are between them?
local function Hangs(button, from)
  for _ = 1, MOST do
    if type(button) ~= "table" then
      return false
    elseif button == from then
      return true
    end

    button = Above(button)
  end

  return false
end

local function Words()
  mine[1]:SetText(BN.MooUI and BN.MooUI.Built() and BN.Tongue("Edit MooUI") or "MooUI")
  mine[2]:SetText("Bull Necessities")
end

local function Make(menu)
  mine = {}

  for index, run in ipairs({ function() BN.MooUI.Move(true) end, function()
    if not BN.AnyOpen() then
      BN.Toggle()
    end
  end }) do
    local button = CreateFrame("Button", "BullNecessitiesMenu" .. index, menu, "GameMenuButtonTemplate")

    button:SetScript("OnClick", function()
      PlaySound("igMainMenuOption")
      HideUIPanel(menu)
      BN.Safe(run)
    end)
    button:Hide()
    mine[index] = button
  end
end

-- which of them are wanted
local function Wanted()
  return BN.opt.gamemenu and { BN.Switch.On("mooui") and mine[1] or mine[2], BN.Switch.On("mooui") and mine[2] or nil } or {}
end

-- Takes ours out of the row again: what hangs from them hangs from what they hung from.
local function Out(menu)
  for _, button in ipairs(mine) do
    if button:IsShown() then
      local up = Above(button)

      for _, other in ipairs({ menu:GetChildren() }) do
        if other ~= button and other.GetPoint and Above(other) == button then
          local point, _, side, x, y = other:GetPoint(1)

          other:ClearAllPoints()
          other:SetPoint(point, up, side, x, y)
        end
      end

      menu:SetHeight(menu:GetHeight() - button:GetHeight() - GAP)
      button:Hide()
    end
  end
end

-- Puts those that are wanted right above "Logout". It's asked again every time that the menu opens, because another addon may have built its row anew.
function BN.LayoutGameMenu()
  local menu, logout = _G.GameMenuFrame, _G.GameMenuButtonLogout

  if not menu or not logout or not logout:GetPoint(1) then
    return
  elseif not mine then
    Make(menu)
    menu:HookScript("OnShow", BN.LayoutGameMenu)
  end

  local wanted, right = Wanted(), true

  Words()

  for _, button in ipairs(mine) do
    local one = wanted[1] == button or wanted[2] == button

    right = right and one == (button:IsShown() and Hangs(logout, button) or false)
  end

  if right then
    return
  end

  Out(menu)

  for _, button in ipairs(wanted) do
    local point, up, side, x, y = logout:GetPoint(1)

    if not up then
      return
    end

    button:SetWidth(logout:GetWidth())
    button:SetHeight(logout:GetHeight())
    button:ClearAllPoints()
    button:SetPoint("TOP", up, "BOTTOM", 0, -GAP)
    button:Show()
    logout:ClearAllPoints()
    logout:SetPoint(point, button, side, x, y)
    menu:SetHeight(menu:GetHeight() + button:GetHeight() + GAP)
  end
end

-- a bit after the login, so that those of the server's own addon are there already
BN.Start(function() BN.After(1, BN.LayoutGameMenu) end)
