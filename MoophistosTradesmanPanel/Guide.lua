-- The how-to: one card at the very first time, and a card for each page behind the question mark, a click on Moophisto's head and /mtp help.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local WIDTH, HEIGHT = 520, 332

-- A window of its own, small and dark, for the how-to and for questions with more than two answers. ESC closes it. aside: it stays open next
-- to the panel while people go on working there, so nothing goes dark. night: it lies over the game's world, mostly without the panel, so it's always dark
function UI.Popup(name, width, height, title, strata, aside, night)
  local popup = CreateFrame("Frame", name, UIParent)

  if night then
    MooSkin.Night(popup)
  end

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

  UI.Ground(popup)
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
    .. "the Piggy Bank.\n\n|cffffd100Whisper seller|r asks for a better price without the auction house's fee. The answers are under |cffffd100Direct deals|r.",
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
  { "Moo's Piggy Bank", "*PiggyIcon", "|cffffd100Banks|r has your bags at the left and one of your three banks at the right. Your bank and your Extra bank belong to this character, the Piggy Bank is there for all of them. A click brings a thing to the "
    .. "other side, and the three buttons below move many at once. You see the list before.\n\n|cffffd100Gold|r shows what all of your characters have, and puts away what you don't need on hand.\n\n|cffffd100Find|r knows where "
    .. "everything lies, on all characters and in all banks, and gets it out.\n\n|cffffd100By itself|r at the bottom has the switches for what happens without a click.", "piggy", "piggy" },
  { "Player market", "INV_Misc_GroupLooking", "Rare tomes and other valuable things straight from player to player, without the auction house and its fee.\n\n|cffffd100WTB|r is what somebody wants, "
    .. "|cffffd100WTS|r is what somebody sells. When a post fits you, because you have the thing or because it's on your wishlist, the chat tells you.\n\n|cffffd100I want|r asks everybody "
    .. "for it. A lasso for a tome offers that, too. |cffffd100My V affixes|r puts all affixes that you know at rank V up for sale, with one click.", "peers", "peers" },
  { "Services", "INV_Misc_GroupLooking", "Players offer runs, Torment unlocks and crafting for gold here. |cffffd100Ask for a slot|r sends your request to the host of a run, and after a yes you're in the group. "
    .. "|cffffd100I'm looking|r puts up what you want yourself. You can have three posts of your own, "
    .. "with all of your characters or with just one, and they stay for three days after you've logged off. Who's offline is gray, and you can leave them a message.\n\nNobody checks whether a player keeps their word, so agree on when you pay.", "services", "service" },
}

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
  UI.Enable(guide.after, at < #CARDS)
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
    at = at + 1
    Refresh()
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
  if guide then
    guide:Hide()
  end
end
