local _, FF = ...
local CreateFrame = MooSize.Frame

local atan2, cos, min, sin = math.atan2, math.cos, math.min, math.sin
local floor, format = math.floor, string.format

local REACHED = 5                       -- yards: at the spot
local AROUND = { seen = 30, likely = 8 }  -- and close enough to look around, where only the area is known
local TEXT_HEIGHT = 58                  -- of the lines under the arrow
local ZOOM = 0.35                       -- how much of the picture shows; at 0.35 a turned corner never leaves it
local FRAME_TIME = 0.03

local frame, arrow, present, title, place, distance, beside
local since, counted, countedAt, here, note = 0, nil, nil, 1, ""

-- the picture points up; angle turns it to the left
local function Rotate(angle)
  local c, s = cos(angle) * ZOOM, sin(angle) * ZOOM

  arrow:SetTexCoord(0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
end

local function CountHere(target)
  if counted ~= target or countedAt ~= FF.changed then
    counted, countedAt, here, note = target, FF.changed, 0, FF.Beside(target) or ""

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

  if target.name then
    return (target.rough and "about " or "") .. FF.Where(target)
  end

  return (count > 1 and count .. " here, " or "") .. FF.Where(target)
end

local function Distance(target, yards, level)
  if target.radius and yards <= AROUND[target.source] then
    return "look around here" .. (level and ", " .. level or "")
  elseif not target.radius and yards <= REACHED then
    return level or "right here"
  end

  return format("%d yd", floor(yards + 0.5)) .. (level and ", " .. level or "")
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
    beside:SetText("")
    return
  end

  local yards = FF.Yards(target, x, y)
  local reached = yards <= (AROUND[target.source] or REACHED)

  if reached then
    arrow:Hide()
    present:SetTexture(target.icon or FF.ICONS[target.kind])
    present:Show()
  else
    local angle = atan2(target.y - y, target.x - x) - GetPlayerFacing()
    local ahead = (1 + cos(angle)) / 2

    Rotate(angle)
    arrow:SetVertexColor(min(1, 2 - 2 * ahead), min(1, 2 * ahead), 0.1)
    present:Hide()
    arrow:Show()
  end

  title:SetText(target.name or FF.COLORS[target.kind] .. FF.Doubts(target) .. FF.NAMES[target.kind] .. "|r")
  place:SetText(Place(target))
  distance:SetText(Distance(target, yards, FF.FromYou(target, x, y, z)))
  beside:SetText(target.name and FF.IsBoss(target) and FF.BossWord(target.id) or note)
end

-- where there is room for something that belongs to the arrow: the middle of its top edge, from the screen's bottom left
function FF.UnderArrow()
  local x, y = frame:GetCenter(), frame:GetBottom()

  if not x or not y or not frame:IsShown() then
    return UIParent:GetWidth() / 2, UIParent:GetHeight() * 0.7
  end

  return x, y - TEXT_HEIGHT
end

function FF.ShowArrow(on)
  -- while somebody else shows the way your own setting stays as it is
  if not FF.led then
    FF.db.arrow = on or nil
  end

  FF.SetTarget(nil)

  if on then
    FF.UpdateZone()
    FF.Tick()
    since = FRAME_TIME
  end

  -- another addon can show the way itself, then the arrow stays away, see Door.lua
  if on and not FF.led then
    frame:Show()
  else
    frame:Hide()
  end
end

local function Text(font, above, r, g, b)
  local text = MooSize.Text(frame, font)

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
  beside = Text("GameFontHighlightSmall", distance, 1, 0.82, 0.45)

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
    FF.MoveTarget()
  end)
  frame:SetScript("OnMouseDown", function() dragged = nil end)
  frame:SetScript("OnMouseUp", function(_, button)
    if button == "RightButton" then
      FF.Skip()
    elseif IsControlKeyDown() and not dragged then
      FF.TravelNear(FF.target)
    elseif IsShiftKeyDown() and not dragged then
      FF.TrackCommand()
    elseif not dragged then
      FF.TogglePanel()
    end
  end)
  frame:SetScript("OnEnter", function()
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText("Frostveil Finder")
    GameTooltip:AddLine("Click for the window, right-click to skip this spot, drag to move.", 1, 1, 1)
    GameTooltip:AddLine("Shift+click to look out for the NPC next to it, Ctrl+click to travel to the nearest waystone.", 1, 1, 1, 1)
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
