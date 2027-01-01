-- The open Demonic Portals on the world map. Ebonhold's own map shows a portal only when you've been close to it. A click on one sends Moophisto there.

local _, BN = ...
local CreateFrame = MooSize.Frame

local SIZE = 20

local pins = {}

local function Pin(index)
  local pin = pins[index]

  if not pin then
    pin = CreateFrame("Button", nil, WorldMapButton)
    pin:SetWidth(SIZE)
    pin:SetHeight(SIZE)
    pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + 14)
    pin.art = pin:CreateTexture(nil, "ARTWORK")
    pin.art:SetTexture(BN.ART .. "Portal")
    pin.art:SetAllPoints()
    pin:SetHighlightTexture(BN.ART .. "Portal", "ADD")
    pin:SetScript("OnClick", function(self)
      if self.one then
        BN.Portals.Begin(self.one)
        BN.Say("Moophisto leads you to that portal.")
      end
    end)
    pin:SetScript("OnEnter", function(self)
      -- the map lies above the game's normal tooltip
      WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
      WorldMapTooltip:SetText(BN.Tongue("Demonic Portal"), 1, 0.82, 0.4)
      WorldMapTooltip:AddLine(BN.Tongue("Open right now"), 0.5, 0.95, 0.5)
      WorldMapTooltip:AddLine(BN.Tongue("Click: Moophisto leads you there"), 1, 1, 1)
      WorldMapTooltip:Show()
    end)
    pin:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    pins[index] = pin
  end

  return pin
end

-- puts them onto the zone that the map shows
function BN.Pins()
  local used = 0

  if WorldMapButton and BN.opt and BN.Does("portalmap") and WorldMapButton:IsVisible() then
    local wide, high = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
    local zone = BN.ZoneOnMap()

    for _, one in ipairs(zone and BN.Portals.InZone(zone) or {}) do
      local px, py = BN.Percent(zone, one.x, one.y)

      if px >= 0 and px <= 100 and py >= 0 and py <= 100 then
        used = used + 1

        local pin = Pin(used)

        pin.one = one
        pin:ClearAllPoints()
        pin:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", px / 100 * wide, -py / 100 * high)
        pin:Show()
      end
    end
  end

  for index = used + 1, #pins do
    pins[index]:Hide()
  end
end

BN.Start(function()
  if not (WorldMapButton and WorldMapDetailFrame) then
    return
  end

  -- the game says it several times in a row when the map opens
  local due = false

  BN.On("WORLD_MAP_UPDATE", function() due = true end)
  WorldMapButton:HookScript("OnShow", function() due = true end)
  CreateFrame("Frame", nil, WorldMapButton):SetScript("OnUpdate", function()
    if due then
      due = false
      BN.Safe(BN.Pins)
    end
  end)
  BN.Every(2, function()
    if WorldMapButton:IsVisible() then
      BN.Pins()
    end
  end)
end)
