### Which file do I need?

| File | What it is |
|---|---|
| **`BullNecessities.zip`** | **The suite, 1.5.13 Beta.** The all-in-one addon. The four addons below are in it already, so most people only need this one |
| `BullNecessities-1.5.13-Beta.zip` | The same file, with the version in its name |
| `DungeonLockoutCountdown.zip` | Only Dungeon Lockout Countdown 1.0.6 Beta: the timer for your ten dungeons an hour, your raid lockouts, and the Cowsino as a time killer |
| `MoophistosTradesmanPanel.zip` | Only Moophisto's Tradesman Panel 1.5.16: auction house, tomes, mail, banks, DP market |
| `FrostveilFinder.zip` | Only Frostveil Finder 2.3.7: Gifts, Presents and world bosses of the Frostveil event |
| `MooRanks.zip` | Only MooRanks 1.2.10: ranks for guild leaders and officers |

"Source code" isn't for the game. The launcher that installs and updates all of them has a page of its own: **[EbonForge for Windows and Linux](https://github.com/myAgentic/Moophistos-Addons#ebonforge)**.

---

## New in 1.5.13: a quick fix

- **Inspecting somebody:** the item tooltips and the item level stay. The game only knows the gear of one player at a time, and pointing at anybody else on the way to that window was enough to lose it. Now the one in the window is asked for again right after.
- **The tooltips of Echoes have their real numbers.** Some of Ebonhold's texts came up with pieces like "@flat24@%" in them.
- **The window "New versions" stays out of your fights.** It waits until you've been out of combat for a while and aren't in a dungeon or raid. When a fight begins while it's open it goes away, and comes back when it's quiet again.
- **Three error messages are gone:** a heirloom in the list of what a vendor gets, the tooltip of "Teleport" in Moo's Farm, and opening a profession when the game wants a click for that.

This update has no new files: after EbonForge has put it in, a `/reload` in the game is enough.

## New in 1.5.12: herbs and ore on every map, and macros without typing

### Herbs, ore, chests and fishing pools

![Herbs, ore, chests and fishing pools: a list of what's around you, with what's there and when the next one is due, and next to it the small window of the map over the screen](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-nodes.png)

- **More than 22,000 places,** in dungeons, too, on the map over the screen, on the minimap and on the world map. A small dot is a place where one can come up, a picture means that somebody has seen it there, and gray with a clock means that it's been gathered, and when the next one is due.
- **Shared by everybody.** What you gather or point at with your mouse is told to all players with this addon, with its exact place. The clock is an estimate: it begins with the server's usual times and gets better the more people gather.
- **From node to node:** `/bull nodes` has a list of what's around you, and Moophisto leads you to the nearest one that should be there, and on to the next.
- **Find Herbs, Find Minerals and Find Fish take turns** by themselves, the more often the faster you move. Not in a fight, not while you cast, eat or sneak, and not with an enemy in front of you. `/bull track` switches that off and on.

### The map over the screen (beta)

- **It comes up in the middle of your screen** when you switch it on, with you in the middle of the map. Whoever locks it keeps his own place, and the settings have a button "Map to the middle".
- **Out in the world it shows more:** open Demonic Portals, Gifts and Presents that you haven't opened, waystones, the doors of dungeons, and where Moophisto leads you.
- **The dots of the game's own minimap** are on it, too, like what you're tracking and quest givers. That part is new and a beta of its own, so tell me if you don't see them. The settings have a tick for it.

### Macro Maker

![The Macro Maker: four skills in a list, each with a word for how it goes with the one before, whom it goes to and an "if", and below that what the macro does in plain words and its text](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-macro-maker.png)

- **Macros without typing.** Drag skills out of your spellbook, or pick them from a list. Trinkets and items work, too. They go all at once, one after the other, or the first that fits.
- **Each skill can have an "if"** of its own, joined with "and" and "or": a key that you hold, fight or no fight, enemy or friend, stance and more. And it can go to whoever your mouse is over, your focus or yourself.
- **It says in plain words** what your macro does and what's wrong with it, counts the 255 letters, and one click puts it on your bar.
- Eight examples to begin with, and your own macros can go in, too, or one that somebody has sent you. `/bull maker`

### Your things

![Three tooltips: linen cloth is protected because the call board wants something that's made out of it, a cape is protected because it's better than what you wear, and a gray thing gets sold](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-tooltips.png)

- **Every tooltip says whether a thing is protected, and why:** the call board asks for it, you make something out of it, it's better than what you wear, and so on. And it says when a thing isn't needed and gets sold.
- **What you take out of your mail or buy from a vendor** is never sold by itself any more, and neither is what you buy back or get in a trade. An alt-click on it lets it go.
- **"Save materials" has a choice now:** all of them, or only those that something needs.

### And

![The steps for two things in the queue: which ore to take out of the banks, what to buy, and what to make first](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/tradesman-panel-steps.png)

- **Professions: the queue has steps.** When a bar is missing, it looks for ore in your bags and banks first, and then takes what's cheaper at the auction house, the bar or its ore. The same goes for bolts, inks, and parts that are made of parts.
- **One bag: "Put away what's there already"** brings everything from your bags to where there's some of it, in all of your banks.
- **Call board: the first tick in the settings switches all of it off now.** Until now, contracts for dungeons were taken all the same. The call board's window has that tick, too.
- **My auctions:** one click cancels all of your auctions that are the same, or everything that you have up of an item.
- **The Tradesman Panel stays in front of the auction house,** also when that comes up while you craft. Until now it could end up behind it.

Most of these are wishes and reports from Discord. Thank you!

---

**Before that:** [1.5.10](https://github.com/myAgentic/Moophistos-Addons/releases/tag/BullNecessities-v1.5.10-Beta) made one bag out of your bags and all banks, and made windows keep out of each other's way. 1.5.11 took an error message away that came up right after the login.

**Update:** put the five folders over the old ones, and type `/reload` in the game. Coming from 1.5.11 or older, close the game first and start it again. Your builds and settings stay. [EbonForge](https://github.com/myAgentic/Moophistos-Addons#ebonforge) does it by itself.

**New here?** Download `BullNecessities.zip`, close WoW, unzip, put all five folders into `Interface\AddOns`, start the game, type `/bull`. What it can do is on the [front page](https://github.com/myAgentic/Moophistos-Addons#bull-necessities-by-moophisto).

This is a beta: it's being actively updated, and some info might be wrong.
