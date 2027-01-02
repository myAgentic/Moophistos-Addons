-- The building blocks of the window: boxes, texts, buttons, inputs, lists and questions. All of them look the same everywhere.

local ADDON, TP = ...
local CreateFrame = MooSize.Frame
local Skin = MooSkin

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, gsub, match, sub = string.format, string.gsub, string.match, string.sub

local ART = "Interface\\AddOns\\" .. ADDON .. "\\"

local UI = {}

TP.UI = UI

UI.GOLD, UI.GREY, UI.GREEN, UI.ORANGE, UI.RED = "|cffffd100", "|cffabb1bd", "|cff60e070", "|cffff9040", "|cffff7868"

local RADIUS = 6                        -- of the corners of a box. Those of a button are a quarter of its height.

-- Words on gold are dark in both looks, and those on a button that's off often say why, so they stay readable.
UI.DARK, UI.DARKBIG, UI.OFF = Skin.Letters("ongold", "GameFontHighlightSmall"), Skin.Letters("ongold", "GameFontHighlight"), Skin.Letters("faint", "GameFontHighlightSmall")

-- A thin line around a frame, see Skin.lua. A color of its own is only for what has to stand out.
function UI.Edge(frame, alpha, red, green, blue)
  return Skin.Edge(frame, alpha, red and { red, green, blue } or nil)
end

-- What lies behind a row that's picked, or that the mouse is on: a soft one with some room around it. high: of the row
function UI.Row(row, layer, high, name, alpha)
  -- three pieces are enough for a low one. A high one would get too round by that.
  local piece = Skin.Soft(row, layer, high > 32 and RADIUS or nil, 0, 2, 1)

  if rawget(piece, "Bend") then
    piece:Bend(min(high, 32) - 2)
  end

  return Skin.Fill(piece, name, alpha)
end

-- the same for the one that's picked, with a thin golden line at its left, see Skin.Picked
function UI.Picked(row, layer, high)
  return Skin.Picked(UI.Row(row, layer, high, "veil"), row)
end

-- a thin line at the lower edge of a row, a bit shorter than that one
function UI.Under(row)
  local line = row:CreateTexture(nil, "BACKGROUND")

  line:SetPoint("BOTTOMLEFT", 8, 0)
  line:SetPoint("BOTTOMRIGHT", -8, 0)
  line:SetHeight(1)
  Skin.Hair(line, true)

  return Skin.Fill(line, "line", 0.07)
end

-- a thin line across a box or a window, between two parts that belong to it
function UI.Line(parent, x, y, width)
  local line = parent:CreateTexture(nil, "BORDER")

  line:SetPoint("TOPLEFT", x, y)
  line:SetWidth(width)
  line:SetHeight(1)
  Skin.Hair(line, true)

  return Skin.Fill(line, "line")
end

-- one of this addon's own pictures. A sign takes the color of a tone, see Skin.lua.
function UI.Art(parent, name, x, y, width, height, layer, tone)
  local art = parent:CreateTexture(nil, layer or "ARTWORK")

  art.picture = true
  art:SetTexture(ART .. name)
  art:SetPoint("TOPLEFT", x, y)
  art:SetWidth(width)
  art:SetHeight(height or width)

  return tone and Skin.Fill(art, tone) or art
end

-- Words

-- Who reads better with larger words can have them, see TP.TextSize. Headings are large already and only grow half as much. What has no room for that grows as far as it fits, and never gets smaller than it
-- was made. At the normal size nothing of this happens.
local GROWS = 4                         -- so many pixels higher a text of several lines may get, because what's below it doesn't make room
local labels = setmetatable({}, { __mode = "k" })
local pushes = setmetatable({}, { __mode = "k" })
local fonts = {}                        -- tone .. letters .. size -> { font, tone }
local part = 1                          -- how large the words are: 1 is normal

local function Larger(plain)
  return floor(plain * (plain >= 16 and 1 + (part - 1) / 2 or part) + 0.5)
end

local function Natural(label)
  local room = label.room

  if room > 0 then
    label:Wider(0)
  end

  local wide = label:GetStringWidth()

  if room > 0 then
    label:Wider(room)
  end

  return wide
end

-- a line with larger letters grows up and down alike, so it stays in the middle of its row
local function Sit(label, more)
  if label.more == more then
    return
  end

  label.more = more

  if label.high then
    label:High(label.high + more)
  end

  if label.at then
    label:Loose()
    label:Point("TOPLEFT", label.at[1], label.at[2] + more / 2)
  end
end

local function Fit(label)
  local font, now, flags = label:GetFont()

  if not font or part == 1 and not label.plain then
    return
  end

  local plain = label.plain or now
  local size, wide = Larger(plain), label.room > 0 and label.room - 1 or nil
  local high = label.high
  local one = high and high < plain * 2

  label.plain = plain

  if one then
    local roof = label:GetParent():GetHeight() or 0

    -- and not into the line above or below it
    size = max(plain, min(size, high + 1, roof > 0 and floor(roof - 3) or size))
  end

  label:SetFont(font, size, flags or "")

  local short = one

  if wide and size > plain then
    local all = Natural(label)

    -- how wide the words may be in so many lines: where one breaks something is left over
    local function Fits(tall)
      local long = all * tall / size

      if one then
        return long <= wide
      elseif high then
        local lines = max(1, floor(high / (tall + 2)))

        return long <= (lines == 1 and wide or wide * lines * 0.93)
      end

      local was = all * plain / size
      local lines = was <= wide and 1 or ceil(was / (wide * 0.93))

      short = lines == 1

      return (tall - plain) * lines <= GROWS and long <= (lines == 1 and wide or wide * lines * 0.93)
    end

    local best = size

    while best > plain and not Fits(best) do
      best = max(plain, best - 0.5)
    end

    if best ~= size then
      label:SetFont(font, best, flags or "")
      size = best
    end
  end

  Sit(label, short and max(0, ceil(size - plain)) or 0)
end

local function Write(self, text)
  self:Say(text)

  if part ~= 1 or self.plain then
    Fit(self)
  end
end

local function SetWidth(self, wide)
  self.room = wide
  self:Wider(wide)

  if part ~= 1 then
    Fit(self)
  end
end

local function SetHeight(self, high)
  self.high, self.more = high, 0
  self:High(high)

  if part ~= 1 then
    Fit(self)
  end
end

local function SetPoint(self, point, x, y, ...)
  -- only the usual way is moved a little for larger letters
  self.at = point == "TOPLEFT" and type(x) == "number" and not self.at and { x, y } or nil
  self:Point(point, x, self.at and y + (self.more or 0) / 2 or y, ...)
end

local function ClearAllPoints(self)
  self.at = nil
  self:Loose()
end

local function SetFontObject(self, font)
  self.plain = nil
  self:Letters(font)

  if part ~= 1 then
    Fit(self)
  end
end

-- makes a label that can have larger words
function UI.Reads(label)
  label.room, label.more = label:GetWidth() or 0, 0
  label.Say, label.Wider, label.High, label.Point, label.Loose, label.Letters = label.SetText, label.SetWidth, label.SetHeight, label.SetPoint, label.ClearAllPoints, label.SetFontObject
  label.SetText, label.SetWidth, label.SetHeight, label.SetPoint, label.ClearAllPoints, label.SetFontObject = Write, SetWidth, SetHeight, SetPoint, ClearAllPoints, SetFontObject
  labels[label] = true

  return label
end

-- the file, the size and the flags of a font
local PLAIN = { GameFontHighlight = 13, GameFontHighlightSmall = 11, ChatFontSmall = 12 }

local function FontOf(base)
  local font = MooSize.Font(base)
  local file, size, flags

  if type(font) == "table" and font.GetFont then
    file, size, flags = font:GetFont()
  end

  return file or "Fonts\\ARIALN.TTF", file and size or PLAIN[base], flags or ""
end

-- Letters for a button of the game's own kind: it takes them from a font and not from its words, so there's one for each size that comes up.
local function Letters(tone, base, size)
  local name = format("TradesmanPanel_%s_%s_%d", tone, base, size)

  if not fonts[name] then
    local font = CreateFont(name)

    font:SetFontObject(MooSize.Font(base))

    local file, _, flags = FontOf(base)

    font:SetFont(file, size, flags)
    font:SetShadowColor(0, 0, 0, 0)
    font:SetTextColor(Skin.Tone(tone))
    fonts[name] = { font, tone }
  end

  return fonts[name][1]
end

Skin.Heard(function()
  for _, one in pairs(fonts) do
    one[1]:SetTextColor(Skin.Tone(one[2]))
  end
end)

local INKS = { main = "ongold", golden = "ongold", danger = "bad" }

-- the words of a button: as large as they fit into it, and its sign in the color of the words
local function Dress(button)
  local tone = button.isOff and "faint" or INKS[button.look] or "ink"

  if button.symbol then
    Skin.Fill(button.symbol, tone)
  end

  -- red words on a little red: enough to see that this one can't be undone
  local danger = button.look == "danger" and not button.isOff

  if danger then
    Skin.Fill(button.soft, "bad", 0.2)
  end

  if part == 1 and not button.grown and not danger then
    return
  end

  local base = button.skinbig and "GameFontHighlight" or "GameFontHighlightSmall"
  local words = button:GetFontString()
  local _, plain = FontOf(base)

  if not words then
    return
  end

  button:SetNormalFontObject(Letters(tone, base, plain))

  local wide, room, size = words:GetStringWidth(), button:GetWidth() - 8, Larger(plain)

  size = min(size, floor(button:GetHeight() - 6))

  while size > plain and wide * size / plain > room do
    size = size - 1
  end

  size = max(plain, size)
  button.grown = part ~= 1 or nil
  button:SetNormalFontObject(Letters(tone, base, size))
  button:SetHighlightFontObject(Letters(tone, base, size))
  button:SetDisabledFontObject(Letters("faint", base, size))
end

-- Somebody writes in letters of this kind, also in larger ones.
local typed

local function Typing()
  if not typed then
    typed = CreateFont("TradesmanPanelTyping")
    typed:SetFontObject(MooSize.Font("ChatFontSmall"))
    typed:SetShadowColor(0, 0, 0, 0)
  end

  return typed
end

local function Type()
  local file, size, flags = FontOf("ChatFontSmall")

  Typing():SetFont(file, min(14, Larger(size)), flags)
end

function UI.WordSize()
  return floor(part * 100 + 0.5)
end

-- How large all words are, in percent: 90 to 130. Only for this panel when it runs alone, otherwise Bull Necessities by Moophisto decides.
function UI.TextSize(percent)
  percent = max(90, min(130, tonumber(percent) or 100)) / 100

  if percent == part then
    return
  end

  part = percent
  Type()

  for label in pairs(labels) do
    Fit(label)
  end

  for button in pairs(pushes) do
    Dress(button)
  end
end

-- Folds a window up to its title bar and opens it again: with a small button at its upper right corner, or with a double-click on the bar. That corner stays where it
-- is, so a second click in the same spot opens the window again. Call it when only what stays has been drawn: the background, the bar, the icon and the title.
-- Everything that comes later goes away meanwhile. wide, high: its size when it's folded. x, y: where the button is, from that corner. after(folded): what else
-- changes. window.stay[frame] = true: this one stays, too.
local TWICE = 0.4                       -- seconds between two clicks that belong together

function UI.Fold(window, wide, high, x, y, after)
  local button = UI.Quiet(UI.Push(window, "-", 0, 0, 22, function() window:Fold(not window.folded) end))
  local gone = {}

  window.stay, window.folded, window.fold = { [button] = true }, false, button

  for _, one in ipairs({ window:GetRegions() }) do
    window.stay[one] = true
  end

  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", x, y)
  UI.Tip(button, function() return window.folded and "Open it again" or "Fold it up" end, "Only the title bar stays, and everything goes on. A double-click on the bar does the same.")

  function window:Fold(on)
    on = on and true or false

    if self.folded == on then
      return
    end

    local right, top = self:GetRight(), self:GetTop()

    self.folded = on

    if on then
      self.open = { self:GetWidth(), self:GetHeight() }

      for _, list in ipairs({ { self:GetChildren() }, { self:GetRegions() } }) do
        for _, one in ipairs(list) do
          if not self.stay[one] and one:IsShown() then
            one:Hide()
            gone[#gone + 1] = one
          end
        end
      end
    end

    self:SetWidth(on and wide or self.open[1])
    self:SetHeight(on and high or self.open[2])

    if right and top then
      self:ClearAllPoints()
      self:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
    end

    if not on then
      for _, one in ipairs(gone) do
        one:Show()
      end

      gone = {}
    end

    button:SetText(on and "+" or "-")
    GameTooltip:Hide()

    if after then
      after(on)
    end

    TP.Changed()
  end

  window[window:GetScript("OnMouseUp") and "HookScript" or "SetScript"](window, "OnMouseUp", function(self, which)
    local _, my = GetCursorPosition()

    if which ~= "LeftButton" or not self:GetTop() or my / self:GetEffectiveScale() < self:GetTop() - high then
      return
    elseif GetTime() - (self.clicked or -9) < TWICE then
      self.clicked = nil
      self:Fold(not self.folded)
    else
      self.clicked = GetTime()
    end
  end)
end

-- tone: "gold" is for the one thing that should be seen first and wants dark words on it, the others lie behind a page full of words.
function UI.Gild(texture, tone)
  Skin.Fill(texture, tone == "gold" and "gold" or "card")
end

-- the line around a small window
function UI.Rim(frame)
  UI.Edge(frame)
end

-- a card on a window, with round corners
function UI.Box(parent, x, y, width, height, _, edge)
  local box = CreateFrame("Frame", nil, parent)

  box:SetPoint("TOPLEFT", x, y)
  box:SetWidth(width)
  box:SetHeight(height)
  box.box = true                        -- it grows along with a list in a longer window, see Long.lua
  box.back = Skin.Fill(Skin.Soft(box, nil, min(RADIUS, floor(min(width, height) / 3))), "card")
  UI.Edge(box, edge or 0.35)

  return box
end

-- the ground of a window
function UI.Ground(window)
  -- what lies over the game's world lets a little of it through
  window.back = Skin.Fill(Skin.Soft(window, nil, 8), "ground", window.night and 0.88 or nil)
  UI.Edge(window)

  return window.back
end

-- the middle of a window, or where that would be if it weren't folded up
function UI.Middle(frame)
  local x, y = frame:GetCenter()
  -- a longer window hangs down from where it is at its normal length
  local more = (frame.extra or 0) / 2

  if x and frame.folded then
    return frame:GetRight() - frame.open[1] / 2, frame:GetTop() - frame.open[2] / 2 + more
  end

  return x, y and y + more
end

-- remembers where it is: its middle, in the units of the screen, because its own ones change with its size
function UI.Keep(frame, name)
  local x, y = UI.Middle(frame)
  local k = MooSize.K(frame)

  if x then
    TP.opt.places[name] = { math.floor(x * k + 0.5), math.floor(y * k + 0.5) }
  end
end

-- Makes a window that can be dragged anywhere with the mouse. name: then it comes back to its place, even after a logout. after(frame): what else is
-- done when it's let go.
function UI.Drag(frame, name, after)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()

    if name then
      UI.Keep(self, name)
    end

    if after then
      after(self)
    end
  end)
end

-- Whatever takes clicks on a window keeps the window from being dragged there. With this it passes that on, so a small bar full of buttons can be grabbed anywhere.
function UI.DragBy(part, frame)
  part:RegisterForDrag("LeftButton")
  part:SetScript("OnDragStart", function()
    if GameTooltip:IsOwned(part) then
      GameTooltip:Hide()
    end

    frame:GetScript("OnDragStart")(frame)
  end)
  part:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
end

-- puts it where you've left it, or else so far from the middle of the screen. It has its size already.
function UI.Place(frame, name, x, y)
  local at, k = TP.opt.places[name], MooSize.K(frame)
  local more = (frame.extra or 0) / 2

  frame:ClearAllPoints()

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local left, low = MooSize.Inside(at[1], at[2])

    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", left / k, low / k - more)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", (x or 0) / k, (y or 0) / k - more)
  end
end

-- how big all windows are that have no size of their own: the suite has a setting for that
local function All()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.WindowSize) == "function" and suite.WindowSize() or 100
end

-- Gives a window its size, and a corner to change that. Before UI.Place. name: the one of its place, or nil when it has none. more: { base = how big 100% is, after(window), held(), low(), bare = no corner }
function UI.Sizable(window, name, more)
  local key = "big_" .. (name or window:GetName())

  more = more or {}
  MooSize.Window(window, { base = more.base, held = more.held, low = more.low, all = All, get = function() return TP.opt.places[key] end, set = function(percent)
    TP.opt.places[key] = percent
  end, full = function(self)
    if self.folded then
      return self.open[1], self.open[2]
    end

    return self:GetWidth(), self:GetHeight()
  end, after = function(self, done)
    if done and name and self:GetLeft() and not (more.held and more.held()) then
      UI.Keep(self, name)
    end

    if more.after then
      more.after(self)
    end
  end })

  if not more.bare then
    MooSize.Corner(window)
  end
end

-- a number that lies on a picture: white with a dark shadow in both looks
function UI.Over(text)
  text.night = true
  text:SetTextColor(1, 1, 1)
  text:SetShadowColor(0, 0, 0, 1)
  text:SetShadowOffset(1, -1)

  return text
end

function UI.Label(parent, font, x, y, width, justify)
  local text = UI.Reads(MooSize.Text(parent, font))

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")

  -- a heading is large and bright, not golden: gold is for the one thing that comes next
  if font == "GameFontNormalLarge" or font == "GameFontNormal" or font == "GameFontNormalSmall" then
    text:SetTextColor(1, 1, 1)
  end

  return font == "NumberFontNormalSmall" and UI.Over(text) or text
end

-- the words above a column
function UI.Head(parent, x, y, width, justify)
  return Skin.Ink(UI.Label(parent, "GameFontHighlightSmall", x, y, width, justify), "soft")
end

-- the way back to where somebody was: a button with an arrow in front of its words
function UI.Back(parent, x, y, width, onClick, text)
  local button = UI.Quiet(UI.Push(parent, text or "Back", x, y, width, onClick))

  UI.Art(button, "Chevron", 9, -6, 10, 10, "OVERLAY", "soft"):SetTexCoord(1, 0, 0, 1)

  return button
end

-- title, text: words, or functions that return them. Without a title there's no tooltip. It shows on a gray button, too, because that's when
-- people wonder.
function UI.Tip(frame, title, text)
  if frame.SetMotionScriptsWhileDisabled then
    frame:SetMotionScriptsWhileDisabled(true)
  end

  frame:SetScript("OnEnter", function(self)
    local words = title

    if type(title) == "function" then
      words = title()
    end

    if not words then
      return
    end

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(words)

    local more = type(text) == "function" and text() or type(text) == "string" and text

    if more then
      GameTooltip:AddLine(more, 1, 1, 1, 1)
    end

    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- these words are a sign on a button: its picture, and whether it looks the other way
local SIGNS = { x = { "Cross" }, X = { "Cross" }, ["+"] = { "Plus" }, ["-"] = { "Minus" }, ["<"] = { "Chevron", true }, [">"] = { "Chevron" } }

-- Shows words as a sign when they are one. label: the words themselves. Returns whether they are.
local function Sign(button, words, label, high)
  local sign = SIGNS[words or ""]

  if sign and not button.symbol then
    button.symbol = button:CreateTexture(nil, "OVERLAY")
    button.symbol.picture = true
    button.symbol:SetPoint("CENTER")
  end

  if button.symbol then
    UI.Show(button.symbol, sign)

    if label then
      label:SetAlpha(sign and 0 or 1)
    end
  end

  if sign then
    local size = max(8, min(12, floor(high * 0.55)))

    button.symbol:SetTexture(ART .. sign[1])
    button.symbol:SetTexCoord(sign[2] and 1 or 0, sign[2] and 0 or 1, 0, 1)
    button.symbol:SetWidth(size)
    button.symbol:SetHeight(size)
  end

  return sign and true or false
end

-- How a button looks. "main" is gold: what people come to a page or a small window for, and there's only one of it. "golden" is the same on the DP market. "danger" is red:
-- that can't be undone. "quiet" is everything else. Bull Necessities by Moophisto has the same looks.
function UI.Push(parent, text, x, y, width, onClick)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)

  -- Words on gold are dark, and so are the g, s and c in them: nobody could read a golden one there.
  local write = button.SetText

  function button:SetText(words)
    if words and (self.look == "main" or self.look == "golden") then
      words = gsub(words, "|c%x%x%x%x%x%x%x%x(%a)|r", "%1")
    end

    write(self, words)

    if SIGNS[words or ""] or self.symbol then
      Sign(self, words, self:GetFontString(), self:GetHeight())
    end

    Dress(self)
  end

  pushes[button] = true
  button:SetScript("OnClick", function(self, which)
    -- for a report, in case that something breaks: only the words that it was made with, there's never a name in those
    TP.Step("click", text)
    onClick(self, which)
    TP.Changed()
  end)

  button:SetText(text)
  UI.Look(button, "main")

  -- the game gives it other letters whenever it's switched on or off
  for _, what in ipairs({ "Enable", "Disable", "SetWidth", "SetHeight" }) do
    local does = button[what]

    button[what] = function(self, ...)
      does(self, ...)
      Dress(self)
    end
  end

  return button
end

-- Two buttons below each other, or next to each other in one line at y when there has to be room above them. one, two: where they are otherwise.
function UI.Halves(first, second, y, x, one, two, width)
  first:ClearAllPoints()
  second:ClearAllPoints()
  first:SetPoint("TOPLEFT", x, y or one)
  second:SetPoint("TOPLEFT", y and x + width / 2 + 1 or x, y or two)
  first:SetWidth(y and width / 2 - 1 or width)
  second:SetWidth(y and width / 2 - 1 or width)
end

function UI.Look(button, look)
  button.look = look
  Skin.Push(button, look == "golden" and "main" or look)
  Dress(button)

  return button
end

function UI.Quiet(button)
  return UI.Look(button, "quiet")
end

function UI.Danger(button)
  return UI.Look(button, "danger")
end

function UI.Golden(button)
  return UI.Look(button, "golden")
end

-- the main button in the bar at the bottom of a page: higher, and with bigger words
function UI.Big(button)
  button:SetHeight(32)
  button.big = true
  Skin.Push(button, nil, true)
  Dress(button)

  return button
end

-- The bar at the bottom of a page, always in the same place: what you're about to do, what you get, and at the right the one main button.
-- bar:Write(what, note, sum, picture). up: the page begins so far below the top, so the bar goes up as much
function UI.Bar(page, up)
  local bar = UI.Box(page, 0, (up or 0) - 322, TP.WIDE, 48, 1, 0.7)

  bar.icon = UI.Icon(bar, 9, -8, 32)
  bar.what = UI.Label(bar, "GameFontHighlight", 51, -10, 290)
  bar.what:SetHeight(14)
  bar.note = UI.Label(bar, "GameFontHighlightSmall", 51, -27, 300)
  bar.get = UI.Label(bar, "GameFontNormalSmall", 356, -8, 124, "RIGHT")
  bar.get:SetText("You get")
  bar.sum = UI.Label(bar, "GameFontNormalLarge", 336, -22, 144, "RIGHT")

  function bar:Write(what, note, sum, picture)
    self.what:SetText(what)
    self.note:SetText(UI.GREY .. note .. "|r")
    self.sum:SetText(sum)
    self.icon:SetTexture(picture)
    UI.Show(self.get, sum ~= "")
  end

  return bar
end

-- A small question mark that explains something
function UI.Hint(parent, x, y, title, text)
  local hint = CreateFrame("Button", nil, parent)

  hint:SetPoint("TOPLEFT", x, y)
  hint:SetWidth(13)
  hint:SetHeight(13)
  hint.back = Skin.Fill(Skin.Soft(hint), "raised")
  hint.back:Bend(13)
  UI.Label(hint, "GameFontHighlightSmall", 0, -1, 13, "CENTER"):SetText("?")
  UI.Tip(hint, title, text)

  return hint
end

-- Words above a column that sort the list by it. Paint(on): the list is sorted by this one.
function UI.Sorter(parent, x, y, width, text, justify, onClick)
  local head = CreateFrame("Button", nil, parent)

  head:SetPoint("TOPLEFT", x, y)
  head:SetWidth(width)
  head:SetHeight(15)
  head.label = Skin.Ink(UI.Label(head, "GameFontHighlightSmall", 0, -2, width, justify), "soft")

  Skin.Fill(Skin.Soft(head, "HIGHLIGHT", 4, 3), "veil")
  head:SetScript("OnClick", function()
    onClick()
    TP.Changed()
  end)

  head.label:SetText(text)

  function head:Paint(on)
    Skin.Ink(self.label, on and "ink" or "soft")
  end

  return head
end

-- golden around a box as long as somebody writes there. edge: the line around it
local function Golden(box, edge)
  box:HookScript("OnEditFocusGained", function()
    for _, line in ipairs(edge) do
      Skin.Fill(line, "gold", 0.8)
    end
  end)
  box:HookScript("OnEditFocusLost", function()
    for _, line in ipairs(edge) do
      Skin.Fill(line, "line")
    end
  end)
end

-- A small box for a whole number in the row of a list. onType(number) while somebody types, onDone() after enter or a click somewhere else
function UI.Cell(parent, x, y, width, digits, onType, onDone)
  local cell = CreateFrame("EditBox", nil, parent)

  cell:SetPoint("TOPLEFT", x, y)
  cell:SetWidth(width)
  cell:SetHeight(15)
  cell:SetAutoFocus(false)
  cell:SetNumeric(true)
  cell:SetMaxLetters(digits)
  cell:SetFontObject(Typing())
  cell:SetTextInsets(3, 3, 0, 0)
  cell:SetJustifyH("RIGHT")
  cell.back = Skin.Fill(Skin.Soft(cell, nil, 4), "sunk")
  cell:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  cell:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  cell:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
  cell:SetScript("OnEditFocusLost", function(self)
    self:HighlightText(0, 0)
    onDone(self)
    TP.Changed()
  end)
  cell:SetScript("OnTextChanged", function(self)
    if self:GetText() ~= self.own then
      self.own = self:GetText()
      onType(tonumber(self.own) or 0, self)
      TP.Changed()
    end
  end)

  Golden(cell, UI.Edge(cell))

  -- shows a number that nobody has typed
  function cell:Write(number)
    local text = number and number > 0 and tostring(number) or ""

    if self.own ~= text and not self:HasFocus() then
      self.own = text
      self:SetText(text)
    end
  end

  return cell
end

-- A flat button for the row of a list. button:Paint(text, look): true is green, for something that's on or done. "chosen" is the chosen one of several buttons.
-- "main" is gold, and "danger" is red. Without a look it's quiet.
local FLAT = { main = { "gold", 1, "ongold" }, danger = { "bad", 0.25, "bad" }, chosen = { "high", 1, "ink" }, done = { "good", 0.22, "good" }, plain = { "raised", 1, "ink" } }

function UI.Flat(parent, x, y, width, onClick)
  local button = CreateFrame("Button", nil, parent)

  button:SetPoint("TOPLEFT", x, y)
  button:SetWidth(width)
  button:SetHeight(15)
  button.back = Skin.Soft(button)
  button.back:Bend(15)
  button.label = UI.Label(button, "GameFontHighlightSmall", 1, -2, width - 2, "CENTER")

  local lit = Skin.Fill(Skin.Soft(button, "HIGHLIGHT"), "veil")

  lit:Bend(15)
  button:SetScript("OnClick", function(self)
    onClick(self)
    TP.Changed()
  end)

  function button:Paint(text, look)
    self.label:SetText(text)

    local color = FLAT[look] or look and FLAT.done or FLAT.plain

    Skin.Fill(self.back, color[1], color[2])
    Skin.Ink(self.label, color[3])

    if Sign(self, text, self.label, 16) then
      Skin.Fill(self.symbol, color[3])
    end
  end

  return button
end

-- Some things only happen when you click on a button of the game's own kind. So one of those lies on top of ours as long as the mouse is there, and it's gone
-- during a fight. macro() is what the click does, or nil when there's nothing to do. It's asked again and again while the mouse stays, so the same place has
-- the click for the next thing. after: runs with each click.
local cover
local under                             -- our button that the mouse is on: { button, macro, after }
local LOOKS_AGAIN = 0.2
local watch, since = CreateFrame("Frame"), 0

local function Uncover()
  if cover and cover:IsShown() and not InCombatLockdown() then
    cover:Hide()
    GameTooltip:Hide()
  end
end

local function Lay()
  if InCombatLockdown() then
    return
  end

  local text = under.macro()

  if not text then
    return Uncover()
  elseif not cover then
    cover = CreateFrame("Button", "MoophistosTradesmanCover", UIParent, "SecureActionButtonTemplate")
    cover:RegisterForClicks("LeftButtonUp")
    cover:SetAttribute("type1", "macro")
    cover:SetScript("OnLeave", Uncover)
    cover:HookScript("OnClick", function(self)
      local after = self.after

      Uncover()
      since = 0

      if after then
        after()
      end

      TP.After(0.5, TP.Turn)
    end)
    TP.On("PLAYER_REGEN_DISABLED", Uncover)
  end

  local button = under.button
  local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local x, y = button:GetCenter()

  cover.after = under.after
  cover:SetAttribute("macrotext1", text)
  cover:SetFrameStrata("TOOLTIP")
  cover:SetWidth(button:GetWidth() * scale)
  cover:SetHeight(button:GetHeight() * scale)
  cover:ClearAllPoints()
  cover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
  cover:Show()
end

watch:Hide()
watch:SetScript("OnUpdate", function(self, elapsed)
  since = since + elapsed

  if since < LOOKS_AGAIN then
    return
  end

  since = 0

  if under and under.button:IsVisible() and MouseIsOver(under.button) then
    TP.Safe(Lay)
  else
    under = nil
    Uncover()
    self:Hide()
  end
end)

function UI.Cover(button, macro, after)
  local one = { button = button, macro = macro, after = after }

  button:HookScript("OnEnter", function()
    under, since = one, 0
    Lay()
    watch:Show()
  end)
  button:HookScript("OnHide", Uncover)
end

function UI.Enable(button, on)
  if on then
    button:Enable()
  else
    button:Disable()
  end

end

function UI.Show(frame, on)
  if on then
    frame:Show()
  else
    frame:Hide()
  end
end

local names = 0

-- the game's own boxes give their parts names that are made from their own one, so they need one
local function Named(kind, parent, template)
  names = names + 1

  return CreateFrame(kind, "TradesmanPanel" .. kind .. names, parent, template)
end

-- a line to write in. hint: what stands there in gray as long as it's empty.
function UI.Input(parent, x, y, width, letters, hint, onChange, onEnter)
  local box = Named("EditBox", parent, "InputBoxTemplate")

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetFontObject(Typing())

  -- the game's line to write in reaches five units out at the left, and so does its edge
  local rim = CreateFrame("Frame", nil, box)

  rim:SetPoint("TOPLEFT", -5, 0)
  rim:SetPoint("BOTTOMRIGHT")
  rim.radius = 5
  Golden(box, UI.Edge(rim))
  box.hint = UI.Label(box, "GameFontDisableSmall", 2, -5, width - 6)
  box.hint:SetText(hint or "")
  box:SetScript("OnTextChanged", function(self)
    UI.Show(self.hint, self:GetText() == "")

    if onChange then
      onChange(self:GetText())
      TP.Changed()
    end
  end)
  box:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()

    if onEnter then
      onEnter(self:GetText())
      TP.Changed()
    end
  end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

  return box
end

-- A box for a text of several lines, with a dark back. long: the text can have more lines than the box, those aren't shown then.
function UI.Note(parent, x, y, width, height, letters, onType, long)
  local back = UI.Box(parent, x, y, width, height, 0.9, 0.5)

  Skin.Fill(back.back, "sunk")

  local view = long and CreateFrame("ScrollFrame", nil, back)
  local note = CreateFrame("EditBox", nil, view or back)

  if view then
    view:SetPoint("TOPLEFT", 6, -5)
    view:SetWidth(width - 12)
    view:SetHeight(height - 10)
    view:SetScrollChild(note)
  end

  note:SetPoint("TOPLEFT", view and 0 or 6, view and 0 or -5)
  note:SetWidth(width - 12)
  note:SetHeight(height - 10)
  note:SetMultiLine(true)
  note:SetAutoFocus(false)
  note:SetMaxLetters(letters)
  note:SetFontObject(Typing())
  note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  note:SetScript("OnTextChanged", function(self)
    -- only what somebody types himself counts, not a text from this panel
    if self:GetText() ~= self.own then
      self.own = nil
      onType(self:GetText())
      TP.Changed()
    end
  end)

  function note:Write(text)
    self.own = text
    self:SetText(text)
    self.own = self:GetText()
  end

  return note
end

-- a small box for a whole number
function UI.Count(parent, x, y, width, digits, onChange)
  local box = UI.Input(parent, x, y, width, digits, nil, onChange)

  box:SetNumeric(true)

  return box
end

-- Gold, silver and copper, each in a box of its own. money:Set(copper) doesn't call onChange, typing does. The game reports a new text
-- later, no matter who has written it, so what counts is whether it's another sum.
function UI.MoneyBox(parent, x, y, onChange)
  local money, setting = { boxes = {}, last = 0 }, false
  local at = x

  for index, part in ipairs({ { 62, 6, "Gold" }, { 26, 2, "Silver" }, { 26, 2, "Copper" } }) do
    local box = UI.Count(parent, at + 6, y, part[1], part[2], function()
      local copper = money:Get()

      if not setting and copper ~= money.last then
        money.last = copper
        onChange(copper)
      end
    end)
    local coin = parent:CreateTexture(nil, "ARTWORK")

    coin:SetTexture("Interface\\MoneyFrame\\UI-" .. part[3] .. "Icon")
    coin:SetWidth(13)
    coin:SetHeight(13)
    coin:SetPoint("TOPLEFT", at + part[1] + 9, y - 4)
    box:SetScript("OnTabPressed", function() money.boxes[index % 3 + 1]:SetFocus() end)
    money.boxes[index] = box
    at = at + part[1] + 27
  end

  function money:Get()
    local boxes = self.boxes

    return (tonumber(boxes[1]:GetText()) or 0) * 10000 + (tonumber(boxes[2]:GetText()) or 0) * 100 + (tonumber(boxes[3]:GetText()) or 0)
  end

  function money:Set(copper)
    copper = max(0, floor((copper or 0) + 0.5))
    setting = true
    self.boxes[1]:SetText(copper >= 10000 and tostring(floor(copper / 10000)) or "")
    self.boxes[2]:SetText(copper >= 100 and tostring(floor(copper / 100) % 100) or "")
    self.boxes[3]:SetText(copper > 0 and tostring(copper % 100) or "")
    setting = false
    self.last = self:Get()
  end

  return money
end

-- a box for a tick, or a round one for a choice, with its text next to it
function UI.Tick(parent, x, y, width, text, onClick, round)
  local tick = Named("CheckButton", parent, "UICheckButtonTemplate")
  local size = round and 16 or 22

  tick:SetWidth(size)
  tick:SetHeight(size)
  tick:SetPoint("TOPLEFT", x, y)
  tick:SetHitRectInsets(0, -width, 0, 0)
  tick.label = UI.Reads(MooSize.Text(tick, "GameFontHighlightSmall"))
  tick.label:SetPoint("LEFT", tick, "RIGHT", 3, 0)
  tick.label:SetWidth(width)
  tick.label:SetJustifyH("LEFT")
  tick.label:SetText(text)
  tick:SetScript("OnClick", function(self)
    onClick(self:GetChecked() and true or false)
    TP.Changed()
  end)

  return tick
end

-- A tick in the form for an offer: with all of your characters, or only with one of them? holder.only is the name of that one, or nil. tick:Read() shows how it stands.
function UI.Everybody(parent, x, y, width, holder)
  local tick = UI.Tick(parent, x, y, width, "", function(on)
    holder.only = not on and TP.name or nil
    TP.opt.all = on
  end)

  UI.Tip(tick, "With all of my characters", "Then it's on the list whichever of your characters you play, and each of them can change it. Without the tick only the one that you play now offers it.")

  function tick:Read()
    self:SetChecked(not holder.only)
    self.label:SetText("With all of my characters" .. (holder.only and format("%s, now only with %s|r", UI.GREY, holder.only) or ""))
  end

  return tick
end

-- the box for a tick in the look of the rows: frame.square, and frame.tick that's shown or not
function UI.Mark(frame, x, y)
  frame.hole = UI.Art(frame, "Soft", x + 2, y - 2, 12, 12, "BORDER", "sunk")
  frame.square = UI.Art(frame, "Box", x + 1, y - 1, 14, 14, "ARTWORK", "faint")
  frame.tick = UI.Art(frame, "Tick", x + 3, y - 3, 11, 11, "OVERLAY", "ink")
end

function UI.Icon(parent, x, y, size)
  local icon = parent:CreateTexture(nil, "ARTWORK")

  icon:SetPoint("TOPLEFT", x, y)
  icon:SetWidth(size)
  icon:SetHeight(size)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  return icon
end

-- Puts a picture into an icon: one of the game's own icons, or one of this addon's pictures when there's a star in front of the name.
function UI.Picture(icon, name)
  if sub(name, 1, 1) == "*" then
    icon:SetTexture(ART .. sub(name, 2))
    icon:SetTexCoord(0, 1, 0, 1)
  else
    icon:SetTexture("Interface\\Icons\\" .. name)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
end

-- An icon that shows the item's tooltip and links it with a shift-click. square.link: the item
function UI.Square(parent, x, y, size)
  local square = CreateFrame("Button", nil, parent)

  square:SetPoint("TOPLEFT", x, y)
  square:SetWidth(size)
  square:SetHeight(size)
  square.icon = square:CreateTexture(nil, "ARTWORK")
  square.icon:SetAllPoints()
  square.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  UI.Edge(square, 0.6)
  square:SetScript("OnEnter", function(self) UI.ShowItem(self, self.link) end)
  square:SetScript("OnLeave", function() GameTooltip:Hide() end)
  square:SetScript("OnClick", function(self) UI.LinkItem(self.link) end)

  return square
end

-- the tooltip of an item. note: a line below it
function UI.ShowItem(owner, link, note)
  if link then
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(match(link, "item:[%-%d:]+") or link)

    -- its ending comes by chance, and nobody has seen one yet
    for index = 2, note and 0 or GameTooltip:NumLines() do
      local line = _G["GameTooltipTextLeft" .. index]

      if line and line:GetText() == ITEM_RANDOM_ENCHANT then
        note = TP.ANYSTATS
      end
    end

    if note then
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(note, 0.71, 0.68, 0.64, 1)
    end

    GameTooltip:Show()
  end
end

-- shift-click: into the chat. ctrl-click: try it on.
function UI.LinkItem(link)
  if link and IsModifiedClick("CHATLINK") then
    ChatEdit_InsertLink(match(link, "|H") and link or select(2, GetItemInfo(link)) or link)
    return true
  elseif link and IsModifiedClick("DRESSUP") then
    DressUpItemLink(link)
    return true
  end

  return false
end

-- A list. columns: { x, width, justify, font, y }, for each text of a row. Without y it stands in the middle. paint(row, item): sets row.text[1],
-- row.text[2], ... and row.icon. list.bare: no lines between the rows. onClick(item, which) when somebody clicks one. An item with a link shows its tooltip, and its note below that. One
-- with a tip shows that text.
function UI.List(parent, x, y, width, count, height, columns, paint, onClick)
  local list = CreateFrame("Frame", nil, parent)

  list:SetPoint("TOPLEFT", x, y)
  list:SetWidth(width)
  list:SetHeight(count * height)
  list.items, list.first, list.rows = {}, 1, {}
  -- so many rows by itself, and a longer window adds some, see Long.lua
  list.base, list.high = count, height

  local bar = CreateFrame("Slider", nil, list)

  bar:SetPoint("TOPRIGHT", -2, -1)
  bar:SetWidth(8)
  bar:SetHeight(count * height - 2)
  bar:SetOrientation("VERTICAL")
  Skin.Thumb(bar, ART .. "Thumb")
  bar:GetThumbTexture():SetWidth(8)
  bar:GetThumbTexture():SetHeight(28)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(1, 1)
  bar:SetValue(1)

  local function Draw()
    local long = #list.items > count

    for index, row in ipairs(list.rows) do
      local item = index <= count and list.items[list.first + index - 1] or nil

      row.item = item
      UI.Show(row, item)
      UI.Show(row.hair, index < count and list.items[list.first + index] and not list.bare)

      if item then
        row:SetWidth(long and width - 14 or width - 2)

        local picked = list.selected ~= nil and list.selected == item

        -- most rows never need one
        if picked and not row.chosen then
          row.chosen = UI.Picked(row, "BORDER", height)
        end

        if row.chosen then
          UI.Show(row.chosen, picked)
        end

        paint(row, item)
      end
    end

    UI.Show(bar, long)
  end

  local function Row(index)
    local row = CreateFrame("Button", nil, list)

    row:SetPoint("TOPLEFT", 1, -(index - 1) * height)
    row:SetWidth(width - 2)
    row:SetHeight(height)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.text = {}

    row.hair = UI.Under(row)
    UI.Row(row, "HIGHLIGHT", height, "veil")
    row.icon = UI.Icon(row, 3, -(height - 16) / 2, 16)

    for number, column in ipairs(columns) do
      local text = UI.Label(row, column[4] or "GameFontHighlightSmall", column[1], column[5] or -(height - 11) / 2, column[2], column[3])

      -- one line each, what is longer gets cut off
      text:SetHeight(13)
      row.text[number] = text
    end

    row:SetScript("OnClick", function(self, which)
      if self.item and not UI.LinkItem(self.item.link) and onClick then
        onClick(self.item, which)
        TP.Changed()
      end
    end)
    row:SetScript("OnEnter", function(self)
      local item = self.item

      if item and item.link then
        UI.ShowItem(self, item.link, item.note)
      elseif item and item.tip then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(item.tip, 1, 1, 1, 1, 1)
        GameTooltip:Show()
      end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    list.rows[index] = row

    if list.onRow then
      list.onRow(row)
    end
  end

  for index = 1, count do
    Row(index)
  end

  bar:SetScript("OnValueChanged", function(_, value)
    local first = floor(value + 0.5)

    if first ~= list.first then
      list.first = first
      Draw()
    end
  end)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, turn) bar:SetValue(list.first - turn * 3) end)

  -- so many rows more than it has by itself, in a longer window
  function list:More(rows)
    rows = self.base + max(0, rows)

    if rows ~= count then
      for index = #self.rows + 1, rows do
        Row(index)
      end

      count = rows
      self:SetHeight(rows * height)
      bar:SetHeight(rows * height - 2)
      self:Set(self.items)
    end
  end

  -- shows these items. The place in the list stays as long as it is one.
  function list:Set(items, fromStart)
    self.items = items
    self.first = fromStart and 1 or max(1, min(self.first, #items - count + 1))

    local place = self.first

    bar:SetMinMaxValues(1, max(1, #items - count + 1))
    -- the knob is as long as the part that one sees of all
    bar:GetThumbTexture():SetHeight(max(24, min(bar:GetHeight(), floor(bar:GetHeight() * count / max(1, #items)))))
    bar:SetValue(place)
    self.first = place
    Draw()
  end

  function list:Redraw()
    Draw()
  end

  -- scrolls to an item
  function list:Reveal(item)
    for index, one in ipairs(self.items) do
      if one == item and (index < self.first or index >= self.first + count) then
        bar:SetValue(max(1, min(index - floor(count / 2), #self.items - count + 1)))
      end
    end
  end

  return list
end

-- one of several buttons of which only one is on, with a golden line below that one. button:Paint(on). tab: it leads to another place, and has no ground as long as it isn't on
local function Option(parent, onClick, tab)
  local button = CreateFrame("Button", nil, parent)

  button:SetHeight(20)
  button.back = Skin.Soft(button)
  button.back:Bend(20)
  button.label = UI.Label(button, "GameFontHighlightSmall", 2, -5, 10, "CENTER")
  Skin.Fill(Skin.Soft(button, "HIGHLIGHT"), "veil"):Bend(20)

  button.under = Skin.Fill(button:CreateTexture(nil, "OVERLAY"), "gold")
  button.under:SetPoint("BOTTOMLEFT", 8, 0)
  button.under:SetPoint("BOTTOMRIGHT", -8, 0)
  button.under:SetHeight(2)

  button:SetScript("OnClick", function(self)
    onClick(self.value)
    TP.Changed()
  end)

  -- option: { value, text, width }
  function button:Put(option, x, y)
    self.value = option[1]
    self.label:SetWidth(option[3] - 4)
    self.label:SetText(option[2])
    self:SetWidth(option[3])
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", x, y)
  end

  function button:Paint(on)
    Skin.Fill(self.back, "raised", on and 1 or tab and 0 or 0.55)
    Skin.Ink(self.label, on and "ink" or "soft")
    UI.Show(self.under, on)
  end

  return button
end

-- A row of buttons of which one is on. options: { value, text, width }, ... tabs: they lead to different places and look like tabs. Without it they say how something is.
function UI.Choice(parent, x, y, options, get, set, tabs)
  local choice, at = { buttons = {} }, x

  for index, option in ipairs(options) do
    local button = Option(parent, set, tabs)

    button:Put(option, at, y)
    choice.buttons[index] = button
    at = at + option[3] + 4
  end

  function choice:Refresh()
    for _, button in ipairs(self.buttons) do
      button:Paint(get() == button.value)
    end
  end

  return choice
end

-- The same, but the options can change. What doesn't fit into the width goes into the next line.
function UI.Chips(parent, x, y, width, set, tabs)
  local chips = { buttons = {} }

  function chips:Set(options, value)
    local at, low = x, y

    for index = 1, max(#options, #self.buttons) do
      local option, button = options[index], self.buttons[index]

      if option and not button then
        button = Option(parent, set, tabs)
        self.buttons[index] = button
      end

      if option and self.options ~= options then
        if at > x and at + option[3] > x + width then
          at, low = x, low - 24
        end

        button:Put(option, at, low)
        at = at + option[3] + 4
      end

      UI.Show(button, option)

      if option then
        button:Paint(option[1] == value)
      end
    end

    self.options = options
  end

  return chips
end

-- How far something is. The groove is sunk, the part that's done is quiet, and only what's finished is green, with a tick beside it.
local function Strip(parent, x, y, width, high)
  local strip = CreateFrame("Frame", nil, parent)
  local full = CreateFrame("Frame", nil, strip)

  strip:SetPoint("TOPLEFT", x, y)
  strip:SetWidth(width)
  strip:SetHeight(high)
  full:SetPoint("TOPLEFT")
  full:SetHeight(high)

  for _, one in ipairs({ strip, full }) do
    one.back = Skin.Soft(one)

    if rawget(one.back, "Bend") then
      one.back:Bend(high)
    end
  end

  Skin.Fill(strip.back, "sunk")

  function strip:Set(part)
    self.part = max(0, min(1, part or 0))
    full:SetWidth(max(high, ceil(width * self.part)))
    UI.Show(full, self.part > 0)
    Skin.Fill(full.back, self.part >= 1 and "good" or "faint")
  end

  function strip:GetValue()
    return self.part
  end

  strip:Set(0)

  return strip
end

-- in a row: 4 high, without words
function UI.Thin(parent, x, y, width)
  return Strip(parent, x, y, width, 4)
end

-- With its name above it and the number at the right, 24 high: meter:Set(part, words, name)
function UI.Meter(parent, x, y, width)
  local meter = CreateFrame("Frame", nil, parent)

  meter:SetPoint("TOPLEFT", x, y)
  meter:SetWidth(width)
  meter:SetHeight(24)
  meter.name = Skin.Ink(UI.Label(meter, "GameFontHighlightSmall", 0, 0, width / 2), "soft")
  meter.label = UI.Label(meter, "GameFontHighlightSmall", width / 2, 0, width / 2, "RIGHT")
  meter.tick = UI.Art(meter, "Tick", width - 11, -1, 11, 11, "OVERLAY", "good")
  meter.strip = Strip(meter, 0, -17, width, 6)

  function meter:Set(part, words, name)
    local done = (part or 0) >= 1

    self.strip:Set(part)
    self.name:SetText(name or "")
    self.label:SetWidth(width / 2 - (done and 16 or 0))
    self.label:SetText(words or "")
    UI.Show(self.tick, done)
  end

  return meter
end

-- the bar alone, in the middle of a line that's 12 high, with the number beside it as always
function UI.Progress(parent, x, y, width)
  local bar = Strip(parent, x, y - 3, width, 6)

  bar.SetValue = bar.Set

  return bar
end

-- A page or a card with nothing in it: Moophisto, one sentence, and one golden button if there's something to do. empty:Set(words, button, run), empty:Set(nil) hides it.
function UI.Empty(parent, wide, high, picture)
  local empty = CreateFrame("Frame", nil, parent)
  local top = -max(8, floor((high - 142) / 2 - 12))

  empty:SetPoint("TOPLEFT", 0, 0)
  empty:SetWidth(wide)
  empty:SetHeight(high)
  UI.Picture(UI.Icon(empty, wide / 2 - 36, top, 72), picture or "*Icon")
  empty.words = Skin.Ink(UI.Label(empty, "GameFontHighlight", wide / 2 - min(180, wide / 2 - 10), top - 84, min(360, wide - 20), "CENTER"), "soft")
  empty.go = UI.Push(empty, "", wide / 2 - 70, top - 128, 140, function() empty.run() end)
  empty.go:SetHeight(24)
  empty:Hide()

  function empty:Set(words, button, run)
    UI.Show(self, words)
    self.run = run

    if words then
      self.words:SetText(words)
      self.go:SetText(button or "")
      UI.Show(self.go, button)
    end
  end

  return empty
end

-- The button that lets Moophisto lead you somewhere. on: he does, so it ends that now. helps: the click brings you further, only then it's golden. words: when it's more than a way there
function UI.Go(button, on, helps, words)
  UI.Look(button, not on and helps and "main" or "quiet")
  button:SetText(on and "Stop" or words or "Lead me there")

  if on then
    UI.Enable(button, true)
  end
end

-- A list below a button: what else there is to do with something, or one choice of many. One for what lies over the game's world, which is always dark, and one for the rest.
local menus = {}                        -- night or not -> the list
local menu                              -- the one in use
local shield                            -- behind it, so that a click anywhere else closes it
local LINES, LINE, ROUND = 20, 22, 4    -- so many lines at once, how high each of them is, and the room around them

function UI.CloseMenu()
  if menu then
    menu:Hide()
  end
end

local function BuildMenu(night)
  local one = CreateFrame("Frame", night and "TradesmanPanelMenuNight" or "TradesmanPanelMenu", UIParent)

  if night then
    Skin.Night(one)
  end

  one:SetFrameStrata("TOOLTIP")
  one:SetClampedToScreen(true)
  one:EnableMouse(true)
  one:Hide()
  Skin.Fill(Skin.Soft(one, nil, 8), "card")
  Skin.Edge(one, 0.9)
  UI.Escape(one:GetName())
  one.rows, one.first = {}, 1

  for index = 1, LINES do
    local row = CreateFrame("Button", nil, one)

    row:SetPoint("TOPLEFT", ROUND, -ROUND - (index - 1) * LINE)
    row:SetHeight(LINE)
    row.tick = UI.Art(row, "Tick", 6, -6, 10, 10, "OVERLAY", "ink")
    row.words = UI.Label(row, "GameFontHighlightSmall", 22, -5, 100)
    row.words:SetHeight(13)
    UI.Row(row, "HIGHLIGHT", LINE, "veil")
    UI.Tip(row, function() return row.option and row.option.tip and row.option[2] end, function() return row.option and row.option.tip end)
    row:SetScript("OnClick", function(self)
      local option, owner = self.option, one.owner

      if option and not option.off then
        PlaySound("igMainMenuOptionCheckBoxOn")
        one:Hide()
        owner.set(option[1])
        TP.Changed()
      end
    end)
    one.rows[index] = row
  end

  shield = shield or CreateFrame("Button", nil, UIParent)
  shield:SetAllPoints(UIParent)
  shield:SetFrameStrata("FULLSCREEN_DIALOG")
  shield:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  shield:SetScript("OnClick", UI.CloseMenu)
  shield:Hide()
  one:SetScript("OnHide", function()
    GameTooltip:Hide()
    shield:Hide()
  end)
  one:EnableMouseWheel(true)
  one:SetScript("OnMouseWheel", function(self, turn) self:Draw(self.first - turn * 3) end)

  function one:Draw(first)
    self.first = max(1, min(first, #self.list - LINES + 1))

    for index, row in ipairs(self.rows) do
      local option = self.list[self.first + index - 1]

      row.option = option
      UI.Show(row, option)

      if option then
        row.words:SetText(option[2])
        Skin.Ink(row.words, option.off and "faint" or "ink")
        UI.Show(row.tick, self.value ~= nil and option[1] == self.value)
      end
    end
  end

  return one
end

-- list: { { value, words, tip =, off = it can't be used right now, and the tip says why }, ... }. value: what's chosen now, or nil when there's nothing to choose. owner.set(value) gets what's clicked. Once more closes it.
function UI.Menu(owner, list, value, width)
  local night, above = false, owner

  while above and not night do
    night, above = above.night and true or false, above:GetParent()
  end

  if menu and menu:IsShown() then
    local same = menu.owner == owner

    menu:Hide()

    if same then
      return
    end
  end

  menus[night] = menus[night] or BuildMenu(night)
  menu = menus[night]
  menu.owner, menu.list, menu.value = owner, list, value
  menu:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())

  local wide, far = width or 0, value ~= nil and 22 or 10

  for _, option in ipairs(list) do
    menu.rows[1].words:SetWidth(400)
    menu.rows[1].words:SetText(option[2])
    wide = max(wide, ceil(menu.rows[1].words:GetStringWidth()) + 2 * ROUND + far + 12)
  end

  for _, row in ipairs(menu.rows) do
    row:SetWidth(wide - 2 * ROUND)
    row.words:ClearAllPoints()
    row.words:SetPoint("TOPLEFT", far, -5)
    row.words:SetWidth(wide - 2 * ROUND - far - 4)
  end

  menu:SetWidth(wide)
  menu:SetHeight(min(LINES, max(1, #list)) * LINE + 2 * ROUND)
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -3)
  shield:Show()
  menu:Show()

  local at = 1

  for index, option in ipairs(list) do
    at = value ~= nil and option[1] == value and index or at
  end

  menu:Draw(at - 4)
end

-- A button with an arrow that opens such a list. options: the list or a function that returns it. get: what's chosen, then its words stand on the button; without it words do. set(value): what happens
function UI.Drop(parent, x, y, width, options, get, set, words)
  local drop = UI.Quiet(UI.Push(parent, words or "", x, y, width, function(self)
    UI.Menu(self, type(options) == "function" and options() or options, get and get(), get and width or nil)
  end))

  drop.set = set
  drop.arrow = UI.Art(drop, "Down", 0, 0, 9, 9, "OVERLAY", "soft")
  drop.arrow:ClearAllPoints()
  drop.arrow:SetPoint("RIGHT", -8, 0)
  drop:HookScript("OnHide", function() if menu and menu.owner == drop then menu:Hide() end end)

  function drop:Refresh()
    for _, option in ipairs(get and (type(options) == "function" and options() or options) or {}) do
      if option[1] == get() then
        self:SetText(option[2])
      end
    end
  end

  return drop
end

-- A slider with its words above it, and its number at the right: get() and set(number) for what it stands on. slider:Refresh() takes over what has changed elsewhere.
function UI.Slider(parent, x, y, width, words, low, high, step, get, set)
  local slider = CreateFrame("Slider", nil, parent)
  local rail = slider:CreateTexture(nil, "BACKGROUND")

  local function Say(number)
    slider.number:SetText(number .. "%")
  end

  slider:SetOrientation("HORIZONTAL")
  slider:SetPoint("TOPLEFT", x, y - 13)
  slider:SetWidth(width)
  slider:SetHeight(16)
  slider:EnableMouse(true)
  slider:EnableMouseWheel(true)
  slider.name = UI.Label(parent, "GameFontHighlightSmall", x, y, width - 46)
  slider.name:SetHeight(13)
  slider.name:SetText(words)
  slider.number = UI.Label(parent, "GameFontHighlightSmall", x + width - 46, y, 46, "RIGHT")
  slider.number:SetHeight(13)
  Skin.Fill(rail, "high")
  rail:SetPoint("LEFT")
  rail:SetPoint("RIGHT")
  rail:SetHeight(3)
  Skin.Thumb(slider, ART .. "Dot")
  Skin.Fill(slider:GetThumbTexture(), "soft")
  slider:GetThumbTexture():SetWidth(12)
  slider:GetThumbTexture():SetHeight(12)
  slider:SetMinMaxValues(low, high)
  slider:SetValueStep(step)

  local function Set(value)
    -- the game gives numbers in between, too
    value = max(low, min(high, floor(value / step + 0.5) * step))
    Say(value)

    if not slider.quiet and value ~= get() then
      set(value)
      TP.Changed()
    end
  end

  slider:SetScript("OnValueChanged", function(self, value)
    if self.rests and not self.quiet then
      self:Refresh()
    else
      Set(value)
    end
  end)
  slider:SetScript("OnMouseWheel", function(self, way)
    if not self.rests then
      Set(get() + way * step)
      self:Refresh()
    end
  end)

  function slider:Refresh()
    self.quiet = true
    self:SetValue(get())
    self.quiet = nil
    Say(get())
  end

  return slider
end

-- Something else decides this one: it's gray, and only its tooltip works.
function UI.Rest(one, on)
  on = on and true or false

  if (one.rests or false) ~= on then
    one.rests = on
    one:SetAlpha(on and 0.6 or 1)

    if one:GetObjectType() == "CheckButton" then
      UI.Enable(one, not on)
    end
  end
end

-- Escape closes a small window alone. With the game's other list everything would be gone at once, with the auction house behind it.
function UI.Escape(name)
  tinsert(type(UIMenus) == "table" and UIMenus or UISpecialFrames, name)
end

-- The small windows that want an answer. As long as one of them shows, the panel behind it is dark, see Window.lua.
UI.asking = {}

-- What somebody doesn't want to be asked any more, for all of his characters: the key of a question -> "yes" or "no", what he has answered then
function UI.Unasked()
  local db = _G.TradesmanPanelDB

  db.unasked = db.unasked or {}

  return db.unasked
end

-- A question with two buttons
local question

-- title: the words at the top. For a question that comes with changing words up there it's { key, words }, and { false, words } for one that always has to be asked. offer: it comes by itself and not after a click, so
-- a no can be meant for good, too. about: what the question is about, for UI.CloseQuestion. other: what the second button does, when that's more than nothing
-- more: { words, what it does } for a third button in the middle, which goes further than the first one. Then the title has once = true, and "Never ask this again" saves "once" for the first button and "yes" for
-- this one, so a small yes never becomes the big one. always = true: a "once" from before isn't an answer here.
function UI.Ask(title, text, yes, run, no, about, other, more)
  local ask = type(title) == "table" and title or { title, title }
  local known = ask[1] and UI.Unasked()[ask[1]]

  title = ask[2]

  if known == "yes" then
    return (more and more[2] or run)()
  elseif known == "once" then
    if ask.once and not ask.always then
      return run()
    end
  elseif known then
    return other and other()
  end

  if not question then
    question = CreateFrame("Frame", "TradesmanPanelQuestion", UIParent)
    question:SetWidth(420)
    question:SetHeight(160)
    UI.Sizable(question, nil, { bare = true })
    question:SetPoint("CENTER", 0, 60)
    question:SetFrameStrata("FULLSCREEN_DIALOG")
    question:SetToplevel(true)
    UI.Drag(question)

    UI.Ground(question)
    UI.Escape("TradesmanPanelQuestion")
    tinsert(UI.asking, question)
    question.title = UI.Label(question, "GameFontNormal", 20, -18, 380, "CENTER")
    question.text = UI.Label(question, "GameFontHighlightSmall", 20, -42, 380)
    question.never = UI.Tick(question, 20, 0, 340, "Never ask this again", function() end)
    question.never:ClearAllPoints()
    question.never:SetPoint("BOTTOMLEFT", 18, 48)
    question.yes = UI.Push(question, "", 0, 0, 180, function()
      question:Hide()

      if question.never:IsShown() and question.never:GetChecked() then
        UI.Unasked()[question.ask[1]] = question.ask.once and "once" or "yes"
      end

      question.run()
    end)
    question.more = UI.Quiet(UI.Push(question, "", 0, 0, 120, function()
      question:Hide()

      if question.never:IsShown() and question.never:GetChecked() then
        UI.Unasked()[question.ask[1]] = "yes"
      end

      question.further()
    end))
    question.more:ClearAllPoints()
    question.more:SetPoint("BOTTOM", 0, 16)
    question.no = UI.Quiet(UI.Push(question, "", 0, 0, 180, function()
      question:Hide()

      if question.never:IsShown() and question.never:GetChecked() and question.ask.offer then
        UI.Unasked()[question.ask[1]] = "no"
      end

      if question.other then
        question.other()
      end
    end))
    question.yes:ClearAllPoints()
    question.yes:SetPoint("BOTTOMLEFT", 20, 16)
    question.no:ClearAllPoints()
    question.no:SetPoint("BOTTOMRIGHT", -20, 16)
  end

  question.run, question.about, question.other, question.ask = run, about, other, ask
  question.further = more and more[2]
  question.more:SetText(more and more[1] or "")
  UI.Show(question.more, more)
  question.yes:SetWidth(more and 120 or 180)
  question.no:SetWidth(more and 120 or 180)
  question.never:SetChecked(false)
  UI.Show(question.never, ask[1])
  UI.Tip(question.never, "Never ask this again", format(more and "With \"%s\" a click on a line does just that from then on, and no more. With \"%s\" each one that you click gets on the list right away. " or ask.offer and "Your answer counts from then on, whichever button you click. " or "With \"%s\" it's always done from then on, right after your click. ", yes, more and more[1])
    .. "The settings have a button that brings all questions back.")
  question.title:SetText(title)
  question.text:SetText(text)
  question.yes:SetText(yes)
  question.no:SetText(no or "Not now")
  question:SetHeight(ceil(question.text:GetHeight()) + (ask[1] and 128 or 104))
  question:Show()
  question:Raise()                      -- it can be about another window that's just as far in front
end

-- about: only the question about that, because nobody needs an answer to it any more
function UI.CloseQuestion(about)
  if question and (about == nil or question.about == about) then
    question:Hide()
  end
end

-- "3 min", "40 s"
function UI.Time(seconds)
  if seconds < 55 then
    return format("%d s", max(1, floor(seconds + 0.5)))
  end

  return format("%d min", max(1, floor(seconds / 60 + 0.5)))
end
