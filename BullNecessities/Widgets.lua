-- The building blocks of the window and the pointer. Everything is flat and quiet: dark plum, copper lines, and gold only for the one thing
-- that comes next.

local _, BN = ...
local CreateFrame = MooSize.Frame

local abs, ceil, floor, max, min, sqrt = math.abs, math.ceil, math.floor, math.max, math.min, math.sqrt
local find, gsub = string.find, string.gsub

local UI = {}

BN.UI = UI

UI.GOLD, UI.GREY, UI.GREEN, UI.EMBER, UI.WHITE, UI.RED = "|cffffd166", "|cffa99fae", "|cff7fd894", "|cffff8b57", "|cfff3ecdf", "|cffff5b50"

local TWICE = 0.35                      -- seconds between the two clicks of a double-click
local LARGE = 20                        -- a gold button has larger words when it's at least this high
local RADIUS = 6                        -- of the corners of a box. Those of a button are a quarter of its height.
local Skin = MooSkin
-- of a button: its back, how much of that, its words, and its edge. The names are those of Skin.lua.
local LOOKS = {
  main = { "gold", 1, "ongold" },
  plain = { "raised", 1, "ink" },
  quiet = { "raised", 0.55, "ink" },
  on = { "raised", 1, "ink" },            -- and a thin golden line below its words
  off = { "raised", 0, "faint" },           -- no ground at all: so one sees it without comparing
  tab = { "card", 0, "soft" },
  tabherd = { "raised", 0.55, "goldink" },        -- the tab of The Herd, which stands out
  tabon = { "raised", 1, "ink" },
  danger = { "bad", 0.2, "bad" },
}

function UI.Show(frame, on)
  if on then
    frame:Show()
  else
    frame:Hide()
  end
end

-- the middle of a window, or where that would be if it weren't folded up
function UI.Middle(frame)
  local x, y = frame:GetCenter()
  -- a longer window hangs down from where it is at its normal length
  local more = (frame.extra or 0) / 2

  if x and frame.folded then
    return frame:GetRight() - frame.full[1] / 2, frame:GetTop() - frame.full[2] / 2 + more
  end

  return x, y and y + more
end

-- Remembers where it is: its middle, in the units of the screen, because its own ones change with its size
function UI.Keep(frame, name)
  local x, y = UI.Middle(frame)
  local k = MooSize.K(frame)

  if x then
    BN.SetPlace(name, { BN.Round(x * k), BN.Round(y * k) })
  end
end

-- Makes a window that can be dragged anywhere with the mouse. name: then it comes back to its place, even after a logout. after(frame): what else is
-- done when it's let go.
function UI.Drag(frame, name, after)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    self.moving = true
    self:StartMoving()
  end)
  frame:SetScript("OnDragStop", function(self)
    self.moving = nil
    self:StopMovingOrSizing()

    if name then
      UI.Keep(self, name)
    end

    if after then
      after(self)
    end
  end)
end

-- Is it at your mouse right now? The button counts, too, in case that the game never said that you've let go.
function UI.Moving(frame)
  return frame.moving and IsMouseButtonDown("LeftButton") and true or false
end

-- A button swallows the drag, and on a small window there's hardly anything else to take it by. With this one you can hold the whole window by that
-- button, too, and a click still does what it did. frame: the window, with its own OnDragStart and OnDragStop.
function UI.Hold(button, frame)
  if button.holds then
    return
  end

  button.holds = frame
  button:RegisterForDrag("LeftButton")

  local function LetGo()
    if frame.gripped == button then
      frame.gripped = nil
      frame:GetScript("OnDragStop")(frame)
    end
  end

  button:SetScript("OnDragStart", function(self)
    GameTooltip:Hide()
    frame.gripped = self
    frame:GetScript("OnDragStart")(frame, "LeftButton")
  end)
  button:SetScript("OnDragStop", LetGo)
  -- gone while you hold it: the window doesn't stay at the mouse
  button:HookScript("OnHide", LetGo)

  -- one that's switched off has to feel the mouse, too. Its click does nothing, see UI.Button.
  if button.usable == false then
    button:Enable()
  end
end

-- puts it where you've left it, or else so far from the middle of the screen. It has its size already.
function UI.Place(frame, name, x, y)
  local at, k = BN.Place(name), MooSize.K(frame)
  local more = (frame.extra or 0) / 2

  frame:ClearAllPoints()

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local left, low = MooSize.Inside(at[1], at[2])

    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", left / k, low / k - more)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", (x or 0) / k, (y or 0) / k - more)
  end
end

-- Gives a window the size that you've given it, or the one from the settings, and a corner to change that. Before UI.Place. name: the one of its place. parent: what the corner is on, when that isn't its body.
-- base: how big 100% is. after(window): what else has to know. older: where an older version has kept its size.
function UI.Sizable(window, name, parent, base, after, older)
  local key = "big_" .. name

  MooSize.Window(window, { base = base, speak = BN.Tongue, all = function() return BN.opt.winsize end, get = function()
    return BN.Place(key) or older and older()
  end, set = function(percent)
    BN.SetPlace(key, percent)
  end, full = function(self)
    if self.folded then
      return self.full[1], self.full[2]
    end

    return self:GetWidth(), self:GetHeight()
  end, after = function(self, done)
    if done and self:GetLeft() then
      UI.Keep(self, name)
    end

    if after then
      after(self)
    end

    BN.Changed()
  end })

  if parent ~= false then
    parent = parent or window.body or window
    MooSize.Corner(window, parent, UI.Grip(parent, 13))
  end
end

-- both are in Skin.lua, because Moophisto's other addons have them, too
UI.Edge, UI.Soft = Skin.Edge, Skin.Soft

function UI.Fill(frame, red, green, blue, alpha, layer)
  -- The back of a window is solid. With only a few percent less the bright words of a window behind it shine through.
  local solid = not layer and (alpha or 1) >= 0.9 and 1 or alpha

  -- and it has round corners
  if not layer and red == 0.085 and green == 0.065 then
    local back = UI.Soft(frame, nil, RADIUS + 2)

    Skin.Fill(back, "ground", solid)

    return back
  end

  local fill = frame:CreateTexture(nil, layer or "BACKGROUND")

  fill:SetTexture(red, green, blue, solid)
  fill:SetAllPoints()

  return fill
end

-- What lies behind a row that's picked, or that the mouse is on: a soft one with some room around it. high: of the row. piece:Bend(high) after that has changed.
function UI.Row(row, layer, high, name, alpha)
  -- three pieces are enough for a low one. A high one would get too round by that.
  local piece = UI.Soft(row, layer, high > 32 and RADIUS or nil, 0, 2, 1)
  local bend = rawget(piece, "Bend")

  if bend then
    function piece:Bend(tall)
      bend(self, min(tall, 32) - 2)
    end

    piece:Bend(high)
  end

  return Skin.Fill(piece, name, alpha)
end

-- the same for the one that's picked, see Skin.Picked. tile: it's higher than a row, so its golden line is below
function UI.Picked(row, layer, high, tile)
  return Skin.Picked(UI.Row(row, layer, high, "veil"), row, tile)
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

-- a card on a window. edge: how strong the line around it is. Only a strong one is drawn, the others stand out by their ground.
function UI.Box(parent, x, y, width, height, shade, edge)
  local box = CreateFrame("Frame", nil, parent)

  box:SetPoint("TOPLEFT", x, y)
  box:SetWidth(width)
  box:SetHeight(height)
  box.box = true                        -- in a longer window it can grow along, see Long.lua
  box.back = UI.Soft(box, nil, min(RADIUS, floor(min(width, height) / 3)))
  Skin.Fill(box.back, "card", 1)

  if edge ~= 0 then
    box.edge = UI.Edge(box, edge or 0.22)
  end

  return box
end

function UI.Label(parent, font, x, y, width, justify)
  local text = BN.Reads(MooSize.Text(parent, font))

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")
  text.base = MooSize.Font(font)

  return text
end

-- a label that never has more than one line
function UI.Line(parent, font, x, y, width, justify)
  local text = UI.Label(parent, font, x, y, width, justify)

  -- A heading is large and bright, not golden: gold is for the one thing that comes next.
  if font == "GameFontNormalLarge" or font == "GameFontNormal" or font == "GameFontNormalSmall" then
    text:SetTextColor(1, 1, 1)
  end

  text.one = true
  text:SetHeight(font == "GameFontNormalLarge" and 19 or (font == "GameFontNormal" or font == "GameFontHighlight") and 15 or 13)

  return text
end

-- title, text: words, or functions that return them. Without a title there's no tooltip.
function UI.Tip(frame, title, text)
  if frame.SetMotionScriptsWhileDisabled then
    frame:SetMotionScriptsWhileDisabled(true)
  end

  -- also for the button that lies on top of it, see UI.Cover
  function frame.tipped(self)
    local words = type(title) == "function" and title(self) or type(title) ~= "function" and title or nil

    if not words then
      return
    end

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(BN.Tongue(words), 1, 0.82, 0.4, 1, 1)

    local more = type(text) == "function" and text(self) or type(text) == "string" and text

    if more then
      GameTooltip:AddLine(BN.Tongue(more), 1, 1, 1, 1)
    end

    GameTooltip:Show()
  end

  frame:SetScript("OnEnter", frame.tipped)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Bend(button, high)
  if rawget(button.back, "Bend") then
    button.back:Bend(high)
    button.lit:Bend(high)
  end
end

-- buttons whose only word is one of these show it as a sign, and -1 turns it around
local SIGNS = { x = { "Cross" }, X = { "Cross" }, ["+"] = { "Plus" }, ["-"] = { "Minus" }, ["<"] = { "Chevron", -1 }, [">"] = { "Chevron" } }
-- A tooltip closes when the game says that the mouse has left. When a bar folds up, goes away or moves from under the mouse, that may never come, and the tooltip of the pointer stayed on the screen (Moophisto,
-- January 2, 2027). So every tooltip at something of ours is looked after while it's open, whoever has opened it. One that opens without the mouse there is left alone.
local tipOf                             -- what the open tooltip belongs to
local minder, minded = CreateFrame("Frame"), 0
local MINDS = 0.1

local function Ours(frame)
  while frame and frame ~= UIParent do
    local name = frame.GetName and frame:GetName()

    if frame.tipped or type(name) == "string" and (find(name, "^BullNecessities") or find(name, "^Moo%u") or find(name, "^Moophisto")) then
      return true
    end

    frame = frame.GetParent and frame:GetParent()
  end

  return false
end

-- some take the mouse further out than they look, like the pointer where Moophisto stands
local function Within(frame)
  local left, right, top, bottom = frame:GetHitRectInsets()

  return MouseIsOver(frame, -min(0, top or 0), min(0, bottom or 0), min(0, left or 0), -min(0, right or 0))
end

local function Mind()
  if not GameTooltip:IsShown() or GameTooltip:GetOwner() ~= tipOf then
    tipOf = nil                         -- it's closed, or somebody else has it by now
  elseif not tipOf:IsVisible() or not Within(tipOf) then
    tipOf = nil
    GameTooltip:Hide()
  end
end

minder:Hide()
minder:SetScript("OnUpdate", function(self, elapsed)
  minded = minded + elapsed

  if minded >= MINDS then
    minded = 0
    BN.Safe(Mind)
    UI.Show(self, tipOf)
  end
end)

hooksecurefunc(GameTooltip, "SetOwner", function(_, owner)
  BN.Safe(function()
    tipOf = owner and owner ~= UIParent and Ours(owner) and Within(owner) and owner or nil
    minded = 0
    UI.Show(minder, tipOf)
  end)
end)

-- A button. look: "main" is gold and there's one of it at most on a page, "plain", "quiet", or "on" for something that's switched on.
-- button:Look(look), button:Words(text), button:Usable(on)
function UI.Button(parent, text, x, y, width, onClick, look, height)
  local button = CreateFrame("Button", nil, parent)

  button:SetPoint("TOPLEFT", x, y)
  button:SetWidth(width)
  button:SetHeight(height or 22)

  -- a whole tile as a button has the corners of a card
  local round = (height or 22) > 40 and RADIUS + 2 or nil

  button.back = UI.Soft(button, nil, round)
  button.edge = {}
  button.label = UI.Line(button, "GameFontHighlightSmall", 4, 0, width - 8, "CENTER")

  button.lit = Skin.Fill(UI.Soft(button, "HIGHLIGHT", round), "veil")

  -- the words in the middle of its height
  local function Seat(self)
    self.label:ClearAllPoints()
    self.label:SetPoint("TOPLEFT", 4, -(self:GetHeight() - (self.large and 13 or 11)) / 2)
  end

  local function Paint(self)
    local one = LOOKS[self.usable == false and "off" or self.look]
    local large = self.look == "main" and self:GetHeight() >= LARGE

    -- Words on gold are dark, and thin dark letters are harder to read. So they're a size larger there.
    if self.large ~= large then
      self.large = large
      self.label.full, self.label.base = nil, MooSize.Font(large and "GameFontHighlight" or "GameFontHighlightSmall")
      self.label:SetFontObject(self.label.base)
      self.label:SetJustifyH("CENTER")
      self.label:SetHeight(large and 14 or 12)
      Seat(self)
      self.label:SetText(self.label.says or "")
    end

    Skin.Fill(self.back, one[1], one[2])
    Skin.Ink(self.label, one[3])

    -- what's picked has the same golden line as a tab
    local on = self.look == "on" and self.usable ~= false

    if on and not self.under then
      self.under = Skin.Fill(self:CreateTexture(nil, "OVERLAY"), "gold")
      self.under:SetPoint("BOTTOMLEFT", 8, 0)
      self.under:SetPoint("BOTTOMRIGHT", -8, 0)
      self.under:SetWidth(1)
      self.under:SetHeight(2)
    end

    if self.under then
      UI.Show(self.under, on)
    end

    -- the game puts a black shadow behind all words, and right behind dark ones that only smears them
    self.label:SetShadowColor(0, 0, 0, 0)

    if self.symbol then
      Skin.Ink(self.label, one[3])
      Skin.Fill(self.symbol, one[3])
    end

    Bend(self, self:GetHeight())
  end

  function button:Look(name)
    if self.look ~= name then
      self.look = name
      Paint(self)
    end

    return self
  end

  -- Words on gold are dark, and so are the g, s and c in them: nobody could read a golden one there.
  function button:Words(words)
    if words and self.look == "main" then
      words = gsub(words, "|c%x%x%x%x%x%x%x%x(%a)|r", "%1")
    end

    local sign = SIGNS[words or ""]

    if sign and not self.symbol then
      self.symbol = self:CreateTexture(nil, "OVERLAY")
      self.symbol.picture = true
      self.symbol:SetPoint("CENTER")
    end

    if self.symbol then
      UI.Show(self.symbol, sign)
      UI.Show(self.label, not sign)
    end

    if sign then
      local size = max(8, min(12, floor(self:GetHeight() * 0.55)))

      self.symbol:SetTexture(BN.ART .. sign[1])
      self.symbol:SetTexCoord(sign[2] and 1 or 0, sign[2] and 0 or 1, 0, 1)
      self.symbol:SetWidth(size)
      self.symbol:SetHeight(size)
      Paint(self)
    end

    self.label:SetText(words)
  end

  function button:Wide(wide, high)
    self:SetWidth(wide)
    self:SetHeight(high)
    self.label:SetWidth(wide - 8)
    Seat(self)

    Bend(self, high)
  end

  function button:Usable(on)
    on = on and true or false

    if self.usable ~= on then
      self.usable = on

      if on or self.holds then
        self:Enable()
      else
        self:Disable()
      end

      Paint(self)
    end
  end

  button:SetScript("OnClick", function(self, which)
    -- only there to hold its window by, see UI.Hold
    if self.usable == false then
      return
    end

    PlaySound("igMainMenuOptionCheckBoxOn")
    -- for a report, in case that something breaks: only the words that it was made with, there's never a name in those
    BN.Step("click", text)
    onClick(self, which)
    BN.Changed()
  end)
  button:Look(look or "plain")
  button:Words(text)

  return button
end

function UI.Icon(parent, x, y, size, layer)
  local icon = parent:CreateTexture(nil, layer or "ARTWORK")

  icon:SetPoint("TOPLEFT", x, y)
  icon:SetWidth(size)
  icon:SetHeight(size)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

  return icon
end

-- Something waits for you: this piece gets brighter and darker until somebody switches that off again. There's one clock for all of them, and it rests when there's nothing to do.
local beats = {}
local clock = CreateFrame("Frame")

clock:Hide()
clock:SetScript("OnUpdate", function(self)
  local wave = 0.5 + 0.5 * math.sin(GetTime() * 5.5)

  for piece, how in pairs(beats) do
    piece:SetAlpha(how[1] + (how[2] - how[1]) * wave)
  end

  if not next(beats) then
    self:Hide()
  end
end)

-- how bright it's at least and at most. Off: it has the brightness calm.
function UI.Pulse(piece, on, least, most, calm)
  if on then
    beats[piece] = beats[piece] or { least or 0.25, most or 1 }
    clock:Show()
  elseif beats[piece] then
    beats[piece] = nil
    piece:SetAlpha(calm or 1)
  end
end

-- one of this addon's own pictures
function UI.Art(parent, name, x, y, width, height, layer)
  local art = parent:CreateTexture(nil, layer or "ARTWORK")

  art.picture = true
  art:SetTexture(BN.ART .. name)
  art:SetPoint("TOPLEFT", x, y)
  art:SetWidth(width)
  art:SetHeight(height or width)

  return art
end

-- Another one of the small pictures of Moophisto: 1 to 8 are in Moos.tga, four in a row, 9 to 16 in Moos2.tga, 17 to 24 in Moos3.tga, and from 25 on in Moos4.tga. top, low: only a part of its height, from 0 to 1
function UI.MooAt(art, place, top, low)
  local sheet = floor((place - 1) / 8) + 1
  local columns, rows = 4, 2
  local column, row = (place - 1) % columns, floor((place - 1) / columns) % rows

  if art.sheet ~= sheet then
    art.sheet = sheet
    art:SetTexture(BN.ART .. ({ "Moos", "Moos2", "Moos3", "Moos4" })[sheet])
  end

  art:SetTexCoord(column / columns, (column + 1) / columns, (row + (top or 0)) / rows, (row + (low or 1)) / rows)
end

-- one of them, so and so big
function UI.Moo(parent, place, x, y, size, layer)
  local art = parent:CreateTexture(nil, layer or "ARTWORK")

  art:SetPoint("TOPLEFT", x, y)
  art:SetWidth(size)
  art:SetHeight(size)
  UI.MooAt(art, place)

  return art
end

-- a box for a tick with its words next to it. tick:Set(on)
function UI.Tick(parent, text, x, y, width, onClick)
  local tick = CreateFrame("Button", nil, parent)

  tick:SetPoint("TOPLEFT", x, y)
  tick:SetWidth(width)
  tick:SetHeight(18)

  local function Piece(name, size, layer, tone)
    local piece = UI.Art(tick, name, 0, 0, size, size, layer)

    piece:ClearAllPoints()
    piece:SetPoint("CENTER", tick, "LEFT", 7, 0)

    return Skin.Fill(piece, tone)
  end

  -- an empty one is a clear line around a dark ground, so that one sees in both looks where to click
  tick.back = Piece("Soft", 12, "BACKGROUND", "sunk")
  tick.box = Piece("Box", 14, "BORDER", "faint")
  tick.mark = Piece("Tick", 11, "OVERLAY", "ink")
  Piece("Soft", 14, "HIGHLIGHT", "veil")
  tick.label = UI.Line(tick, "GameFontHighlightSmall", 21, -4, width - 21)
  tick.label:SetText(text)

  function tick:Set(on)
    self.on = on and true or false
    UI.Show(self.mark, self.on)
  end

  -- one that does nothing right now is gray
  function tick:Usable(on)
    on = on and true or false

    if self.usable ~= on then
      self.usable = on
      self:EnableMouse(on)
      self:SetAlpha(on and 1 or 0.6)
    end
  end

  tick:SetScript("OnClick", function(self)
    self:Set(not self.on)
    PlaySound("igMainMenuOptionCheckBoxOn")
    onClick(self.on)
    BN.Changed()
  end)

  return tick
end

-- a line to write in. hint: what stands there as long as it's empty. onChange(text) while somebody types.
function UI.Input(parent, x, y, width, letters, hint, onChange, onEnter)
  local box = CreateFrame("EditBox", nil, parent)

  box:SetPoint("TOPLEFT", x, y)
  box:SetWidth(width)
  box:SetHeight(20)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetFontObject(MooSize.Font("ChatFontSmall"))
  box:SetTextInsets(6, 6, 0, 0)
  Skin.Fill(UI.Soft(box, nil, 5), "sunk")
  box.edge = UI.Edge(box, 0.45)
  -- golden around it while somebody writes there
  box:SetScript("OnEditFocusGained", function(self)
    for _, line in ipairs(self.edge) do
      Skin.Fill(line, "gold", 0.8)
    end
  end)
  box:SetScript("OnEditFocusLost", function(self)
    for _, line in ipairs(self.edge) do
      Skin.Fill(line, "line")
    end
  end)
  box.hint = UI.Line(box, "GameFontDisableSmall", 7, -5, width - 12)
  box.hint:SetText(hint or "")
  box:SetScript("OnTextChanged", function(self)
    local text = self:GetText()

    UI.Show(self.hint, text == "")

    if text ~= self.own then
      self.own = text

      if onChange then
        onChange(text)
        BN.Changed()
      end
    end
  end)
  box:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()

    if onEnter then
      onEnter(self:GetText())
      BN.Changed()
    end
  end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

  -- a text that nobody has typed
  function box:Write(text)
    self.own = text
    self:SetText(text)
    UI.Show(self.hint, text == "")
  end

  return box
end

-- A box for a long code: click into it and copy it, or paste one. It only shows its first lines.
function UI.Code(parent, x, y, width, height, letters, onType)
  local back = UI.Box(parent, x, y, width, height, 0.9, 0.5)

  Skin.Fill(back.back, "sunk")

  local view = CreateFrame("ScrollFrame", nil, back)
  local note = CreateFrame("EditBox", nil, view)

  view:SetPoint("TOPLEFT", 6, -5)
  view:SetWidth(width - 12)
  view:SetHeight(height - 10)
  view:SetScrollChild(note)
  note:SetPoint("TOPLEFT")
  note:SetWidth(width - 12)
  note:SetHeight(height - 10)
  note:SetMultiLine(true)
  note:SetAutoFocus(false)
  note:SetMaxLetters(letters)
  note:SetFontObject(MooSize.Font("ChatFontSmall"))
  note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  note:SetScript("OnTextChanged", function(self)
    if self:GetText() ~= self.own then
      self.own = self:GetText()

      if onType then
        onType(self.own)
        BN.Changed()
      end
    end
  end)
  back:EnableMouse(true)
  back:SetScript("OnMouseDown", function() note:SetFocus() end)

  function note:Write(text)
    self:SetText(text)
    self.own = self:GetText()
  end

  return note, back
end

-- How far something is: its name, the number at the right, and a thin line that fills up. It's quiet until it's full, then it's green and has a tick.
-- meter:Set(part, words, name)
function UI.Meter(parent, x, y, width)
  local meter = CreateFrame("Frame", nil, parent)

  meter:SetPoint("TOPLEFT", x, y)
  meter:SetWidth(width)
  meter:SetHeight(24)
  meter.name = Skin.Ink(UI.Line(meter, "GameFontHighlightSmall", 0, 0, width / 2), "soft")
  meter.label = UI.Line(meter, "GameFontHighlightSmall", width / 2, 0, width / 2, "RIGHT")
  meter.tick = Skin.Fill(UI.Art(meter, "Tick", width - 11, -1, 11, 11, "OVERLAY"), "good")

  local strip = UI.Thin(meter, 0, -18, width, 6)

  meter.empty, meter.full = strip, strip.full

  function meter:Set(part, words, name)
    local done = strip:Set(part)
    local room = done and 16 or 0

    UI.Show(self.tick, done)
    self.name:SetText(name or "")
    self.label:SetWidth(name and width / 2 - room or width - room)
    self.label:ClearAllPoints()
    self.label:SetPoint("TOPLEFT", name and width / 2 or 0, 0)
    self.label:SetJustifyH(name and "RIGHT" or "LEFT")
    self.label:SetText(words or "")
  end

  return meter
end

-- The same line alone, for a row: thin:Set(part) says whether it's full. Then it's green, and the row shows a tick or a word beside it, because not everybody sees green. high: 4 by itself.
function UI.Thin(parent, x, y, width, high)
  high = high or 4

  local thin = CreateFrame("Frame", nil, parent)
  local full = CreateFrame("Frame", nil, thin)

  thin:SetPoint("TOPLEFT", x, y)
  thin:SetWidth(width)
  thin:SetHeight(high)
  full:SetPoint("TOPLEFT")
  full:SetHeight(high)
  thin.full = full

  for _, one in ipairs({ thin, full }) do
    one.back = UI.Soft(one)

    if rawget(one.back, "Bend") then
      one.back:Bend(high)
    end
  end

  Skin.Fill(thin.back, "sunk")

  function thin:Set(part)
    part = max(0, min(1, part or 0))
    full:SetWidth(max(high, ceil(self:GetWidth() * part)))
    UI.Show(full, part > 0)
    Skin.Fill(full.back, part >= 1 and "good" or "faint")

    return part >= 1
  end

  return thin
end

-- A card or a page with nothing in it: the page's Moophisto, one sentence, and one golden button if there's something to do. parent is at least 200 high, a smaller one gets a soft line.
-- wide, high: of the room from its upper left corner, and empty:SetPoint puts that elsewhere. moo: the number of his picture, see UI.MooAt. empty:Set(words, button, run), and empty:Set(nil) hides it.
function UI.Empty(parent, wide, high, moo)
  local MOO, GAP, PUSH = 72, 12, 24
  local empty = CreateFrame("Frame", nil, parent)

  empty:SetPoint("TOPLEFT")
  empty:SetWidth(wide)
  empty:SetHeight(high)
  empty.moo = UI.Moo(empty, moo or 1, 0, 0, MOO)
  empty.words = Skin.Ink(UI.Label(empty, "GameFontHighlight", 0, 0, min(360, wide - 24), "CENTER"), "soft")
  empty.words.airy = true               -- larger words may take another line
  empty.go = UI.Button(empty, "", 0, 0, 140, function() empty.run() end, "main", PUSH)
  empty:Hide()

  function empty:Set(words, button, run)
    UI.Show(self, words)

    if not words then
      return
    end

    self.run = run
    self.words:SetText(words)
    UI.Show(self.go, button and run)

    local tall = max(14, ceil(self.words:GetHeight() or 0))

    if button and run then
      self.go:Words(button)
      self.go.label:SetWidth(400)
      self.go:Wide(max(140, min(self:GetWidth() - 24, ceil(self.go.label:GetStringWidth()) + 32)), PUSH)
    end

    -- all of it together stands a little above the middle
    local all = MOO + GAP + tall + (button and run and GAP + PUSH or 0)
    local top = all / 2 + min(20, max(0, (self:GetHeight() - all) / 8))

    self.moo:ClearAllPoints()
    self.moo:SetPoint("TOP", self, "CENTER", 0, top)
    self.words:ClearAllPoints()
    self.words:SetPoint("TOP", self, "CENTER", 0, top - MOO - GAP)
    self.go:ClearAllPoints()
    self.go:SetPoint("TOP", self, "CENTER", 0, top - MOO - 2 * GAP - tall)
  end

  return empty
end

-- The button that lets Moophisto lead. on: he does already, so it stops him. helps: a click brings you further now, and only then it's gold. words: "Lead me there" if there are none.
function UI.Go(button, on, helps, words)
  if on then
    button:Look("quiet")
    button:Words("Stop")
    button:Usable(true)
  else
    button:Look(helps and "main" or "plain")
    button:Words(words or "Lead me there")
  end

  return button
end

-- A bar that fills up: bar:Set(part, text). Without a color it's a quiet one.
function UI.Bar(parent, x, y, width, height, red, green, blue)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetPoint("TOPLEFT", x, y)
  bar:SetWidth(width)
  bar:SetHeight(height)

  -- with room for words it has round corners like a button
  if height >= 8 then
    bar.back = Skin.Fill(UI.Soft(bar, nil, min(4, floor(height / 3))), "sunk")
  else
    bar.back = UI.Fill(bar, 0.03, 0.02, 0.05, 0.85)
  end

  bar.full = bar:CreateTexture(nil, "ARTWORK")

  if red then
    bar.full:SetTexture(red, green, blue, 1)
  else
    Skin.Fill(bar.full, "faint")
  end

  bar.full:SetPoint("TOPLEFT")
  bar.full:SetPoint("BOTTOMLEFT")
  bar.full:SetWidth(1)

  if height >= 12 then
    bar.label = UI.Line(bar, "GameFontHighlightSmall", 6, -(height - 11) / 2, width - 12, "CENTER")
  end

  function bar:Set(part, text)
    part = max(0, min(1, part or 0))
    self.full:SetWidth(max(1, floor(self:GetWidth() * part + 0.5)))
    UI.Show(self.full, part > 0)

    if self.label then
      self.label:SetText(text or "")
    end
  end

  function bar:Color(one, two, three)
    self.full:SetTexture(one, two, three, 1)
  end

  return bar
end

-- A tally as dots: full ones are done. More than ten are written as numbers.
function UI.Dots(parent, x, y, size)
  local dots = CreateFrame("Frame", nil, parent)

  dots:SetPoint("TOPLEFT", x, y)
  dots:SetWidth(80)
  dots:SetHeight(size)
  dots.list = {}

  for index = 1, 10 do
    local dot = UI.Art(dots, "Dot", (index - 1) * (size + 1), 0, size, size, "OVERLAY")

    dots.list[index] = dot
  end

  function dots:Set(done, all, now)
    for index, dot in ipairs(self.list) do
      -- the one that you're at is a ring, so that it doesn't only differ in its color
      dot:SetTexture(BN.ART .. (index == done + 1 and now and "Ring" or "Dot"))
      UI.Show(dot, index <= all and all <= 10)

      if index <= done then
        dot:SetVertexColor(0.5, 0.85, 0.58)
      elseif index == done + 1 and now then
        dot:SetVertexColor(1, 0.8, 0.36)
      else
        dot:SetVertexColor(0.36, 0.3, 0.42)
      end
    end
  end

  return dots
end

-- shows an item's or a spell's tooltip next to a frame. count: so many of it are yours
function UI.SpellTip(owner, id, note, count)
  if id then
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("spell:" .. id)
    BN.TipNumbers(GameTooltip)

    local all = (count or 0) > 1 and BN.Together(id, count)

    if all then
      GameTooltip:AddLine(BN.Speak("All %d of yours together: %s", count, all), 0.49, 0.94, 0.54, 1)
    end

    if note then
      GameTooltip:AddLine(BN.Tongue(note), 1, 0.7, 0.28, 1)
    end

    GameTooltip:Show()
  end
end

-- the tooltip of an item. link: a whole one, a part of one, or only the number of the item
function UI.ItemTip(tooltip, link)
  tooltip:SetHyperlink(string.match(link, "item:[%-%d:]+") or "item:" .. link)
end

-- What the mouse does on a row of a list, or on a tile of a grid. What it shows is in row.item: a click hands that on, and with the mouse on it there's a tooltip for item.spell,
-- item.hover(tooltip) or item.tip.
function UI.Mouse(row, onClick)
  row:SetScript("OnClick", function(self, which)
    local item, list = self.item, self:GetParent()

    -- the end of a drag isn't a click
    if list and list.let and GetTime() - list.let < 0.1 then
      return
    end

    if item and item.echoid and BN.LinkEcho(item.echoid, item.quality) then
      return
    end

    if item and onClick and not (item.link and IsModifiedClick() and HandleModifiedItemClick(item.link)) then
      onClick(item, which, self)
      BN.Changed()
    end
  end)
  row:SetScript("OnEnter", function(self)
    local item = self.item

    -- the spells of a boss have a whole table there, and a tooltip of their own in item.hover
    if item and item.spell and type(item.spell) ~= "table" then
      UI.SpellTip(self, item.spell, item.tip, item.yours)
    elseif item and item.hover then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      item.hover(GameTooltip)

      if item.tip then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(BN.Tongue(item.tip), 1, 0.82, 0.5, 1)
      end

      GameTooltip:Show()
    elseif item and item.tip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(BN.Tongue(item.tipTitle or item.tip), 1, 0.82, 0.4, 1, 1)

      if item.tipTitle then
        GameTooltip:AddLine(BN.Tongue(item.tip), 1, 1, 1, 1)
      end

      GameTooltip:Show()
    end
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- the knob of a bar that scrolls is as long as the part that one sees of all
function UI.Knob(bar, shown, all)
  local high = bar:GetHeight()

  bar:GetThumbTexture():SetHeight(max(24, min(high, floor(high * shown / max(1, all)))))
end

-- A part of a page with more in it than there's room for: the wheel and a bar at its right move it. What's in it belongs on pane.sheet.
-- pane:Tall(high): so high is what's in it, and the bar only comes when that's more than the room. pane:Reveal(y, high): moves it as far as it takes to see that.
function UI.Pane(parent, x, y, width, height)
  local pane = CreateFrame("ScrollFrame", nil, parent)
  local hold = CreateFrame("Frame", nil, pane)
  local sheet = CreateFrame("Frame", nil, hold)
  local bar = CreateFrame("Slider", nil, parent)
  local most = 0

  pane:SetPoint("TOPLEFT", x, y)
  pane:SetWidth(width)
  pane:SetHeight(height)
  hold:SetWidth(width)
  hold:SetHeight(height)
  pane:SetScrollChild(hold)
  sheet:SetPoint("TOPLEFT")
  sheet:SetWidth(width)
  sheet:SetHeight(height)
  bar:SetPoint("TOPLEFT", pane, "TOPRIGHT", 3, 0)
  bar:SetWidth(8)
  bar:SetHeight(height)
  bar:SetOrientation("VERTICAL")
  MooSkin.Thumb(bar, BN.ART .. "Thumb")
  bar:GetThumbTexture():SetWidth(8)
  bar:GetThumbTexture():SetHeight(28)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(0, 0)
  bar:SetValue(0)
  bar:Hide()
  bar:SetScript("OnValueChanged", function(_, value)
    sheet:SetPoint("TOPLEFT", 0, BN.Clamp(floor(value + 0.5), 0, most))
  end)
  pane:EnableMouseWheel(true)
  pane:SetScript("OnMouseWheel", function(_, turn) bar:SetValue(BN.Clamp(bar:GetValue() - turn * 40, 0, most)) end)
  pane.sheet, pane.bar = sheet, bar

  function pane:Tall(high)
    most = math.max(0, math.ceil(high - height))
    sheet:SetHeight(math.max(height, high))
    bar:SetMinMaxValues(0, most)
    UI.Knob(bar, height, math.max(height, high))
    UI.Show(bar, most > 0)
  end

  function pane:Reveal(at, high)
    local now = bar:GetValue()

    bar:SetValue(BN.Clamp(-at < now and -at - 4 or -at + high > now + height and -at + high + 4 - height or now, 0, most))
  end

  return pane
end

-- A list. build(row): makes the parts of a row once. paint(row, item): fills them. onClick(item, which, row). A row shows item.tip, or the spell
-- item.spell, when the mouse is on it. item.hover(tooltip) fills the tooltip with something of the game, and item.tip comes below that. item.link: shift-click puts it into the chat, and
-- control-click tries it on. item.echoid: the number of an Echo, with item.quality. Shift-click puts that into the chat.
function UI.List(parent, x, y, width, count, height, build, paint, onClick)
  local list = CreateFrame("Frame", nil, parent)

  list:SetPoint("TOPLEFT", x, y)
  list:SetWidth(width)
  list:SetHeight(count * height)
  list.items, list.first, list.rows, list.count = {}, 1, {}, count
  -- so many rows by itself, and a longer window adds some
  list.base, list.high = count, height

  local made, more = count, 0

  local bar = CreateFrame("Slider", nil, list)

  bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetWidth(8)
  bar:SetHeight(count * height - 2)
  bar:SetOrientation("VERTICAL")
  MooSkin.Thumb(bar, BN.ART .. "Thumb")
  bar:GetThumbTexture():SetWidth(8)
  bar:GetThumbTexture():SetHeight(28)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(1, 1)
  bar:SetValue(1)
  list.empty = UI.Label(list, "GameFontHighlightSmall", 14, -14, width - 28, "CENTER")
  list.empty:SetTextColor(0.7, 0.65, 0.72)

  local function Draw()
    local long = #list.items > count

    for index, row in ipairs(list.rows) do
      local item = index <= count and list.items[list.first + index - 1] or nil

      row.item = item
      UI.Show(row, item)
      UI.Show(row.hair, index < count and list.items[list.first + index])

      if item then
        row:SetWidth(long and width - 11 or width)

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

    row:SetPoint("TOPLEFT", 0, -(index - 1) * height)
    row:SetWidth(width)
    row:SetHeight(height)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.hair = UI.Under(row)
    row.lit = UI.Row(row, "HIGHLIGHT", height, "veil")
    build(row)
    UI.Mouse(row, onClick)
    row:Hide()                          -- until there's something to put into it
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

  -- the next items are shown from this one on
  function list:To(first)
    self.first = max(1, first)
  end

  local function Count()
    local rows = list.base + more

    if rows ~= count then
      for index = #list.rows + 1, rows do
        Row(index)
      end

      count, list.count = rows, rows
      list:SetHeight(rows * height)
      bar:SetHeight(rows * height - 2)
      list:Set(list.items, list.empty:GetText())
    end
  end

  -- so many rows from now on, but not more than it was made with
  function list:Rows(rows)
    self.base = max(1, min(made, rows))
    Count()
  end

  -- and so many more than that in a longer window
  function list:More(rows)
    more = max(0, rows)
    Count()
  end

  -- a list of another width, with rows of another height
  function list:Shape(wide, tall)
    if wide == width and tall == height then
      return
    end

    width, height, self.high = wide, tall, tall
    self:SetWidth(wide)
    self:SetHeight(count * tall)
    self.empty:SetWidth(max(1, wide - 28))
    bar:SetHeight(count * tall - 2)

    for index, row in ipairs(self.rows) do
      row:SetPoint("TOPLEFT", 0, -(index - 1) * tall)
      row:SetHeight(tall)

      for _, piece in ipairs({ row.lit, row.chosen }) do
        if rawget(piece, "Bend") then
          piece:Bend(tall)
        end
      end
    end

    Draw()
  end

  -- so many rows down, or up when it's less than 0. Returns whether there was anything left.
  function list:Scroll(rows)
    local before = self.first

    bar:SetValue(before + rows)

    return self.first ~= before
  end

  -- shows these items. The place in the list stays as long as it is one. empty: what it says when there's nothing
  function list:Set(items, empty, fromStart)
    self.items = items
    self.first = fromStart and 1 or max(1, min(self.first, #items - count + 1))

    local place = self.first

    bar:SetMinMaxValues(1, max(1, #items - count + 1))
    UI.Knob(bar, count, #items)
    bar:SetValue(place)
    self.first = place
    self.empty:SetText(items[1] and "" or empty or "")
    Draw()
  end

  return list
end

-- Rows that one can take with the mouse and put somewhere else in their list. may(item) = its place in the order that this is about, or nil when it stays where it is. drop(from, to) puts what has the place from
-- to where the one with the place to is now, and the others move on. A line shows where it goes, and at the upper and lower edge the list scrolls.
local EDGE, HURRY = 9, 0.09             -- so close to an edge, and so many seconds between two rows
local hand                              -- { list, item, from, to, icon, words }, while somebody has one

local ghost                             -- the row at the pointer, and the line in the list

local function Aim()
  local list = hand.list
  local x, y = GetCursorPosition()
  local k = list:GetEffectiveScale()

  x, y = x / k, y / k

  local line = (list:GetTop() - y) / list.high
  local place = max(0, min(list.count, floor(line + 0.5)))
  local above, below = list.items[list.first + place - 1], list.items[list.first + place]

  -- far away from the list it stays where it was
  if x < list:GetLeft() - 60 or x > list:GetRight() + 60 or line < -3 or line > list.count + 3 then
    hand.to = nil
  else
    above, below = above and hand.may(above), below and hand.may(below)
    -- in the order without itself
    hand.to = below and (below > hand.from and below - 1 or below) or above and (above < hand.from and above + 1 or above) or nil
    hand.edge = hand.to and place or nil
  end

  return line
end

local function Follow(self, elapsed)
  if not hand then
    return self:Hide()
  elseif not hand.list:IsVisible() then
    hand.to = nil

    return UI.LetGo()
  elseif not IsMouseButtonDown("LeftButton") then
    return UI.LetGo()
  end

  local list, line = hand.list, Aim()
  local x, y = GetCursorPosition()
  local k = self:GetEffectiveScale()

  self.wait = (self.wait or 0) - elapsed

  if self.wait <= 0 and (line * list.high < EDGE or line * list.high > list.count * list.high - EDGE) and hand.to then
    self.wait = HURRY
    list:Scroll(line * list.high < EDGE and -1 or 1)
    Aim()
  end

  self:ClearAllPoints()
  self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / k + 12, y / k)
  UI.Show(self.line, hand.to)

  if hand.to then
    self.line:ClearAllPoints()
    self.line:SetPoint("TOPLEFT", list, "TOPLEFT", 2, 1 - hand.edge * list.high)
    self.line:SetWidth(list:GetWidth() - 14)
  end
end

-- the mouse has let go of it. Returns whether it has moved.
function UI.LetGo()
  local one = hand

  hand = nil

  if ghost then
    ghost:Hide()
    ghost.line:Hide()
  end

  if one then
    one.list.let = GetTime()

    if one.to and one.to ~= one.from then
      one.drop(one.from, one.to)
      BN.Changed()

      return true
    end
  end

  return false
end

function UI.Holding()
  return hand ~= nil
end

local function Take(row, list, may, drop)
  local from = row.item and may(row.item)

  if not from then
    return
  end

  if not ghost then
    ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetWidth(180)
    ghost:SetHeight(20)
    ghost:SetClampedToScreen(true)
    Skin.Fill(UI.Soft(ghost, nil, 5), "raised")
    UI.Edge(ghost, 0.9)
    ghost.icon = UI.Icon(ghost, 3, -2, 16)
    ghost.words = UI.Line(ghost, "GameFontHighlightSmall", 24, -4, 152)
    ghost.line = CreateFrame("Frame", nil, UIParent)
    ghost.line:SetHeight(2)
    ghost.line:SetWidth(10)
    UI.Fill(ghost.line, 1, 0.76, 0.3, 1)
    ghost:SetScript("OnUpdate", Follow)
  end

  hand = { list = list, item = row.item, from = from, may = may, drop = drop }
  GameTooltip:Hide()
  ghost:SetScale(list:GetEffectiveScale() / UIParent:GetEffectiveScale())
  MooSize.Under(ghost.line, list)
  ghost.line:SetFrameLevel(list:GetFrameLevel() + 12)
  ghost.icon:SetTexture(row.item.icon)
  UI.Show(ghost.icon, row.item.icon)
  BN.Verbatim(ghost.words, row.name and row.name:GetText() or "")
  ghost.wait = 0.3
  ghost:Show()
  Aim()
end

function UI.Sortable(list, may, drop)
  list.onRow = function(row)
    row:RegisterForDrag("LeftButton")
    row:SetScript("OnDragStart", function() Take(row, list, may, drop) end)
    row:SetScript("OnDragStop", UI.LetGo)
  end

  for _, row in ipairs(list.rows) do
    list.onRow(row)
  end
end

-- A row of buttons of which one is on: { value, text, width, tip }, ... get(), set(value)
-- tabs: they lead to different places and look like the window's own tabs. Without it they are properties, and brown is what's on.
function UI.Choice(parent, x, y, options, get, set, height, tabs)
  local choice, at = { buttons = {} }, x

  for index, option in ipairs(options) do
    local button = UI.Button(parent, option[2], at, y, option[3], function() set(option[1]) end, "quiet", height or 20)

    if option[4] then
      UI.Tip(button, option[2], option[4])
    end

    if tabs then
      button.under = button:CreateTexture(nil, "OVERLAY")
      button.under:SetTexture(0.93, 0.68, 0.24, 1)
      button.under:SetPoint("BOTTOMLEFT", 8, 0)
      button.under:SetPoint("BOTTOMRIGHT", -8, 0)
      button.under:SetWidth(1)
      button.under:SetHeight(2)
    end

    button.value = option[1]
    choice.buttons[index] = button
    at = at + option[3] + 3
  end

  function choice:Refresh()
    for _, button in ipairs(self.buttons) do
      local on = get() == button.value

      button:Look(tabs and (on and "tabon" or "tab") or on and "on" or "quiet")

      if tabs then
        UI.Show(button.under, on)
      end
    end
  end

  function choice:Show(on)
    for _, button in ipairs(self.buttons) do
      UI.Show(button, on)
    end
  end

  return choice
end

-- The four languages side by side, each by its own name, and what each one means in that language.
local TONGUES = { en = "American made for English players, in plain English. That's how it comes.",
  fr = "Boutons, conseils et questions en fran\195\167ais. Les noms d'\195\137chos, de cr\195\169atures, de zones et d'objets restent comme dans le jeu, et Moophisto's Tradesman Panel "
    .. "et MooRanks restent en anglais.",
  de = "Kn\195\182pfe, Hinweise und Fragen auf Deutsch. Die Namen von Echos, Kreaturen, Zonen und Gegenst\195\164nden bleiben wie im Spiel, und Moophisto's Tradesman Panel "
    .. "und MooRanks bleiben auf Englisch.",
  es = "Botones, consejos y preguntas en espa\195\177ol. Los nombres de Ecos, criaturas, zonas y objetos se quedan como en el juego, y Moophisto's Tradesman Panel y MooRanks "
    .. "siguen en ingl\195\169s." }

function BN.LanguageChoice(parent, x, y)
  local options, choice = {}, nil

  for index, one in ipairs(BN.LANGUAGES) do
    options[index] = { one[1], one[2], 60, TONGUES[one[1]] }
  end

  choice = UI.Choice(parent, x, y, options, function() return BN.opt.lang end, function(name)
    BN.SetLanguage(name)
    choice:Refresh()
  end, 22)

  return choice
end

-- A dropdown: a button with what's chosen, and a click on it shows the whole list below. options: { { value, words, tip }, ... }, or a function that
-- returns them. get() is what's chosen, and set(value) chooses. drop:Refresh() writes it anew.
local menu, shield
local other                             -- the same list in the other look: what lies over the game has a dark one, also while the windows are light
local LINES, LINE, RIM = 20, 22, 4     -- so many lines at once, how high each of them is, and the room around them

local function CloseMenu()
  if menu then
    menu:Hide()
  end
end

local function BuildMenu(night)
  menu = CreateFrame("Frame", nil, UIParent)
  menu.dark = night

  if night then
    Skin.Night(menu)
  end

  menu:SetFrameStrata("TOOLTIP")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:Hide()
  Skin.Fill(UI.Soft(menu, nil, RADIUS), "card")
  UI.Edge(menu, 0.9)
  -- there are more than it shows
  menu.more = UI.Art(menu, "Thumb", 0, 0, 8, 24, "OVERLAY")
  Skin.Fill(menu.more, "faint", 0.6)

  if not other then
    UI.Escape("BullNecessitiesMenu")
  end

  menu.rows, menu.first = {}, 1

  for index = 1, LINES do
    local row = CreateFrame("Button", nil, menu)

    row:SetPoint("TOPLEFT", RIM, -RIM - (index - 1) * LINE)
    row:SetHeight(LINE)
    row.dot = Skin.Fill(UI.Art(row, "Tick", 6, -6, 10, 10, "OVERLAY"), "goldink")
    row.words = UI.Line(row, "GameFontHighlightSmall", 22, -5, 100)
    -- a hair above it: here begins something else
    row.hair = UI.Under(row)
    row.hair:ClearAllPoints()
    row.hair:SetPoint("TOPLEFT", 8, 0)
    row.hair:SetPoint("TOPRIGHT", -8, 0)
    Skin.Fill(row.hair, "faint", 0.5)
    UI.Row(row, "HIGHLIGHT", LINE, "veil", 0.1)
    UI.Tip(row, function() return row.option and row.option[3] and row.option[2] end, function() return row.option and row.option[3] end)
    row:SetScript("OnClick", function(self)
      if self.option and self.option.head then
        return
      end

      PlaySound("igMainMenuOptionCheckBoxOn")
      CloseMenu()

      if self.option then
        menu.drop.set(self.option[1])
        BN.Changed()
      end
    end)
    -- a line that only the game itself may do has a macro for it
    row.lights = true
    UI.Cover(row, function() return row.option and row.option[5] end, CloseMenu)
    menu.rows[index] = row
  end

  -- a click anywhere else closes it
  shield = shield or CreateFrame("Button", nil, UIParent)
  shield:SetAllPoints()
  shield:SetFrameStrata("FULLSCREEN_DIALOG")
  shield:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  shield:SetScript("OnClick", CloseMenu)
  shield:Hide()
  menu:SetScript("OnHide", function()
    GameTooltip:Hide()
    shield:Hide()
  end)
  menu:EnableMouseWheel(true)
  menu:SetScript("OnMouseWheel", function(_, turn) menu:Draw(menu.first - turn * 3) end)

  function menu:Draw(first)
    local list = self.list

    self.first = max(1, min(first, #list - LINES + 1))

    for index, row in ipairs(self.rows) do
      local option = list[self.first + index - 1]

      row.option = option
      UI.Show(row, option)

      if option then
        UI.Show(row.hair, option.apart and index > 1)
        row.words:SetText(option[2])
        Skin.Ink(row.words, option.head and "faint" or "ink")
        row:EnableMouse(not option.head)
        UI.Show(row.dot, not option.head and (option[4] or option[1] == self.value))
      end
    end

    UI.Show(self.more, #list > LINES)

    if #list > LINES then
      local room = LINES * LINE
      local long = max(24, room * LINES / #list)

      self.more:SetHeight(long)
      self.more:SetPoint("TOPLEFT", self:GetWidth() - 9, -RIM - (room - long) * (self.first - 1) / (#list - LINES))
    end
  end
end

-- Shows a list below a button, or closes it again: { { value, words, tip, on, macro }, ... }. One with head = true is a soft heading, and a click on it does nothing. One with apart = true has a hair above it. value: what's chosen now, if there's such a thing, and with "on" it can be several.
-- owner.set(value) gets what's clicked.
-- is its list open right now?
function UI.MenuOf(owner)
  return menu and menu:IsShown() and menu.drop == owner or false
end

function UI.Menu(owner, list, value, width)
  local night, above = false, owner

  -- what lies over the game is dark, and so is its list
  while above and not night do
    night, above = above.night and true or false, above.GetParent and above:GetParent()
  end

  if menu and menu.dark ~= night then
    CloseMenu()
    menu, other = other, menu
  end

  if not menu then
    BuildMenu(night)
  end

  -- the name is always that of the one in use, so that Escape and a walkthrough find it
  _G.BullNecessitiesMenu = menu

  if menu:IsShown() and menu.drop == owner then
    CloseMenu()
    return
  end

  local wide, marks = width or 0, false

  menu.drop, menu.list, menu.value = owner, list, value
  menu:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())

  for _, option in ipairs(list) do
    -- without anything to tick there's no room for that
    marks = marks or not option.head and (option[4] or value ~= nil and option[1] == value)
    menu.rows[1].words:SetWidth(400)
    menu.rows[1].words:SetText(option[2])
    wide = max(wide, ceil(menu.rows[1].words:GetStringWidth()) + 2 * RIM + 32)
  end

  for _, row in ipairs(menu.rows) do
    row:SetWidth(wide - 2 * RIM)
    row.words:SetPoint("TOPLEFT", marks and 22 or 10, -5)
    row.words:SetWidth(wide - 2 * RIM - 28)
  end

  menu:SetWidth(wide)
  menu:SetHeight(min(LINES, max(1, #list)) * LINE + 2 * RIM)
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -3)
  shield:Show()
  menu:Show()

  local at = 1

  for index, option in ipairs(list) do
    at = option[1] == menu.value and index or at
  end

  menu:Draw(at - 4)

  return menu
end

function UI.Drop(parent, x, y, width, options, get, set, height)
  local drop = UI.Button(parent, "", x, y, width, function(self)
    UI.Menu(self, type(options) == "function" and options() or options, get(), width)
  end, "quiet", height or 20)

  drop.set = set
  drop.label:SetJustifyH("LEFT")
  -- one that's only an arrow has no room for words
  drop.label:SetWidth(max(1, width - 20))

  local arrow = UI.Art(drop, "Down", max(3, width - 14), -((height or 20) - 9) / 2, 9, 9, "OVERLAY")

  Skin.Fill(arrow, "soft")

  function drop:Wide(wide)
    if wide ~= width then
      width = wide
      self:SetWidth(wide)
      self.label:SetWidth(wide - 20)
      arrow:ClearAllPoints()
      arrow:SetPoint("TOPLEFT", wide - 14, -((height or 20) - 9) / 2)
    end
  end
  drop:HookScript("OnHide", function() if menu and menu.drop == drop then CloseMenu() end end)

  function drop:Refresh()
    local value = get()

    for _, option in ipairs(type(options) == "function" and options() or options) do
      if option[1] == value then
        self:Words(option[2])
        return
      end
    end

    self:Words("")
  end

  return drop
end

-- The ratings of a build in one row, each a sign and a number: a skull for pushing, an ear of corn for farming, a bull for both together, and a tome for
-- how hard it is to get. row:Set(one), with one.push, one.farm, one.moo and one.cost.hard, and nil hides it.
local SIGNS = { "push", "farm", "moo", "hard" }

function UI.Ratings(parent, x, y, wide, size)
  local row = { parts = {} }

  for index, name in ipairs(SIGNS) do
    local art = UI.Art(parent, "Ratings", x + (index - 1) * wide, y, size, size, "OVERLAY")

    art:SetTexCoord((index - 1) / 4, index / 4, 0, 1)
    row.parts[index] = { art, UI.Line(parent, "GameFontHighlightSmall", x + (index - 1) * wide + size + 3, y - (size - 11) / 2, wide - size - 3), name }
  end

  function row:Set(one)
    for _, part in ipairs(self.parts) do
      local number = one and (part[3] == "hard" and one.cost and one.cost.hard or one[part[3]])

      UI.Show(part[1], number)
      -- three of them are good when they're high, but the tome is bad then
      part[2]:SetText(number and (part[3] == "moo" and UI.GOLD or part[3] ~= "hard" and UI.WHITE or number >= 7 and UI.EMBER or number <= 3 and UI.GREEN or UI.GREY) .. number .. "|r" or "")
    end
  end

  return row
end

-- what the four signs mean, for tooltips
UI.SIGNS = "Skull: pushing, how high a Torment it takes.\nCorn: farming, how fast it clears.\nBull: the Moo rating of both, pushing counts twice.\nTome: how hard its tomes are to get. " ..
  "1 is easy, 10 is very hard."

-- Folds a window up to its title bar, and opens it again: with a small button at its upper right corner, or with a double-click on the bar. Whatever
-- goes away then has to be in window.body, a frame as big as the window, so that nothing in there can show itself while it's folded. The corner with
-- the button stays where it is, so a second click in the same spot opens the window again.
-- wide, high: its size when it's folded. x, y: where the button is, from that corner, and size how big it is. after(folded): what else changes. away:
-- what a right-click on the button does, and words for that.
function UI.Fold(window, wide, high, x, y, size, after, away, words)
  local button = UI.Button(window, "", 0, 0, size, function(_, which)
    if which == "RightButton" and away then
      GameTooltip:Hide()
      away()
    else
      window:Fold(not window.folded)
    end
  end, "quiet", size)
  local part = min(14, size)
  local sign = UI.Art(button, "Minus", (size - part) / 2, (part - size) / 2, part, part, "OVERLAY")

  if away then
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  end

  window.full, window.folded = { window:GetWidth(), window:GetHeight() }, false
  window.fold = button
  UI.Corner(button, x, y)
  sign:SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(button, function() return window.folded and "Open it again" or "Fold it up" end, function()
    return (away and "" or window.folded and "A double-click on the bar does the same." or "Only the title bar stays, and everything goes on. A double-click on the bar does the same.") ..
      (words or "")
  end)

  function window:Fold(on)
    on = on and true or false

    if self.folded == on then
      return
    end

    local right, top = self:GetRight(), self:GetTop()

    self.folded = on
    self:SetWidth(on and wide or self.full[1])
    self:SetHeight(on and high or self.full[2])

    if right then
      self:ClearAllPoints()
      self:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
    end

    UI.Show(self.body, not on)
    sign:SetTexture(BN.ART .. (on and "Down" or "Minus"))
    GameTooltip:Hide()

    if after then
      after(on)
    end

    BN.Changed()
  end

  window:SetScript("OnMouseUp", function(self, which)
    local _, y = GetCursorPosition()

    if which ~= "LeftButton" or not self:GetTop() or y / self:GetEffectiveScale() < self:GetTop() - high then
      return
    elseif self.shift and IsShiftKeyDown() then
      self:shift()
    elseif GetTime() - (self.clicked or 0) < TWICE then
      self.clicked = nil
      self:Fold(not self.folded)
    else
      self.clicked = GetTime()
    end
  end)
end

-- Two small boxes for a range of item levels, "iLvl 180 - 200". low and high: the names of two options, where 0 is no limit. onChange(): what happens then.
function UI.Levels(parent, x, y, low, high, title, tip, onChange)
  local range = {}

  UI.Line(parent, "GameFontHighlightSmall", x, y - 3, 24):SetText("iLvl")

  for index, name in ipairs({ low, high }) do
    local box = UI.Input(parent, x + 24 + (index - 1) * 42, y, 34, 3, index == 1 and "from" or "to", function(text)
      BN.opt[name] = tonumber(text) or 0
      onChange()
    end)

    box:SetHeight(16)
    box:SetNumeric(true)
    box:SetTextInsets(4, 2, 0, 0)
    box.hint:ClearAllPoints()
    box.hint:SetPoint("TOPLEFT", 5, -3)
    UI.Tip(box, title, tip)
    range[index] = box
  end

  UI.Line(parent, "GameFontHighlightSmall", x + 60, y - 3, 6):SetText("-")

  function range:Refresh()
    for index, name in ipairs({ low, high }) do
      local text = BN.opt[name] > 0 and tostring(BN.opt[name]) or ""

      if self[index]:GetText() ~= text and not self[index]:HasFocus() then
        self[index]:Write(text)
      end
    end
  end

  return range
end

-- Some things only happen when you click on a button of the game's own kind. So one of those lies on top of ours as long as the mouse is there, and it's
-- gone during a fight. macro() is what the click does, or nil when there's nothing to do. It's asked again and again while the mouse stays: after the
-- first piece that's disenchanted the same place has the click for the next one.
local cover
local under                             -- our button that the mouse is on: { button, macro, clicked }
local held                              -- our button that's being dragged by the one on top of it
local LOOKS_AGAIN = 0.2
local watch, since = CreateFrame("Frame"), 0

local function Uncover()
  -- it has the mouse while you drag, and has to stay until you let go
  if not held and cover and cover:IsShown() and not InCombatLockdown() then
    if cover.button and cover.button.lights then
      cover.button:UnlockHighlight()
    end

    cover:Hide()
    GameTooltip:Hide()
  end
end

-- the end of a drag
local function LetGo()
  local button = held

  held = nil

  if button and button:GetScript("OnDragStop") then
    button:GetScript("OnDragStop")(button)
  end
end

local function Lay()
  if InCombatLockdown() then
    return
  end

  local text, other = under.macro(), under.other and under.other()

  if not text and not other then
    return Uncover()
  elseif not cover then
    cover = CreateFrame("Button", "BullNecessitiesCover", UIParent, "SecureActionButtonTemplate")
    cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cover:SetAttribute("type1", "macro")
    cover:SetAttribute("type2", "macro")
    -- the button below it has lost the mouse, and its tooltip with it
    cover:SetScript("OnEnter", function(self)
      if self.button and self.button.tipped then
        self.button:tipped()
      end
    end)
    cover:SetScript("OnLeave", Uncover)
    -- what can be dragged by our button can be dragged by this one, too
    cover:RegisterForDrag("LeftButton")
    cover:SetScript("OnDragStart", function(self)
      local start = self.button and self.button:GetScript("OnDragStart")

      if start then
        GameTooltip:Hide()
        held = self.button
        start(held, "LeftButton")
      end
    end)
    cover:SetScript("OnDragStop", LetGo)
    cover:HookScript("OnClick", function(self, which)
      local after = self.clicked

      -- only those that say so do something with a right-click
      if which == "RightButton" and not self.right then
        return
      end

      Uncover()
      since = 0

      if after then
        after(which)
      end

      BN.After(0.5, BN.Changed)
    end)
    BN.On("PLAYER_REGEN_DISABLED", function()
      LetGo()
      Uncover()
    end)
  end

  local button = under.button
  local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()
  local x, y = button:GetCenter()

  cover.clicked, cover.right, cover.button = under.clicked, under.other ~= nil, button
  cover:SetAttribute("macrotext1", text)
  cover:SetAttribute("macrotext2", other)
  cover:SetFrameStrata("TOOLTIP")
  -- the lines of a menu are up there, too
  cover:SetFrameLevel(button:GetFrameLevel() + 3)
  cover:SetWidth(button:GetWidth() * scale)
  cover:SetHeight(button:GetHeight() * scale)
  cover:ClearAllPoints()
  cover:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
  cover:Show()

  if button.lights then
    button:LockHighlight()
  end
end

watch:Hide()
watch:SetScript("OnUpdate", function(self, elapsed)
  since = since + elapsed

  if since < LOOKS_AGAIN or held then
    return
  end

  since = 0

  if under and under.button:IsVisible() and MouseIsOver(under.button) then
    BN.Safe(Lay)
  else
    under = nil
    Uncover()
    self:Hide()
  end
end)

-- clicked(which): what to do when that has happened. other(): the same as macro for a right-click, when that does something, too.
function UI.Cover(button, macro, clicked, other)
  local one = { button = button, macro = macro, clicked = clicked, other = other }

  button:HookScript("OnEnter", function()
    under, since = one, 0
    Lay()
    watch:Show()
  end)
  button:HookScript("OnHide", function(self)
    if held == self then
      LetGo()
    end

    Uncover()
  end)
end

-- a frame inside of a window for everything that goes away when it's folded up
function UI.Body(window)
  local body = CreateFrame("Frame", nil, window)

  body:SetPoint("TOPLEFT")
  body:SetWidth(window:GetWidth())
  body:SetHeight(window:GetHeight())
  window.body = body

  return body
end

-- Puts a texture between two points, turned like the line between them. Its picture is a line from the left to the right with nothing at its rim, so
-- what lies outside of it stays empty.
function UI.Stretch(line, board, x1, y1, x2, y2, wide)
  local dx, dy = x2 - x1, y2 - y1
  local long = sqrt(dx * dx + dy * dy)

  if long < 0.5 then
    line:Hide()
    return
  end

  local c, s = dx / long, dy / long
  local w, h = (abs(dx) + wide * abs(s)) / 2, (abs(dy) + wide * abs(c)) / 2

  -- a corner of the box around the line, as a place in its picture
  local function U(x, y) return 0.5 + (x * c + y * s) / long end
  local function V(x, y) return 0.5 - (y * c - x * s) / wide end

  line:SetTexCoord(U(-w, h), V(-w, h), U(-w, -h), V(-w, -h), U(w, h), V(w, h), U(w, -h), V(w, -h))
  line:SetWidth(2 * w)
  line:SetHeight(2 * h)
  line:ClearAllPoints()
  line:SetPoint("CENTER", board, "CENTER", (x1 + x2) / 2, (y1 + y2) / 2)
  line:Show()
end

-- A slider with its words above it, and its number at the right: get() and set(number) for what it stands on. look: how the number is written, like "%d%%". slider:Refresh() takes over what has changed elsewhere.
function UI.Slider(parent, x, y, width, words, low, high, step, get, set, look)
  local slider = CreateFrame("Slider", nil, parent)
  local rail = slider:CreateTexture(nil, "BACKGROUND")

  local function Say(number)
    slider.number:SetText(string.format(look or "%d%%", number))
  end

  slider:SetOrientation("HORIZONTAL")
  slider:SetPoint("TOPLEFT", x, y - 13)
  slider:SetWidth(width)
  slider:SetHeight(16)
  slider:EnableMouse(true)
  slider:EnableMouseWheel(true)
  slider.name = UI.Line(parent, "GameFontHighlightSmall", x, y, width - 46)
  slider.name:SetText(words)
  slider.number = UI.Line(parent, "GameFontHighlightSmall", x + width - 46, y, 46, "RIGHT")
  Skin.Fill(rail, "high")
  rail:SetPoint("LEFT")
  rail:SetPoint("RIGHT")
  rail:SetHeight(3)
  MooSkin.Thumb(slider, BN.ART .. "Dot")
  Skin.Fill(slider:GetThumbTexture(), "soft")
  slider:GetThumbTexture():SetWidth(12)
  slider:GetThumbTexture():SetHeight(12)
  slider:SetMinMaxValues(low, high)
  slider:SetValueStep(step)
  slider:SetScript("OnValueChanged", function(self, value)
    -- the game gives numbers in between, too
    value = BN.Clamp(floor(value / step + 0.5) * step, low, high)
    Say(value)

    if not self.quiet and value ~= get() then
      set(value)
    end
  end)
  slider:SetScript("OnMouseWheel", function(self, way)
    set(BN.Clamp((floor(get() / step + 0.5) + way) * step, low, high))
    self:Refresh()
  end)

  function slider:Refresh()
    self.quiet = true
    self:SetValue(get())
    self.quiet = nil
    Say(get())
  end

  return slider
end

-- three short lines across the lower right corner, to pull at
function UI.Grip(parent, size)
  local grip = CreateFrame("Button", nil, parent)

  grip:SetPoint("BOTTOMRIGHT", -1, 1)
  grip:SetWidth(size)
  grip:SetHeight(size)
  grip:SetFrameLevel(parent:GetFrameLevel() + 20)

  for index = 1, 3 do
    local line = grip:CreateTexture(nil, "ARTWORK")
    local far = size / 2 - 1

    line:SetTexture(BN.ART .. "Thread")
    line:SetVertexColor(0.5, 0.5, 0.5)
    UI.Stretch(line, grip, far - index * size * 0.28, -far, far, index * size * 0.28 - far, 7)
  end

  return grip
end

-- moves a button to the upper right corner of its window
function UI.Corner(button, x, y)
  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", x, y)
end

-- Escape closes a small window alone, and not the one behind it
function UI.Escape(name)
  tinsert(type(UIMenus) == "table" and UIMenus or UISpecialFrames, name)
end

-- a small window in the middle of the screen. fold: it can be folded up, and what goes away then is in popup.body
function UI.Popup(name, width, height, fold)
  local popup = CreateFrame("Frame", name, UIParent)

  popup:SetWidth(width)
  popup:SetHeight(height)
  UI.Sizable(popup, name, false)
  popup:SetPoint("CENTER", 0, 40)
  popup:SetFrameStrata("FULLSCREEN_DIALOG")
  popup:SetToplevel(true)
  UI.Drag(popup)
  UI.Fill(popup, 0.085, 0.065, 0.115, 0.985)
  UI.Edge(popup, 0.8)
  UI.Escape(name)
  popup:Hide()

  if fold then
    UI.Body(popup)
    UI.Fold(popup, fold, 56, -10, -10, 22)
  end

  MooSize.Corner(popup, popup.body or popup, UI.Grip(popup.body or popup, 13))

  return popup
end

-- What somebody doesn't want to be asked any more, for all of his characters: the key of a question -> "yes" or "no", what he has answered then
function UI.Unasked()
  return BN.Under(BN.db, "unasked")
end

-- how many that are
function UI.Silent()
  local count = 0

  for _ in pairs(UI.Unasked()) do
    count = count + 1
  end

  return count
end

-- a question with two buttons
local GOING = 5                         -- so many lines of what goes at once
local question

-- danger: what it does can't be undone, so its button isn't gold. other: what the second button does, when that's more than nothing. also: { text, on }, a tick on top of
-- the buttons, and run gets to know whether it's on.
-- third: { words, run }, one more button between the two.
-- title: the words at the top. When those change it's { key, words }, and { false, words } for one that always has to be asked. offer = true in there: it comes by itself and not after a click, so a no can be meant for
-- good, too. sign = true: with a warning sign. Every question has a tick that makes it the last time (Moophisto's order, December 30, 2026), but not one with a tick or a third button of its own, which is a choice, unless it comes by itself. When it's never asked again
-- run(nil, true) or other(nil, true) goes at once.
-- must = a function in there: when it says true a yes from before doesn't count, and it asks all the same. goes = a function: the Echoes that go, see Guard.Sum, as a list with a "Keep" next to each. text can be a
-- function, too, because that list can change it while the question is open.
function UI.Ask(title, text, yes, run, no, danger, other, also, third)
  local ask = type(title) == "table" and title or { title, title }
  local key = not also and (not third or ask.offer) and ask[1] or nil
  local known = key and UI.Unasked()[key]

  title = ask[2]

  if known == "yes" and not (ask.must and ask.must()) then
    return run(nil, true)
  elseif known and known ~= "yes" then
    return other and other(nil, true)
  elseif not question then
    question = UI.Popup("BullNecessitiesQuestion", 400, 150)
    question.title = UI.Line(question, "GameFontNormal", 20, -18, 360)
    question.sign = question:CreateTexture(nil, "ARTWORK")
    question.sign:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
    question.sign:SetPoint("TOPLEFT", 16, -8)
    question.sign:SetWidth(30)
    question.sign:SetHeight(30)
    question.text = UI.Label(question, "GameFontHighlightSmall", 20, -42, 360)
    question.goes = UI.List(question, 20, 0, 360, GOING, 20, function(row)
      row.name = UI.Line(row, "GameFontHighlightSmall", 6, -5, 270)
      row.keep = UI.Button(row, "Keep", 290, -2, 54, function()
        BN.Swap.Keep(row.item.group, true)
        question.fill()
      end, "quiet", 16)
      UI.Tip(row.keep, "Keep", "This one stays, whatever your build says. By the Tomes has the same button under Swap, and takes it back.")
    end, function(row, one)
      BN.Verbatim(row.name, BN.Echoes.Color(one.name, one.quality) .. (one.count > 1 and " x" .. one.count or ""))
      UI.Show(row.keep, not one.hand)
    end)
    question.yes = UI.Button(question, "", 20, 0, 176, function()
      question:Hide()

      if question.key and question.never.on then
        UI.Unasked()[question.key] = "yes"
      end

      question.run(question.also:IsShown() and question.also.on)
    end, "main", 26)
    question.also = UI.Tick(question, "", 20, 0, 360, function() end)
    question.never = UI.Tick(question, "Never ask this again", 20, 0, 360, function() end)
    question.no = UI.Button(question, "", 204, 0, 176, function()
      question:Hide()

      if question.key and question.never.on and question.offer then
        UI.Unasked()[question.key] = "no"
      end

      if question.other then
        question.other(question.also:IsShown() and question.also.on)
      end
    end, "quiet", 26)
    question.third = UI.Button(question, "", 142, 0, 116, function()
      question:Hide()

      if question.key and question.never.on then
        UI.Unasked()[question.key] = "no"
      end

      question.more(question.also:IsShown() and question.also.on)
    end, "plain", 26)
  end

  local height

  question.run, question.other, question.key, question.offer = run, other, key, ask.offer
  question.yes:Look(danger and "danger" or "main")
  question.title:SetText(title)
  question.title:ClearAllPoints()
  question.title:SetPoint("TOPLEFT", ask.sign and 52 or 20, -18)
  UI.Show(question.sign, ask.sign)
  UI.Show(question.third, third)
  question.more = third and third[2]

  for button, words in pairs({ [question.yes] = yes, [question.third] = third and third[1] or "", [question.no] = no or "Cancel" }) do
    button:ClearAllPoints()
    button:Wide(third and 116 or 176, 26)
    button:Words(words)
  end

  UI.Show(question.also, also)
  UI.Show(question.never, key)
  UI.Show(question.goes, ask.goes)

  if key then
    question.never:Set(false)
    UI.Tip(question.never, "Never ask this again", BN.Tongue(ask.offer and "Your answer counts from then on, whichever button you click." or "It's always done from then on, right after your click.") .. " "
      .. BN.Tongue("The settings have a button that brings all questions back.") .. (ask.must and " " .. BN.Tongue("Only when something Rare or better goes, something that you protect, or when nothing but the last orb ends it, it still asks.") or ""))
  end

  if also then
    question.also.label:SetText(also[1])
    question.also:Set(also[2])
  end

  -- all of this moves with how long the words are
  function question.fill()
    local rows = ask.goes and ask.goes() or {}

    question.text:SetText(type(text) == "function" and text() or text)
    height = ceil(question.text:GetHeight())

    if ask.goes then
      question.goes:ClearAllPoints()
      question.goes:SetPoint("TOPLEFT", 20, -50 - height)
      question.goes:Set(rows, "Nothing is left that could go.")
      question.yes:Usable(rows[1])
      height = height + 12 + 20 * max(1, min(GOING, #rows))
    else
      question.yes:Usable(true)
    end

    if key then
      question.never:ClearAllPoints()
      question.never:SetPoint("TOPLEFT", 20, -52 - height)
      height = height + 26
    end

    if also then
      question.also:ClearAllPoints()
      question.also:SetPoint("TOPLEFT", 20, -52 - height)
      height = height + 26
    end

    question.yes:SetPoint("TOPLEFT", 20, -58 - height)
    question.third:SetPoint("TOPLEFT", 142, -58 - height)
    question.no:SetPoint("TOPLEFT", third and 264 or 204, -58 - height)
    question:SetHeight(height + 102)
  end

  question.fill()
  question:Show()
  question:Raise()
end

-- is a question open?
function UI.Asking()
  return question ~= nil and question:IsShown() and true or false
end

-- A code to copy, or a place to paste one: UI.CodeBox(title, text, code) or UI.CodeBox(title, text, nil, button, run). ways: several codes for the
-- same thing, each { name, text, code }, with a row of buttons for them.
local codes
local WAYS = 3

local function ShowWay(index)
  local way = codes.list[index]

  for place, button in ipairs(codes.ways) do
    UI.Show(button, codes.list[place])
    button:Words((codes.list[place] or {})[1] or "")
    button:Look(place == index and "on" or "quiet")
  end

  codes.text:SetText(way[2])
  codes.note:Write(way[3])
  codes.note:SetFocus()
  codes.note:HighlightText()
end

-- look: of the button, "main" is gold
function UI.CodeBox(title, text, code, button, run, ways, look)
  if not codes then
    codes = UI.Popup("BullNecessitiesCode", 440, 226)
    codes.title = UI.Line(codes, "GameFontNormal", 20, -18, 400)
    codes.text = UI.Label(codes, "GameFontHighlightSmall", 20, -40, 400)
    codes.note, codes.back = UI.Code(codes, 20, -82, 400, 90, 60000)
    codes.ways = {}

    for index = 1, WAYS do
      codes.ways[index] = UI.Button(codes, "", 20 + (index - 1) * 135, -40, 130, function() ShowWay(index) end, "quiet", 20)
    end
    codes.yes = UI.Button(codes, "", 20, -184, 196, function()
      if not codes.run or codes.run(codes.note:GetText()) ~= false then
        codes:Hide()
      end
    end, "main", 26)
    codes.no = UI.Button(codes, "Close", 224, -184, 196, function() codes:Hide() end, "quiet", 26)
  end

  -- the row of buttons needs some room
  local down = ways and 30 or 0

  for _, one in ipairs({ { codes.text, 20, -40 }, { codes.back, 20, -82 }, { codes.yes, 20, -184 }, { codes.no, run and 224 or 20, -184 } }) do
    one[1]:ClearAllPoints()
    one[1]:SetPoint("TOPLEFT", one[2], one[3] - down)
  end

  codes.run, codes.list = run, ways or {}
  codes:SetHeight(226 + down)
  codes.title:SetText(title)
  codes.yes:Words(button or "Done")
  codes.yes:Look(look or "main")
  UI.Show(codes.yes, run ~= nil)
  codes:Show()
  codes:Raise()

  if ways then
    ShowWay(1)
    return
  end

  for _, one in ipairs(codes.ways) do
    UI.Show(one, false)
  end

  codes.text:SetText(text)
  codes.note:Write(code or "")
  codes.note:SetFocus()

  if code then
    codes.note:HighlightText()
  end
end

function UI.CodeWarn(text)
  if codes then
    codes.text:SetText(UI.EMBER .. text .. "|r")
  end
end

-- a color for how well something pays: gray for nothing
function UI.Pay(number, text)
  return (number > 0 and UI.GOLD or UI.GREY) .. text .. "|r"
end
