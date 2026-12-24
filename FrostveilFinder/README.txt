FROSTVEIL FINDER 1.4, one of Moophisto's Addons
For Project Ebonhold (WoW 3.3.5a), Frostveil event, December 24 to January 2

Leads you to Frostveil Presents and Gifts with an arrow, icons on the map and the minimap (Gifts are red,
Presents are green) and a window, remembers what you opened (each one opens once per account), and shares every
new find live with everyone who has the addon. It works on its own, EbonAPI is not needed.

TERMS OF USE
You get what everyone finds, and everyone gets what you find. Every new find of yours goes to everyone who has the
addon, with the name of your character and the place. There is no switch for that. If you don't want to share, please
don't use this addon.

NEW IN 1.4
- Openings are noticed more reliably: by the game's own message and by the achievement for 100 Gifts.
- A chat tab of its own, Frostveil, shows every live find and what people say there. Nothing of it shows in General.
- No more stutter. The channel now only carries new finds. What you missed comes straight from one other player,
  without everybody else's game having to read it. For that, the addon moved to a new channel, Frostveil2, and leaves
  the old one by itself. Finds of players who still have 1.3.1 or older don't get there, so tell your friends to update.
- The spots at 1.0, 1.0 are gone. They were a mistake in the addon, and it takes them off your list.
- Finds are possible or confirmed, and you can report wrong ones.
- The minimap icons show with Ebonhold's own interface, too.
- Sharing is always on now. If you had turned it off in an older version, it is back on.
- 144 finds by players are in the download, so a new list doesn't start empty.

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
About 10 seconds after login the addon joins the chat channel Frostveil2, once the game has restored yours.
Live finds show in a chat tab of their own, Frostveil, and never in General. Click one for the arrow. /fv chat closes
the tab and opens it again. If you had made a tab with that name yourself, or one with the old channel, the addon uses
that. Without a tab, finds still arrive.
- When you open one that nobody has listed, it goes into the channel and onto everyone's list right away. If you
  are in that zone, a pop-up tells you.
- When you log in, your addon compares its list with that of another player, in whispers that neither of you sees.
  Both get what is missing.
- What you open that others had found already, and what you report, goes out in one short line every two minutes at most.
- You can talk there:  /fv say anyone in Tanaris?
- Only what the addon itself sends counts as a find, not what people type.
Everyone in the channel can see your character name and where you found something. If you leave the channel, the addon
goes back in after 5 minutes.


POSSIBLE, CONFIRMED, WRONG
- A find that only one player has opened so far is a possible one: its icon is paler, and the arrow and the window say
  "Possible Gift". Once a second player opens it, it is confirmed for everyone. You don't have to do anything for
  that, the addon notices.
- /fv possible (or the button in the window) hides the possible ones. Then you only see what is confirmed.
- Nothing there? Stand where it should be, then type /fv bad, press "Nothing here, report it" in the window, or
  Shift+right-click its icon. It's off your list at once, and off everyone's once a second player reports it. From
  far away it only goes off your own list. A confirmed one stays, because two players have opened it. If you added one
  by mistake yourself, your report is enough.
- Somebody sends nonsense all the time?  /fv ignore TheirName  hides their finds unless others have confirmed them. The
  same command takes it back. The text of an icon says who found it.


EXPORT AND IMPORT
/fv export gives you one code with every find that didn't come with the addon, yours and those of others. Press
Ctrl+C and paste it as a reply in the Frostveil Finder post in #addons on the Ebonhold Discord.
/fv import takes such a code. That catches you up on everything found since your download, also from players you
were never online with. What you import goes to everyone in the channel, too.
- About 220 finds fit into one code. If you have more, the window gives you several parts.
- A code that got cut off while copying is noticed.
- You can paste several codes at once, and even the talk around them.
- Import also reads single finds:
    FV1;Bloodmyst Isle;Gift;52.70;53.20;14        tag;zone;Gift or Present;x;y;height, what the channel uses
    /way Bloodmyst Isle 52.7 53.2 Frostveil Gift
    Elwynn 29.8 86 present


THE WINDOW
/fv or the minimap button opens it: what is known in your zone, the nearest spots, the latest finds by anyone.
Click a spot for the arrow. Right-click it if you opened it before you had the addon, Shift+right-click it if nothing is
there. The icons on the map and the minimap work the same way.
Right-click the minimap button for all settings.

"All zones" (or /fv zones) opens a second window with every known spot by continent and zone, and how many of them you
opened. Click a continent to see its zones, and a zone to see its spots. "Show on map" opens the world map in that zone
and marks the spot. Finds that come in while it is open show up the next time you open it.


COMMANDS (work after /fv and /frostveil)
/fv              window
/frostveil       arrow on or off
/fv scan         what is known in your zone, and turn the arrow on
/fv skip         next one please (or right-click the arrow)
/fv reset        bring skipped spots back
/fv undo         take back the last "already opened"
/fv bad          nothing is here: report the spot around you, or the one the arrow points at
/fv possible     hide or show what isn't confirmed yet
/fv list         the nearest ones on this continent
/fv zones        all known spots by zone, and what you opened of them
/fv status       players in the channel, spots known, what you opened
/fv add          share the Gift you are standing at ("/fv add present" for a Present)
/fv remove       take the nearest spot off your own list
/fv export       your finds as a code, to post on Discord
/fv import       add a code that somebody posted
/fv ignore <player>  hide the finds of a player, the same command again takes it back
/fv say <text>   talk in the channel
On or off:       /fv arrow, popup, sound, map (map pins), minimap (its icons), button, and chat (the chat tab)


WHERE THE SPOTS COME FROM
Only exact spots are listed, no guesses.
- Presents under the big trees: the standard Winter Veil gift positions, 506 of them. Ebonhold says it has
  485, so a few won't exist. If nothing opens for 12 seconds the arrow moves on.
- 144 finds by players from the first afternoon.
- Everything that you and others open while running the addon.


LIMITS
- An addon can't see objects around you, so there is no radar. The icons on the minimap show what is on your
  list. Someone has to find each one first.
- An addon can't reach the internet. Lists are exchanged in the game, while players are online together.
- If the server keeps Alliance and Horde chat apart, each side has its own Frostveil2 channel.
- The game allows 10 chat channels, and hidden ones of other addons count. If all are taken, the addon says so,
  uses your guild and group instead, and joins by itself once you leave one (/chatlist, then /leave 7).
- If you remove the addon, type /leave Frostveil2 once. The game remembers channels.


THANKS TO
- Hendrik for his version of votes on finds, and the rule that you can only report a spot where you stand.
- Egerborn for the system message and the achievement that show an opening.
- JustATextBox for the idea of possible and confirmed finds, and for finding the bug behind the spots at 1.0, 1.0.
- Farnese for reporting the stutter, and what to do about it.
- Everyone who sends finds.


LICENSE
Free software under the GNU General Public License, version 2 (LICENSE.txt). The tree positions come from
AzerothCore's public database (GPL-2.0), https://github.com/azerothcore/azerothcore-wotlk
