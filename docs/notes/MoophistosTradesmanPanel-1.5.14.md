| File | What it is |
|---|---|
| **`MoophistosTradesmanPanel-1.5.14.zip`** | Moophisto's Tradesman Panel alone. If you have Bull Necessities by Moophisto, you don't need it: the panel is in there |

"Source code" isn't for the game.

## New in 1.5.14: a quick fix

- **No more error message right after the login.** The panel asked for its settings a moment before the game had loaded them. Nothing was broken or lost by it, it only made noise.
- **There are no new files in it,** so for everybody who has 1.5.13 a `/reload` is enough after the update.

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

## New in 1.5.12

- **Your auto-sell list counts more than everything that's kept by itself:** also Ebonhold's own things, like the Tormented recipes, and materials for contracts get sold when they're on it. Until now they stayed with you all the same.
- **What you've marked with an alt-click in your bags ("Always sold with junk")** is sold in the same way, as soon as it comes into your bags. For that you need the Toolbelt's vendor. Without it the next vendor gets it.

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

**Update:** close the game first, because there are new files. Put the new folder over the old one and start the game. Your settings and prices stay. [EbonForge](https://github.com/myAgentic/Moophistos-Addons#ebonforge) does it by itself.

It's being actively updated, and some info might be wrong.
