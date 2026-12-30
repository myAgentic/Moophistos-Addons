### Which file do I need?

| Your computer | File |
|---|---|
| **Windows 10 or 11** | **`EbonForge-1.4.1-Windows.zip`** |
| **Linux with Flatpak,** like Fedora, Linux Mint or the Steam Deck | **`EbonForge-1.4.1-Linux.flatpak`** |
| **Linux without Flatpak** | **`EbonForge-1.4.1-Linux.tar.gz`** |

You only need one of them. "Source code" isn't a program.

**New in 1.4.1**

- **"Open the AddOns folder"** is right at the top of My addons. It was only in the settings before.
- **Dungeon Lockout Countdown** shows how many players have it on right now, like Moophisto's other addons.

**New in 1.4.0: natively on Linux, without Wine.** It does the same as on Windows: installs Ebonhold addons with one click, keeps them up to date, checks every download, and starts the game. It finds the game in Lutris, Steam, Bottles, Heroic and Wine, also when those are Flatpaks. If it doesn't, pick the folder with `Wow.exe` in it.

**Windows:** unzip it and start `EbonForge.exe`. It takes over from an older one, with your settings and addons. Windows will say that it doesn't know this program, because it has no paid signature. Choose "More info", then "Run anyway".

**Linux with Flatpak:** open the file with your app store, or type this in the folder that it's in. The first time it also gets the GNOME runtime from Flathub, which is a few hundred megabytes.

```
flatpak install --user ./EbonForge-1.4.1-Linux.flatpak
```

**Linux without Flatpak:** unpack it anywhere and start `EbonForge`.

Addons are made by other players. EbonForge checks every download, but no check finds everything, so only install what you trust. It's being actively updated, and some info might be wrong.
