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
local CALM = { 0.235, 0.2, 0.27 }

-- A thin dark edge around something, just outside of it. It gets back a function that gives it another color.
function My.Edge(frame, red, green, blue, wide)
  local thick = wide or My.Pixel()
  local lines = {}

  for index, one in ipairs({ { "TOPLEFT", -thick, thick, "TOPRIGHT", thick, 0 }, { "BOTTOMLEFT", -thick, 0, "BOTTOMRIGHT", thick, -thick }, { "TOPLEFT", -thick, 0, "BOTTOMLEFT", 0, 0 },
    { "TOPRIGHT", 0, 0, "BOTTOMRIGHT", thick, 0 } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetTexture(red or 0, green or 0, blue or 0, 1)

    -- each of them hangs at two corners, so it grows with the frame
    if index == 1 then
      line:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", -thick, 0)
      line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", thick, thick)
    elseif index == 2 then
      line:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", -thick, 0)
      line:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", thick, -thick)
    elseif index == 3 then
      line:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0)
      line:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -thick, 0)
    else
      line:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0)
      line:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", thick, 0)
    end

    lines[index] = line
  end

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
  ground:SetTexture(0.06, 0.046, 0.078, alpha or 0.86)

  return ground
end

-- Something is nearly over: then all of the bar is red, because what's left of it is hardly wide enough to see its color.
function My.Late(bar, late)
  if bar.isLate ~= late then
    bar.isLate = late
    bar.ground:SetTexture(late and 0.5 or 0.06, late and 0.09 or 0.046, late and 0.08 or 0.078, late and 0.94 or 0.86)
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
  words:SetShadowOffset(1, -1)
  words:SetShadowColor(0, 0, 0, 0.8)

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

-- a soft light around a frame, far units outside of it
function My.Glow(frame, far)
  local glow = frame:CreateTexture(nil, "BACKGROUND")

  glow:SetTexture(GLOW)
  glow:SetPoint("TOPLEFT", -(far or 7), far or 7)
  glow:SetPoint("BOTTOMRIGHT", far or 7, -(far or 7))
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
