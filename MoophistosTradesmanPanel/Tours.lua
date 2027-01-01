-- What the walkthrough teaches, see Walk.lua. Each one: { name, title, icon, page: the one that it's about, steps }. A step: { page; at: the
-- parts of that page to point at, the first one that shows; title: what to do, it's also a line in the menu; text: a bit more about it, words
-- or a function; start(): gets the page ready; done(now, before): has somebody done it? now and before are the parts of the page, see
-- TP.Parts; skip(): it doesn't make sense right now, so it's left out; anywhere: done() also counts on another page }

local _, TP = ...

local format = string.format

-- the first step of everything that needs an auctioneer
local function House(page, button)
  return { page = page, at = { button }, title = "Open the auction house", skip = TP.AtAuction, done = TP.AtAuction, anywhere = true, wait = true,
    text = function()
      return TP.Owns("auction") and "Press this button. The Toolbelt's auction house opens from anywhere, and this panel with it."
        or "Go to any auctioneer and talk to them. This panel opens together with the auction house, and I go on there."
    end }
end

-- has something on the page changed?
local function Changed(name)
  return function(now, before) return now[name] ~= before[name] end
end

-- is it there, and wasn't before?
local function Now(name)
  return function(now) return now[name] and true or false end
end

TP.TOURS = {
  { name = "around", title = "Show me around", icon = "INV_Misc_Map_01", page = "home", steps = {
    { page = "home", at = { "menu" }, title = "The menu",
      text = "Ten lines, and each one says what's behind it right now. The open one shows its pages below it." },
    { page = "home", at = { "now" }, title = "Worth doing now",
      text = "What brings you gold right now, the most at the top. The button does it, or it takes you there." },
    { page = "home", at = { "trade" }, title = "DP market",
      text = "Things from Ebonhold's shop for gold, or gold for your Donation Points. The panel writes down what both of you agree on." },
    { page = "home", at = { "belt" }, title = "Your Toolbelt",
      text = "The bright ones are yours, and a click opens them from anywhere. A plus means that it isn't yours yet. Somebody on the DP market can "
        .. "get it for you, for gold." },
    { page = "home", at = { "walk" }, title = "Come back any time",
      text = "This button has a walkthrough for each job. The question mark next to it explains the page that you're on." },
  } },
  { name = "dpbuy", title = "Get shop items for gold", icon = "*Coin", page = "market", steps = {
    { page = "market", at = { "list" }, title = "Look who sells DP", start = function() TP.ShowTrades("sellers") end,
      text = "How many DP they have, how much gold one costs, and how other players have rated them." },
    { page = "market", at = { "foot" }, title = "Click a seller, then Order items",
      done = Now("picking"), text = "Pick what you want from Ebonhold's shop. The seller buys it with their DP, and you pay exactly the gold that they've said in public." },
    { page = "market", at = { "want" }, title = "Or ask everybody", start = function() TP.ShowTrades("seekers") end,
      text = "Request items puts what you need on a list, and into the world chat with the exact price that you pay. Then sellers come to you." },
    { page = "market", at = { "orders" }, title = "Follow your order", start = function() TP.ShowTrades("orders") end,
      text = "My orders shows what happens next. It only counts when both of you have said yes." },
    { page = "market", at = { "lift" }, title = "Meet and trade",
      text = "Dalaran is a good place for that, and this button takes you there. The panel checks the gold and the items in the trade window." },
    { page = "market", at = { "foot" }, title = "Say how it went",
      text = "Press It's all done, and then review the seller. If somebody has scammed you, Report writes the ticket for the GMs." },
  } },
  { name = "dpsell", title = "Sell my DP", icon = "*Coin", page = "market", steps = {
    { page = "market", at = { "sell" }, title = "Press Sell DP", start = function() TP.ShowTrades("sellers") end, done = Now("forming"),
      text = "Your Donation Points buy things for other players in Ebonhold's shop, and they pay you in gold." },
    { page = "market", at = { "form", "sell" }, title = "Say how many, and for how much",
      text = "You also see what others want for one DP. The rules want exact prices in public, so one click says it in the world chat and puts it on the list. It stays for three days after you've logged off." },
    { page = "market", at = { "orders" }, title = "Answer an order", start = function() TP.ShowTrades("orders") end,
      text = "When somebody wants to order from you, it's under My orders. It only counts when both of you have said yes." },
    { page = "market", at = { "foot" }, title = "Buy the items in the shop",
      text = "Wait until the order says Agreed. Then the shopping list opens the page of each item in your browser." },
    { page = "market", at = { "lift" }, title = "Meet and trade",
      text = "Dalaran is a good place for that, and this button takes you there. The panel checks the gold and the items in the trade window." },
    { page = "market", at = { "foot" }, title = "Say how it went",
      text = "Press It's all done, and then review the buyer. If somebody takes your items and doesn't pay, Report writes the ticket for the GMs." },
  } },
  { name = "sell", title = "Sell something", icon = "INV_Misc_Coin_02", page = "sell", steps = {
    House("sell", "open"),
    { page = "sell", at = { "list" }, title = "Click a thing in your bags", done = Changed("clicks"),
      text = "The number at the right is what you get for it, after the fee. Orange means that a vendor pays more. The best ones are at the top." },
    { page = "sell", at = { "price" }, title = "Check the price",
      text = "It's just below the cheapest one that's for sale. You can type your own." },
    { page = "sell", at = { "stacks" }, title = "Choose how many",
      text = "The first number says how many auctions, the second one how many pieces are in each." },
    { page = "sell", at = { "hours" }, title = "Choose for how long",
      text = "If nobody buys it in that time, it comes back by mail. A longer time costs more deposit." },
    { page = "sell", at = { "others" }, title = "Compare with the others",
      text = "These are for sale right now. Click one, and your price goes just below it." },
    { page = "sell", at = { "sums" }, title = "See what you get",
      text = "The auction house's share is off already. The deposit comes back when it sells, and it's gone when nobody buys." },
    { page = "sell", at = { "post" }, title = "Press Post",
      done = function(now, before)
        before.posted = before.posted or now.posting

        return before.posted and not now.posting
      end,
      text = "Then it's up. The next thing in your bags is picked by itself, so you can go on like that." },
    { page = "sell", at = { "ticks", "list" }, title = "Or many things in one go",
      text = "Tick what you want to sell. The box at the top ticks everything that may go, now and from now on. It leaves alone what's protected, but you can tick that yourself." },
    { page = "sell", at = { "cheap", "list" }, title = "Vendor what's worth little",
      text = "What sells for less than 1, 5, 10, 25 or 50 gold at the auction house can go to the vendor by itself. It's off until you click one of them, and it asks you first." },
    { page = "sell", at = { "raw", "list" }, title = "Raw materials stay",
      text = "Cloth, ore, herbs and the like only go along with this tick, because contracts and most buyers want what's made of them." },
    { page = "sell", at = { "least", "list" }, title = "Never too cheap",
      text = "What doesn't bring at least that much more than a vendor pays stays in your bags. That's after the auction house's fee." },
    { page = "sell", at = { "all", "list" }, title = "One button sells all of them",
      text = "It looks up each price, goes just below the cheapest one, and posts one thing after the other. Stop it whenever you want." },
    { page = "sell", at = { "log", "list" }, title = "What has sold",
      text = "The log of all your sales, with the price, the buyer and the time. A sale is in it the moment somebody buys it." },
    { page = "mine", at = { "check" }, title = "Ask if you're the cheapest",
      text = "Do that later, from time to time. A click on a line picks it, and then you can cancel one, all that are the same, or all of that item. The deposit is gone then." },
    { page = "mail", at = { "all" }, title = "Collect the gold",
      text = "When something has sold, the gold comes by mail. One click takes all of it out." },
  } },
  { name = "buy", title = "Buy something", icon = "INV_Misc_Bag_10_Green", page = "buy", steps = {
    House("buy", "scan"),
    { page = "buy", at = { "scan" }, title = "Press Scan all", skip = function() return TP.AtAuction() and not TP.CanScanWhole() end, done = Changed("scanned"),
      text = "It looks at every auction, so the panel knows what's there and what it costs. That takes some seconds. The game allows it once in "
        .. "15 minutes." },
    { page = "buy", at = { "kinds" }, title = "Pick a kind of thing", done = Changed("kind"),
      text = "All one-handed weapons are together, all two-handed ones, everything that shoots, armor, tomes, materials and so on." },
    { page = "buy", at = { "filter" }, title = "Show less of it",
      text = "These buttons show only a part of the kind. I can use leaves out what your class can't wear and what you're too low for." },
    { page = "buy", at = { "search" }, title = "Or search for a name",
      text = "Type a part of the name and press Search. A shift-click on an item in your bags looks it up, too." },
    { page = "buy", at = { "list" }, title = "Click a thing, then an auction", done = Now("row"),
      text = "You see its auctions right now, the cheapest one at the top and already picked." },
    { page = "buy", at = { "buy" }, title = "Press Buy",
      text = "A small window shows the price once more. One click there, and it's yours. It comes by mail." },
    { page = "buy", at = { "ask" }, title = "Or whisper the seller",
      text = "Without the auction house's fee you pay less, and they get more. The panel writes the whisper for you." },
  } },
  { name = "affix", title = "Find a V affix", icon = "Trade_BlackSmithing", page = "affixes", steps = {
    House("affixes", "scan"),
    { page = "affixes", at = { "scan" }, title = "Press Scan all", skip = function() return TP.AtAuction() and not TP.CanScanWhole() end, done = Changed("scanned"),
      text = "Then this page knows which affixes are for sale, and for how much. It's about the affix, whatever it's on. Ranks I to IV don't count at all." },
    { page = "affixes", at = { "kinds" }, title = "Show only a part of them",
      text = "Not known yet leaves out what you know and what your class can't use. The others sort them by what they do." },
    { page = "affixes", at = { "input" }, title = "Or type a name",
      text = "A part of it is enough, for example stalwart." },
    { page = "affixes", at = { "list" }, title = "Click an affix", done = Now("group"),
      text = "Below each name it says what it does. The column You says whether you know it. When there's the name of a class, only that class can use it." },
    { page = "affixes", at = { "list" }, title = "Compare what it's on",
      text = "Everything with this V, the cheapest one at the top. If you only want the affix, take that one." },
    { page = "affixes", at = { "buy" }, title = "Buy it and go to the anvil",
      text = "Taking a V out of an item costs 1,000g at the anvil, and putting it on another one 200g." },
  } },
  { name = "vees", title = "Sell my V affixes", icon = "Trade_Engraving", page = "peers", steps = {
    { page = "peers", at = { "vees" }, title = "Press My V affixes", done = Now("veeing"),
      text = "All affixes that you know at rank V are in there. You put one onto somebody's gear, as often as you like, and he takes it out again and knows it, too." },
    { page = "peers", at = { "veegold", "vees" }, title = "Say what you want for each one",
      text = "Leave it empty if people should ask you. At the left a click on a name takes that affix out of the offer." },
    { page = "peers", at = { "veesend", "vees" }, title = "Press the golden button",
      text = "Everybody with this panel sees your offer, and with the tick it goes into the world chat, too. An affix that you learn later gets added by itself." },
  } },
  { name = "tome", title = "Get an Echo tome", icon = "INV_Misc_Book_09", page = "tomes", steps = {
    { page = "tomes", at = { "side", "ways" }, title = "Pick a character or a build", start = function() TP.ShowWishes() end,
      text = "The build that you follow in Bull Necessities by Moophisto comes first. Others come in by themselves from other addons and the Echo journal. "
        .. "Each line shows how many of its tomes are known. Without a tick, a build doesn't count." },
    { page = "tomes", at = { "import" }, title = "Or import a build",
      text = "Make your build with the Echo Builder on project-ebonhold.com, copy its code, and paste it here." },
    { page = "tomes", at = { "list" }, title = "See what's missing",
      text = "The missing tomes that are for sale come first, the cheapest one at the top. What's known already is at the end." },
    { page = "tomes", at = { "scan" }, title = "Get the prices",
      text = "At the auction house, Scan all asks for every Echo tome. That takes a few seconds." },
    { page = "tomes", at = { "most", "list" }, title = "Type your Max price",
      text = "That's the most gold that you'd pay. The gray numbers are my suggestions. Click one and type your own." },
    { page = "tomes", at = { "lasso", "list" }, title = "Press Lasso",
      done = function(now, before) return now.lassos > before.lassos end,
      text = "The lasso looks for that tome again and again, as long as this panel is open at the auction house." },
    { page = "tomes", at = { "lasso", "list" }, title = "Wait until it rings",
      text = "On means that it's out there. When it catches one, a window comes up, and one click buys it. Not this one waits for a better "
        .. "price, and Cancel this lasso ends it." },
    { page = "ranks", at = { "list" }, title = "Don't pay too much",
      text = "TomeRanks shows which tomes are overpriced, because a boss drops them every time." },
  } },
  { name = "quest", title = "Get quest items", icon = "INV_Misc_Note_02", page = "quests", steps = {
    { page = "quests", at = { "head" }, title = "Take your contracts",
      text = "Take the daily and weekly profession contracts from the call board first. The panel reads in your quest log what they want." },
    { page = "quests", at = { "list" }, title = "See what's missing",
      text = "What's in your bags or in your mailbox counts already." },
    { page = "quests", at = { "most", "list" }, title = "Check the Max price",
      text = "That's the most that you'd pay for one piece. The gray numbers are my suggestions. Click one and type your own, it stays for the next days." },
    { page = "quests", at = { "buy" }, title = "One click buys all of it",
      text = "At the auction house this gets ready by itself: the cheapest auctions, never above your Max prices, and only the finished things that the contracts ask for. One click, and all of it comes by mail." },
    { page = "quests", at = { "lasso" }, title = "Not there for that price?",
      text = "Lasso Quest Items waits for the rest, as long as this panel is open at the auction house." },
    { page = "quests", at = { "list" }, title = "Click whenever it rings",
      text = "Then something is there for your price. Each click buys one auction, and the next one comes up by itself." },
  } },
  { name = "mail", title = "Empty my mailbox", icon = "INV_Letter_15", page = "mail", steps = {
    { page = "mail", at = { "all" }, title = "Press Collect all mail",
      text = function()
        return "It takes the gold and the items out of all mails, even if there are more than 50. " .. (TP.Owns("mail") and "With your Toolbelt "
          .. "that works from anywhere." or "It works at any mailbox.")
      end },
    { page = "mail", at = { "kinds" }, title = "Or only one kind",
      text = "Sales, purchases, what has expired, or letters from support. Pick one, and the button at the bottom only takes those." },
    { page = "mail", at = { "vend", "kinds" }, title = "Expired auctions to a vendor",
      text = "What nobody wanted comes out of the mail, you see what a vendor pays for it, and one click sells it. With a tick in that window it happens by itself." },
    { page = "mail", at = { "take" }, title = "Pay for mail that wants money",
      text = "That never happens by itself. Pick one here, look at the price, and pay with a click." },
  } },
  { name = "crafts", title = "Make something", icon = "Trade_Alchemy", page = "crafts", steps = {
    { page = "crafts", at = { "read" }, title = "Press Read my professions", start = function() TP.ShowQueue(false) end, skip = function() return #TP.Recipes() > 0 end,
      done = function() return #TP.Recipes() > 0 end,
      text = "I open each of your professions for a moment, and from then on I know all of your recipes. Mining, cooking and first aid count, too." },
    { page = "crafts", at = { "filters" }, title = "Find what you want to make", start = function() TP.ShowQueue(false) end,
      text = "Only what you can make right now, what your banks have the materials for, what still gives skill, or only the Tormented ones." },
    { page = "crafts", at = { "need" }, title = "Pick it, and say how often", start = function() TP.ShowQueue(false) end,
      text = "Here you see what that needs. Green is in your bags, orange is in your banks, and red is missing." },
    { page = "crafts", at = { "main" }, title = "Press the big button", start = function() TP.ShowQueue(false) end,
      text = "It always does the next step: get the materials out of your banks, make it, or put it into the queue when something is missing. The right profession opens by itself." },
    { page = "crafts", at = { "fetch" }, title = "Many things in a row", start = function() TP.ShowQueue(true) end,
      text = "The queue takes recipes of all your professions, and adds up what they need. For what nobody has, there's a lasso next to this one." },
    { page = "crafts", at = { "main" }, title = "It goes on by itself", start = function() TP.ShowQueue(true) end,
      text = "Each click makes the next thing in the queue, as often as your materials allow." },
  } },
  { name = "cooldowns", title = "Cooldowns and ore", icon = "INV_Misc_Gem_Diamond_01", page = "crafts", steps = {
    { page = "crafts", at = { "slow" }, title = "What can be made once a day", start = function() TP.ShowCooldowns() end,
      text = "Transmutes, prisms, Titansteel and the like, for all of your characters. Green ones are ready. A click on one of yours puts it into the queue." },
    { page = "crafts", at = { "apart" }, title = "Take things apart", start = function() TP.ShowCooldowns() end,
      text = "Ore to prospect, herbs to mill, and boxes to open. Each click does it once, and what comes out goes into your bags." },
    { page = "crafts", at = { "main" }, title = "Make what's ready", start = function() TP.ShowCooldowns() end,
      text = "All that's ready and has its materials goes into the queue, and the first one gets made right away." },
  } },
  { name = "reagents", title = "Farm reagents", icon = "INV_Pick_02", page = "crafts", steps = {
    { page = "crafts", at = { "kinds" }, title = "Pick a kind", start = function() TP.ShowReagents() end,
      text = "Tormented has the materials that only exist on Ebonhold. The others are cloth, leather, ore, herbs and all the rest, and the search finds them by name." },
    { page = "crafts", at = { "places" }, title = "See where to get it", start = function() TP.ShowReagents() end,
      text = function()
        return "The best places, with the levels of the enemies there or the length of the round. " .. (TP.CanLead(195000) and "Click one, and the hand leads you there." or
          "Click one to see it on the map.")
      end },
    { page = "crafts", at = { "main" }, title = "Track what you farm", start = function() TP.ShowReagents() end,
      text = "Type how many you want, or nothing for as many as you like. Then it stays in view on your screen, with how many you have and how many you get in an hour." },
  } },
  { name = "artisan", title = "Tormented Artisan", icon = "Trade_BlackSmithing", page = "crafts", steps = {
    { page = "crafts", at = { "artisans" }, title = "Pick a profession", start = function() TP.ShowArtisan() end,
      text = "Nine professions can make Ebonhold's Tormented things. The number behind each one is your skill, and it says done when you've learned your first Tormented recipe." },
    { page = "crafts", at = { "steps" }, title = "Follow the steps", start = function() TP.ShowArtisan() end,
      text = "Artisan Souls, the skill tree, skill 450, the Torment Master in Dalaran, and the materials. They tick themselves off." },
    { page = "crafts", at = { "main" }, title = "The button does the next one", start = function() TP.ShowArtisan() end,
      text = "It opens the page for your contracts, the skill tree, or the map with the way to the Torment Master." },
  } },
  { name = "piggy", title = "Use Moo's Piggy Bank", icon = "*PiggyIcon", page = "piggy", steps = {
    { page = "piggy", at = { "how" }, title = "One bank for all of your characters", start = function() TP.SetPiggy("how") end,
      text = "Ebonhold calls it the Warband bank. The ticks say what happens by itself: gold goes in, missing gold comes out, and things for your other characters are kept there." },
    { page = "piggy", at = { "list" }, title = "See all of your gold", start = function() TP.SetPiggy("gold") end,
      text = "Every character that you've logged in with since you have this panel, and the bank, which all of them share." },
    { page = "piggy", at = { "keep" }, title = "Type how much to keep", start = function() TP.SetPiggy("gold") end, text = "That's what this character always has on hand." },
    { page = "piggy", at = { "move" }, title = "Press the button below it", start = function() TP.SetPiggy("gold") end,
      text = function()
        return "It puts away what's too much, or gets what's missing. " .. (TP.Owns("bank") and "With your Toolbelt that works from anywhere, and the "
          .. "bank closes again right after." or "It works at any bank.")
      end },
    { page = "piggy", at = { "take" }, title = "Take some out again", start = function() TP.SetPiggy("gold") end,
      text = "Type how much and press the button. The bank gives it back to this character." },
    { page = "piggy", at = { "ticks" }, title = "Or let it happen by itself", start = function() TP.SetPiggy("gold") end,
      text = "With the first tick, it goes into Moo's Piggy Bank whenever you open a bank." },
    { page = "piggy", at = { "put", "bulk" }, title = "Things for your other characters", start = function() TP.SetPiggy("fill") end,
      text = "Tomes that another one needs, Ebonhold's own items, and materials for contracts. A click on a line keeps it with this character." },
  } },
  { name = "onebag", title = "Bags and all banks as one bag", icon = "INV_Misc_Bag_09", page = "piggy", steps = {
    { page = "piggy", at = { "banks" }, title = "Everything in one place", start = function() TP.SetPiggy("bag") end,
      text = "Your bags are at the left. The game's bank, the Extended bank and Moo's Piggy Bank are at the right. A click on a thing in a bank puts it into your bags, and one in your bags puts it away." },
    { page = "piggy", at = { "places" }, title = "The color says where it lies", start = function() TP.SetPiggy("bag") end,
      text = "Brown: your bags. Blue: the bank. Green: the Extended bank. Red: the Piggy Bank. A click hides one of them, a right-click shows only that one, and you can drag things from color to color." },
    { page = "piggy", at = { "note" }, title = "Before you sell something", start = function() TP.SetPiggy("bag") end,
      text = "The auction house only sees the brown ones, so take out what you want to sell first. When it opens, or a vendor or the mailbox, the bank closes by itself." },
    { page = "piggy", at = { "bags" }, title = "A bigger bag", start = function() TP.SetPiggy("bag") end,
      text = "New bags show up a bit further to the right, with how many places they have. One click puts one on, and what was in the old bag moves along by itself." },
    { page = "piggy", at = { "into" }, title = "Pick where it goes", start = function() TP.SetPiggy("bag") end, text = "What's in the Piggy Bank, all of your characters can take out again." },
    { page = "piggy", at = { "away" }, title = "Put away what's there already", start = function() TP.SetPiggy("bag") end,
      text = "What's in one of your banks already goes to the rest of it, all with one click. The first time you see the list before." },
    { page = "piggy", at = { "sort" }, title = "Sort all banks at once", start = function() TP.SetPiggy("bag") end,
      text = "Ore lies in a normal bag of one bank, and the mining bag is in another one? This brings them together, for herbs, gems and the others, too. It shows first what would move." },
    { page = "piggy", at = { "always" }, title = "It comes up by itself", start = function() TP.SetPiggy("bag") end,
      text = "At every bank, in the place of the game's window. Without the tick you get the old windows back." },
    { page = "piggy", at = { "key" }, title = "Or with your bag key", start = function() TP.SetPiggy("bag") end,
      text = "Then it takes the place of the game's bags. Without a bank it shows what was in there the last time, and with the Toolbelt's bank a click takes it out from anywhere." },
  } },
  { name = "storage", title = "Find something I own", icon = "INV_Misc_Bag_10", page = "piggy", steps = {
    { page = "piggy", at = { "search" }, title = "Type a name", start = function() TP.SetPiggy("things") end, text = "It looks through your bags, all banks, your mailbox and your auctions, on every "
      .. "character that you've logged in with." },
    { page = "piggy", at = { "list" }, title = "See where it lies", start = function() TP.SetPiggy("things") end, text = "Point at a line for all places, and for when I saw it there the last time." },
    { page = "piggy", at = { "get" }, title = "Press Get it", start = function() TP.SetPiggy("things") end, text = "That works for what's in this character's banks and in Moo's Piggy Bank." },
  } },
  { name = "clean", title = "Clean up my bags", icon = "INV_Misc_Bag_08", page = "clean", steps = {
    { page = "clean", at = { "list" }, title = "Look through the list",
      text = "It says what to do with each thing, why, and what you get for it. A click ticks a line or leaves it out. A right-click keeps a "
        .. "thing for good." },
    { page = "clean", at = { "sell" }, title = "Sell the junk",
      text = function()
        return "Everything with a tick that a vendor pays more for. " .. (TP.Owns("vendor") and "Your Toolbelt's vendor comes to you." or "You need "
          .. "a vendor for that.") .. " A vendor gives the last 12 things back if you change your mind."
      end },
    { page = "clean", at = { "post" }, title = "Post what's worth more",
      text = "At the auction house this puts up everything with a tick, each one just below the cheapest." },
    { page = "clean", at = { "delete" }, title = "Throw old quest items away",
      text = "Only things for quests below level 80 that you don't have any more. You tick them yourself, and it asks you once more." },
  } },
  { name = "money", title = "Make gold while you farm", icon = "INV_Misc_Coin_16", page = "money", steps = {
    { page = "money", at = { "go" }, title = "MooMoney", text = "This button begins and ends it. While it's on, a small bar stays on your screen, and you can put it where you want it." },
    { page = "money", at = { "bar", "go" }, title = "One question for each new thing", text = "As soon as something is worth it, the bar asks: auction house, bank, vendor or not now? It says what the auction house would "
      .. "leave you after its fee, and what a vendor pays. You can click it during a fight, too." },
    { page = "money", at = { "ways", "list" }, title = "Always the same answer?", text = "Tick \"Always do that with this one\" in the bar, or make a mark here. Then it happens without a question. A mark at Ask brings the "
      .. "question back." },
    { page = "money", at = { "from" }, title = "Only what's worth your time", text = "It asks about things that bring at least this much. Everything below that stays in your bags." },
    { page = "money", at = { "stores" }, title = "Where things to keep go", text = "Moo's Piggy Bank is there for all of your characters. Your own bank and the one of your guild work, too. They go there when your bags get full, or "
      .. "with a click on the bank in the bar." },
    { page = "money", at = { "mail" }, title = "The gold of your sales", text = "When something has sold, it fetches the gold out of your mailbox by itself, also while you fight." },
    { page = "money", at = { "books" }, title = "Which books it needs", text = function()
      local missing = {}

      for _, one in ipairs(TP.MooMoney.BOOKS) do
        if TP.Owns(one[1]) == false and one[1] ~= "guildBank" then
          missing[#missing + 1] = one[2]
        end
      end

      return "Each part of it needs one of the books from Ebonhold's shop. " .. (missing[1] and format("You don't have: %s. Without those, things wait until you're there yourself.", table.concat(missing, ", ")) or "You have all that it "
        .. "needs.")
    end },
  } },
  { name = "auto", title = "Let loot go by itself", icon = "INV_Enchant_ShardPrismaticLarge", page = "auto", steps = {
    { page = "auto", at = { "violet" }, title = "The Violet Hold is ready", text = "Everything that its bosses drop, on Normal and heroic, with what a vendor pays and what the materials bring when it's "
      .. "disenchanted. The better one of the two is green." },
    { page = "auto", at = { "list" }, title = "Tick what you never keep", text = "One box sells a thing, the other one disenchants it. A copy from a Torment counts like the thing itself." },
    { page = "auto", at = { "best", "all" }, title = "Or all at once", text = "\"What brings more\" picks the better one for each line. You can still change single ones." },
    { page = "auto", at = { "input" }, title = "Anything else, too", text = "Put the cursor here and click an item with Shift, or type its name. Or drop it on the list, or tick it under My bags." },
    { page = "auto", at = { "trash" }, title = "Moo Delete", text = "For what nobody pays for, like the dust and the shards from disenchanting. What has a tick there is deleted as soon as you've looted it. What you take "
      .. "out of your mail or a bank yourself stays." },
    { page = "auto", at = { "ticks" }, title = "What stays all the same", text = "Things with a V affix, and gear that's better than what you wear. Your wishlist, your equipment sets and what you keep on "
      .. "other pages stay, too, and the list says why." },
    { page = "auto", at = { "buttons" }, title = "Then just play", text = function()
      return (TP.Owns("vendor") and "After each fight your Toolbelt's vendor takes what's on the list, and the chat says what it was. " or "The next vendor that you open gets what's on the list. ")
        .. "The game wants one click for each thing that's disenchanted, so a button comes up for those."
    end },
  } },
  { name = "direct", title = "Buy without the fee", icon = "INV_Misc_Note_01", page = "deals", steps = {
    House("buy", "scan"),
    { page = "buy", at = { "list" }, title = "Pick an auction", done = Now("row"),
      text = "Search for something, or pick a kind at the left and click a thing, until you see its auctions. It's worth it for tomes and gear, "
        .. "not for cheap materials." },
    { page = "buy", at = { "ask" }, title = "Press Whisper seller", done = Now("offering"),
      text = "The panel works out a price that's better for both of you." },
    { page = "buy", at = { "offer", "ask" }, title = "Check your offer",
      text = "Change the price or the words if you like. By mail means cash on delivery: you pay when you take it out of the mailbox." },
    { page = "buy", at = { "send", "ask" }, title = "Press Whisper it", text = "One click is one whisper. Nobody is asked twice a day for the same thing." },
    { page = "deals", at = { "list" }, title = "Wait for the answer",
      text = "What they write shows up here. You can write back, invite them, or pay for their mail when the price is right." },
  } },
  { name = "peers", title = "Get a rare tome from a player", icon = "INV_Misc_GroupLooking", page = "peers", steps = {
    { page = "peers", at = { "kinds" }, title = "See what others post",
      text = "WTB is what somebody wants, WTS is what somebody sells. For you shows requests for things that you have, and offers from your wishlist." },
    { page = "peers", at = { "foot", "list" }, title = "Whisper a player",
      text = "Click a post, then the button with the whisper. The words are ready in your chat, just press Enter." },
    { page = "peers", at = { "want" }, title = "Press I want", done = Now("forming"),
      text = "Rare tomes often never get to the auction house. A request shows everybody with this panel what you'd pay." },
    { page = "peers", at = { "form", "want" }, title = "Pick the item and say what you pay",
      text = "Type a part of its name and click the right line. Then the gold, and Post the request. Whoever has one gets told." },
  } },
  { name = "service", title = "Offer or book a service", icon = "INV_Misc_GroupLooking", page = "services", steps = {
    { page = "services", at = { "kinds" }, title = "Pick a kind of service",
      text = "For example runs or Torment unlocks. The list comes from the players with this panel. Those who are offline are gray, and you can leave them a message." },
    { page = "services", at = { "foot", "list" }, title = "Whisper a player",
      text = "Click a post, then the button with the whisper. The words are ready in your chat, just press Enter. A run with free slots has Ask for a slot, too: after a yes from its host you're in the group." },
    { page = "services", at = { "offer" }, title = "Press Post yours", done = Now("forming"),
      text = "Say what you offer and what it costs. I'm looking, right below, asks for something instead. You can have three posts, with all of your characters or with just one. They stay for three days after you've logged off." },
    { page = "services", at = { "form", "offer" }, title = "Fill it in",
      text = "Leave the gold empty if people should ask. You can also take things from the shop for it: then the exact number of DP goes into the world chat, too. Under Mine you can change it or delete it." },
  } },
}
