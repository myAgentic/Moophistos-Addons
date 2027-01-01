-- The how-to: one card at the very first time, and a card for each page behind the question mark, a click on Moophisto's head and /mtp help.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local WIDTH, HEIGHT = 520, 332

-- A window of its own, small and dark, for the how-to and for questions with more than two answers. ESC closes it. aside: it stays open next
-- to the panel while people go on working there, so nothing goes dark.
function UI.Popup(name, width, height, title, strata, aside)
  local popup = CreateFrame("Frame", name, UIParent)

  popup:SetWidth(width)
  popup:SetHeight(height)
  UI.Sizable(popup)
  popup:SetPoint("CENTER", 0, 20)
  popup:SetFrameStrata(strata or "DIALOG")
  popup:SetToplevel(true)
  popup:EnableMouse(true)
  popup:SetMovable(true)
  popup:SetClampedToScreen(true)
  popup:RegisterForDrag("LeftButton")
  popup:SetScript("OnDragStart", function(self) self:StartMoving() end)
  popup:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  popup:Hide()
  UI.Escape(name)

  if not aside then
    tinsert(UI.asking, popup)
  end

  local back = popup:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 1)
  back:SetAllPoints()
  UI.Edge(popup, 0.95)
  popup.title = UI.Label(popup, "GameFontNormalLarge", 20, -16, width - 60)
  popup.title:SetText(title)

  local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", 0, 0)
  close:SetScript("OnClick", function() popup:Hide() end)

  return popup
end

-- a card: title, icon, text, the page that it is about, and the walkthrough for it, see Tours.lua
local CARDS = {
  { "Home", "INV_Misc_Map_01", "Here you see what's worth doing right now, the most gold at the top. Each button does it, or takes you there.\n\nThe "
    .. "menu at the left has ten lines, and each one says what's behind it. |cffffd100Walkthrough|r at the top has a tour for every job, and the "
    .. "wheel next to it the settings, also for me and for the picture behind all this.\n\nThe |cffffd100Toolbelt|r opens what you own from anywhere. "
    .. "A plus means that you can get it for gold.", "home", "around" },
  { "DP market", "*Coin", "Donation Points for gold: say how many you'd spend for others and what one costs, or request what you "
    .. "need from Ebonhold's shop. The same click says it in the world chat, because the rules want exact prices in public.\n\nWhen both have said yes, the seller buys it on the website, with the help of the |cffffd100shopping "
    .. "list|r. Then you meet. |cffffd100TP to Dalaran|r on that page takes you there.\n\nThe panel writes down what you've agreed on. If somebody "
    .. "scams you, |cffffd100Report|r prepares the ticket for the GMs, and reviews show who can be trusted.",
    "market", "dpbuy" },
  { "Sell", "INV_Misc_Bag_10", "Click a thing in |cffffd100My bags|r. You see what it brings, after the fee, and whether a vendor pays more. The price is "
    .. "filled in, and one click posts it.\n\n|cffffd100My auctions|r shows whether somebody is cheaper. |cffffd100Clean up|r goes through everything that "
    .. "only takes up room, and what's on the |cffffd100Auto-sell list|r goes by itself.\n\nAn affix only counts when it's a |cffffd100V|r. Then its price is what others pay for that affix. From item level 200 on, "
    .. "I take the thing itself if that's worth more.", "sell", "sell" },
  { "Buy", "INV_Misc_Coin_01", "|cffffd100Scan all|r looks at the whole auction house in some seconds. Then pick a kind at the left, or type a name."
    .. "\n\nA click on a thing shows its auctions, with their stats. |cffffd100Back|r takes you to where you were. Too little gold? With the Toolbelt's bank it comes out of "
    .. "Moo's Piggy Bank.\n\n|cffffd100Whisper seller|r asks for a better price without the auction house's fee. The answers are under |cffffd100Direct deals|r.",
    "buy", "buy" },
  { "TomeSearch and Lasso Tome", "INV_Misc_Book_09", "The wishlist goes by the build that you follow in Bull Necessities by Moophisto, on all your characters. Builds from "
    .. "other addons, the Echo journal and codes show up, too. You see how far each one is, and what the missing tomes cost.\n\nRather go there? |cffffd100Find it yourself|r shows who drops it and how often.\n\nWant a tome for less? "
    .. "Type the most gold that you'd pay into |cffffd100Max price|r and press |cffffd100Lasso|r next to it. As long as this panel is open at the "
    .. "auction house, it looks again and again. When it catches one, it rings, and one click buys it.", "tomes", "tome" },
  { "V affixes", "Trade_BlackSmithing", "Every affix of |cffffd100rank V|r, what it does, and what it costs, whatever it's on. Ranks I to IV aren't worth "
    .. "anything, so they don't show up.\n\nPick a kind at the left, or type a name. |cffffd100Not known yet|r shows what this character can still learn."
    .. "\n\nBuy the cheapest thing that has it on it. The anvil takes it out for 1,000g and puts it on your own gear for 200g.", "affixes", "affix" },
  { "Quest items", "INV_Misc_Note_02", "Here is what your daily and weekly call board contracts still need.\n\nEvery line has its own "
    .. "|cffffd100Max price|r. At the auction house |cffffd100Buy all|r gets the cheapest ones up to those prices, with one click and without a question. "
    .. "Only the finished things, never the materials for them.\n\n|cffffd100Lasso Quest Items|r waits for what nobody sells for that right now.", "quests", "quest" },
  { "Professions", "Trade_Alchemy", "Press |cffffd100Read my professions|r once. Then all of your recipes are in one list, with what they cost and what they bring.\n\nPut what you want "
    .. "to make into the |cffffd100queue|r, from as many professions as you like. It gets the materials out of your banks, throws a lasso for the rest, and |cffffd100Craft next|r makes one thing "
    .. "after the other.", "crafts", "crafts" },
  { "Mail", "INV_Letter_15", "Shows your mailbox by kind and empties all of it, or only the sales, purchases and so on. Mail that wants money stays."
    .. "\n\n|cffffd100Collect all mail|r takes the gold and the items out, even when there are more than 50. You can read and write letters here, too.", "mail", "mail" },
  { "Moo's Piggy Bank", "*PiggyIcon", "One bank for all of your characters. Ebonhold calls it the Warband bank, and here is everything about it.\n\n|cffffd100Gold|r goes in by itself and comes out when you need "
    .. "it.\n\n|cffffd100Fill it|r keeps tomes, Ebonhold's own items and materials for your other characters.\n\n|cffffd100All my things|r knows where everything lies, on all characters and in "
    .. "all banks, and gets it out.", "piggy", "piggy" },
  { "Player market", "INV_Misc_GroupLooking", "Rare tomes and other valuable things straight from player to player, without the auction house and its fee.\n\n|cffffd100WTB|r is what somebody wants, "
    .. "|cffffd100WTS|r is what somebody sells. When a post fits you, because you have the thing or because it's on your wishlist, the chat tells you.\n\n|cffffd100I want|r asks everybody "
    .. "for it. A lasso for a tome offers that, too. |cffffd100My V affixes|r puts all affixes that you know at rank V up for sale, with one click.", "peers", "peers" },
  { "Services", "INV_Misc_GroupLooking", "Players offer runs, Torment unlocks and crafting for gold here. |cffffd100Ask for a slot|r sends your request to the host of a run, and after a yes you're in the group. "
    .. "|cffffd100I'm looking|r puts up what you want yourself. You can have three posts of your own, "
    .. "with all of your characters or with just one, and they stay for three days after you've logged off. Who's offline is gray, and you can leave them a message.\n\nNobody checks whether a player keeps their word, so agree on when you pay.", "services", "service" },
}

-- the first card: what it says and which walkthrough it leads to, away from the auction house and at it
local FIRST = {
  { "Moo. I'm Moophisto.", "I look after your gold: selling, buying, Echo tomes, mail.\n\n|cffffd100Talk to any auctioneer|r, and this window shows you what "
    .. "everything in your bags brings. One click puts it up for sale.\n\nNothing gets bought, sold or whispered unless you say so.", "around" },
  { "Moo. I'm Moophisto.", "These are your bags, and what each thing brings. Click one, look at the price, press |cffffd100Post|r. That's all.\n\nThe game's "
    .. "own auction house is still there: |cffffd100Browse|r, below this window.\n\nNothing gets bought, sold or whispered unless you say so.", "sell" },
}

local welcome

-- once in a lifetime: closing it in any way is enough
function TP.Welcome()
  if not welcome then
    welcome = UI.Popup("TradesmanPanelWelcome", 460, 226, "")
    welcome.name = UI.Label(welcome, "GameFontNormalLarge", 24, -46, 412)
    welcome.text = UI.Label(welcome, "GameFontHighlight", 24, -76, 412)
    welcome.go = UI.Push(welcome, "Show me", 24, 0, 170, function() TP.Walk(welcome.card[3]) end)
    welcome.no = UI.Quiet(UI.Push(welcome, "I'll look around", 204, 0, 150, function() welcome:Hide() end))
    welcome.go:ClearAllPoints()
    welcome.go:SetPoint("BOTTOMLEFT", 24, 18)
    welcome.no:ClearAllPoints()
    welcome.no:SetPoint("BOTTOMLEFT", 204, 18)
    welcome.face = UI.Face(welcome, 280, 0, "HIGH")
    welcome:SetScript("OnShow", function() TP.FaceIsOn(welcome, true) end)
    welcome:SetScript("OnHide", function()
      TP.FaceIsOn(welcome, false)
      TP.opt.guide = false
    end)
  end

  welcome.card = FIRST[TP.AtAuction() and 2 or 1]
  welcome.name:SetText(welcome.card[1])
  welcome.text:SetText(welcome.card[2])
  welcome:SetHeight(math.ceil(welcome.text:GetHeight()) + 76 + 62)
  welcome:Show()
end

-- pages without a card of their own
local NEAR = { mine = "sell", ranks = "tomes", clean = "sell", auto = "sell", money = "sell", deals = "buy", settings = "home" }

local guide, at

local function Refresh()
  local card = CARDS[at]

  UI.Picture(guide.icon, card[2])
  guide.name:SetText(card[1])
  guide.text:SetText(card[3])
  guide.count:SetText(format("%d of %d", at, #CARDS))
  UI.Enable(guide.before, at > 1)
  guide.after:SetText(at < #CARDS and "Next" or "Done")
  UI.Show(guide.go, card[4])
end

local function Build()
  guide = UI.Popup("TradesmanPanelGuide", WIDTH, HEIGHT, "")
  guide.icon = UI.Icon(guide, 24, -52, 44)
  guide.name = UI.Label(guide, "GameFontNormalLarge", 82, -64, WIDTH - 110)
  guide.text = UI.Label(guide, "GameFontHighlight", 24, -110, WIDTH - 48)
  guide.count = UI.Label(guide, "GameFontDisableSmall", WIDTH - 90, -263, 66, "RIGHT")
  guide.walk = UI.Push(guide, "Walk me through it", 24, -294, 136, function() TP.Walk(CARDS[at][5]) end)
  guide.go = UI.Quiet(UI.Push(guide, "Show me this page", 164, -294, 134, function()
    guide:Hide()
    TP.Go(CARDS[at][4])
  end))
  guide.before = UI.Quiet(UI.Push(guide, "Back", WIDTH - 214, -294, 90, function()
    at = at - 1
    Refresh()
  end))
  guide.after = UI.Quiet(UI.Push(guide, "Next", WIDTH - 118, -294, 94, function()
    if at < #CARDS then
      at = at + 1
      Refresh()
    else
      guide:Hide()
    end
  end))
  guide.face = UI.Face(guide, 300, 0, "HIGH")
  guide:SetScript("OnShow", function() TP.FaceIsOn(guide, true) end)
  guide:SetScript("OnHide", function() TP.FaceIsOn(guide, false) end)
end

function TP.Guide()
  if not guide then
    Build()
  end

  local page = TP.Current()

  at = 1

  -- the card of the page that shows
  for index, card in ipairs(CARDS) do
    if card[4] and (card[4] == page or card[4] == NEAR[page]) then
      at = index
    end
  end

  Refresh()
  guide:Show()
end

function TP.CloseGuide()
  for _, popup in pairs({ guide or false, welcome or false }) do
    if popup then
      popup:Hide()
    end
  end
end
