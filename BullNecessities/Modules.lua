-- The bar with the modules: a tab for every page of the window, right on the screen. A click opens one, a second click closes it again. Like the bar of the Toolbelt it folds
-- up to a small piece, unfolds in the direction that you like, can be dragged anywhere, and goes away with a right-click (Strip.lua). Tabs that somebody likes most get a
-- star and stand in front, and so do the quick functions. Whoever wants only those has a second bar with nothing else on it, see Stars.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format, gsub = string.format, string.gsub

local SIZE, GAP = 32, 4                 -- the tabs of the bar
local FLAME = 15                        -- the simple icon for the Torment

local Modules = {}

BN.Modules = Modules

local bar, small                        -- the one with all modules, and the one with your favorites

-- Does its page show right now? Some doors lead to a window of another addon, and those say it themselves.
function Modules.IsOpen(page)
  if page.open then
    return page.open() and true or false
  end

  return BN.PageOpen(page.name) or page.first ~= nil and BN.PageOpen(page.first)
end

-- What a door opens. Some have a window in front of their page: the one for the skill tree shows the tree first, and your saved ones behind a button in it.
function Modules.Door(page)
  return page.first and BN.HasPage(page.first) and page.first or page.name
end

function Modules.Click(page)
  if not Modules.IsOpen(page) then
    PlaySound("igCharacterInfoTab")
    BN.OpenPage(Modules.Door(page))
  elseif page.shut then
    page.shut()
  else
    BN.ClosePage(page.name)

    if page.first and BN.PageOpen(page.first) then
      BN.ClosePage(page.first)
    end
  end

  BN.Changed()
end

-- The way to your mounts and companions: Moo's Stable, or Ebonhold's Collections for those who like that window better
local function Collections(page)
  if BN.opt.ownstable or Modules.IsOpen(page) then
    Modules.Click(page)
  else
    PlaySound("igCharacterInfoTab")
    BN.Original("mounts")
  end
end

-- what a right-click on a tab shows
local function Lines(tab, page)
  local has = BN.Stars.Has(page.name)

  UI.Menu(tab, { { "star", has and "Take the star off" or "One of my favorites", "Favorites have a star and stand in front. The bar with your favorites shows only them." },
    { "off", "Switch this module off", "It asks first, and the settings bring it back." } }, nil, 150)
end

-- the line below a tab that's open. name: its tone
local function Line(tab, name)
  tab.under = MooSkin.Fill(tab:CreateTexture(nil, "OVERLAY"), name)
  tab.under:SetPoint("BOTTOMLEFT", 6, 0)
  tab.under:SetPoint("BOTTOMRIGHT", -6, 0)
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
end

-- What a tab says without words. Open: a golden line. Running: a green dot in its corner. Something new: how much.
local function Marks(tab)
  Line(tab, "gold")
  tab.on = MooSkin.Fill(UI.Art(tab, "Dot", 0, 0, 6, 6, "OVERLAY"), "good")
  UI.Corner(tab.on, -2, -2)

  -- what lies on top of the picture
  local top = CreateFrame("Frame", nil, tab)

  top:SetAllPoints()
  tab.badge = MooSkin.Fill(UI.Art(top, "Soft", 0, 0, 17, 12), "gold")
  tab.badge:ClearAllPoints()
  tab.badge:SetPoint("TOPRIGHT")
  tab.count = UI.Line(top, "GameFontHighlightSmall", SIZE - 18, -1, 18, "CENTER")
  tab.count:ClearAllPoints()
  tab.count:SetPoint("CENTER", tab.badge)
  MooSkin.Ink(tab.count, "ongold")

  -- a word says the same with its color, and with a number behind it
  function tab:Mark(open, runs, count)
    local words = BN.BarLook() == "text"

    count = count > 99 and 99 or count
    self:Look(open and "tabon" or "quiet")
    UI.Show(self.under, open)
    UI.Show(self.on, runs and (words or count == 0))
    UI.Show(self.badge, count > 0 and not words)
    self.badge:SetWidth(count > 9 and 17 or 11)
    self.count:SetText(count > 0 and not words and count or "")

    if words then
      self:Say(count > 0 and " " .. UI.GOLD .. count .. "|r" or "", open and "goldink" or runs and "good" or nil)
    end
  end
end

local HORSE = "Interface\\Icons\\Ability_Mount_RidingHorse"

local function Tab(parent, page)
  -- the one for your mounts does more than opening its page
  local rides = page.name == "stable"

  local tab = UI.Button(parent, "", 0, 0, SIZE, function(self, which)
    if IsAltKeyDown() then
      BN.Stars.Toggle(page.name)
    elseif rides and which == "RightButton" then
      BN.Stable.Ride()
    elseif rides and IsShiftKeyDown() then
      BN.Stable.Macro("mounts")
    elseif rides then
      Collections(page)
    elseif which == "RightButton" then
      GameTooltip:Hide()
      Lines(self, page)
    else
      Modules.Click(page)
    end
  end, "quiet", SIZE)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  tab.page = page.name
  tab.stays = function(which) return which == "RightButton" and not rides or IsAltKeyDown() end

  function tab.set(value)
    if value == "star" then
      BN.Stars.Toggle(page.name)
    else
      tab.bar:Picked()
      BN.Switch.Ask(page.name, false)
    end
  end

  if rides then
    tab.icon = UI.Icon(tab, 2, -2, SIZE - 4, "ARTWORK")
    tab.icon:SetTexture(HORSE)
  else
    tab.icon = UI.Moo(tab, page.moo, 1, -1, SIZE - 2, "ARTWORK")
  end

  UI.Signs(tab, page.name, { tab.icon })

  Marks(tab)
  UI.Tip(tab, rides and "Mounts and companions" or page.title .. (page.second and " " .. page.second or ""), function()
    if rides then
      return BN.Tongue("Click: your collections, with a picture of each mount and companion.") .. "\n" .. BN.Tongue("Right-click: up on one of the mounts that you like, or down from it.") .. "\n" ..
        BN.Tongue("Shift-click: a macro for that, for your action bar.") .. "\n" .. BN.Tongue("Alt-click: one of your favorites, or not any more.")
    end

    -- not every page has something to say about how it stands right now
    local has = page.has and page.has()

    if BN.Stars.Rests(page.name) then
      return BN.Tongue(page.tip) .. "\n\n" .. BN.Tongue("It's paused right now. Click: it's back and opens.")
    end

    return BN.Tongue(page.tip) .. (has and "\n\n" .. BN.Tongue(has) or "") .. (page.running and page.running() and "\n\n" .. UI.GREEN .. BN.Tongue("It's on right now.") .. "|r" or "") .. "\n\n" .. BN.Tongue(Modules.IsOpen(page) and
      "Click: closes it again." or "Click: opens it.") .. "\n" .. BN.Tongue("Right-click: one of your favorites, or switches this module off.")
  end)

  function tab:Draw()
    self:SetAlpha(BN.Stars.Rests(page.name) and 0.5 or 1)
    self:Mark(Modules.IsOpen(page), page.running and page.running() and true or false, page.badge and page.badge() or 0)
  end

  return tab
end

-- the first tab isn't a page: it finds anything
local function Glass(parent)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function() BN.Seek.Open() end, "quiet", SIZE)
  local glass = UI.Flat(tab, 35, 4, -4, SIZE - 8, "ARTWORK")

  MooSkin.Fill(glass, "goldink")
  tab.key = "seek"
  UI.Signs(tab, "seek", { glass })
  UI.Tip(tab, "Find anything", "Modules, settings, mounts, Echoes, affixes, builds, and answers to a question in plain words. /bull find does the same.")

  function tab:Draw()
    self:Look(BN.Seek.IsOpen() and "tabon" or "quiet")
  end

  return tab
end

-- the last tab isn't a page: it shows your Torment, and a click opens the list with all levels
local function Ladder(parent)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function(self) BN.Torment.OpenList(self) end, "quiet", SIZE)

  tab.key, tab.stays = "torment", function() return true end
  tab.short = function()
    local short = BN.Torment.Short()

    return short == "N" and "Normal" or short
  end
  UI.Signs(tab, "torment", { UI.Moo(tab, 15, 1, -1, SIZE - 2, "ARTWORK") })
  -- a small flame, and the level below it
  MooSkin.Fill(tab.glyph, "warn")
  tab.glyph:SetWidth(FLAME)
  tab.glyph:SetHeight(FLAME)
  tab.glyph:ClearAllPoints()
  tab.glyph:SetPoint("TOP", 0, -1)

  local top = CreateFrame("Frame", nil, tab)

  top:SetAllPoints()
  -- tab.back is the button's own one
  tab.plate = CreateFrame("Frame", nil, tab)
  tab.plate:SetPoint("BOTTOMLEFT", 1, 1)
  tab.plate:SetPoint("BOTTOMRIGHT", -1, 1)
  tab.plate:SetHeight(12)
  MooSkin.Fill(UI.Soft(tab.plate, nil, 4), "ground", 0.85)
  top:SetFrameLevel(tab.plate:GetFrameLevel() + 1)
  tab.count = UI.Line(top, "GameFontHighlightSmall", 0, 0, SIZE, "CENTER")
  tab.count:ClearAllPoints()
  tab.count:SetPoint("BOTTOM", 0, 1)
  UI.Tip(tab, "Your Torment", function() return BN.Torment.Words() .. "\n\n" .. BN.Torment.Tip() end)

  function tab:Draw()
    local look, waits = BN.BarLook(), BN.Torment.Waits()
    local short = BN.Torment.Short()

    self:Look(MooLadder.IsOpen(self) and "tabon" or "quiet")
    UI.Show(self.plate, look == "moo")
    -- the small one only has room for the number
    self.count:SetText(look ~= "text" and (waits and UI.EMBER or UI.GOLD) .. (look == "plain" and gsub(short, "^T(%d)", "%1") or short) .. "|r" or "")

    if look == "text" then
      self:Say("", waits and "warn" or "goldink")
    end
  end

  return tab
end

-- The windows without a tab of their own. Most of them come up by themselves in the place of others, but one doesn't have to wait for that: { page, words, tip, under = the heading in the list of the three dots }
local MORE = {
  { "gauge", "What it costs", "How much memory each module needs and how long it works, with the switches beside that.", extra = "memory ram cpu lag fps stutter slow performance diagnostics usage load heavy" },
  { "picker", "Echo picker", "A small window: takes Echoes for you or shows the best one, says what's missing, and hunts for it with orbs.", under = "Echoes" },
  { "lasso", "Echo Lasso", "Are you after one single Echo? It's caught as soon as it comes up, or orbs hunt for exactly that one.", moo = 3, extra =
    "lasso hunt hunting echo echoes one single specific certain rope catch orbs orb lost memories reroll rerolls", under = "Echoes" },
  { "myown", "Make your own build", "You pick every Echo yourself, each card tells you about itself, and what you take is written down.", under = "Echoes" },
  { "echoes", "My Echoes", "What you have, what your build still lacks, and all that there are.", under = "Echoes" },
  { "prestige", "Prestige", "What it brings, and what to do before.", under = "Echoes" },
  { "anvil", "Affix forge", "Put affixes on your gear, or learn new ones.", under = "Trade" },
  { "moomog", "Moomog", "The looks of your gear, with a mirror.", under = "Trade" },
  { "vendor", "Vendor", "It comes by itself when you talk to one. Here it shows what's in your bags, and with your Toolbelt it opens a vendor right here.", under = "Trade" },
  { "bag", "One bag", "Your bags at the left, and next to them your bank, the Extra bank or Moo's Piggy Bank. It comes by itself at every bank.", panel = true, under = "Trade" },
  { "nodes", "Herbs, ore, chests and pools", "What's around you, when the next one is due, and Moophisto leads you from one to the next.", under = "Trade" },
  { "friends", "Friends and guild", "Who's online, and what each of them plays. It also comes with the game's key for friends.", under = "People" },
}

local function Panel()
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Window) == "function" and panel or nil
end

BN.MOREWINDOWS = MORE

local TOMES = { picker = true, myown = true, lasso = true }    -- these are no pages, and belong to By the Tomes

-- opens one of them
function Modules.Window(name)
  if name == "picker" then
    BN.Picker.Open(true)
  elseif name == "myown" then
    BN.MyOwn.Open(true)
  elseif name == "lasso" then
    BN.ShowLasso()
  elseif name == "bag" then
    BN.Call(Panel().Window, name, true)
  else
    BN.OpenPage(name)
  end
end

-- the button with three dots: a click shows the list with these windows
function Modules.Dots(parent, x, y, size)
  local dots = UI.Button(parent, "", x, y, size, function(self)
    local list, under = {}, nil

    -- whoever doesn't want to be taught has no tab for it
    list[1] = BN.School.Holds("school") and { "school", "Moo School", "The guide to Ebonhold, by topic." } or nil

    for _, one in ipairs(MORE) do
      local there = (one.panel and Panel() or not one.panel and (TOMES[one[1]] and BN.Switch.On("tomes") or BN.HasPage(one[1]))) and not BN.School.HoldsWindow(one[1])

      if there and one.under ~= under then
        under = one.under
        list[#list + 1] = { false, under, head = true }
      end

      list[#list + 1] = there and one or nil
    end

    UI.Menu(self, list, nil, 150)
  end, "quiet", size)

  dots.set = Modules.Window

  dots.points = {}

  for index = -1, 1 do
    local point = UI.Art(dots, "Dot", size / 2 - 2.5 + index * size / 4.4, 2.5 - size / 2, 5, 5, "OVERLAY")

    MooSkin.Fill(point, "ink")
    dots.points[index + 2] = point
  end

  UI.Tip(dots, "More pages", "Friends and guild, Moomog, My Echoes, the affix forge, prestige, vendor and banks.")

  return dots
end

-- One tab for all modules under a heading, see Heads.lua: a click lists them, and another click opens one or closes it again
local function Head(parent, head)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function(self)
    local list = {}

    for index, page in ipairs(BN.Heads.Pages(head)) do
      local count = page.badge and page.badge() or 0

      list[index] = { page.name, page.title .. (page.second and " " .. page.second or "") .. (count > 0 and " (" .. count .. ")" or ""), page.tip, Modules.IsOpen(page) }
    end

    PlaySound("igMainMenuOptionCheckBoxOn")
    UI.Menu(self, list, nil, 150)
  end, "quiet", SIZE)

  function tab.set(name)
    tab.bar:Picked()

    for _, page in ipairs(BN.Pages()) do
      if page.name == name then
        Modules.Click(page)
      end
    end
  end

  tab.head, tab.key = head[1], "*" .. head[1]
  tab.stays = function() return true end
  tab.icon = UI.Moo(tab, head[3], 1, -1, SIZE - 2, "ARTWORK")
  UI.Signs(tab, head[6], { tab.icon })
  Marks(tab)
  UI.Tip(tab, head[2], function()
    local names = {}

    for index, page in ipairs(BN.Heads.Pages(head)) do
      names[index] = BN.Tongue(page.title) .. (page.second and " " .. page.second or "")
    end

    return BN.Tongue(head[5]) .. "\n\n" .. table.concat(names, ", ")
  end)

  function tab:Draw()
    local open, runs, count = false, false, 0

    for _, page in ipairs(BN.Heads.Pages(head)) do
      open, runs = open or Modules.IsOpen(page), runs or page.running and page.running() and true or false
      count = count + (page.badge and page.badge() or 0)
    end

    self:Mark(open, runs, count)
  end

  return tab
end

-- A quick function: starts one of the activities, which wakes the modules that belong to it and rests the others, and opens its window
local function Do(parent, one)
  local key = one.key
  local tab = UI.Button(parent, "", 0, 0, SIZE, function(self, which)
    if which == "RightButton" then
      GameTooltip:Hide()
      UI.Menu(self, { { "all", "Everything again", "All of your modules are back, as they were before." }, { "star", "Take it off the bar" } }, nil, 150)
    else
      BN.Stars.Do(key)
    end
  end, "quiet", SIZE)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  tab.key = "do:" .. key
  tab.stays = function(which) return which == "RightButton" end

  function tab.set(value)
    if value == "all" then
      tab.bar:Picked()
      BN.Stars.Do("everything")
    else
      BN.Stars.Set(tab.key, false)
    end
  end

  tab.icon = UI.Moo(tab, one.moo or 1, 1, -1, SIZE - 2, "ARTWORK")
  UI.Signs(tab, BN.Stars.Sign(one), { tab.icon })
  Line(tab, "good")
  UI.Tip(tab, one.name, function()
    return BN.Tongue(one.tip) .. "\n\n" .. BN.Tongue(BN.Stars.Now() == key and "It's on right now." or key == "everything" and "Click: all of your modules are back." or
      "Click: brings what belongs to it, and everything else is paused.") .. "\n" .. BN.Tongue("Right-click: everything again, or take it off the bar.")
  end)

  function tab:Draw()
    local on, waits = BN.Stars.Now() == key, select(2, BN.Stars.Now()) == key

    self:Look(on and "tabon" or "quiet")
    UI.Show(self.under, on)

    if BN.BarLook() == "text" then
      self:Say(waits and " ..." or "", on and "good" or nil)
    end
  end

  return tab
end

-- On the bar with the favorites, as long as there are none
local function Pick(parent)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function() BN.Stars.Pick(small.head) end, "quiet", SIZE)
  local art = tab:CreateTexture(nil, "ARTWORK")

  art:SetTexture(UI.STAR)
  art:SetVertexColor(MooSkin.Tone("gold"))
  art:SetPoint("TOPLEFT", 6, -6)
  art:SetWidth(SIZE - 12)
  art:SetHeight(SIZE - 12)
  tab.key = "pick"
  tab.stays = function() return true end
  tab.Draw = function() end
  UI.Signs(tab, { icon = UI.STAR, nil, 0.22, 0.24, 0.285, "Pick your favorites" }, { art })
  tab.glyph:SetVertexColor(MooSkin.Tone("gold"))
  UI.Tip(tab, "Pick your favorites", "Your favorite modules, and quick functions like professions or portals, on a small bar of their own.")

  return tab
end

-- Each bar keeps the tabs that it has made: the name of a page, of a heading with a star in front of it, or of a quick function with "do:" -> its tab
local function Put(on, key, make, one)
  local tab = on.all[key] or make(on.body, one)

  on.all[key], tab.bar = tab, on
  tab:Show()
  tab:Star(on == bar and (BN.Stars.Quick(key) and BN.Stars.Starred(one) or not BN.Stars.Quick(key) and BN.Stars.Has(key)))
  on.tabs[#on.tabs + 1] = tab

  -- a list closes when something in it has been clicked
  if not tab.picks then
    tab.picks = true
    tab:HookScript("OnClick", function(self, which)
      if not (self.stays and self.stays(which)) then
        on:Picked()
      end
    end)
  end
end

local function Clear(on)
  for _, tab in pairs(on.all) do
    tab:Hide()
  end

  on.tabs = {}
end

-- The favorites without those that a quick function stands for already: one tab is enough, and that one has the star
local function Alone(pages, quick)
  local list = {}

  for _, page in ipairs(pages) do
    list[#list + 1] = not BN.Stars.DoneBy(page.name, quick) and page or nil
  end

  return list
end

-- the tabs of all modules that are on, and those that are always there
function Modules.Fill()
  if small then
    Clear(small)

    local quick = BN.Stars.Doing()

    for _, one in ipairs(quick) do
      Put(small, "do:" .. one.key, Do, one)
    end

    for _, page in ipairs(Alone(BN.Stars.Pages(), quick)) do
      Put(small, page.name, Tab, page)
    end

    if not small.tabs[1] then
      Put(small, "pick", Pick)
    end

    small:Arrange()
  end

  if not bar then
    return
  end

  Clear(bar)
  Put(bar, "seek", Glass)

  -- with a bar of their own the quick functions are only there
  local quick = BN.opt.favbar and {} or BN.Stars.Doing()

  for _, one in ipairs(quick) do
    Put(bar, "do:" .. one.key, Do, one)
  end

  -- the favorites come first. Then your mounts and companions, so that one finds them without looking for them.
  local pages, first = {}, {}

  for _, page in ipairs(Alone(BN.Stars.Pages(), quick)) do
    first[page.name] = not BN.Stars.Rests(page.name)
    pages[#pages + 1] = first[page.name] and page or nil
  end

  local stars = #pages

  for _, page in ipairs(BN.Heads.OnBar() and {} or BN.Pages()) do
    if first[page.name] or BN.Stars.Has(page.name) and BN.Stars.DoneBy(page.name, quick) then
      -- it's there already
    elseif page.name == "stable" then
      table.insert(pages, stars + 1, page)
    else
      pages[#pages + 1] = page
    end
  end

  for index, page in ipairs(pages) do
    if index <= stars then
      Put(bar, page.name, Tab, page)
    end
  end

  for _, head in ipairs(BN.Heads.OnBar() and BN.Heads.LIST or {}) do
    if BN.Heads.Pages(head)[1] then
      Put(bar, "*" .. head[1], Head, head)
    end
  end

  for index = stars + 1, #pages do
    Put(bar, pages[index].name, Tab, pages[index])
  end

  Put(bar, "more", function() return bar.dots end)

  -- nobody needs that one before he has heard of it
  if not BN.School.Holds("torment") then
    Put(bar, "torment", Ladder)
  end

  bar:Arrange()
end

local function Build()
  -- at the upper edge of the screen, where neither the window nor the pointer is
  bar = UI.Strip({ name = "BullNecessitiesModules", place = "modules", old = 48 + (#BN.AllPages() + 1) * (SIZE + GAP), top = 4, size = SIZE, way = "modway", fold = "modfold", art = "Icon", wide = 19,
    sign = "Bull", title = BN.TITLE, words = "A tab for every module. Drag the bar by any part of it. Click: closes all windows, and opens them again.", click = function() BN.Toggle() end, hide = function()
    Modules.Set(false)
    BN.Say("The bar with the modules is hidden. /bull modules brings it back, or the settings.")
  end, more = function() return BN.Stars.Lines() end, set = function(value) BN.Stars.Chosen(value, bar.head) end, hint = "Right-click: hides the whole bar. /bull modules brings it back.", after = function()
      BN.FitWindow()
      BN.Purse.Seat()
    end })

  bar.all = {}
  bar.dots = Modules.Dots(bar.body, 0, 0, SIZE)
  UI.Signs(bar.dots, "more", bar.dots.points)
  MooSkin.Fill(bar.dots.glyph, "ink")
  bar.dots.Draw = function() end
  bar.dots.key, bar.dots.stays = "more", function() return true end
  bar.dots.set = function(name)
    bar:Picked()
    Modules.Window(name)
  end
  Modules.Fill()
end

-- the bar with nothing but the favorites
local function BuildSmall()
  small = UI.Strip({ name = "BullNecessitiesFavorites", place = "favorites", old = 0, y = -160, size = SIZE, way = "favway", fold = "favfold", art = "Icon", wide = 19, short = "Fav",
    title = "Your favorites", words = "The modules with a star, and your quick functions. Drag the bar by any part of it. Click: pick what's on it.", click = function(head) BN.Stars.Pick(head) end, hide = function()
    BN.Stars.SetBar(false)
    BN.Say("The bar with your favorites is hidden. /bull favorites brings it back, or the settings.")
  end, more = function() return BN.Stars.Lines(true) end, set = function(value) BN.Stars.Chosen(value, small.head) end, hint = "Right-click: hides the whole bar. /bull favorites brings it back." })

  small.all = {}
  small.head.art:SetTexture(UI.STAR)
  small.head.art:SetVertexColor(MooSkin.Tone("gold"))
  small.head.horns:SetTexture(UI.STAR)
  small.head.horns:SetTexCoord(0, 1, 0, 1)
  small.head.horns:SetVertexColor(MooSkin.Tone("gold"))
  Modules.Fill()
end

function Modules.Set(on)
  -- whoever asks for it with MooUI on wants to have both
  if on and BN.MooUI and BN.MooUI.Alone() then
    BN.opt.mooalone = false
  end

  BN.opt.modules = on and true or false
  BN.Changed()
end

-- the way in: it's there, and it isn't folded up
function Modules.Unfold()
  BN.opt.modules = true

  if BN.MooUI and BN.MooUI.Alone() then
    BN.opt.mooalone = false
  end

  BN.Refresh()

  if bar and bar.folded then
    bar:Fold(false)
  end
end

function Modules.Frame()
  return bar
end

function Modules.Favorites()
  return small
end

-- the tabs of the modules that have their window in another addon, for the tour
function Modules.Others()
  local list = {}

  for _, page in ipairs(bar and BN.Pages() or {}) do
    list[#list + 1] = page.go and bar.all[page.name] or nil
  end

  return list
end

function Modules.Shown()
  return bar ~= nil and bar:IsShown() and true or false
end

local HEAD_WIDE = 150                   -- Moophisto and his horns, from the middle of the window to each side

-- the lower edge of the bar when it hangs over the window, where Moophisto looks over its edge, in the units of the screen
function Modules.Above(window)
  local left, _, right, top = MooSize.Rect(window)

  if left and Modules.Shown() then
    local one, low, two = MooSize.Rect(bar)
    local x, far = (left + right) / 2, HEAD_WIDE * MooSize.K(window)

    return one and low >= top and one < x + far and two > x - far and low or nil
  end
end

-- its lower edge as long as it lies open at the upper edge of the screen, where it begins: the purse starts below it
function Modules.Low()
  if Modules.Shown() and not bar.folded and BN.Way("modway") ~= "drop" then
    local left, low, right, top = MooSize.Rect(bar)
    local middle = UIParent:GetWidth() / 2

    return left and left < middle and right > middle and top > UIParent:GetHeight() - 20 and low > UIParent:GetHeight() * 0.7 and low or nil
  end
end

-- Where something of the bars is on the screen right now, for whoever points at it. name: of a page, or "seek", "more", "torment", "*" and the name of a heading, or "do:" and the name of an activity.
-- Returns the tab; or the button that opens its bar, and "folded"; or nil when no bar with it is on the screen.
local function Spot(name)
  local shut

  for _, on in ipairs({ bar or false, small or false }) do
    for _, tab in ipairs(on and on:IsVisible() and on.tabs or {}) do
      if tab.page == name or tab.key == name then
        if tab:IsVisible() then
          return tab
        end

        shut = shut or on.fold
      end
    end
  end

  return shut, shut and "folded" or nil
end

-- a favorite can be there as the quick function that opens it
function Modules.Spot(name)
  local tab, folded = Spot(name)

  for _, one in ipairs(not tab and BN.Stars.Doing() or {}) do
    if BN.Stars.DoneBy(name, { one }) then
      return Spot("do:" .. one.key)
    end
  end

  if tab and not folded then
    return tab
  end

  return tab, folded
end

-- its tab, when that one shows
function Modules.TabOf(name)
  local tab, folded = Spot(name)

  return not folded and tab or nil
end

local function Tabs()
  for _, on in ipairs({ bar or false, small or false }) do
    if on and on:IsShown() and not on.folded then
      for _, tab in ipairs(on.tabs) do
        tab:Draw()
      end

      on:Settle()
    end
  end
end

BN.Start(function()
  local seen

  BN.View(function()
    if BN.opt.modules and not bar then
      Build()
    end

    if BN.opt.favbar and not small then
      BuildSmall()
    end

    -- an activity has changed what's on
    local now = BN.Stars.State()

    if seen ~= now then
      seen = now
      Modules.Fill()
    end

    if small then
      UI.Show(small, BN.opt.favbar)
    end

    if bar then
      UI.Show(bar, BN.opt.modules and not (BN.MooUI and BN.MooUI.Alone()))
      BN.FitWindow()
    end

    Tabs()
  end)

  -- the windows of the other addons open and close without telling
  BN.Every(1, Tabs)

  -- whoever knows the addon already hears once that this is new
  if not BN.db.knowsModules then
    BN.db.knowsModules = true

    if not BN.opt.first and BN.opt.modules then
      BN.Say("New: a bar with a tab for every module. Drag it by the bull at its left, fold it up with the minus, or right-click the minus to hide it.")
    end
  end
end)
