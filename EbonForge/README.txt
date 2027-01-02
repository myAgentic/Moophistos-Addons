EbonForge 2.0

Installs addons for Project Ebonhold, keeps them up to date and starts the game.
It is being actively updated, and some info might be wrong.

GETTING STARTED ON WINDOWS

1. Unzip EbonForge-2.0-Windows.zip and put EbonForge.exe wherever you like, for
   example on your desktop.
2. Start it. Windows will say that it doesn't know this program, because it has no
   paid signature. Choose "More info", then "Run anyway".
3. Read the warning about addons and accept it.
4. Pick your game folder, the one with Wow.exe in it. EbonForge usually finds it.

You need Windows 10 or 11 (64-bit). The window uses Microsoft Edge, which comes with
Windows, or Chrome, Brave or Vivaldi.

GETTING STARTED ON LINUX

It runs natively, without Wine. There are two ways, take one of them:

- The Flatpak, EbonForge-2.0-Linux.flatpak. Open it with your app store (Discover or
  GNOME Software), or type this in the folder that it's in:
      flatpak install --user ./EbonForge-2.0-Linux.flatpak
  The first time it also gets the GNOME runtime from Flathub, which is a few hundred
  megabytes. After that EbonForge is in your app menu.
- Without Flatpak, EbonForge-2.0-Linux.tar.gz. Unpack it anywhere and start EbonForge
  in it. Settings can put it into your app menu. The window uses Chrome, Chromium,
  Brave, Edge or Vivaldi, or WebKit (gjs with WebKitGTK), or else a tab in your browser.

It finds the game in Lutris, Steam, Bottles, Heroic and Wine, also when those are
Flatpaks. If it doesn't, pick the folder with Wow.exe in it. Play starts the game the
same way as you do. For anything else, Settings has a line for a command of your own.

Good to know on Linux:
- The Flatpak may read and write your home folder, because the game can be anywhere, and
  it may start programs outside of its box, because that's how Play works. So its box
  doesn't protect you from a bad addon any better than Windows does.
- It isn't on Flathub. When there's a newer EbonForge, the window says so, and you
  install the new file the same way. Your addons update themselves as always.
- If the service of ClamAV runs, it looks at every download. Without it there's only
  EbonForge's own check, and the Settings say so.
- You need a 64-bit PC (x86-64).

ADDONS CAN DO HARM

Addons are made by other players. A download can contain malicious software, and an
addon can also do harm inside the game, for example mail your gold to somebody.

EbonForge checks every download before it reaches your game:
- Programs and scripts are thrown out, also when they're dressed up as a picture.
- The antivirus on your computer looks at every file. If it says no, nothing is
  installed.
- The code is searched for known tricks: mail or gold to a fixed player, hidden code,
  code from other players, another login server.
If it finds something, you get a question, and an update like that never installs by
itself.

This is a basic check, and it can't find everything. Only install what you trust. You
do that at your own risk.

WHAT IT DOES

- Get addons: a list of addons for the Fresh server that have a GitHub page. They were
  made or updated for it, or they don't use anything that has changed. One click
  installs them from the author's own page.
- Only on Discord: more of them have no GitHub page, only a zip in their post. Open the
  post with one click, download the zip and drop it on the window. It goes through the
  same checks as all the others. EbonForge can't update these by itself, because
  Discord doesn't let programs look them up.
- Downloads, comments and reactions of each addon, and sorting by them. The downloads
  come fresh from GitHub every day. Somebody counts the comments and reactions by hand,
  so they're from the day that the page names.
- Players online and offline, for Moophisto's addons. They count their players inside
  the game, without names, and save the numbers. EbonForge reads them there, so they're
  from the last time you played. Other addons don't count their players.
- Suites and standalones: Bull Necessities by Moophisto is a suite. Dungeon Lockout
  Countdown, Moophisto's Tradesman Panel and MooRanks are its modules, and each of them
  also exists as a standalone. Install the suite, and the standalones that you have go by themselves:
  the modules take their place, with your settings. Remove the suite, and you can keep any
  module as a standalone.
- Not in the list? Paste the link of its GitHub page.
- My addons: updates install themselves at the start, every hour while the window is
  open, and when you press Play. You can switch that off for all addons or for a single
  one.
- While you play, updates go in, too, when a /reload in the game is enough for them. Then
  EbonForge says so, and you type /reload in the game. An update that brings new files
  waits until you close the game, because the game only sees those when it starts.
  EbonForge never types or clicks anything in the game.
- It finds known addons that you already have and can keep them updated, too.
- Remove: takes any addon out of your game, also the ones that you installed yourself.
  You can keep or remove single parts of a bigger addon. "Put it back" undoes it.
- Compatibility: EbonForge reads the files of all addons in your game and tells you
  what doesn't go together: two versions of the same addon, addons that use the same
  settings or commands or change the same part of the game, something that's missing,
  an addon for another version of the game, or a folder that was unpacked the wrong
  way (it can repair that). New addons get compared before they are installed.
- Thumbs up, thumbs down and a bug form: EbonForge writes a message that tags whoever
  made the addon's post, copies it and opens the post. You paste it there and send it.
  EbonForge itself never writes on Discord.
- Before anything is replaced or removed, a copy is saved. "Go back to the older
  version" brings it back.
- STFU, short for Silence The File Update: a tick in the Settings that silences the
  bosses of raids and of the Violet Hold. What they say still stands in the chat, and the
  sounds of their spells and blows stay. EbonForge puts silent sound files next to the
  game's own ones, which stay as they are, and remembers your choice. If Ebonhold's
  launcher removes them, EbonForge puts them back before Play starts the game, and while
  its window is open. Without the tick it takes them out again. It's off at first.
- Play starts Ebonhold's own launcher, or Wow.exe if that isn't installed. On Linux it
  goes through Lutris, Steam, Bottles, Heroic or Wine. You can choose under Settings.

GOOD TO KNOW

- The compatibility check only reads files. It can't see everything, and two addons
  that share a name don't always get in each other's way.
- EbonForge only writes to Interface\AddOns, and to Data\Sound and its twin in the folder
  of your language (like Data\enUS\Sound) if you switch on STFU. Your settings in the game (WTF) are never
  changed. It only reads what Moophisto's addons have saved there: the player numbers,
  their errors, and the fights that Moo's Meter has written down.
- It adds those fights to a file in its own folder, and to a table for a spreadsheet
  (Settings, Fight logs). They stay on your computer, unless you share them.
  You can switch it off there. "Make a file to send" makes one with the day but no time
  and no names of players, if you'd rather send it to Moophisto yourself, on Discord
  (ibryguy).
- As soon as there are fights, EbonForge says what it would share and asks. Before you've
  said OK nothing is sent. After that your fight logs go to Moophisto's service at
  Supabase, without your name, so that better builds can be worked out from them. The
  Settings have the switch, and a button that deletes what you have shared.
- When something breaks in one of Moophisto's addons, EbonForge can send the error to the
  same service, so that it gets fixed. It asks first, and "Errors in Moophisto's addons"
  in the Settings has the switch and shows what's sent: the addon and its version, the
  place in the code, numbers, the zone and the day. No names, no chat, no account.
- It only connects to GitHub, and to that service if you share your fights or errors. A download
  that breaks off goes on where it stopped.
- A newer EbonForge takes over from an older one that's still open. It also finds older
  copies on this computer and asks if it may remove them. Your addons, settings and saved
  copies stay, and a shortcut to the old one starts the new one after that. If you'd
  rather keep them, they're listed in the Settings, and you can remove them there later.
- To get rid of EbonForge, choose Uninstall at the end of the Settings. It deletes the
  program, its settings, the saved copies and the fight logs (%LOCALAPPDATA%\EbonForge,
  on Linux ~/.local/share/EbonForge). Your game stays, and so do your addons, unless you say
  otherwise. On Windows a program can't delete itself while it runs, so a copy does that.
  The copy stays in the temp folder (EbonForge-uninstall-...), and you can delete it.
- A shortcut to "EbonForge.exe -play" updates your addons and starts the game without
  opening the window. "EbonForge.exe -update" only updates. On Linux it's the same
  without ".exe", or "flatpak run io.github.myagentic.EbonForge -play".

Problems and ideas: https://github.com/myAgentic/Moophistos-Addons/issues

By Moophisto. License: GNU GPL v2 (LICENSE.txt). The licenses of the fonts and of the Go
library that EbonForge uses are in the folder "licenses".
Fan-made. Not connected to Project Ebonhold, Blizzard Entertainment or CurseForge. The
addons belong to their authors.
