# Moophisto's Addons

Free, open source addons for **Project Ebonhold** (World of Warcraft 3.3.5a).

> [!WARNING]
> These addons are being actively updated, and some info might be wrong. If a spot is off or something breaks, open an [issue](https://github.com/myAgentic/Moophistos-Addons/issues) or say so in the addon's post on the Ebonhold Discord.

| Addon | What it does | Version | Download |
|---|---|---|---|
| **[Frostveil Finder](#frostveil-finder)** | An arrow to Frostveil Presents and Gifts, with every find shared live between players | 1.2 | **[FrostveilFinder.zip](https://github.com/myAgentic/Moophistos-Addons/releases/latest/download/FrostveilFinder.zip)** |

**Install:** close WoW, unzip into `Interface\AddOns`, start the game. To update, do the same and overwrite. Your settings stay.

---

## Frostveil Finder

![Frostveil Finder: one player finds it, everyone's arrow knows](docs/frostveil-finder.png)

An arrow, map pins and a window for the Frostveil event (December 24 to January 2). It works on its own, EbonAPI is not needed.

### ❄️ What it does

- Points you to the nearest known Present or Gift you haven't opened, with zone, spot and distance
- Shows them as pins on the world map
- Pops up when someone finds a new one in your zone
- Remembers what you opened, since each one only opens once per account
- Starts with about 500 Present spots under the trees. The hidden Gifts fill in as people find them

### 📡 How it works

1. On login it joins the in-game chat channel **Frostveil** by itself.
2. When someone opens one that nobody has listed yet, it goes out in that channel as one short code: `FV1;Bloodmyst Isle;Gift;52.70;53.20;14` (zone, type, x, y, height).
3. Every copy of the addon adds it to its list. In chat it shows up as a line you can click to send the arrow there.
4. When someone logs in, the addons compare lists and send each other what's missing, until all lists are the same.

Friends without the addon can `/join Frostveil` and type something like `gift in bloodmyst isle 52.7 53.2`. That counts as a find, too.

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
| `/fv remove` | Take a wrong spot off your own list |
| `/fv export` | Copy or paste a list |
| `/fv say <text>` | Talk in the channel |
| `/fv share`, `chat`, `popup`, `sound`, `map`, `button` | Turn each of these on or off |

In the window and on the map, a click sends the arrow there. Right-click a spot if you opened it before you had the addon.

### Good to know

- It can't scan for hidden Gifts. The server doesn't tell addons where they are, so someone has to find each one first. The more people run it, the faster the map fills up.
- People in the channel can see your character name and where you found something. `/fv share` turns that off.
- The game allows 10 chat channels. If yours are all taken, finds go to your guild and group until you leave one.
- If you remove the addon, type `/leave Frostveil` once. The game remembers channels.

---

## License

[GNU GPL v2](LICENSE). Use it, change it, share it, and keep the license file in. The positions of the Presents under the trees come from [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk)'s public database, which has the same license.

Fan-made. Not affiliated with Project Ebonhold or Blizzard Entertainment.
