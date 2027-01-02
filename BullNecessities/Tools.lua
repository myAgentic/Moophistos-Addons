-- The tools of the Toolbelt, each in a window of its own. A small bar on the screen has a tab for every one of them, and as many as you like can be
-- open next to each other. The game itself keeps only one of the mailbox, the bank and the auction house open at a time, so their windows show
-- what was there, and open it again when you click on something in them.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Belt = BN.UI, BN.Belt
local format = string.format

local ICON = 30                         -- the tabs of the bar
local FOLDED, BAR = 250, 37             -- a window that's folded up
local ENOUGH = 3                        -- who has so many tools gets the bar without asking for it

local Tools = {}

BN.Tools = Tools

-- { name, words, icon, the book for it in Ebonhold's shop, what it does, view = a view of this addon, page = a window of its own that shows more than the view, panel = a page of Moophisto's Tradesman Panel,
-- live = the game has to open it, too, real = where it works without the book }
local LIST = {
  { "board", "Call board", "INV_Misc_Note_02", "callboard", "Every contract of the board: take it, turn it in, or give it up.", view = "board", real = "next to any call board" },
  { "mail", "Mailbox", "INV_Letter_15", "mail", "Your mail by kind, and one click that empties it.", panel = "mail", live = true, real = "at any mailbox" },
  { "auction", "Auctions", "INV_Misc_Coin_02", "auction", "Buying and selling, tomes and V affixes, in Moophisto's Tradesman Panel.", house = true, real = "at the auction house" },
  { "bank", "Bank", "INV_Box_02", "bank", "Moo's Piggy Bank: gold and things for all of your characters, and where everything is.", panel = "piggy", live = true, real = "at your bank" },
  { "guildBank", "Guild bank", "INV_Misc_Key_04", "guildBank", "The game's own window of your guild's bank." },
  { "anvil", "Affixes", "Trade_Engraving", "anvil", "Learn the affixes of old gear, and put them on your own.", view = "salvage", page = "anvil",
    real = "next to an Enchanted Anvil" },
  { "forge", "Forge", "Trade_BlackSmithing", "forge", "Your recipes and the queue, with a button that places a forge.", panel = "crafts", real = "next to any forge" },
  { "vendor", "Vendor", "INV_Misc_Bag_07_Green", "vendor", "What gets sold, what stays, and repairs.", view = "vendor", real = "at every merchant" },
  { "loot", "Auto loot", "INV_Misc_Eye_01", "loot", "What Scavenger's Eye picks up around you.", view = "loot" },
}

Tools.LIST = LIST

local bar
local windows = {}                      -- view -> its window

local function Panel()
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Window) == "function" and panel or nil
end

function Tools.Find(name)
  for _, tool in ipairs(LIST) do
    if tool[1] == name then
      return tool
    end
  end
end

-- is its window open?
function Tools.IsOpen(tool)
  local panel = Panel()

  if tool.page then
    return BN.PageOpen(tool.page)
  elseif tool.view then
    return windows[tool.view] ~= nil and windows[tool.view]:IsShown() and true or false
  elseif tool.house then
    return panel ~= nil and BN.Call(panel.AtHouse) and true or false
  elseif tool.panel then
    return panel ~= nil and BN.Call(panel.HasWindow, tool.panel) and true or false
  end

  return tool[1] == "guildBank" and _G.GuildBankFrame ~= nil and _G.GuildBankFrame:IsShown() and true or false
end

-- can a click on it do anything? The windows of this addon and of the panel also work without the book: at a real mailbox, bank or merchant.
function Tools.Works(tool)
  return Belt.Owns(tool[4]) or tool.view ~= nil or Panel() ~= nil and (tool.panel or tool.house) and true or false
end

-- The windows for the views of this addon

local NARROW = 1160                     -- a screen that isn't wide enough for two at 85%
local PLACE = "toolbelt_"               -- the names that their places are kept with begin like this

local function BuildWindow(tool)
  local name = "BullNecessitiesTool" .. tool.view
  local window = CreateFrame("Frame", name, UIParent)

  windows[tool.view] = window
  window:SetWidth(BN.WIDE + 20)
  window:SetHeight(Belt.VIEWHIGH + 56)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  UI.Fill(window, 0.085, 0.065, 0.115, 0.985)
  UI.Edge(window, 0.75)
  UI.Drag(window, PLACE .. tool.view)
  tinsert(UISpecialFrames, name)

  local body = UI.Body(window)

  local icon = UI.Icon(window, 10, -7, 22)

  icon:SetTexture("Interface\\Icons\\" .. tool[3])
  UI.Line(window, "GameFontNormalLarge", 42, -10, 200):SetText(tool[2])
  UI.Button(body, "Back to the page", BN.WIDE - 139, -8, 100, function()
    window:Hide()
    BN.OpenPage("belt", tool.view)
  end, "quiet", 21)
  UI.Button(body, "Ebonhold's window", BN.WIDE - 261, -8, 118, function() Tools.Theirs(tool.view) end, "quiet", 21)

  local close = UI.Button(window, "", 0, 0, 21, function() window:Hide() end, "quiet", 21)

  UI.Corner(close, -9, -8)
  UI.Tip(close, "Close")
  UI.Fold(window, FOLDED, BAR, -34, -8, 21)
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 13, 13, "OVERLAY"), "ink")
  window:SetScript("OnShow", BN.Changed)
  window:SetScript("OnHide", function()
    GameTooltip:Hide()
    Belt.TakeView(tool.view, nil)
    BN.Changed()
  end)
end

-- the button for the one that Ebonhold has for the same thing
function Tools.Theirs(view)
  BN.Switch.Theirs(view == "board" and "board" or view == "salvage" and "anvil" or "belt", view == "vendor" and "rules" or view == "loot" and "loot" or nil)
end

-- two of them fit next to each other
local SPOTS = { board = { 290, 85 }, vendor = { -290, 85 }, loot = { 290, -70 } }

-- Its size and its place. They're a bit smaller than the others, and that counts as 100%.
function Tools.Size(tool)
  local window, base = windows[tool.view], UIParent:GetWidth() < NARROW and 0.7 or 0.85

  -- older versions had three sizes, and kept its place in the units of the window
  local place, size, at = PLACE .. tool.view, tonumber(BN.Place("size" .. tool.view)), BN.Place("tool" .. tool.view)

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local k = size and size / 100 or base

    BN.SetPlace(place, { BN.Round(at[1] * k), BN.Round(at[2] * k) })
  end

  if size then
    BN.SetPlace("big_" .. place, BN.Round(size / base))
  end

  BN.SetPlace("tool" .. tool.view, nil)
  BN.SetPlace("size" .. tool.view, nil)
  UI.Sizable(window, place, nil, base)
  UI.Place(window, place, SPOTS[tool.view][1], SPOTS[tool.view][2])
end

function Tools.OpenView(view)
  for _, tool in ipairs(LIST) do
    if tool.view == view and tool.page then
      BN.OpenPage(tool.page)

      return true
    elseif tool.view == view then
      if not windows[view] then
        BuildWindow(tool)
        Tools.Size(tool)
      end

      Belt.TakeView(view, windows[view].body)
      windows[view]:Show()
      windows[view]:Fold(false)
      windows[view]:Raise()
      BN.Changed()

      return true
    end
  end

  return false
end

function Tools.CloseView(view)
  if windows[view] then
    windows[view]:Hide()
  end
end

function Tools.ViewIsOut(view)
  return windows[view] ~= nil and windows[view]:IsShown() and true or false
end

-- The auction house and the guild bank are the game's own windows, at the left and below this one. So when a click here has opened one of them, this window makes room for it.
local called = -99                      -- when that click was

local function MakeRoom()
  if GetTime() - called < 15 then
    called = -99
    BN.CloseWindow(not BN.opt.overview)
  end
end

BN.On("AUCTION_HOUSE_SHOW", MakeRoom)
BN.On("GUILDBANKFRAME_OPENED", MakeRoom)

-- a click on a tab: opens its window, or closes it when it's open
function Tools.Click(tool)
  local panel, open = Panel(), Tools.IsOpen(tool)

  if tool.page then
    if open then
      BN.ClosePage(tool.page)
    else
      BN.OpenPage(tool.page)
    end
  elseif tool.view then
    if open then
      windows[tool.view]:Hide()
    else
      Tools.OpenView(tool.view)
    end
  elseif panel and tool.house then
    called = open and -99 or GetTime()
    BN.Safe(panel.House, not open)
  elseif panel and tool.panel then
    BN.Safe(panel.Window, tool.panel, not open)

    -- the panel's page asks for what it needs, but a fresh look at the mailbox or the bank is why you've clicked
    if tool.live and not open and Belt.Owns(tool[4]) then
      Belt.Use(tool[4])
    end
  elseif open and tool[1] == "guildBank" then
    HideUIPanel(_G.GuildBankFrame)
  elseif Belt.Use(tool[4]) then
    called = GetTime()
  else
    BN.Say(Belt.Ready() and "You don't have this one. It's a book in Ebonhold's shop." or "The server hasn't said yet what you own. Try again in a moment.")
  end

  BN.After(0.3, BN.Changed)
end

-- One tab of the bar, or of the row on the page. here: the page shows this one itself, so a click runs that, and here.on() says whether it does now.
function Tools.Tab(parent, tool, x, y, wide, high, icon, here)
  local tab = UI.Button(parent, "", x, y, wide, function(_, which)
    if which == "RightButton" and Belt.Owns(tool[4]) then
      Belt.Use(tool[4])
    elseif here then
      here.run()
    else
      Tools.Click(tool)
    end
  end, "quiet", high)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  tab.icon = UI.Icon(tab, (wide - icon) / 2, high > icon + 12 and -4 or -(high - icon) / 2, icon, "OVERLAY")
  tab.icon:SetTexture("Interface\\Icons\\" .. tool[3])

  -- open: a golden line below it, like at the window's other tabs
  tab.under = tab:CreateTexture(nil, "OVERLAY")
  MooSkin.Fill(tab.under, "gold")
  tab.under:SetPoint("BOTTOMLEFT", 6, 0)
  tab.under:SetPoint("BOTTOMRIGHT", -6, 0)
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
  UI.Tip(tab, tool[2], function()
    local mine = Belt.Owns(tool[4])

    return tool[5] .. (here and "" or Tools.IsOpen(tool) and "\n\nClick: closes its window." or (tool[1] == "guildBank" or not Tools.Works(tool)) and "" or
      "\n\nClick: opens it in a window of its own. Several can be open at once.") ..
      (mine and (tool.view or tool.panel) and tool[1] ~= "loot" and tool[1] ~= "board" and "\nRight-click: only the tool itself, the way the game shows it." or "") .. (mine and "" or not
      Belt.Ready() and "\n\nThe server hasn't said yet whether you own the book for it." or "\n\nYou don't have the book for it, that's from Ebonhold's shop." .. (tool.real and format(
      " Without it this one works %s.", tool.real) or " Without it this one does nothing."))
  end)

  function tab:Draw()
    local open = here and here.on()

    if not here then
      open = Tools.IsOpen(tool)
    end

    -- on the page only the open one has a ground, like all other tabs
    self:Look(open and "tabon" or self.flat and "tab" or "quiet")
    self:Usable(Tools.Works(tool))

    if self.flat and not open then
      MooSkin.Fill(self.back, "raised", 0)
    end

    local alpha = Belt.Owns(tool[4]) and 1 or Tools.Works(tool) and 0.65 or 0.3

    self.icon:SetAlpha(alpha)
    UI.Show(self.under, open)

    -- the tabs of the bar have simple looks, too
    if self.sign then
      self.tile:SetAlpha(alpha)
      self.glyph:SetAlpha(alpha)
      self:Say("", open and 1 or alpha * 0.9, open and 0.83 or alpha * 0.86, open and 0.45 or alpha * 0.92)
    end
  end

  return tab
end

-- The bar

local function Owned()
  local count = 0

  for _, tool in ipairs(LIST) do
    count = count + (Belt.Owns(tool[4]) and 1 or 0)
  end

  return count
end

function Tools.BarIsOn()
  if not BN.Switch.On("belt") then
    return false
  elseif BN.opt.bar == "auto" then
    return Owned() >= ENOUGH
  end

  return BN.opt.bar == "on"
end

function Tools.SetBar(on)
  BN.opt.bar = on and "on" or "off"
  BN.Changed()
end

local function BuildBar()
  bar = UI.Strip({ name = "BullNecessitiesTools", place = "bar", old = 336, y = -250, size = ICON, way = "barway", fold = "barfold", art = "Head", wide = 17, short = "TB", title = "Toolbelt", words =
    "A tab for every tool, and several can be open at once. Drag the bar by any part of it. Click: opens the page with all rules.", click = function() BN.OpenPage("belt") end, hide = function()
    Tools.SetBar(false)
    BN.Say("The bar with the tools is hidden. The page Toolbelt brings it back, or /bull tools.")
  end, hint = "Right-click: hides the whole bar. The page Toolbelt brings it back." })

  for index, tool in ipairs(LIST) do
    bar.tabs[index] = Tools.Tab(bar.body, tool, 0, 0, ICON, ICON, ICON - 6)
    UI.Signs(bar.tabs[index], tool[1], { bar.tabs[index].icon })
  end

  bar:Arrange()
end

local function Draw()
  local on = Tools.BarIsOn()

  if on and not bar then
    BuildBar()
  end

  if bar then
    UI.Show(bar, on)

    for _, tab in ipairs(on and not bar.folded and bar.tabs or {}) do
      tab:Draw()
    end

    if on then
      bar:Settle()
    end
  end

  for view, window in pairs(windows) do
    if window:IsShown() and not window.folded then
      Belt.DrawView(view)
    end
  end
end

BN.Start(function()
  BN.View(Draw)
  -- the panel's windows, and those of the game, open and close without telling
  BN.Every(1, function()
    if bar and bar:IsShown() and not bar.folded then
      for _, tab in ipairs(bar.tabs) do
        tab:Draw()
      end
    end
  end)
end)
