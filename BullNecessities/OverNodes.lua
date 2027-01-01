-- Herbs, ore, chests and fishing pools on the map over the screen, and the dots of the game's own minimap, because that one is gone meanwhile (Moophisto's order, December 30, 2026).
--
-- A small dot is a place where one can come up, the brighter the more likely it is. A picture with a rim means that somebody has seen it there. A gray dot with a clock has been gathered, and the clock says when
-- the next one is due.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Over, Nodes = BN.UI, BN.Over, BN.Nodes
local max, min, sqrt = math.max, math.min, math.sqrt

local MOST, FAR = 130, 900              -- so many at once, and at most so many yards away
local STEP, REST = 12, 2                -- it looks again after so many yards, or so many seconds
local PIC, RIM = 16, 22                 -- how big a picture is, and what's around it
local TINT = { h = { 0.45, 0.92, 0.35 }, o = { 1, 0.6, 0.22 }, c = { 1, 0.86, 0.3 }, f = { 0.35, 0.72, 1 } }

Nodes.TINT = TINT

local layer
local dots, pics, clocks = {}, {}, {}   -- the textures and words, used again and again
local drawn = {}                        -- what it was drawn for last
local shown = 0

local function Dot(index)
  if not dots[index] then
    dots[index] = layer:CreateTexture(nil, "ARTWORK")
    dots[index]:SetTexture(BN.ART .. "Dot")
  end

  return dots[index]
end

local function Pic(index)
  if not pics[index] then
    pics[index] = UI.Icon(layer, 0, 0, PIC, "OVERLAY")
  end

  return pics[index]
end

local function Clock(index)
  if not clocks[index] then
    clocks[index] = BN.Reads(MooSize.Text(layer, "GameFontNormalSmall"))
  end

  return clocks[index]
end

local function HideFrom(pool, index)
  for place = index, #pool do
    pool[place]:Hide()
  end
end

local function Paint(board, at)
  if not BN.opt.overnodes or not BN.Does("nodes") then
    if shown > 0 then
      shown = 0
      layer:Hide()
    end

    drawn.at = nil

    return
  elseif not layer then
    layer = CreateFrame("Frame", nil, board)
    layer:SetAllPoints(board)
    layer:SetFrameLevel(board:GetFrameLevel() + 1)
  end

  local now = GetTime()
  local far = drawn.at and (at.north - drawn.north) ^ 2 + (at.west - drawn.west) ^ 2 or 0

  if drawn.at and far < STEP ^ 2 and now - drawn.at < REST and drawn.scale == at.scale and drawn.file == at.file and drawn.level == at.level and drawn.turn == Nodes.Turn() then
    return
  end

  drawn.at, drawn.north, drawn.west, drawn.scale, drawn.file, drawn.level, drawn.turn = now, at.north, at.west, at.scale, at.file, at.level, Nodes.Turn()

  local map = Nodes.Here()
  local round, pic, clock, count = 0, 0, 0, 0
  local clear = max(0.65, at.clear)

  for _, one in ipairs(map and Nodes.Around(map, at.north, at.west, min(FAR, sqrt(at.wide ^ 2 + at.high ^ 2) / 2 / at.scale + STEP), MOST) or {}) do
    local place = one.place
    local x, y = at.x + (at.west - place.west) * at.scale, at.y + (place.north - at.north) * at.scale
    local kind = Nodes.What(place)
    local tint = TINT[Nodes.Kind(kind)[1]]

    count, round = count + 1, round + 1

    local dot = Dot(round)
    local size = one.status == "there" and RIM or one.status == "gone" and 6 or 5 + one.number / 25

    dot:SetWidth(size)
    dot:SetHeight(size)
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", board, "CENTER", x, y)

    if one.status == "gone" and one.number > Nodes.LONG then
      -- in a dungeon there's no next one before it's reset
      dot:SetVertexColor(0.45, 0.43, 0.46, clear * 0.7)
    elseif one.status == "gone" then
      dot:SetVertexColor(0.55, 0.53, 0.56, clear * 0.85)
      clock = clock + 1

      local words = Clock(clock)

      words:SetText(Nodes.Clock(one.number))
      words:SetTextColor(tint[1], tint[2], tint[3])
      words:SetAlpha(clear)
      words:ClearAllPoints()
      words:SetPoint("TOP", dot, "BOTTOM", 0, 0)
      words:Show()
    else
      dot:SetVertexColor(tint[1], tint[2], tint[3], one.status == "there" and clear or clear * (0.5 + one.number / 200))
    end

    dot:Show()

    if one.status == "there" then
      pic = pic + 1

      local picture = Pic(pic)

      picture:SetTexture(Nodes.Icon(kind))
      picture:SetAlpha(clear)
      picture:ClearAllPoints()
      picture:SetPoint("CENTER", dot)
      picture:Show()
    end
  end

  HideFrom(dots, round + 1)
  HideFrom(pics, pic + 1)
  HideFrom(clocks, clock + 1)
  shown = count
  UI.Show(layer, count > 0)
end

-- how many are on it right now, for tests and for the small window
function Nodes.Shown()
  return shown, dots, pics, clocks
end

Over.Layer(Paint)

-- The dots of the game's own minimap: whatever you're tracking, your group, quest givers. No addon gets to know where they are, but the game can draw them once more: a second minimap that has no ground, as
-- wide as the same piece of the world is on this map. When the game doesn't want that there's simply nothing to be seen.
-- Off unless somebody wants it: the game seems to keep only one shape for all minimaps, and with the see-through one of the second the first had no ground left, only its dots (seen on a picture, 2027-01-01).

local mini, failed                      -- that second minimap
local zoomed                            -- how close the first one was before

local function Turned(on)
  -- one that turns with you can't lie on a map that doesn't. It's set back afterwards, also when the game has stopped in between.
  if on and GetCVar("rotateMinimap") == "1" then
    BN.db.rotates = true
    SetCVar("rotateMinimap", "0")
  elseif not on and BN.db.rotates then
    BN.db.rotates = nil
    SetCVar("rotateMinimap", "1")
  end
end

-- The ground of the first minimap. After it has been away the game doesn't always draw it again before it's zoomed, and when there has been a second one it gets its own shape back, too.
function Over.Ground()
  if not Minimap then
    return
  elseif mini then
    local dragon = _G.DragonUI
    local part = type(dragon) == "table" and dragon.MinimapModule

    if type(part) == "table" and type(part.ReapplyMinimapTextures) == "function" then
      part.activeMask = nil             -- it only sets a shape that it doesn't think is there already
      BN.Call(part.ReapplyMinimapTextures)
    else
      local shape = _G.GetMinimapShape

      Minimap:SetMaskTexture(type(shape) == "function" and shape() == "SQUARE" and "Interface\\Buttons\\WHITE8X8" or "Textures\\MinimapMask")
    end
  end

  local zoom = Minimap:GetZoom()

  Minimap:SetZoom(zoom < 2 and zoom + 1 or zoom - 1)
  Minimap:SetZoom(zoom)
end

local function Away()
  if mini and mini:IsShown() then
    mini:Hide()
    Turned(false)

    if zoomed and Minimap:GetZoom() ~= zoomed then
      Minimap:SetZoom(zoomed)
    end

    zoomed = nil
    Over.Ground()
  end
end

local function Dots(board, at, frame)
  -- only instead of the first one, not next to it
  if failed or not BN.opt.overdots or MinimapCluster and MinimapCluster:IsShown() then
    return Away()
  elseif not mini then
    local ok, one = pcall(_G.CreateFrame, "Minimap", "BullNecessitiesOverDots", frame)

    if not ok or type(one) ~= "table" or not one.SetMaskTexture then
      failed = true
      return
    end

    mini = one
    mini:Hide()
    mini:EnableMouse(false)
    mini:SetPoint("CENTER", frame, "CENTER")
    mini:SetMaskTexture(BN.ART .. "Clear")
    mini:SetFrameLevel(board:GetFrameLevel() + 2)
    -- the ground is see-through twice, in case that one of the two doesn't count
    mini:SetAlpha(0.02)
  end

  if not mini:IsShown() then
    zoomed = Minimap:GetZoom()
    Turned(true)
    mini:Show()
    mini:SetZoom(0)
  end

  local size = Nodes.Yards(0, Nodes.Roof()) * at.scale

  if not mini.size or math.abs(mini.size - size) > 0.5 then
    mini.size = size
    mini:SetWidth(size)
    mini:SetHeight(size)
  end
end

Over.Layer(Dots)
BN.On("PLAYER_LOGOUT", function() BN.Safe(Away) end)
BN.Start(function()
  if BN.db.rotates then
    Turned(false)
  end

  BN.Every(1, function()
    if mini and mini:IsShown() and not Over.Shown() then
      Away()
    end
  end)
end)
