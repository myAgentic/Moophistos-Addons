### Which file do I need?

| File | What it is |
|---|---|
| **`BullNecessities.zip`** | **The suite, 1.5.8 Beta.** The all-in-one addon. The four addons below are in it already, so most people only need this one |
| `BullNecessities-1.5.8-Beta.zip` | The same file, with the version in its name |
| `DungeonLockoutCountdown.zip` | Only Dungeon Lockout Countdown 1.0.5 Beta: the timer for your ten dungeons an hour, your raid lockouts, and the Cowsino as a time killer |
| `MoophistosTradesmanPanel.zip` | Only Moophisto's Tradesman Panel 1.5.11: auction house, tomes, mail, banks, DP market |
| `FrostveilFinder.zip` | Only Frostveil Finder 2.3.6: Gifts, Presents and world bosses of the Frostveil event |
| `MooRanks.zip` | Only MooRanks 1.2.9: ranks for guild leaders and officers |

"Source code" isn't for the game. The launcher that installs and updates all of them has a page of its own: **[EbonForge 1.4.1 for Windows and Linux](https://github.com/myAgentic/Moophistos-Addons/releases/tag/EbonForge-v1.4.1)**.

---

## New in 1.5.8: Moo School for everybody who's new, a search for everything, and one way to crash is gone

### Moo School

![Moo School: the first question, how well you know Ebonhold, and two of the small cards that explain what you run into](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-school.png)

- **New to Ebonhold?** The very first time Moophisto asks three short questions: how well you know Ebonhold, what you like to do, and how you want to learn it.
- **"Bit by bit"** begins with only a few modules. When you run into something new, like your first Echo, a Spirit Healer or a tome, a small card explains it in a few sentences and brings the module for it. Never during a fight.
- **"Everything right away"** gives you all modules and the whole guide to read: 42 short lessons, from the first Echo to the Endless steps, and many of them have a button that takes you to the right place. `/bull school` opens it at any time.
- **You know your way around?** Then nothing changes for you.

### Find anything

![Find anything: the question "how do I get orbs?" with the answer from the guide, and everything else that has to do with orbs](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-find.png)

- **The magnifying glass** at the top of every window and at the front of the small bar. Type a word or a whole question, and it finds modules, settings, commands, mounts, Echoes, affixes, builds and the answer from the guide, with a button that leads there. `/bull find` does the same.
- **"Copy for an AI"** makes a text about your character, without any names, with your question in it. The game can't talk to an AI, so you paste it into one outside of the game.
- **Your mounts and companions** are right next to the magnifying glass now.

### More ashes for good: Moo's Medals

![Moo's Medals: every achievement that makes your Soul Ashes worth more, how far you are, and the small list for the screen](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/bull-medals.png)

- **Every achievement that makes your Soul Ashes worth more,** for good and for all of your characters: how much each one brings, how far you are, and what's still missing. The closest ones are on top.
- **A small list can stay on your screen,** and a small note says when you've got one. `/bull medals` opens the page.
- **The Soul Shards on the small bar** say how much Soul Essence they make at your next prestige.

### Echoes

- **Swapping goes many times faster.** It forgets as many Echoes at once as your build has room for, and takes each new choice the moment it's there. In the tests 46 orbs took about eight seconds. How fast it is for you depends on the server and your connection. It asks before the first orb, as always, and Stop on the pointer or `/bull stop` ends it.
- **It works in a fight, too.** If the server doesn't take orbs in a fight, it goes on right after.
- **"Farm alt",** a build for each of the ten classes, for a hero that farms many small creatures quickly. Lifeburn comes first and is locked by itself, and none of its Echoes needs a tome. `/bull farmalt` opens it.

### Dungeons, portals and the call board

- **"Reset all instances"** waits until everybody in your party or raid is out, and does it right then.
- **The call board** has tabs of their own for dungeons, raids and Torment contracts.
- **Moo's Portals:** pick "The zone I'm in", or a zone by its name, and Moophisto only leads you to the portals there.
- **Moo's Meter** counts what your group does without you, too. It missed whole fights when the game's combat log had stopped by itself, or when the others were too far away.

### Questions

- **Every "Are you sure?" has a tick "Never ask this again".** The settings have a button that brings all questions back.

### Moophisto's Tradesman Panel 1.5.11

- **"Buy all quest items":** one click buys everything that your profession contracts ask for, up to the highest price that you've set. Only the finished things, never what one would have to craft first.
- **Moo Delete:** a list of things that you never want, like Dream Shards and Infinite Dust. They get deleted as soon as they're in your bags. It only touches what you've put on that list.
- **Expired auctions** go from the mail to a vendor with one button, or by themselves, and there's a **log of everything that you've sold.**
- **Raw materials stay** when you sell everything at once, until you tick them. Better gear that you sell by hand doesn't ask any more.
- **With a bank open,** a right-click on a tome that you don't know yet learns it. It went into the bank before.
- What it said about the GMs was wrong. They step in when somebody takes your gold or your things and doesn't do his part. Simply backing out of a deal isn't punished.

### One way to crash is gone (Error #132)

- Ebonhold's own chat looks for web addresses in every line, also in the hidden channel in which these addons talk to each other. The long codes in there kept it busy for a long time, and for some players the game crashed right in the middle of it. Now it never gets to see them, and neither the long codes of other addons where no chat window shows them. The game should stutter less, too.
- **Every addon keeps the final scores** of a contest in the Cowsino that it has heard of, for six weeks. When Moophisto comes back after a contest, his addon asks the others.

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

**Thanks to everybody** who sent ideas and bugs. A lot of this version came from you: Moo School, the zone choice for portals, faster orbs, the tome that went into the bank.

This is a beta: it's being actively updated, and some info might be wrong. The names in the pictures are made up.
