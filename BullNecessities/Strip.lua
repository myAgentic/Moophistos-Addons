-- The small bars with tabs: the one of the Toolbelt, and the one with the modules. What's always there is the handle, with something to hold it by and a
-- button that folds the bar up. The tabs unfold from there to the right, down, to the left or up, whichever you like, and the handle stays where it is.
-- Both bars have the same look, and there are three: Moophisto's pictures, simple icons that each have a color of their own, or words.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor, max = math.ceil, math.floor, math.max

local GAP = 4
local FLAT, TEXT = 26, 20               -- how high a tab is with a simple icon, and with a word
local HORNS, FOLD = 18, 13              -- the horns on the handle, and the button that folds the bar up
local WAYS = { "right", "down", "left", "up" }
local WORDS = { right = "to the right", down = "down", left = "to the left", up = "up" }
-- The corner of the bar where the handle is, the side of the bar that stays where it is, and how far that is from the middle of the handle
local CORNER = { right = "TOPLEFT", down = "TOPLEFT", left = "TOPRIGHT", up = "BOTTOMLEFT" }
local SIDE = { right = { "LEFT", -1, 0 }, down = { "TOP", 0, 1 }, left = { "RIGHT", 1, 0 }, up = { "BOTTOM", 0, -1 } }
-- a picture that shows down, turned: upper left, lower left, upper right and lower right corner of it
local TURNS = { down = { 0, 0, 0, 1, 1, 0, 1, 1 }, up = { 0, 1, 0, 0, 1, 1, 1, 0 }, right = { 1, 0, 0, 0, 1, 1, 0, 1 }, left = { 0, 1, 1, 1, 0, 0, 1, 0 } }

local LOOKS = {
  { "moo", "Moophisto's pictures", "The bull with another hat for each of them." },
  { "plain", "Simple icons", "Flat and small, each in a color of its own." },
  { "text", "Words", "A short word for each of them." },
}

-- What stands for a module or a tool in the simple looks: the place of its icon in Flat.tga, the color of its tile, and its word
local SIGNS = {
  routes = { 1, 0.11, 0.6, 0.63, "Routes" },
  level = { 2, 0.84, 0.27, 0.2, "Level" },
  tomes = { 3, 0.48, 0.33, 0.82, "Builds" },
  web = { 4, 0.37, 0.42, 0.51, "Web" },
  tree = { 5, 0.3, 0.6, 0.24, "Tree" },
  belt = { 6, 0.76, 0.44, 0.18, "Tools" },
  farm = { 7, 0.61, 0.64, 0.17, "Farm" },
  bossmods = { 14, 0.62, 0.16, 0.2, "Bosses" },
  herdbook = { 45, 0.2, 0.47, 0.74, "Book" },
  fishing = { icon = "Interface\\Icons\\Trade_Fishing", nil, 0.16, 0.45, 0.62, "Fishing" },
  zoo = { icon = "Interface\\Icons\\Ability_Hunter_BeastTaming", nil, 0.45, 0.5, 0.2, "Zoo" },
  moodex = { icon = "Interface\\Icons\\Ability_Mount_Drake_Red", nil, 0.74, 0.22, 0.24, "Moodex" },
  path = { icon = "Interface\\Icons\\INV_Misc_Book_09", nil, 0.62, 0.42, 0.16, "Steps" },
  portal = { 8, 0.12, 0.71, 0.45, "Portals" },
  frost = { 9, 0.24, 0.56, 0.86, "Gifts" },
  chat = { 10, 0.85, 0.33, 0.5, "Chat" },
  ranks = { 11, 0.66, 0.29, 0.69, "Ranks" },
  crafts = { 12, 0.25, 0.37, 0.77, "Crafts" },
  money = { 42, 0.34, 0.6, 0.3, "Money" },
  panel = { 13, 0.88, 0.65, 0.15, "Trade" },
  casino = { 26, 0.09, 0.45, 0.28, "Casino" },
  stable = { 27, 0.78, 0.38, 0.47, "Mounts" },
  raids = { 28, 0.36, 0.43, 0.74, "Raids" },
  meter = { 29, 0.75, 0.27, 0.21, "Meter" },
  elv = { 33, 0.29, 0.53, 0.79, "ElvUI" },
  mooui = { 40, 0.55, 0.6, 0.16, "MooUI" },
  medals = { 34, 0.86, 0.47, 0.13, "Medals" },
  school = { 36, 0.36, 0.72, 0.5, "School" },
  maker = { 37, 0.2, 0.52, 0.6, "Macros" },
  nodes = { 38, 0.66, 0.42, 0.18, "Herbs" },
  goals = { 39, 0.19, 0.5, 0.66, "Goals" },
  mooquest = { 55, 0.83, 0.6, 0.13, "Quests" },
  seek = { 35, 0.55, 0.36, 0.1, "Find" },
  torment = { 14, 0.48, 0.12, 0.09, "" },
  more = { 16, 0.17, 0.14, 0.2, "More" },
  board = { 17, 0.73, 0.54, 0.29, "Board" },
  mail = { 18, 0.24, 0.56, 0.86, "Mail", "Letters" },   -- in other languages "Mail" is the armor
  auction = { 19, 0.88, 0.65, 0.15, "Auctions" },
  bank = { 20, 0.3, 0.6, 0.24, "Bank" },
  guildBank = { 21, 0.66, 0.29, 0.69, "Guild" },
  anvil = { 22, 0.48, 0.33, 0.82, "Affixes" },
  forge = { 23, 0.37, 0.42, 0.51, "Forge" },
  vendor = { 24, 0.76, 0.44, 0.18, "Vendor" },
  loot = { 25, 0.84, 0.27, 0.2, "Loot" },
}
local TILE, HERD = 32, 15               -- the tile that they stand on, and the horns for the handle

BN.BARLOOKS = LOOKS

local strips = {}                       -- the name of an option -> its bar

-- another one of them on a picture that has one
function UI.FlatAt(art, place)
  local column, row = (place - 1) % 8, floor((place - 1) / 8)

  art:SetTexCoord(column / 8, (column + 1) / 8, row / 8, (row + 1) / 8)

  return art
end

-- one of the simple icons: eight in a row, white, and the game gives them their color
function UI.Flat(parent, place, x, y, size, layer)
  return UI.FlatAt(UI.Art(parent, "Flat", x, y, size, size, layer), place)
end

-- Which look the bars have: "moo", "plain" or "text"
function BN.BarLook()
  for _, look in ipairs(LOOKS) do
    if BN.opt.barlook == look[1] then
      return look[1]
    end
  end

  return "moo"
end

-- they've got another size, or another look
function BN.LayoutStrips()
  for _, bar in pairs(strips) do
    bar:Arrange()
  end
end

function BN.SetBarLook(look)
  BN.opt.barlook = look
  BN.LayoutStrips()
  BN.Changed()
end

-- the next look, once around
function BN.NextBarLook()
  for index, look in ipairs(LOOKS) do
    if look[1] == BN.BarLook() then
      BN.SetBarLook(LOOKS[index % #LOOKS + 1][1])
      break
    end
  end
end

-- Gives a tab its simple looks. pictures: what it only shows with Moophisto's pictures.
-- tab:Say(more, red, green, blue) writes something behind its word and gives it a color, and tab.short() is there when its word changes.
-- name: one of those above, or a table like theirs with the path of an icon of the game's: { icon = path, nil, red, green, blue, word }
function UI.Signs(tab, name, pictures)
  local sign = type(name) == "table" and name or SIGNS[name]

  tab.sign = name
  tab.tile = UI.Flat(tab, TILE, 1, -1, FLAT - 2, "BORDER")
  tab.tile:SetVertexColor(sign[2], sign[3], sign[4])
  tab.glyph = sign.icon and UI.Icon(tab, 4, -4, FLAT - 8, "ARTWORK") or UI.Flat(tab, sign[1], 1, -1, FLAT - 2, "ARTWORK")

  if sign.icon then
    tab.glyph:SetTexture(sign.icon)
  end

  tab.word = UI.Line(tab, "GameFontHighlightSmall", 7, -(TEXT - 11) / 2, 0)

  function tab:Dress(look, high)
    for _, picture in ipairs(pictures) do
      UI.Show(picture, look == "moo")
    end

    UI.Show(self.tile, look == "plain")
    UI.Show(self.glyph, look == "plain")
    UI.Show(self.word, look == "text")

    if not self.said then
      self:Say()
    end

    return self:Measure(look, high)
  end

  -- how wide it wants to be
  function tab:Measure(look, high)
    return look == "text" and ceil(self.word:GetStringWidth()) + 14 or high
  end

  function tab:Say(more, red, green, blue)
    local words = BN.Tongue(self.short and self.short() or BN.opt.lang ~= "en" and sign[6] or sign[5]) .. (more or "")

    if self.said ~= words then
      self.said = words
      self.word:SetText(words)
    end

    self.word:SetTextColor(red or 0.9, green or 0.86, blue or 0.92)
  end
end

-- which way a bar unfolds. way: the name of its option.
function BN.Way(way)
  return WORDS[BN.opt[way]] and BN.opt[way] or "left"
end

function BN.WayWord(way)
  return BN.Tongue(WORDS[BN.Way(way)])
end

local function SetWay(way, where)
  local bar = strips[way]

  BN.opt[way] = where

  if bar then
    bar:Fold(false)
    bar:Arrange()
  end

  BN.Changed()
end

-- the next one, once around
function BN.TurnStrip(way)
  for index, name in ipairs(WAYS) do
    if name == BN.Way(way) then
      SetWay(way, WAYS[index % #WAYS + 1])
      break
    end
  end
end

-- one: { name = the frame's, place = the name that its place is saved with, old = how wide it was in older versions, x, y = where the middle of it is without a saved place, from the middle of
-- the screen, top = so far below its upper edge instead of y, size = of a tab with a picture, way, fold = the names of its options, art, wide = its picture, short = the word on its handle, title,
-- words = the tooltip of that, click(), hide = a right-click on the button that folds it, hint = the tooltip for that, after = when it has another size or place }
-- Put the tabs into bar.tabs, their parent is bar.body, give them their looks with UI.Signs, and call bar:Arrange().
function UI.Strip(one)
  local bar = CreateFrame("Frame", one.name, UIParent)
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

  -- Where the middle of the handle is. full: how much room all tabs need next to it, thick: how high the bar is
  local function At(full, thick)
    local at, k = BN.Place(one.place .. "at"), MooSize.K(bar)

    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
      return MooSize.Inside(at[1], at[2])
    end

    -- older versions knew the middle of the whole bar, and the button that folds it was at its right end
    at = BN.Place(one.place)

    if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
      return at[1] + (one.old - one.size - 2 * GAP) / 2, at[2]
    end

    -- nobody has moved it yet: all of it is in the middle, with the handle at its right end
    return UIParent:GetWidth() / 2 + (one.x or 0) + full / 2 * k, one.top and UIParent:GetHeight() - one.top - thick / 2 * k or UIParent:GetHeight() / 2 + (one.y or 0)
  end

  local fold = UI.Button(handle, "", 0, 0, FOLD, function(_, which)
    if which == "RightButton" then
      GameTooltip:Hide()
      one.hide()
    else
      bar:Fold(not bar.folded)
    end
  end, "quiet", FOLD)
  local sign = UI.Art(fold, "Minus", 0, 0, FOLD, FOLD, "OVERLAY")

  bar.fold = fold
  sign:SetVertexColor(0.95, 0.88, 0.8)
  fold:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Corner(fold, -1, -1)
  UI.Tip(fold, function() return bar.folded and "Open it again" or "Fold it up" end, one.hint)

  -- something to hold it by
  local head = CreateFrame("Button", nil, handle)

  bar.head = head
  head.art = UI.Art(head, one.art, 0, -1, one.wide)
  head.horns = UI.Flat(head, HERD, 0, 0, HORNS, "ARTWORK")
  head.horns:SetVertexColor(1, 0.8, 0.42)
  head.word = UI.Line(head, "GameFontNormalSmall", 0, -1, 0)
  head.word:SetText(one.short)

  function bar:Arrange()
    -- every tab can be used to drag it
    for _, tab in ipairs(self.tabs) do
      UI.Hold(tab, self)
    end

    -- it's at your mouse right now. This comes when you let go.
    if UI.Moving(self) then
      return
    end

    local way, look = BN.Way(one.way), BN.BarLook()
    local flat, back = way == "left" or way == "right", way == "left" or way == "up"
    local high = look == "text" and TEXT or look == "plain" and FLAT or one.size
    local thick, count = high + 2 * GAP, self.folded and 0 or #self.tabs
    local full, widest = 0, 0

    self:SetScale(BN.opt.barsize / 100)

    for _, tab in ipairs(self.tabs) do
      tab.wide = tab:Dress(look, high)
      full, widest = full + tab.wide + GAP, max(widest, tab.wide)
    end

    UI.Show(head.art, look == "moo")
    UI.Show(head.horns, look == "plain")
    UI.Show(head.word, look == "text")

    local hold = look == "moo" and one.wide or look == "plain" and HORNS or ceil(head.word:GetStringWidth())
    local grip = look == "text" and hold + FOLD + 12 or thick         -- how wide the handle is

    head:ClearAllPoints()
    head:SetPoint("LEFT", look == "text" and 6 or 3, look == "plain" and -3 or 0)
    head:SetWidth(hold)
    head:SetHeight(look == "moo" and hold + 2 or look == "plain" and hold or 14)

    -- standing upright, all of it is as wide as its longest word
    if not flat and count > 0 then
      grip = max(grip, widest + 2 * GAP)
    end

    local side, k, x, y = SIDE[way], MooSize.K(self), At(flat and full or 0, thick)

    self:SetWidth(grip + (flat and count > 0 and full or 0))
    self:SetHeight(thick + (flat and 0 or count * (high + GAP)))
    self:ClearAllPoints()
    self:SetPoint(side[1], UIParent, "BOTTOMLEFT", x / k + side[2] * grip / 2, y / k + side[3] * thick / 2)
    handle:SetWidth(grip)
    handle:SetHeight(thick)
    handle:ClearAllPoints()
    handle:SetPoint(CORNER[way])
    UI.Show(self.body, not self.folded)

    local along = back and GAP or flat and grip or thick

    for _, tab in ipairs(self.tabs) do
      tab:SetWidth(flat and tab.wide or grip - 2 * GAP)
      tab:SetHeight(high)
      tab:ClearAllPoints()
      tab:SetPoint("TOPLEFT", flat and along or GAP, flat and -GAP or -along)
      along = along + (flat and tab.wide or high) + GAP
    end

    -- folded up, the button shows where the tabs will be
    sign:SetTexture(BN.ART .. (self.folded and "Down" or "Minus"))
    sign:SetTexCoord(unpack(TURNS[self.folded and way or "down"]))

    if one.after then
      one.after(self)
    end
  end

  -- a word that has become longer or shorter moves the others
  function bar:Settle()
    if BN.BarLook() == "text" and not self.folded then
      for _, tab in ipairs(self.tabs) do
        if tab:Measure("text", TEXT) ~= tab.wide then
          self:Arrange()
          return
        end
      end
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

  bar:SetScript("OnDragStart", function(self)
    self.moving = true
    self:StartMoving()
  end)
  bar:SetScript("OnHide", function(self)
    if self.moving then
      self:GetScript("OnDragStop")(self)
    end
  end)
  bar:SetScript("OnDragStop", function(self)
    self.moving = nil
    self:StopMovingOrSizing()

    local x, y = handle:GetCenter()
    local k = MooSize.K(self)

    if x then
      BN.SetPlace(one.place .. "at", { BN.Round(x * k), BN.Round(y * k) })
    end

    self:Arrange()
  end)

  -- what's picked in the list that a right-click shows
  function head.set(value)
    if value == "hide" then
      one.hide()
    elseif WORDS[value] then
      SetWay(one.way, value)
    elseif one.more and one.more()[1] == value then
      one.set(value)
    else
      BN.SetBarLook(value)
    end
  end

  head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Hold(head, bar)
  UI.Hold(fold, bar)
  head:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which ~= "RightButton" then
      one.click()
      return
    end

    local list = {}

    for index, look in ipairs(LOOKS) do
      list[index] = { look[1], look[2], look[3], look[1] == BN.BarLook() }
    end

    for _, way in ipairs(WAYS) do
      list[#list + 1] = { way, "Unfold " .. WORDS[way], nil, way == BN.Way(one.way) }
    end

    list[#list + 1] = one.more and one.more() or nil
    list[#list + 1] = { "hide", "Hide this bar", one.hint }
    PlaySound("igMainMenuOptionCheckBoxOn")
    UI.Menu(self, list, nil, 150)
  end)
  UI.Tip(head, one.title, function() return BN.Tongue(one.words) .. "\n\n" .. BN.Tongue("Right-click: simple icons or words instead of the pictures, and where the tabs unfold.") end)

  return bar
end
