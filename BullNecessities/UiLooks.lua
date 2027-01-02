-- How the pieces of MooUI look: bars, thin edges, words with an outline, icons and a soft light around something. All of it is made out of three small pictures, and the colors are the ones that players know.

local _, BN = ...
local CreateFrame = CreateFrame         -- these belong to frames of the game's own kind, which are never raised by an addon

local My = BN.MooUI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local BAR, GLOW = BN.ART .. "UiBar", BN.ART .. "UiGlow"

My.HORN = BN.ART .. "UiHorn"

-- the colors of what somebody casts with, by the game's own numbers: mana, rage, focus, energy, a pet's mood, and runic power
My.POWERS = { [0] = { 0.27, 0.53, 0.96 }, { 0.86, 0.22, 0.2 }, { 0.95, 0.55, 0.28 }, { 0.98, 0.86, 0.3 }, { 0.3, 0.8, 0.45 }, nil, { 0.16, 0.78, 0.95 } }

local FOE, NEUTRAL, FRIEND, GONE = { 0.82, 0.25, 0.2 }, { 0.88, 0.72, 0.24 }, { 0.33, 0.68, 0.31 }, { 0.42, 0.4, 0.44 }
local CALM = { 0.2, 0.22, 0.265 }

-- A thin line has to be whole pixels thick, or one side of a frame gets twice as strong as the other. How many units that is depends on the size that its piece has, so it's measured again after each change.
local rims = setmetatable({}, { __mode = "k" })

local function Thin(frame, lines)
  local thick = MooSkin.Pixel(frame) * max(1, floor(My.Points() / 1080 + 0.25))

  if lines.thick == thick then
    return
  end

  lines.thick = thick
  lines[1]:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -thick, 0)
  lines[1]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", thick, thick)
  lines[2]:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -thick, 0)
  lines[2]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", thick, -thick)
  lines[3]:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0)
  lines[3]:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -thick, 0)
  lines[4]:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
  lines[4]:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", thick, 0)
end

-- after something has another size, or the screen does
function My.Sharpen()
  for frame, lines in pairs(rims) do
    Thin(frame, lines)
  end
end

-- A thin dark edge around something, just outside of it. It gets back a function that gives it another color.
function My.Edge(frame, red, green, blue)
  local lines = {}

  for index = 1, 4 do
    lines[index] = frame:CreateTexture(nil, "BORDER")
    lines[index]:SetTexture(red or 0, green or 0, blue or 0, 1)
  end

  rims[frame] = lines
  Thin(frame, lines)

  return function(one, two, three)
    for _, line in ipairs(lines) do
      line:SetTexture(one or 0, two or 0, three or 0, 1)
    end
  end
end

-- Gives a picture to a texture, but only when it's another one than before: some of them are asked for ten times a second.
function My.Picture(texture, path)
  if texture.is ~= path then
    texture.is = path
    texture:SetTexture(path)
  end
end

-- the dark ground behind something
function My.Ground(frame, alpha)
  local ground = frame:CreateTexture(nil, "BACKGROUND")

  ground:SetAllPoints()
  ground:SetTexture(0.045, 0.051, 0.064, alpha or 0.88)

  return ground
end

-- Something is nearly over: then all of the bar is red, because what's left of it is hardly wide enough to see its color.
function My.Late(bar, late)
  if bar.isLate ~= late then
    bar.isLate = late
    bar.ground:SetTexture(late and 0.5 or 0.045, late and 0.09 or 0.051, late and 0.08 or 0.064, late and 0.94 or 0.88)
    bar:SetStatusBarColor(late and 0.92 or 0.5, late and 0.26 or 0.42, late and 0.2 or 0.7)
  end
end

function My.Bar(parent, width, height, bare)
  local bar = CreateFrame("StatusBar", nil, parent)

  bar:SetWidth(width)
  bar:SetHeight(height)
  bar:SetStatusBarTexture(BAR)
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(1)

  if not bare then
    bar.ground = My.Ground(bar)
    bar.Rim = My.Edge(bar)
  end

  return bar
end

-- Words on it. The letters are the ones of this addon, so they work in every language, and an outline makes them readable on any color.
function My.Words(parent, size, side, plain)
  local words = MooSize.Text(parent, size and size < 11 and "GameFontHighlightSmall" or "GameFontHighlight")
  local file = words:GetFont()

  if file and size then
    words:SetFont(file, size, not plain and "OUTLINE" or nil)

    if not words:GetFont() then
      words:SetFontObject("GameFontHighlightSmall")
    end
  end

  words:SetJustifyH(side or "LEFT")
  -- an outline and a shadow at once only smear small letters
  words:SetShadowColor(0, 0, 0, 0)

  return words
end

-- Makes words bigger or smaller that are there already
function My.Letters(words, size)
  if words.size ~= size then
    local file = words:GetFont()

    words.size = size

    if file then
      words:SetFont(file, size, "OUTLINE")
    end
  end
end

-- a picture without the frame that every icon of the game has
function My.Icon(parent, size)
  local icon = CreateFrame("Frame", nil, parent)

  icon:SetWidth(size)
  icon:SetHeight(size)
  My.Ground(icon)
  icon.Rim = My.Edge(icon)
  icon.art = icon:CreateTexture(nil, "ARTWORK")
  icon.art:SetAllPoints()
  icon.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  return icon
end

-- A soft light around a frame, far units outside of it. The picture is a square, and stretched over a wide bar its ends would be gone. So its corners keep their shape, and only what's between them grows.
local BEND = 0.28                       -- so much of the picture is a corner

function My.Glow(frame, far)
  far = far or 7

  local pieces = {}

  for index, one in ipairs({ { 1, 2 }, { 0, 2 }, { 2, 2 }, { 0, 1 }, { 2, 1 }, { 0, 0 }, { 1, 0 }, { 2, 0 } }) do
    local column, row = one[1], one[2]  -- from the left and from below
    local piece = frame:CreateTexture(nil, "BACKGROUND")

    piece:SetTexture(GLOW)
    piece:SetTexCoord(column == 0 and 0 or column == 1 and BEND or 1 - BEND, column == 0 and BEND or column == 1 and 1 - BEND or 1, row == 2 and 0 or row == 1 and BEND or 1 - BEND,
      row == 2 and BEND or row == 1 and 1 - BEND or 1)
    piece:SetPoint("BOTTOMLEFT", frame, (row == 2 and "TOP" or "BOTTOM") .. (column == 2 and "RIGHT" or "LEFT"), column == 0 and -far or column == 1 and far or -far, row == 1 and far or -far)
    piece:SetPoint("TOPRIGHT", frame, (row == 0 and "BOTTOM" or "TOP") .. (column == 0 and "LEFT" or "RIGHT"), column == 1 and -far or far, row == 1 and -far or far)
    pieces[index] = piece
  end

  -- the first one stands for all of them
  local glow = pieces[1]

  for _, what in ipairs({ "Show", "Hide", "SetAlpha", "SetVertexColor", "SetBlendMode" }) do
    local own = {}

    for index, piece in ipairs(pieces) do
      own[index] = piece[what]
    end

    glow[what] = function(_, ...)
      for index, piece in ipairs(pieces) do
        own[index](piece, ...)
      end
    end
  end

  glow:SetBlendMode("ADD")
  glow:Hide()

  return glow
end

-- which color somebody has: his class, or what he thinks of you
function My.ColorOf(unit)
  if UnitIsPlayer(unit) or unit == "vehicle" then
    local color = RAID_CLASS_COLORS[select(2, UnitClass(unit)) or ""]

    if color then
      return color.r, color.g, color.b
    end
  elseif unit == "pet" then
    local color = RAID_CLASS_COLORS[BN.class or ""]

    if color then
      return color.r * 0.82, color.g * 0.82, color.b * 0.82
    end
  end

  if UnitIsTapped(unit) and not UnitIsTappedByPlayer(unit) then
    return GONE[1], GONE[2], GONE[3]
  end

  local mood = UnitReaction(unit, "player")
  local color = mood and (mood >= 5 and FRIEND or mood == 4 and NEUTRAL) or FOE

  return color[1], color[2], color[3]
end

-- the color of a health bar, by what the layout says, and the one for the name on it
function My.HealthColor(unit, part)
  local how = My.Layout().health
  local red, green, blue = My.ColorOf(unit)

  if how == "calm" then
    return CALM[1], CALM[2], CALM[3], red, green, blue
  elseif how == "smooth" then
    -- green, then yellow, then red
    return min(1, 2 - part * 2) * 0.86, min(1, part * 2) * 0.74, 0.16, red, green, blue
  end

  return red * 0.86, green * 0.86, blue * 0.86, 1, 1, 1
end

-- "812M", and "2.31B" for what's beyond that: health gets that high on the high Torments
function My.Short(number)
  return number >= 1e9 and format("%.2fB", number / 1e9) or BN.Short(number)
end

-- what stands on a health bar: how much it is, and how many percent. Both can be empty.
function My.HealthWords(health, most)
  local how = My.Layout().texts
  local part = most > 0 and health / most or 0
  -- 99.6% isn't full, and somebody with one life left isn't dead
  local percent = part >= 1 and "" or max(health > 0 and 1 or 0, floor(part * 100)) .. "%"

  if how == "none" then
    return "", ""
  elseif how == "percent" then
    return "", percent
  elseif how == "full" then
    return format("%s / %s", BN.Number(health), BN.Number(most)), ""
  end

  return My.Short(health), percent
end

-- the seconds that something still has: "2:14", "41", "3.2"
function My.Left(seconds)
  if seconds >= 3600 then
    return format("%dh", floor(seconds / 3600 + 0.5))
  elseif seconds >= 90 then
    return format("%dm", floor(seconds / 60 + 0.5))
  elseif seconds >= 6 then
    return format("%d", floor(seconds + 0.5))
  end

  return format("%.1f", max(0, seconds))
end
