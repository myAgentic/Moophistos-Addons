# Moophisto's Addons

Free, open source addons for **Project Ebonhold** (World of Warcraft 3.3.5a).

> [!WARNING]
> These addons are being actively updated, and some info might be wrong. If a spot is off or something breaks, open an [issue](https://github.com/myAgentic/Moophistos-Addons/issues) or say so in the addon's post on the Ebonhold Discord.

| Addon | What it does | Version | Download |
|---|---|---|---|
| **[Frostveil Finder](#frostveil-finder)** | An arrow and map icons to Frostveil Presents and Gifts, with every find shared live between players | 1.3.1 | **[FrostveilFinder.zip](https://github.com/myAgentic/Moophistos-Addons/releases/latest/download/FrostveilFinder.zip)** |

**Install:** close WoW, unzip into `Interface\AddOns`, start the game. To update, do the same and overwrite. Your settings stay.

---

## Frostveil Finder

![Frostveil Finder: one player finds it, everyone's arrow knows](docs/frostveil-finder.png)

An arrow, map and minimap icons and a window for the Frostveil event (December 24 to January 2). It works on its own, EbonAPI is not needed.

### ❄️ What it does

- Points you to the nearest known Present or Gift you haven't opened, with zone, spot and distance
- Shows them on the world map and the minimap: Gifts <img src="docs/gift.png" width="18" alt="red box with a bow"> in red, Presents <img src="docs/present.png" width="18" alt="green box"> in green
- Pops up when someone finds a new one in your zone
- Remembers what you opened, since each one only opens once per account
- Starts with about 500 Present spots under the trees. The hidden Gifts fill in as people find them
- Confirms a spot when someone opens it, and hides it when three players report that nothing is there
- Exports your finds as a short code, and imports the codes of others

### 📡 How it works

1. On login it joins the in-game chat channel **Frostveil** by itself. The channel is hidden from your chat, `/fv chat` shows it. Leave it in your chat tab: the game only delivers a channel that belongs to one. If it's gone, the addon puts it back, hidden.
2. When someone opens one that nobody has listed yet, it goes out in that channel as one short code: `FV1;Bloodmyst Isle;Gift;52.70;53.20;14` (zone, type, x, y, height).
3. Every copy of the addon adds it to its list, and everyone in that zone gets a pop-up.
4. When someone logs in, the addons compare lists and send each other what's missing, until all lists are the same.

Friends without the addon can `/join Frostveil` and type something like `gift in bloodmyst isle 52.7 53.2`. That counts as a find, too.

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
| `/fv list` | Nearest ones on this continent |
| `/fv status` | Players in the channel, known spots, what you opened |
| `/fv add`, `/fv add present` | Share the Gift or Present you're standing at |
| `/fv missing` | Report that there is nothing at the spot you're standing at |
| `/fv remove` | Take a wrong spot off your own list |
| `/fv export` | Your finds as a code |
| `/fv import` | Add a code from someone else |
| `/fv say <text>` | Talk in the channel |
| `/fv chat` | Show or hide the channel in your chat |
| `/fv share`, `popup`, `sound`, `map`, `minimap`, `button` | Turn each of these on or off |

In the window, on the map and on the minimap, a click sends the arrow there. Right-click a spot if you opened it before you had the addon.

### Good to know

- It can't scan for hidden Gifts. The server doesn't tell addons where they are, so someone has to find each one first, and the icons show what is on your list. The more people run it, the faster the map fills up.
- People in the channel can see your character name and where you found something. `/fv share` turns that off.
- The game allows 10 chat channels. If yours are all taken, finds go to your guild and group until you leave one.
- If you remove the addon, type `/leave Frostveil` once. The game remembers channels.

---

## License

[GNU GPL v2](LICENSE). Use it, change it, share it, and keep the license file in. The positions of the Presents under the trees come from [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk)'s public database, which has the same license.

Fan-made. Not affiliated with Project Ebonhold or Blizzard Entertainment.
