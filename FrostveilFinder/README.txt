FROSTVEIL FINDER 1.2, one of Moophisto's Addons
For Project Ebonhold (WoW 3.3.5a), Frostveil event, December 24 to January 2

Leads you to Frostveil Presents and Gifts with an arrow, map pins and a window, remembers what you opened
(each one opens once per account), and shares every new find live with everyone who has the addon.
It works on its own, EbonAPI is not needed.

NOTE: this addon is being actively updated, and some of its information might be wrong. If a spot is wrong or
something breaks, please say so in its post in the #addons forum of the Ebonhold Discord, or on GitHub.
Newest version: https://github.com/myAgentic/Moophistos-Addons


INSTALL
1. Close WoW.
2. Unzip, so you end up with Interface\AddOns\FrostveilFinder\FrostveilFinder.toc
   If you have an older version, overwrite it. Your spots and settings stay.
3. Start the game. The first time, the window opens by itself.

If you used the tracker inside EbonAPI: leave EbonAPI on for your first login with this addon. It copies the
spots you saved there, counts them as opened, and sends them to everyone in the channel. The old tracker is
switched off, and /fv and /frostveil belong to this addon.


THE CHANNEL
About 10 seconds after login the addon joins the chat channel Frostveil, once the game has restored yours.
- When you open one that nobody has listed, it goes into the channel and onto everyone's list right away.
  In chat it reads like this, and you can click it:  found a Gift: [Elwynn Forest 29.8, 86.0]
- When someone logs in, the addons compare lists and send each other what is missing, until all lists are the
  same. You don't see any of that in chat.
- You can talk there:  /fv say anyone in Tanaris?
- Friends without the addon can /join Frostveil and type:  gift in bloodmyst isle 52.7 53.2
  That counts as a find, too.
Everyone in the channel can see your character name and where you found something. /fv share turns it off.


THE SHARE CODE
Always the same: tag;zone;Gift or Present;x;y;height (the height may be empty)
  FV1;Bloodmyst Isle;Gift;52.70;53.20;14
Live finds, the comparing of lists, and copy and paste all use it. "Paste or copy" in the window shows your
whole list, for Discord for example. It also reads lines like these:
  /way Bloodmyst Isle 52.7 53.2 Frostveil Gift
  Elwynn 29.8 86 present


THE WINDOW
/fv or the minimap button opens it: what is known in your zone, the nearest spots, the latest finds by anyone.
Click a spot for the arrow. Right-click it if you opened it before you had the addon. Same for map pins.
Right-click the minimap button for all settings.


COMMANDS (work after /fv and /frostveil)
/fv              window
/frostveil       arrow on or off
/fv scan         what is known in your zone, and turn the arrow on
/fv skip         next one please (or right-click the arrow)
/fv reset        bring skipped spots back
/fv undo         take back the last "already opened"
/fv list         the nearest ones on this continent
/fv status       players in the channel, spots known, what you opened
/fv add          share the Gift you are standing at ("/fv add present" for a Present)
/fv remove       take the nearest spot off your own list
/fv export       copy or paste a list
/fv say <text>   talk in the channel
On or off:       /fv arrow, share, chat, popup, sound, map, button


WHERE THE SPOTS COME FROM
Only exact spots are listed. Version 1.1 also had guesses (towns, places named on Discord, quest NPCs). They
are gone.
- Presents under the big trees: the standard Winter Veil gift positions, 506 of them. Ebonhold says it has
  485, so a few won't exist. If nothing opens for 12 seconds the arrow moves on.
- Everything that you and others open while running the addon, starting with a Gift on Bloodmyst Isle.


LIMITS
- An addon can't see objects around you, so there is no radar. Someone has to find each one first.
- An addon can't reach the internet. Lists are exchanged in the game, while players are online together.
- If the server keeps Alliance and Horde chat apart, each side has its own Frostveil channel.
- The game allows 10 chat channels, and hidden ones of other addons count. If all are taken, the addon says so,
  uses your guild and group instead, and joins by itself once you leave one (/chatlist, then /leave 7).
- If you remove the addon, type /leave Frostveil once. The game remembers channels.


LICENSE
Free software under the GNU General Public License, version 2 (LICENSE.txt). The tree and NPC positions come
from AzerothCore's public database (GPL-2.0), https://github.com/azerothcore/azerothcore-wotlk
