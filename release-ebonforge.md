### Which file do I need?

| Your computer | File |
|---|---|
| **Windows 10 or 11** | **`EbonForge-2.0-Windows.zip`** |
| **Linux with Flatpak,** like Fedora, Linux Mint or the Steam Deck | **`EbonForge-2.0-Linux.flatpak`** |
| **Linux without Flatpak** | **`EbonForge-2.0-Linux.tar.gz`** |

You only need one of them. "Source code" isn't a program.

**New in 2.0: silent bosses**

- **STFU, Silence The File Update:** a checkbox in the Settings that shuts up the bosses of raids and of the Violet Hold, 1,377 spoken lines. Inspired by a special someone, you know who you are 😉
- **It's off until you tick it,** remembers what you chose, and counts from the game's next start. What they say still shows in the chat, and grunts and spells keep their sounds. It changes none of the game's own files, and another click takes the silent ones out again.

Nobody has tried it in the real game yet. If a boss still talks, tell me which one.

**And errors get to me by themselves, if you want that**

- **It can send the errors of Moophisto's addons,** so that they get fixed. It asks first, and **it sends nothing before you've said OK.** You can say no, too.
- **What goes out:** the addon and its version, the place in the code and the way there, numbers, the pages that were open, the zone, how often it came, and the day but not the time. If other addons were on the way there, the names of their files are in it.
- **Never:** names of players, chat, your account or other files.
- **You can change your mind:** the Settings show what's sent, and have a switch and a button that deletes what you've shared. It's kept at Supabase.

It works with Bull Necessities by Moophisto 2.0 Beta, Tradesman Panel 2.0, MooRanks 1.3, Dungeon Lockout Countdown 1.1 Beta and newer. This part is new and has hardly been tried outside of tests, so tell me if something is off.

**Windows:** unzip it and start `EbonForge.exe`. It takes over from an older one, with your settings and addons. Windows will say that it doesn't know this program, because it has no paid signature. Choose "More info", then "Run anyway".

**Linux with Flatpak:** open the file with your app store, or type this in the folder that it's in. The first time it also gets the GNOME runtime from Flathub, which is a few hundred megabytes.

```
flatpak install --user ./EbonForge-2.0-Linux.flatpak
```

**Linux without Flatpak:** unpack it anywhere and start `EbonForge`. It finds the game in Lutris, Steam, Bottles, Heroic and Wine, also when those are Flatpaks. If it doesn't, pick the folder with `Wow.exe` in it.

Addons are made by other players. EbonForge checks every download, but no check finds everything, so only install what you trust. It's being actively updated, and some info might be wrong.
