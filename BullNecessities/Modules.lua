-- The bar with the modules: a tab for every page of the window, right on the screen. A click opens one, a second click closes it again. Like the bar of the Toolbelt it folds
-- up to a small piece, unfolds in the direction that you like, can be dragged anywhere, and goes away with a right-click (Strip.lua).

local _, BN = ...

local UI = BN.UI
local format = string.format

local SIZE, GAP = 32, 4                 -- the tabs of the bar

local Modules = {}

BN.Modules = Modules

local bar

-- Does its page show right now? Some doors lead to a window of another addon, and those say it themselves.
function Modules.IsOpen(page)
  if page.open then
    return page.open() and true or false
  end

  return BN.PageOpen(page.name)
end

function Modules.Click(page)
  if not Modules.IsOpen(page) then
    PlaySound("igCharacterInfoTab")
    BN.OpenPage(page.name)
  elseif page.shut then
    page.shut()
  else
    BN.ClosePage(page.name)
  end

  BN.Changed()
end

local function Tab(parent, page)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function(_, which)
    if which == "RightButton" then
      GameTooltip:Hide()
      BN.Switch.Ask(page.name, false)
    else
      Modules.Click(page)
    end
  end, "quiet", SIZE)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  tab.icon = UI.Moo(tab, page.moo, 1, -1, SIZE - 2, "ARTWORK")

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
  tab.badge = UI.Fill(tab, 0.85, 0.42, 0.16, 1, "ARTWORK")
  tab.badge:ClearAllPoints()
  tab.badge:SetPoint("TOPRIGHT")
  tab.badge:SetWidth(17)
  tab.badge:SetHeight(12)
  tab.count = UI.Line(tab, "GameFontHighlightSmall", SIZE - 18, -1, 18, "CENTER")
  UI.Tip(tab, page.title .. (page.second and " " .. page.second or ""), function()
    return BN.Tongue(page.tip) .. (page.has and "\n\n" .. BN.Tongue(page.has()) or "") .. (page.running and page.running() and "\n\n" .. UI.GREEN .. BN.Tongue("It's on right now.") .. "|r" or "") .. "\n\n" .. BN.Tongue(Modules.IsOpen(page) and
      "Click: closes it again." or "Click: opens it.") .. "\n" .. BN.Tongue("Right-click: switches this module off.")
  end)

  function tab:Draw()
    local open, count = Modules.IsOpen(page), page.badge and page.badge() or 0

    self:Look(open and "tabon" or "quiet")
    UI.Show(self.under, open)
    UI.Show(self.on, count == 0 and page.running and page.running())
    UI.Show(self.badge, count > 0)
    self.count:SetText(count > 0 and (count > 99 and "99" or count) or "")
  end

  return tab
end

-- the last tab isn't a page: it shows your Torment, and a click opens the list with all levels
local function Ladder(parent)
  local tab = UI.Button(parent, "", 0, 0, SIZE, function(self) BN.Torment.OpenList(self) end, "quiet", SIZE)

  UI.Moo(tab, 15, 1, -1, SIZE - 2, "ARTWORK")

  local back = UI.Fill(tab, 0.05, 0.03, 0.06, 0.82, "ARTWORK")

  back:ClearAllPoints()
  back:SetPoint("BOTTOMLEFT", 1, 1)
  back:SetPoint("BOTTOMRIGHT", -1, 1)
  back:SetHeight(12)
  tab.count = UI.Line(tab, "GameFontHighlightSmall", 0, -SIZE + 13, SIZE, "CENTER")
  UI.Tip(tab, "Your Torment", function() return BN.Torment.Words() .. "\n\n" .. BN.Torment.Tip() end)

  function tab:Draw()
    self:Look(MooLadder.IsOpen(self) and "tabon" or "quiet")
    self.count:SetText((BN.Torment.Waits() and UI.EMBER or UI.GOLD) .. BN.Torment.Short() .. "|r")
  end

  return tab
end

-- The windows without a tab of their own. Most of them come up by themselves in the place of others, but one doesn't have to wait for that: { page, words, tip }
local MORE = {
  { "friends", "Friends and guild", "Who's online, and what each of them plays. It also comes with the game's key for friends." },
  { "moomog", "Moomog", "The looks of your gear, with a mirror." },
  { "echoes", "My Echoes", "What you have, what your build still lacks, and all that there are." },
  { "ash", "Ash tree", "The whole skill tree as a map, to spend your ashes on." },
  { "anvil", "Affix forge", "Put affixes on your gear, or learn new ones." },
  { "prestige", "Prestige", "What it brings, and what to do before." },
  { "vendor", "Vendor", "It comes by itself when you talk to one. Here it shows what's in your bags, and with your Toolbelt it opens a vendor right here." },
  { "bag", "One bag for all banks", "The game's bank, the Extended bank and Moo's Piggy Bank in one window. It comes by itself at every bank.", panel = true },
}

local function Panel()
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Window) == "function" and panel or nil
end

-- the button with three dots: a click shows the list with these windows
function Modules.Dots(parent, x, y, size)
  local dots = UI.Button(parent, "", x, y, size, function(self)
    local list = {}

    for _, one in ipairs(MORE) do
      list[#list + 1] = (one.panel and Panel() or not one.panel and BN.HasPage(one[1])) and one or nil
    end

    UI.Menu(self, list, nil, 150)
  end, "quiet", size)

  function dots.set(name)
    if name == "bag" then
      BN.Call(Panel().Window, name, true)
    else
      BN.OpenPage(name)
    end
  end

  for index = -1, 1 do
    UI.Art(dots, "Dot", size / 2 - 2.5 + index * size / 4.4, 2.5 - size / 2, 5, 5, "OVERLAY"):SetVertexColor(1, 0.82, 0.45)
  end

  UI.Tip(dots, "More windows", "Friends and guild, Moomog, My Echoes, the ash tree, the affix forge, prestige, vendor and banks.")

  return dots
end

local all = {}                          -- the name of a page -> its tab

-- the tabs of all modules that are on, and the two that are always there
function Modules.Fill()
  if not bar then
    return
  end

  for _, tab in pairs(all) do
    tab:Hide()
  end

  bar.tabs = {}

  for index, page in ipairs(BN.Pages()) do
    all[page.name] = all[page.name] or Tab(bar.body, page)
    all[page.name]:Show()
    bar.tabs[index] = all[page.name]
  end

  bar.tabs[#bar.tabs + 1] = bar.dots
  bar.tabs[#bar.tabs + 1] = bar.ladder
  bar:Arrange()
end

local function Build()
  -- at the upper edge of the screen, where neither the window nor the pointer is
  bar = UI.Strip({ name = "BullNecessitiesModules", place = "modules", old = 48 + (#BN.AllPages() + 1) * (SIZE + GAP), top = 4, size = SIZE, way = "modway", fold = "modfold", art = "Icon", wide = 19,
    title = BN.TITLE, words = "A tab for every module. Drag the bar here. Click: closes all windows, and opens them again.", click = function() BN.Toggle() end, hide = function()
    Modules.Set(false)
    BN.Say("The bar with the modules is hidden. /bull modules brings it back, or the settings.")
  end, hint = "Right-click: hides the whole bar. /bull modules brings it back.", after = function() BN.FitWindow() end })

  bar.dots = Modules.Dots(bar.body, 0, 0, SIZE)
  bar.dots.Draw = function() end
  bar.ladder = Ladder(bar.body)
  Modules.Fill()
end

function Modules.Set(on)
  BN.opt.modules = on and true or false
  BN.Changed()
end

-- the way in: it's there, and it isn't folded up
function Modules.Unfold()
  BN.opt.modules = true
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

local function Tabs()
  for _, tab in ipairs(bar and bar:IsShown() and not bar.folded and bar.tabs or {}) do
    tab:Draw()
  end
end

BN.Start(function()
  BN.View(function()
    if BN.opt.modules and not bar then
      Build()
    end

    if bar then
      UI.Show(bar, BN.opt.modules)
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
