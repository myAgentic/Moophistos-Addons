-- The settings, behind the wheel at the top. The first page of them says which modules are on and whose windows open, see Switch.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format = string.format

local page = { name = "settings", hat = "HatGear" }
local ticks, steps = {}, {}
local drops = {}                        -- the lists that one chooses from
local FULL = 348                        -- so high is the room below the tabs
local HEAD, GAP = 20, 8                 -- a heading, and the room above the second one
local LOOSE, TIGHT = 22, 20             -- how far it is from one row to the next
local LINE, SHARED = 18, 32             -- how high everything in a row is, and the words about what everybody shares

-- What stands in a column: a heading is a text alone. A tick is { option, words, tip, what else happens, where it's from when it isn't an option }. A number belongs to the ticks
-- above it: { option, words, tip, low =, high =, step =, look = how it's written }. And { "home" } is the place for the teleport.
local SELF = { {
  "Everything",
  { "ask", "Wait for my click before each step", "Nothing runs down any more. Each step asks, and waits for your Yes. There's a key for Yes and one for No in the game's key bindings." },
  { "reset", "Reset all instances after a cleared dungeon", "As soon as every boss is dead and you've left it, so that you get a new one the next time you walk in. A bar says it before, with a No. When you've begun with another dungeon that isn't "
    .. "done yet, it waits for your click, because that one starts over, too. In a party or raid it waits until everybody is out, and does it right then. Only the leader can do it. The dungeon finder "
    .. "always makes a new one, so it does nothing there. /bull instances does it at any time." },
  { "resetleft", "Reset after leaving an unfinished dungeon", "For those who only want the first boss again and again. Never when you've died and run back." },
  { "resettell", "Tell my group when dungeons are reset", "When you're the leader: one line in party or raid chat that says which ones are new, so that everybody knows when to go back in." },
  { "findlevel", "Dungeon and raid finder: on my own Torment", "Every queue that you start is on the Torment that you're on right now. Ebonhold's two finders have one of their own, and the raid finder's is Normal after every login. With this tick both "
    .. "follow yours, up to Torment XXX, which is as far as they go, and Ebonhold's question before each queue is answered for you. When you pick another one in their window yourself, it counts for that queue, and afterwards yours is back." },
  "Moo's Routes",
  { "board", "Turn in and take the call board's contracts for me", "The main switch for all of it. Without this tick nothing is taken, turned in or given back by itself, whatever the ticks below say. The call board's window has it, too: /bull board." },
  { "boardway", "Take and turn in those of my route", "While a route is on, and only at a call board or with the Toolbelt's.", under = true },
  { "localquests", "Pick up every zone's contracts by itself", "As soon as you're on the ground in a zone, and a call board is close or in your Toolbelt: everything that the board has for that zone and that has a tick on the page Moo's Routes. "
    .. "Five places in your quest log stay free. What you give up stays away until tomorrow. The page has a button for it, too, there's a key in the game's key bindings, and /bull local does the same.", under = true },
  { "claim", "Turn in every finished one, whatever is on", "As soon as a call board is close, or anywhere with the Toolbelt's, during a fight, too. Only what takes things out of your bags is announced before, with a No.", under = true },
  { "dungeons", "Take daily and weekly dungeon contracts", "With a call board in your Toolbelt: once you're inside the dungeon that they're for. Without one: as soon as a call board is close. Those for the dungeon "
    .. "finder, too. Ten places in your quest log stay free. One that you've left a dungeon with is only taken again when you go there once more, or tomorrow.", under = true },
  { "raids", "Take daily and weekly raid contracts", "Only once you're inside that raid, and never out in the world. This takes the Toolbelt's call board, without it you take them by hand at a board. "
    .. "What you haven't begun with goes back when you've left the raid, and comes again in there.", under = true },
  { "other", "Take everything from the board's page \"Other\"", "All of it, as soon as a call board is close, or anywhere outside with the Toolbelt's, and again until their tally is full. Ten places in your quest log stay free. What works once per account "
    .. "asks first, and what costs gold is left alone.", under = true },
  { "once", "Ask me about those that work once per account", "Torment contracts and others can be done once for your whole account, whichever character does it. So they're never taken by themselves. It asks when "
    .. "you're where they can be done.", under = true },
  { "again", "Take contracts again until the day is full", "2 of 7 means that it can be done five more times.", under = true },
  { "outgrown", "Not those that pay less than", "The call board's contracts for lower levels than yours pay only a part of their ashes. This leaves out those that pay less than so much.", low = 0, high = 100, step = 10, look = "%d%%", under = true },
}, {
  "Your character",
  { "getdown", "Skills dismount me in the air, too", "Press a skill or click it on a bar: you're off your mount, and it's done at once. You fall from where you are then, so stay close to the ground with it. On the ground it's always like that.",
    function(on) BN.Stable.GetDown(on) end, function() return BN.Stable.GetsDown() end },
  { "gearlock", "Lock my gear on this character", "Nothing goes on or comes off without your yes: no wrong click in a bag, and nothing that another addon does. The padlock on your character window does the same, and so does /bull lock.",
    function(on) BN.GearLock.Set(on) end, function() return BN.GearLock.On() end },
  { "dalaran", "Ctrl-T takes you to Dalaran", "With its waystone, as soon as you've found that one. Stand still until the cast is done. When the key does something else for you, that goes on as long as there's no tick in "
    .. "here. For any other key: press Escape, then Key Bindings. /bull dalaran does the same.", function(on)
    BN.opt.dalaran = on and "yes" or "no"
    BN.Dalaran.Look()
  end, function() return BN.Dalaran.On() end },
  "Moovelong",
  { "travel", "Teleport to the Spirit Healer when a contract is done", "Out of the finder's dungeon, too. You have two seconds for a No, or more with the slider below, and it waits while you walk, loot or fight." },
  { "home" },
  { "take", "Take the best contract at the Spirit Healer", "One at a time, the one that you've chosen on the page or the one with the highest bonus. As soon as the healer's window opens." },
  { "find", "Join the dungeon finder for a dungeon contract", "It joins, leaves the wrong ones and joins again until it's yours, each time with a No. Your only click is the game's own button Enter Dungeon." },
  { "possible", "Show what can come up while the finder looks", "A small window beside the pointer: every dungeon that the finder can give you at your level, the one that you want in gold, and about how many tries it takes." },
  { "pause", "Wait before it acts", low = 1, high = 10, step = 1, look = "%d s" },
  { "boardtoo", "Take the call board's contracts for a dungeon", "Daily and weekly ones for the dungeon of your contract, and those about the dungeon finder. With a call board in your Toolbelt it does that once you're inside." },
  { "levels", "Take its contracts for reaching a level", "Like \"Reach level 80\": on the way up you do that anyway. While Moovelong is on, as soon as a call board is close, or anywhere outside with the Toolbelt's. What works once per account asks first." },
  { "giveup", "Give up dungeon contracts when I leave", "What the call board wants from a dungeon and isn't done when you leave it goes back to the board, however far it was. When this addon takes you out it does that first. When you leave by yourself you have a few seconds for a No, and that one counts for good." },
  { "quests", "Take and turn in the guide's quests", "Only the guide's own quests, and only while Moovelong is on. As soon as you talk to their people." },
  { "ward", "Show a button for Last Resort while it isn't on me", "Next to the pointer, and only if you have that skill and a bonus or a contract to lose. When something would kill you, it takes you out instead, so the bonus stays." },
  { "outdoors", "At level 80: creatures out in the world first", "That's quicker than dungeons, and nothing there is heroic. Without the tick it's always the highest bonus, like on the way up." },
} }
local TOMES = { {
  "By the Tomes",
  { "echoes", "Take Echoes for me", "Only with a build that you follow. It takes them at once, the chat says which one and why, and Ebonhold's window for it stays away. Without this the pointer only says which one to pick.", function(on) BN.MyOwn.Take(on) end, function() return BN.MyOwn.Takes() end },
  { "pickerwin", "Echo picker comes up when a choice is mine", "Only while Echoes aren't taken for you, or when you want to be asked. It's a small window that says which card is best for your build, and why. /bull picker opens it, too." },
  { "rarest", "Without a build: take the best quality", "Only while you follow no build and \"Take Echoes for me\" is on: of three Echoes it takes the one with the best quality. Your specialization, an Echo from your memory and what orbs "
    .. "bring stay yours. The best quality isn't always what's good for your class." },
  { "banish", "Banish what my build doesn't want", "A banish takes an Echo out of this life and puts another card in its place. What's on your never list goes first. As long as something of your build is missing, others go that it doesn't "
    .. "want, so that the right ones come sooner." },
  { "special", "Ask me about special choices", "Your specialization at level 10, an Echo from your memory that isn't on your list, and three that are all on your never list. Without this your build decides those, too: it takes the "
    .. "specialization that it plays, and looks at three others instead of the one from your memory as long as something is missing." },
  { "tomes", "At level 1: tomes off that my build doesn't want", "Ebonhold lets you switch learned tomes on and off while you're level 1. Echoes whose tome is off never come up, so the right ones come more often. It says what it switches eight "
    .. "seconds before, with a No." },
  { "talents", "Learn talents for me", "Only with a build that you follow. It says where the points go a few seconds before, with a No. Without this the pointer has a button for it." },
  { "got", "Show me each Echo of my build that I get", "A small popup says what it is, how many of it you have, and how far the build is. It goes away by itself. Drag it where you want to have it." },
  { "dice", "Moophisto rolls the dice for my orbs", "Whenever an Orb of Lost Memories is spent, he shakes two dice and throws them. He cheers when the new choice has an Echo of your build, and he's sad when it hasn't. "
    .. "A click puts it away, and you can drag it where you want to have it." },
  { "grace", "Wait before it acts", "0: each Echo is taken at once, and orbs go as fast as the server answers. With more seconds the bar says first which one it's going to be, with a No.", low = 0, high = 10, step = 1, look = "%d s" },
  { "keep", "Rerolls that stay for later", low = 0, high = 30, step = 1, look = "%d" },
}, {
  "Later on",
  { "swap", "Offer to swap Echoes with orbs", "At level 80, when you have three Orbs of Lost Memories or more and Echoes that aren't in your build, it asks. No orb is spent without your Yes. Then it "
    .. "forgets them one after the other and takes what your build wants out of the new choices, not in a fight or a dungeon. By the Tomes has more under Swap: what you want to keep, and how many "
    .. "orbs stay.", function(on) BN.Swap.Switch(on) end },
  { "locks", "Lock the important Echoes for my next life", "Ebonhold has up to six places that keep an Echo when a life ends, one more for each milestone of Soul Ashes. This fills them for you: first with what the player of your build keeps, "
    .. "then with what most players of your class keep, and when you have none of those with the best of the rest. It asks before it unlocks anything that you've locked yourself." },
  { "tree", "Buy the next steps of my skill tree for me", "It says what it buys five seconds before, with a No. What's bought can never be taken back.", function(on) BN.Tree.Switch(on) end, function() return BN.Tree.Buys() end },
  { "regrow", "Fill my skill tree when I'm back at level 1", BN.Regrow.TIP, function(on) BN.Regrow.Switch(on) end, function() return BN.Regrow.On() end },
  "Affixes",
  { "affixpop", "Popup \"Unknown affix\" only for rank V", "Ebonhold's own popup comes for every affix that you haven't learned, whenever you pick up a piece of gear with one. With the tick it only comes for rank V. The lower ranks aren't worth taking your gear apart for." },
  "What others get to know",
  { "says", "Everybody with this addon shares what they play, and sees what all the others play.", "What goes out: the name of your character, its class and level, Echoes, talents, glyphs, affixes, gear with enchants and gems, stats, Torment, prestige and skill tree, and what it presses in fights. Nothing else about you, and nobody sees a message. That's where the list of everybody's builds comes from, and what the builds here learn from." },
  { "lookup", "Testers may look me up", "Off until you say yes, and the question says exactly what goes out: your guild, your other characters on this realm, the names of your builds, your last fights and what you've sold. Only testers with a pass from Moophisto get an answer, and only when they ask.",
    function(on) BN.Lookup.Want(on) end, function() return BN.opt.lookup end },
  { "asked" },
} }
local LOOK = { {
  "The pointer",
  { "strip", "Show the pointer", "A click on it opens the window, and you can drag it anywhere. A right-click on its little minus hides it, everything goes on." },
  { "idle", "Show it when nothing is on, too" },
  { "lock", "Lock it: it stays where it is, and clicks go through", "Its buttons still work.", function() BN.LayoutPointer() end },
  { "small", "Small: Moophisto, task and one button", nil, function() BN.LayoutPointer() end },
  { "cheer", "Thumbs up when something is done", "When a quest is complete, when a stretch of the way is done, when the bonus of your contracts grows, or with a new level. With an arrow it's a green tick." },
  { "sound", "A sound when he goes on to the next place" },
  { "onward", "On to the next creatures", "On every way that leads to creatures: Moo's Routes, Moovelong, Moo's Farm. Once you've been at a place for so long he leads you to the next one by himself, a bit sooner when nothing is left to fight there, and never in "
    .. "the middle of a fight. /bull next goes on at once.", drop = function() return BN.Rounds.CHOICES end },
  { "dustask", "Popup when there's gear to disenchant", "After a fight a small popup at the pointer asks for a click that disenchants the next piece. Without the tick it never comes, and the gear waits in the Toolbelt under Vendor, on the list \"Disenchant\"." },
  { "scale", "Size of the pointer", low = 60, high = 160, step = 10, look = "%d%%" },
}, {
  "Map over the screen (beta)",
  { "over", "Show the map", "A see-through map, with you in the middle of it. The minimap is gone meanwhile. /bull map does the same.", function(on) BN.Over.Switch(on) end },
  { "overworld", "Out in the world, too", "Without the tick it only comes in dungeons and raids. In towns it stays away, there you have your minimap.", function() BN.Over.Look() end },
  { "overmini", "Hide the minimap meanwhile", nil, function() BN.Over.Look() end },
  { "overnodes", "Herbs, ore, chests and pools on it", "Small dots: places where one can come up. A picture: somebody has seen it there. Gray with a clock: it's been gathered, and that's when the next one is due." },
  { "overplaces", "Portals, Gifts, waystones and doors on it", "Out in the world: where Moophisto leads you, open Demonic Portals, Gifts and Presents that you haven't opened, waystones and the doors of dungeons." },
  { "overdots", "The minimap's own dots, too (beta)", "What you're tracking, quest givers and so on, as long as the minimap is gone. Nobody but the game knows where those are, so it draws them once more. If your minimap has no ground afterwards, take the tick out and type /reload." },
  { "overroute", "Show the way to the next boss", "Each dungeon has one set route, from the door to the last boss. The way to the next one has the moving arrows. It goes around every wall, and where Ebonhold has changed a dungeon it learns from your own steps.", function() BN.Over.Look() end },
  { "overtour", "And the rest of the route", "A thin line from the next boss to all the others, so that you see where it goes.", function() BN.Over.Look() end },
  { "overcut", "Only the rooms and corridors of a dungeon", "Cuts away the empty picture around them. Where you've walked always stays.", function() BN.Over.Look() end },
  { "overlock", "Lock the map", "Without the tick there's a small bar at its top while your mouse is at its edge. Drag it to move the map, turn the wheel on it to get closer, or with Shift to make it more or less see-through. Pull at the lower right corner for another size. /bull map reset puts everything back." },
  { "overalpha", "How solid it is", low = 5, high = 100, step = 5, look = "%d%%" },
  { "oversize", "Size of the map", low = 40, high = 250, step = 10, look = "%d%%" },
  { "overzoom", "How close it is", low = 30, high = 400, step = 10, look = "%d%%" },
  "World map",
  { "arrow", "A flat arrow for yourself on the world map", "The game's own one is a small model that gets out of shape while the mouse moves. This one stays an arrow." },
  { "atlaskey", "Moo's Map opens with the map key", "Your key for the world map opens Moo's Map, and the game's map is one click away in there. Without the tick the key opens the game's map again, at once.", function(on) BN.Atlas.Key(on) end },
  { "atlasbutton", "Moo's Map: a button on the game's map", "A small one in its corner that opens Moo's Map at the same place.", function() BN.Atlas.Button() end },
  { "atlasfog", "Show what I haven't discovered", "On Moo's Map, in gray: the parts of a zone that you haven't been to.", function() BN.Atlas.Foggy() end },
} }
local ROOMS = { {
  "The windows",
  { "light", "Light windows", "All of Moophisto's windows are bright then, with dark words. What lies over the game itself stays dark, and so does the Cowsino. A right-click on the gear wheel of any window or /bull light does the same.",
    function() BN.Light(BN.opt.light) end },
  { "textsize", "Text size", "Larger words in the same windows, and where a line has no room for them it stays as it is. To make everything bigger, pull at the corner of a window.", low = 90, high = 130, step = 10,
    look = "%d%%" },
  { "tongue" },
  { "winsize", "Size of all windows", "For all of them that you haven't given a size of their own. Every window has a corner at its lower right: pull at it, and that one gets bigger or smaller. A right-click on the corner brings this size back.", low = 50,
    high = 200, step = 10, look = "%d%%" },
  { "overview", "All modules in one window", "With the menu at its left. Without the tick every module has a simple window of its own, and several can be open at once. The button \"All modules\" in each window does the same.",
    function(on) BN.SetOverview(on) end, function() return BN.opt.overview end },
  { "headings", "Menu under headings", "In the window with all modules: five headings at the left, and one of them is unfolded at a time.",
    function(on) BN.Heads.Set(on) end, function() return BN.opt.headings end },
  "On the game's screen",
  { "nogryphons", "Hide the gryphons at the action bar", "The two at the ends of the game's own bar. Without the tick they're back.", function() BN.Gryphons() end },
  { "ownrun", "Moophisto's panel for your run", "In the place of Ebonhold's small one: your Torment, how often you've been brought back, the ashes and shards of this life, the contract bonus, what an offering pays, and the contract that runs. Without the tick Ebonhold's is back. /bull run does the same.",
    function() BN.RunPanel.Refresh() end },
  { "norun", "Hide Ebonhold's Torment window", "The small one with your Torment, your ashes and your shards. The bar with ashes, shards, orbs and essence has all of that, too. Without the tick it's back at its place.",
    function(on) BN.HideRunWindow(on) end },
  { "nopoints", "Small marks instead of Ebonhold's yellow boxes", "Those over the game's small buttons, for talent points, new Echoes, orbs and so on. A small gold number or dot at the button says it now, and its tooltip has the words. It goes away once you've spent the points or had a look. Without the tick the boxes are back.",
    function() BN.PointsBubble() end },
  { "button", "Button at the minimap", "A click opens the window, a right-click hides the pointer or brings it back.", function() BN.LayoutButton() end },
  { "gamemenu", "Two buttons in the game's menu", "The menu that Escape opens: \"Bull Necessities\" opens the window, and with \"MooUI\" you move the pieces of your own layout.", function() BN.LayoutGameMenu() end },
}, {
  "The small bars",
  { "modules", "Bar with all modules", "A tab for every module, right on the screen. It folds up and can be dragged anywhere. /bull modules does the same." },
  { "barheads", "Small bar under headings", "The small bar has five tabs instead of one for each module, and a click on one of them lists its modules.",
    function(on) BN.Heads.SetBar(on) end, function() return BN.Heads.OnBar() end },
  { "favbar", "Bar with your favorites", "Only the modules with a star, and your quick functions. A right-click on a tab gives it a star. /bull favorites does the same.", function(on) BN.Stars.SetBar(on) end,
    function() return BN.opt.favbar end },
  { "purse", "Bar with ashes, shards, orbs and essence", "What you can spend, always in sight. Drag it anywhere, and right-click it for more: upright, Artisan Souls, or without what this life has brought. /bull purse does the same." },
  { "tradebar", "Bar with your professions", "A tab for every profession that you have, and for Disenchant, Prospecting and Milling. Click: your recipes. Right-click: the game's own window, or a campfire. /bull tradebar does the same." },
  { "barsize", "Size of the small bars", "The one with the modules, the Toolbelt's, and the one with your ashes and shards.", low = 50, high = 200, step = 10, look = "%d%%" },
  { "looks" },
  { "ways" },
  { "favway" },
} }
local ALERTS = { {
  "Tooltips, and other players",
  { "tips", "Show in tooltips what your build wants of an item" },
  { "meet", "Tooltips and whispers say who has this addon, too", "When your mouse is over a player, the game's tooltip has a line that says whether he has Bull Necessities by Moophisto, and which version. And when you whisper somebody, a small Moophisto shows it: in color for a yes, gray for a no. For that his addon gets asked." },
  { "bullmark", "Chats mark who has this addon with a green bull", "In front of what they write: world, trade, guild, group, raid, whispers and Moo Chat. It knows them from the hidden channel, and nobody gets asked.",
    function() BN.Changed() end },
  { "chatall", "Talks go on with all characters, theirs and mine", "With players who have Bull Necessities by Moophisto and this tick, too: as soon as both of you have written something, the talk in Moo Chat is there on all of your characters, and what you write finds the one that they're on. "
    .. "You both see the names of each other's characters on this realm then, and who's online with which one. Without the tick nobody gets to see yours any more. With single players the button at the top of the talk undoes it. /bull alts does the same.", function(on) BN.People.Switch(on) end },
  { "bell", "Messages from Moophisto", "When he has something to say to everybody who plays with this addon, a small note comes up at the top of the screen, never during a fight, and it goes away by itself. "
    .. "/bull bell shows the last ones again." },
  "Dungeon Lockout Countdown",
  { "timer", "Timer on the screen", "Ten marks for the ten dungeons an hour of your account, and when all of them are taken it counts down until the next one lets you in. Drag it anywhere, and right-click it for more. /bull timer does the same.", function() BN.Countdown.Look() end },
  { "timeridle", "Also when there was no dungeon in the last hour", nil, function() BN.Countdown.Look() end },
  { "timernote", "Say when the next dungeon is free", "With a small note and a sound, never in a fight." },
  "When you're away",
  { "awaytimer", "Show how long I've been away", "As soon as the game marks you as away, a small timer counts how long already, and about when the game logs you out. It only shows that, and doesn't keep you in the game. /bull afk does the same.", function() BN.Away.Look() end },
  { "awaysound", "With a sound five minutes before the logout" },
}, {
  "Targets",
  { "aimwhere", "Auto target", "Where your attacks take the nearest enemy in front of you by themselves. It's your key that does it, because the game doesn't let an addon target anybody, so there are no macros to make. It only "
    .. "goes for attacks, never for heals. /bull target does the same as this list.", drop = function() return BN.Aim.WHERE end, set = function(where) BN.Aim.SetWhere(where) end },
  { "aimhow", "It takes the nearest one", "Moophisto's way is with every attack: your key gives your target up and takes the nearest enemy in front of you. Hold Alt, or have a living enemy as your focus, and your target stays. Interrupts, taunts, "
    .. "charges, dispels and crowd control never change it, and neither do rogues and cats, because of their combo points.", drop = function() return BN.Aim.HOW end, set = function(how) BN.Aim.SetHow(how) end, under = true },
  { "scanwhere", "Boss scan", "A note comes up when a boss is within 30 yards, once for each of them, and a click on it targets him. There's a key for that, too, in the game's key bindings.", drop = function() return BN.Aim.SCAN end },
  { "rarescan", "Tell me when a rare creature is close", "Out in the world: a sound, a line in the chat and a small note, and a click on that targets it. The key for bosses does that, too. /bull rare does the same as this tick, and /bull rare list says who lives around you.",
    function(on) BN.Rares.Set(on) end },
  "Cowsino For Moogenerates",
  { "cowsino", "The Cowsino (off: only the timer stays)", "Roulette, blackjack, craps, slots and poker for free cowpies, on a floor with everybody else. Without the tick it's completely gone, with its notes and its hidden chat channel, and only the timer stays.", function(on) BN.Switch.Set("casino", on) end,
    function() return BN.Switch.On("casino") end },
  { "casinooffer", "Offer it when no dungeon is left this hour", "After the last of ten dungeons a small note asks whether you want to go there. Never in a dungeon or a fight." },
  { "casinosound", "Its sounds: cowpies, cards and the wheel" },
} }

-- every tick and every number of these pages: { view, option, words, tip }, for the search
function BN.Settings()
  local list = {}

  for _, view in ipairs({ { "self", SELF }, { "tomes", TOMES }, { "look", LOOK }, { "rooms", ROOMS }, { "alerts", ALERTS } }) do
    for _, column in ipairs(view[2]) do
      local head

      for _, one in ipairs(column) do
        head = type(one) == "string" and one or head

        if type(one) == "table" and type(one[2]) == "string" and one[1] ~= "says" then
          list[#list + 1] = { view = view[1], head = head, option = one[1], words = one[2], tip = type(one[3]) == "string" and one[3] or "" }
        end
      end
    end
  end

  return list
end

local lit = {}                          -- the setting that somebody has just looked for: { option, till }
local LIT = 6                           -- seconds that it stands out

-- opens the settings where this one is, and it stands out for a moment
function BN.PointSetting(where, option)
  lit = { option, GetTime() + LIT }
  BN.OpenPage("settings", where)
  BN.After(LIT + 0.2, BN.Changed)
end

local parts = {}
local spots, glows = {}, {}             -- option -> { tab, x, y, width }, and the light behind it, one for each tab

-- where the teleport for a contract goes: Kharanos and the others, and at the end the nearest one
local function HomeWord()
  for _, home in ipairs(BN.HOMES) do
    if home[1] == BN.opt.home then
      return home[2]
    end
  end

  return "the nearest"
end

local function NextHome()
  local list = {}

  for index, home in ipairs(BN.HOMES) do
    list[index] = home[1]
  end

  list[#list + 1] = 0

  for index, id in ipairs(list) do
    if id == BN.opt.home then
      BN.opt.home = list[index % #list + 1]
      break
    end
  end

  BN.Changed()
end

local IN = 21                           -- so far in are the words behind a tick, and everything that belongs to it
local UNDER = 14                        -- and so much further what belongs to the tick above it

local function Number(frame, one, x, y, width)
  x, width = x + (one.under and UNDER or 0), width - (one.under and UNDER or 0)
  local words = UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 96)

  words:SetText(one[2])

  local function Step(way)
    return function()
      -- from a number in between to the next round one
      local at = BN.opt[one[1]] / one.step

      BN.opt[one[1]] = BN.Clamp((way > 0 and math.floor(at) + 1 or math.ceil(at) - 1) * one.step, one.low, one.high)

      if one[1] == "scale" then
        BN.LayoutPointer()
      elseif one[1] == "winsize" then
        MooSize.Refresh()
      elseif one[1] == "textsize" then
        BN.TextSize(BN.opt.textsize)
      elseif one[1] == "barsize" then
        BN.LayoutStrips()
      elseif string.sub(one[1], 1, 4) == "over" then
        BN.Over.Look()
      end
    end
  end

  local less = UI.Button(frame, "-", x + width - 86, y, 18, Step(-1), "quiet", 18)
  local text = UI.Line(frame, "GameFontHighlightSmall", x + width - 67, y - 4, 46, "CENTER")
  local more = UI.Button(frame, "+", x + width - 20, y, 18, Step(1), "quiet", 18)

  if one[3] then
    UI.Tip(less, one[2], one[3])
    UI.Tip(more, one[2], one[3])
  end

  steps[one[1]] = { text, one.look, less, more, words }
end

-- the headings with the name of a module
local HEADS = { ["Moo's Routes"] = "routes", ["By the Tomes"] = "tomes", Moovelong = "level" }
local heads = {}                        -- { line, words, module }

-- How far it is from row to row, so that a column fits. spare: what has to stand below it.
local function Pitch(list, spare)
  local room, rows = FULL + GAP - (spare or 0), 0

  for _, one in ipairs(list) do
    if type(one) == "string" then
      room = room - HEAD - GAP
    elseif one[1] == "says" then
      room = room - SHARED
    else
      rows = rows + 1
    end
  end

  return BN.Clamp(math.floor(room / math.max(1, rows)), TIGHT, LOOSE)
end

local function Head(frame, x, y, width, words)
  local line = UI.Line(frame, "GameFontNormal", x, y, width)

  line:SetText(words)

  return line
end

-- How high a column is with so much from row to row
local function Tall(list, pitch)
  local high = 0

  for index, one in ipairs(list) do
    high = high + (type(one) == "string" and HEAD + (index > 1 and GAP or 0) or one[1] == "says" and SHARED or pitch)
  end

  return high
end

-- tab: its name. pitch: from one row to the next
local function Column(frame, tab, list, x, y, width, pitch)
  for index, one in ipairs(list) do
    if type(one) ~= "string" then
      spots[one[1]] = { tab, x, y, width }
    end

    if type(one) == "string" then
      y = y - (index > 1 and GAP or 0)

      local line = Head(frame, x, y, width, one)

      heads[#heads + 1] = HEADS[one] and { line, one, HEADS[one] } or nil
      y = y - HEAD
    elseif one.step then
      Number(frame, one, x, y, width)
      y = y - pitch
    elseif one[1] == "home" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 116):SetText("Its place")
      parts.home = UI.Button(frame, "", x + width - 112, y, 110, NextHome, "quiet", LINE)
      UI.Tip(parts.home, "Spirit Healer for the teleport", "Where it brings you for the next contract. Kharanos has an inn right next to him, and in an inn you can change your Torment. Click for another "
        .. "one. When you don't have that waystone it's the next one of them that you have.")
      y = y - pitch
    elseif one[1] == "says" then
      -- only words, for what nobody can switch off
      local says = CreateFrame("Frame", nil, frame)

      says:SetPoint("TOPLEFT", x + IN, y - 2)
      says:SetWidth(width - IN)
      says:SetHeight(26)
      says:EnableMouse(true)
      says.text = UI.Label(says, "GameFontHighlightSmall", 0, 0, width - IN)
      says.text:SetText(one[2])
      MooSkin.Ink(says.text, "soft")
      UI.Tip(says, "What everybody shares", one[3])
      y = y - SHARED
    elseif one[1] == "asked" then
      UI.Tip(UI.Button(frame, "Who has asked about me", x + IN, y, 170, function() BN.Lookup.ShowLog() end, "quiet", LINE), "Who has asked about me", "Every tester who has asked, when, and whether an answer went out. /bull asked does the same.")
      y = y - pitch
    elseif one.drop then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 164):SetText(one[2])
      parts[one[1]] = UI.Drop(frame, x + width - 162, y, 162, one.drop(), function() return BN.opt[one[1]] end, one.set or function(value)
        BN.opt[one[1]] = value
        BN.Changed()
      end, LINE)
      drops[#drops + 1] = parts[one[1]]
      UI.Tip(parts[one[1]], one[2], one[3])
      y = y - pitch
    elseif one[1] == "looks" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 164):SetText("Tabs of the bars")
      parts.looks = UI.Drop(frame, x + width - 162, y, 162, BN.BARLOOKS, BN.BarLook, BN.SetBarLook, LINE)
      UI.Tip(parts.looks, "How the bars look", "The one with the modules, and the Toolbelt's: Moophisto's pictures, simple icons, or words. A right-click on the bull at the end of a bar shows the same list.")
      y = y - pitch
    elseif one[1] == "tongue" then
      local label = UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 238)

      label:SetText("Language")
      parts.tongues = BN.LanguageChoice(frame, x + width - 232, y)

      for at, button in ipairs(parts.tongues.buttons) do
        button:Wide(56, LINE)
        button:SetPoint("TOPLEFT", x + width - 232 + (at - 1) * 58, y)
      end

      y = y - pitch
    elseif one[1] == "favway" then
      parts.favway = UI.Button(frame, "", x + width - 222, y, 110, function() BN.TurnStrip("favway") end, "quiet", LINE)
      UI.Tip(parts.favway, "Bar with your favorites", "Where its tabs unfold: right, down, left or up, or a drop-down list. Click for the next one.")
      y = y - pitch
    elseif one[1] == "ways" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 220):SetText("Direction")

      for index, way in ipairs({ "modway", "barway" }) do
        parts[way] = UI.Button(frame, "", x + width - 222 + (index - 1) * 112, y, 110, function() BN.TurnStrip(way) end, "quiet", LINE)
        UI.Tip(parts[way], way == "modway" and "Bar with all modules" or "Bar with the tools of the Toolbelt",
          way == "modway" and "Where its tabs unfold: right, down, left or up, or a drop-down list. Click for the next one."
            or "Where its tabs unfold: right, down, left or up. Click for the next one.")
      end

      y = y - pitch
    else
      local far = one.under and UNDER or 0
      local tick = UI.Tick(frame, one[2], x + far, y, width - far, function(on)
        if not one[5] then
          BN.opt[one[1]] = on
        end

        if one[4] then
          one[4](on)
        end
      end)

      if one[3] then
        UI.Tip(tick, one[2], one[3])
      end

      ticks[#ticks + 1] = { tick, one[5] or function() return BN.opt[one[1]] end, one[1] }
      y = y - pitch
    end
  end

  return y
end

-- "What it does for you": its headings fold, and at most one of them is open. Each says how much of it is on.
local FOLD, EACH = 28, 24               -- how high a heading is, and a row below it
local folds = {}                        -- { words, module, head, body, rows, ticks }
local open = 1                          -- which one is open, or nil

local function Folds(frame, tab, lists)
  for _, list in ipairs(lists) do
    for _, one in ipairs(list) do
      if type(one) == "string" then
        folds[#folds + 1] = { words = one, module = HEADS[one], rows = {}, ticks = {} }
      else
        table.insert(folds[#folds].rows, one)
      end
    end
  end

  for index, fold in ipairs(folds) do
    local head, top = CreateFrame("Button", nil, frame), -index * FOLD - 4
    local half, sides = math.ceil(#fold.rows / 2), { {}, {} }

    head:SetWidth(BN.WIDE)
    head:SetHeight(FOLD)
    UI.Row(head, "HIGHLIGHT", FOLD - 2, "veil")
    UI.Under(head)
    head.words = UI.Line(head, "GameFontHighlight", 8, -7, BN.WIDE - 60)
    head.sign = MooSkin.Fill(UI.Art(head, "Down", BN.WIDE - 24, -9, 10, 10, "OVERLAY"), "soft")
    head:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      open = open ~= index and index or nil
      BN.Changed()
    end)
    fold.head = head
    fold.body = CreateFrame("Frame", nil, frame)
    fold.body:SetPoint("TOPLEFT", 0, top)
    fold.body:SetWidth(BN.WIDE)
    fold.body:SetHeight(half * EACH)

    for at, one in ipairs(fold.rows) do
      table.insert(sides[at > half and 2 or 1], one)
    end

    local before = #ticks

    Column(fold.body, tab, sides[1], 8, 0, 312, EACH)
    Column(fold.body, tab, sides[2], 344, 0, 304, EACH)

    for at = before + 1, #ticks do
      table.insert(fold.ticks, ticks[at])
    end

    -- the light behind one that somebody looks for hangs on the page, not on its heading
    for _, one in ipairs(fold.rows) do
      spots[one[1]][3] = spots[one[1]][3] + top
      spots[one[1]].fold = index
    end
  end
end

local function DrawFolds()
  local y = 0

  for index, fold in ipairs(folds) do
    local on = 0

    for _, one in ipairs(fold.ticks) do
      on = on + (one[2]() and 1 or 0)
    end

    fold.head:SetPoint("TOPLEFT", 0, y)
    fold.head.words:SetText(BN.Speak("%s, %d of %d on", (not fold.module or BN.Switch.May(fold.module)) and BN.Tongue(fold.words) or BN.Speak("%s (off)", BN.Tongue(fold.words)), on, #fold.ticks))
    MooSkin.Ink(fold.head.words, open == index and "ink" or "soft")
    fold.head.sign:SetTexture(BN.ART .. (open == index and "Minus" or "Down"))
    UI.Show(fold.body, open == index)
    y = y - FOLD - (open == index and fold.body:GetHeight() + 8 or 0)
  end
end

-- who points: { name, words, tip, how big he is on his little picture, how far below its top the point is that he turns around }
local GUIDES = {
  { "mini", "Mini Moophisto", "The whole Moophisto as a small figure. He turns all the way around and points at the place, and the ring on the ground shows it to the degree.", 16, 41 },
  { "head", "Head and arm", "His head on the pointer, with his arm that turns around it.", 82, 32 },
  { "hand", "Only the arm", "His hand with its forearm, and nothing else.", 56, 32 },
  { "horns", "Arrow with horns", "No Moophisto, only an arrow with his horns on it. When something is done there's a green tick. /bull arrow switches between it and Moophisto.", 54, 32 },
  { "arrow", "Plain arrow", "Nothing but an arrow. When something is done there's a green tick.", 46, 32 },
}

local function Guides(frame, x, y)
  local tiles = {}

  for index, one in ipairs(GUIDES) do
    local tile = CreateFrame("Button", nil, frame)

    tile:SetPoint("TOPLEFT", x + (index - 1) * 64, y)
    tile:SetWidth(61)
    tile:SetHeight(90)
    tile.back = MooSkin.Fill(UI.Soft(tile, nil, 8), "card")
    tile.chosen = MooSkin.Picked(UI.Soft(tile, "BORDER", 8), tile, true)
    tile.lit = MooSkin.Fill(UI.Soft(tile, "HIGHLIGHT", 8), "veil")
    -- two lines each, so that five of them fit next to each other
    tile.words = UI.Label(tile, "GameFontHighlightSmall", 0, -63, 61)
    tile.words:SetHeight(26)
    tile.words:SetJustifyH("CENTER")
    tile.words:SetText(one[2])

    local figure = UI.Figure(tile)

    figure:SetPoint("CENTER", tile, "TOPLEFT", 30, -one[5])
    figure:SetFrameLevel(tile:GetFrameLevel() + 1)
    figure:Wear(one[1], one[4])

    local since = 0

    tile:SetScript("OnUpdate", function(_, elapsed)
      since = since + elapsed

      -- once around, and then a thumb up
      if since > 0.03 then
        local now = GetTime()
        local past = (now + index * 1.3) % 9

        if past < 1.6 then
          figure:Thumb(past, now)
        else
          figure:Point((past - 1.6) / 7.4 * 2 * math.pi, now, since)
        end

        since = 0
      end
    end)
    tile:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      BN.opt.guide = one[1]
      BN.LayoutPointer()
      BN.Changed()
    end)
    UI.Tip(tile, one[2], one[3])
    tiles[one[1]] = tile
  end

  return tiles
end

-- Which modules are on, and whose windows open

local LINES, TALL = 12, 24              -- the list of modules: so many at once, the others with the wheel or the bar
local LIST = 320                        -- and how wide it is
local TOP, LOW = -26, -324              -- where both lists begin, and what stands below them
local RIGHT, NAMES = 344, 128           -- where the windows begin, and how wide their names are
local PICK = 85                         -- each of the two buttons
local mods, wins = {}, {}

local function Pair(frame, y, theirs, tip, get, set, height)
  return BN.Track(frame, RIGHT + NAMES, y, { { true, "Moo's", PICK, tip }, { false, theirs, PICK, tip } }, get, set, height or 20)
end

local function Switches(frame)
  local Switch = BN.Switch

  Head(frame, 4, -2, 180, "Which modules are on")
  UI.Tip(UI.Button(frame, "What it costs", 212, 2, 112, function() BN.OpenPage("gauge") end, "plain", 22), "What it costs", "How much memory each module needs and how long it works, with the switches beside that.")

  -- the list only says which ones one sees: every module has its own tick, and a row takes that one
  parts.list = UI.List(frame, 4, TOP, LIST, LINES, TALL, function() end, function(row, one)
    local before = row.tick

    -- another row may have it by now
    if before and before ~= one.tick and before.row == row then
      before:Hide()
    end

    row.tick, one.tick.row = one.tick, row
    one.tick:SetParent(row)
    one.tick:ClearAllPoints()
    one.tick:SetPoint("TOPLEFT", row, "TOPLEFT", 4, 0)
    one.tick:SetFrameLevel(row:GetFrameLevel() + 1)
    one.tick:Show()
  end)

  for index, one in ipairs(BN.AllPages()) do
    local name = one.name
    local tick = UI.Tick(parts.list, one.title .. (one.second and " " .. one.second or ""), 4, 0, LIST - 18, function(on)
      -- those that are addons of their own need the interface to load again, so they ask before
      if Switch.Folder(name) then
        Switch.Ask(name, on)
      else
        Switch.Set(name, on)
      end
    end)

    -- three ways for those that can rest: always there, never there, and in between only for what needs it
    if BN.Activity.Can(name) then
      local click = tick:GetScript("OnClick")

      tick:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      tick:SetScript("OnClick", function(self, which)
        -- one that's switched off comes back the way it always does, with its question when it's an addon of its own
        if which ~= "RightButton" or Switch.Never(name) then
          click(self, "LeftButton")
        else
          PlaySound("igMainMenuOptionCheckBoxOn")
          BN.Activity.SetAlways(name, not BN.Activity.Always(name))
          GameTooltip:Hide()
        end
      end)
    end

    tick:SetHeight(TALL)
    UI.Moo(tick, one.moo, 24, -2, 20)
    tick.label:ClearAllPoints()
    tick.label:SetPoint("TOPLEFT", 52, -6)
    tick.label:SetWidth(one.plain and 134 or 240)
    -- in this width, see Lang.lua
    tick.label:SetText(tick.label.says)

    if one.plain then
      tick.plain = UI.Line(tick, "GameFontHighlightSmall", 190, -6, 110)
      tick.plain:SetText(one.plain)
      MooSkin.Ink(tick.plain, "soft")
    end

    UI.Tip(tick, one.title .. (one.second and " " .. one.second or ""), function()
      return BN.Tongue(one.tip) .. "\n\n" .. BN.Tongue(Switch.May(name) and "Click: switches it off. Its tab goes away, and it does nothing by itself any more." or "Click: switches it on again.") ..
        (BN.Activity.Can(name) and Switch.May(name) and "\n\n" .. BN.Tongue(BN.Activity.Always(name) and "Right-click: it's paused again when you do something that doesn't need it." or "Right-click: always there, whatever you do.") or "")
    end)
    tick:Hide()
    mods[index] = { tick, name, one.plain, tick = tick }
  end

  parts.list:Set(mods)

  Head(frame, RIGHT, -2, NAMES + 10, "Whose windows open")
  UI.Tip(UI.Button(frame, "For all characters", RIGHT + NAMES + 31, 2, 146, function() BN.ShowSame() end, "plain", 22), "For all characters", "What you set up counts for every character. Here you choose what this one has for itself, or that all of them take over what it has.")
  parts.all = Pair(frame, TOP, "The others", "All of them at once.", Switch.All, Switch.SetAll, 22)
  UI.Line(frame, "GameFontHighlight", RIGHT, TOP - 4, NAMES - 6):SetText("All of them")

  for index, one in ipairs(Switch.WINDOWS) do
    -- page.refresh puts them below each other
    local label = UI.Line(frame, "GameFontHighlightSmall", RIGHT, 0, NAMES - 6)

    label:SetText(one[2])
    wins[index] = { one, label, Pair(frame, 0, one[3], one.tip, function() return Switch.Own(one) end, function(mine)
      local off = Switch.Missing(one)

      if off and mine then
        Switch.Ask(off, true, function() Switch.SetOwn(one, true) end)
      elseif not off then
        Switch.SetOwn(one, mine)
      end
    end, LINE) }
  end

  -- everything that somebody has ticked off with "Never ask this again"
  parts.asks = UI.Button(frame, "", RIGHT + NAMES, LOW + 2, 2 * PICK + 7, function()
    BN.db.unasked = nil
    BN.Say("I ask you everything again.")
    BN.Changed()
  end, "quiet", 20)
  UI.Tip(parts.asks, "Ask me again", "All of those that you've ticked off with \"Never ask this again\".")
  parts.hint = UI.Line(frame, "GameFontHighlightSmall", 4, LOW - 3, RIGHT + NAMES - 12)
  MooSkin.Ink(parts.hint, "faint")
  parts.hint:SetText("A right-click on a tab of the small bar switches that module off, too.")
end

local VIEWS = { { "modules", "Modules", 66 }, { "rooms", "Look", 66 }, { "self", "What it does for you", 120 }, { "tomes", "Echoes and tree", 98 }, { "look", "Pointer and map", 98 },
  { "alerts", "Alerts and chat", 92 }, { "thanks", "Special Thanks", 94 } }
local LISTS = { self = SELF, tomes = TOMES, look = LOOK, rooms = ROOMS, alerts = ALERTS }
local SPARE = { look = 140 }            -- what stands below the left column
local view = "modules"

function page.build(frame)
  parts.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value) view = value BN.Changed() end, 22, true)
  parts.modules = CreateFrame("Frame", nil, frame)
  parts.modules:SetPoint("TOPLEFT", 0, -28)
  parts.modules:SetWidth(BN.WIDE)
  parts.modules:SetHeight(BN.HIGH - 28)
  Switches(parts.modules)
  parts.thanks = CreateFrame("Frame", nil, frame)
  parts.thanks:SetPoint("TOPLEFT", 0, -28)
  parts.thanks:SetWidth(BN.WIDE)
  parts.thanks:SetHeight(BN.HIGH - 28)
  BN.BuildThanks(parts.thanks)

  for name, list in pairs(LISTS) do
    local part = CreateFrame("Frame", nil, frame)

    part:SetPoint("TOPLEFT", 0, -28)
    part:SetWidth(BN.WIDE)
    part:SetHeight(BN.HIGH - 28)
    parts[name] = part

    local low, y

    if name == "self" then
      Folds(part, name, list)
    else
      local pitch = math.min(Pitch(list[1], SPARE[name]), Pitch(list[2]))

      low = Column(part, name, list[1], 4, 0, 316, pitch)

      -- one that's longer than the page has a bar at its right
      local high = Tall(list[2], pitch)

      if high > FULL then
        local pane = UI.Pane(part, 344, 0, 298, FULL)

        parts.pane = name == "look" and pane or parts.pane
        Column(pane.sheet, name, list[2], 0, 0, 294, pitch)
        pane:Tall(high)

        for _, one in ipairs(list[2]) do
          if type(one) ~= "string" then
            spots[one[1]].pane = pane
          end
        end

        y = -FULL - GAP
      else
        y = Column(part, name, list[2], 344, 0, 304, pitch) - GAP
      end
    end

    glows[name] = CreateFrame("Frame", nil, part)
    glows[name]:SetFrameLevel(part:GetFrameLevel())
    MooSkin.Fill(UI.Soft(glows[name], nil, 5), "gold", 0.24)
    glows[name]:Hide()

    if name == "tomes" then
      local note = UI.Label(part, "GameFontHighlightSmall", 4, math.min(low, y) - 12, 644)

      note.airy = true
      note:SetText(BN.RULES)
      MooSkin.Ink(note, "soft")
    elseif name == "look" then
      Head(part, 4, low - 4, 316, "Who points: Moophisto, or only an arrow")
      parts.guides = Guides(part, 3, low - 24)
      UI.Button(part, "Pointer to the middle", 3, low - 120, 155, function() BN.ResetPointer() end, "plain", 20)

      local center = UI.Button(part, "Map to the middle", 164, low - 120, 155, function() BN.Over.Center() end, "plain", 20)

      UI.Tip(center, "Map to the middle", "Puts the map over the screen into the middle again. Whenever you switch it on it comes up there, too, unless it's locked.")
    elseif name == "rooms" then
      Head(part, 344, y, 304, "Help")
      UI.Button(part, "How it works", 344, y - HEAD, 98, function() BN.ShowGuide() end, "plain", 22)
      UI.Button(part, "Walkthroughs", 446, y - HEAD, 98, function() BN.Tour:Menu(BN.LastPage()) end, "plain", 22)
      parts.hidden = UI.Button(part, "Hidden channels", 548, y - HEAD, 100, function() BN.ToggleDebug() end, "plain", 22)
      UI.Tip(parts.hidden, "Hidden channels", "Shows what addons say to each other in channels that your chat doesn't show. /moo debug does the same.")

      local foot = UI.Label(part, "GameFontHighlightSmall", 344, y - HEAD - 32, 304)

      foot:SetText(format("Version %s. /bull help shows all commands.", (BN.VERSION or "") .. (BN.BETA and " " .. BN.BETA or "")))
      MooSkin.Ink(foot, "faint")
      MooSkin.Ink(UI.Line(part, "GameFontHighlightSmall", 344, y - HEAD - 52, 304), "faint"):SetText("American made, in plain English")

      -- how many play with it: only here, see MooHerd:Counted
      parts.herd = CreateFrame("Button", nil, part)
      parts.herd:SetPoint("TOPLEFT", 344, y - HEAD - 72)
      parts.herd:SetWidth(304)
      parts.herd:SetHeight(14)
      parts.herd:RegisterForClicks("RightButtonUp")
      parts.herd.words = MooSkin.Ink(UI.Line(parts.herd, "GameFontHighlightSmall", 0, 0, 304), "faint")
      parts.herd:SetScript("OnClick", function()
        MooHerd:Alone("B")
        BN.Changed()
      end)
      UI.Tip(parts.herd, "Players with this addon", function() return MooHerd:Counted("B") end)
    end
  end
end

-- more: which part of it
function page.show(more)
  view = (LISTS[more or ""] or more == "modules" or more == "thanks") and more or view

  -- the one that somebody has looked for can be below a heading that's folded
  local spot = lit[1] and GetTime() < lit[2] and spots[lit[1]]

  open = spot and spot.fold or open

  if spot and spot.pane then
    spot.pane:Reveal(spot[3], LINE)
  end
end

function page.refresh()
  parts.views:Refresh()
  parts.tongues:Refresh()

  for _, one in ipairs(VIEWS) do
    UI.Show(parts[one[1]], view == one[1])
  end

  for _, one in ipairs(mods) do
    one[1]:Set(BN.Switch.May(one[2]))

    if one[1].plain then
      local rests, always = BN.Activity.Rests(one[2]), BN.Activity.Can(one[2]) and BN.Activity.Always(one[2])

      one[1].plain:SetText(always and "always there" or rests and "paused right now" or one[3])
      one[1].label:SetAlpha(rests and 0.6 or 1)
    end
  end

  parts.all:Refresh()

  -- only those that there are, with as much room between them as they have
  local many, y = 0, TOP - 28

  for _, one in ipairs(wins) do
    many = many + (BN.Switch.Has(one[1]) and 1 or 0)
  end

  local line = math.min(TALL, math.floor((y - LOW) / math.max(1, many)))

  for _, one in ipairs(wins) do
    local there = BN.Switch.Has(one[1])

    UI.Show(one[2], there)
    one[3]:Show(there)

    if there then
      one[2]:SetPoint("TOPLEFT", RIGHT, y - 3)
      one[3].track:SetPoint("TOPLEFT", RIGHT + NAMES, y)
      y = y - line
    end

    one[3]:Refresh()
    one[2]:SetAlpha(BN.Switch.Missing(one[1]) and 0.5 or 1)
  end

  -- what belongs to a module that's off is gray
  for _, one in ipairs(heads) do
    one[1]:SetText(BN.Switch.May(one[3]) and one[2] or BN.Speak("%s (off)", BN.Tongue(one[2])))
  end

  for _, one in ipairs(drops) do
    one:Refresh()
  end

  DrawFolds()
  parts.home:Words(HomeWord())
  parts.looks:Refresh()
  parts.modway:Words(BN.Speak("Modules: %s", BN.WayWord("modway")))
  parts.favway:Words(BN.Speak("Favorites: %s", BN.WayWord("favway")))
  parts.barway:Words(BN.Speak("Tools: %s", BN.WayWord("barway")))

  for name, tile in pairs(parts.guides) do
    local on = name == BN.opt.guide

    UI.Show(tile.chosen, on)
    MooSkin.Ink(tile.words, on and "ink" or "soft")
  end

  for _, one in ipairs(ticks) do
    one[1]:Set(one[2]())
    one[1]:Usable(BN.Switch.Counts(one[3]))
  end

  -- the one that somebody has just looked for
  local spot = lit[1] and GetTime() < lit[2] and spots[lit[1]]

  for name, glow in pairs(glows) do
    UI.Show(glow, spot and spot[1] == name)

    if spot and spot[1] == name then
      -- in a part that scrolls it goes along
      glow:SetParent(spot.pane and spot.pane.sheet or parts[name])
      glow:SetFrameLevel(glow:GetParent():GetFrameLevel())
      glow:ClearAllPoints()
      glow:SetPoint("TOPLEFT", math.max(spot[2] - 4, spot.pane and 0 or -4), spot[3] + 1)
      glow:SetWidth(spot[4] + 6)
      glow:SetHeight(LINE + 2)
    end
  end

  for name, one in pairs(steps) do
    local counts = BN.Switch.Counts(name)

    one[1]:SetText(format(one[2], BN.opt[name]))
    one[1]:SetAlpha(counts and 1 or 0.45)
    one[3]:Usable(counts)
    one[4]:Usable(counts)
    one[5]:SetAlpha(counts and 1 or 0.45)
  end

  BN.HeadLine("Settings")
  parts.herd.words:SetText(MooHerd:Words("B"))

  local off = UI.Silent()

  UI.Show(parts.asks, off > 0)
  parts.asks:Words(off == 1 and "Ask me 1 question again" or BN.Speak("Ask me %d questions again", off))
end

-- what a walkthrough can point at
page.parts = function() return { views = parts.views, list = parts.list, folds = folds[1] and folds[1].head, headings = folds, pane = parts.pane } end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
