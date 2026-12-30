| File | What it is |
|---|---|
| **`MoophistosTradesmanPanel-1.5.12.zip`** | Moophisto's Tradesman Panel alone. If you have Bull Necessities by Moophisto, you don't need it: the panel is in there |

"Source code" isn't for the game.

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

## New in 1.5.9

**Selling**

- **The tick box at the top of the page Sell takes everything now,** also what's kept because it could be worth something. Before that goes up for sale there's one question with all of it: "They may be worth keeping." One button sells it all, the other one only the rest.
- **What's kept by itself can be let go:** a click on its mark, and it's like any other thing from then on. A vendor still never gets what brings more at the auction house.
- **Trade goods go up for sale in the amounts that call board contracts ask for,** when that's what players buy them for.
- **The auction house stays open while you fight and quest.** Fold the panel up, and it's a small bar that goes on with what it was doing: scanning, posting, the lasso. When a loading screen closes the auction house, the Toolbelt's one opens it again.

**Quest items**

- **The page has what you need for all turn-ins of the day,** not only for one, and also for contracts that you haven't taken from the board yet.
- **The lasso only buys whole turn-ins.** When a contract wants 10 and there are only 8, it buys none of them and waits. Both have a tick.

**Mail and Moo's Piggy Bank**

- **The mailbox opens in a small window of its own.** Minimize it, and a small bar stays that says what's still in there.
- **"Sort" for all of your banks:** ore into a mining bag, herbs into a herb bag and so on, in whichever bank that bag is, half-full stacks together, and one kind of thing next to the other. You see what it's going to do first, and "Stop" ends it at any time. `/mtp sort` does the same.
- **The first time that you open a bank, Moo's Piggy Bank asks how it should work:** what goes in there by itself, how much gold stays with you, and whether it opens and closes on its own.

**And**

- **Jewelcrafters:** a tip on the page for artisans shows the way to a legendary ring, step by step, with the fragments that you have.
- **One profession can stay on the screen** in a window of its own.
- **When something breaks,** a small note says so, never during a fight, and "Ideas or bugs?" makes a text for Discord with everything that's needed to fix it.
- **With ElvUI** the bank opens in one window and not in two, and all words keep their size.

**New in 1.5.8:** "My V affixes" on the player market offers everything that you've learned at rank V with one click, for all players with this panel and in the world chat.

**Update:** close the game first, because there are new files. Put the new folder over the old one and start the game. Your settings and prices stay. [EbonForge](https://github.com/myAgentic/Moophistos-Addons#ebonforge) does it by itself.

It's being actively updated, and some info might be wrong.
