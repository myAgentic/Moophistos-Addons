-- The building blocks of the window: boxes, texts, buttons, inputs, lists and questions. All of them look the same everywhere.

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, gsub, match, sub = string.format, string.gsub, string.match, string.sub

local ART = "Interface\\AddOns\\" .. ADDON .. "\\"

local UI = {}

TP.UI = UI

UI.GOLD, UI.GREY, UI.GREEN, UI.ORANGE, UI.RED = "|cffffd100", "|cffb5ada2", "|cff60e070", "|cffff9040", "|cffff7868"

local R, G, B = 0.91, 0.6, 0.27         -- the color of all edges

-- Two fonts of its own: dark words on something golden, and the words on a button that's off. Those often say why, so they stay readable. Dark words have no shadow, because
-- right behind them it only smears them.
UI.DARK, UI.OFF = CreateFont("TradesmanPanelDark"), CreateFont("TradesmanPanelOff")
UI.DARK:SetFontObject(MooSize.Font("GameFontNormalSmall"))
UI.DARK:SetTextColor(0.16, 0.07, 0.02)
UI.DARK:SetShadowColor(0, 0, 0, 0)
UI.OFF:SetFontObject(MooSize.Font("GameFontDisableSmall"))
UI.OFF:SetTextColor(0.62, 0.59, 0.56)
UI.DARKBIG = CreateFont("TradesmanPanelDarkBig")
UI.DARKBIG:SetFontObject(MooSize.Font("GameFontNormal"))
UI.DARKBIG:SetTextColor(0.16, 0.07, 0.02)
UI.DARKBIG:SetShadowColor(0, 0, 0, 0)

-- four lines around a frame. layer: where they're drawn. Returns them.
function UI.Edge(frame, alpha, red, green, blue, layer)
  local lines = {}

  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" },
    { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, layer or "BORDER")

    line:SetTexture(red or R, green or G, blue or B, alpha)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
    lines[#lines + 1] = line
  end

  return lines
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

-- Gold, for the one thing that should be seen first. tone: "gold" is as bright as it gets and wants dark words on it, "bronze" is darker, and
-- "dark" goes behind a page full of words.
local TONES = { gold = { 1, 1, 1, 1 }, bronze = { 0.5, 0.33, 0.3, 1 }, dark = { 0.25, 0.155, 0.13, 0.93 } }

function UI.Gild(texture, tone)
  texture:SetTexture(ART .. "Gold")
  texture:SetVertexColor(unpack(TONES[tone]))
end

-- a golden frame that glows a bit to the outside
function UI.Rim(frame)
  for ring, alpha in ipairs({ 0.18, 0.42, 1 }) do
    local far = 3 - ring

    for _, side in ipairs({ { "TOPLEFT", -far, far, "TOPRIGHT", far, far }, { "BOTTOMLEFT", -far, -far, "BOTTOMRIGHT", far, -far },
      { "TOPLEFT", -far, far, "BOTTOMLEFT", -far, -far }, { "TOPRIGHT", far, far, "BOTTOMRIGHT", far, -far } }) do
      local line = frame:CreateTexture(nil, "ARTWORK")

      line:SetTexture(1, 0.84, 0.4, alpha)
      line:SetPoint(side[1], side[2], side[3])
      line:SetPoint(side[4], side[5], side[6])
      line:SetWidth(1)
      line:SetHeight(1)
    end
  end
end

-- a light that goes over it three times when there's something new: frame.newAt is when. It rests while frame.still is set.
local SWEEP, PART = 0.9, 0.42           -- how long it takes, and how much of the picture is over the frame at once
local WAIT, TIMES = 2.5, 3              -- seconds from one to the next, and how many there are

function UI.Shine(frame)
  local light = frame:CreateTexture(nil, "ARTWORK")

  light:SetTexture(ART .. "Shine")
  light:SetBlendMode("ADD")
  light:SetPoint("TOPLEFT", 1, -1)
  light:SetPoint("BOTTOMRIGHT", -1, 1)
  light:Hide()
  frame:SetScript("OnUpdate", function(self)
    local since = GetTime() - (self.newAt or -99)
    local at = since % WAIT / SWEEP

    if at < 1 and since < WAIT * TIMES and not self.still then
      local left = (1 - at) * (1 - PART)

      light:SetTexCoord(left, left + PART, 0, 1)
      light:Show()
    elseif light:IsShown() then
      light:Hide()
    end
  end)
end

-- a dark box. The picture shines through a bit.
function UI.Box(parent, x, y, width, height, shade, edge)
  local box = CreateFrame("Frame", nil, parent)

  box:SetPoint("TOPLEFT", x, y)
  box:SetWidth(width)
  box:SetHeight(height)
  box.box = true                        -- it grows along with a list in a longer window, see Long.lua
  box.back = box:CreateTexture(nil, "BACKGROUND")
  box.back:SetTexture(0.045, 0.04, 0.05, shade or 0.94)
  box.back:SetAllPoints()
  UI.Edge(box, edge or 0.35)

  return box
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

function UI.Label(parent, font, x, y, width, justify)
  local text = MooSize.Text(parent, font)

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")

  return text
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

-- How a button looks. "main" is gold: what people come to a page or a small window for, and there's only one of it. "golden" is the same on the DP market, with a rim and a
-- shine. "danger" is red: that can't be undone. "quiet" is everything else. Bull Necessities by Moophisto has the same looks. Each: the button, its edge.
local LOOKS = {
  main = { { 0.93, 0.68, 0.24 }, { 1, 0.88, 0.55, 0.9 } },
  golden = { { 0.93, 0.68, 0.24 }, { 1, 0.95, 0.72, 0 } },
  danger = { { 0.5, 0.08, 0.05 }, { 0.9, 0.45, 0.32, 0.8 } },
  quiet = { { 0.17, 0.125, 0.1 }, { R, G, B, 0.55 } },
}

-- One of the pictures of a button: "Normal", "Pushed", "Disabled" or "Highlight". The game's own button has all four, but Ebonhold's own addon replaces it with one that's drawn
-- from three pieces, and that one only has the picture for the mouse. So whatever is missing gets made.
local function Face(button, name)
  local get = button["Get" .. name .. "Texture"]

  if not get(button) then
    button["Set" .. name .. "Texture"](button, "Interface\\Buttons\\WHITE8X8")
  end

  return get(button) or button:CreateTexture(nil, "BACKGROUND")
end

function UI.Push(parent, text, x, y, width, onClick)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  -- Ebonhold's three pieces would look out behind ours
  for _, side in ipairs({ "Left", "Middle", "Right" }) do
    if type(button[side]) == "table" and button[side].SetAlpha then
      button[side]:SetAlpha(0)
    end
  end

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetDisabledFontObject(UI.OFF)
  button.edge = UI.Edge(button, 1, nil, nil, nil, "OVERLAY")

  -- Words on gold are dark, and so are the g, s and c in them: nobody could read a golden one there.
  local write = button.SetText

  function button:SetText(words)
    if words and (self.look == "main" or self.look == "golden") then
      words = gsub(words, "|c%x%x%x%x%x%x%x%x(%a)|r", "%1")
    end

    write(self, words)
  end

  button:SetText(text)
  Face(button, "Disabled"):SetTexture(0.13, 0.115, 0.11, 0.95)
  Face(button, "Highlight"):SetTexture(1, 0.92, 0.75, 0.16)
  button:SetScript("OnClick", function(self, which)
    -- for a report, in case that something breaks: only the words that it was made with, there's never a name in those
    TP.Step("click", text)
    onClick(self, which)
    TP.Changed()
  end)

  return UI.Look(button, "main")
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

-- the words on it, dark on gold
local function Words(button)
  local dark = button.look == "main" or button.look == "golden"

  button:SetNormalFontObject(dark and (button.big and UI.DARKBIG or UI.DARK) or MooSize.Font(button.big and "GameFontNormal" or "GameFontNormalSmall"))
  button:SetHighlightFontObject(dark and (button.big and UI.DARKBIG or UI.DARK) or MooSize.Font(button.big and "GameFontHighlight" or "GameFontHighlightSmall"))
end

function UI.Look(button, look)
  if button.look == look then
    return button
  end

  local golden, color, edge = look == "golden", unpack(LOOKS[look])

  button.look = look

  for _, name in ipairs({ "Normal", "Pushed" }) do
    local face = Face(button, name)
    local shade = name == "Pushed" and 0.8 or 1

    if golden then
      face:SetTexture(ART .. "Gold")
      face:SetTexCoord(0, 1, 0, 1)
      face:SetVertexColor(shade, shade, shade)
    else
      face:SetTexture(color[1] * shade, color[2] * shade, color[3] * shade, 1)
      face:SetVertexColor(1, 1, 1)
    end
  end

  for _, line in ipairs(button.edge) do
    line:SetTexture(edge[1], edge[2], edge[3], edge[4])
  end

  if golden and not button.rim then
    button.rim = CreateFrame("Frame", nil, button)
    button.rim:SetAllPoints()
    UI.Edge(button.rim, 1, 1, 0.95, 0.72)
  end

  if button.rim then
    UI.Show(button.rim, golden)
  end

  Words(button)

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
  Words(button)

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

-- a small question mark that explains something
function UI.Hint(parent, x, y, title, text)
  local hint = CreateFrame("Button", nil, parent)

  hint:SetPoint("TOPLEFT", x, y)
  hint:SetWidth(13)
  hint:SetHeight(13)
  hint.back = hint:CreateTexture(nil, "BACKGROUND")
  hint.back:SetTexture(R, G, B, 0.35)
  hint.back:SetAllPoints()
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
  head.label = UI.Label(head, "GameFontNormalSmall", 0, -2, width, justify)

  local lit = head:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(R, G, B, 0.2)
  lit:SetAllPoints()
  head:SetScript("OnClick", function()
    onClick()
    TP.Changed()
  end)

  function head:Paint(on)
    self.label:SetText((on and "|cffffffff" or "") .. text)
  end

  return head
end

-- A small box for a whole number in the row of a list. onType(number) while somebody types, onDone() after enter or a click somewhere else
function UI.Cell(parent, x, y, width, digits, onType, onDone)
  local cell = CreateFrame("EditBox", nil, parent)
  local back = cell:CreateTexture(nil, "BACKGROUND")

  cell:SetPoint("TOPLEFT", x, y)
  cell:SetWidth(width)
  cell:SetHeight(15)
  cell:SetAutoFocus(false)
  cell:SetNumeric(true)
  cell:SetMaxLetters(digits)
  cell:SetFontObject(MooSize.Font("ChatFontSmall"))
  cell:SetTextInsets(3, 3, 0, 0)
  cell:SetJustifyH("RIGHT")
  back:SetTexture(0, 0, 0, 0.75)
  back:SetAllPoints()
  UI.Edge(cell, 0.55)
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

-- A flat button for the row of a list. button:Paint(text, look): true is green, for something that's on or done. "chosen" is brown, like the chosen one of several buttons.
-- "main" is gold, and "danger" is red. Without a look it's dark.
local FLAT = { main = { 0.93, 0.68, 0.24 }, danger = { 0.42, 0.07, 0.05 }, chosen = { 0.5, 0.29, 0.09 } }

function UI.Flat(parent, x, y, width, onClick)
  local button = CreateFrame("Button", nil, parent)

  button:SetPoint("TOPLEFT", x, y)
  button:SetWidth(width)
  button:SetHeight(15)
  button.back = button:CreateTexture(nil, "BACKGROUND")
  button.back:SetAllPoints()
  UI.Edge(button, 0.6)
  button.label = UI.Label(button, "GameFontHighlightSmall", 1, -2, width - 2, "CENTER")

  local lit = button:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(R, G, B, 0.3)
  lit:SetAllPoints()
  button:SetScript("OnClick", function(self)
    onClick(self)
    TP.Changed()
  end)

  function button:Paint(text, look)
    self.label:SetText(text)

    local color = FLAT[look] or look and { 0.1, 0.42, 0.16 } or { 0.19, 0.145, 0.12 }

    self.back:SetTexture(color[1], color[2], color[3], 0.95)
    self.label:SetTextColor(look == "main" and 0.16 or 1, look == "main" and 0.07 or 1, look == "main" and 0.02 or 1)
    self.label:SetShadowColor(0, 0, 0, look == "main" and 0 or 1)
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

  -- a button that's off has no bright edge
  for _, line in ipairs(button.look and button.edge or {}) do
    line:SetAlpha(on and 1 or 0.35)
  end

  if button.rim then
    UI.Show(button.rim, on and button.look == "golden")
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
  box:SetFontObject(MooSize.Font("ChatFontSmall"))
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
  note:SetFontObject(MooSize.Font("ChatFontSmall"))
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
  local tick = Named("CheckButton", parent, round and "UIRadioButtonTemplate" or "UICheckButtonTemplate")
  local size = round and 16 or 22

  tick:SetWidth(size)
  tick:SetHeight(size)
  tick:SetPoint("TOPLEFT", x, y)
  tick:SetHitRectInsets(0, -width, 0, 0)
  tick.label = MooSize.Text(tick, "GameFontHighlightSmall")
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
  frame.square = UI.Icon(frame, x, y, 16)
  frame.square:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
  frame.tick = frame:CreateTexture(nil, "OVERLAY")
  frame.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  frame.tick:SetPoint("TOPLEFT", x - 1, y + 1)
  frame.tick:SetWidth(18)
  frame.tick:SetHeight(18)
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
-- row.text[2], ... and row.icon. onClick(item, which) when somebody clicks one. An item with a link shows its tooltip, and its note below that. One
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

  bar:SetPoint("TOPRIGHT", -2, 0)
  bar:SetWidth(12)
  bar:SetHeight(count * height)
  bar:SetOrientation("VERTICAL")
  bar:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
  bar:GetThumbTexture():SetTexCoord(0.2, 0.8, 0.125, 0.875)
  bar:GetThumbTexture():SetWidth(18)
  bar:GetThumbTexture():SetHeight(24)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(1, 1)
  bar:SetValue(1)

  local groove = bar:CreateTexture(nil, "BACKGROUND")

  groove:SetTexture(0, 0, 0, 0.4)
  groove:SetAllPoints()

  local function Draw()
    local long = #list.items > count

    for index, row in ipairs(list.rows) do
      local item = index <= count and list.items[list.first + index - 1] or nil

      row.item = item
      UI.Show(row, item)

      if item then
        row:SetWidth(long and width - 18 or width - 2)
        UI.Show(row.chosen, list.selected ~= nil and list.selected == item)
        UI.Show(row.mark, list.selected ~= nil and list.selected == item)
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

    if index % 2 == 0 then
      local stripe = row:CreateTexture(nil, "BACKGROUND")

      stripe:SetTexture(1, 1, 1, 0.035)
      stripe:SetAllPoints()
    end

    -- the picked one: a bright bar at the left like in the menu, and only a bit of light behind the words, or red ones can't be read on it
    row.chosen = row:CreateTexture(nil, "BORDER")
    row.chosen:SetTexture(R, G, B, 0.17)
    row.chosen:SetAllPoints()
    row.mark = row:CreateTexture(nil, "OVERLAY")
    row.mark:SetTexture(1, 0.98, 0.9, 1)
    row.mark:SetPoint("TOPLEFT")
    row.mark:SetPoint("BOTTOMLEFT")
    row.mark:SetWidth(2)

    local lit = row:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(R, G, B, 0.16)
    lit:SetAllPoints()
    row.icon = UI.Icon(row, 3, -(height - 16) / 2, 16)

    for number, column in ipairs(columns) do
      local text = UI.Label(row, column[4] or "GameFontHighlightSmall", column[1], column[5] or -(height - 11) / 2, column[2], column[3])

      -- one line each, what is longer gets cut off
      text:SetHeight(12)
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
      bar:SetHeight(rows * height)
      self:Set(self.items)
    end
  end

  -- shows these items. The place in the list stays as long as it is one.
  function list:Set(items, fromStart)
    self.items = items
    self.first = fromStart and 1 or max(1, min(self.first, #items - count + 1))

    local place = self.first

    bar:SetMinMaxValues(1, max(1, #items - count + 1))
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

-- one of several buttons of which only one is on. button:Paint(on)
local function Option(parent, onClick)
  local button = CreateFrame("Button", nil, parent)

  button:SetHeight(20)
  button.back = button:CreateTexture(nil, "BACKGROUND")
  button.back:SetAllPoints()
  UI.Edge(button, 0.45)
  button.label = UI.Label(button, "GameFontHighlightSmall", 2, -5, 10, "CENTER")

  local lit = button:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(R, G, B, 0.2)
  lit:SetAllPoints()
  button:SetScript("OnClick", function(self)
    onClick(self.value)
    TP.Changed()
  end)

  -- option: { value, text, width }
  function button:Put(option, x, y)
    self.value = option[1]
    self.label:SetText(option[2])
    self.label:SetWidth(option[3] - 4)
    self:SetWidth(option[3])
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", x, y)
  end

  function button:Paint(on)
    self.back:SetTexture(on and 0.45 or 0.08, on and 0.26 or 0.07, on and 0.08 or 0.07, on and 1 or 0.92)
  end

  return button
end

-- A row of buttons of which one is on. options: { value, text, width }, ...
function UI.Choice(parent, x, y, options, get, set)
  local choice, at = { buttons = {} }, x

  for index, option in ipairs(options) do
    local button = Option(parent, set)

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
function UI.Chips(parent, x, y, width, set)
  local chips = { buttons = {} }

  function chips:Set(options, value)
    local at, low = x, y

    for index = 1, max(#options, #self.buttons) do
      local option, button = options[index], self.buttons[index]

      if option and not button then
        button = Option(parent, set)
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

-- a bar that fills up
function UI.Progress(parent, x, y, width)
  local bar = CreateFrame("StatusBar", nil, parent)

  bar:SetPoint("TOPLEFT", x, y)
  bar:SetWidth(width)
  bar:SetHeight(12)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  bar:SetStatusBarColor(0.95, 0.55, 0.15)
  bar:SetMinMaxValues(0, 1)

  local back = bar:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0, 0, 0, 0.6)
  back:SetAllPoints()
  UI.Edge(bar, 0.4)

  return bar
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
function UI.Ask(title, text, yes, run, no, about, other)
  local ask = type(title) == "table" and title or { title, title }
  local known = ask[1] and UI.Unasked()[ask[1]]

  title = ask[2]

  if known == "yes" then
    return run()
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

    local back = question:CreateTexture(nil, "BACKGROUND")

    back:SetTexture(0.075, 0.06, 0.09, 1)
    back:SetAllPoints()
    UI.Edge(question, 0.9)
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
        UI.Unasked()[question.ask[1]] = "yes"
      end

      question.run()
    end)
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
  question.never:SetChecked(false)
  UI.Show(question.never, ask[1])
  UI.Tip(question.never, "Never ask this again", format(ask.offer and "Your answer counts from then on, whichever button you click. " or "With \"%s\" it's always done from then on, right after your click. ", yes)
    .. "The settings have a button that brings all questions back.")
  question.title:SetText(title)
  question.text:SetText(text)
  question.yes:SetText(yes)
  question.no:SetText(no or "Cancel")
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
