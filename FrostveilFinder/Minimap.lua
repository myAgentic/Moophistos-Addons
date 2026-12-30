-- Icons on the minimap for everything around you that you haven't opened yet: Gifts are red, Presents are green.
-- They show what is on the list. The game doesn't tell an addon about objects nobody has reported.

local _, FF = ...
local CreateFrame = MooSize.Frame

local cos, max, sin, sqrt = math.cos, math.max, math.sin, math.sqrt
local find = string.find

-- yards from one side of the minimap to the other, by zoom level, in the open and inside buildings
local OPEN = { [0] = 466.67, 400, 333.33, 266.67, 200, 133.33 }
local INSIDE = { [0] = 300, 240, 180, 120, 80, 50 }

local SIZE = 15                         -- of an icon, on screen
local MERGE = 9                         -- icons of one kind closer than this become one
local AHEAD = 40                        -- yards around the visible part that are prepared as well
local EVERY = 0.5                       -- seconds between two looks at what is around

local holder
local pins, groups, count = {}, {}, 0
local inside = false
local since = EVERY
local drawnX, drawnY, drawnFacing, drawnAcross, drawnShape, drawnWidth

-- the game keeps one zoom level for the open and one for buildings. If both are the same, only changing it tells
-- which of the two is in use.
local function LookInside()
  local zoom = Minimap:GetZoom()

  if GetCVar("minimapZoom") == GetCVar("minimapInsideZoom") then
    Minimap:SetZoom(zoom < 2 and zoom + 1 or zoom - 1)
  end

  inside = tonumber(GetCVar("minimapZoom")) ~= Minimap:GetZoom()
  Minimap:SetZoom(zoom)
end

-- Addons that change the minimap's shape say so in a function: "SQUARE", or which corners are still round.
-- right and up are the position from the middle.
local function Rounded(shape, right, up)
  local side, level = right < 0 and "LEFT" or "RIGHT", up > 0 and "TOP" or "BOTTOM"

  if not shape or shape == "ROUND" then
    return true
  elseif find(shape, "^SIDE") then
    return shape == "SIDE-" .. side or shape == "SIDE-" .. level
  elseif find(shape, "^CORNER") then
    return shape == "CORNER-" .. level .. side
  elseif find(shape, "^TRICORNER") then
    -- named after the corner in the middle of the three
    return shape ~= "TRICORNER-" .. (up > 0 and "BOTTOM" or "TOP") .. (right < 0 and "RIGHT" or "LEFT")
  end

  return false
end

local function OnEnter(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  FF.Tip(GameTooltip, self.group.spot, self.group.count)
  GameTooltip:Show()
end

-- Ebonhold's own interface, like many others, collects every button that is attached to the minimap in a drawer. So an
-- icon must not be a button.
local function Pin(index)
  local pin = pins[index]

  if not pin then
    pin = CreateFrame("Frame", nil, holder)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints()
    pin:EnableMouse(true)
    pin:SetScript("OnEnter", OnEnter)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:SetScript("OnHide", function(self)
      if GameTooltip:IsOwned(self) then
        GameTooltip:Hide()
      end
    end)
    pin:SetScript("OnMouseUp", function(self, which)
      GameTooltip:Hide()
      FF.Pick(self.group.spot, which)
    end)
    pin:Hide()
    pins[index] = pin
  end

  return pin
end

-- everything around, with what would overlap put together; a group sits where its first one is
local function Collect(m, x, y, across, perYard, size)
  local reach, near = across / 2 * sqrt(2) + AHEAD, MERGE / perYard

  count = 0

  for _, spot in ipairs(FF.spots[m] or {}) do
    local yards = FF.Left(spot) and FF.Yards(spot, x, y)

    if yards and yards <= reach then
      local home

      for index = 1, count do
        local group = groups[index]

        if group.kind == spot.kind and not group.radius == not spot.radius and group.sure == FF.Sure(spot)
          and FF.Yards(spot, group.x, group.y) < near then
          home = group
          break
        end
      end

      if home then
        home.count = home.count + 1

        if yards < home.yards then
          home.spot, home.yards = spot, yards
        end
      else
        count = count + 1
        groups[count] = { spot = spot, yards = yards, kind = spot.kind, radius = spot.radius, sure = FF.Sure(spot), x = spot.x,
          y = spot.y, count = 1 }
      end
    end
  end

  for _, place in ipairs(FF.Pinned(m)) do
    if FF.Yards(place, x, y) <= reach then
      count = count + 1
      groups[count] = { spot = place, yards = 0, kind = place.kind, x = place.x, y = place.y, count = 1 }
    end
  end

  for index = 1, count do
    local group, pin = groups[index], Pin(index)

    pin.group = group
    FF.Paint(pin.icon, group.spot)
    pin:SetWidth(size)
    pin:SetHeight(size)
    -- Gifts are the rare ones, so they lie on top
    pin:SetFrameLevel(holder:GetFrameLevel() + (group.kind == "p" and 1 or 2))
  end

  for index = count + 1, #pins do
    pins[index]:Hide()
  end
end

local function Clear()
  for _, pin in ipairs(pins) do
    pin:Hide()
  end

  count, since, drawnX = 0, EVERY, nil
end

local function Update(_, elapsed)
  local x, y, _, m = FF.Here()

  since = since + elapsed

  if not x then
    if count > 0 then
      Clear()
    end

    return
  end

  -- An interface may scale the minimap, what is attached to it, or both. All of this is in the icons' own unit.
  local scale = holder:GetEffectiveScale()
  local width, size = Minimap:GetWidth() * Minimap:GetEffectiveScale() / scale, SIZE * UIParent:GetEffectiveScale() / scale
  local across = (inside and INSIDE or OPEN)[Minimap:GetZoom()] or OPEN[0]
  local perYard = width / across
  local moved = false

  if since >= EVERY then
    since, moved = 0, true
    Collect(m, x, y, across, perYard, size)
  end

  if count == 0 then
    return
  end

  local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
  local shape = GetMinimapShape and GetMinimapShape()

  if not moved and x == drawnX and y == drawnY and facing == drawnFacing and across == drawnAcross and shape == drawnShape
    and width == drawnWidth then
    return
  end

  drawnX, drawnY, drawnFacing, drawnAcross, drawnShape, drawnWidth = x, y, facing, across, shape, width

  local c, s, edge = cos(facing), sin(facing), (width - size) / 2

  for index = 1, count do
    local pin, group = pins[index], groups[index]
    -- x runs north and y runs west
    local right, up = (y - group.y) * perYard, (group.x - x) * perYard

    right, up = right * c + up * s, up * c - right * s

    if (Rounded(shape, right, up) and sqrt(right * right + up * up) or max(right, -right, up, -up)) <= edge then
      pin:SetPoint("CENTER", Minimap, "CENTER", right, up)
      pin:Show()
    else
      pin:Hide()
    end
  end
end

function FF.SetMinimap(on)
  FF.db.minimap = on

  if on then
    holder:Show()
  else
    holder:Hide()
  end
end

function FF.StartMinimap()
  holder = CreateFrame("Frame", nil, Minimap)
  holder:SetAllPoints()
  holder:SetFrameLevel(Minimap:GetFrameLevel() + 3)
  holder:RegisterEvent("MINIMAP_UPDATE_ZOOM")
  holder:RegisterEvent("PLAYER_ENTERING_WORLD")
  holder:SetScript("OnEvent", LookInside)
  holder:SetScript("OnUpdate", Update)
  holder:SetScript("OnHide", Clear)
  LookInside()
  FF.SetMinimap(FF.db.minimap)
end
