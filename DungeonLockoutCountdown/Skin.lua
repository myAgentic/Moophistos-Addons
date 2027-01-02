-- The look of all of Moophisto's windows, in one place: a dark one and a light one. Every page goes on naming its colors the way it always did, and this gives them the tone that fits. So a page needs no second set
-- of colors, and switching is done without a reload.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- MooSkin.Dress(frame): what's made on this frame from now on follows the look. MooSize.Frame does that by itself.
-- MooSkin.Keep(frame): this one and all that's in it keep exactly the colors that they're given: a table of the Cowsino, or a code that a camera reads.
-- MooSkin.Night(frame): the same look, but always the dark one, for what lies over the game's world.
-- MooSkin.Set("dark" or "light"), MooSkin.Mode(). MooSkin.Heard(run): run() after every switch, for what paints itself.
-- MooSkin.Tone(name) = red, green, blue, alpha of one of the tones below. MooSkin.Fill(texture, name, alpha) and MooSkin.Ink(text, name) for new code: always by name, never by numbers.
-- MooSkin.Picked(piece, row, tile): what's picked, neutral with a thin golden line.
-- MooSkin.Soft(frame, layer, radius): a back with round corners. MooSkin.Edge(frame): a thin line around a frame.
-- MooSkin.Hair(line, high): a line that's one or more whole pixels thick, whatever size its window has.

local VERSION = 3

local old = _G.MooSkin

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

-- where the pictures of this addon are: Soft and SoftRim, a white square with round corners and only its rim
local ADDON = ...
local ART = "Interface\\AddOns\\" .. ADDON .. ((ADDON == "DungeonLockoutCountdown" or ADDON == "DungeonLockoutCountdown") and "\\Art\\" or "\\")

local floor, max, min = math.floor, math.max, math.min
local find, format, gsub, lower, match = string.find, string.format, string.gsub, string.lower, string.match
local pairs, tonumber, type = pairs, tonumber, type

local Skin = type(old) == "table" and old or {}

Skin.version = VERSION
_G.MooSkin = Skin

-- ground: a window. card: what lies on it. sunk: where somebody writes, and the empty part of a bar. raised: a button. veil: the mouse is on it. ink, soft, faint: words, from important to hardly.
-- gold: the one thing that comes next, and what's picked. goldink: golden words. good, warn, bad: always with a word or a sign beside them, not everybody can tell them apart.
-- paper: the contour lines on a window, hardly there.
local TONES = {
  dark = { paper = { 1, 1, 1, 0.045 }, ground = { 0.059, 0.067, 0.082 }, card = { 0.098, 0.109, 0.133 }, sunk = { 0.039, 0.045, 0.057 }, raised = { 0.157, 0.172, 0.208 }, high = { 0.235, 0.255, 0.3 }, line = { 1, 1, 1, 0.1 },
    veil = { 1, 1, 1, 0.07 }, ink = { 0.95, 0.955, 0.965 }, soft = { 0.715, 0.74, 0.78 }, faint = { 0.61, 0.64, 0.69 }, gold = { 0.945, 0.71, 0.2 }, ongold = { 0.09, 0.07, 0.03 }, goldink = { 0.965, 0.78, 0.39 },
    good = { 0.3, 0.84, 0.57 }, warn = { 1, 0.64, 0.37 }, bad = { 1, 0.45, 0.41 } },
  light = { paper = { 0.06, 0.07, 0.09, 0.035 }, ground = { 0.949, 0.945, 0.929 }, card = { 1, 1, 1 }, sunk = { 0.906, 0.898, 0.875 }, raised = { 0.882, 0.874, 0.847 }, high = { 0.8, 0.79, 0.76 }, line = { 0.06, 0.07, 0.09, 0.16 },
    veil = { 0.06, 0.07, 0.09, 0.06 }, ink = { 0.086, 0.094, 0.114 }, soft = { 0.325, 0.345, 0.388 }, faint = { 0.36, 0.38, 0.42 }, gold = { 0.945, 0.71, 0.2 }, ongold = { 0.09, 0.07, 0.03 }, goldink = { 0.5, 0.31, 0 },
    good = { 0.05, 0.43, 0.23 }, warn = { 0.66, 0.25, 0.03 }, bad = { 0.72, 0.13, 0.11 } },
}

Skin.TONES = TONES

-- own pictures that are only one shape in white: they take a tone like words do
local SHAPES = { Wheel = true, Cross = true, Minus = true, Up = true, Down = true, Chevron = true, Dot = true, Ring = true, Tick = true, Thumb = true, Lock = true, Sheets = true, Contours = true, Lens = true, Scan = true, Sun = true, Moon = true, Flat = true, Thread = true, Plus = true, Rows = true, Heads = true, Box = true, Way = true, Star = true, Soft = true, Places = true }
-- and the one that they have when nobody has given them another
local PLAIN = { Tick = "good", Contours = "paper" }

local mode = "dark"
local now = TONES.dark
local heard = {}
local pieces = Skin.pieces or setmetatable({}, { __mode = "k" })         -- everything that has a tone
local hairs = Skin.hairs or setmetatable({}, { __mode = "k" })           -- lines -> { pixels, lies }

Skin.pieces, Skin.hairs = pieces, hairs

local function Light(red, green, blue)
  return 0.299 * red + 0.587 * green + 0.114 * blue
end

local function Mix(one, other, part)
  return one[1] + (other[1] - one[1]) * part, one[2] + (other[2] - one[2]) * part, one[3] + (other[3] - one[3]) * part
end

-- From the darkest to the brightest ground that a page asks for
local STEPS = { { 0, "sunk" }, { 0.035, "sunk" }, { 0.066, "ground" }, { 0.095, "card" }, { 0.185, "raised" }, { 0.34, "high" } }

-- a flat piece: the back of something, a line, a veil over something
local function Flat(red, green, blue, alpha)
  local most, least = max(red, green, blue), min(red, green, blue)
  local warm = red > blue and red >= green

  if alpha < 0.35 and least > 0.82 then
    return now.veil[1], now.veil[2], now.veil[3], mode == "dark" and alpha or alpha * 0.9
  elseif alpha < 0.36 and most < 0.02 then
    return 0, 0, 0, mode == "dark" and alpha or alpha * 0.25
  elseif warm and red > 0.84 and blue < 0.5 and green > 0.55 then
    return now.gold[1], now.gold[2], now.gold[3], alpha
  elseif most <= 0.36 and (not warm or most - least < 0.06) then
    local bright = Light(red, green, blue)

    for index = 2, #STEPS do
      if bright <= STEPS[index][1] or index == #STEPS then
        local from, to = STEPS[index - 1], STEPS[index]
        local a, b, c = Mix(now[from[2]], now[to[2]], max(0, min(1, (bright - from[1]) / (to[1] - from[1]))))

        return a, b, c, alpha
      end
    end
  elseif mode == "light" and most <= 0.5 then
    -- a dark ground with a color of its own becomes a pale one
    local k = 1 / max(0.01, most)
    local a, b, c = Mix(now.card, { red * k, green * k, blue * k }, 0.22)

    return a, b, c, alpha
  end

  return red, green, blue, alpha
end

local function Bend(value)
  return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
end

local function Shine(red, green, blue)
  return 0.2126 * Bend(red) + 0.7152 * Bend(green) + 0.0722 * Bend(blue)
end

-- words: on a light ground each color gets so dark that it can be read there, and stays the same color
local function Wrote(red, green, blue)
  local most, least = max(red, green, blue), min(red, green, blue)
  local gold = red > 0.85 and green > 0.6 and green < 0.95 and blue < 0.62 and red - blue > 0.3

  if most - least < 0.16 then
    -- white to gray
    if most >= 0.88 then
      return now.ink[1], now.ink[2], now.ink[3]
    elseif most >= 0.62 then
      return now.soft[1], now.soft[2], now.soft[3]
    elseif most >= 0.3 then
      return now.faint[1], now.faint[2], now.faint[3]
    end

    return red, green, blue
  elseif gold then
    return now.goldink[1], now.goldink[2], now.goldink[3]
  elseif mode == "light" then
    -- 5.5 to 1 against the darkest ground, which is 7 to 1 and more on a card: narrow letters need more than the 4.5 that everybody can read
    local ground = Shine(now.sunk[1], now.sunk[2], now.sunk[3]) + 0.05
    local k = 1

    while k > 0.1 and ground / (Shine(red * k, green * k, blue * k) + 0.05) < 5.5 do
      k = k - 0.04
    end

    return red * k, green * k, blue * k
  end

  return red, green, blue
end

-- Each color is worked out once in each look. A color is kept as one number, so a piece only has to remember that.
local flats, inks, codes = {}, {}, {}
local nights = {}                       -- the same for what stays dark while the rest is light

-- run(...) as if the dark look was on
local function AsDark(run, ...)
  local look, tones, a, b, c = mode, now, flats, inks, codes

  mode, now = "dark", TONES.dark
  flats, inks, codes = nights[1] or {}, nights[2] or {}, nights[3] or {}
  nights[1], nights[2], nights[3] = flats, inks, codes

  local got = run(...)

  mode, now, flats, inks, codes = look, tones, a, b, c

  return got
end

local function Key(red, green, blue, alpha)
  return ((floor(red * 255 + 0.5) * 256 + floor(green * 255 + 0.5)) * 256 + floor(blue * 255 + 0.5)) * 256 + floor((alpha or 1) * 255 + 0.5)
end

local function Split(key)
  return floor(key / 16777216) / 255, floor(key / 65536) % 256 / 255, floor(key / 256) % 256 / 255, key % 256 / 255
end

local function FlatOf(key)
  local one = flats[key]

  if not one then
    one = { Flat(Split(key)) }
    flats[key] = one
  end

  return one
end

local function InkOf(key)
  local one = inks[key]

  if not one then
    local red, green, blue, alpha = Split(key)

    one = { Wrote(red, green, blue) }
    one[4] = alpha
    inks[key] = one
  end

  return one
end

local function Code(hex)
  local one = codes[hex]

  if not one then
    local color = InkOf(Key(tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255))

    one = format("|cff%02x%02x%02x", floor(color[1] * 255 + 0.5), floor(color[2] * 255 + 0.5), floor(color[3] * 255 + 0.5))
    codes[hex] = one
  end

  return one
end

-- the colors inside of a text
function Skin.Words(text)
  if type(text) == "string" and find(text, "|c", 1, true) then
    return (gsub(text, "|c%x%x(%x%x%x%x%x%x)", Code))
  end

  return text
end

-- Pieces. What the game itself does is kept under a name with an underscore.

local Paint

function Paint(piece)
  if piece.night and mode == "light" then
    return AsDark(Paint, piece)
  end

  local tone = piece.tone

  -- one with round corners is made of several pieces, and they all look the same
  if piece.round then
    for _, other in ipairs(piece.round) do
      other.named, other.thin, other.tone, other.night = piece.named, piece.thin, tone, piece.night
      Paint(other)
    end
  end

  if piece.named then
    local one = now[piece.named]

    if piece.ink then
      piece:_SetTextColor(one[1], one[2], one[3])
    elseif piece.flat or piece.shape then
      piece:_SetVertexColor(one[1], one[2], one[3], piece.thin or one[4] or 1)
    else
      piece:_SetTexture(one[1], one[2], one[3], piece.thin or one[4] or 1)
    end
  elseif not tone then
    return
  elseif piece.ink then
    local one = InkOf(tone)

    piece:_SetTextColor(one[1], one[2], one[3], one[4])
  elseif piece.shape then
    local one = InkOf(tone)

    piece:_SetVertexColor(one[1], one[2], one[3], one[4])
  elseif piece.flat then
    local one = FlatOf(tone)

    piece:_SetVertexColor(one[1], one[2], one[3], one[4])
  else
    local one = FlatOf(tone)

    piece:_SetTexture(one[1], one[2], one[3], one[4])
  end
end

-- back to a plain one without round corners
local function Square(piece)
  if piece.round then
    for _, other in ipairs(piece.round) do
      other:Hide()
    end

    piece.round = nil
    piece:_ClearAllPoints()
    piece:SetAllPoints()
  end
end

-- A flat piece with round corners: piece is its middle, others are the rest. Who gives the middle a picture or another place gets a plain one again.
function Skin.Round(piece, others)
  piece.round = others
  piece._ClearAllPoints, piece._Show, piece._Hide, piece._SetAlpha = piece.ClearAllPoints, piece.Show, piece.Hide, piece.SetAlpha

  function piece:ClearAllPoints()
    Square(self)
    self:_ClearAllPoints()
  end

  for _, what in ipairs({ "Show", "Hide", "SetAlpha" }) do
    piece[what] = function(self, ...)
      for _, other in ipairs(self.round or {}) do
        other[what](other, ...)
      end

      self["_" .. what](self, ...)
    end
  end

  return piece
end

-- a white picture that takes its color like a flat piece does
function Skin.Flat(piece, picture)
  piece:_SetTexture(picture)
  piece.flat, piece.shape = true, nil

  return piece
end

local function SetTexture(self, red, green, blue, alpha)
  self.named = nil

  if type(red) == "number" and green then
    self.tone, self.shape = Key(red, green, blue, alpha), nil
    Paint(self)
  else
    local before = self.shape and self.tone
    local name = type(red) == "string" and match(red, "AddOns\\.+\\(%a+)$") or ""

    Square(self)
    self.flat = nil
    self.shape = SHAPES[name]
    self.tone = self.shape and before or nil
    self.named = self.shape and not before and (PLAIN[name] or "soft") or nil
    self:_SetTexture(red)

    if self.shape then
      Paint(self)
    end
  end
end

local function SetVertexColor(self, red, green, blue, alpha)
  if self.shape then
    self.named, self.tone = nil, Key(red, green, blue, alpha)
    Paint(self)
  else
    self:_SetVertexColor(red, green, blue, alpha)
  end
end

local function SetTextColor(self, red, green, blue, alpha)
  self.named = nil
  self.tone = Key(red, green, blue, alpha)
  Paint(self)
end

local function SetText(self, text)
  self.raw = text
  self:_SetText(mode == "light" and not self.night and Skin.Words(text) or text)
end

-- other letters come with their own color
local function SetFontObject(self, font)
  self:_SetFontObject(font)

  self:SetShadowColor(0, 0, 0, 0)

  Paint(self)
end

-- the words and colors that a font of the game comes with
local FONTS = { { "Disable", 0.5 }, { "Highlight", 1 }, { "Normal", 1 }, { "Chat", 1 }, { "Number", 1 } }

local function Birth(font)
  for _, one in ipairs(FONTS) do
    if type(font) == "string" and find(font, one[1], 1, true) then
      return Key(one[2], one[2], one[2])
    end
  end

  return Key(1, 1, 1)
end

local function Take(piece)
  piece._SetTexture, piece._SetVertexColor = piece.SetTexture, piece.SetVertexColor
  piece.SetTexture, piece.SetVertexColor = SetTexture, SetVertexColor
  pieces[piece] = true

  return piece
end

local function CreateTexture(self, ...)
  local piece = Take(self:_CreateTexture(...))

  piece.night = self.night

  return piece
end

local function CreateFontString(self, name, layer, font)
  local piece = self:_CreateFontString(name, layer, font)

  piece.ink, piece.tone, piece.night = true, Birth(font), self.night
  piece._SetText, piece._SetTextColor, piece._SetFontObject = piece.SetText, piece.SetTextColor, piece.SetFontObject
  piece.SetText, piece.SetTextColor, piece.SetFontObject = SetText, SetTextColor, SetFontObject
  pieces[piece] = true
  -- the game's black shadow behind words makes small ones look smeared, and on a light ground all of them
  piece:SetShadowColor(0, 0, 0, 0)
  Paint(piece)

  return piece
end

-- the knob of a bar that scrolls, which the game makes itself
function Skin.Thumb(slider, picture)
  slider:SetThumbTexture(picture)

  local thumb = slider:GetThumbTexture()

  if thumb and slider._CreateTexture then
    if not thumb._SetTexture then
      Take(thumb).night = slider.night
    end

    thumb:_SetTexture(picture)
    thumb.shape = true
    Skin.Fill(thumb, "faint", 0.6)
  end
end

-- Lines that arrive in a chat. The game can't color them anew, so after a switch they're written again.
local talks = Skin.talks or setmetatable({}, { __mode = "k" })           -- frame -> its last lines
local KEPT = 400

Skin.talks = talks

local function AddMessage(self, text, red, green, blue, ...)
  local lines = not self.night and talks[self]

  if lines then
    lines[#lines + 1] = { text, red, green, blue, ... }

    if #lines > KEPT then
      table.remove(lines, 1)
    end
  end

  if mode == "light" and not self.night then
    local one = InkOf(Key(red or 1, green or 1, blue or 1))

    text, red, green, blue = Skin.Words(text), one[1], one[2], one[3]
  end

  return self:_AddMessage(text, red, green, blue, ...)
end

local DRESS                             -- template -> how it gets this look, see below

-- Is it, or what it's in, one that stays dark?
local function Kept(frame)
  while frame do
    if frame.keepsDark then
      return true
    end

    frame = frame.GetParent and frame:GetParent()
  end

  return false
end

function Skin.Dress(frame, template)
  if frame._CreateTexture or Kept(frame) then
    return frame
  end

  local parent = frame:GetParent()

  frame.night = frame.night or parent and parent.night
  frame._CreateTexture, frame._CreateFontString = frame.CreateTexture, frame.CreateFontString
  frame.CreateTexture, frame.CreateFontString = CreateTexture, CreateFontString

  local kind = frame:GetObjectType()

  if kind == "MessageFrame" or kind == "ScrollingMessageFrame" then
    frame._AddMessage, frame.AddMessage, frame._Clear = frame.AddMessage, AddMessage, frame.Clear
    talks[frame] = {}

    function frame:Clear()
      talks[self] = {}
      self:_Clear()
    end

    frame._SetFontObject, frame._SetFont = frame.SetFontObject, frame.SetFont

    -- no black shadow behind words here either, whatever letters it gets, and not with those that it's born with from a template
    function frame:SetFontObject(font)
      self:_SetFontObject(font)
      self:SetShadowColor(0, 0, 0, 0)
    end

    function frame:SetFont(...)
      local done = self:_SetFont(...)

      self:SetShadowColor(0, 0, 0, 0)

      return done
    end

    frame:SetShadowColor(0, 0, 0, 0)
  elseif kind == "EditBox" then
    frame.ink, frame.tone = true, Key(1, 1, 1)
    frame._SetTextColor, frame._SetFontObject = frame.SetTextColor, frame.SetFontObject
    frame.SetTextColor, frame.SetFontObject = SetTextColor, SetFontObject
    pieces[frame] = true
    Paint(frame)
    frame:SetShadowColor(0, 0, 0, 0)
  end

  if DRESS[template or ""] then
    DRESS[template](frame)
  end

  return frame
end

function Skin.Night(frame)
  frame.night = true

  -- one that the game has a template for has got the look of today already
  for _, piece in ipairs({ frame.soft or false, frame.litsoft or false }) do
    if piece then
      piece.night = true
      Paint(piece)
    end
  end

  if frame.soft then
    Skin.Push(frame)
  end

  return frame
end

function Skin.Keep(frame)
  frame.keepsDark = true

  if frame._CreateTexture then
    frame.CreateTexture, frame.CreateFontString = frame._CreateTexture, frame._CreateFontString
    frame._CreateTexture, frame._CreateFontString = nil, nil
  end

  return frame
end

-- by name

function Skin.Mode()
  return mode
end

function Skin.Tone(name)
  local one = now[name]

  return one[1], one[2], one[3], one[4] or 1
end

function Skin.Fill(piece, name, alpha)
  if piece._SetTexture then
    piece.named, piece.thin = name, alpha
    Paint(piece)
  else
    local one = TONES.dark[name]

    -- a picture keeps its shape, see UI.Art
    piece[piece.picture and "SetVertexColor" or "SetTexture"](piece, one[1], one[2], one[3], alpha or one[4] or 1)
  end

  return piece
end

-- What's picked among several: a neutral shape, and a thin golden line at its left, or below it for a tile. So a golden ground is only ever the button that comes next. piece: the shape behind it, and the line
-- comes and goes with that.
function Skin.Picked(piece, row, tile)
  local line = row:CreateTexture(nil, "ARTWORK")

  if tile then
    line:SetPoint("BOTTOMLEFT", 10, 1)
    line:SetPoint("BOTTOMRIGHT", -10, 1)
    line:SetHeight(2)
  else
    line:SetPoint("TOPLEFT", 0, -5)
    line:SetPoint("BOTTOMLEFT", 0, 5)
    line:SetWidth(2)
  end

  piece.line = Skin.Fill(line, "gold")

  for _, what in ipairs({ "Show", "Hide" }) do
    local does = piece[what]

    piece[what] = function(self)
      line[what](line)
      does(self)
    end
  end

  return Skin.Fill(piece, "veil", 0.1)
end

function Skin.Ink(piece, name)
  if piece._SetTextColor then
    piece.named = name
    Paint(piece)
  else
    local one = TONES.dark[name]

    piece:SetTextColor(one[1], one[2], one[3])
  end

  return piece
end

function Skin.Heard(run)
  heard[#heard + 1] = run
end

-- Lines on whole pixels. At most sizes one unit of a window is a pixel and a bit, and then some lines are one pixel thick and others two.

local high                              -- of the screen, in pixels

local function Pixel(frame)
  if not high then
    high = tonumber(match(GetCVar and GetCVar("gxResolution") or "", "%d+x(%d+)") or nil) or 768
  end

  return 768 / high / max(0.01, frame:GetEffectiveScale() or 1)
end

Skin.Pixel = Pixel

local function Thin(line, how)
  local parent = line:GetParent()

  if parent and parent.GetEffectiveScale then
    local one = Pixel(parent)
    local thick = max(1, floor(how[1] / one + 0.35)) * one

    if how[2] then
      line:SetHeight(thick)
    else
      line:SetWidth(thick)
    end
  end
end

-- lies: it goes from left to right
function Skin.Hair(line, lies, thick)
  hairs[line] = { thick or 1, lies }
  Thin(line, hairs[line])
end

-- A thin line around a frame, with round corners when its back has those. Returns its pieces, so that they can change.
function Skin.Edge(frame, alpha, color)
  alpha = alpha or 0.5

  local lines, far = {}, frame.radius or 0

  local function Color(line)
    if color then
      line:SetTexture(color[1], color[2], color[3], alpha)
    else
      -- what used to be a strong line is still a little stronger than the others
      Skin.Fill(line, "line", alpha >= 0.9 and 0.3 or alpha < 0.1 and 0 or nil)
    end
  end

  for index, side in ipairs({ { "TOPLEFT", far, 0, "TOPRIGHT", -far, 0 }, { "BOTTOMLEFT", far, 0, "BOTTOMRIGHT", -far, 0 }, { "TOPLEFT", 0, -far, "BOTTOMLEFT", 0, far }, { "TOPRIGHT", 0, -far, "BOTTOMRIGHT", 0, far } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetPoint(side[1], side[2], side[3])
    line:SetPoint(side[4], side[5], side[6])
    line:SetWidth(1)
    line:SetHeight(1)
    Skin.Hair(line, index < 3)
    Color(line)
    lines[index] = line
  end

  if far > 0 then
    for index, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
      local bend = Skin.Flat(frame:CreateTexture(nil, "BORDER"), ART .. "SoftRim")
      local right, low = index % 2 == 0, index > 2

      bend:SetPoint(corner)
      bend:SetWidth(far)
      bend:SetHeight(far)
      bend:SetTexCoord(right and 0.75 or 0, right and 1 or 0.25, low and 0.75 or 0, low and 1 or 0.25)
      Color(bend)
      lines[#lines + 1] = bend
    end
  end

  return lines
end

-- x, y: how far it stays away from the sides, and from the upper and lower edge, like what lies behind a picked row. out: how far it goes beyond the left edge. A back with round corners. radius: how round, or nil for the two ends of a button, which are a quarter as wide as it's high.
function Skin.Soft(frame, layer, radius, out, x, y)
  layer, x, y = layer or "BACKGROUND", x or 0, y or 0

  local west = x - (out or 0)           -- where it begins at the left

  local middle = frame:CreateTexture(nil, layer)

  -- what stays dark has no such pieces, see Skin.lua
  if not middle._SetTexture then
    middle:SetPoint("TOPLEFT", west, -y)
    middle:SetPoint("BOTTOMRIGHT", -x, y)

    return middle
  end

  local others = {}

  local function Piece(left, right, top, low)
    local piece = Skin.Flat(frame:CreateTexture(nil, layer), ART .. "Soft")

    piece:SetTexCoord(left, right, top, low)
    others[#others + 1] = piece

    return piece
  end

  if radius then
    for index, corner in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
      local right, low = index % 2 == 0, index > 2
      local piece = Piece(right and 0.75 or 0, right and 1 or 0.25, low and 0.75 or 0, low and 1 or 0.25)

      piece:SetPoint(corner, right and -x or west, low and y or -y)
      piece:SetWidth(radius)
      piece:SetHeight(radius)
    end

    for index = 1, 2 do
      local band = frame:CreateTexture(nil, layer)

      band:SetPoint(index == 1 and "TOPLEFT" or "BOTTOMLEFT", west + radius, index == 1 and -y or y)
      band:SetPoint(index == 1 and "TOPRIGHT" or "BOTTOMRIGHT", -x - radius, index == 1 and -y or y)
      band:SetHeight(radius)
      others[#others + 1] = band
    end

    middle:SetPoint("TOPLEFT", west, -y - radius)
    middle:SetPoint("BOTTOMRIGHT", -x, y + radius)
    frame.radius = layer == "BACKGROUND" and x == 0 and y == 0 and radius or frame.radius
  else
    local left, right = Piece(0, 0.25, 0, 1), Piece(0.75, 1, 0, 1)

    left:SetPoint("TOPLEFT", west, -y)
    left:SetPoint("BOTTOMLEFT", west, y)
    right:SetPoint("TOPRIGHT", -x, -y)
    right:SetPoint("BOTTOMRIGHT", -x, y)

    -- its ends are as round as it's high
    function middle:Bend(high)
      if self.round then
        local wide = floor(high / 4 + 0.5)

        left:SetWidth(wide)
        right:SetWidth(wide)
        self:_ClearAllPoints()
        self:SetPoint("TOPLEFT", west + wide, -y)
        self:SetPoint("BOTTOMRIGHT", -x - wide, y)
      end
    end
  end

  return Skin.Round(middle, others)
end

-- What the game has templates for. Its own pictures are from 2004 and blurry on a large screen, so the parts of a button, a box and so on get this look.

local LETTERS = {}                      -- fonts that follow the look: name -> { font, tone, night }

-- a font with the letters of base and the color of a tone. night: that of the dark look, always.
function Skin.Letters(tone, base, night)
  local name = "MooSkin_" .. tone .. "_" .. base .. "_" .. ADDON .. (night and "_Night" or "")

  if not LETTERS[name] then
    local font = CreateFont(name)

    font:SetFontObject(MooSize.Font(base))
    font:SetShadowColor(0, 0, 0, 0)
    font:SetTextColor(unpack((night and TONES.dark or now)[tone], 1, 3))
    LETTERS[name] = { font, tone, night }
  end

  return LETTERS[name][1]
end

local function Quiet(piece)
  if type(piece) == "table" and piece.SetAlpha then
    piece:SetAlpha(0)
  end
end

local PUSH = { main = { "gold", 1, "ongold" }, quiet = { "raised", 1, "ink" }, danger = { "bad", 0.85, "ongold" }, off = { "raised", 0, "faint" }, tab = { "raised", 0, "soft" } }

local function PushPaint(button)
  local one = PUSH[button.isOff and "off" or button.skinned] or PUSH.quiet
  local large = button.skinbig and "GameFontHighlight" or "GameFontHighlightSmall"

  Skin.Fill(button.soft, one[1], one[2])
  button:SetNormalFontObject(Skin.Letters(one[3], large, button.night))
  button:SetHighlightFontObject(Skin.Letters(one[3], large, button.night))
  button:SetDisabledFontObject(Skin.Letters("faint", large, button.night))
end

-- look: "main" is gold, "quiet" is what a button has by itself, "danger" can't be undone. big: larger letters
function Skin.Push(button, look, big)
  if not button.soft then
    for _, name in ipairs({ "Left", "Middle", "Right" }) do
      Quiet(rawget(button, name))
    end

    for _, name in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
      local get = button["Get" .. name .. "Texture"]

      Quiet(get and get(button))
    end

    button.soft, button.litsoft = Skin.Soft(button), Skin.Fill(Skin.Soft(button, "HIGHLIGHT"), "veil")
    button._Enable, button._Disable, button._SetHeight = button.Enable, button.Disable, button.SetHeight

    function button:Enable()
      self.isOff = nil
      self:_Enable()
      PushPaint(self)
    end

    function button:Disable()
      self.isOff = true
      self:_Disable()
      PushPaint(self)
    end

    function button:SetHeight(size)
      self:_SetHeight(size)

      if self.soft.Bend then
        self.soft:Bend(size)
        self.litsoft:Bend(size)
      end
    end

    button:SetHeight(22)
  end

  button.skinned, button.skinbig = look or button.skinned or "quiet", big or button.skinbig
  PushPaint(button)

  return button
end

-- the cross of a window
local function Close(button)
  for _, name in ipairs({ "Normal", "Pushed", "Disabled", "Highlight" }) do
    local get = button["Get" .. name .. "Texture"]

    Quiet(get and get(button))
  end

  local sign, lit = button:CreateTexture(nil, "OVERLAY"), button:CreateTexture(nil, "HIGHLIGHT")

  for _, one in ipairs({ sign, lit }) do
    one:SetTexture(ART .. "Cross")
    one:SetWidth(13)
    one:SetHeight(13)
    one:SetPoint("CENTER")
  end

  Skin.Fill(sign, "soft")
  Skin.Fill(lit, "ink")
end

-- a thin box, and a tick in it in the color of words
local function Check(tick)
  for _, name in ipairs({ "Normal", "Pushed", "Disabled" }) do
    tick["Set" .. name .. "Texture"](tick, ART .. "Box")
  end

  tick:SetCheckedTexture(ART .. "Tick")
  tick:SetDisabledCheckedTexture(ART .. "Tick")
  tick:SetHighlightTexture(ART .. "Soft")

  for _, name in ipairs({ "Normal", "Pushed", "Disabled", "Checked", "DisabledChecked", "Highlight" }) do
    local get = tick["Get" .. name .. "Texture"]
    local piece = get and get(tick)
    local mark = find(name, "Checked", 1, true)

    if piece then
      piece:ClearAllPoints()
      piece:SetPoint("CENTER")
      piece:SetWidth(mark and 11 or 14)
      piece:SetHeight(mark and 11 or 14)
      piece:SetTexCoord(0, 1, 0, 1)

      if name == "Disabled" or name == "DisabledChecked" then
        piece:SetAlpha(0.45)
      end

      if not piece._SetTexture then
        Take(piece).night = tick.night
      end

      -- an empty one is a clear line around nothing
      Skin.Flat(piece, ART .. (mark and "Tick" or name == "Highlight" and "Soft" or "Box"))
      Skin.Fill(piece, mark and "ink" or name == "Highlight" and "veil" or "faint")
    end
  end
end

-- the game's line to write in reaches five units out at the left
local function Box(box)
  local name = box:GetName()

  for _, part in ipairs({ "Left", "Middle", "Right" }) do
    Quiet(name and _G[name .. part])
  end

  Skin.Fill(Skin.Soft(box, nil, 5, 5), "sunk")
end

DRESS = { UIPanelButtonTemplate = Skin.Push, UIPanelCloseButton = Close, UICheckButtonTemplate = Check, InputBoxTemplate = Box }

-- Another look, or another size: there can be thousands of pieces, so that's spread over several pictures. What can be seen comes first.
local work = Skin.work or CreateFrame("Frame")
local queue, place = {}, 1

Skin.work = work
work:Hide()
work:SetScript("OnUpdate", function(self)
  for _ = 1, 400 do
    local piece = queue[place]

    if not piece then
      queue, place = {}, 1
      self:Hide()

      return
    end

    place = place + 1

    if hairs[piece] then
      Thin(piece, hairs[piece])
    end

    Paint(piece)

    if piece.raw and piece._SetText then
      piece:_SetText(mode == "light" and not piece.night and Skin.Words(piece.raw) or piece.raw)
    end
  end
end)

local function Again()
  local later = {}

  queue, place = {}, 1

  for piece in pairs(pieces) do
    if piece.IsVisible and piece:IsVisible() then
      queue[#queue + 1] = piece
    else
      later[#later + 1] = piece
    end
  end

  for _, piece in ipairs(later) do
    queue[#queue + 1] = piece
  end

  work:Show()
end

-- after a window or the whole screen has another size
function Skin.Sharpen()
  high = nil
  Again()
end

function Skin.Set(name)
  name = TONES[name] and name or "dark"

  if name == mode then
    return
  end

  mode, now = name, TONES[name]
  flats, inks, codes = {}, {}, {}

  for _, one in pairs(LETTERS) do
    if not one[3] then
      one[1]:SetTextColor(Skin.Tone(one[2]))
    end
  end

  Again()

  for frame, lines in pairs(talks) do
    if lines[1] and not frame.night then
      local back = frame.GetCurrentScroll and frame:GetCurrentScroll() or 0

      talks[frame] = {}
      frame:_Clear()

      for _, line in ipairs(lines) do
        frame:AddMessage(unpack(line, 1, 7))
      end

      if back > 0 and frame.SetScrollOffset then
        frame:SetScrollOffset(back)
      end
    end
  end

  for _, run in ipairs(heard) do
    run(mode)
  end
end
