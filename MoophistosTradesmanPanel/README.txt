Moophisto's Tradesman Panel 1.0
by Moophisto, for Project Ebonhold (World of Warcraft 3.3.5a)

Buying, selling, Echo tomes, quest items, mail, gold, direct deals, Donation Points for gold and services in one simple window. No groups,
no operations, nothing to set up. A tauren keeps an eye on it. Sometimes two.

This addon is being actively updated, and some info might be wrong. If something is off, say so on the Ebonhold Discord or at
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


WHAT IT DOES

The menu at the left has seven lines, and each one says what's behind it right now.

Home           What's worth doing right now, the most gold at the top: collect mail, sell what's in your bags, get what your contracts need,
               put gold away. Each line has one button that does it. Below that is your Toolbelt: a click opens what you own from
               anywhere, and what you don't own can be had for gold on the DP market.
DP market      Donation Points for gold, see below. It's the golden line. "TP to Dalaran" on that page takes you to the meeting.
Sell
  My bags      Each thing with what it brings, after the auction house's fee. Orange means that a vendor pays more. The price is filled in,
               and one click posts it. A right-click keeps something for good.
  My auctions  Shows whether you are still the cheapest, and takes auctions back.
  Clean up     Gray things, tomes you know, everything else that a vendor pays more for, and quest items from below level 80. It says why,
               you decide.
Buy
  Auction house  Everything that's for sale, sorted the way people look for things: all one-handed weapons together, all two-handed ones,
               everything that shoots, armor by material and place, jewelry, tomes, gems and so on. "I can use" leaves out what your class
               can't wear. Or type a name. Pick an auction, and one more click buys it.
               "Scan all" looks at everything in some seconds, like Auctionator does. "V affixes" is the second search: it finds everything
               with an affix of rank V, whatever it's on, see below.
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
  TomeRanks    All tomes by price, and which ones are overpriced because a boss drops them every time, in a raid that's open or soon will be.
Mail and gold
  Mail         One click takes the gold and items out of all mails, more than 50 as well. Mail that wants money from you stays untouched.
               The number only counts mails with something to collect. Letters that you've read stay in the game's mailbox until you delete
               them.
  Gold         All your characters and the Warband bank. Puts away what is above the sum you want to keep, by itself if you like, and takes
               gold out again. And with a tick in Settings it gets missing gold back from there when you buy something. At the auction house
               that needs the Toolbelt's bank. The bank closes right after the gold has moved, and you're still on the same page. If you've
               opened a bank yourself and the gold goes in by itself, the bank stays open, unless you tick "Then close the bank again".
Services       A list on which players offer runs, Torment unlocks, crafting and other things for gold, by category. One click prepares a
               whisper. "Post yours" puts up to three posts of your own on it. Everybody who has this panel sees them while you're online.

Walkthrough    13 short tours through the real window: sell something, buy something, get an Echo tome, empty the mailbox, sell your DP and
               so on. Everything but the thing to click goes dark, a hand points at it, and when you've clicked it, the next step comes by
               itself. The steps are also there as a list to read. It only shows you around: nothing is bought or sold without your click.

It also remembers which tomes each of your characters knows, and shows prices, affixes, tomes and boss drops in tooltips.

Do you own parts of the Toolbelt? With its mailbox, bank, vendor or auction house the buttons work from anywhere.


AFFIXES

- "Bracers of Sizzling Heat of Stalwart III" are just Bracers of Sizzling Heat here. Ranks I to IV and the game's own endings don't count,
  neither in a search nor in a price.
- Rank V counts. It has a price of its own: the cheapest auction with that V, whatever it's on. That's the price for selling a thing with a V.
- From item level 200 on it looks at both, the thing and its V, and takes the higher price. It says which one it was.
- The list of V affixes shows which ones you know already, what they do, and what they cost. "Not known yet" only has those that your class
  can use and that you haven't learned.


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
  gold or the items that you agreed on aren't in there, it says so in red. It only goes by what your own trade window shows, never by what the
  other panel says.
- When something goes wrong, "Report" makes a ticket for the GMs with all of that in it. You can change the text, and you send it yourself.
- After an order both can review each other in one of a few fixed sentences, with their name on it. Everybody who has this panel sees that.
  The reviewed player can say that it isn't true, and then that shows, too. Nobody checks reviews. A friend can write a good one.
- An offer or a request comes back by itself when you log in again within three days, and a line in the chat says so.
- The DP prices are from the shop for Fresh I on December 25, 2026. If the shop shows another price, talk to the buyer first.
- The game only saves what an addon knows when you log out or type /reload. After a crash the other panel sends an open order once more.


GOOD TO KNOW

- It never buys, posts, whispers or throws away anything without a click from you. By itself it only does what you've said yes to: gold
  into the Warband bank or out of it, and gray things to a vendor. It asks about those at the first vendor.
- A price far below the usual one is somebody's typo or a trick, so it isn't taken over. When you want to post something for less than half
  of what it usually costs, it asks.
- A lasso can't buy alone, the game doesn't let an addon do that. It waits, rings and gets everything ready, and the click is yours.
  After "Not this one", a new Max price or a new lasso starts all over. Lasso Tome is for one tome, then it's off. Lasso Quest Items never
  goes above the sum it has shown you, and what lies in your mailbox counts, so nothing is bought twice.
- The services list and the DP market travel through a chat channel of their own, MooServices. Its lines don't show up in your chat, and
  you're in it from the moment you open the panel for the first time after logging in, or while you have a post up or an order open.
  Everybody can read what you write there. A post shows while you're online and not AFK. Nobody checks whether a player keeps their word, so
  agree on when you pay.
- Every line has the item's own picture. The mouse on it shows the item, shift-click puts it into the chat, ctrl-click tries it on.
- Things you have protected with an alt-click for Ebonhold's own scrap button are left alone.
- One click is one whisper. Nobody is asked twice a day for the same thing, and a text can be changed before it goes out.
- The game allows a quick scan of everything once in 15 minutes. After your first one it also does that by itself when many prices are
  missing, there's a tick for that in Settings. If the server doesn't want to give out everything at once, "Scan all" goes page by page in
  the background. That takes some minutes, and you can go on meanwhile. When another addon scans everything, this one reads along.
- Prices stay on your computer. If TradeSkillMaster or Auctionator is installed, their prices fill the gaps.

Commands: /mtp opens and closes it, /mtp help explains the page that you're on, /mtp walkthrough has the tours. Also with a page: /mtp sell,
buy, auctions, tomesearch, tomeranks, quests, mail, gold, clean, deals, dp, orders, services, settings. /mtp shopping shows the shopping list,
/mtp dalaran takes you to Dalaran.
/tradesman and /tman do the same.


LICENSE

GNU General Public License, version 2. See LICENSE.txt. The list of quest items comes from AzerothCore's database (GNU GPL v2). Fan-made,
not affiliated with Project Ebonhold or Blizzard Entertainment.
