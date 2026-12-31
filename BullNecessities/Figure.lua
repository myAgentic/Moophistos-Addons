-- Who points the way. Five to choose from:
--   mini   the whole Moophisto as a small figure on a round piece of pasture. He turns all the way around, and the ring on the ground shows it to the degree.
--   head   his head, with his arm that turns around it
--   hand   only the hand with its forearm
--   horns  no Moophisto, only an arrow with his horns
--   arrow  only an arrow
-- The game can't show one of its own figures from above, so the small one is drawn from 96 sides, and the picture for the right side gets shown. They come from
-- art/clay, and where they are in the big pictures is in Data/Mini.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, MINI = BN.UI, BN.MINI
local cos, exp, floor, max, min, pi, sin = math.cos, math.exp, math.floor, math.max, math.min, math.pi, math.sin

local FILES = { { "Mini1", 1024 }, { "Mini2", 1024 }, { "MiniPose", 512 } }
local HIS = FILES
local IDLE, SHUT, DOWN, LOW, RISING, UP, WINK = 1, 2, 3, 4, 5, 6, 7     -- his poses
local ZOOM = 0.35                       -- how much of a picture that turns shows. At 0.35 a turned corner never leaves it.
local FAST = 9                          -- how fast he turns after the ring
local DEEP = 0.08                       -- the ring lies on the ground, so many of his units below his hoofs

-- The picture points up, angle turns it to the left.
function UI.Turn(art, angle)
  local c, s = cos(angle) * ZOOM, sin(angle) * ZOOM

  art:SetTexCoord(0.5 + s - c, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c)
end

local function Color(art, angle)
  local ahead = (1 + cos(angle)) / 2

  -- gold when you're going there, ember when you're not
  art:SetVertexColor(1, 0.36 + 0.5 * ahead, 0.2 + 0.2 * ahead)
end

-- how big something is that pops up: past its size and back again. past: seconds since it began
function UI.Pop(past)
  if past < 0.2 then
    return 0.55 + 0.67 * sin(past / 0.2 * pi / 2)
  end

  return 1 + 0.22 * exp((0.2 - past) * 7) * cos((past - 0.2) * 17)
end

-- His own point is the middle of the pasture. mini:Fit(size): pixels for one of his units, he's about two and a half of them high. dress(): the pictures of him that count right now, when it isn't what he always wears.
function UI.Mini(parent, dress)
  local mini = CreateFrame("Frame", nil, parent)
  local MINI, FILES = MINI, FILES
  local ring, sheets, size, shown, facing, stretch = nil, {}, 40, nil, nil, 1
  local blinkAt, shutAt = GetTime() + 3, -9

  mini:SetWidth(2)
  mini:SetHeight(2)
  ring = mini:CreateTexture(nil, "BORDER")
  ring:SetTexture(BN.ART .. "Compass")

  -- he's in a frame of his own, because the game doesn't promise an order inside of a layer
  local him = CreateFrame("Frame", nil, mini)
  local over = CreateFrame("Frame", nil, mini)
  local tip = over:CreateTexture(nil, "ARTWORK")

  him:SetAllPoints()
  over:SetAllPoints()
  tip:SetTexture(BN.ART .. "Tip")
  tip:Hide()

  -- here: the ring without its arrow, so that nobody takes it for "behind you"
  local function Ring(here)
    ring:Show()
    ring:SetTexture(BN.ART .. (here and "Spot" or "Compass"))

    if here then
      UI.Turn(ring, 0)
      ring:SetVertexColor(0.5, 0.95, 0.5)
    end
  end

  for index, file in ipairs(FILES) do
    sheets[index] = him:CreateTexture(nil, "ARTWORK")
    sheets[index]:SetTexture(BN.ART .. file[1])
    sheets[index]:Hide()
  end

  -- does he wear something else than a moment ago?
  local function Change()
    local set = dress and dress() or not dress and BN.Quick.Dress() or BN.MINI

    if set == MINI then
      return
    end

    MINI, FILES, shown = set, set.files or HIS, nil

    for index, art in ipairs(sheets) do
      if FILES[index] then
        art:SetTexture(BN.ART .. FILES[index][1])
      end

      art:Hide()
    end
  end

  -- one: a line of Data/Mini.lua. grow: how big he is right now, hop: how far above the ground
  local function Draw(one, grow, hop)
    local k = size / MINI.unit * (grow or 1)

    if one ~= shown then
      local wide = FILES[one[1]][2]

      if not shown or shown[1] ~= one[1] then
        for index, art in ipairs(sheets) do
          UI.Show(art, index == one[1])
        end
      end

      local high = FILES[one[1]][3] or wide

      sheets[one[1]]:SetTexCoord(one[2] / wide, (one[2] + one[4]) / wide, one[3] / high, (one[3] + one[5]) / high)
      shown = one
    end

    local art = sheets[one[1]]

    art:SetWidth(one[4] * k)
    art:SetHeight(one[5] * k * stretch)
    art:ClearAllPoints()
    art:SetPoint("BOTTOMLEFT", mini, "CENTER", one[6] * k, -(one[7] + one[5]) * k + (hop or 0))
  end

  local function Breathe(now)
    stretch = 1 + 0.012 * sin(now * 2.6)
  end

  function mini:Fit(pixels)
    Change()
    size, shown = pixels, nil
    him:SetFrameLevel(self:GetFrameLevel() + 1)
    over:SetFrameLevel(self:GetFrameLevel() + 2)
    ring:SetWidth(2 * MINI.ring * size)
    ring:SetHeight(2 * MINI.ring * size * MINI.tilt)
    ring:SetPoint("CENTER", 0, -DEEP * size)
    tip:SetWidth(0.66 * size)
    tip:SetHeight(0.66 * size)
  end

  -- Straight ahead he stands in front of the ring's arrow. So there's another one above his hand then.
  local function Above(angle)
    local near = angle and (cos(angle) - 0.6) / 0.14 or 0

    UI.Show(tip, near > 0)

    if near > 0 then
      UI.Turn(tip, angle)
      Color(tip, angle)
      tip:SetAlpha(min(1, near))
      tip:ClearAllPoints()
      tip:SetPoint("CENTER", mini, "CENTER", (13 * cos(angle) - 68 * sin(angle)) * size / 40, 97 * cos(angle) * size / 40)
    end
  end

  -- angle: 0 is straight ahead, to the left it grows. step: seconds since the last time
  function mini:Point(angle, now, step)
    Change()

    local sides = #MINI.sides

    facing = facing or angle

    local rest = (angle - facing + pi) % (2 * pi) - pi

    facing = facing + rest * min(1, step * FAST)
    Breathe(now)
    Ring()
    UI.Turn(ring, angle)
    Draw(MINI.sides[floor(facing / (2 * pi) * sides + 0.5) % sides + 1])
    Color(ring, angle)
    Above(angle)
  end

  -- right here: he points to the ground
  function mini:Down(now)
    stretch, facing = 1, pi
    Above()
    Ring(true)
    Draw(MINI.poses[sin(now * 9) > 0 and DOWN or LOW])
  end

  -- nothing to point at: he looks at the words next to him and chews
  function mini:Idle(now)
    Change()

    if now > blinkAt then
      blinkAt, shutAt = now + (math.random() < 0.2 and 0.4 or 3 + 4 * math.random()), now
    end

    facing = nil
    Breathe(now)
    Above()
    ring:Hide()
    Draw(MINI.poses[now - shutAt < 0.15 and SHUT or IDLE])
  end

  -- something is done: he hops, and holds his thumb out in front of him. past: seconds since then
  function mini:Thumb(past)
    stretch, facing = 1, nil
    Above()
    Ring(true)
    Draw(MINI.poses[past < 0.12 and RISING or past > 0.55 and past < 1.15 and WINK or UP], 1 + (UI.Pop(past) - 1) * 0.35, past < 0.4 and 9 * sin(past / 0.4 * pi) * size / 40 or 0)
  end

  mini:Fit(size)

  return mini
end

-- All of them in one. figure:Wear(look, size): mini: pixels for one of his units, the others: how wide the picture is that turns.
-- Its own point is the one that everything turns around.
local HEAD = 0.35                       -- his head, measured by that picture
-- what turns, the light behind it, and what comes up when something is done: the picture, which part of it, and how big it is, measured by what turns
local LOOKS = {
  head = { "Arm", "ArmGlow", "Cheer", 0, 0.5, 1 },
  hand = { "Hand", "HandGlow", "Cheer", 0.5, 1, 1 },
  horns = { "Horns", "HornsGlow", "Done", 0, 1, 0.8 },
  arrow = { "Dart", "DartGlow", "Done", 0, 1, 0.9 },
}

function UI.Figure(parent)
  local figure = CreateFrame("Frame", nil, parent)
  local arm, thumb = CreateFrame("Frame", nil, figure), CreateFrame("Frame", nil, figure)
  local shine, hand, up = arm:CreateTexture(nil, "BORDER"), arm:CreateTexture(nil, "ARTWORK"), thumb:CreateTexture(nil, "ARTWORK")
  local mini, pal = UI.Mini(figure), UI.Pal(figure)
  local look, size = "mini", 40

  figure:SetWidth(2)
  figure:SetHeight(2)
  shine:SetAllPoints()
  hand:SetAllPoints()
  up:SetAllPoints()
  arm:SetPoint("CENTER")
  thumb:SetPoint("CENTER")
  mini:SetPoint("CENTER")
  pal:SetPoint("CENTER")

  function figure:Wear(name, wide)
    look, size = name, wide
    UI.Show(mini, look == "mini")
    UI.Show(pal, look == "head")
    arm:Hide()
    thumb:Hide()

    -- the hand is in front of what's behind it, and his head is in front of the hand
    local level = self:GetFrameLevel()

    arm:SetFrameLevel(level + 1)
    thumb:SetFrameLevel(level + 1)
    pal:SetFrameLevel(level + 2)
    mini:SetFrameLevel(level + 1)

    if look == "mini" then
      mini:Fit(size)
      return
    end

    local one = LOOKS[look]

    hand:SetTexture(BN.ART .. one[1])
    shine:SetTexture(BN.ART .. one[2])
    up:SetTexture(BN.ART .. one[3])
    up:SetTexCoord(one[4], one[5], 0, 1)
    arm:SetWidth(size)
    arm:SetHeight(size)
    pal:Fit(size * HEAD)
  end

  local function Shown(what)
    UI.Show(arm, what == "arm")
    UI.Show(thumb, what == "thumb")
  end

  function figure:Point(angle, now, step)
    if look == "mini" then
      return mini:Point(angle, now, step)
    end

    Shown("arm")
    UI.Turn(hand, angle)
    UI.Turn(shine, angle)
    Color(shine, angle)
    arm:SetPoint("CENTER", 0, 0)
    pal:Live(now)
    pal:Look(-sin(angle), -cos(angle))
  end

  -- right here: to the ground
  function figure:Down(now)
    if look == "mini" then
      return mini:Down(now)
    end

    Shown("arm")
    UI.Turn(hand, pi)
    UI.Turn(shine, pi)
    shine:SetVertexColor(0.5, 0.95, 0.5)
    arm:SetPoint("CENTER", 0, -3 - 3 * sin(now * 7))
    pal:Live(now)
    pal:Look(0, 1)
  end

  -- nothing to point at: he reads what's written next to him. The hand alone isn't there then.
  function figure:Idle(now)
    if look == "mini" then
      return mini:Idle(now)
    end

    Shown()
    pal:Live(now)
    pal:Look(0.9, 0)
  end

  -- something is done. past: seconds since then
  function figure:Thumb(past, now)
    if look == "mini" then
      return mini:Thumb(past)
    end

    local wide = size * LOOKS[look][6] * max(0.1, UI.Pop(past))

    Shown("thumb")
    thumb:SetWidth(wide)
    thumb:SetHeight(wide)
    pal:Live(now, past > 0.55 and past < 1.15)
    pal:Look(0.7, 0.2)
  end

  return figure
end
