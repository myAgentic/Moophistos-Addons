-- The bar with the modules: a tab for every page of the window, right on the screen. A click opens one, a second click closes it again. Like the bar of the Toolbelt it folds
-- up to a small piece, can be dragged anywhere, and goes away with a right-click.

local _, BN = ...

local UI = BN.UI
local format = string.format

local SIZE, GAP = 32, 4                 -- the tabs of the bar
local HEAD = 22                         -- what's left of them: something to hold the bar by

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
    BN.CloseWindow()
  end

  BN.Changed()
end

local function Tab(parent, page, x)
  local tab = UI.Button(parent, "", x, -GAP, SIZE, function() Modules.Click(page) end, "quiet", SIZE)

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
    return BN.Tongue(page.tip) .. (page.running and page.running() and "\n\n" .. UI.GREEN .. BN.Tongue("It's on right now.") .. "|r" or "") .. "\n\n" .. BN.Tongue(Modules.IsOpen(page) and
      "Click: closes it again." or "Click: opens it.")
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

local function Build()
  local pages = BN.Pages()

  bar = CreateFrame("Frame", "BullNecessitiesModules", UIParent)
  bar:SetFrameStrata("MEDIUM")
  bar:SetWidth(HEAD + #pages * (SIZE + GAP) + 26)
  bar:SetHeight(SIZE + 2 * GAP)
  UI.Fill(bar, 0.075, 0.057, 0.1, 0.88)
  UI.Edge(bar, 0.55)
  UI.Drag(bar, "modules", BN.FitWindow)

  -- at the upper edge of the screen, where neither the window nor the pointer is
  if BN.Place("modules") then
    UI.Place(bar, "modules")
  else
    bar:SetPoint("TOP", 0, -4)
  end

  bar.tabs = {}

  local body = UI.Body(bar)

  for index, page in ipairs(pages) do
    bar.tabs[index] = Tab(body, page, HEAD + (index - 1) * (SIZE + GAP))
  end

  -- something to hold it by, and a click on it opens the window
  local head = CreateFrame("Button", nil, bar)

  head:SetPoint("TOPLEFT", 2, -10)
  head:SetWidth(19)
  head:SetHeight(20)
  UI.Art(head, "Icon", 0, 0, 19)
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart", function() bar:GetScript("OnDragStart")(bar) end)
  head:SetScript("OnDragStop", function() bar:GetScript("OnDragStop")(bar) end)
  head:SetScript("OnClick", function() BN.Toggle() end)
  UI.Tip(head, BN.TITLE, "A tab for every module. Drag the bar here. Click: opens and closes the window.")

  -- folded up only the small picture is left of it
  UI.Fold(bar, 39, SIZE + 2 * GAP, -1, -1, 13, function(folded) BN.opt.modfold = folded end, function()
    Modules.Set(false)
    BN.Say("The bar with the modules is hidden. /bull modules brings it back, or the settings.")
  end, "Right-click: hides the whole bar. /bull modules brings it back.")

  if BN.opt.modfold then
    bar:Fold(true)
  end
end

function Modules.Set(on)
  BN.opt.modules = on and true or false
  BN.Changed()
end

function Modules.Shown()
  return bar ~= nil and bar:IsShown() and true or false
end

local HEAD_WIDE = 150                   -- Moophisto and his horns, from the middle of the window to each side

-- the lower edge of the bar when it hangs over the window, where Moophisto looks over its edge
function Modules.Above(window)
  local x, top = window:GetCenter(), window:GetTop()
  local low = Modules.Shown() and bar:GetBottom()

  return x and low and low >= top and bar:GetLeft() < x + HEAD_WIDE and bar:GetRight() > x - HEAD_WIDE and low or nil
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
