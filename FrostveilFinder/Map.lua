-- Pins on the world map for everything you haven't opened yet, red for Gifts and green for Presents. Clicking one sends
-- the arrow there.

local _, FF = ...
local CreateFrame = MooSize.Frame

local abs = math.abs

local SIZE = 18
local NOTES = {
  tree = "Under the Winter Veil tree.",
  mine = "You found this one.",
  noted = "Your own note, others don't get it.",
  shared = "Found by another player.",
  seen = "You saw one from here.",
  likely = FF.PREDICTED .. ". Nobody has reported this one yet.",
}
local PALE, FAINT = 0.55, 0.8           -- how solid the icon of an unconfirmed find is, and that of a predicted one
local MERGE = 0.016                     -- share of the map within which exact spots become one pin

local pins, groups = {}, {}
local drawnMap, drawnLevel, drawnAt

-- what stands before the name of one that isn't certain
function FF.Doubts(spot)
  return spot.source == "likely" and "AI Predicted " or FF.Sure(spot) and "" or "Possible "
end

-- red or green, paler while it isn't confirmed, and grey when it's only predicted
function FF.Paint(icon, spot)
  icon:SetTexture(spot.icon or FF.ICONS[spot.kind])
  icon:SetDesaturated(spot.source == "likely")
  icon:SetAlpha(FF.Sure(spot) and not spot.radius and 1 or spot.source == "likely" and FAINT or PALE)
end

-- the text for a pin, here and on the minimap
function FF.Tip(tooltip, spot, count)
  if spot.name then
    FF.TipPlace(tooltip, spot)
    return
  end

  tooltip:SetText(FF.COLORS[spot.kind] .. FF.NAMES[spot.kind] .. "|r" .. (count > 1 and " x" .. count or ""))
  tooltip:AddLine(FF.Where(spot), 1, 1, 1)
  tooltip:AddLine(spot.source == "shared" and spot.finder and "Found by " .. spot.finder .. "." or NOTES[spot.source],
    0.7, 0.7, 0.7)
  FF.TipStatus(tooltip, spot)
  FF.TipNearby(tooltip, spot)
  FF.TipClicks(tooltip, spot)
end

function FF.TipClicks(tooltip, spot)
  local near = FF.Nearby(spot)

  local hint = FF.TravelHint(spot)

  if hint then
    tooltip:AddLine("Nearest waystone: " .. hint .. " from it.", 1, 0.82, 0.45)
  end

  tooltip:AddLine("Click for the arrow" .. (near and ", Shift+click to look out for " .. near.name .. " as well." or "."),
    0.5, 0.84, 1)

  if hint then
    tooltip:AddLine("Ctrl+click travels to that waystone.", 0.5, 0.84, 1)
  end

  tooltip:AddLine("Right-click if you already opened it, Shift+right-click if nothing is there.", 0.5, 0.84, 1)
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

  for _, place in ipairs(FF.Pinned(zone[3])) do
    if place.zone == zone then
      count = count + 1
      groups[count] = { spot = place, x = place.px / 100, y = place.py / 100, count = 1 }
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
    FF.Paint(pin.icon, group.spot)
    -- Gifts are the rare ones, so they lie on top, and above those what you pinned
    pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + (group.spot.name and 6 or group.spot.kind == "g" and 5 or 4))
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", WorldMapButton, "TOPLEFT", group.x * width, -group.y * height)
    pin:Show()
  end

  for index = count + 1, #pins do
    pins[index]:Hide()
  end
end

function FF.SetMap(on)
  FF.db.map = on
  FF.changed = FF.changed + 1
end

function FF.StartMap()
  local since = 0
  local frame = CreateFrame("Frame", nil, WorldMapFrame)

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
