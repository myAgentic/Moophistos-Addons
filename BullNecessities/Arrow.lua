-- Your arrow on the world map. The game draws it as a small model, and on Ebonhold that one gets out of shape now and then while the mouse moves over
-- the screen, with addons or without. So a flat picture takes its place, which can't do that.

local _, BN = ...
local CreateFrame = MooSize.Frame

local SIZE = 26

local flat

-- after the game has put its own one there, with every picture it draws
local function Place()
  local x, y = 0, 0

  if BN.opt and BN.opt.arrow then
    x, y = GetPlayerMapPosition("player")
  end

  if not x or x == 0 and y == 0 then
    flat:Hide()
    return
  end

  ShowWorldMapArrowFrame(nil)
  flat:ClearAllPoints()
  flat:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", x * WorldMapDetailFrame:GetWidth(), -y * WorldMapDetailFrame:GetHeight())
  BN.Turn(flat.art, GetPlayerFacing() or 0)
  flat:Show()
end

BN.Start(function()
  if not (WorldMapButton and WorldMapDetailFrame and ShowWorldMapArrowFrame) then
    return
  end

  flat = CreateFrame("Frame", "BullNecessitiesMapArrow", WorldMapButton)
  flat:SetWidth(SIZE)
  flat:SetHeight(SIZE)
  flat:SetFrameLevel(WorldMapButton:GetFrameLevel() + 16)
  flat:EnableMouse(false)
  flat.art = flat:CreateTexture(nil, "OVERLAY")
  flat.art:SetTexture(BN.ART .. "You")
  flat.art:SetAllPoints()
  flat:Hide()
  WorldMapButton:HookScript("OnUpdate", function() BN.Safe(Place) end)
end)
