FROSTVEIL FINDER 1.3.1, one of Moophisto's Addons
For Project Ebonhold (WoW 3.3.5a), Frostveil event, December 24 to January 2

Leads you to Frostveil Presents and Gifts with an arrow, icons on the map and the minimap (Gifts are red,
Presents are green) and a window, remembers what you opened (each one opens once per account), and shares every
new find live with everyone who has the addon. It works on its own, EbonAPI is not needed.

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
The channel is hidden from your chat. /fv chat shows it, and hides it again. Don't take it out of your chat tab in
the game's settings: this game only delivers a channel that belongs to a tab. If it's gone from there, the addon
puts it back, hidden.
- When you open one that nobody has listed, it goes into the channel and onto everyone's list right away. If you
  are in that zone, a pop-up tells you.
- When someone logs in, the addons compare lists and send each other what is missing, until all lists are the
  same.
- You can talk there:  /fv say anyone in Tanaris?  (/fv chat to see the answers)
- Friends without the addon can /join Frostveil and type:  gift in bloodmyst isle 52.7 53.2
  That counts as a find, too.
Everyone in the channel can see your character name and where you found something. /fv share turns it off.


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
Click a spot for the arrow. Right-click it if you opened it before you had the addon. The icons on the map and
the minimap work the same way.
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
/fv missing      nothing at the spot you are standing at? Tells everyone, see VOTES
/fv remove       take the nearest spot off your own list
/fv export       your finds as a code, to post on Discord
/fv import       add a code that somebody posted
/fv say <text>   talk in the channel
On or off:       /fv arrow, share, popup, sound, map (map pins), minimap (its icons), button, and
                 chat (show the channel, off at first)


VOTES
- Opening a reported spot confirms it for everyone, automatically.
- If there is nothing, stand right at it and press "It's not there" in the window, or type /fv missing. The spot is
  gone from your list unless somebody opens it.
- Three such reports hide a spot for everyone. One opening outweighs three of them, so real ones come back.
- One vote per player and spot. Point at an icon or a line in the window to see the votes.
- Only counts between players whose version has it. Presents under the trees can't be voted on.


WHERE THE SPOTS COME FROM
Only exact spots are listed, no guesses.
- Presents under the big trees: the standard Winter Veil gift positions, 506 of them. Ebonhold says it has
  485, so a few won't exist. If nothing opens for 12 seconds the arrow moves on.
- Everything that you and others open while running the addon, starting with a Gift on Bloodmyst Isle.


LIMITS
- An addon can't see objects around you, so there is no radar. The icons on the minimap show what is on your
  list. Someone has to find each one first.
- An addon can't reach the internet. Lists are exchanged in the game, while players are online together.
- If the server keeps Alliance and Horde chat apart, each side has its own Frostveil channel.
- The game allows 10 chat channels, and hidden ones of other addons count. If all are taken, the addon says so,
  uses your guild and group instead, and joins by itself once you leave one (/chatlist, then /leave 7).
- If you remove the addon, type /leave Frostveil once. The game remembers channels.


LICENSE
Free software under the GNU General Public License, version 2 (LICENSE.txt). The tree positions come from
AzerothCore's public database (GPL-2.0), https://github.com/azerothcore/azerothcore-wotlk
