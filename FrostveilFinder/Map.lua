-- Pins on the world map for everything you haven't opened yet, red for Gifts and green for Presents. Clicking one sends
-- the arrow there.

local _, FF = ...

local abs, sin = math.abs, math.sin

local SIZE = 18
local NOTES = {
  tree = "Under the Winter Veil tree.",
  mine = "You found this one.",
  noted = "Your own note, others don't get it.",
  shared = "Found by another player.",
  seen = "You saw one from here.",
}
local PALE = 0.55                       -- how solid the icon of an unconfirmed find is
local MERGE = 0.016                     -- share of the map within which exact spots become one pin

local pins, groups = {}, {}
local drawnMap, drawnLevel, drawnAt
local places                            -- continent and number of each zone, for SetMapZoom
local marker, shown                     -- what blinks around the spot picked with "Show on map", and that spot

function FF.Solid(spot)
  return FF.Sure(spot) and not spot.radius and 1 or PALE
end

-- the text for a pin, here and on the minimap
function FF.Tip(tooltip, spot, count)
  tooltip:SetText(FF.COLORS[spot.kind] .. FF.NAMES[spot.kind] .. "|r" .. (count > 1 and " x" .. count or ""))
  tooltip:AddLine(FF.Where(spot), 1, 1, 1)
  tooltip:AddLine(spot.source == "shared" and spot.finder and "Found by " .. spot.finder .. "." or NOTES[spot.source],
    0.7, 0.7, 0.7)
  FF.TipStatus(tooltip, spot)
  tooltip:AddLine(FF.CLICKS, 0.5, 0.84, 1)
end

-- how sure this one is
function FF.TipStatus(tooltip, spot)
  if not spot.code or spot.source == "noted" then
    return
  end

  if spot.state == FF.CONFIRMED then
    tooltip:AddLine("Confirmed: several players opened it.", 0.38, 0.88, 0.44)
  elseif spot.state == FF.DOUBTED then
    tooltip:AddLine("Possible, but one player found nothing here.", 1, 0.45, 0.45)
  elseif spot.source == "shared" then
    tooltip:AddLine("Possible: only one player has opened it so far.", 1, 0.7, 0.25)
  end
end

local function OnEnter(self)
  WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
  FF.Tip(WorldMapTooltip, self.group.spot, self.group.count)
  WorldMapTooltip:Show()
end

local function Pin(index)
  local pin = pins[index]

  if not pin then
    pin = CreateFrame("Button", nil, WorldMapButton)
    pin:SetWidth(SIZE)
    pin:SetHeight(SIZE)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints()
    pin:SetScript("OnEnter", OnEnter)
    pin:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)
    pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pin:SetScript("OnClick", function(self, which) FF.Pick(self.group.spot, which) end)
    pins[index] = pin
  end

  return pin
end

local function Group(zone)
  local count = 0

  for _, spot in ipairs(FF.spots[zone[3]] or {}) do
    if FF.Inside(zone, spot.m, spot.x, spot.y) and FF.Left(spot) then
      local px, py = FF.Percent(zone, spot.x, spot.y)
      local home

      px, py = px / 100, py / 100

      if not spot.radius then
        for index = 1, count do
          local group = groups[index]

          if not group.spot.radius and group.spot.kind == spot.kind and FF.Sure(group.spot) == FF.Sure(spot)
            and abs(group.x - px) < MERGE and abs(group.y - py) < MERGE * 1.5 then
            home = group
            break
          end
        end
      end

      if home then
        home.count = home.count + 1
      else
        count = count + 1
        groups[count] = { spot = spot, x = px, y = py, count = 1 }
      end
    end
  end

  return count
end

local function Draw()
  local file = GetMapInfo()
  local zone = FF.db.map and file and FF.ZONES[file]
  local count = zone and Group(zone) or 0
  local width, height = WorldMapButton:GetWidth(), WorldMapButton:GetHeight()

  drawnMap, drawnLevel, drawnAt = file, GetCurrentMapDungeonLevel(), FF.changed

  for index = 1, count do
    local group, pin = groups[index], Pin(index)

    pin.group = group
    pin.icon:SetTexture(FF.ICONS[group.spot.kind])
    pin.icon:SetAlpha(FF.Solid(group.spot))
    -- Gifts are the rare ones, so they lie on top
    pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + (group.spot.kind == "g" and 5 or 4))
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", WorldMapButton, "TOPLEFT", group.x * width, -group.y * height)
    pin:Show()
  end

  for index = count + 1, #pins do
    pins[index]:Hide()
  end

  if shown and file and shown.zone == FF.ZONES[file] then
    local px, py = FF.Percent(shown.zone, shown.x, shown.y)

    marker.icon:SetTexture(FF.ICONS[shown.kind])
    marker:SetPoint("CENTER", WorldMapButton, "TOPLEFT", px / 100 * width, -py / 100 * height)
    marker:Show()
  else
    marker:Hide()
  end
end

-- The game numbers the zones by their names in its language, so the only sure way is to look at each once. This sets the
-- map, which makes other addons redraw theirs, so not before somebody needs it.
local function FindPlaces()
  places = {}

  for continent = 1, select("#", GetMapContinents()) do
    for number = 1, select("#", GetMapZones(continent)) do
      SetMapZoom(continent, number)

      local zone = FF.ZONES[GetMapInfo() or ""]

      if zone then
        places[zone] = { continent, number }
      end
    end
  end
end

-- opens the world map in the spot's zone and marks the spot, also one that you opened already
function FF.ShowOnMap(spot)
  if not WorldMapFrame:IsShown() and InCombatLockdown() then
    FF.Say("the game doesn't let addons open the map in combat. Open it yourself, then try again.")
    return
  end

  if not places then
    FindPlaces()
  end

  -- opening the map sets it to where you are
  if not WorldMapFrame:IsShown() then
    ShowUIPanel(WorldMapFrame)
  end

  if places[spot.zone] then
    SetMapZoom(places[spot.zone][1], places[spot.zone][2])
  end

  shown, drawnAt = spot, nil
end

function FF.SetMap(on)
  FF.db.map = on
  FF.changed = FF.changed + 1
end

function FF.StartMap()
  local since = 0
  local frame = CreateFrame("Frame", nil, WorldMapFrame)

  marker = CreateFrame("Frame", nil, WorldMapButton)
  marker:SetWidth(SIZE * 1.5)
  marker:SetHeight(SIZE * 1.5)
  marker:SetFrameLevel(WorldMapButton:GetFrameLevel() + 6)
  marker:Hide()
  marker.icon = marker:CreateTexture(nil, "ARTWORK")
  marker.icon:SetAllPoints()

  local glow = marker:CreateTexture(nil, "OVERLAY")

  glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  glow:SetBlendMode("ADD")
  glow:SetPoint("CENTER")
  glow:SetWidth(SIZE * 3)
  glow:SetHeight(SIZE * 3)
  marker:SetScript("OnUpdate", function(self) self:SetAlpha(0.7 + 0.3 * sin(GetTime() * 6)) end)
  frame:SetScript("OnHide", function() shown, drawnAt = nil, nil end)

  -- runs only while the map is open
  frame:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since < 0.2 then
      return
    end

    since = 0

    if drawnAt ~= FF.changed or drawnMap ~= GetMapInfo() or drawnLevel ~= GetCurrentMapDungeonLevel() then
      Draw()
    end
  end)
end
