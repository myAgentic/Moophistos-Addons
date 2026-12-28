-- The small bars with tabs: the one of the Toolbelt, and the one with the modules. What's always there is the handle, with a picture to hold it by and a button that folds the bar up. The tabs
-- unfold from there to the right, down, to the left or up, whichever you like, and the handle stays where it is.

local _, BN = ...

local UI = BN.UI
local GAP = 4
local WAYS = { "right", "down", "left", "up" }
local WORDS = { right = "to the right", down = "down", left = "to the left", up = "up" }
-- The corner of the bar where the handle is, the side of the bar that stays where it is, and how far that is from the middle of the handle
local CORNER = { right = "TOPLEFT", down = "TOPLEFT", left = "TOPRIGHT", up = "BOTTOMLEFT" }
local SIDE = { right = { "LEFT", -1, 0 }, down = { "TOP", 0, 1 }, left = { "RIGHT", 1, 0 }, up = { "BOTTOM", 0, -1 } }
-- a picture that shows down, turned: upper left, lower left, upper right and lower right corner of it
local TURNS = { down = { 0, 0, 0, 1, 1, 0, 1, 1 }, up = { 0, 1, 0, 0, 1, 1, 1, 0 }, right = { 1, 0, 0, 0, 1, 1, 0, 1 }, left = { 0, 1, 1, 1, 0, 0, 1, 0 } }

local strips = {}                       -- the name of an option -> its bar

-- which way a bar unfolds. way: the name of its option.
function BN.Way(way)
  return WORDS[BN.opt[way]] and BN.opt[way] or "left"
end

function BN.WayWord(way)
  return BN.Tongue(WORDS[BN.Way(way)])
end

-- they've got another size
function BN.LayoutStrips()
  for _, bar in pairs(strips) do
    bar:Arrange()
  end
end

-- the next one, once around
function BN.TurnStrip(way)
  for index, name in ipairs(WAYS) do
    if name == BN.Way(way) then
      BN.opt[way] = WAYS[index % #WAYS + 1]
      break
    end
  end

  local bar = strips[way]

  if bar then
    bar:Fold(false)
    bar:Arrange()
  end

  BN.Changed()
end

-- one: { name = the frame's, place = the name that its place is saved with, old = how wide it was in older versions, x, y = where the middle of that was without a saved place, from the middle of
-- the screen, top = so far below its upper edge instead of y, size = of a tab, way, fold = the names of its options, art, wide = its picture, title, words = the tooltip of that, click(), hide = a
-- right-click on the button that folds it, hint = the tooltip for that, after = when it has another size or place }
-- Put the tabs into bar.tabs, their parent is bar.body, and call bar:Arrange().
function UI.Strip(one)
  local bar = CreateFrame("Frame", one.name, UIParent)
  local thick, step = one.size + 2 * GAP, one.size + GAP
  local handle = CreateFrame("Frame", nil, bar)

  strips[one.way] = bar
  bar.tabs, bar.folded = {}, BN.opt[one.fold] and true or false
  bar.handle = handle
  bar.body = CreateFrame("Frame", nil, bar)
  bar.body:SetAllPoints()
  bar:SetFrameStrata("MEDIUM")
  bar:SetMovable(true)
  bar:SetClampedToScreen(true)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  UI.Fill(bar, 0.075, 0.057, 0.1, 0.88)
  UI.Edge(bar, 0.55)
  handle:SetWidth(thick)
  handle:SetHeight(thick)

  -- where the middle of the handle is
  local function At()
    local at = BN.Place(one.place .. "at")

    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
      return at[1], at[2]
    end

    -- older versions knew the middle of the whole bar, and the button that folds it was at its right end
    at = BN.Place(one.place)

    local x = type(at) == "table" and tonumber(at[1]) or UIParent:GetWidth() / 2 + (one.x or 0)
    local y = type(at) == "table" and tonumber(at[2]) or one.top and UIParent:GetHeight() - one.top - thick / 2 * MooSize.K(bar) or UIParent:GetHeight() / 2 + (one.y or 0)

    return x + (one.old - thick) / 2, y
  end

  local fold = UI.Button(handle, "", 0, 0, 13, function(_, which)
    if which == "RightButton" then
      GameTooltip:Hide()
      one.hide()
    else
      bar:Fold(not bar.folded)
    end
  end, "quiet", 13)
  local sign = UI.Art(fold, "Minus", 0, 0, 13, 13, "OVERLAY")

  bar.fold = fold
  sign:SetVertexColor(0.95, 0.88, 0.8)
  fold:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Corner(fold, -1, -1)
  UI.Tip(fold, function() return bar.folded and "Open it again" or "Fold it up" end, one.hint)

  function bar:Arrange()
    local way, count = BN.Way(one.way), self.folded and 0 or #self.tabs
    local flat, back = way == "left" or way == "right", way == "left" or way == "up"

    self:SetScale(BN.opt.barsize / 100)

    local side, k, x, y = SIDE[way], MooSize.K(self), At()

    self:SetWidth(thick + (flat and count * step or 0))
    self:SetHeight(thick + (flat and 0 or count * step))
    self:ClearAllPoints()
    self:SetPoint(side[1], UIParent, "BOTTOMLEFT", x / k + side[2] * thick / 2, y / k + side[3] * thick / 2)
    handle:ClearAllPoints()
    handle:SetPoint(CORNER[way])
    UI.Show(self.body, not self.folded)

    for index, tab in ipairs(self.tabs) do
      local along = (back and GAP or thick) + (index - 1) * step

      tab:ClearAllPoints()
      tab:SetPoint("TOPLEFT", flat and along or GAP, flat and -GAP or -along)
    end

    -- folded up, the button shows where the tabs will be
    sign:SetTexture(BN.ART .. (self.folded and "Down" or "Minus"))
    sign:SetTexCoord(unpack(TURNS[self.folded and way or "down"]))

    if one.after then
      one.after(self)
    end
  end

  function bar:Fold(on)
    on = on and true or false

    if self.folded ~= on then
      self.folded, BN.opt[one.fold] = on, on
      GameTooltip:Hide()
      self:Arrange()
      BN.Changed()
    end
  end

  bar:SetScript("OnDragStart", function(self) self:StartMoving() end)
  bar:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()

    local x, y = handle:GetCenter()
    local k = MooSize.K(self)

    if x then
      BN.SetPlace(one.place .. "at", { BN.Round(x * k), BN.Round(y * k) })
    end

    self:Arrange()
  end)

  -- something to hold it by
  local head = CreateFrame("Button", nil, handle)

  head:SetPoint("LEFT", 3, 0)
  head:SetWidth(one.wide)
  head:SetHeight(one.wide + 2)
  UI.Art(head, one.art, 0, -1, one.wide)
  head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() bar:GetScript("OnDragStart")(bar) end)
  head:SetScript("OnDragStop", function() bar:GetScript("OnDragStop")(bar) end)
  head:SetScript("OnClick", function(_, which)
    if which == "RightButton" then
      PlaySound("igMainMenuOptionCheckBoxOn")
      BN.TurnStrip(one.way)
      GameTooltip:Hide()
    else
      one.click()
    end
  end)
  UI.Tip(head, one.title, function()
    return BN.Tongue(one.words) .. "\n\n" .. BN.Speak("Right-click: they unfold in another direction. Now they go %s.", BN.WayWord(one.way))
  end)

  return bar
end
