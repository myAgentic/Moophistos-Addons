-- Windows that everybody can make as big as he likes, the same in all of Moophisto's addons: pull at the corner, and all of the window grows or shrinks, the words in it, too. The mouse wheel over the corner does
-- it in small steps, and a right-click brings the normal size back.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each addon that needs it, and the newest one does the work.
--
-- MooSize.Window(window, options) for a window that's there already, before it gets its place. options: { get() = the size that somebody has given it, in percent, or nil, set(percent or nil) keeps that,
-- all() = the size of windows that have none of their own, 100 without that, base = how big 100% really is, 1 without that, low() = the smallest size that's allowed right now, full(window) = its width and
-- height when it isn't folded up,
-- held(window) = it hangs at something else right now, so it doesn't move, after(window, done) = it has another size, and done is true when that's final: time to keep its place, speak(text) = the text in the
-- language that somebody has picked }
-- MooSize.Corner(window, parent, grip) puts the corner on it. grip: a button for that, when there is one already.
-- MooSize.K(frame) = how big it is, next to the units of the screen. MooSize.Rect(frame) = its left, lower, right and upper edge in those.
-- MooSize.Fit(window) after its limits have changed. MooSize.Refresh() after the size of all windows has changed.
-- MooSize.Inside(x, y) = the same place, or the nearest one that's still on the screen.
-- MooSize.Font(name) = our copy of one of the game's fonts, MooSize.Text(parent, name, layer) = a line of words in it.
-- MooSize.Frame(...) = CreateFrame(...), but always in front of its parent. MooSize.Under(frame, parent) = SetParent, the same way. MooSize.Lift(frame, level) = at least as high as that.

local VERSION = 3

local old = _G.MooSize

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local floor, max, min = math.floor, math.max, math.min
local format, pairs = string.format, pairs

local LOW, HIGH = 50, 250               -- in percent
local STEP = 5                          -- for one turn of the wheel
local NEAR = 3                          -- so close to 100 it jumps there
local GRIP, DOT = 13, 2                 -- the corner, and one of the six dots in it

local Size = type(old) == "table" and old or {}

Size.version = VERSION
Size.windows = type(Size.windows) == "table" and Size.windows or {}
_G.MooSize = Size

local pulled                            -- { window, left, top, wide, high, far, percent } while somebody pulls at a corner

-- Letters that nobody else changes. ElvUI for example gives all of the game's fonts another look and another size, and then words that fit before run out of their boxes. So what we need is copied while the game
-- loads, before anybody gets to it, and at the size that the game has it in.

local FONTS = { GameFontNormal = 12, GameFontHighlight = 12, GameFontNormalSmall = 10, GameFontHighlightSmall = 10, GameFontDisableSmall = 10, GameFontNormalLarge = 16, GameFontHighlightLarge = 16,
  ChatFontNormal = 14, ChatFontSmall = 12, NumberFontNormalSmall = 12 }

Size.fonts = type(Size.fonts) == "table" and Size.fonts or {}

for name, high in pairs(FONTS) do
  local base = _G[name]
  local file, _, flags

  if type(base) == "table" and base.GetFont and not Size.fonts[name] then
    file, _, flags = base:GetFont()
  end

  if file then
    local font = CreateFont("Moo" .. name)

    font:SetFontObject(base)
    font:SetFont(file, high, flags or "")
    font:SetTextColor(base:GetTextColor())
    font:SetShadowColor(base:GetShadowColor())
    font:SetShadowOffset(base:GetShadowOffset())
    Size.fonts[name] = font:GetFont() and font or nil
  end
end

function Size.Font(name)
  return Size.fonts[name] or _G[name] or name
end

function Size.Text(parent, name, layer)
  local text = parent:CreateFontString(nil, layer or "OVERLAY", name)

  if Size.fonts[name] then
    text:SetFontObject(Size.fonts[name])
  end

  return text
end

-- The game never lifts a frame by more than 128 levels at once, and a new one begins at zero. A window that has come to the front many times is higher than that, so whatever was made in it after that lay behind
-- its background, and the page looked empty. Here everything goes up as often as it takes.
function Size.Lift(frame, level)
  local parent = frame:GetParent()

  level = level or parent and parent:GetFrameLevel() + 1

  if not level or frame:GetFrameLevel() >= level or InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
    return
  end

  for _ = 1, 9 do
    frame:SetFrameLevel(level)

    if frame:GetFrameLevel() >= level then
      return
    end
  end
end

function Size.Frame(kind, name, parent, ...)
  local frame = CreateFrame(kind, name, parent, ...)

  if parent then
    Size.Lift(frame)
  end

  return frame
end

function Size.Under(frame, parent)
  frame:SetParent(parent)
  Size.Lift(frame)
end

function Size.K(frame)
  return frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

-- The screen can be smaller than it was when somebody has put a window there, after a change of the size of the whole interface
function Size.Inside(x, y)
  return max(0, min(x, UIParent:GetWidth())), max(0, min(y, UIParent:GetHeight()))
end

function Size.Rect(frame)
  local left, low, right, top = frame:GetLeft(), frame:GetBottom(), frame:GetRight(), frame:GetTop()

  if left and low and right and top then
    local k = Size.K(frame)

    return left * k, low * k, right * k, top * k
  end
end

-- where the mouse is, in the units of the screen
local function Mouse()
  local x, y = GetCursorPosition()
  local k = UIParent:GetEffectiveScale()

  return x / k, y / k
end

local function Full(window, one)
  if one.full then
    return one.full(window)
  elseif window.folded and window.open then
    return window.open[1], window.open[2]
  end

  return window:GetWidth(), window:GetHeight()
end

-- what it should be: its own size, or else the one that all have
local function Wanted(one)
  return one.get and tonumber((one.get())) or one.all and tonumber((one.all())) or 100
end

-- how big it is right now, in percent
function Size.Of(window)
  local one = Size.windows[window]

  return one and window:GetScale() / (one.base or 1) * 100 or 100
end

-- Gives it another size. x, y: this point of the screen stays where it is on the window, and the window stays on the screen.
local function Apply(window, percent, x, y)
  local one = Size.windows[window]
  local base = one.base or 1
  local wide, high = Full(window, one)
  local all, tall = UIParent:GetWidth(), UIParent:GetHeight()
  local left, _, _, top = Size.Rect(window)
  local before = Size.K(window)

  percent = min(HIGH, percent)

  if all > 0 and tall > 0 and wide > 0 and high > 0 then
    percent = min(percent, all / wide / base * 100, tall / high / base * 100)
  end

  percent = max(one.low and one.low() or LOW, percent)
  window:SetScale(base * percent / 100)

  if left and x and not (one.held and one.held(window)) then
    local k = Size.K(window)

    wide, high = window:GetWidth() * k, window:GetHeight() * k
    left = max(0, min(x - (x - left) * k / before, all - wide))
    top = min(tall, max(y + (top - y) * k / before, high))
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / k, top / k)
  end

  return percent
end

local function Done(window, final)
  local one = Size.windows[window]

  if one.after then
    one.after(window, final or false)
  end
end

local function Round(percent)
  percent = floor(percent + 0.5)

  return percent > 100 - NEAR and percent < 100 + NEAR and 100 or percent
end

function Size.Window(window, options)
  Size.windows[window] = options
  Apply(window, Wanted(options))
end

function Size.Fit(window)
  Apply(window, Wanted(Size.windows[window]))
end

-- one more step, bigger or smaller, around the mouse
function Size.Step(window, steps)
  local one = Size.windows[window]
  local percent = Apply(window, (floor(Size.Of(window) / STEP + 0.5) + steps) * STEP, Mouse())

  one.set(Round(percent))
  Done(window, true)
end

-- the normal size, or the one that all have
function Size.Reset(window)
  local one = Size.windows[window]

  one.set(nil)
  Apply(window, Wanted(one), Mouse())
  Done(window, true)
end

function Size.Refresh()
  local x, y = Mouse()

  for window, one in pairs(Size.windows) do
    local percent = Wanted(one)

    if floor(Size.Of(window) + 0.5) ~= floor(percent + 0.5) then
      local left, low, right, top = Size.Rect(window)

      -- the one with the button that you've clicked stays under your mouse, and all others where their middle is
      if left and window:IsVisible() and x > left and x < right and y > low and y < top then
        Apply(window, percent, x, y)
      elseif left then
        Apply(window, percent, (left + right) / 2, (low + top) / 2)
      else
        Apply(window, percent)
      end

      Done(window, true)
    end
  end
end

local driver = CreateFrame("Frame")

driver:Hide()

function Size.Pull(window)
  local left, _, _, top = Size.Rect(window)
  local x, y = Mouse()

  if left then
    local wide, high = window:GetWidth(), window:GetHeight()

    pulled = { window = window, left = left, top = top, wide = wide, high = high, far = max(0.1, (x - left) / wide + (top - y) / high), percent = Size.Of(window) }
    driver:Show()
  end
end

function Size.Let()
  local one = pulled

  pulled = nil
  driver:Hide()

  if one and one.now then
    Size.windows[one.window].set(one.now)
    Done(one.window, true)
  end
end

driver:SetScript("OnUpdate", function()
  local x, y = Mouse()

  if not pulled or not pulled.window:IsVisible() then
    Size.Let()
    return
  end

  local far = (x - pulled.left) / pulled.wide + (pulled.top - y) / pulled.high
  local percent = Round(pulled.percent * max(0, far) / pulled.far)

  if percent ~= (pulled.now or Round(pulled.percent)) then
    pulled.now = Round(Apply(pulled.window, percent, pulled.left, pulled.top))
    Done(pulled.window)

    if GameTooltip:IsOwned(pulled.grip or UIParent) then
      GameTooltip:SetText(format("%d%%", pulled.now), 1, 0.82, 0.4)
      GameTooltip:Show()
    end
  end
end)

-- six dots in the lower right corner
local function Dots(parent)
  local grip = Size.Frame("Button", nil, parent)

  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetWidth(GRIP)
  grip:SetHeight(GRIP)
  grip:SetFrameLevel(parent:GetFrameLevel() + 20)

  for line = 0, 2 do
    for place = 0, 2 - line do
      local dot = grip:CreateTexture(nil, "ARTWORK")

      dot:SetTexture(0.98, 0.72, 0.36, 0.85)
      dot:SetWidth(DOT)
      dot:SetHeight(DOT)
      dot:SetPoint("BOTTOMRIGHT", -1 - place * 2 * DOT, 1 + line * 2 * DOT)
    end
  end

  return grip
end

function Size.Corner(window, parent, grip)
  local one = Size.windows[window]
  local speak = one.speak or function(text) return text end

  grip = grip or Dots(parent or window)

  local function Tip()
    GameTooltip:SetOwner(grip, "ANCHOR_RIGHT")
    GameTooltip:SetText(speak("Size") .. ": " .. format("%d%%", floor(Size.Of(window) + 0.5)), 1, 0.82, 0.4)
    GameTooltip:AddLine(speak(one.words or "Pull here to make this window bigger or smaller, or turn the mouse wheel. Right-click: its normal size."), 0.9, 0.86, 0.8, 1)
    GameTooltip:Show()
  end

  grip:RegisterForClicks("RightButtonUp")
  grip:EnableMouseWheel(true)
  grip:SetScript("OnEnter", Tip)
  grip:SetScript("OnLeave", function()
    if not pulled then
      GameTooltip:Hide()
    end
  end)
  grip:SetScript("OnMouseDown", function(_, which)
    if which == "LeftButton" then
      Size.Pull(window)

      if pulled then
        pulled.grip = grip
      end
    end
  end)
  grip:SetScript("OnMouseUp", function(self, which)
    if which == "LeftButton" and pulled then
      Size.Let()

      if not MouseIsOver(self) then
        GameTooltip:Hide()
      end
    end
  end)
  grip:SetScript("OnMouseWheel", function(_, steps)
    Size.Step(window, steps)
    Tip()
  end)
  grip:SetScript("OnClick", function()
    Size.Reset(window)
    Tip()
  end)
  window.corner = grip

  return grip
end
