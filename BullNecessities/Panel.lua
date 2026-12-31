-- The modules with a folder of their own: Moophisto's Tradesman Panel and MooRanks. They also come as standalones, and this way your prices,
-- wishlists and lassos stay where they are. Their doors in the menu put their window in the place of this one, and a tab on top of it leads back.
-- So it's one window with all of its modules, and only ever one of each, whichever way it came. (Frostveil Finder is on a page, see PageFrost.lua.)

local _, BN = ...

local UI = BN.UI

local NAME, RANKS = "MoophistosTradesmanPanel", "MooRanks"

local page = { name = "panel", title = "Moophisto's", second = "Tradesman Panel", moo = 7, tip =
  "Buying and selling, tomes, V affixes, the player market, mail, Moo's Piggy Bank and DP trades." }

local crafts = { name = "crafts", title = "Professions", plain = "recipes, queue", moo = 5, hat = "HatCrafts", tip =
  "All recipes of your professions in one list, and a queue that gets the materials out of your banks." }

local money = { name = "money", title = "MooMoney", plain = "while farming", moo = 29, tip =
  "While you farm, also in a fight: what you pick up goes up for sale, into a bank or to a vendor, wherever it brings the most." }

local ranks = { name = "ranks", title = "MooRanks", plain = "guild ranks", moo = 14, tip =
  "For guild leaders and officers: new ranks anywhere in the list, and promoting or demoting many members at once." }

local parts = {}

local function There(folder)
  local one = _G[folder or NAME]

  return type(one) == "table" and type(one.Open) == "function" and one or nil
end

-- "on", "old" = an earlier version that doesn't know about this window, "off" = switched off, or "missing"
local function State(folder)
  if There(folder) then
    return "on"
  elseif IsAddOnLoaded(folder) then
    return "old"
  end

  local name, _, _, _, _, reason = GetAddOnInfo(folder)

  return name and reason ~= "MISSING" and "off" or "missing"
end

function BN.PanelState()
  return State(NAME)
end

-- Opens the panel in the place of this window. what: one of its pages, or the one that you've been on. Returns false when it isn't there.
function BN.OpenPanel(what)
  local state = BN.PanelState()
  local x, y = BN.WindowPlace()

  if state == "on" then
    BN.MakeWay()
    BN.Safe(There().Open, what, x, y)
  elseif state == "old" and SlashCmdList.TRADESMAN then
    BN.MakeWay()
    BN.Safe(SlashCmdList.TRADESMAN, what or "home")
  else
    return false
  end

  return true
end

-- Straight to the auction house, in the panel. Without the panel its page here says how to get it.
local function Shopping(name, ...)
  local panel = There()

  if panel and type(panel[name]) == "function" then
    BN.MakeWay()
    BN.Safe(panel[name], ...)
  else
    BN.OpenPage("panel")
  end
end

-- what's for sale with this affix, by the number of its family, at rank V. nil: everything that the build that you follow is missing
function BN.BuyAffix(family)
  Shopping("BuyAffix", family)
end

-- the cheapest thing with this affix at rank V when somebody last looked at the auction house, in copper. nil when nobody has seen one, or without the panel.
function BN.AffixPrice(family)
  local panel, ok, price = There(), false, nil

  if panel and type(panel.AffixPrice) == "function" then
    ok, price = pcall(panel.AffixPrice, family)
  end

  return ok and tonumber(price) or nil
end

-- any item by its name, for example a glyph
function BN.BuyNamed(name)
  Shopping("BuyNamed", name)
end

-- Do the tomes of an Echo bind to whoever picks them up? Then nobody sells one. The panel reads that from their tooltips. quiet: only what it knows already.
function BN.BindsTome(echo, quiet)
  local panel, all = There(), false

  if not panel or type(panel.Binds) ~= "function" then
    return false
  end

  for _, id in pairs(echo.ids) do
    local ok, binds = pcall(panel.Binds, id + 100000, quiet)

    if not ok or binds ~= true then
      return false
    end

    all = true
  end

  return all
end

-- the tomes that the build is missing that you follow
function BN.BuyTomes()
  Shopping("BuyTomes")
end

-- The other way round: all affixes that this character knows at rank V go up for sale, with one click in the panel. This is how many there are, or nil without a panel that can do that.
function BN.AffixesToSell()
  local panel, count = There(), 0

  if not panel or type(panel.SellVees) ~= "function" then
    return nil
  end

  for _, affix in ipairs(BN.Affixes()) do
    count = count + ((BN.LearnedAffix(affix.family) or 0) >= 5 and 1 or 0)
  end

  return count
end

function BN.SellAffixes()
  Shopping("SellVees")
end

-- Players who put this one onto the gear of others, as far as the panel has heard: { { who, gold = for each one, 0: ask for it, away = true when he's offline }, ... }
function BN.AffixSellers(family)
  local panel, ok, list = There(), nil, nil

  if panel and type(panel.VeeSellers) == "function" then
    ok, list = pcall(panel.VeeSellers, family)
  end

  return ok and type(list) == "table" and list or {}
end

-- a whisper to one of them, ready to go out
function BN.AskSeller(who, family)
  local panel = There()

  if panel and type(panel.AskVee) == "function" then
    BN.Safe(panel.AskVee, who, family)
  end
end

-- how many of the affixes that your build is missing there are somebody for
function BN.AffixesFromPlayers()
  local count = 0

  for _, family in ipairs(BN.MissingAffixes()) do
    count = count + (BN.AffixSellers(family)[1] and 1 or 0)
  end

  return count
end

-- one more line for a tooltip about buying this affix, or nothing
function BN.SellerLine(family)
  local one = BN.AffixSellers(family)[1]

  if not one then
    return ""
  end

  return "\n\n" .. (one.gold > 0 and BN.Speak("%s puts it onto your gear for %s.", one.who, BN.Money(one.gold * 10000)) or BN.Speak("%s puts it onto your gear. You ask for the price.", one.who))
end

-- what its window shows right now, or with last what it would show
local function Shows(last)
  local panel = There()

  if panel and type(panel.Page) == "function" then
    return BN.Call(panel.Page, last)
  end

  return panel and panel.Shown and BN.Call(panel.Shown) and "home" or nil
end

-- both doors lead out of this window. Without the panel they show how to get it. The panel decides where it opens: at the auction house, if you can.
function page.go()
  return BN.OpenPanel()
end

function page.open()
  local now = Shows()

  return now ~= nil and now ~= "crafts" and now ~= "money" or BN.PageOpen("panel")
end

function money.open()
  return Shows() == "money" or BN.PageOpen("money")
end

function crafts.open()
  return Shows() == "crafts" or BN.PageOpen("crafts")
end

function page.shut()
  if There() then
    BN.Safe(There().Close)
  end

  BN.ClosePage("panel")
  BN.ClosePage("crafts")
  BN.ClosePage("money")
end

crafts.shut, money.shut = page.shut, page.shut

function money.go()
  return BN.OpenPanel("money")
end

function crafts.go()
  return BN.OpenPanel("crafts")
end

function ranks.go()
  local state, x, y = State(RANKS), BN.WindowPlace()

  if state == "on" then
    BN.MakeWay()
    BN.Safe(There(RANKS).Open, x, y)
  elseif state == "old" and SlashCmdList.MOORANKS then
    BN.MakeWay()
    BN.Safe(SlashCmdList.MOORANKS, "")
  else
    return false
  end

  return true
end

function ranks.open()
  local mine = There(RANKS)

  return mine and mine.Shown and BN.Call(mine.Shown) or BN.PageOpen("ranks")
end

function ranks.shut()
  if _G.MooRanksWindow then
    _G.MooRanksWindow:Hide()
  end

  BN.ClosePage("ranks")
end

-- can the panel show the recipes of one profession?
function BN.CanTrade()
  local panel = There()

  return panel ~= nil and type(panel.Trade) == "function"
end

-- the recipes of a profession, by its name in English and in one word: opens them in a window of their own, or closes that when they're there
function BN.ShowTrade(name)
  if BN.CanTrade() then
    BN.Safe(There().Trade, name)
  end
end

function BN.TradeShown(name)
  local panel = There()

  return panel ~= nil and type(panel.TradeShown) == "function" and BN.Call(panel.TradeShown, name) and true or false
end

-- the guide to a Tormented Artisan, on the panel's page Professions
function BN.OpenArtisan()
  if not BN.OpenPanel("artisan") then
    BN.OpenPage("crafts")
  end
end

local function Build(which)
  return function(frame)
    local box = UI.Box(frame, 96, -60, BN.WIDE - 192, 190, 0.85, 0.55)
    local part = {}

    parts[which] = part
    UI.Moo(box, which.moo, 24, -24, 84)
    UI.Line(box, "GameFontNormalLarge", 128, -26, 320):SetText(which == page and "Moophisto's Tradesman Panel" or which.title)
    part.text = UI.Label(box, "GameFontHighlightSmall", 128, -54, 310)
    part.go = UI.Button(box, "Switch it on", 128, -140, 160, function()
      EnableAddOn(which == ranks and RANKS or NAME)
      ReloadUI()
    end, "main", 26)
  end
end

local function Refresh(which)
  return function()
    local off = State(which == ranks and RANKS or NAME) == "off"

    UI.Show(parts[which].go, off)
    parts[which].text:SetText(((which == crafts or which == money) and "This one is a page of Moophisto's Tradesman Panel. " or "") .. (off and "It's switched off in the game's list of addons. This switches it on and loads "
      .. "your interface again, which takes a few seconds." or BN.Speak("Its folder isn't there. It's in the same download as Bull Necessities by Moophisto: copy the folder %s into Interface\\AddOns, too, and "
      .. "start the game again.", which == ranks and RANKS or NAME)))
    BN.HeadLine("")
  end
end

page.build, page.refresh = Build(page), Refresh(page)
crafts.build, crafts.refresh = Build(crafts), Refresh(crafts)
ranks.build, ranks.refresh = Build(ranks), Refresh(ranks)
money.build, money.refresh = Build(money), Refresh(money)

BN.Page(ranks)
BN.Page(money)
BN.Page(crafts)
BN.Page(page)

BN.Start(function()
  local way = { name = BN.TITLE, picture = BN.ART .. "Icon", open = BN.OpenOverview }

  for _, folder in ipairs({ NAME, RANKS }) do
    local one = There(folder)

    if one and type(one.Host) == "function" then
      BN.Safe(one.Host, way)
    end
  end
end)
