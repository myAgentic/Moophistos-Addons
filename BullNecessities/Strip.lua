-- The small bars with tabs: the one of the Toolbelt, and the one with the modules. What's always there is the handle, with something to hold it by and a
-- button that folds the bar up. The tabs unfold from there to the right, down, to the left or up, whichever you like, and the handle stays where it is. What doesn't fit
-- on the screen in one line goes on in a second one. The bar with the modules can also be a drop-down list: a click opens it, and the next click closes it again.
-- All bars have the same look, and there are three: Moophisto's pictures, simple icons that each have a color of their own, or words.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min

local GAP = 4
local FLAT, TEXT = 26, 20               -- how high a tab is with a simple icon, and with a word
local HORNS, FOLD = 18, 13              -- the horns on the handle, and the button that folds the bar up
local BULL = 16                         -- the small bull on the handle, where the tabs are words
local LIST = 12                         -- so many tabs are below each other in a drop-down list
local STARRED = 12                      -- so much more room a word needs with a small sign in front of it
local ROUND, THICK = 8, 0.92            -- the corners of a bar, and how solid its ground is over the game
local WAYS = { "right", "down", "left", "up" }
local WORDS = { right = "to the right", down = "down", left = "to the left", up = "up", drop = "drop-down list" }
local DROPS = { modway = true, favway = true }          -- the bars that can be a drop-down list. The others have buttons that only the game itself may click.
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
  atlas = { icon = "Interface\\Icons\\INV_Misc_Map_01", nil, 0.2, 0.5, 0.46, "Map" },
  moodex = { icon = "Interface\\Icons\\Ability_Mount_Drake_Red", nil, 0.74, 0.22, 0.24, "Moodex" },
  path = { icon = "Interface\\Icons\\INV_Misc_Book_09", nil, 0.62, 0.42, 0.16, "Steps" },
  portal = { 8, 0.12, 0.71, 0.45, "Portals" },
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
  more = { 16, 0.22, 0.24, 0.285, "More" },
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
BN.BARSIGNS = SIGNS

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

  return "text"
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
-- tab:Say(more, tone) or tab:Say(more, red, green, blue) writes something behind its word and gives it a color, and tab.short() is there when its word changes.
-- name: one of those above, or a table like theirs with the path of an icon of the game's: { icon = path, nil, red, green, blue, word }
function UI.Signs(tab, name, pictures)
  local sign = type(name) == "table" and name or SIGNS[name]

  tab.sign = name
  tab.tile = UI.Flat(tab, TILE, 1, -1, FLAT - 2, "BORDER")
  tab.tile:SetVertexColor(sign[2], sign[3], sign[4])
  tab.glyph = sign.icon and UI.Icon(tab, 4, -4, FLAT - 8, "ARTWORK") or UI.Flat(tab, sign[1], 1, -1, FLAT - 2, "ARTWORK")

  if sign.icon then
    tab.glyph:SetTexture(sign.icon)
  else
    MooSkin.Fill(tab.glyph, "ink")
  end

  tab.word = UI.Line(tab, "GameFontHighlightSmall", 7, -(TEXT - 11) / 2, 0)

  -- A tab that rests has no ground of its own, so the bar stays quiet. Only what's open has one, and what the mouse is on.
  local paint = tab.Look

  function tab:Look(name)
    return paint(self, name == "quiet" and "tab" or name)
  end

  tab:Look("quiet")

  -- a quick function has a small arrow in front of its word
  if sign.before then
    tab.lead = MooSkin.Fill(UI.Art(tab, "Chevron", 6, -(TEXT - 8) / 2, 8, 8, "OVERLAY"), "soft")
  end

  -- One of your favorites has a star. In front of a word, and on a picture in its corner, with something dark behind it there.
  function tab:Star(on)
    on = on and true or false

    if on and not self.star then
      local top = CreateFrame("Frame", nil, self)

      top:SetAllPoints()
      self.star = top
      top.back = MooSkin.Fill(UI.Art(top, "Dot", 0, 0, 14, 14, "ARTWORK"), "ground", 0.9)
      top.art = UI.Art(top, "Star", 0, 0, 10, 10, "OVERLAY")
      top.art:SetVertexColor(MooSkin.Tone("gold"))
    end

    self.starred = on

    if self.star then
      UI.Show(self.star, on)
    end
  end

  function tab:Dress(look, high)
    for _, picture in ipairs(pictures) do
      UI.Show(picture, look == "moo")
    end

    UI.Show(self.tile, look == "plain")
    UI.Show(self.glyph, look == "plain")
    UI.Show(self.word, look == "text")
    self.word:ClearAllPoints()
    self.word:SetPoint("TOPLEFT", 7 + self:Lead(look), -(TEXT - 11) / 2)

    if self.lead then
      UI.Show(self.lead, look == "text")
    end

    -- the line below what's open keeps clear of the round corners
    if self.under then
      self.under:ClearAllPoints()
      self.under:SetPoint("BOTTOMLEFT", 6, 0)
      self.under:SetPoint("BOTTOMRIGHT", -6, 0)
    end

    if self.star then
      self.star.art:ClearAllPoints()
      self.star.art:SetPoint(look == "text" and "LEFT" or "BOTTOMLEFT", look == "text" and 6 or 1, look == "text" and 0 or 1)
      self.star.back:ClearAllPoints()
      self.star.back:SetPoint("CENTER", self.star.art)
      UI.Show(self.star.back, look ~= "text")
    end

    if not self.said then
      self:Say()
    end

    return self:Measure(look, high)
  end

  -- the room for what's in front of its word
  function tab:Lead(look)
    return look == "text" and (self.starred or self.lead) and STARRED or 0
  end

  -- how wide it wants to be
  function tab:Measure(look, high)
    return look == "text" and ceil(self.word:GetStringWidth()) + 14 + self:Lead(look) or high
  end

  function tab:Say(more, red, green, blue)
    local words = BN.Tongue(self.short and self.short() or BN.opt.lang ~= "en" and sign[6] or sign[5]) .. (more or "")

    if self.said ~= words then
      self.said = words
      self.word:SetText(words)
    end

    if green then
      self.word:SetTextColor(red, green, blue)
    else
      MooSkin.Ink(self.word, red or "ink")
    end
  end
end

-- which way a bar unfolds. way: the name of its option.
function BN.Way(way)
  local where = BN.opt[way]

  return WORDS[where] and (where ~= "drop" or DROPS[way]) and where or "left"
end

-- all that a bar can do, in their order
local function Ways(way)
  local list = {}

  for index, where in ipairs(WAYS) do
    list[index] = where
  end

  list[#list + 1] = DROPS[way] and "drop" or nil

  return list
end

function BN.WayWord(way)
  return BN.Tongue(WORDS[BN.Way(way)])
end

local function SetWay(way, where)
  local bar = strips[way]

  BN.opt[way] = where

  -- a list is closed until somebody clicks on it, and everything else opens, so that one sees it
  if bar then
    bar:Fold(where == "drop")
    bar:Arrange()
  end

  BN.Changed()
end

-- the next one, once around
function BN.TurnStrip(way)
  local ways = Ways(way)

  for index, name in ipairs(ways) do
    if name == BN.Way(way) then
      SetWay(way, ways[index % #ways + 1])
      break
    end
  end
end

-- An open list lies above everything else, and a click anywhere outside of it closes it, or Escape
local function BuildShield(bar, name)
  local shield = CreateFrame("Button", name .. "Shield", UIParent)

  bar.shield = shield
  shield:Hide()
  shield:SetAllPoints()
  shield:SetFrameStrata("FULLSCREEN")
  shield:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  shield:SetScript("OnClick", function() bar:Picked() end)
  shield:SetScript("OnHide", function() bar:Picked() end)
  UI.Escape(name .. "Shield")
end

-- one: { name = the frame's, place = the name that its place is saved with, old = how wide it was in older versions, x, y = where the middle of it is without a saved place, from the middle of
-- the screen, top = so far below its upper edge instead of y, size = of a tab with a picture, way, fold = the names of its options, art, wide = its picture, short = the word on its handle, or sign = a small picture instead of it, title,
-- words = the tooltip of that, click(), more() = more lines for the list of a right-click, and set(value) gets what's clicked of them, hide = a right-click on the button that folds it, hint = the tooltip for that, after = when it has another size or place }
-- Put the tabs into bar.tabs, their parent is bar.body, give them their looks with UI.Signs, and call bar:Arrange().
function UI.Strip(one)
  local bar = MooSkin.Night(CreateFrame("Frame", one.name, UIParent))
  local handle = CreateFrame("Frame", nil, bar)

  strips[one.way] = bar
  bar.tabs, bar.folded = {}, (BN.opt[one.fold] or BN.Way(one.way) == "drop") and true or false
  bar.handle = handle
  bar.body = CreateFrame("Frame", nil, bar)
  bar.body:SetAllPoints()
  bar:SetFrameStrata("MEDIUM")
  bar:SetMovable(true)
  bar:SetClampedToScreen(true)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  bar.back = MooSkin.Fill(UI.Soft(bar, nil, ROUND), "ground", THICK)
  UI.Edge(bar)
  -- the end that it's held by is a little brighter than the rest
  MooSkin.Fill(UI.Soft(handle, nil, ROUND), "raised", 0.6)

  -- has somebody put it anywhere yet?
  local function Put()
    local at, old = BN.Place(one.place .. "at"), BN.Place(one.place)

    return type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) or type(old) == "table" and tonumber(old[1]) and tonumber(old[2])
  end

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
  end, "tab", FOLD)
  local sign = MooSkin.Fill(UI.Art(fold, "Minus", 2, -2, FOLD - 4, FOLD - 4, "OVERLAY"), "soft")

  bar.fold = fold
  fold:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(fold, function() return bar.folded and (BN.Way(one.way) == "drop" and "Open the list" or "Open it again") or "Fold it up" end, one.hint)

  -- something to hold it by
  local head = CreateFrame("Button", nil, handle)

  bar.head = head
  head.art = UI.Art(head, one.art, 0, -1, one.wide)
  head.horns = UI.Flat(head, HERD, 0, 0, HORNS, "ARTWORK")
  MooSkin.Fill(head.horns, "goldink")

  -- where the tabs are words: a small picture (sign), or else a word (short)
  if one.sign then
    head.sign = UI.Art(head, one.sign, 0, 0, BULL)
  else
    head.word = UI.Line(head, "GameFontNormalSmall", 0, -1, 0)
    head.word:SetText(one.short)
  end

  function bar:Arrange()
    -- every tab can be used to drag it
    for _, tab in ipairs(self.tabs) do
      UI.Hold(tab, self)
    end

    -- it's at your mouse right now. This comes when you let go.
    if UI.Moving(self) then
      return
    end

    local look, drop = BN.BarLook(), BN.Way(one.way) == "drop"
    local way, k, high = BN.Way(one.way), nil, look == "text" and TEXT or look == "plain" and FLAT or one.size
    local thick, count = high + 2 * GAP, self.folded and 0 or #self.tabs
    local full, widest = 0, 0

    self:SetScale(BN.opt.barsize / 100)
    MooSkin.Fill(self.back, "ground", drop and 1 or THICK)
    k = MooSize.K(self)

    -- a list opens to where there's more room for it
    if drop then
      way = select(2, At(0, thick)) > UIParent:GetHeight() / 2 and "down" or "up"
    end

    local flat = way == "left" or way == "right"

    for _, tab in ipairs(self.tabs) do
      tab.wide = tab:Dress(look, high)
      full, widest = full + tab.wide + GAP, max(widest, tab.wide)
    end

    UI.Show(head.art, look == "moo")
    UI.Show(head.horns, look == "plain")
    UI.Show(head.sign or head.word, look == "text")

    local hold = look == "moo" and one.wide or look == "plain" and HORNS or head.sign and BULL or ceil(head.word:GetStringWidth())
    local grip = look == "text" and hold + FOLD + 12 or thick         -- how wide the handle is

    head:ClearAllPoints()
    head:SetPoint("LEFT", look == "text" and 6 or 3, look == "plain" and -3 or 0)
    head:SetWidth(hold)
    head:SetHeight(look == "moo" and hold + 2 or look == "plain" and hold or head.sign and BULL or 14)

    -- beside a word the button is in the middle, and beside a picture in the corner
    fold:ClearAllPoints()
    fold:SetPoint(look == "text" and "RIGHT" or "TOPRIGHT", look == "text" and -4 or -2, look == "text" and 0 or -2)

    -- standing upright, all of it is as wide as its longest word
    if not flat and count > 0 then
      grip = max(grip, widest + 2 * GAP)
    end

    -- How far the tabs can go before they reach the edge of the screen. What doesn't fit goes into the next line or column. Where there's hardly any room the bar moves away from the edge instead.
    local wide, tall = UIParent:GetWidth(), UIParent:GetHeight()
    local room

    if not Put() and flat then
      room = wide * (look == "text" and 0.8 or 1) / k - grip - 2 * GAP
    else
      local x, y = At(0, thick)

      room = flat and max(way == "right" and wide - x or x, wide * 0.4) / k - grip / 2 or max(way == "up" and tall - y or y, tall * 0.4) / k - thick / 2
    end

    -- a list isn't longer than that, so that one sees all of it at once
    if drop then
      room = min(room, LIST * (high + GAP))
    end

    -- the tabs of each line, or of each column, and how long the longest one is
    local function Lines(most)
      local lines, long = {}, 0

      for index = 1, count do
        local tab = self.tabs[index]
        local need, line = (flat and tab.wide or high) + GAP, lines[#lines]

        if not line or line.long + need > most then
          line = { long = 0 }
          lines[#lines + 1] = line
        end

        line[#line + 1], line.long = tab, line.long + need
        long = max(long, line.long)
      end

      return lines, long
    end

    local lines, long = Lines(room)

    -- about the same length for all of them, instead of one with a few that are left over
    if #lines > 1 then
      for most = (flat and full or count * (high + GAP)) / #lines, room, 8 do
        local even, wider = Lines(most)

        if #even == #lines then
          lines, long = even, wider
          break
        end
      end
    end

    local x, y = At(flat and long or 0, thick)
    local each = flat and high + GAP or grip - GAP                    -- from one line to the next
    local more = max(0, #lines - 1) * each
    -- more lines go to where there's more room, too
    local low, left = flat and y > tall / 2, not flat and x > wide / 2
    -- where the handle is in the bar, from its upper left corner
    local across = way == "left" and long or left and more or 0
    local under = way == "up" and long or flat and not low and more or 0

    self:SetWidth(grip + (flat and long or more))
    self:SetHeight(thick + (flat and more or long))
    self:ClearAllPoints()
    self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k - grip / 2 - across, y / k + thick / 2 + under)
    handle:SetWidth(grip)
    handle:SetHeight(thick)
    handle:ClearAllPoints()
    handle:SetPoint("TOPLEFT", across, -under)
    UI.Show(self.body, not self.folded)

    for index, line in ipairs(lines) do
      -- next to the handle, also those of a short line
      local along = way == "left" and GAP + long - line.long or way == "right" and grip or way == "up" and GAP + long - line.long or thick
      local aside = GAP + (index - 1) * each

      for _, tab in ipairs(line) do
        tab:SetWidth(flat and tab.wide or grip - 2 * GAP)
        tab:SetHeight(high)
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", flat and along or aside, flat and -aside or -along)
        along = along + (flat and tab.wide or high) + GAP
      end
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
      local drop = BN.Way(one.way) == "drop"

      self.folded = on

      -- a list that's open now isn't open at the next login
      if not drop then
        BN.opt[one.fold] = on
      end

      if drop and not on and not self.shield then
        BuildShield(self, one.name)
      end

      if self.shield then
        UI.Show(self.shield, drop and not on)
        self:SetFrameStrata(drop and not on and "FULLSCREEN_DIALOG" or "MEDIUM")
      end

      GameTooltip:Hide()
      self:Arrange()
      BN.Changed()
    end
  end

  -- something of the list has been clicked
  function bar:Picked()
    if BN.Way(one.way) == "drop" then
      self:Fold(true)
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

    self:Picked()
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
    elseif value == "look" then
      BN.OpenPage("settings", "rooms")
    else
      one.set(value)
    end
  end

  head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Hold(head, bar)
  UI.Hold(fold, bar)
  head:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which ~= "RightButton" then
      if BN.Way(one.way) == "drop" then
        bar:Fold(not bar.folded)
      else
        one.click(self)
      end

      return
    end

    local list = {}

    for _, line in ipairs(one.more and one.more() or {}) do
      list[#list + 1] = line
    end

    list[#list + 1] = { "look", "Look and direction...", "Pictures, icons or words, where the tabs unfold, and how big the bars are. It's in the settings.", apart = true }
    list[#list + 1] = { "hide", "Hide this bar", one.hint }
    PlaySound("igMainMenuOptionCheckBoxOn")
    UI.Menu(self, list, nil, 150)
  end)
  UI.Tip(head, one.title, function() return BN.Tongue(BN.Way(one.way) == "drop" and "Click: opens the list, or closes it. Drag it wherever you like." or one.words) .. "\n\n" .. BN.Tongue("Right-click: what's on it, how it looks, and where the tabs unfold.") end)

  return bar
end
