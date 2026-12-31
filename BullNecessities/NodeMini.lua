-- Herbs, ore, chests and fishing pools on the minimap: a small dot where one can come up, a picture where somebody has seen one, gray where it has just been gathered (Moophisto's order, December 30,
-- 2026). The mouse goes through all of them, so the game's own dots below still say what they are.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Nodes = BN.UI, BN.Nodes
local cos, find, max, sin, sqrt = math.cos, string.find, math.max, math.sin, math.sqrt

local MOST = 36                         -- so many at once
local LOOK, STEP = 2, 14                -- it looks again after so many seconds, or so many yards
local PACE = 0.04                       -- seconds between two moves of the dots
local AHEAD = 24                        -- yards around it that are ready before they come in
local PIC, RIM = 11, 15                 -- how big a picture is, and what's around it

local holder
local dots, pics = {}, {}
local around, count = {}, 0
local waited = 0
local at = {}                           -- where and how it was drawn last
local shown = 0

-- An addon that gives the minimap another shape says so in a function: "SQUARE", or which of its corners are still round. right, up: from its middle
local function Round(shape, right, up)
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

local function Dot(index)
  if not dots[index] then
    dots[index] = holder:CreateTexture(nil, "ARTWORK")
    dots[index]:SetTexture(BN.ART .. "Dot")
    pics[index] = UI.Icon(holder, 0, 0, PIC, "OVERLAY")
  end

  return dots[index], pics[index]
end

local function Clear(from)
  for index = from, #dots do
    dots[index]:Hide()
    pics[index]:Hide()
  end
end

-- what's around, and how each of them looks. The places stay, only the dots move.
local function Look(map, north, west, across)
  around = Nodes.Around(map, north, west, across / 2 + AHEAD, MOST)
  count = #around

  for index, one in ipairs(around) do
    local dot, pic = Dot(index)
    local kind = Nodes.What(one.place)
    local tint = Nodes.TINT[Nodes.Kind(kind)[1]]
    local size = one.status == "there" and RIM or one.status == "gone" and 4 or 5

    dot:SetWidth(size)
    dot:SetHeight(size)
    one.picture = one.status == "there"

    if one.status == "gone" then
      dot:SetVertexColor(0.6, 0.58, 0.62, 0.8)
    else
      dot:SetVertexColor(tint[1], tint[2], tint[3], one.picture and 1 or 0.5 + one.number / 200)
    end

    if one.picture then
      pic:SetTexture(Nodes.Icon(kind))
    end
  end

  Clear(count + 1)
end

local function Move(_, passed)
  waited = waited + passed

  if waited < PACE then
    return
  end

  waited = 0

  local map, north, west = Nodes.Here()

  if not map then
    if count > 0 then
      around, count, shown, at.when = {}, 0, 0, nil
      Clear(1)
    end

    return
  end

  -- another interface may scale the minimap, what hangs on it, or both. All of this counts in the size of our own dots.
  local wide = Minimap:GetWidth() * Minimap:GetEffectiveScale() / holder:GetEffectiveScale()
  local across = Nodes.Yards(Minimap:GetZoom(), Nodes.Roof())
  local now, new = GetTime(), false

  if not at.when or now - at.when > LOOK or at.turn ~= Nodes.Turn() or at.map ~= map or at.across ~= across or (north - at.fromnorth) ^ 2 + (west - at.fromwest) ^ 2 > STEP ^ 2 then
    at.when, at.turn, at.map, at.across, at.fromnorth, at.fromwest, new = now, Nodes.Turn(), map, across, north, west, true
    Look(map, north, west, across)
  end

  if count == 0 then
    shown = 0
    return
  end

  local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or 0
  local shape = type(_G.GetMinimapShape) == "function" and _G.GetMinimapShape() or nil

  if not new and north == at.north and west == at.west and facing == at.facing and shape == at.shape and wide == at.wide then
    return
  end

  at.north, at.west, at.facing, at.shape, at.wide, shown = north, west, facing, shape, wide, 0

  local yard, c, s, edge = wide / across, cos(facing), sin(facing), wide / 2 - 4

  for index = 1, count do
    local one, dot, pic = around[index], dots[index], pics[index]
    -- north is up and west is left
    local right, up = (west - one.place.west) * yard, (one.place.north - north) * yard

    right, up = right * c + up * s, up * c - right * s

    local inside = (Round(shape, right, up) and sqrt(right * right + up * up) or max(right, -right, up, -up)) < (one.picture and edge - 3 or edge)

    if inside then
      dot:ClearAllPoints()
      dot:SetPoint("CENTER", holder, "CENTER", right, up)
      shown = shown + 1

      if one.picture then
        pic:ClearAllPoints()
        pic:SetPoint("CENTER", dot)
      end
    end

    UI.Show(dot, inside)
    UI.Show(pic, inside and one.picture)
  end
end

-- how many are on it right now, for tests
function Nodes.OnMini()
  return shown, dots, pics
end

BN.View(function()
  local on = BN.opt.nodemini and BN.Does("nodes")

  if on and not holder then
    holder = CreateFrame("Frame", nil, Minimap)
    holder:SetAllPoints(Minimap)
    holder:SetFrameLevel(Minimap:GetFrameLevel() + 1)
    holder:SetScript("OnUpdate", function(self, passed) BN.Safe(Move, self, passed) end)
  end

  if holder then
    UI.Show(holder, on)
    at.when = nil
  end
end)
