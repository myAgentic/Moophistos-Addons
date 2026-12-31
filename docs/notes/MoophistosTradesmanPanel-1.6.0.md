| File | What it is |
|---|---|
| **`MoophistosTradesmanPanel-1.6.0.zip`** | Moophisto's Tradesman Panel alone. If you have Bull Necessities by Moophisto, you don't need it: the panel is in there |

"Source code" isn't for the game.

## New in 1.6.0

- **"Vendor it under" 1, 5, 10, 25 or 50 gold:** on the page Sell, "My bags". What sells for less than that at the auction house goes to the next vendor by itself. All pieces of a thing count together, so 20 cloth for 80 silver each are 16 gold. Whatever is protected stays, and so does everything without a price from the last seven days. It's off until you click it.
- **Prices from real sales:** once after the login your panel tells the others what you've sold at the auction house in the last 48 hours: which thing, how many and for how much, and never who bought it. So everybody sees what a thing really sells for, and how many of it in 24 hours. The settings have a tick for it: without it you don't tell anything, and you don't see it either.
- **There's a small tab under the panel now.** Pull it down, and the lists show more lines, while all words and pictures stay as big as they are. The mouse wheel on the tab does it line by line, and a right-click brings the normal length back. It works at the auction house and for pages in a window of their own, too. The corner still makes everything bigger.
- **Every recipe has the game's own tooltip now:** what it makes, or what the enchant does, with what the materials cost and what it brings at the auction house.
- **Messages from Moophisto** reach the panel, too. A small note says that there's one, never during a fight, and `/mtp bell` opens the last ones.
- **Two of the game's own windows on each other,** like enchanting over your character, don't show through each other any more.

## New in 1.5.16

- **Professions:** when the game wants a click for each of them, the panel waits for yours now, and remembers that. Until now it asked without one each time, and the game wrote an error.
- **The window "New versions" stays out of your fights.** It waits until you've been out of combat for a while and aren't in a dungeon or raid. When a fight begins while it's open it goes away, and comes back when it's quiet again.

## New in 1.5.15

![Three tooltips: linen cloth is protected because the call board wants something that's made out of it, a cape is protected because it's better than what you wear, and a gray thing gets sold](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-tooltips.png)

- **Every tooltip says whether a thing is protected, and why:** the call board asks for it, something for the call board is made out of it, you make something out of it, a contract or your build wants it, it's better than what you wear, and so on. When nothing needs a thing it says that, too, and whether it gets sold with your junk.
- **What you take out of your mail, buy from a vendor, buy back or get in a trade** is protected: the Toolbelt's vendor never sells it by itself. An alt-click on it lets it go.

![The steps for two things in the queue: which ore to take out of the banks, what to buy, and what to make first](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-steps.png)

- **Professions: the queue has steps.** What to take out of your banks, what to buy, and what to make first. When a bar is missing, it looks for ore in your bags and banks, and then takes what's cheaper at the auction house, the bar or its ore. The same goes for cloth and bolts, leather, pigments and inks, and parts that are made of parts. A click on a step does it, a right-click changes your mind.
- **My auctions: "Cancel all 5"** cancels all of your auctions that are the same with one click, and "All 7 of this item" everything that you have up of an item, whatever it costs. It asks first, and a second click stops it.
- **The panel stays in front of the auction house,** also when that comes up while you craft. Until now it could end up behind it.
- **One bag: "Put away what's there already"** brings everything from your bags to where there's some of it, in your bank, the Extended bank and Moo's Piggy Bank. A right-click shows the list first, and a tick does it by itself at every bank.

## New in 1.5.13

![One bag: four colors for the bags, the bank, the Extended bank and Moo's Piggy Bank](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-one-bag.png)

- **Your bags, your bank, the Extended bank and Moo's Piggy Bank are one bag now,** each with a color of its own behind its things. Click a color at the top to hide it, right-click it to see only that one.
- **A click takes a stack out of a bank,** or puts it into the one that you've picked. You can also drag things from one color to another.
- **It opens at every bank,** with `/mtp bag` anywhere, or with your bag key when you tick that. Without a bank it shows what was in there the last time.
- **New bags go on with one click** in place of a smaller one, and what was in the old one moves along by itself. In your bank, too.
- **The auction house, the mailbox and vendors only see what's in your own bags,** the brown ones. Move there first what you want to sell or send. The bank closes by itself before one of those opens, so they don't get in each other's way.
- **Writing a letter** opens your bags in here, too, and Ctrl-click or Alt-click puts all of a kind into it.
- **Professions have been reworked:** more efficient and simpler. All 14 are there now, also herbalism, skinning and fishing. Thanks to Toxiso for the inspiration.
- **Only the front window shows** when several lie on top of each other. Until now, pieces of the one behind could come through.
- **Each page that takes the place of one of the game's windows** has "The game's window" at the bottom, which brings that one up instead.
- **Half an update:** when it has new files and the game is open, a `/reload` only brings half of it. From now on a window says so, and that the game has to be closed and started again.

**New in 1.5.14:** no more error message right after the login.

**New in 1.5.12:** what's on your auto-sell list gets sold, also Ebonhold's own things and materials for contracts, and what you've marked with an alt-click goes as soon as it comes into your bags.

## New in 1.5.11

![Moo Delete: the list of things that get deleted as soon as they're in your bags](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-moo-delete.png)

- **"Buy all quest items":** one click buys everything that your profession contracts ask for, without a question about the prices. Your own max price counts for each thing, or the usual one. It only buys the finished things, never what one would have to craft first.
- **Moo Delete:** a list of things that you never want, like Dream Shards and Infinite Dust. They get deleted as soon as they're in your bags. It only touches what you've put on that list, never quest items, legendary things or what you've protected. It's a tab on the page Auto-sell list, or `/mtp delete`.
- **Expired auctions to a vendor:** "Expired to vendor" on the page Mail takes what nobody wanted out of the mail, shows what a vendor pays for it, and sells it with one more click. It can also do it by itself.
- **History** has everything that you've sold, with the day and the price, as soon as the game says it.
- **Raw materials** like cloth, ore and herbs stay when you sell everything at once. "Raw materials, too" brings them in.
- **With a bank open,** a right-click on a tome that you don't know yet learns it. The game put it into the bank before.
- **Every "Are you sure?" has a tick "Never ask this again",** and "Ask again" in the settings brings all of them back. Selling better gear by hand doesn't ask any more.
- **What it said about the GMs was wrong.** They step in when somebody takes your gold or your things and doesn't do his part. Simply backing out of a deal isn't punished.
- **One way to crash is gone (Error #132), and the game should stutter less.** Ebonhold's own chat looks for web addresses in every line, also in the hidden channel in which Moophisto's addons talk to each other. The long codes in there kept it busy for a long time, and for some players the game crashed right in the middle of it. Now it never gets to see them, and neither the long codes of other addons where no chat window shows them.

**New in 1.5.10:** a page could come up with nothing in it after a lot of windows had been open. It was behind the window's own background. Now everything lies in front of it.

**New in 1.5.9:** the auction house stays open while you fight and quest, the mailbox has a small window of its own, and "Sort" puts everything in your banks where it belongs.

**Update:** put the new folder over the old one, and type `/reload` in the game. Coming from 1.5.14 or older, close the game first and start it again. Your settings and prices stay. [EbonForge](https://github.com/myAgentic/Moophistos-Addons#ebonforge) does it by itself.

It's being actively updated, and some info might be wrong.
