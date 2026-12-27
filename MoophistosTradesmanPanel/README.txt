Moophisto's Tradesman Panel 1.3.2
by Moophisto, for Project Ebonhold (World of Warcraft 3.3.5a)

Buying, selling, Echo tomes, quest items, mail, gold, a player market, Donation Points for gold and services in one simple window. No
groups, no operations, nothing to set up. A tauren keeps an eye on it. Sometimes two.

This addon is being actively updated, and some info might be wrong. Ideas or bugs? Message Moophisto on Discord: ibryguy. "Ideas or bugs?"
at the bottom of the window has the name to copy, and a text with your version and the last errors to go with it.
https://github.com/myAgentic/Moophistos-Addons


INSTALL

1. Close the game.
2. Unzip, and put the folder MoophistosTradesmanPanel into Interface\AddOns, so that you end up with
   Interface\AddOns\MoophistosTradesmanPanel\MoophistosTradesmanPanel.toc
3. Start the game and talk to any auctioneer, or type /mtp, or click Moophisto at the minimap. There's nothing to set up.
4. New to this? Press "Walkthrough" at the top of the window. You pick what you want to do, and Moophisto takes you there step by step.
   The question mark next to it, a click on Moophisto or /mtp help explains the page that you're on.

Updating? Close the game, delete the old folder, put in the new one, start the game. /reload isn't enough: the game only finds new files
when it starts. Your settings and prices stay.

It opens by itself at the auction house, with three tabs of its own. The game's own window is one tab away: Browse, below the panel.

The wheel at the top of the window opens the settings. The background and Moophisto himself can be turned off there.


NEW IN 1.3.2

- Fixed: whatever players on a Torment offered or asked for never got to anybody else, because Ebonhold puts "[Torment IV]" in front of
  everything they say. That goes for the DP market, the player market, the services and the reviews. Whoever wants to see them needs this version.
- Fixed: "Craft next" on the page Professions. It gives a slow server its time, says the game's own reason when something is in the way, like
  "Requires Anvil", waits while you click the item that an enchant goes onto, and isn't gray any more because of unfinished reading.
- "Tip the creator" has the right name now: Moophisto.

NEW IN 1.3.1

- Fixed: 1.3 couldn't open its window on Ebonhold, and the tabs at the auction house stayed empty.

NEW IN 1.3

- Moo's Piggy Bank: everything about the bank that all of your characters share (Ebonhold calls it the Warband bank) is on one page now.
  "What it does" explains it and has the switches. "Gold" puts gold away and takes it out, "Fill it" has the things that go in for your
  other characters, and "All my things" finds whatever you own, on every character. It also shows how far you are with Ebonhold's
  achievement for the gold in there. /mtp bank opens it, and /mtp gold and /mtp storage still work.
- Player market: WTB and WTS without the chat. Rare tomes and other valuable things often never get to the auction house, so say what you
  want and what you'd pay, or what you sell. Everybody with this panel sees it, and whoever has the thing or wants it gets told. One click
  prepares the whisper. You can have five posts, and there's no fee. /mtp players opens it.
- When you lasso a tome, the panel asks whether to put up a request for it on the player market as well. It goes away with the lasso.
- Every window can be folded up to its title bar: the small button next to the cross, or a double-click on the bar. A lasso goes on.
- Reagents on the page Professions: where Ebonhold's own materials and the ones for your recipes come from, and "Track" counts what you
  farm. /mtp reagents opens it.
- Cooldowns on the page Professions: transmutes, Icy Prisms, Titansteel and everything else that can only be made once a day or less often,
  for all of your characters, and one button that makes what's ready. Next to it: ore to prospect, herbs to mill and boxes to open, with a
  click each. /mtp cooldowns opens it. With ideas from Alandessa.
- Call board, below your professions: the 32 things that the daily profession contracts are known to ask for, from Light Armor Kits to Ethereal
  Ink. How many you have of each, whether you can make it, or which of your characters can. Make some ahead, then you have them when the
  board asks. They also go into Moo's Piggy Bank with your other contract materials. /mtp dailies opens it.
- The queue knows how to get one material out of another: a right-click on a missing Eternal Fire makes it out of the Eternal Life that you
  have, in several steps if it takes that. It waits for a cooldown instead of trying.
- An affix on a two-handed weapon counts double, unless you have Titan's Grip or the Echo for it: then only on polearms and staves.
  The page Buy and the tooltips say so.
- Fixed: an ordinary profession contract on the call board could leave all pages empty, also after a new start.
- Players with more bad reviews than good ones come last on the DP market and the player market, are never picked by themselves, and the
  question before a trade begins with the bad review.
- It asks before you post something for less than half of what the cheapest other one costs.
- An offer goes off the player market when you don't have the thing any more, and a request changes with its lasso. The chat only shows
  posts from 500 gold on, one every five minutes at most.
- Mail: "Write a letter", with items and gold. Moo's Piggy Bank: ticks for what goes in, and what you take out stays out.
- V affixes: a colored stripe for each kind, which class can use it, and a price that includes the anvil.
- One golden button on each page, that's what comes next. Red ones can't be undone, and they ask first.
- The number of players at the bottom can't be driven up by a single person any more.
- It's also a module of Bull Necessities by Moophisto now: the suite's window has two doors to it, and a tab leads back.


WHAT IT DOES

The menu at the left has ten lines, and each one says what's behind it right now.

Home           What's worth doing right now, the most gold at the top: collect mail, sell what's in your bags, get what your contracts need,
               put gold away. Each line has one button that does it. Below that is your Toolbelt: a click opens what you own from
               anywhere, and what you don't own can be had for gold on the DP market.
DP market      Donation Points for gold, see below. It's the golden line. "TP to Dalaran" on that page takes you to the meeting.
Player market
  WTB and WTS  What players want from each other and what they sell, straight from player to player. "For you" shows requests for things
               that you have on any of your characters, and offers from your wishlist. A right-click on a line prepares the whisper. "I want
               something" and "I sell" put up a post of your own: pick the item, say how many and how much gold, and add a note if you like.
               Settings has a tick for the lines in the chat.
  Services     A list on which players offer runs, Torment unlocks, crafting and other things for gold, by category. One click prepares a
               whisper. "Post yours" puts up to three posts of your own on it. Everybody who has this panel sees them while you're online.
Sell
  My bags      Each thing with what it brings, after the auction house's fee. Orange means that a vendor pays more. The price is filled in,
               and one click posts it. A right-click keeps something for good.
  My auctions  Shows whether you are still the cheapest, and takes auctions back. "History" has everything that you've sold and bought and
               what came back, "By item" the sums: how often something sells, for how much, and what's left after your purchases. It's
               written down when you take the gold or the items out of the mail, with this panel or without it. How many pieces a sold
               auction had is only known when you've posted it or looked at My auctions since then.
  Clean up     Gray things, tomes you know, everything else that a vendor pays more for, and quest items from below level 80. It says why,
               you decide.
Buy
  Auction house  Everything that's for sale, sorted the way people look for things: all one-handed weapons together, all two-handed ones,
               everything that shoots, armor by material and place, jewelry, tomes, gems and so on. "I can use" leaves out what your class
               can't wear. Or type a name. A click on a thing shows its auctions, each one with its stats, and "< Back" takes you to
               where you were. Pick an auction, and one more click buys it. If you don't have enough gold on you, it gets the rest out of
               Moo's Piggy Bank and then asks again whether to buy.
               "Scan all" looks at everything in some seconds, like Auctionator does.
  Quest items  What your daily and weekly contracts from the call board still need, and what that costs, with a max price of its own for
               each item. "Lasso Quest Items" holds everything ready that's cheap enough, one after the other. You just click until nothing
               is missing.
  Direct deals The auction house keeps 15%. "Whisper seller" asks a seller directly, and you split that: they mail it with cash on delivery
               (up to 10,000 gold), or you meet. The answers are here.
Echo tomes
  TomeSearch   Your wishlist for Echo tomes, for all of your characters. The builds from EbonAPI and the wishlists in the Echo journal come
               in by themselves, each with its progress: how many of its tomes you know, which ones are missing, and what those cost. A tick
               says whether a build counts. No EbonAPI? "Import build" takes a code or a link from the Echo Builder on project-ebonhold.com.
               The plus and minus signs add and remove single tomes.
  Lasso Tome   Lies in wait for a tome. Every line in TomeSearch has a box "Max price" with a recommended price in gray: take it or type
               your own, and press "Lasso". As long as the panel is open at the auction house, it looks again and again. When one costs that
               much or less, it rings and holds it ready: one click, and it's yours. "Not this one" means no to that price, so it only rings
               again for something cheaper. "Cancel this lasso" and "Cancel all lassos" are right there, too.
  TomeRanks    All tomes, by price or by how many builds want them, and whether each one is a bargain, fair or overpriced.
V affixes      Every affix of rank V that's for sale, whatever it's on, what it does, and whether you know it already. The purple line in
               the menu. See below.
Professions    "Read my professions" opens each of them once for a moment, without its window. Then all recipes are in one list. The star
               says whether a recipe still gives skill. Green under "Can make" is what's in your bags, the number in brackets counts your
               bank, the Extended bank and Moo's Piggy Bank, too. A right-click puts a recipe into the queue. The queue shows every
               material: how many you need, have, and what's missing. "Get it from my banks" fetches them, "Lasso what's missing" waits
               for them at the auction house, and a right-click on a material that you can make yourself puts it into the queue.
               Ebonhold's two banks only give whole stacks. "Cooldowns" has what can only be made once a day, for all of your characters,
               and takes ore, herbs and boxes apart. "Artisan" is the guide to Ebonhold's Tormented recipes: pick a profession at the
               left, and the button at the bottom does the next step.
Mail           Your mailbox as one list, by kind, sorted however you like. One click takes the gold and items out of all mails, more than 50
               as well, or only out of one kind. Mail that wants money from you stays untouched. Letters with words in them stay until you
               delete them, those from support go when you say so.
Moo's Piggy Bank
  What it does Everything that the bank for all of your characters can do for you, with a switch for each part.
  Gold         All your characters and the bank. Puts away what is above the sum you want to keep, by itself if you like, and takes gold
               out again. When you buy something, missing gold comes out of there by itself, there's a tick for that. At the auction house
               that needs the Toolbelt's bank. The bank closes right after the gold has moved, and you're still on the same page. If you've
               opened a bank yourself and the gold goes in by itself, the bank stays open, unless you tick "Then close the bank again".
  Fill it      Tomes that this character knows and another one still needs, Ebonhold's own items like Tormented Cloth, and materials for
               profession contracts. You see the list first, a click keeps something here, and with a tick it happens by itself.
  All my things  Where everything lies, on all characters that you've logged in with. It knows a bank or a mailbox as soon as it was open
               once. "Get it" takes things out of your banks. A guild bank only counts with the tick, for a guild that's only yours.

Walkthrough    18 short tours through the real window: sell something, buy something, get an Echo tome, empty the mailbox, sell your DP and
               so on. Everything but the thing to click goes dark, a hand points at it, and when you've clicked it, the next step comes by
               itself. The steps are also there as a list to read. It only shows you around: nothing is bought or sold without your click.

It also remembers which tomes each of your characters knows, and shows prices, affixes, tomes and boss drops in tooltips.

Do you own parts of the Toolbelt? With its mailbox, bank, vendor or auction house the buttons work from anywhere.


AFFIXES

- "Bracers of Sizzling Heat of Stalwart III" are just Bracers of Sizzling Heat here. Ranks I to IV and the game's own endings don't count,
  neither in a search nor in a price.
- Rank V counts. It has a price of its own: the cheapest auction with that V, whatever it's on. That's the price for selling a thing with
  a V.
- From item level 200 on it looks at both, the thing and its V, and takes the higher price. It says which one it was.
- The page V affixes shows which ones you know already, what they do, and what they cost. "Not known yet" only has those that your class
  can use and that you haven't learned. A click on one shows everything that has it on it, the cheapest first. The anvil takes it out and
  puts it on your own gear.


WHAT A TOME IS WORTH

Many tomes go for a copper, and some of those are in half of all builds. So a price alone says little, and the panel looks at three things:

- How many builds want it. Players publish their builds in Ebonhold's Echo journal, and the panel counts in how many of them each tome is,
  for all classes, every three days. One that a build wants several times counts more. TomeRanks has the number in the column "Builds".
- What tomes really cost on your realm. One that more builds want than nine of ten others is worth what an expensive tome costs. What goes
  for less than 50 gold is nearly given away, so that's no measure.
- What it takes to get it yourself. Whoever buys a tome pays for convenience, so it says how often it drops and where, for example "1% from
  Jammal'an the Prophet, Sunken Temple", and that this saves you about 100 runs. It's never worth more than what farming would bring you in
  the same time. That's an estimate: an hour for a raid boss, 20 minutes for a dungeon, and 1,500 gold for an hour of farming.

"Bargain" is less than half of that, "Overpriced" more than twice as much, or a tome that no build wants. When you sell one, the suggested
price goes by the same number, and so do the Max price of a lasso and Clean up.


THE DP MARKET

- DP sellers say how many Donation Points they'd spend for others, and how much gold they want for one. Buyers put up a request: they pick
  the items from Ebonhold's shop, how many of each, and what they pay for one DP if they like. Then one orders from the other, or offers to
  get it.
- Before every offer, request, order and yes the terms come up, with a link to the GMs' post: a deal is a deal, and whoever backs out of an
  agreed trade, doesn't pay or doesn't deliver gets punished like a thief, up to a ban.
- An order is agreed when both have said yes and both panels have confirmed it. The seller shouldn't buy anything before that, because the
  shop takes nothing back. An agreed order is only off when both say so. As long as the other panel hasn't confirmed your yes, you can take
  it back.
- One trade window moves 214,748 gold and six different things at the most. A bigger order goes through in several trades, and in each one
  you get items for exactly their price, so nobody pays or hands over anything in advance. What costs more than that for one piece can't be
  ordered.
- Both panels write down what was agreed on and what has changed hands, with the time. The order and the yes also go out as whispers, so
  they're in the server's log.
- The shopping list shows the seller what to buy for whom, with a button that opens the page of the item in the browser. An addon can't show
  a web page inside of the game. With the game in a window you see both side by side. What has been bought ticks itself off as soon as it's
  in the bags, and then the buyer hears that it's time to meet.
- In the trade window a small helper puts your side in with one click and says whether theirs is right. It never accepts for you. When the
  gold or the items that you agreed on aren't in there, it says so in red. It only goes by what your own trade window shows, never by what
  the other panel says.
- When something goes wrong, "Report" makes a ticket for the GMs with all of that in it. You can change the text, and you send it yourself.
- After an order both can review each other in one of a few fixed sentences, with their name on it. Everybody who has this panel sees that.
  The reviewed player can say that it isn't true, and then that shows, too. Nobody checks reviews. A friend can write a good one.
- Reviews count for all characters of a player. For that each character says which others are yours, but only after you've agreed to the
  terms, and only when somebody asks about you on the DP market. A good name can't be borrowed: good reviews of another character only count
  when both of them have said that they belong together.
- An offer or a request comes back by itself when you log in again within three days, and a line in the chat says so.
- The DP prices are from the shop for Fresh I on December 25, 2026. If the shop shows another price, talk to the buyer first.
- The game only saves what an addon knows when you log out or type /reload. After a crash the other panel sends an open order once more.


GOOD TO KNOW

- It never buys, posts, whispers or throws away anything without a click from you. By itself it only does what you've said yes to: gold
  into Moo's Piggy Bank or out of it, things for your other characters into it, and gray things to a vendor. It asks about those at the
  first vendor.
- A price far below the usual one is somebody's typo or a trick, so it isn't taken over. When you want to post something for less than half
  of what it usually costs, it asks.
- A lasso can't buy alone, the game doesn't let an addon do that. It waits, rings and gets everything ready, and the click is yours.
  After "Not this one", a new Max price or a new lasso starts all over. Lasso Tome is for one tome, then it's off. Lasso Quest Items never
  goes above the sum it has shown you, and what lies in your mailbox counts, so nothing is bought twice.
- The player market, the services list and the DP market travel through a chat channel of their own, MooServices. Its lines don't show up
  in your chat, and you're in it from the moment you open the panel for the first time after logging in, or while you have a post up or an
  order open. Everybody can read what you write there. A post shows while you're online and not AFK. Nobody checks whether a player keeps
  their word, so agree on when you pay.
- Every line has the item's own picture. The mouse on it shows the item, shift-click puts it into the chat, ctrl-click tries it on.
- Things you have protected with an alt-click for Ebonhold's own scrap button are left alone.
- One click is one whisper. Nobody is asked twice a day for the same thing, and a text can be changed before it goes out.
- The game allows a quick scan of everything once in 15 minutes. After your first one it also does that by itself when many prices are
  missing, there's a tick for that in Settings. If the server doesn't want to give out everything at once, "Scan all" goes page by page in
  the background. That takes some minutes, and you can go on meanwhile. When another addon scans everything, this one reads along.
- Prices stay on your computer. If TradeSkillMaster or Auctionator is installed, their prices fill the gaps.

- How many players use this panel is counted through a hidden chat channel, MooHerd, which all of Moophisto's addons share. "So far" is a
  good guess, because there's no list anywhere. A right-click on the number takes you out of it.

Commands: /mtp opens and closes it, /mtp help explains the page that you're on, /mtp walkthrough has the tours. Also with a page: /mtp
sell, buy, auctions, history, affixes, tomesearch, tomeranks, quests, professions, reagents, queue, cooldowns, mail, bank, gold, storage,
clean, deals, players, dp, orders, services, settings. /mtp shopping shows the shopping list, /mtp dalaran takes you to Dalaran.
/tradesman and /tman do the same.


CONTRIBUTORS

Alandessa, the author of TransmuteHelper and IcyPrismHelper: the ideas for the cooldowns, for prospecting and opening with one click, and for
transmuting in several steps.


LICENSE

GNU General Public License, version 2. See LICENSE.txt. The list of quest items and what can be prospected or milled come from AzerothCore's
database (GNU GPL v2). Fan-made, not affiliated with Project Ebonhold or Blizzard Entertainment.
