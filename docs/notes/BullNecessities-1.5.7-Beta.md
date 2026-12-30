### Which file do I need?

| File | What it is |
|---|---|
| **`BullNecessities.zip`** | **The suite, 1.5.7 Beta.** The all-in-one addon. The four addons below are in it already, so most people only need this one |
| `BullNecessities-1.5.7-Beta.zip` | The same file, with the version in its name |
| `DungeonLockoutCountdown.zip` | Only Dungeon Lockout Countdown 1.0.4 Beta: the timer for your ten dungeons an hour, your raid lockouts, and the Cowsino as a time killer |
| `MoophistosTradesmanPanel.zip` | Only Moophisto's Tradesman Panel 1.5.10: auction house, tomes, mail, banks, DP market |
| `FrostveilFinder.zip` | Only Frostveil Finder 2.3.5: Gifts, Presents and world bosses of the Frostveil event |
| `MooRanks.zip` | Only MooRanks 1.2.8: ranks for guild leaders and officers |

"Source code" isn't for the game. The launcher that installs and updates all of them has a page of its own: **[EbonForge 1.4.0 for Windows and Linux](https://github.com/myAgentic/Moophistos-Addons/releases/tag/EbonForge-v1.4.0)**.

---

## New in 1.5.7: contests in the Cowsino count everybody

- **People were missing:** whoever still had an older version when a contest began, and updated after that, never got into it. Now they're in right after the update, and count from zero.
- **The list has everybody who has played,** also those who are behind, and how far. It only had those who were ahead.
- **It's quicker:** the others know your place after a minute and a half instead of five, and whoever comes online later sees the whole list after some minutes.
- **The biggest Moogenerate** stands on the contest's page, too, and at the end it stays the way it was.

## New in 1.5.6: no more empty windows

- **The affix forge, the ash tree, the settings and other pages** could come up with nothing in them, above all after you had opened a lot of windows. They were there, but behind the window's own background, and only `/reload` helped. Now everything lies in front of it, in all of Moophisto's addons. A player tracked this one down, thank you!
- **Friends and guild:** the page Gear broke when your game had never seen one of the items that somebody wears.

## New in 1.5.5

The short version: a damage meter, an Echo picker, raid lockouts for all of your characters, a guide for after level 80, a table of all 75 prestiges, auto target for leveling dungeons, little tauren emojis, macros that you can share, and everything works next to ElvUI now.

### Moo's Meter, a damage meter made for Ebonhold

![Moo's Meter: the fights on the left, who did how much damage, what came from skills and what from Echoes, the bars on the screen, and the result of a DPS test](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-meter.png)

- **Damage, DPS, healing, damage taken, deaths and kicks** for your whole group, fight by fight, each with its Torment.
- **It knows Echoes.** The game only names what an Echo sets off. Here that counts for the Echo, so you see which of them carry you, and the same goes for affixes.
- **"Test my DPS"** is a clean test at a training dummy: it begins with your first blow, ends to the second, only counts your own damage, and says how much better you are than the last time.
- **One click puts a result into any chat.** The bars on the screen come up in dungeons and raids, unless you have another meter.

### The Echo picker

![The Echo picker: three cards, the best one in gold, what the build is still missing, and a hunt with orbs that asks first](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-picker.png)

- **A small window next to the cards.** "Takes them" does it for you, like before. "Shows me" leaves the choice to you and says which card is best for your build, and why, on Ebonhold's own cards, too.
- **It has what your build is still missing, and hunts for it with orbs:** for everything, or only for those that you click, with as many orbs as you allow. It asks first, and stops as soon as you have them.
- **With a tick the space bar takes the golden card.** Coming from EchoPicker? One click makes a build out of your lists. `/bull picker` opens it.

### After level 80, and prestige

![A guide for after level 80: seven goals with your own numbers, and what to do right now at the top](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-after-80.png)

- **A guide by Redox for farming after level 80, with your own numbers in it:** when the Endless steps of the ash tree open, how far the 16th prestige is, dungeons and portals, when raids are worth it, and what the next ten ranks of Endless Harvest cost. At the top it says what to do right now, and one click leads you to the places for the slayer achievements. It's the other side of Moovelong's page, or `/bull after`.
- **A table of all 75 prestiges:** the ashes that each one takes, how many Soul Shards make one Soul Essence, the most that you get out of it, and how much you still need until then. Type in other numbers to see what would be. It's on the page Prestige, or `/bull prestige table`.

![The table of all 75 prestiges: ashes, shards for one essence, the most of both, what's still missing, and the rewards](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-prestige.png)

### Raid Lockouts

![Raid Lockouts: seven raids in rows, six characters in columns, and how many bosses each of them has looted](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-raids.png)

- Which raid bosses each of your characters has looted this week, all of them next to each other, and when it all starts over. The padlock at the right end of the dungeon timer opens it, too. A character shows up after the first login with this version.

### Dungeons and leveling

- **Reset after a clear:** as soon as every boss of a dungeon is dead and you've left it, all instances are reset, so you get a new one the next time you walk in. A bar says it before, with a No. It keeps trying until all of them are new, and says which one is still full. When another dungeon isn't done yet, it waits for your click. `/bull instances` does it at any time.
- **Auto target in dungeons below level 80:** when an attack key of yours has no living target, it takes the nearest enemy first. The game doesn't let an addon target anybody, so it's still your key that does it. When a boss is close, a note comes up, and a click on it targets him. At level 80 it has a tick of its own, and that one is off.
- **Every queue is on the Torment that you're on right now.** The raid finder follows it now, too. When you pick another one in Ebonhold's window yourself, it counts for that queue.
- **The map over the screen has one set route for each dungeon,** from the door to the last boss. It follows the corridors instead of going through walls, shows the stairs and lifts, and learns from your steps where Ebonhold has changed a dungeon. The empty picture around the rooms is cut away.
- **Moovelong doesn't lead over mountains any more.** Without flying it follows the roads of Kalimdor and the Eastern Kingdoms.
- **Uldaman stays open after Archaedas** for the quest of the discs, which is worth a lot, and it talks to the keeper for you. "Leave without it" goes on at once. **The Ring of Blood** says that both twins have to die, although your quest is complete after one. **Splithoof Hold** in Thousand Needles is a place to level now.
- **The call board** has a tick for taking everything from its page "Other" by itself.

### Moo Chat and the Cowsino

![Moo Chat: a talk with little tauren emojis and the link of a macro, the list with all emojis, and a macro that somebody shares](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-chat.png)

- **32 little taurens** for :) ;) =P XD and many more, with a list to click them. They show up in the game's own chat, too, if you like.
- **Share your macros.** The button with the open book has your build and now your macros, too, and dragging one onto the line does the same. The others see a link, read the whole text first, and add it with one click. What runs code is marked in red. For players without this addon, its text goes into the line instead.
- **A name of your own** for somebody whose talk goes on with all characters.
- **A message no longer waits "until somebody is online" while they are,** only on another Torment or in a loading screen. "Their build" works across Torments, too, when both have this version.
- **Mouse over a player,** and the tooltip says whether they use this addon, and which version.
- **The Cowsino has a list of everybody who's in there,** and what they're at. Whoever has closed the window has a small sleeping screen above the head.
- **The leaderboard goes by net winnings now:** what you've won at the tables, less what you've lost there. Gifts, dungeons and what's borrowed don't count. Everybody begins at zero with this version. Moophisto can start a contest, and its tab says until when and for what.
- **"Biggest Moogenerates":** whoever gets cowpies from Moophisto, or pays some back, is on everybody's list within a minute.

### Affixes, bars and windows

- **Affixes have a library:** "Known" is what you've learned, "Unknown" is what's missing, with where it drops, what it costs and who has it.
- **"Move 30 talent points?"** is asked once for each build, and not again and again. When Ebonhold says no, you see why, and what to do.
- **A bar with your professions,** and with Disenchant, Prospecting and Milling. It's off at first: `/bull tradebar` shows it.
- **The tab for mounts** on the small bar opens your collections. A right-click gets on a mount that you like.
- **The two gryphons** at the game's action bar are gone. A tick in the settings brings them back.
- **Vendors:** with some setups no window came up at all. Now there's always one. "Sell by itself" has two small lists: from how many things on it sells, and how long it waits for your No.
- **Moomog** has Ebonhold's Tormented sets among the full sets.

### ElvUI, and when something breaks

- **Everything works next to ElvUI 6.09 now.** The bank opens in one window and not in two, all of our windows keep their letters, and Moo Chat can take the place of its chat. The new page ElvUI switches it on and off, has eight texts for its bars, like your Torment, your Soul Ashes and the dungeon lockout, and puts the Torment of other players onto its frames. ElvUI itself isn't in here, it belongs to its own makers. EbonForge installs it.
- **When something breaks, a small note says so,** never during a fight. A click on it, or "Ideas or bugs?", makes a text with everything that Moophisto needs to fix it: the error, your versions, and which other addons are on. Copy it into Discord. It has no chat, no names of players and nothing about your account in it.

### Moophisto's Tradesman Panel 1.5.9

- **"Sort" for all of your banks:** ore into a mining bag, herbs into a herb bag, in whichever bank that bag is. You see what it's going to do first.
- **The mailbox opens in a small window of its own** that you can minimize.
- **Trade goods go up for sale in the amounts that call board contracts ask for,** and the lasso only buys whole turn-ins, for all turn-ins of the day.
- **The auction house stays open while you fight and quest.** Fold the panel up, and a small bar goes on scanning and posting.
- **The tick box at the top of the page Sell takes everything now,** also what's kept because it could be worth something, after one question.
- **Moo's Piggy Bank** asks the first time how it should work. **Jewelcrafters** get a tip for a legendary ring, step by step.

---

**Before that:** [1.5.4](https://github.com/myAgentic/Moophistos-Addons/releases/tag/BullNecessities-v1.5.4-Beta) made the leaderboard hear of every big win, [1.5.3](https://github.com/myAgentic/Moophistos-Addons/releases/tag/BullNecessities-v1.5.3-Beta) brought better qualities for Echoes, [1.5.2](https://github.com/myAgentic/Moophistos-Addons/releases/tag/BullNecessities-v1.5.2-Beta) V affixes from player to player, and [1.5.0](https://github.com/myAgentic/Moophistos-Addons/releases/tag/BullNecessities-v1.5.0-Beta) the Dungeon Lockout Countdown with the Cowsino.

**Update:** close the game first, because there are new files. Put the five folders over the old ones, and start it again. Your builds and settings stay. [EbonForge](https://github.com/myAgentic/Moophistos-Addons#ebonforge) does it by itself.

**New here?** Download `BullNecessities.zip`, close WoW, unzip, put all five folders into `Interface\AddOns`, start the game, type `/bull`. What it can do is on the [front page](https://github.com/myAgentic/Moophistos-Addons#bull-necessities-by-moophisto).

**Thanks to Redox** for the guide, and to everybody who sent ideas and bugs.

This is a beta: it's being actively updated, and some info might be wrong. The names in the pictures are made up.
