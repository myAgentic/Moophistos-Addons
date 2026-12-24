local _, FF = ...

local atan2, cos, min, sin = math.atan2, math.cos, math.min, math.sin
local floor, format = math.floor, string.format

local REACHED, AROUND, FLOOR = 5, 30, 8  -- yards: at the spot, close to where one was seen, clearly another floor
local ZOOM = 0.35                       -- how much of the picture shows; at 0.35 a turned corner never leaves it
local FRAME_TIME = 0.03

local frame, arrow, present, title, place, distance
local since, counted, countedAt, here = 0, nil, nil, 1

-- the picture points up; angle turns it to the left
local function Rotate(angle)
  local c, s = cos(angle) * ZOOM, sin(angle) * ZOOM

  arrow:SetTexCoord(0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
end

local function CountHere(target)
  if counted ~= target or countedAt ~= FF.changed then
    counted, countedAt, here = target, FF.changed, 0

    for _, spot in ipairs(FF.spots[target.m]) do
      if not spot.radius and FF.Left(spot) and FF.Yards(spot, target.x, target.y) <= 45 then
        here = here + 1
      end
    end
  end

  return here
end

local function Place(target)
  if target.source == "seen" then
    return "in sight of " .. FF.Where(target)
  end

  local count = CountHere(target)

  return (count > 1 and count .. " here, " or "") .. FF.Where(target)
end

local function Distance(target, yards, z)
  if target.radius then
    return yards <= AROUND and "look around here" or format("%d yd", floor(yards + 0.5))
  end

  local text = yards <= REACHED and "right here" or format("%d yd", floor(yards + 0.5))

  if z and target.z and yards < 100 then
    if target.z - z > FLOOR then
      text = text .. ", above you"
    elseif z - target.z > FLOOR then
      text = text .. ", below you"
    end
  end

  return text
end

local function Update(_, elapsed)
  since = since + elapsed

  if since < FRAME_TIME then
    return
  end

  since = 0

  local x, y, z = FF.Here()
  local target = FF.target

  -- out of the way in dungeons, where there is no position
  frame:SetAlpha(x and 1 or 0)
  frame:EnableMouse(x and true or false)

  if not x then
    return
  end

  if not target then
    arrow:Hide()
    present:Hide()
    title:SetText("Frostveil")
    place:SetText("nothing left that I know of on this continent")
    distance:SetText("")
    return
  end

  local yards = FF.Yards(target, x, y)
  local reached = yards <= (target.radius and AROUND or REACHED)

  if reached then
    arrow:Hide()
    present:SetTexture(FF.ICONS[target.kind])
    present:Show()
  else
    local angle = atan2(target.y - y, target.x - x) - GetPlayerFacing()
    local ahead = (1 + cos(angle)) / 2

    Rotate(angle)
    arrow:SetVertexColor(min(1, 2 - 2 * ahead), min(1, 2 * ahead), 0.1)
    present:Hide()
    arrow:Show()
  end

  title:SetText(FF.COLORS[target.kind] .. (FF.Sure(target) and "" or "Possible ") .. FF.NAMES[target.kind] .. "|r")
  place:SetText(Place(target))
  distance:SetText(Distance(target, yards, z))
end

function FF.ShowArrow(on)
  FF.db.arrow = on or nil
  FF.SetTarget(nil)

  if on then
    FF.UpdateZone()
    FF.Tick()
    since = FRAME_TIME
    frame:Show()
  else
    frame:Hide()
  end
end

local function Text(font, above, r, g, b)
  local text = frame:CreateFontString(nil, "OVERLAY", font)

  text:SetPoint("TOP", above, "BOTTOM", 0, -2)
  text:SetTextColor(r, g, b)

  return text
end

function FF.StartArrow()
  frame = CreateFrame("Frame", nil, UIParent)
  frame:SetWidth(56)
  frame:SetHeight(56)
  frame:SetFrameStrata("MEDIUM")
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:Hide()

  local at = FF.db.at

  if at then
    frame:SetPoint(at[1], UIParent, at[2], at[3], at[4])
  else
    frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
  end

  arrow = frame:CreateTexture(nil, "ARTWORK")
  arrow:SetTexture("Interface\\AddOns\\FrostveilFinder\\Arrow")
  arrow:SetAllPoints()

  present = frame:CreateTexture(nil, "ARTWORK")
  present:SetPoint("CENTER")
  present:SetWidth(36)
  present:SetHeight(36)
  present:Hide()

  title = Text("GameFontNormal", frame, 1, 0.82, 0)
  place = Text("GameFontHighlightSmall", title, 1, 1, 1)
  distance = Text("GameFontHighlight", place, 0.5, 0.84, 1)

  local dragged

  frame:SetScript("OnUpdate", Update)
  frame:SetScript("OnDragStart", function()
    dragged = true
    frame:StartMoving()
  end)
  frame:SetScript("OnDragStop", function()
    frame:StopMovingOrSizing()

    local point, _, relative, x, y = frame:GetPoint()

    FF.db.at = { point, relative, x, y }
  end)
  frame:SetScript("OnMouseDown", function() dragged = nil end)
  frame:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then
      FF.Skip()
    elseif not dragged then
      FF.TogglePanel()
    end
  end)
  frame:SetScript("OnEnter", function()
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText("Frostveil Finder")
    GameTooltip:AddLine("Click for the window, right-click to skip this spot, drag to move.", 1, 1, 1)
    GameTooltip:AddLine("/frostveil turns the arrow on or off.", 1, 1, 1)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)

  if FF.db.arrow then
    frame:Show()
  end
end
