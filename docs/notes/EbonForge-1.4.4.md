### Which file do I need?

| Your computer | File |
|---|---|
| **Windows 10 or 11** | **`EbonForge-1.4.4-Windows.zip`** |
| **Linux with Flatpak,** like Fedora, Linux Mint or the Steam Deck | **`EbonForge-1.4.4-Linux.flatpak`** |
| **Linux without Flatpak** | **`EbonForge-1.4.4-Linux.tar.gz`** |

You only need one of them. "Source code" isn't a program.

**New in 1.4.4: the old one goes**

![EbonForge asks if it may remove an older copy of itself](https://raw.githubusercontent.com/myAgentic/Moophistos-Addons/main/docs/ebonforge-older.png)

- **It finds older copies of itself** on your computer and asks once if it may remove them. An old one that's still open gets closed first.
- **Your addons, your settings and the saved copies stay.** A shortcut that led to the old one starts the new one after that.
- **"Keep it" is fine, too.** Then it doesn't ask about that one again. The Settings have a list of them, in case you change your mind.
- With the Flatpak there's nothing to do: a new one always takes the place of the old one.

**New in 1.4.3: downloads that don't give up**

- **One dropped connection doesn't stop everything any more.** Until now, every install after it could fail with "GitHub didn't answer in time", until EbonForge was started again. Now it notices that a connection has died, opens a new one and asks again by itself.
- **A download that breaks off goes on where it stopped,** several times if it has to. That helps most with the big ones.

Thanks to CrossParasite, who found out exactly why it happened.

**New in 1.4.2: updates while you play**

- **An addon can update while the game is open.** EbonForge puts the new version in and says so. Type `/reload` in the game, and a few seconds later you have it.
- **Some updates have to wait.** The game only sees new files when it starts. So an update that brings some is downloaded and checked right away, and goes in by itself as soon as you close the game. My addons says for each one which kind it is, and why.
- EbonForge never types or clicks anything in the game. The `/reload` is up to you.

**New in 1.4.1:** "Open the AddOns folder" is right at the top of My addons, and Dungeon Lockout Countdown shows how many players have it on right now.

**Windows:** unzip it and start `EbonForge.exe`. It takes over from an older one, with your settings and addons. Windows will say that it doesn't know this program, because it has no paid signature. Choose "More info", then "Run anyway".

**Linux with Flatpak:** open the file with your app store, or type this in the folder that it's in. The first time it also gets the GNOME runtime from Flathub, which is a few hundred megabytes.

```
flatpak install --user ./EbonForge-1.4.4-Linux.flatpak
```

**Linux without Flatpak:** unpack it anywhere and start `EbonForge`. It finds the game in Lutris, Steam, Bottles, Heroic and Wine, also when those are Flatpaks. If it doesn't, pick the folder with `Wow.exe` in it.

Addons are made by other players. EbonForge checks every download, but no check finds everything, so only install what you trust. It's being actively updated, and some info might be wrong.
