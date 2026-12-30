-- Moophisto himself. He rises behind the top edge of the window, and he's alive: his eyes follow the mouse (one of them not always), he
-- blinks, his nose ring swings, and now and then he snorts. For every part of Bull Necessities he puts something else on.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local cos, exp, max, min, random, sin, sqrt = math.cos, math.exp, math.max, math.min, math.random, math.sin, math.sqrt

local WIDE, HIGH, EDGE = 1024, 512, 392 -- the drawing, and the line in it that lies on the edge of the window
local SHEET = 256                       -- the texture with the parts that move

-- a part: its corner and size in that texture, and its size in the drawing
local PARTS = { open = { 0, 0, 128, 256 }, shut = { 128, 0, 128, 256 }, ring = { 24, 144, 96, 192 }, pupil = { 152, 152, 32, 40 },
  puff = { 136, 200, 48, 96 }, glow = { 192, 200, 56, 160 } }

local EYES = { { 450, 254 }, { 575, 258 } }
local HAT = { 202, -88, 624 }           -- what he wears: the corner of its picture in the drawing, and its size there
local LIDS, NOSE, NOSTRILS, SHOULDERS = { 512, 248 }, { 512, 368 }, { { 466, 362 }, { 558, 362 } }, { 230, 794 }

local function Part(frame, layer, name)
  local texture, part = frame:CreateTexture(nil, layer), PARTS[name]

  texture:SetTexture(BN.ART .. "FaceParts")
  texture:SetTexCoord(part[1] / SHEET, (part[1] + part[3]) / SHEET, part[2] / SHEET, (part[2] + part[3]) / SHEET)

  return texture
end

-- the middle of a part, in the units of the drawing
local function Put(face, texture, size, x, y)
  local k = face.k

  texture:SetWidth(size * k)
  texture:SetHeight(size * k)
  texture:ClearAllPoints()
  texture:SetPoint("CENTER", face, "TOPLEFT", x * k, -y * k)
end

-- turns what a texture shows. x, y: the middle of that in the texture. half: half of its size
local function Turn(texture, x, y, half, angle)
  local c, s = cos(angle) * half, sin(angle) * half

  texture:SetTexCoord(x - c + s, y - s - c, x - c - s, y - s + c, x + c + s, y + s - c, x + c - s, y + s + c)
end

-- where an eye wants to look: at the mouse, as far as the white of the eye goes
local function Aim(face, eye)
  local x, y = GetCursorPosition()
  local scale, left, top = face:GetEffectiveScale(), face:GetLeft(), face:GetTop()

  if not left or not top then
    return 0, 0
  end

  local dx = x / scale - left - EYES[eye][1] * face.k
  local dy = top - EYES[eye][2] * face.k - y / scale
  local far = sqrt(dx * dx + dy * dy)
  local reach = far > 0 and min(1, far / 90) / far or 0

  dx, dy = dx * reach * 15, dy * reach * 13

  return dx, eye == 2 and max(dy, -2) or dy        -- above the second one hangs a heavy lid
end

local function Look(face, now, elapsed)
  for eye = 1, 2 do
    local at, x, y = face.eyes[eye], Aim(face, eye)

    -- the second eye has a life of its own
    if eye == 2 then
      if now > face.lazyAt then
        face.lazyTill, face.lazyAt = now + 1.6, now + 9 + 14 * random()
        face.lazyX, face.lazyY = (random() < 0.5 and -1 or 1) * 14, random() * 9
      end

      if now < face.lazyTill then
        x, y = face.lazyX, face.lazyY
      end
    end

    local step = min(1, elapsed * (eye == 1 and 13 or 6))

    at.x, at.y = at.x + (x - at.x) * step, at.y + (y - at.y) * step

    if math.abs(at.x - at.oldX) + math.abs(at.y - at.oldY) > 0.3 then
      at.oldX, at.oldY = at.x, at.y
      Put(face, at.pupil, PARTS.pupil[4], EYES[eye][1] + at.x, EYES[eye][2] + 3 + at.y)
    end
  end
end

local function Blink(face, now)
  if now > face.blinkAt then
    face.shutTill = now + 0.14
    face.blinkAt = now + (random() < 0.2 and 0.3 or 2.5 + 4 * random())
  end

  local shut = now < face.shutTill

  if shut ~= face.isShut then
    face.isShut = shut
    UI.Show(face.shut, shut)
    UI.Show(face.open, not shut)
  end
end

local function Swing(face, now)
  local past = now - face.pushedAt
  local angle = past < 5 and face.push * sin(past * 6.5) * exp(-past * 1.1) or 0

  if angle ~= face.angle then
    local part = PARTS.ring

    face.angle = angle
    Turn(face.ring, (part[1] + part[3] / 2) / SHEET, (part[2] + part[3] / 2) / SHEET, part[3] / 2 / SHEET, angle)
  end
end

local function Snort(face, now)
  if now > face.snortAt then
    face.snortAt, face.puffAt = now + 16 + 18 * random(), now
    face.pushedAt, face.push = now, 0.3
  end

  local past = (now - face.puffAt) / 0.9

  for side = 1, 2 do
    local puff, way = face.puffs[side], side == 1 and -1 or 1

    UI.Show(puff, past >= 0 and past < 1)

    if past >= 0 and past < 1 then
      puff:SetAlpha(0.85 * (1 - past) * min(1, past * 6))
      Put(face, puff, PARTS.puff[4] * (0.35 + 0.75 * past), NOSTRILS[side][1] + way * (8 + 62 * past), NOSTRILS[side][2] + 10 + 34 * past)
    end
  end
end

local function Glow(face, now)
  for _, glow in ipairs(face.glows) do
    glow:SetAlpha(0.6 + 0.35 * sin(now * 1.9))
  end
end

local function Live(face, elapsed)
  face.clock = face.clock + elapsed

  if face.clock < 0.025 then
    return
  end

  local now, past = GetTime(), min(face.clock, 0.2)

  face.clock = 0
  Look(face, now, past)
  Blink(face, now)
  Swing(face, now)
  Snort(face, now)
  Glow(face, now)
end

-- Puts him on top of a window. x: how far from its middle. tip, onClick: what a click on his head is good for. face:Wear(name) puts something on.
function UI.Face(parent, width, x, tip, onClick)
  local face, k = CreateFrame("Frame", nil, parent), width / WIDE

  face.k, face.clock, face.x = k, 0, x
  face:SetWidth(width)
  face:SetHeight(HIGH * k)
  face:SetPoint("TOP", parent, "TOP", x, EDGE * k)
  face:SetFrameLevel(parent:GetFrameLevel() + 20)

  local skin = face:CreateTexture(nil, "BORDER")

  skin:SetTexture(BN.ART .. "Face")
  skin:SetAllPoints()

  -- what lies above the eyes needs a frame of its own, because the game doesn't promise an order inside of a layer
  local front = CreateFrame("Frame", nil, face)

  front:SetAllPoints()
  front:SetFrameLevel(face:GetFrameLevel() + 1)
  face.eyes, face.puffs, face.glows = {}, {}, {}

  for eye = 1, 2 do
    local at = { x = 0, y = 4, oldX = 0, oldY = 4, pupil = Part(face, "ARTWORK", "pupil") }

    Put(face, at.pupil, PARTS.pupil[4], EYES[eye][1], EYES[eye][2] + 7)
    face.eyes[eye], face.puffs[eye] = at, Part(front, "OVERLAY", "puff")
    face.puffs[eye]:Hide()
    face.glows[eye] = Part(face, "OVERLAY", "glow")
    face.glows[eye]:SetBlendMode("ADD")
    Put(face, face.glows[eye], PARTS.glow[4], SHOULDERS[eye], 340)
  end

  -- the other shoulder is a mirror
  local glow = PARTS.glow

  face.glows[2]:SetTexCoord((glow[1] + glow[3]) / SHEET, glow[1] / SHEET, glow[2] / SHEET, (glow[2] + glow[3]) / SHEET)
  face.open, face.shut = Part(front, "BORDER", "open"), Part(front, "BORDER", "shut")
  Put(face, face.open, PARTS.open[4], LIDS[1], LIDS[2])
  Put(face, face.shut, PARTS.shut[4], LIDS[1], LIDS[2])
  face.shut:Hide()
  face.ring = Part(front, "ARTWORK", "ring")
  Put(face, face.ring, PARTS.ring[4], NOSE[1], NOSE[2])

  -- what he wears lies on top of all of that
  local top = CreateFrame("Frame", nil, face)

  top:SetAllPoints()
  top:SetFrameLevel(face:GetFrameLevel() + 2)
  face.hat = top:CreateTexture(nil, "OVERLAY")
  face.hat:SetWidth(HAT[3] * k)
  face.hat:SetHeight(HAT[3] * k)
  face.hat:SetPoint("TOPLEFT", HAT[1] * k, -HAT[2] * k)
  face.hat:Hide()

  function face:Wear(name)
    UI.Show(self.hat, name)

    if name and name ~= self.worn then
      self.hat:SetTexture(BN.ART .. name)
      -- it makes him snort
      self.snortAt = 0
    end

    self.worn = name
  end

  local now = GetTime()

  face.lazyAt, face.lazyTill, face.blinkAt, face.shutTill, face.isShut = now + 6, 0, now + 2, 0, false
  face.pushedAt, face.push, face.angle, face.snortAt, face.puffAt = now, 0.35, 0, now + 9, -9
  face:SetScript("OnUpdate", Live)

  if onClick then
    local head = CreateFrame("Button", nil, face)

    head:SetFrameLevel(face:GetFrameLevel() + 3)
    head:SetPoint("TOPLEFT", 398 * k, -120 * k)
    head:SetWidth(228 * k)
    head:SetHeight(330 * k)
    head:SetScript("OnClick", function()
      face.snortAt = 0
      onClick()
    end)
    UI.Tip(head, "Moophisto", tip)
  end

  -- He needs room above the window. When there is less of it, he gets smaller. The bar with the modules may hang there, too.
  function face:Fit()
    -- his window can be bigger or smaller, and he with it
    local k = MooSize.K(parent)
    local top, edge, need = BN.Modules and BN.Modules.Above(parent) or UIParent:GetTop(), parent:GetTop(), EDGE * self.k + 4
    local scale = top and edge and max(0.5, min(1, (top / k - edge) / need)) or 1

    self:SetScale(scale)
  end

  return face
end

-- Only his head, small, for the pointer. pal:Fit(size), pal:Look(x, y): where he looks, from -1 to 1 to the right and down, pal:Live(now, wink): he blinks.
local PAL = { 212, 62, 600 }            -- the part of the drawing on his picture: x, y, size

function UI.Pal(parent)
  local pal, skin = CreateFrame("Frame", nil, parent)
  local k, atX, atY, blinkAt, isShut = 1, 0, 0, GetTime() + 3, false

  skin = pal:CreateTexture(nil, "BORDER")
  skin:SetTexture(BN.ART .. "Pal")
  skin:SetAllPoints()

  local eyes = { Part(pal, "ARTWORK", "pupil"), Part(pal, "ARTWORK", "pupil") }
  local open, shut = Part(pal, "OVERLAY", "open"), Part(pal, "OVERLAY", "shut")
  -- to wink he shuts the one at the left: half of that picture, on top of the rest
  local front = CreateFrame("Frame", nil, pal)
  local half, part = Part(front, "OVERLAY", "shut"), PARTS.shut

  half:SetTexCoord(part[1] / SHEET, (part[1] + part[3] / 2) / SHEET, part[2] / SHEET, (part[2] + part[3]) / SHEET)
  half:Hide()
  shut:Hide()

  local function At(texture, size, x, y)
    texture:SetWidth(size * k)
    texture:SetHeight(size * k)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", pal, "TOPLEFT", (x - PAL[1]) * k, (PAL[2] - y) * k)
  end

  local function Eyes()
    for eye, one in ipairs(eyes) do
      -- above the second one hangs a heavy lid
      At(one, PARTS.pupil[4], EYES[eye][1] + atX * 15, EYES[eye][2] + 3 + (eye == 2 and max(atY * 13, -2) or atY * 13))
    end
  end

  function pal:Fit(size)
    k = size / PAL[3]
    self:SetWidth(size)
    self:SetHeight(size)
    At(open, PARTS.open[4], LIDS[1], LIDS[2])
    At(shut, PARTS.shut[4], LIDS[1], LIDS[2])
    At(half, PARTS.shut[4], LIDS[1] - PARTS.shut[4] / 4, LIDS[2])
    half:SetWidth(PARTS.shut[4] / 2 * k)
    front:SetFrameLevel(self:GetFrameLevel() + 1)
    Eyes()
  end

  function pal:Look(x, y)
    if math.abs(x - atX) + math.abs(y - atY) > 0.03 then
      atX, atY = x, y
      Eyes()
    end
  end

  function pal:Live(now, wink)
    UI.Show(half, wink)

    if now > blinkAt then
      blinkAt = now + (random() < 0.2 and 0.4 or 3 + 4 * random())
      isShut = now + 0.14
      shut:Show()
      open:Hide()
    elseif isShut and now > isShut then
      isShut = false
      shut:Hide()
      open:Show()
    end
  end

  return pal
end
