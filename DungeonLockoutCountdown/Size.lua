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
-- MooSize.Front(window) = in front of all others, with everything that's in it. A window that opens or that somebody clicks into gets there by itself.

local VERSION = 7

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
Size.tops = type(Size.tops) == "table" and Size.tops or {}               -- all frames of ours that hang at nothing else
Size.raises = type(Size.raises) == "table" and Size.raises or {}         -- and how the game lifts each of them
_G.MooSize = Size

local pulled                            -- { window, left, top, wide, high, far, percent } while somebody pulls at a corner

-- Letters that nobody else changes. ElvUI for example gives all of the game's fonts another look and another size, and then words that fit before run out of their boxes. So what we need is copied while the game
-- loads, before anybody gets to it, and at the size that the game has it in.

--
-- They are Arial Narrow, which every game has. Without serifs and a little narrower than the game's usual letters, so they can be one size larger in the same room, and small ones are sharper.
local LETTERS = "Fonts\\ARIALN.TTF"
local FONTS = { GameFontNormal = 13, GameFontHighlight = 13, GameFontNormalSmall = 11, GameFontHighlightSmall = 11, GameFontDisableSmall = 11, GameFontNormalLarge = 17, GameFontHighlightLarge = 17,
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
    font:SetFont(LETTERS, high, flags or "")

    -- a game without it keeps its own
    if not font:GetFont() then
      font:SetFont(file, high - 1, flags or "")
    end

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

  for _ = 1, 99 do
    frame:SetFrameLevel(level)

    if frame:GetFrameLevel() >= level then
      return
    end
  end
end

-- "To the front" for one of ours means in front of everything, see below, and not only as far as the game lifts it
local function Lifts(frame)
  if not Size.raises[frame] then
    Size.raises[frame] = frame.Raise
    frame.Raise = Size.Front
  end
end

-- Which of ours are on the screen right now. A tiny piece in each window says so, because a window can get another "OnShow" of its own at any time. That way nobody has to ask all of them again and
-- again: Size.up has those that are there, and Size.awake says that there's something to do for whoever looks after them, see below.
Size.up = type(Size.up) == "table" and Size.up or {}
Size.bells = type(Size.bells) == "table" and Size.bells or {}
Size.awake = true

local function Bell(window)
  if Size.bells[window] then
    return
  end

  local bell = CreateFrame("Frame", nil, window)

  bell:SetWidth(1)
  bell:SetHeight(1)
  bell:SetPoint("TOPLEFT")
  bell:SetScript("OnShow", function()
    Size.up[window], Size.awake = true, true
  end)
  bell:SetScript("OnHide", function()
    Size.up[window] = nil
  end)
  Size.bells[window] = bell
  Size.up[window], Size.awake = window:IsVisible() and true or nil, true
end

-- those that an older version of this file has made
for index = 1, 2 do
  for window in pairs(index == 1 and Size.windows or Size.tops) do
    Bell(window)
  end
end

function Size.Frame(kind, name, parent, ...)
  local frame = CreateFrame(kind, name, parent, ...)

  if parent == UIParent then
    Size.tops[frame] = true
    Lifts(frame)
    Bell(frame)
  end

  if parent then
    Size.Lift(frame)
  end

  return _G.MooSkin and MooSkin.Dress(frame, (...)) or frame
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
  Bell(window)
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

      if MooSkin then
        MooSkin.Fill(dot, "faint")
      else
        dot:SetTexture(0.55, 0.55, 0.6, 0.85)
      end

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

-- In front. A window is many frames, each with a level of its own in its layer, and the game lifts a window by 128 of those at the most when it opens or when somebody clicks into it, and only when
-- something lies on it. With several windows on the screen, or one of Ebonhold's, which begin at level 100, it ends up in the middle of another one, and that one's words come through its background. Some of
-- the game's own windows are in two layers at once, too, like the one for your character with the places for its gear.
--
-- So here each of our windows gets levels that no other one has. They're in the layer HIGH, above everything there that isn't ours. When somebody opens or clicks another window that lies on one of ours, ours
-- step back into the layer below, and one of the game's comes up from there for as long as it's open. Nothing else about other people's windows is changed, because their code counts on their levels.

local FRONT, BACK = "HIGH", "MEDIUM"
local RANK = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local GAP = 20                          -- so many levels stay free between two windows, for what's made in the lower one later
local FAR = 200                         -- nothing in a window is that far above what it's in
local WIDE, TALL = 200, 150             -- whatever is smaller isn't a window

-- windows that neither Escape nor the game's own list knows, and those that are left alone: the world map puts its marks at fixed levels, and the loot comes and goes in a moment
local MORE = { "CollectionsJournal", "EbonholdExtractionFrame", "EbonholdCallboardFrame", "TradeSkillFrame" }
local ALONE = { WorldMapFrame = true, LootFrame = true, CinematicFrame = true, UIParent = true, WorldFrame = true }

for index = 1, 13 do
  MORE[#MORE + 1] = "ContainerFrame" .. index
end

local home = {}                         -- ours that have stepped back, and where they belong
local whole = {}                        -- those of the game that are in one layer for now: what in them had one of its own, { piece, layer, how far above the window }
local holding = {}                      -- other people's windows that are in front of ours right now
local pair = {}                         -- those of the game that lie on each other right now, see Both
local stuck = {}                        -- those in two layers that nobody may touch right now, because there's a fight
local order, turn = {}, 0               -- which of ours came to the front when
local given = {}                        -- the level that each of ours has got here
local there = {}                        -- which windows can be seen
local first                             -- ours that's in front of the others
local ours, held, pressed = false, false, nil
local came, count = {}, 0               -- what has just come up

-- the game lets nobody move a window with protected buttons in it while there's a fight
local function Can(frame)
  return not (InCombatLockdown() and frame.IsProtected and frame:IsProtected())
end

local function Seen(frame)
  return frame:IsVisible() and frame:GetEffectiveAlpha() > 0.1
end

-- the level of a window, and everything in it goes along
local function Put(frame, level)
  for _ = 1, 99 do
    if frame:GetFrameLevel() == level then
      return
    end

    frame:SetFrameLevel(level)
  end
end

local function Mine(frame)
  return Size.windows[frame] or Size.tops[frame]
end

-- one of ours that this is about: its place is the front layer, also when it has stepped back
local function Managed(frame)
  local layer = Mine(frame) and frame:GetFrameStrata()

  return layer == FRONT or layer == BACK and home[frame] ~= nil
end

-- it hangs at somebody else's window right now, like at the auction house, so it's in front of that one
local function Held(window)
  local one = Size.windows[window]

  return type(one) == "table" and one.held and one.held(window)
end

-- everything in a window that has another layer than what it's in, from the outside to the inside
local function Pieces(frame, list)
  local layer = frame:GetFrameStrata()

  for _, kid in ipairs({ frame:GetChildren() }) do
    if kid:GetFrameStrata() ~= layer then
      list[#list + 1] = { kid, kid:GetFrameStrata() }
    end

    Pieces(kid, list)
  end

  return list
end

-- Another layer for one of our windows. The game puts everything in it there, too, so what had one of its own gets that again: what was behind it stays behind it.
local function Layer(window, layer)
  local by = RANK[layer] - RANK[window:GetFrameStrata()]

  if by == 0 then
    return
  end

  local list = Pieces(window, {})
  local own = RANK[window:GetFrameStrata()]

  window:SetFrameStrata(layer)

  for _, one in ipairs(list) do
    local rank = RANK[one[2]] or own

    if rank <= own then
      rank = max(1, rank + by)

      for name, place in pairs(RANK) do
        if place == rank then
          one[2] = name
        end
      end
    end

    one[1]:SetFrameStrata(one[2])
  end
end

-- the highest level in a window of all pieces in it that belong to its own layer or one below that, and the lowest of those in the front layer
local function Span(frame, top, low)
  if RANK[frame:GetFrameStrata()] <= RANK[BACK] then
    top = max(top, frame:GetFrameLevel())
  elseif frame:GetFrameStrata() == FRONT then
    low = min(low, frame:GetFrameLevel())
  end

  for _, kid in ipairs({ frame:GetChildren() }) do
    top, low = Span(kid, top, low)
  end

  return top, low
end

-- One of the game's windows in one piece. What was in front of the rest of it by its layer, like the places for the gear, is that by its level for now, and what was behind it is one level below the rest. Then
-- nothing of it can come through one of ours, whichever of the two is in front. Returns false when that can't be done right now.
local function Whole(frame)
  if whole[frame] then
    return true
  end

  local list, some = Pieces(frame, {}), false

  for _, one in ipairs(list) do
    some = some or RANK[one[2]] <= RANK[FRONT]
  end

  if not Can(frame) then
    return not some
  elseif frame:GetFrameLevel() < 1 then
    frame:SetFrameLevel(1)
  end

  local top, low = Span(frame, 0, 1e6)
  local level = frame:GetFrameLevel()

  list.level, whole[frame] = level, list

  for _, one in ipairs(list) do
    one[3] = one[1]:GetFrameLevel() - level
  end

  for _, one in ipairs(list) do
    local piece, layer = one[1], one[2]

    piece:SetFrameStrata(RANK[layer] > RANK[FRONT] and layer or BACK)

    if RANK[layer] <= RANK[FRONT] then
      Put(piece, layer == FRONT and level + one[3] + max(0, top + 1 - low) or max(0, level - 1))
    end
  end

  return true
end

-- into the front layer with all of it
local function Lend(frame)
  frame:SetFrameStrata(FRONT)

  for _, one in ipairs(whole[frame]) do
    if RANK[one[2]] > RANK[FRONT] then
      one[1]:SetFrameStrata(one[2])
    end
  end
end

-- as the game had it
local function Return(frame)
  local list = whole[frame]

  whole[frame] = nil
  frame:SetFrameStrata(BACK)
  Put(frame, list.level)

  for _, one in ipairs(list) do
    one[1]:SetFrameStrata(one[2])
    Put(one[1], max(0, frame:GetFrameLevel() + one[3]))
  end
end

-- The highest level in one of our windows, with what can't be seen in it right now: that can come up at any time. When the game closes gaps between levels it only does so for what one can see, and so the
-- rest ends up higher and higher above its window. What has come too far goes back down together.
local function Top(frame, layer)
  local level, top, far = frame:GetFrameLevel(), frame:GetFrameLevel(), nil

  if frame:GetNumChildren() == 0 then
    return top
  end

  local kids = { frame:GetChildren() }

  for _, kid in ipairs(kids) do
    if kid:GetFrameStrata() == layer and kid:GetFrameLevel() - level > FAR then
      far = min(far or 1e6, kid:GetFrameLevel())
    end
  end

  for _, kid in ipairs(kids) do
    if kid:GetFrameStrata() == layer then
      if far and kid:GetFrameLevel() >= far then
        Put(kid, kid:GetFrameLevel() - far + level + GAP)
      end

      top = max(top, Top(kid, layer))
    end
  end

  return top
end

-- Levels for all of ours, in both layers: above everything there that isn't ours, one after the other, and the one that came to the front last above all
local function Arrange()
  local owner, lists, rest = {}, { [FRONT] = {}, [BACK] = {} }, { [FRONT] = 0, [BACK] = 0 }

  local function Whose(frame)
    local one = owner[frame]

    if one == nil then
      local parent = frame:GetParent()

      one = parent and parent ~= UIParent and Whose(parent) or Managed(frame) and frame or false
      owner[frame] = one
    end

    return one
  end

  local frame = EnumerateFrames()

  while frame do
    local layer = frame:IsVisible() and frame:GetFrameStrata()
    local list = layer and lists[layer]

    if list then
      local level, window = frame:GetFrameLevel(), Whose(frame)

      if window and window:GetFrameStrata() == layer then
        local one = list[window]

        if not one then
          one = { window = window, low = level }
          list[window], list[#list + 1] = one, one
        end

        one.low = min(one.low, level)
      else
        rest[layer] = max(rest[layer], level)
      end
    end

    frame = EnumerateFrames(frame)
  end

  for layer, list in pairs(lists) do
    local at = rest[layer]

    table.sort(list, function(a, b)
      if (order[a.window] or 0) ~= (order[b.window] or 0) then
        return (order[a.window] or 0) < (order[b.window] or 0)
      end

      return a.low < b.low
    end)

    for _, one in ipairs(list) do
      local window = one.window

      if at + 1 ~= one.low and Can(window) then
        Put(window, max(0, window:GetFrameLevel() + at + 1 - one.low))
      end

      given[window] = window:GetFrameLevel()
      at = max(at, Can(window) and Top(window, layer) or given[window]) + GAP
    end
  end
end

-- out of the layer that it has stepped back into. Somebody else can have put it elsewhere in the meantime.
local function Home(window)
  home[window] = nil

  if window:GetFrameStrata() == BACK then
    Layer(window, FRONT)
  end
end

-- one of ours comes to the front
local function Pull(window)
  turn = turn + 1
  order[window], first = turn, window

  if home[window] and Can(window) then
    Home(window)
  end

  Arrange()
end

-- nobody else is in front of ours any more
local function Back()
  local some = false

  for window in pairs(home) do
    if Can(window) then
      Home(window)
      some = true
    end
  end

  if some then
    Arrange()
  end
end

local function Touch(one, two)
  local left, low, right, top = Size.Rect(one)
  local a, b, c, d = Size.Rect(two)

  return left and a and a < right and c > left and b < top and d > low and true or false
end

-- does it lie on one of ours that's in this layer?
local function Over(frame, layer)
  for index = 1, 2 do
    for window in pairs(index == 1 and Size.windows or Size.tops) do
      if window:IsVisible() and window:GetFrameStrata() == layer and Managed(window) and not Held(window) and Touch(frame, window) then
        return true
      end
    end
  end

  return false
end

-- does one of ours lie on a window in two layers that nobody may touch? Its pieces in the front layer would shine through as soon as ours steps back.
local function Pinned(window)
  for frame in pairs(stuck) do
    if Touch(frame, window) then
      return true
    end
  end

  return false
end

-- Somebody else's window has come up, or somebody has clicked into it. When it lies on one of ours it comes to the front, and ours step back.
local function Push(frame)
  local over = Over(frame, FRONT)

  if not over and not Over(frame, BACK) then
    return
  elseif frame:GetFrameStrata() == BACK then
    stuck[frame] = not Whole(frame) or nil

    if Can(frame) then
      Lend(frame)
    end
  end

  -- it can't come up right now, so ours stay in front of it, and nothing of it shines through
  if frame:GetFrameStrata() ~= FRONT then
    for window in pairs(home) do
      if stuck[frame] and window:IsVisible() and Touch(frame, window) and Can(window) then
        Home(window)
      end
    end

    Arrange()
    return
  end

  holding[frame] = true

  for index = 1, over and 2 or 0 do
    for window in pairs(index == 1 and Size.windows or Size.tops) do
      if not home[window] and window:IsVisible() and Managed(window) and not Held(window) and Can(window) and not Pinned(window) then
        home[window] = FRONT
        Layer(window, BACK)
      end
    end
  end

  -- in front of the others that aren't ours, too, 128 levels at a time. Not above those of ours that couldn't step back, or the two would climb over each other again and again.
  for _ = 1, Can(frame) and not Over(frame, FRONT) and 20 or 0 do
    local level = frame:GetFrameLevel()

    frame:Raise()

    if frame:GetFrameLevel() <= level then
      break
    end
  end

  -- what's behind it is one level lower
  if whole[frame] and Can(frame) then
    Put(frame, frame:GetFrameLevel() + 1)
  end

  Arrange()
end

-- is it somebody else's window, in one of the two layers?
local function Theirs(frame, known)
  local layer = frame:GetFrameStrata()

  if layer ~= FRONT and layer ~= BACK or Mine(frame) or ALONE[frame:GetName() or ""] then
    return false
  end

  return known or frame.IsToplevel and frame:IsToplevel() and frame:GetWidth() * Size.K(frame) >= WIDE and frame:GetHeight() * Size.K(frame) >= TALL
end

local function Known(name)
  if not name then
    return false
  elseif UIPanelWindows and UIPanelWindows[name] then
    return UIPanelWindows[name].area ~= "full"
  end

  for index = 1, #UISpecialFrames + #MORE do
    if (UISpecialFrames[index] or MORE[index - #UISpecialFrames]) == name then
      return true
    end
  end

  return false
end

-- one of those that the game or Escape know by name: has it just come up?
local function Look(frame, before)
  if type(frame) ~= "table" or type(frame.IsVisible) ~= "function" or Mine(frame) then
    return
  end

  local on = frame:IsVisible() and Seen(frame) or false

  if on and not there[frame] and Theirs(frame, true) then
    if frame:GetFrameStrata() == BACK then
      stuck[frame] = not Whole(frame) or nil
    end

    -- what was there before ours stays behind it
    if before then
      count = count + 1
      came[count] = frame
    end
  end

  there[frame] = on
end

-- what the mouse is in: one of ours, or somebody else's window, and the outermost frame around it
local function Under()
  local frame, mine, theirs, outer = GetMouseFocus(), nil, nil, nil

  while type(frame) == "table" and frame ~= UIParent and frame ~= WorldFrame and frame.GetParent do
    if Mine(frame) then
      mine = frame
    elseif Theirs(frame, Known(frame:GetName())) then
      theirs = frame
    end

    outer, frame = frame, frame:GetParent()
  end

  return mine, theirs, outer
end

function Size.Front(window)
  if Managed(window) and window:IsVisible() then
    Pull(window)
  else
    (Size.raises[window] or window.Raise)(window)
  end
end

-- The game's windows, and those that Escape closes. The list is made again once a second and with every addon that the game loads, because some of them only come then, like the auction house. What
-- there's no window for yet is looked for every time.
local panels, lacking, panelsAt, special = {}, {}, -9, 0

local function Add(name)
  if _G[name] then
    panels[#panels + 1] = _G[name]
  else
    lacking[#lacking + 1] = name
  end
end

local function Panels()
  if GetTime() - panelsAt < 1 and #UISpecialFrames == special then
    for index = #lacking, 1, -1 do
      if _G[lacking[index]] then
        panels[#panels + 1] = _G[table.remove(lacking, index)]
      end
    end

    return panels
  end

  panelsAt, special, panels, lacking = GetTime(), #UISpecialFrames, {}, {}

  for name, how in pairs(UIPanelWindows or {}) do
    if type(how) == "table" and how.area ~= "full" then
      Add(name)
    end
  end

  for index = 1, #UISpecialFrames + #MORE do
    Add(UISpecialFrames[index] or MORE[index - #UISpecialFrames])
  end

  return panels
end

local lastLook = -9

local function Watch()
  -- With none of ours on the screen there's nothing to look after. Once a second it has a look anyway, for one that has changed its layer.
  if not Size.awake and GetTime() - lastLook < 1 then
    return
  end

  lastLook, Size.awake = GetTime(), true

  local before, mine = ours, nil

  ours = false

  for window in pairs(Size.up) do
    -- it says so itself, but whoever hides it in a way that it doesn't hear of may not leave it here
    local on = window:IsVisible() and Managed(window) and true or false

    if on and not there[window] then
      mine = window
    end

    there[window] = on
    ours = ours or on
  end

  for window in pairs(there) do
    if there[window] and not Size.up[window] and Mine(window) then
      there[window] = false
    end
  end

  -- a window that somebody has closed doesn't hold ours back any more
  for frame in pairs(holding) do
    if not ours or not frame:IsVisible() then
      holding[frame] = nil
    end
  end

  for frame in pairs(stuck) do
    if not frame:IsVisible() or Can(frame) and Whole(frame) then
      stuck[frame] = nil
    end
  end

  for frame in pairs(whole) do
    if (not ours or not frame:IsVisible()) and not pair[frame] and Can(frame) then
      Return(frame)
    end
  end

  if not next(holding) and next(home) then
    Back()
  end

  -- What hangs at somebody else's window lies on it. That window can have come up a moment before ours was hung there, like the auction house while ours is on the screen already, and then ours has stepped
  -- back behind it.
  for window in pairs(home) do
    if window:IsVisible() and Held(window) and Can(window) then
      Pull(window)
    end
  end

  if not ours then
    held, first = false, nil
    Size.awake = (next(home) or next(whole) or next(stuck) or next(holding)) ~= nil
    return
  end

  count = 0

  local list = Panels()

  for index = 1, #list do
    local frame = list[index]

    -- most of them are closed, and were it a moment ago
    if there[frame] or type(frame) == "table" and type(frame.IsVisible) == "function" and frame:IsVisible() then
      Look(frame, before)
    end
  end

  local down = IsMouseButtonDown("LeftButton") and true or false

  if down and not held then
    local own, theirs, outer = Under()

    if own then
      -- the one that's in front already stays as it is, unless the game had to lift it above something
      if Managed(own) and (own ~= first or home[own] or own:GetFrameLevel() ~= given[own]) then
        mine = own
      end
    elseif theirs then
      pressed = theirs
      count = count + 1
      came[count] = theirs
    elseif outer and outer:GetFrameStrata() == FRONT and first and outer:GetFrameLevel() >= (given[first] or 0) then
      -- the game has lifted something small, like a bar with buttons, into the middle of ours
      Arrange()
    end
  elseif held and not down and pressed then
    -- somebody can have moved it onto one of ours
    if Seen(pressed) then
      count = count + 1
      came[count] = pressed
    end

    pressed = nil
  end

  held = down

  if mine then
    Pull(mine)
  else
    for index = 1, count do
      Push(came[index])
    end
  end
end

-- Two of the game's own windows that lie on each other, like the one for a profession and your character. The places for the gear are in a layer of their own there, so they come through whatever is in
-- front (Moophisto's own report). As long as the two touch each other each of them is in one piece, and the one in front is above everything in the other. Both of them get back what they had after that.
local open, looks = {}, 0
local seen = {}

local function Both()
  local list, count = Panels(), 0

  wipe(seen)

  for index = 1, #list do
    local frame = list[index]

    if type(frame) == "table" and not seen[frame] and type(frame.IsVisible) == "function" and frame:IsVisible() and not Mine(frame) and Theirs(frame, true) and Seen(frame) then
      seen[frame], count = true, count + 1
      open[count] = frame
    end
  end

  -- most of the time there's nothing to compare
  if count < 2 and not next(pair) then
    return
  end

  local now = {}

  for one = 1, count - 1 do
    for two = one + 1, count do
      local front, behind = open[one], open[two]

      if front:GetFrameStrata() == BACK and behind:GetFrameStrata() == BACK and Touch(front, behind) and Whole(front) and Whole(behind) then
        now[front], now[behind] = true, true

        if behind:GetFrameLevel() > front:GetFrameLevel() then
          front, behind = behind, front
        end

        local top = Top(behind, BACK)

        -- what belongs behind a window lies one level below it
        if front:GetFrameLevel() - 1 <= top and Can(front) then
          Put(front, top + GAP)
        end
      end
    end
  end

  for frame in pairs(pair) do
    -- not any more: with one of ours on the screen it's looked after by the rest of this file
    if not now[frame] and whole[frame] and not ours and Can(frame) then
      Return(frame)
    end
  end

  pair = now
end

-- a mistake in here may never stop anything else. It's kept for a bug report.
Size.watch = Size.watch or CreateFrame("Frame")
Size.watch:RegisterEvent("ADDON_LOADED")
Size.watch:SetScript("OnEvent", function() panelsAt = -9 end)
Size.watch:SetScript("OnUpdate", function(_, elapsed)
  local fine, why = pcall(Watch)

  looks = looks + (elapsed or 0)

  if fine and looks > 0.15 then
    looks = 0
    fine, why = pcall(Both)
  end

  if not fine then
    Size.trouble = why
  end
end)

-- Half an update. The game reads an addon's .toc, with the list of its files, only when it starts. Whoever puts a new version into the folder while the game is open, and types /reload, gets the
-- new code in the files that were on the old list, and those that came with the update are missing. So the .toc and the code both say for which list they are. When it isn't the same one, only a
-- new start of the game helps, and somebody has to say so.
Size.half = Size.half or {}

local card

local function Words(text, ...)
  local tongue = _G.MooHerd and _G.MooHerd.Tongue

  return string.format(tongue and tongue(text) or text, ...)
end

local function Card()
  card = Size.Frame("Frame", nil, UIParent)
  card:SetFrameStrata("FULLSCREEN_DIALOG")
  card:SetToplevel(true)
  card:SetWidth(430)
  card:SetHeight(142)
  card:SetPoint("TOP", 0, -130)
  card:EnableMouse(true)

  -- a gold rim, and the ground inside of it
  for index, color in ipairs({ { 1, 0.7, 0.28 }, { 0.07, 0.055, 0.095 } }) do
    local ground = card:CreateTexture(nil, index == 1 and "BACKGROUND" or "BORDER")

    ground:SetTexture(color[1], color[2], color[3], 1)
    ground:SetPoint("TOPLEFT", index - 1, 1 - index)
    ground:SetPoint("BOTTOMRIGHT", 1 - index, index - 1)
  end

  card.title = Size.Text(card, "GameFontNormalLarge")
  card.title:SetPoint("TOPLEFT", 16, -14)
  card.title:SetWidth(398)
  card.title:SetJustifyH("LEFT")
  card.text = Size.Text(card, "GameFontHighlight")
  card.text:SetPoint("TOPLEFT", 16, -38)
  card.text:SetWidth(398)
  card.text:SetJustifyH("LEFT")
  card.fine = Size.Frame("Button", nil, card, "UIPanelButtonTemplate")
  card.fine:SetWidth(120)
  card.fine:SetHeight(24)
  card.fine:SetPoint("BOTTOM", 0, 12)
  card.fine:SetScript("OnClick", function() card:Hide() end)
  card:Hide()
end

local function Tell()
  local names = {}

  for folder, title in pairs(Size.half) do
    names[#names + 1] = type(title) == "function" and title() or title or folder
  end

  table.sort(names)

  if not card then
    Card()
  end

  -- the suite has the others in it
  card.title:SetText(Size.half["Bull" .. "Necessities"] and "Bull Necessities by Moophisto" or table.concat(names, ", "))
  card.text:SetText(Words("The update isn't complete yet: it has new files, and the game only finds those when it starts. Please close the game completely and start it again. A /reload isn't enough this time, and until then some things don't work."))
  card.fine:SetText(OKAY)
  card:Show()
end

-- Is all of this version there? list: the code of the list that its files belong to, the .toc has it in X-List.
function Size.Files(folder, title, list)
  if not list or GetAddOnMetadata(folder, "X-List") == list then
    return true
  end

  local first = not next(Size.half)

  Size.half[folder] = title

  if first then
    local wait, since = CreateFrame("Frame"), 0

    wait:SetScript("OnUpdate", function(self, elapsed)
      since = since + elapsed

      if since > 5 and not InCombatLockdown() then
        self:Hide()
        Tell()
      end
    end)
  end

  return false
end
