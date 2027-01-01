-- The bar with the modules: a tab for every page of the window, right on the screen. A click opens one, a second click closes it again. Like the bar of the Toolbelt it folds
-- up to a small piece, unfolds in the direction that you like, can be dragged anywhere, and goes away with a right-click (Strip.lua).

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format, gsub = string.format, string.gsub

local SIZE, GAP = 32, 4                 -- the tabs of the bar
local FLAME = 15                        -- the simple icon for the Torment

local Modules = {}

BN.Modules = Modules

local bar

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

local HORSE = "Interface\\Icons\\Ability_Mount_RidingHorse"

local function Tab(parent, page)
  -- the one for your mounts does more than opening its page
  local rides = page.name == "stable"

  local tab = UI.Button(parent, "", 0, 0, SIZE, function(_, which)
    if rides and which == "RightButton" then
      BN.Stable.Ride()
    elseif rides and IsShiftKeyDown() then
      BN.Stable.Macro("mounts")
    elseif rides then
      Collections(page)
    elseif which == "RightButton" then
      GameTooltip:Hide()
      BN.Switch.Ask(page.name, false)
    else
      Modules.Click(page)
    end
  end, "quiet", SIZE)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  tab.page = page.name

  if rides then
    tab.icon = UI.Icon(tab, 2, -2, SIZE - 4, "ARTWORK")
    tab.icon:SetTexture(HORSE)
  else
    tab.icon = UI.Moo(tab, page.moo, 1, -1, SIZE - 2, "ARTWORK")
  end

  UI.Signs(tab, page.name, { tab.icon })

  -- open: a golden line below it, like at the bar of the Toolbelt
  tab.under = tab:CreateTexture(nil, "OVERLAY")
  tab.under:SetTexture(0.93, 0.68, 0.24, 1)
  tab.under:SetPoint("BOTTOMLEFT")
  tab.under:SetPoint("BOTTOMRIGHT")
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
  -- running: a green dot. Something new: how much.
  tab.on = UI.Art(tab, "Dot", SIZE - 10, -2, 8, 8, "OVERLAY")
  tab.on:SetVertexColor(0.5, 0.85, 0.58)
  UI.Corner(tab.on, -2, -2)

  -- what lies on top of the picture
  local top = CreateFrame("Frame", nil, tab)

  top:SetAllPoints()
  tab.badge = UI.Fill(top, 0.85, 0.42, 0.16, 1, "ARTWORK")
  tab.badge:ClearAllPoints()
  tab.badge:SetPoint("TOPRIGHT")
  tab.badge:SetWidth(17)
  tab.badge:SetHeight(12)
  tab.count = UI.Line(top, "GameFontHighlightSmall", SIZE - 18, -1, 18, "CENTER")
  tab.count:ClearAllPoints()
  tab.count:SetPoint("CENTER", tab.badge)
  UI.Tip(tab, rides and "Mounts and companions" or page.title .. (page.second and " " .. page.second or ""), function()
    if rides then
      return BN.Tongue("Click: your collections, with a picture of each mount and companion.") .. "\n" .. BN.Tongue("Right-click: up on one of the mounts that you like, or down from it.") .. "\n" ..
        BN.Tongue("Shift-click: a macro for that, for your action bar.")
    end

    -- not every page has something to say about how it stands right now
    local has = page.has and page.has()

    return BN.Tongue(page.tip) .. (has and "\n\n" .. BN.Tongue(has) or "") .. (page.running and page.running() and "\n\n" .. UI.GREEN .. BN.Tongue("It's on right now.") .. "|r" or "") .. "\n\n" .. BN.Tongue(Modules.IsOpen(page) and
      "Click: closes it again." or "Click: opens it.") .. "\n" .. BN.Tongue("Right-click: switches this module off.")
  end)

  function tab:Draw()
    local open, count = Modules.IsOpen(page), page.badge and page.badge() or 0
    local words, runs = BN.BarLook() == "text", page.running and page.running() and true or false

    count = count > 99 and 99 or count
    self:Look(open and "tabon" or "quiet")
    UI.Show(self.under, open)
    UI.Show(self.on, count == 0 and runs and not words)
    UI.Show(self.badge, count > 0 and not words)
    self.badge:SetWidth(count > 9 and 17 or 11)
    self.count:SetText(count > 0 and not words and count or "")

    -- a word says the same with its color, and with a number behind it
    if words then
      local r, g, b = 0.9, 0.86, 0.92

      if open then
        r, g, b = 1, 0.83, 0.45
      elseif runs then
        r, g, b = 0.5, 0.88, 0.6
      end

      self:Say(count > 0 and " |cffff9a4c" .. count .. "|r" or "", r, g, b)
    end
  end

  return tab
end

-- the first tab isn't a page: it finds anything
local function Glass(parent)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function() BN.Seek.Open() end, "quiet", SIZE)
  local glass = UI.Flat(tab, 35, 4, -4, SIZE - 8, "ARTWORK")

  glass:SetVertexColor(1, 0.82, 0.45)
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

  tab.short = function()
    local short = BN.Torment.Short()

    return short == "N" and "Normal" or short
  end
  UI.Signs(tab, "torment", { UI.Moo(tab, 15, 1, -1, SIZE - 2, "ARTWORK") })
  -- a small flame, and the level below it
  tab.glyph:SetVertexColor(1, 0.62, 0.22)
  tab.glyph:SetWidth(FLAME)
  tab.glyph:SetHeight(FLAME)
  tab.glyph:ClearAllPoints()
  tab.glyph:SetPoint("TOP", 0, -1)

  local top = CreateFrame("Frame", nil, tab)

  top:SetAllPoints()
  tab.back = UI.Fill(top, 0.05, 0.03, 0.06, 0.82, "ARTWORK")
  tab.back:ClearAllPoints()
  tab.back:SetPoint("BOTTOMLEFT", 1, 1)
  tab.back:SetPoint("BOTTOMRIGHT", -1, 1)
  tab.back:SetHeight(12)
  tab.count = UI.Line(top, "GameFontHighlightSmall", 0, 0, SIZE, "CENTER")
  tab.count:ClearAllPoints()
  tab.count:SetPoint("BOTTOM", 0, 1)
  UI.Tip(tab, "Your Torment", function() return BN.Torment.Words() .. "\n\n" .. BN.Torment.Tip() end)

  function tab:Draw()
    local look, waits = BN.BarLook(), BN.Torment.Waits()
    local short = BN.Torment.Short()

    self:Look(MooLadder.IsOpen(self) and "tabon" or "quiet")
    UI.Show(self.back, look == "moo")
    -- the small one only has room for the number
    self.count:SetText(look ~= "text" and (waits and UI.EMBER or UI.GOLD) .. (look == "plain" and gsub(short, "^T(%d)", "%1") or short) .. "|r" or "")

    if look == "text" then
      self:Say("", 1, waits and 0.6 or 0.83, waits and 0.3 or 0.45)
    end
  end

  return tab
end

-- The windows without a tab of their own. Most of them come up by themselves in the place of others, but one doesn't have to wait for that: { page, words, tip }
local MORE = {
  { "friends", "Friends and guild", "Who's online, and what each of them plays. It also comes with the game's key for friends." },
  { "nodes", "Herbs, ore, chests and pools", "What's around you, when the next one is due, and Moophisto leads you from one to the next." },
  { "moomog", "Moomog", "The looks of your gear, with a mirror." },
  { "picker", "Echo picker", "A small window: takes Echoes for you or shows the best one, says what's missing, and hunts for it with orbs." },
  { "lasso", "Echo Lasso", "Are you after one single Echo? It's caught as soon as it comes up, or orbs hunt for exactly that one.", moo = 3, extra =
    "lasso hunt hunting echo echoes one single specific certain rope catch orbs orb lost memories reroll rerolls" },
  { "myown", "Make your own build", "You pick every Echo yourself, each card tells you about itself, and what you take is written down." },
  { "echoes", "My Echoes", "What you have, what your build still lacks, and all that there are." },
  { "anvil", "Affix forge", "Put affixes on your gear, or learn new ones." },
  { "prestige", "Prestige", "What it brings, and what to do before." },
  { "vendor", "Vendor", "It comes by itself when you talk to one. Here it shows what's in your bags, and with your Toolbelt it opens a vendor right here." },
  { "bag", "One bag", "Your bags, your bank, the Extended bank and Moo's Piggy Bank in one window, each with a color of its own. It comes by itself at every bank.", panel = true },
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
    local list = {}

    for _, one in ipairs(MORE) do
      list[#list + 1] = (one.panel and Panel() or not one.panel and (TOMES[one[1]] and BN.Switch.On("tomes") or BN.HasPage(one[1]))) and not BN.School.HoldsWindow(one[1]) and one or nil
    end

    -- whoever doesn't want to be taught has no tab for it
    list[#list + 1] = BN.School.Holds("school") and { "school", "Moo School", "The guide to Ebonhold, by topic." } or nil

    UI.Menu(self, list, nil, 150)
  end, "quiet", size)

  dots.set = Modules.Window

  dots.points = {}

  for index = -1, 1 do
    local point = UI.Art(dots, "Dot", size / 2 - 2.5 + index * size / 4.4, 2.5 - size / 2, 5, 5, "OVERLAY")

    point:SetVertexColor(1, 0.82, 0.45)
    dots.points[index + 2] = point
  end

  UI.Tip(dots, "More windows", "Friends and guild, Moomog, My Echoes, the affix forge, prestige, vendor and banks.")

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
    for _, page in ipairs(BN.Pages()) do
      if page.name == name then
        Modules.Click(page)
      end
    end
  end

  tab.head = head[1]
  tab.icon = UI.Moo(tab, head[3], 1, -1, SIZE - 2, "ARTWORK")
  UI.Signs(tab, head[6], { tab.icon })
  tab.under = tab:CreateTexture(nil, "OVERLAY")
  tab.under:SetTexture(0.93, 0.68, 0.24, 1)
  tab.under:SetPoint("BOTTOMLEFT")
  tab.under:SetPoint("BOTTOMRIGHT")
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
  tab.on = UI.Art(tab, "Dot", SIZE - 10, -2, 8, 8, "OVERLAY")
  tab.on:SetVertexColor(0.5, 0.85, 0.58)
  UI.Corner(tab.on, -2, -2)

  local top = CreateFrame("Frame", nil, tab)

  top:SetAllPoints()
  tab.badge = UI.Fill(top, 0.85, 0.42, 0.16, 1, "ARTWORK")
  tab.badge:ClearAllPoints()
  tab.badge:SetPoint("TOPRIGHT")
  tab.badge:SetWidth(17)
  tab.badge:SetHeight(12)
  tab.count = UI.Line(top, "GameFontHighlightSmall", SIZE - 18, -1, 18, "CENTER")
  tab.count:ClearAllPoints()
  tab.count:SetPoint("CENTER", tab.badge)
  UI.Tip(tab, head[2], function()
    local names = {}

    for index, page in ipairs(BN.Heads.Pages(head)) do
      names[index] = BN.Tongue(page.title) .. (page.second and " " .. page.second or "")
    end

    return BN.Tongue(head[5]) .. "\n\n" .. table.concat(names, ", ")
  end)

  function tab:Draw()
    local open, runs, count = false, false, 0
    local words = BN.BarLook() == "text"

    for _, page in ipairs(BN.Heads.Pages(head)) do
      open, runs = open or Modules.IsOpen(page), runs or page.running and page.running() and true or false
      count = count + (page.badge and page.badge() or 0)
    end

    count = count > 99 and 99 or count
    self:Look(open and "tabon" or "quiet")
    UI.Show(self.under, open)
    UI.Show(self.on, count == 0 and runs and not words)
    UI.Show(self.badge, count > 0 and not words)
    self.badge:SetWidth(count > 9 and 17 or 11)
    self.count:SetText(count > 0 and not words and count or "")

    if words then
      self:Say(count > 0 and " " .. count or "", runs and 0.56 or nil, runs and 0.88 or nil, runs and 0.6 or nil)
    end
  end

  return tab
end

local all = {}                          -- the name of a page, or of a heading with a star in front of it -> its tab

-- the tabs of all modules that are on, and the two that are always there
function Modules.Fill()
  if not bar then
    return
  end

  for _, tab in pairs(all) do
    tab:Hide()
  end

  bar.tabs = { bar.glass }

  -- your mounts and companions come right after it, so that one finds them without looking for them
  local pages = {}

  for _, page in ipairs(BN.Pages()) do
    if page.name == "stable" then
      table.insert(pages, 1, page)
    else
      pages[#pages + 1] = page
    end
  end

  for _, head in ipairs(BN.Heads.OnBar() and BN.Heads.LIST or {}) do
    if BN.Heads.Pages(head)[1] then
      all["*" .. head[1]] = all["*" .. head[1]] or Head(bar.body, head)
      all["*" .. head[1]]:Show()
      bar.tabs[#bar.tabs + 1] = all["*" .. head[1]]
    end
  end

  for _, page in ipairs(BN.Heads.OnBar() and {} or pages) do
    all[page.name] = all[page.name] or Tab(bar.body, page)
    all[page.name]:Show()
    bar.tabs[#bar.tabs + 1] = all[page.name]
  end

  bar.tabs[#bar.tabs + 1] = bar.dots
  -- nobody needs that one before he has heard of it
  bar.tabs[#bar.tabs + 1] = not BN.School.Holds("torment") and bar.ladder or nil
  UI.Show(bar.ladder, not BN.School.Holds("torment"))
  bar:Arrange()
end

local function Build()
  -- at the upper edge of the screen, where neither the window nor the pointer is
  bar = UI.Strip({ name = "BullNecessitiesModules", place = "modules", old = 48 + (#BN.AllPages() + 1) * (SIZE + GAP), top = 4, size = SIZE, way = "modway", fold = "modfold", art = "Icon", wide = 19,
    short = "BN", title = BN.TITLE, words = "A tab for every module. Drag the bar by any part of it. Click: closes all windows, and opens them again.", click = function() BN.Toggle() end, hide = function()
    Modules.Set(false)
    BN.Say("The bar with the modules is hidden. /bull modules brings it back, or the settings.")
  end, more = function()
    return { "headings", BN.Heads.OnBar() and "A tab for each module" or "Modules under headings", "Five tabs instead of one for each module. A click on one of them lists its modules." }
  end, set = function(value)
    if value == "headings" then
      BN.Heads.SetBar(not BN.Heads.OnBar())
    end
  end, hint = "Right-click: hides the whole bar. /bull modules brings it back.", after = function() BN.FitWindow() end })

  bar.glass = Glass(bar.body)
  bar.dots = Modules.Dots(bar.body, 0, 0, SIZE)
  UI.Signs(bar.dots, "more", bar.dots.points)
  bar.dots.glyph:SetVertexColor(1, 0.82, 0.45)
  bar.dots.Draw = function() end
  bar.ladder = Ladder(bar.body)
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

-- the tabs of the modules that have their window in another addon, for the tour
function Modules.Others()
  local list = {}

  for index, page in ipairs(bar and BN.Pages() or {}) do
    list[#list + 1] = page.go and bar.tabs[index] or nil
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

-- its tab in the bar, when that one shows
function Modules.TabOf(name)
  for _, tab in ipairs(bar and bar:IsVisible() and bar.tabs or {}) do
    if tab.page == name and tab:IsVisible() then
      return tab
    end
  end
end

local function Tabs()
  if bar and bar:IsShown() and not bar.folded then
    for _, tab in ipairs(bar.tabs) do
      tab:Draw()
    end

    bar:Settle()
  end
end

BN.Start(function()
  BN.View(function()
    if BN.opt.modules and not bar then
      Build()
    end

    if bar then
      UI.Show(bar, BN.opt.modules and not (BN.MooUI and BN.MooUI.Alone()))
      Tabs()
      BN.FitWindow()
    end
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
