-- Longer windows, the same in all of Moophisto's addons: pull at the tab under a window, and its lists show more lines, while all words and pictures stay as big as they are. The corner is for the other
-- thing, it makes everything bigger, see Size.lua.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each addon that needs it, and the newest one does the work.
--
-- MooLong.Set(page, extra) makes a page so much longer, and returns whether anything in it can get longer. It finds out by itself what that is. A list is a frame with
--   More(rows) = so many lines more than it has by itself, base = how many that is, high = how high one line is, still = true when it isn't meant.
-- A map can take part, too: a frame with Deeper(extra), and deep = its height by itself.
-- The boxes around a list grow along, one next to them with the same lower edge (box = true) does, too, what lies below moves down, and everything else stays where it is. The page goes on putting its pieces
-- to where they are without all that.
-- MooLong.Can(page) = is there such a list in it? MooLong.Step(page) = how high a line is in the biggest one. MooLong.Fresh(page): when the page has made new pieces since, they take part, too.
-- MooLong.Tab(window, parent, options) = the tab. options: { get() = how much longer it is right now, put(extra) = so much from now on, keep() = that's final, step() = how high a line is, room() = how much
-- longer it can get at the most, speak(text) = the text in the language that somebody has picked }

local VERSION = 1

local old = _G.MooLong

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local find, floor, max, min = string.find, math.floor, math.max, math.min
local format, pairs = string.format, pairs

local FEW = 4                           -- a list with fewer lines than that stays as it is
local OVER = 7                          -- what lies below a list may begin so much above its lower edge
local EDGE = 14                         -- two boxes with lower edges that aren't farther apart end at the same height

local Long = type(old) == "table" and old or {}

Long.version = VERSION
_G.MooLong = Long

local pages = {}                        -- page -> { high = without all this, extra, seen = { frame -> how many pieces it had } }
local yards = {}                        -- frame -> { extra, low = the lowest edge of what grows in it, grown = { { left, right, bottom } } }
local kept = {}                         -- piece -> { frame, y = where the page has put it, high = how high the page wants it, more = how much higher it is, SetPoint, SetHeight = the game's own functions }

local function Count(frame)
  return frame:GetNumChildren() + frame:GetNumRegions()
end

-- a window with protected buttons in it can't be changed while there's a fight
local function Free(piece)
  return not (InCombatLockdown() and piece.IsProtected and piece:IsProtected())
end

-- how much lower something is that begins there
local function By(yard, left, top, right)
  if top >= yard.low - 2 then
    return yard.extra
  end

  for _, one in pairs(yard.grown) do
    if top >= one[3] - OVER and left < one[2] - 2 and right > one[1] + 2 then
      return yard.extra
    end
  end

  return 0
end

-- the left edge, for a point of the piece that hangs at a point of the upper edge of its frame
local function Left(frame, wide, point, at, x)
  local from = find(at, "LEFT$") and 0 or find(at, "RIGHT$") and frame:GetWidth() or frame:GetWidth() / 2

  return from + x - (find(point, "LEFT$") and 0 or find(point, "RIGHT$") and wide or wide / 2)
end

-- Where a piece is when nothing is longer: left, top, right and bottom, counted down from the upper edge of its frame. "all": it fills the frame. nil: it hangs at something else, so it goes along with that.
local function Rect(piece, frame)
  local one, count = kept[piece], piece:GetNumPoints()

  if count == 0 then
    return nil
  end

  local point, on, at, x, y = piece:GetPoint(1)

  if on and on ~= frame or count > 2 then
    return nil
  elseif count == 2 then
    local other, there, corner, right, low = piece:GetPoint(2)

    return point == "TOPLEFT" and at == "TOPLEFT" and other == "BOTTOMRIGHT" and corner == "BOTTOMRIGHT" and (not there or there == frame) and x == 0 and y == 0 and right == 0 and low == 0 and "all" or nil
  elseif not find(point, "^TOP") or not find(at, "^TOP") then
    return nil
  end

  local wide, high = piece:GetWidth() or 0, one and one.high or piece:GetHeight() or 0
  local left = Left(frame, wide, point, at, x)

  y = one and one.y or y

  return left, -y, left + wide, high - y
end

-- a page puts a piece somewhere else
local function Put(piece, point, a, b, c, d)
  local one = kept[piece]
  local on, at, x, y

  if type(a) ~= "table" and type(a) ~= "userdata" then
    on, at, x, y = one.frame, point, tonumber(a) or 0, tonumber(b) or 0
  elseif type(b) ~= "string" then
    on, at, x, y = a, point, tonumber(b) or 0, tonumber(c) or 0
  else
    on, at, x, y = a, b, tonumber(c) or 0, tonumber(d) or 0
  end

  one.y = nil

  if on == one.frame and find(point, "^TOP") and find(at, "^TOP") then
    local yard, wide = yards[one.frame], piece:GetWidth() or 0
    local left = Left(one.frame, wide, point, at, x)

    one.y = y
    y = y - By(yard, left, -y, left + wide)
  end

  one.SetPoint(piece, point, on, at, x, y)
end

local function Tall(piece, high)
  local one = kept[piece]

  one.high = high
  one.SetHeight(piece, high + one.more)
end

-- from now on this piece is moved from where its page puts it
local function Keep(piece, frame)
  if not kept[piece] then
    local _, _, _, _, y = piece:GetPoint(1)

    kept[piece] = { frame = frame, y = y, high = piece:GetHeight() or 0, more = 0, SetPoint = piece.SetPoint, SetHeight = piece.SetHeight }
    piece.SetPoint, piece.SetHeight = Put, Tall
  end

  return kept[piece]
end

local function Grow(piece, frame, extra)
  local one = Keep(piece, frame)

  if one.more ~= extra then
    one.more = extra
    one.SetHeight(piece, one.high + extra)
  end
end

local function IsList(frame)
  return type(frame.high) == "number" and type(frame.base) == "number"
end

-- a map, or another picture that can show more
local function IsMap(frame)
  return type(frame.deep) == "number"
end

-- can something be in there that this is about?
local function Holds(frame)
  local kind = frame:GetObjectType()

  return kind == "Frame" or kind == "ScrollFrame"
end

function Long.Can(frame)
  for _, kid in pairs({ frame:GetChildren() }) do
    if IsList(kid) then
      if not kid.still and kid.base >= FEW then
        return true
      end
    elseif IsMap(kid) or Holds(kid) and Long.Can(kid) then
      return true
    end
  end

  return false
end

-- how high a line is, in the list that has the most room, and one that can be seen comes first
function Long.Step(frame)
  local best, most = nil, 0

  local function Walk(one)
    for _, kid in pairs({ one:GetChildren() }) do
      if IsList(kid) then
        local size = not kid.still and kid.base >= FEW and kid.base * kid.high * (kid:IsVisible() and 100 or 1) or 0

        if size > most then
          best, most = kid, size
        end
      elseif Holds(kid) and not IsMap(kid) then
        Walk(kid)
      end
    end
  end

  Walk(frame)

  return best and best.high or 20
end

-- Makes everything in a frame longer that can be. Returns the lists in it: { left, right, bottom }, from its own upper left corner, or nil when there's none.
local function Look(frame, extra, page)
  local kids, regions = { frame:GetChildren() }, { frame:GetRegions() }
  local grown, low, boxes = {}, 0, {}

  page.seen[frame] = Count(frame)

  for _, kid in pairs(kids) do
    if IsList(kid) then
      local left, top, right = Rect(kid, frame)

      if type(left) == "number" and not kid.still and kid.base >= FEW then
        local bottom = top + kid.base * kid.high

        grown[#grown + 1], boxes[kid], low = { left, right, bottom }, bottom, max(low, bottom)
        kid:More(floor(extra / kid.high))
      end
    elseif IsMap(kid) then
      local left, top, right = Rect(kid, frame)

      if type(left) == "number" then
        grown[#grown + 1], boxes[kid], low = { left, right, top + kid.deep }, top + kid.deep, max(low, top + kid.deep)
        kid:Deeper(extra)
      end
    elseif Holds(kid) then
      local inner = Look(kid, extra, page)
      local left, top, _, bottom

      if inner then
        left, top, _, bottom = Rect(kid, frame)
      end

      if left == "all" then
        boxes[kid] = 0

        for _, one in pairs(inner) do
          grown[#grown + 1], low = one, max(low, one[3])
        end
      elseif left then
        for _, one in pairs(inner) do
          grown[#grown + 1] = { one[1] + left, one[2] + left, one[3] + top }
        end

        boxes[kid], low = bottom, max(low, bottom)
        Grow(kid, frame, extra)
      end
    end
  end

  if not grown[1] then
    return nil
  end

  local yard = yards[frame] or {}

  yards[frame] = yard
  yard.extra, yard.low, yard.grown = extra, low, grown

  for _, list in pairs({ kids, regions }) do
    for _, piece in pairs(list) do
      local left, top, right, bottom

      if boxes[piece] ~= 0 then
        left, top, right, bottom = Rect(piece, frame)
      end

      if type(left) == "number" and Free(piece) then
        local one, by = Keep(piece, frame), By(yard, left, top, right)
        local point, _, at, x = piece:GetPoint(1)

        one.SetPoint(piece, point, frame, at, x, -top - by)

        -- a box next to one that has grown, and that ends where that one did
        if piece.box and not boxes[piece] and by == 0 then
          local along = false

          for _, edge in pairs(boxes) do
            along = along or edge > 0 and top < edge - 4 * EDGE and bottom > edge - EDGE and bottom < edge + EDGE
          end

          if along then
            Grow(piece, frame, extra)
          end
        end
      end
    end
  end

  return grown
end

function Long.Set(frame, extra)
  local page = pages[frame]

  extra = max(0, extra or 0)

  if not page then
    -- nothing is touched as long as nobody wants it longer, or when it can't be
    if extra == 0 or not Long.Can(frame) then
      return Long.Can(frame)
    end

    page = { high = frame:GetHeight(), extra = 0, seen = {} }
    pages[frame] = page
  end

  if page.extra ~= extra then
    page.extra = extra
    frame:SetHeight(page.high + extra)
  end

  return Look(frame, extra, page) ~= nil
end

function Long.Fresh(frame)
  local page = pages[frame]

  for one, count in pairs(page and page.extra > 0 and page.seen or {}) do
    if Count(one) ~= count then
      Look(frame, page.extra, page)
      return true
    end
  end

  return false
end

-- The tab

local WIDE, HIGH = 62, 11
local pulled                            -- { tab, options, extra, y = where the mouse was, now } while somebody pulls

local driver = CreateFrame("Frame")

driver:Hide()

local function Mouse()
  local _, y = GetCursorPosition()

  return y
end

-- so much longer, in whole lines, and not longer than the screen
local function Fair(options, extra)
  local step, room = max(1, options.step()), options.room()

  return max(0, min(floor(extra / step + 0.5), floor(room / step)) * step)
end

local function Tip(tab, options)
  local speak = options.speak or function(text) return text end
  local lines = floor(options.get() / max(1, options.step()) + 0.5)

  GameTooltip:SetOwner(tab, "ANCHOR_BOTTOM")
  GameTooltip:SetText(lines > 0 and format(speak(lines == 1 and "%d more line" or "%d more lines"), lines) or speak("More lines"), 1, 0.82, 0.4)
  GameTooltip:AddLine(speak("Pull down here, and the lists in this window show more. All words and pictures stay as big as they are. The mouse wheel does it line by line. Right-click: its normal length."), 0.9, 0.86, 0.8, 1)
  GameTooltip:Show()
end

local function Change(options, extra)
  extra = Fair(options, extra)

  if extra ~= options.get() then
    options.put(extra)

    return true
  end
end

local function Let()
  local one = pulled

  pulled = nil
  driver:Hide()

  if one then
    one.options.keep()

    if not MouseIsOver(one.tab) then
      GameTooltip:Hide()
    end
  end
end

driver:SetScript("OnUpdate", function()
  if not pulled or not pulled.tab:IsVisible() or not IsMouseButtonDown("LeftButton") then
    Let()
  elseif Change(pulled.options, pulled.extra + (pulled.y - Mouse()) / pulled.tab:GetEffectiveScale()) then
    Tip(pulled.tab, pulled.options)
  end
end)

function Long.Tab(window, parent, options)
  local tab = CreateFrame("Button", nil, parent)

  tab:SetWidth(WIDE)
  tab:SetHeight(HIGH)
  tab:SetPoint("TOP", parent, "BOTTOM", 0, 1)
  tab:SetFrameLevel(parent:GetFrameLevel() + 20)
  tab:SetHitRectInsets(-5, -5, -2, -5)

  local back = tab:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.085, 0.065, 0.115, 0.985)
  back:SetAllPoints()

  for _, side in pairs({ { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
    local line = tab:CreateTexture(nil, "BORDER")

    line:SetTexture(0.82, 0.5, 0.24, 0.75)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
  end

  tab.lines = {}

  for index = 1, 2 do
    local line = tab:CreateTexture(nil, "ARTWORK")

    line:SetTexture(0.98, 0.72, 0.36, 0.85)
    line:SetWidth(24)
    line:SetHeight(1)
    line:SetPoint("TOP", 0, -1 - index * 3)
    tab.lines[index] = line
  end

  local lit = tab:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.9, 0.7, 0.16)
  lit:SetAllPoints()
  tab:RegisterForClicks("RightButtonUp")
  tab:EnableMouseWheel(true)
  tab:SetScript("OnEnter", function() Tip(tab, options) end)
  tab:SetScript("OnLeave", function()
    if not pulled then
      GameTooltip:Hide()
    end
  end)
  tab:SetScript("OnMouseDown", function(_, which)
    if which == "LeftButton" then
      pulled = { tab = tab, options = options, extra = options.get(), y = Mouse() }
      driver:Show()
    end
  end)
  tab:SetScript("OnMouseUp", function(_, which)
    if which == "LeftButton" and pulled then
      Let()
    end
  end)
  tab:SetScript("OnMouseWheel", function(_, turn)
    if Change(options, options.get() - turn * options.step()) then
      options.keep()
    end

    Tip(tab, options)
  end)
  tab:SetScript("OnClick", function()
    if Change(options, 0) then
      options.keep()
    end

    Tip(tab, options)
  end)
  window.longer = tab

  return tab
end
