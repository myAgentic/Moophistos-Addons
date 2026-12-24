# Moophisto's Addons

Free, open source addons for **Project Ebonhold** (World of Warcraft 3.3.5a).

> [!WARNING]
> These addons are being actively updated, and some info might be wrong. If a spot is off or something breaks, open an [issue](https://github.com/myAgentic/Moophistos-Addons/issues) or say so in the addon's post on the Ebonhold Discord.

| Addon | What it does | Version | Download |
|---|---|---|---|
| **[Frostveil Finder](#frostveil-finder)** | An arrow and map icons to Frostveil Presents and Gifts, with every find shared live between players | 1.4 | **[FrostveilFinder-1.4.zip](https://github.com/myAgentic/Moophistos-Addons/releases/download/FrostveilFinder-v1.4/FrostveilFinder-1.4.zip)** |

**Install:** use the download link in the table, not the green Code button. That one gives you the whole project, which the game can't load. Close WoW, unzip, and put the folder `FrostveilFinder` into `Interface\AddOns`, so that you end up with `Interface\AddOns\FrostveilFinder\FrostveilFinder.toc`. Start the game. To update, do the same and overwrite. Your settings stay.

---

## Frostveil Finder

![Frostveil Finder: one player finds it, everyone's arrow knows](docs/frostveil-finder.png)

An arrow, map and minimap icons and a window for the Frostveil event (December 24 to January 2). It works on its own, EbonAPI is not needed.

> [!IMPORTANT]
> **If you have 1.3.1 or older, please update.** Those versions made the game stutter once many players had them, and put spots like 1.0, 1.0 on the map where nothing is. 1.4 fixes both and uses a new channel, so finds of older versions no longer reach it.

### ❄️ What it does

- Points you to the nearest known Present or Gift you haven't opened, with zone, spot and distance
- Shows them on the world map and the minimap: Gifts <img src="docs/gift.png" width="18" alt="red box with a bow"> in red, Presents <img src="docs/present.png" width="18" alt="green box"> in green
- Pops up when someone finds a new one in your zone, and lists all live finds in a chat tab of their own
- Marks what only one player has opened as possible, and confirms it by itself once a second one opens it too
- Lets you report spots where nothing is
- Remembers what you opened, since each one only opens once per account
- Starts with about 500 Present spots under the trees and 144 finds by players. The rest fills in as people find them
- Exports your finds as a short code, and imports the codes of others

### 🤝 Terms of use

You get what everyone finds, and everyone gets what you find. Every new find of yours goes to everyone who has the addon, with the name of your character and the place. There is no switch for that. If you don't want to share, please don't use this addon.

### 📡 How it works

1. On login it joins the in-game chat channel **Frostveil2** by itself and opens a chat tab called Frostveil. Live finds show there, and never in General. `/fv chat` closes the tab and opens it again. Finds arrive either way.
2. When someone opens one that nobody has listed yet, it goes out in that channel as one short code: `FV1;Bloodmyst Isle;Gift;52.70;53.20;14` (zone, type, x, y, height).
3. Every copy of the addon adds it to its list, and everyone in that zone gets a pop-up.
4. When you log in, your addon compares its list with that of one other player, in whispers that neither of you sees. Both get what's missing. Nobody else's game has to read along, so the channel stays quiet.

Only what the addon itself sends counts as a find. What people type in the channel is just talk.

### ✅ Possible, confirmed, wrong

- **Possible:** only one player has opened it so far. Its icon is paler, and the arrow says "Possible Gift". `/fv possible` hides these.
- **Confirmed:** a second player opened it. The addon notices by itself, you don't have to do anything.
- **Wrong:** nothing is there. Stand where it should be and type `/fv bad`. It's off your list at once, and off everyone's once a second player reports it. A confirmed one stays, because two players have opened it.
- **Someone keeps sending nonsense:** `/fv ignore Name` hides their finds, unless others have confirmed them.

### 💬 Codes

`/fv export` turns every find that didn't come with the download into one code, short enough for a Discord message. Post it as a reply in the [Frostveil Finder post](https://discord.com/channels/1429854156444794884/1585745987329065181) in #addons on the Ebonhold Discord.

To catch up on what others found, copy a code from there, type `/fv import`, paste it and press Import. You can paste several at once. What you import goes to everyone in the channel, too.

### ⌨️ Commands

| Command | What it does |
|---|---|
| `/fv` | Window with the nearest spots and latest finds |
| `/frostveil` | Arrow on or off |
| `/fv scan` | What's known in your zone, and arrow on |
| `/fv skip` | Go to the next one (or right-click the arrow) |
| `/fv reset` | Bring skipped spots back |
| `/fv undo` | Take back the last "already opened" |
| `/fv bad` | Nothing is here: report the spot around you |
| `/fv possible` | Hide or show what isn't confirmed yet |
| `/fv ignore <player>` | Hide a player's finds, the same again takes it back |
| `/fv list` | Nearest ones on this continent |
| `/fv zones` | Window with all known spots by zone, how many you opened, and a button that shows a spot on the map |
| `/fv status` | Players in the channel, known spots, what you opened |
| `/fv add`, `/fv add present` | Share the Gift or Present you're standing at |
| `/fv remove` | Take a spot off your own list |
| `/fv export` | Your finds as a code |
| `/fv import` | Add a code from someone else |
| `/fv say <text>` | Talk in the channel |
| `/fv chat` | Close or open the chat tab with the live finds |
| `/fv popup`, `sound`, `map`, `minimap`, `button` | Turn each of these on or off |

In the window, on the map and on the minimap, a click sends the arrow there. Right-click a spot if you opened it before you had the addon, Shift+right-click it if nothing is there.

### Good to know

- It can't scan for hidden Gifts. The server doesn't tell addons where they are, so someone has to find each one first, and the icons show what is on your list. The more people run it, the faster the map fills up.
- The game allows 10 chat channels. If yours are all taken, finds go to your guild and group until you leave one.
- If you remove the addon, type `/leave Frostveil2` once. The game remembers channels.

### Thanks to

Hendrik (votes on finds, and reporting only where you stand), Egerborn (the system message and the achievement that show an opening), JustATextBox (possible and confirmed finds, and tracking down the spots at 1.0, 1.0), Farnese (the stutter, and what to do about it), and everyone who sends finds.

---

## License

[GNU GPL v2](LICENSE). Use it, change it, share it, and keep the license file in. The positions of the Presents under the trees come from [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk)'s public database, which has the same license.

Fan-made. Not affiliated with Project Ebonhold or Blizzard Entertainment.
