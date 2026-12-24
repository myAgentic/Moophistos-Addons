-- Pins on the world map for everything you haven't opened yet, red for Gifts and green for Presents. Clicking one sends
-- the arrow there.

local _, FF = ...

local abs = math.abs

local SIZE = 18
local NOTES = {
  tree = "Under the Winter Veil tree.",
  mine = "You found this one.",
  noted = "You found this one.",
  shared = "Found by another player.",
  seen = "You saw one from here.",
}
local MERGE = 0.016                     -- share of the map within which exact spots become one pin

local pins, groups = {}, {}
local drawnMap, drawnLevel, drawnAt

-- the text for a pin, here and on the minimap
function FF.Tip(tooltip, spot, count)
  tooltip:SetText(FF.COLORS[spot.kind] .. FF.NAMES[spot.kind] .. "|r" .. (count > 1 and " x" .. count or ""))
  tooltip:AddLine(FF.Where(spot), 1, 1, 1)
  tooltip:AddLine(spot.source == "shared" and spot.finder and "Found by " .. spot.finder .. "." or NOTES[spot.source],
    0.7, 0.7, 0.7)

  local opened, missing = FF.Votes(spot.key)

  if opened + missing > 0 then
    tooltip:AddLine("Opened by " .. opened .. ", not found by " .. missing .. ".", 0.7, 0.7, 0.7)
  end

  tooltip:AddLine(FF.CLICKS, 0.5, 0.84, 1)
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

          if not group.spot.radius and group.spot.kind == spot.kind and abs(group.x - px) < MERGE
            and abs(group.y - py) < MERGE * 1.5 then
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
    -- Gifts are the rare ones, so they lie on top
    pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + (group.spot.kind == "g" and 5 or 4))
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
