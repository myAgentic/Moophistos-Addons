-- The figures of the Cowsino. Moophisto on the pointer is one picture from 64 sides, and these are made the same way, only out of pieces: a head, a body, hands and feet, and everything that somebody can
-- put on, each of them drawn from 64 sides. Arms and legs are drawn between two points, so a figure can walk, wave and dance, and eyes, brows and mouths lie on top, so everybody can pull every face.
--
-- art/dolls/doll.py puts them together in the same way, to look at them while they're being made. All that it needs to know is in Data/Dolls.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Dolls = BN.UI, BN.Dolls
local abs, atan2, cos, floor, max, min, pi, sin, sqrt = math.abs, math.atan2, math.cos, math.floor, math.max, math.min, math.pi, math.sin, math.sqrt
local byte = string.byte

local SIDES, HALF = 64, 32              -- side 32 looks at you, 0 away from you
local UNIT = Dolls.UNIT
local HIGH = 32 * pi / 180              -- how far from above one sees them
local SE, CE = sin(HIGH), cos(HIGH)
local NECK = 0.92                       -- where the head begins
local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK", "OVERLAY" }
local FACE, ROOT = Dolls.FACES, BN.ART .. "Dolls\\"
local FAST, SLOW, LAZY = 0.04, 0.1, 0.3 -- seconds between two pictures of somebody who moves, of somebody who only looks around, and in a small tile
local GAZE = 0.66                       -- so far the middle of an eye goes to the side
local ROUND, SPUN, WITHIN = 2 * pi, 2.4, 1.6    -- the pointer has gone around so many times in so many seconds: that makes dizzy
local DIZZY = 5

local Doll = {}

BN.Doll = Doll
Doll.SIDES, Doll.SE, Doll.CE = SIDES, SE, CE

-- each side: sine and cosine of where it looks, and of how far it looks up. Who looks towards you, looks up a bit.
local SA, CA, TS, TC, FRONT = {}, {}, {}, {}, {}

for side = 0, SIDES - 1 do
  local angle = side * 2 * pi / SIDES
  local tilt = 17 * pi / 180 * max(0, -cos(angle)) ^ 0.7

  SA[side], CA[side], TS[side], TC[side], FRONT[side] = sin(angle), cos(angle), sin(tilt), cos(tilt), cos(angle) < -0.000001
end

-- The moods: the lids of both eyes, or "=" and other eyes, both brows, the mouth, and what flies around the head. false: like the race has it.
local MOODS = {
  neutral = { false, false, false, false, false },
  good = { "half", "low", "up", "flat", "smirk" },
  win = { "happy", "happy", "up", "up", "grin", "shine" },
  hot = { "=chip", "=chip", "up", "up", "laugh", "flames" },
  bad = { "", "squeeze", "sad", "angry", "eek", "vein" },
  loss = { "low", "half", "sad", "sad", "frown", "cloud" },
  allin = { "", "", "up", "up", "eek", "sweat" },
  bust = { "=cross", "=spiral", "sad", "sad", "dead", "dizzy" },
  dizzy = { "=spiral", "=spiral", "up", "sad", "derp", "dizzy" },
  laugh = { "happy", "happy", "up", "up", "laugh" },
  cry = { "squeeze", "squeeze", "sad", "sad", "wail", "tears" },
  rage = { "half", "quarter", "angry", "angry", "eek", "vein" },
  sleep = { "shut", "shut", "flat", "flat", "gasp", "snore" },
  love = { "=heart", "=heart", "up", "up", "grin" },
  think = { "quarter", "half", "up", "angry", "think" },
  wink = { "", "happy", "up", "flat", "smirk" },
}

Doll.MOODS = MOODS

local function Split(color)
  return floor(color / 65536) / 255, floor(color / 256) % 256 / 255, color % 256 / 255
end

Doll.Split = Split

-- The sheets. Where a piece lies on them is written down in letters, six numbers for each picture, and read when somebody needs it.

local function Number(one, two)
  one = one < 46 and 62 or one < 58 and one - 48 or one < 91 and one - 55 or one == 95 and 63 or one - 61
  two = two < 46 and 62 or two < 58 and two - 48 or two < 91 and two - 55 or two == 95 and 63 or two - 61

  return one * 64 + two
end

local EMPTY = byte(".")

-- For each picture eight numbers: its place on the sheet, from 0 to 1, its size and where its upper left corner is from the feet, in units. The first one is false when there's nothing to see.
local function Unpack(sheet)
  local text, wide, high, list, at = sheet[6], sheet[2], sheet[3], {}, 1

  for index = 0, #text / 12 - 1 do
    local n = index * 8

    if byte(text, at) == EMPTY then
      list[n + 1] = false
    else
      local a, b, c, d, e, f, g, h, i, j, k, l = byte(text, at, at + 11)
      local x, y, w, t = Number(a, b) * 4, Number(c, d) * 4, Number(e, f), Number(g, h)

      list[n + 1], list[n + 2], list[n + 3], list[n + 4] = x / wide, (x + w) / wide, y / high, (y + t) / high
      list[n + 5], list[n + 6], list[n + 7], list[n + 8] = w / UNIT, t / UNIT, (Number(i, j) / 4 - 500) / UNIT, (Number(k, l) / 4 - 500) / UNIT
    end

    at = at + 12
  end

  sheet.list, sheet.file, sheet.layers = list, ROOT .. sheet[1], (sheet[4] and 1 or 0) + (sheet[5] and 1 or 0)

  return list
end

local function Sheet(kind, name)
  return name and Dolls.SHEETS[kind .. ":" .. name] or nil
end

-- Drawing one. All of this is about the figure that's being drawn right now.

local doll, arts, count, side, wide, high, unit, dark
local sa, ca, ts, tc                    -- of its side
local hx, hy, hz, headk                 -- where its head is, and how big

-- a point of the figure on the picture: to the right, up, and how far away it is
local function See(x, y, z)
  local f = -sa * x + ca * z

  return -ca * x - sa * z, SE * f + CE * y, CE * f - SE * y
end

local function Body(x, y, z)
  return See(x * wide, y * high, z * wide)
end

-- a point of the head
local function Head(x, y, z)
  x, y, z = x * headk, y * headk, z * headk

  return See(hx + x, hy + tc * y + ts * z, hz - ts * y + tc * z)
end

-- does it look towards you there? From -1 to 1. The arrow goes from the middle of the head outwards.
local function Shows(x, y, z)
  local long = sqrt(x * x + y * y + z * z)

  x, y, z = x / long, y / long, z / long

  local up, front = tc * y + ts * z, tc * z - ts * y

  return -(CE * (-sa * x + ca * front) - SE * up)
end

local function New()
  local sheet = doll.sheets[floor(count / 4) + 1]

  if not sheet then
    sheet = CreateFrame("Frame", nil, doll)
    sheet:SetAllPoints()
    sheet:SetFrameLevel(doll:GetFrameLevel() + 1 + floor(count / 4))
    doll.sheets[#doll.sheets + 1] = sheet
  end

  local art = sheet:CreateTexture(nil, LAYERS[count % 4 + 1])

  arts[count + 1] = art

  return art
end

-- The next one of the pictures that lie on top of each other. Only what's new about it is told to the game.
local function Next(file, red, green, blue)
  local art = arts[count + 1] or New()

  count = count + 1

  if art.file ~= file then
    art.file = file
    art:SetTexture(file)
  end

  red, green, blue = red * dark, green * dark, blue * dark

  if art.red ~= red or art.green ~= green or art.blue ~= blue then
    art.red, art.green, art.blue = red, green, blue
    art:SetVertexColor(red, green, blue)
  end

  if not art.on then
    art.on = true
    art:Show()
  end

  return art
end

local function Place(art, left, up, w, h)
  left, up, w, h = left * unit, up * unit, max(w * unit, 0.01), max(h * unit, 0.01)

  if art.left ~= left or art.up ~= up then
    art.left, art.up = left, up
    art:SetPoint("TOPLEFT", doll, "CENTER", left, up)
  end

  if art.w ~= w or art.h ~= h then
    art.w, art.h = w, h
    art:SetWidth(w)
    art:SetHeight(h)
  end
end

local function Cut(art, a, b, c, d)
  if art.a ~= a or art.b ~= b or art.c ~= c or art.d ~= d then
    art.a, art.b, art.c, art.d = a, b, c, d
    art:SetTexCoord(a, b, c, d)
  end
end

-- One piece: the layer that gets a color, and above it the one that has its own. x, y: where the feet of that piece are. wx, wy: how much wider and higher than it was drawn.
local function Piece(sheet, x, y, wx, wy, red, green, blue)
  if not sheet then
    return
  end

  local list = sheet.list or Unpack(sheet)
  local flip = side > HALF and not sheet.whole
  local n = (flip and SIDES - side or side) * sheet.layers * 8

  for layer = 1, 2 do
    if sheet[layer + 3] then
      local a = list[n + 1]

      if a then
        local b, w, left = list[n + 2], list[n + 5], list[n + 7]
        local art

        if layer == 1 then
          art = Next(sheet.file, red or 1, green or 1, blue or 1)
        else
          art = Next(sheet.file, 1, 1, 1)
        end

        if flip then
          a, b, left = b, a, -left - w
        end

        Cut(art, a, b, list[n + 3], list[n + 4])
        Place(art, x + left * wx, y + list[n + 8] * wy, w * wx, list[n + 6] * wy)
      end

      n = n + 8
    end
  end
end

-- Something flat around x, y: an eye, a mouth. wx, wy: how big. flip: the other way around
local function Flat(name, x, y, wx, wy, red, green, blue, flip)
  local one = FACE[name]

  for layer = 1, 2 do
    local at = one and one[layer]

    if at then
      local art = layer == 1 and Next(ROOT .. "faces", red or 1, green or 1, blue or 1) or Next(ROOT .. "faces", 1, 1, 1)
      local a, b = at[1] / FACE[1], (at[1] + at[3]) / FACE[1]
      local w, h = at[3] * wx, at[4] * wy

      Cut(art, flip and b or a, flip and a or b, at[2] / FACE[2], (at[2] + at[4]) / FACE[2])
      Place(art, x - w / 2, y + h / 2, w, h)
    end
  end
end

-- a part of an arm or a leg from one point of the picture to another. thick: to one side
local LIMB, LONG = Dolls.LIMB, Dolls.LONG
local limbs = {}

local function Limb(kind, ax, ay, bx, by, thick, red, green, blue)
  limbs[kind] = limbs[kind] or ROOT .. "limb_" .. kind

  local art = Next(limbs[kind], red, green, blue)
  local dx, dy = bx - ax, by - ay
  local long = sqrt(dx * dx + dy * dy)
  local s, c = 0, 1

  if long > 0.005 then
    s, c = -dx / long, -dy / long       -- the picture stands upright
  end

  local across, along = thick / LIMB, max((long / 2 + thick) / LONG, thick / LIMB * 0.62)       -- how big the whole picture is
  local w, h = abs(c) * thick + abs(s) * along * LONG + 0.02, abs(s) * thick + abs(c) * along * LONG + 0.02

  Place(art, (ax + bx) / 2 - w, (ay + by) / 2 + h, 2 * w, 2 * h)

  -- where the four corners lie on it
  local cw, sw, ch, sh = c * w / across, s * w / along, c * h / along, s * h / across
  local a, b, d, e = 0.5 - cw - sh, 0.5 + sw - ch, 0.5 - cw + sh, 0.5 + sw + ch

  if art.a ~= a or art.b ~= b or art.c ~= d or art.d ~= e then
    art.a, art.b, art.c, art.d = a, b, d, e
    art:SetTexCoord(a, b, d, e, 1 - d, 1 - e, 1 - a, 1 - b)
  end
end

-- How somebody stands: both hands, both elbows, both feet, how the body moves and how the head leans, three numbers for each, and the first of two is the one at the left when he looks at you.
-- t goes on with the time, 2 * pi is once around.
local P = {}

local function Pose(...)
  for index = 1, 24 do
    P[index] = select(index, ...)
  end
end

local POSES = {
  idle = function(s, t)
    local up = 0.006 * s

    Pose(-0.335, 0.47 + up, 0.06, 0.335, 0.47 + up, 0.06, -0.315, 0.635, -0.035, 0.315, 0.635, -0.035, -0.125, 0, 0, 0.125, 0, 0, 0, up, 0, 0, 0.006 * sin(t - 0.5), 0)
  end,
  walk = function(s, t)
    local c, w = cos(t), abs(s)

    Pose(-0.33, 0.5 + w * 0.02, 0.05 - 0.16 * s, 0.33, 0.5 + w * 0.02, 0.05 + 0.16 * s, -0.315, 0.635, -0.04 - 0.06 * s, 0.315, 0.635, -0.04 + 0.06 * s, -0.115, max(0, c) * 0.085, 0.17 * s, 0.115,
      max(0, -c) * 0.085, -0.17 * s, 0.012 * s, 0.025 * abs(c), 0, 0.016 * s, 0.012 * abs(cos(t - 0.4)), 0)
  end,
  cheer = function(s)
    local up = 0.1 * abs(s)

    Pose(-0.42, 1 + up, 0.08, 0.42, 1 + up, 0.08, -0.42, 0.8, 0, 0.42, 0.8, 0, -0.13, up, 0, 0.13, up, 0, 0, up, 0, 0, 0, 0)
  end,
  wave = function(s) Pose(-0.46 + 0.09 * s, 1.02, 0.12, 0.335, 0.47, 0.06, -0.42, 0.8, 0.04, 0.315, 0.635, -0.035, -0.125, 0, 0, 0.125, 0, 0, 0, 0, 0, 0, 0, 0) end,
  dance = function(s, t)
    Pose(-0.38, 0.72 + 0.26 * s, 0.16, 0.38, 0.72 - 0.26 * s, 0.16, -0.38, 0.68, 0, 0.38, 0.68, 0, -0.14, max(0, s) * 0.07, 0, 0.14, max(0, -s) * 0.07, 0, 0.05 * s, 0.02 * abs(cos(t)), 0, -0.03 * s, 0.01, 0)
  end,
  flex = function(s) Pose(-0.36, 0.985 + 0.02 * s, 0.05, 0.36, 0.985 + 0.02 * s, 0.05, -0.45, 0.8 + 0.02 * s, 0.02, 0.45, 0.8 + 0.02 * s, 0.02, -0.125, 0, 0, 0.125, 0, 0, 0, 0.012 * s, 0, 0, 0, 0) end,
  clap = function(s)
    local w = 0.13 * abs(s)

    Pose(-0.055 - w, 0.72, 0.3, 0.055 + w, 0.72, 0.3, -0.33, 0.66, 0.1, 0.33, 0.66, 0.1, -0.125, 0, 0, 0.125, 0, 0, 0, 0, 0, 0, 0, 0)
  end,
  laugh = function(_, t)
    Pose(-0.16, 0.56, 0.24, 0.16, 0.56, 0.24, -0.34, 0.62, 0.05, 0.34, 0.62, 0.05, -0.125, 0, 0, 0.125, 0, 0, 0, 0.022 * abs(sin(t * 2)), 0, 0, 0.015 * abs(sin(t * 2 - 0.6)), -0.02)
  end,
  cry = function(_, t)
    local w = 0.008 * sin(t * 3)

    Pose(-0.13, 0.985, 0.3, 0.13, 0.985, 0.3, -0.33, 0.74, 0.16, 0.33, 0.74, 0.16, -0.125, 0, 0, 0.125, 0, 0, w, -0.01, 0, w, -0.03, 0.01)
  end,
  rage = function(_, t)
    local s = sin(t * 2)

    Pose(-0.4, 0.66 + 0.06 * abs(s), 0.1, 0.4, 0.66 + 0.06 * abs(cos(t * 2)), 0.1, -0.42, 0.74, -0.05, 0.42, 0.74, -0.05, -0.14, max(0, s) * 0.09, 0, 0.14, max(0, -s) * 0.09, 0, 0.012 * sin(t * 5), 0, 0, 0, 0, 0)
  end,
  sit = function() Pose(-0.29, 0.42, 0.16, 0.29, 0.42, 0.16, -0.34, 0.6, 0, 0.34, 0.6, 0, -0.15, 0, 0.4, 0.15, 0, 0.4, 0, -0.3, -0.02, 0, 0, 0) end,
  sleep = function(s)
    Pose(-0.12, 0.46, 0.24, 0.12, 0.46, 0.24, -0.32, 0.56, 0.06, 0.32, 0.56, 0.06, -0.15, 0, 0.4, 0.15, 0, 0.4, 0, -0.3 + 0.008 * s, -0.02, 0, -0.045 + 0.012 * s, 0.05)
  end,
  bow = function(s)
    local w = abs(s)

    Pose(-0.1, 0.6, 0.24, 0.36, 0.5, -0.1, -0.32, 0.62, 0.08, 0.34, 0.64, -0.06, -0.125, 0, 0, 0.125, 0, 0, 0, -0.02 * w, 0.02 * w, 0, -0.13 * w, 0.16 * w)
  end,
  hold = function(s) Pose(-0.2, 0.66 + 0.004 * s, 0.27, 0.2, 0.66 + 0.004 * s, 0.27, -0.32, 0.62, 0.07, 0.32, 0.62, 0.07, -0.125, 0, 0, 0.125, 0, 0, 0, 0.004 * s, 0, 0, 0.004 * s, 0) end,
}
-- once around in so many seconds
local PACE = { idle = 3.4, walk = 0.62, cheer = 1.1, wave = 0.8, dance = 1.1, flex = 1.4, clap = 0.7, laugh = 1.3, cry = 1.6, rage = 1.2, sit = 4, sleep = 3.6, bow = 3.2, hold = 3.4 }

Doll.POSES = POSES

-- What somebody wears, looked up once: his sheets and colors
local function Dress(look)
  local set, W = {}, Dolls.WARDROBE
  local race = Dolls.RACES[look.race] or Dolls.RACES[1]
  local function Color(list, number)
    return { Split(list[number] or list[1]) }
  end

  set.race = race
  set.skin = Color(race.colors, look.skin or 1)
  set.tone = Color(Dolls.TONES, (look.tone or 0) > 0 and look.tone or race.tone)
  set.limb = race.limbcolor or set.skin
  set.head, set.over, set.body = Sheet("head", race.name), race.over and Sheet("over", race.name), Sheet("body", race.body)
  set.hand, set.foot, set.tail, set.nature = Sheet("hand", race.hand), Sheet("foot", race.foot), Sheet("tail", race.tail), Sheet("nature", race.nature)

  local hat, face, top, legs, back, thing = W.hat[look.hat or 0], W.face[look.face or 0], W.top[look.top or 0], W.legs[look.legs or 0], W.back[look.back or 0], W.hand[look.hand or 0]
  local topcolor, legscolor = Color(Dolls.CLOTHS, look.topcolor or 1), Color(Dolls.CLOTHS, look.legscolor or 1)
  local hair = race.scalp and (look.hair or 0) > 0 and look.hair

  -- under a hat it lies down
  if hair and hat and not hat.open then
    hair = Dolls.HAIRS[hair][2]
  end

  set.hair = hair and Dolls.HAIRS[hair] and Sheet("hair", Dolls.HAIRS[hair][1])

  local beard = Dolls.BEARDS[look.beard or 0]

  set.stubble = beard == "Stubble"
  set.beard = beard and Sheet("beard", beard)
  set.tache = beard and Dolls.TACHES[beard] and Sheet("tache", beard)
  set.hat = hat and Sheet("hat", hat.name)
  set.face = face
  set.scarf = face and face.at == "scarf" and Sheet("scarf", face.name)

  if top and top.leg or race.legs ~= true then
    legs = nil
  end

  set.top, set.topcolor = top and Sheet("top", top.name), topcolor
  set.sleeves, set.cuff = top and top.sleeves, top and top.cuff
  set.sleeve = set.sleeves and (set.sleeves[2] == "cl" and topcolor or set.sleeves[2])
  set.hips, set.legscolor = legs and Sheet("hips", legs.name), legscolor
  set.trousers = top and top.leg or legs and legs.leg
  set.trouser = set.trousers and (set.trousers[2] == "cl" and (top and top.leg and topcolor or legscolor) or set.trousers[2])

  local shoe = top and top.leg and top.shoe or legs and legs.shoe

  set.shoe, set.shoecolor = race.legs == true and Sheet("shoe", shoe), shoe == "Slippers" and topcolor or nil
  set.back, set.front, set.backcolor = back and Sheet("back", back.name), back and back.front and Sheet("front", back.name), Color(Dolls.CLOTHS, look.backcolor or 1)
  set.thing, set.thingcolor = thing and Sheet("thing", thing.name), Color(Dolls.CLOTHS, look.handcolor or 1)

  local neck, aura = W.neck[look.neck or 0], W.aura[look.aura or 0]

  set.neck, set.neckcolor = neck and Sheet("neck", neck.name), Color(Dolls.CLOTHS, look.neckcolor or 1)
  set.aura = aura and aura.mood

  if set.back then
    set.nature = nil                    -- somebody's own wings have no room under a cape
  end

  return set
end

local WHITE = { 1, 1, 1 }
local feet = { { 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0 }, { 0, 0, 0, 0, 0 } }

-- one leg: where its foot is, and where it begins
local function Leg(set, one)
  local race = set.race
  local ax, ay = Body(one[4] + P[19], 0.43 + P[20], one[5] + P[21])
  local bx, by = Body(one[1], one[2] + 0.1, one[3] - 0.01)
  local thick, cloth, color = 0.066 * wide, set.trousers, set.trouser

  if not cloth or cloth[1] ~= "none" then
    if not color or cloth[3] < 1 then
      Limb(race.limb, ax, ay, bx, by, thick * (race.slim or 1), set.limb[1], set.limb[2], set.limb[3])
    end

    if color then
      Limb(cloth[1], ax, ay, ax + (bx - ax) * cloth[3], ay + (by - ay) * cloth[3], thick * 1.16, color[1], color[2], color[3])
    end
  end

  local x, y = Body(one[1], one[2], one[3])
  local sheet, hue = set.shoe or set.foot, set.shoe and (set.shoecolor or WHITE) or set.skin

  Piece(sheet, x, y, wide, high, hue[1], hue[2], hue[3])
end

-- One arm, 1 or 2. In the second hand there's what he holds.
local function Arm(set, m)
  local race, n = set.race, m * 3
  local q = m == 1 and -1 or 1
  local ax, ay = Body(q * 0.215 + P[19], 0.795 + P[20], -0.01 + P[21])
  local bx, by = Body(P[n + 4] + P[19], P[n + 5] + P[20], P[n + 6] + P[21])
  local cx, cy = Body(P[n - 2] + P[19], P[n - 1] + P[20], P[n] + P[21])
  local thick, slim, sleeve, color, limb = 0.054 * wide, race.slim or 1, set.sleeves, set.sleeve, set.limb
  local kind = sleeve and (sleeve[1] == "robe" and "skin" or sleeve[1])
  local fat = sleeve and sleeve[1] == "robe" and 1.45 or 1.16

  if sleeve then
    Limb(kind, ax, ay, bx, by, thick * fat, color[1], color[2], color[3])
  else
    Limb(race.limb, ax, ay, bx, by, thick * slim, limb[1], limb[2], limb[3])
  end

  if sleeve and sleeve[3] == 2 then
    Limb(kind, bx, by, cx, cy, thick * 0.92 * fat, color[1], color[2], color[3])
  else
    Limb(race.limb, bx, by, cx, cy, thick * 0.88 * slim, limb[1], limb[2], limb[3])
  end

  local cuff = set.cuff

  if cuff then
    Limb(cuff[1], bx * 0.55 + cx * 0.45, by * 0.55 + cy * 0.45, bx * 0.12 + cx * 0.88, by * 0.12 + cy * 0.88, thick * 1.02, cuff[2][1], cuff[2][2], cuff[2][3])
  end

  if m == 2 and set.thing then
    Piece(set.thing, cx, cy, 1, 1, set.thingcolor[1], set.thingcolor[2], set.thingcolor[3])
  end

  Piece(set.hand, cx, cy, wide, wide, set.skin[1], set.skin[2], set.skin[3])
end

-- how far away a hand is
local function Far(m)
  local _, _, far = Body(P[m * 3 - 2], P[m * 3 - 1], P[m * 3])

  return far
end

local function Behind(set)
  local x, y = Body(P[19], P[20], P[21])
  local skin, back = set.skin, set.backcolor

  Piece(set.nature, x, y, wide, high, skin[1], skin[2], skin[3])
  Piece(set.back, x, y, wide, high, back[1], back[2], back[3])
end

local function Tail(set)
  local x, y = Body(P[19], P[20], P[21])

  Piece(set.tail, x, y, wide, high, set.skin[1], set.skin[2], set.skin[3])
end

local eyes = { {}, {} }

-- An eye. behind: only when it's on the other side of the head, and then there's no iris to see
local function Eye(set, mood, eye, m, behind, gx, gy)
  if (eye.shows < 0) ~= behind then
    return
  end

  local race, x, y, r = set.race, eye.x, eye.y, eye.r
  local what, size = mood[m] or race.lids[m], r / Dolls.EYE
  local ball, lid = race.ball, race.lid or set.skin

  if byte(what) == 61 then              -- "=": something else than an eye
    Flat("EYES:" .. what:sub(2), x, y, size, size)

    return
  end

  Flat("EYES:ball", x, y, size, size, ball[1], ball[2], ball[3], m == 2)

  if not behind and what ~= "happy" and what ~= "shut" and what ~= "squeeze" then
    -- both look at the same thing, only not quite
    local dx, dy = gx + (m == 1 and 0.16 or -0.2), gy + (m == 1 and -0.1 or 0.02)
    local long = sqrt(dx * dx + dy * dy)

    if long > GAZE then
      dx, dy = dx * GAZE / long, dy * GAZE / long
    end

    local small = mood == MOODS.allin and 1.69 or 1

    Flat("EYES:" .. race.pupil, x + dx * r, y + dy * r, size * sqrt(1 - dx * dx) / small, size * sqrt(1 - dy * dy) / small, race.iris[1], race.iris[2], race.iris[3])
  end

  if what ~= "" then
    Flat("LIDS:" .. what, x, y, size, size, lid[1], lid[2], lid[3], m == 2)
  end
end

-- what flies around the head: that of the mood, and otherwise what one has bought
local function Around(what, ey)
  local x, y = Head(0, ey, 0)
  local size = headk / Dolls.FLAT

  Flat("MOODS:" .. what, x, y, size, size)
end

local function Order(a, b)
  return a[6] > b[6]
end

local four = {}

-- The whole figure. gx, gy: where its eyes look, nil: straight ahead.
local function Draw(one)
  local set, mood = one.set, MOODS[one.mood] or MOODS.neutral
  local race = set.race
  local front, skin, tone = FRONT[one.side], set.skin, set.tone

  doll, arts, count, side, unit, dark = one, one.arts, 0, one.side, one.unit, one.dark or 1
  wide, high, headk = race.build[1], race.build[2], race.k
  sa, ca, ts, tc = SA[side], CA[side], TS[side], TC[side]
  POSES[one.pose](sin(one.t), one.t)

  local _, _, mid = Body(0, 0.6, 0)
  local far1, far2 = Far(1), Far(2)
  local first = far1 >= far2 and 1 or 2
  local raised1, raised2 = P[2] > 0.95, P[5] > 0.95
  local x, y = Body(P[19], P[20], P[21])

  -- what's farther away comes first
  if front then
    Behind(set)
    Tail(set)
  end

  for turn = 1, 2 do
    local m = turn == 1 and first or 3 - first

    if (m == 1 and far1 or far2) > mid + 0.02 and not (front and (m == 1 and raised1 or m == 2 and raised2)) then
      Arm(set, m)
    end
  end

  -- the legs: two, four, or none at all
  local legs = race.legs

  if legs == true then
    for m = 1, 2 do
      local leg = feet[m]

      leg[1], leg[2], leg[3], leg[4], leg[5] = P[m * 3 + 10], P[m * 3 + 11], P[m * 3 + 12], (m == 1 and -1 or 1) * 0.105, 0
      leg[6] = select(3, Body(leg[1], 0, leg[5]))
    end

    local one_, two = feet[1], feet[2]

    if one_[6] < two[6] then
      one_, two = two, one_
    end

    Leg(set, one_)
    Leg(set, two)
  elseif legs then
    for index, at in ipairs(legs) do
      local leg, m = feet[index], (index == 1 or index == 4) and 1 or 2

      leg[1], leg[2], leg[3], leg[4], leg[5] = at[1], P[m * 3 + 11], at[2] + P[m * 3 + 12] * 0.8, at[1] * 0.95, at[2]
      leg[6] = select(3, Body(leg[1], 0, leg[5]))
      four[index] = leg
    end

    table.sort(four, Order)

    for _, leg in ipairs(four) do
      if not front or leg[5] < -0.2 then
        Leg(set, leg)
      end
    end
  end

  Piece(set.body, x, y, wide, high, skin[1], skin[2], skin[3])

  for _, leg in ipairs(legs and legs ~= true and front and four or {}) do
    if leg[5] >= -0.2 then
      Leg(set, leg)
    end
  end

  local hue = set.legscolor

  Piece(set.hips, x, y, wide, high, hue[1], hue[2], hue[3])
  hue = set.topcolor
  Piece(set.top, x, y, wide, high, hue[1], hue[2], hue[3])
  hue = set.backcolor
  Piece(set.front, x, y, wide, high, hue[1], hue[2], hue[3])
  hue = set.neckcolor
  Piece(set.neck, x, y, wide, high, hue[1], hue[2], hue[3])

  for turn = 1, 2 do
    local m = turn == 1 and first or 3 - first

    if (m == 1 and far1 or far2) <= mid + 0.02 and not (front and (m == 1 and raised1 or m == 2 and raised2)) then
      Arm(set, m)
    end
  end

  if not front then
    Tail(set)
    Behind(set)
  end

  -- the head
  hx, hy, hz = P[19] + P[22], NECK * high + P[20] + P[23], 0.02 * wide + P[21] + P[24]

  local at, wear = race.eyes, set.face
  local ex, ey, ez = at[1], at[2], at[3]
  local gx, gy = one.gx, one.gy

  if not gx then
    gx, gy = See(0, ts, tc)
    gx, gy = gx * 0.62, gy * 0.62
  end

  for m = 1, 2 do
    local eye, q = eyes[m], m == 1 and -1 or 1

    eye.x, eye.y, eye.far = Head(q * ex, ey, ez)
    eye.shows, eye.r = Shows(q * ex * 1.15, 0.04, ez), at[4] * headk * (m == 1 and 1.1 or 0.92)
  end

  local flies = mood[6] or set.aura

  if flies == "flames" then
    Around(flies, ey)
  end

  Eye(set, mood, eyes[1], 1, true)
  Eye(set, mood, eyes[2], 2, true)
  x, y = Head(0, 0, 0)
  one.headx, one.heady = Head(0, ey, ez)
  Piece(set.head, x, y, 1, 1, skin[1], skin[2], skin[3])

  local bearded, mouth, mark, flat = race.beard, race.mouth, race.mark, headk / Dolls.FLAT
  local bx, by = Head(0, bearded[1], bearded[2])
  local size = bearded[3] * headk
  local open = mouth and Shows(0, sin(mouth[4] * pi / 180), cos(mouth[4] * pi / 180)) or 0

  Piece(set.beard, bx, by, size, size, tone[1], tone[2], tone[3])

  if mark then
    local v = Shows(mark[2], 0, mark[4])

    if v > 0.12 then
      local mx, my = Head(mark[2], mark[3], mark[4])

      Flat("MARKS:" .. mark[1], mx, my, mark[5] * flat * v, mark[5] * flat, skin[1], skin[2], skin[3])
    end
  end

  if open > 0.1 then
    local mx, my = Head(0, mouth[1], mouth[2])
    local s = mouth[3] * flat

    if set.stubble then
      Flat("FACES:stubble", mx, my, s * open, s)
    end

    Flat("MOUTHS:" .. (mood[5] or race.lip), mx, my, s * open, s)
  end

  Piece(set.over, x, y, 1, 1, skin[1], skin[2], skin[3])
  Piece(set.tache, bx, by, size, size, tone[1], tone[2], tone[3])
  Piece(set.scarf, bx, by, size, size)

  if wear and wear.at == "mouth" and open > 0.1 then
    local mx, my = Head(0, bearded[1] + 0.062 * bearded[3], bearded[2] + 0.02)

    Flat("FACES:" .. wear.name, mx, my, bearded[3] * flat * open, bearded[3] * flat)
  elseif wear and wear.at == "nose" and Shows(0, 0, 1) > -0.05 then
    local from = mouth or bearded
    local mx, my = Head(0, from[1] * 0.45 + ey * 0.55 - 0.02, max(from[2], ez) + 0.07)

    Flat("FACES:" .. wear.name, mx, my, 0.95 * flat, 0.95 * flat)
  end

  for turn = 1, 2 do
    local m = (turn == 1) == (eyes[1].far >= eyes[2].far) and 1 or 2
    local eye = eyes[m]

    Eye(set, mood, eye, m, false, gx, gy)

    if wear and wear.at == "eye" and (m == 1 and wear.left or m == 2 and wear.right) and eye.shows > 0.04 then
      local s = eye.r / Dolls.EYE

      Flat("FACES:" .. wear.name .. (m == 2 and FACE["FACES:" .. wear.name .. " right"] and " right" or ""), eye.x, eye.y, s * max(0.3, min(1, eye.shows * 1.12)), s, nil, nil, nil, m == 2)
    end
  end

  local brow = race.brow

  if brow then
    local s = brow[2] * flat

    for m = 1, 2 do
      if eyes[m].shows >= 0.05 then
        local mx, my = Head((m == 1 and -1 or 1) * ex, ey + brow[1] - (m == 1 and 0 or 0.02), ez + 0.03)

        Flat("BROWS:" .. (mood[2 + m] or (m == 1 and "up" or "flat")), mx, my, s * max(0.3, min(1, eyes[m].shows * 1.05)), s, brow[3] or tone[1], brow[4] or tone[2], brow[5] or tone[3], m == 2)
      end
    end
  end

  if set.hair then
    local scalp = race.scalp
    local mx, my = Head(0, scalp[1], -0.02)

    Piece(set.hair, mx, my, scalp[2] / 0.3 * headk, scalp[3] / 0.3 * headk, tone[1], tone[2], tone[3])
  end

  if set.hat then
    local hat = race.hat
    local mx, my = Head(0, hat[1], hat[2])

    Piece(set.hat, mx, my, hat[3] * headk, hat[3] * headk)
  end

  if front then
    for turn = 1, 2 do
      local m = turn == 1 and first or 3 - first

      if m == 1 and raised1 or m == 2 and raised2 then
        Arm(set, m)
      end
    end
  end

  if flies and flies ~= "flames" then
    Around(flies, ey)
  end

  -- what the last picture had more than this one
  for index = count + 1, #arts do
    local art = arts[index]

    if art.on then
      art.on = nil
      art:Hide()
    end
  end

  one.count = count
end

-- The pointer. All eyes follow it, and whoever sees it go around in circles quickly gets dizzy.

local px, py, turned, lastway, movedAt, circles = 0, 0, 0, nil, 0, {}
local dizzy = 0                         -- until when all of them are

local function Pointer(now)
  local x, y = GetCursorPosition()
  local dx, dy = x - px, y - py
  local long = dx * dx + dy * dy

  if long < 16 then
    if now - movedAt > 0.3 then
      turned, lastway = 0, nil
    end

    return
  end

  local way = atan2(dy, dx)

  px, py, movedAt = x, y, now

  if lastway then
    local by = way - lastway

    by = by > pi and by - ROUND or by < -pi and by + ROUND or by

    -- back and forth doesn't count, and neither does a corner
    if abs(by) > 2 or by * turned < 0 and abs(by) > 0.5 then
      turned = 0
      circles = {}
    else
      turned = turned + by
      circles[#circles + 1] = now
      circles[#circles + 1] = turned

      while circles[1] and now - circles[1] > WITHIN do
        table.remove(circles, 1)
        table.remove(circles, 1)
      end

      if circles[2] and abs(turned - circles[2]) > SPUN * ROUND then
        dizzy = now + DIZZY
        turned = 0
        circles = {}
      end
    end
  end

  lastway = way
end

function Doll.Dizzy(now)
  return now < dizzy
end

-- Everybody who can be seen. They're asked one after the other, and only those whose turn it is get drawn again.

local all = {}

local function Turned(from, to, by)
  local way = (to - from + HALF) % SIDES - HALF

  if abs(way) <= by then
    return to % SIDES
  end

  return (from + (way > 0 and by or -by)) % SIDES
end

local function Tick(one, now, seconds)
  local moves = false

  -- what it does for a while is over
  if one.till and now >= one.till then
    one.pose, one.till, one.t, one.fresh = one.base, nil, 0, true
  end

  if one.feltill and now >= one.feltill then
    one.feels, one.feltill, one.fresh = nil, nil, true
  end

  if one.spin then
    local before = one.spin

    one.spin, moves = min(1, one.spin + seconds / one.lasts), true

    if one.half and one.spin >= 0.5 then
      local half = one.half

      one.half = nil
      half()
    end

    one.way = (one.from + one.rounds * SIDES * (one.spin * one.spin * (3 - 2 * one.spin))) % SIDES
    one.spin = one.spin < 1 and one.spin or nil
    one.fresh = before and true
  elseif one.goal and one.way ~= one.goal then
    one.way, moves = Turned(one.way, one.goal, seconds * one.quick), true
  end

  if one.jump then
    one.jump, moves = one.jump + seconds, true

    local hop = one.jump * 2.2

    if hop >= one.hops then
      one.jump, one.lift = nil, 0
    else
      one.lift = sin(hop % 1 * pi) * one.tall
    end

    one:Put()
  end

  if one.pose ~= "idle" and one.pose ~= "sit" and one.pose ~= "hold" then
    moves = true
  end

  one.wait = one.wait - seconds

  if one.wait > 0 and not one.fresh then
    return
  end

  one.t = (one.t + (now - (one.drawn or now)) * ROUND / (PACE[one.pose] or 2) * (one.pace or 1)) % (ROUND * 60)
  one.drawn, one.wait, one.fresh = now, one.slow and LAZY or moves and FAST or SLOW, nil

  -- they blink now and then
  if now > (one.blink or 0) + 0.13 then
    one.blink = now + 2 + math.random() * 5
  end

  local mood = now < dizzy and not one.calm and "dizzy" or one.feels or one.mood
  local side_ = floor(one.way + 0.5) % SIDES
  local gx, gy

  if not one.blind then
    local scale = one:GetEffectiveScale()
    local x, y = one:GetCenter()

    if x and scale > 0 then
      local cx, cy = GetCursorPosition()

      gx, gy = cx / scale - x - (one.headx or 0) * one.unit, cy / scale - y - (one.heady or 1) * one.unit

      local long = sqrt(gx * gx + gy * gy) + 26

      gx, gy = gx / long * 0.86, gy / long * 0.86
      -- so small a step can't be seen
      gx, gy = floor(gx * 24 + 0.5) / 24, floor(gy * 24 + 0.5) / 24
    end
  end

  one.side, one.gx, one.gy = side_, gx, gy

  local real = one.mood

  one.mood = mood

  if now >= one.blink and mood == "neutral" then
    one.mood = "blink"
  end

  Draw(one)
  one.mood = real
end

MOODS.blink = { "shut", "shut", false, false, false }

local driver = CreateFrame("Frame")

driver:Hide()
driver:SetScript("OnUpdate", function(_, seconds)
  local now, any = GetTime(), false

  Pointer(now)

  for one in pairs(all) do
    if one:IsVisible() then
      any = true
      Tick(one, now, seconds)
    end
  end

  if not any then
    driver:Hide()
  end
end)

-- What a figure can do. They're methods of its frame.

local Can = {}

function Can:Put()
  self:SetPoint("CENTER", self.parent, self.corner, self.x, self.y + self.lift)
end

-- look: see Wardrobe.lua
function Can:Wear(look)
  self.set, self.fresh = Dress(look), true
  driver:Show()
end

-- the same with the fifteen letters, and only when they're others than before
function Can:Letters(letters)
  local look = letters ~= self.letters and BN.Wardrobe.Read(letters)

  if look then
    self.letters = letters
    self:Wear(look)
  end
end

function Can:At(x, y)
  if x ~= self.x or y ~= self.y then
    self.x, self.y = x, y
    self:Put()
  end
end

function Can:Size(size)
  self.unit, self.fresh = size, true
end

-- Which way it looks, from 0 to 63. now: at once, and otherwise it turns there.
function Can:Face(way, now)
  self.goal = way % SIDES

  if now then
    self.way = self.goal
  end

  self.fresh = true
  driver:Show()
end

-- it does something for so many seconds, or until it's told something else
function Can:Do(pose, seconds)
  if POSES[pose] then
    self.pose, self.till, self.t, self.fresh = pose, seconds and GetTime() + seconds or nil, 0, true

    if not seconds then
      self.base = pose
    end

    driver:Show()
  end
end

-- how it feels for so many seconds
function Can:Feel(mood, seconds)
  self.feels, self.feltill, self.fresh = MOODS[mood] and mood ~= "neutral" and mood or nil, seconds and GetTime() + seconds or nil, true
  driver:Show()
end

-- Once around and more. run: called when it's halfway, then it can wear something else.
function Can:Turn(run, rounds, seconds)
  if self.half then
    self.half()
  end

  self.from, self.rounds, self.lasts, self.spin, self.half = self.way, rounds or 1, seconds or 0.8, 0, run

  -- three times around at once is too much for anybody
  if self.rounds >= 3 then
    self:Feel("dizzy", DIZZY)
  end

  driver:Show()
end

function Can:Jump(hops, tall)
  self.jump, self.hops, self.tall = 0, hops or 3, tall or self.unit * 0.24
  driver:Show()
end

-- somebody who isn't in the game any more is only half there
function Can:Dim(on)
  local dark = on and 0.45 or 1

  if dark ~= (self.dark or 1) then
    self.dark, self.fresh = dark, true
  end
end

-- how it feels as long as nothing else happens
function Can:Always(mood)
  mood = MOODS[mood] and mood or "neutral"

  if mood ~= self.mood then
    self.mood, self.fresh = mood, true
    driver:Show()
  end
end

-- everything of it lies above this level. The answer: how many levels it needs.
function Can:Level(level)
  if self.level ~= level then
    self.level = level
    self:SetFrameLevel(level)

    for index, sheet in ipairs(self.sheets) do
      sheet:SetFrameLevel(level + index)
    end
  end

  return #self.sheets + 1
end

-- A figure with its feet at x, y from the upper left corner of parent. size: pixels for one unit, it's about 1.7 of them high on the picture.
function UI.Doll(parent, x, y, size, corner)
  local one = CreateFrame("Frame", nil, parent)

  for name, run in pairs(Can) do
    one[name] = run
  end

  one.parent, one.corner, one.x, one.y, one.lift, one.unit = parent, corner or "TOPLEFT", x, y, 0, size
  one.arts, one.sheets = {}, {}
  one.way, one.goal, one.quick, one.pose, one.base, one.t, one.mood, one.wait = HALF, HALF, 70, "idle", "idle", math.random() * 6, "neutral", 0
  one:SetWidth(1)
  one:SetHeight(1)
  one:Put()
  one:Wear({ race = 1 })
  all[one] = true
  one:SetScript("OnShow", function(self)
    self.fresh = true
    driver:Show()
  end)

  return one
end

-- Only the upper part of somebody, from this height up: for who sits behind a table. x, y: the middle of the edge that he's cut at. It has a window of its own, wide and tall, and that's one.box.
function UI.Bust(parent, x, y, size, waist, wide, tall)
  local box, child = CreateFrame("ScrollFrame", nil, parent), nil

  child = CreateFrame("Frame", nil, box)
  box:SetPoint("TOPLEFT", x - wide / 2, y + tall)
  box:SetWidth(wide)
  box:SetHeight(tall)
  child:SetWidth(wide)
  child:SetHeight(tall)
  box:SetScrollChild(child)

  local one = UI.Doll(child, wide / 2, -tall - waist * CE * size, size)

  one.box = box

  return one
end

-- The little one that belongs to somebody, or nothing when there's none. It stands next to him, x and y from his feet, and looks at the same side. pet: the one that was made here before, or nil
function Doll.Pet(pet, letters, parent, x, y, size, corner)
  local look = BN.Wardrobe.Read(letters)
  local kind = look and Dolls.WARDROBE.pet[look.pet]

  if not kind then
    if pet then
      pet:Hide()
    end

    return pet, nil
  end

  pet = pet or UI.Doll(parent, x, y, size * kind.size, corner)

  if pet.kind ~= kind then
    pet.kind = kind
    pet:Wear(BN.Wardrobe.Named(kind.look))
  end

  pet:Size(size * kind.size)
  pet:At(x, y)
  pet:Show()

  return pet, kind
end

-- draws one right now, without waiting for the next picture
function Doll.Draw(one)
  one.side = floor(one.way + 0.5) % SIDES
  one.fresh = nil
  Draw(one)
end

-- One piece alone, as big as it can be in this much room: for the tiles of the wardrobe. art: two pictures. color: 0xRRGGBB
function Doll.Show(art, sheet, way, color, room, tall)
  local list = sheet and (sheet.list or Unpack(sheet))
  local layers, n = sheet and sheet.layers or 0, sheet and way * sheet.layers * 8 or 0
  local left, right, top, low = 99, -99, -99, 99

  for layer = 0, layers - 1 do
    local at = n + layer * 8

    if list[at + 1] then
      left, right = min(left, list[at + 7]), max(right, list[at + 7] + list[at + 5])
      top, low = max(top, list[at + 8]), min(low, list[at + 8] - list[at + 6])
    end
  end

  local size = right > left and min(room / (right - left), tall / (top - low), UNIT) or 0
  local index = 0

  for layer = 1, 2 do
    local picture, has = art[layer], sheet and sheet[layer + 3]
    local at = n + index * 8

    index = index + (has and 1 or 0)

    if has and list[at + 1] and size > 0 then
      picture:SetTexture(sheet.file)
      picture:SetTexCoord(list[at + 1], list[at + 2], list[at + 3], list[at + 4])
      picture:SetWidth(list[at + 5] * size)
      picture:SetHeight(list[at + 6] * size)
      picture:ClearAllPoints()
      picture:SetPoint("TOPLEFT", art.parent, "TOP", (list[at + 7] - (left + right) / 2) * size, art.y + (list[at + 8] - (top + low) / 2) * size)

      if layer == 1 then
        picture:SetVertexColor(Split(color or 0xFFFFFF))
      end

      picture:Show()
    else
      picture:Hide()
    end
  end
end

Doll.Sheet = Sheet
