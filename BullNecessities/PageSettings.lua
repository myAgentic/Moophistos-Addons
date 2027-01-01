-- The settings, behind the wheel at the top. The first page of them says which modules are on and whose windows open, see Switch.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format = string.format

local page = { name = "settings", hat = "HatGear" }
local ticks, steps = {}, {}
local drops = {}                        -- the lists that one chooses from
local MANY = 340                        -- a column that's higher than that moves together a bit

-- What stands in a column: a heading is a text alone. A tick is { option, words, tip, what else happens, where it's from when it isn't an option }. A number belongs to the ticks
-- above it: { option, words, tip, low =, high =, step =, look = how it's written }. And { "home" } is the place for the teleport.
local SELF = { {
  "Everything",
  { "ask", "Wait for my click before each step", "Nothing runs down any more. Each step asks, and waits for your Yes. There's a key for Yes and one for No in the game's key bindings." },
  { "reset", "Reset all instances after a cleared dungeon", "As soon as every boss is dead and you've left it, so that you get a new one the next time you walk in. A bar says it before, with a No. When you've begun with another dungeon that isn't "
    .. "done yet, it waits for your click, because that one starts over, too. In a party or raid it waits until everybody is out, and does it right then. Only the leader can do it. The dungeon finder "
    .. "always makes a new one, so it does nothing there. /bull instances does it at any time." },
  { "resetleft", "Also when I leave one that isn't done", "For those who only want the first boss again and again. Never when you've died and run back." },
  { "resettell", "Tell my group when dungeons are reset", "When you're the leader: one line in party or raid chat that says which ones are new, so that everybody knows when to go back in." },
  { "getdown", "A skill gets me down from a mount in the air, too", "Press a skill or click it on a bar: you're off your mount, and it's done at once. You fall from where you are then, so stay close to the ground with it. On the ground it's always like that.",
    function(on) BN.Stable.GetDown(on) end, function() return BN.Stable.GetsDown() end },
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
  { "again", "Take them again until their tally is full", "2 of 7 means that it can be done five more times.", under = true },
  { "outgrown", "Not those that pay less than", "The call board's contracts for lower levels than yours pay only a part of their ashes. This leaves out those that pay less than so much.", low = 0, high = 100, step = 10, look = "%d%%", under = true },
  "Your gear",
  { "gearlock", "Lock my gear on this character", "Nothing goes on or comes off without your yes: no wrong click in a bag, and nothing that another addon does. The padlock on your character window does the same, and so does /bull lock.",
    function(on) BN.GearLock.Set(on) end, function() return BN.GearLock.On() end },
}, {
  "Moovelong",
  { "aimwhere", "Auto target", "Where your attacks take the nearest enemy in front of you by themselves. It's your key that does it, because the game doesn't let an addon target anybody, so there are no macros to make. It only "
    .. "goes for attacks, never for heals. /bull target does the same as this list.", drop = function() return BN.Aim.WHERE end, set = function(where) BN.Aim.SetWhere(where) end },
  { "aimhow", "It takes the nearest one", "Moophisto's way is with every attack: your key gives your target up and takes the nearest enemy in front of you. Hold Alt, or have a living enemy as your focus, and your target stays. Interrupts, taunts, "
    .. "charges, dispels and crowd control never change it, and neither do rogues and cats, because of their combo points.", drop = function() return BN.Aim.HOW end, set = function(how) BN.Aim.SetHow(how) end, under = true },
  { "scanwhere", "Boss scan", "A note comes up when a boss is within 30 yards, once for each of them, and a click on it targets him. There's a key for that, too, in the game's key bindings.", drop = function() return BN.Aim.SCAN end },
  { "rarescan", "Tell me when a rare creature is close", "Out in the world: a sound, a line in the chat and a small note, and a click on that targets it. The key for bosses does that, too. /bull rare does the same as this tick, and /bull rare list says who lives around you.",
    function(on) BN.Rares.Set(on) end },
  { "travel", "Teleport to the Spirit Healer when a contract is done", "Out of the finder's dungeon, too. You have two seconds for a No, or more with the slider below, and it waits while you walk, loot or fight." },
  { "home" },
  { "take", "Take the best contract at the Spirit Healer", "One at a time, the one that you've chosen on the page or the one with the highest bonus. As soon as the healer's window opens." },
  { "find", "Join the dungeon finder for a dungeon contract", "It joins, leaves the wrong ones and joins again until it's yours, each time with a No. Your only click is the game's own button Enter Dungeon." },
  { "possible", "Show what can come up while the finder looks", "A small window beside the pointer: every dungeon that the finder can give you at your level, the one that you want in gold, and about how many tries it takes." },
  { "pause", "Seconds to say no", low = 1, high = 10, step = 1, look = "%d s" },
  { "boardtoo", "Take the call board's contracts for a dungeon", "Daily and weekly ones for the dungeon of your contract, and those about the dungeon finder. With a call board in your Toolbelt it does that once you're inside." },
  { "levels", "Take its contracts for reaching a level", "Like \"Reach level 80\": on the way up you do that anyway. While Moovelong is on, as soon as a call board is close, or anywhere outside with the Toolbelt's. What works once per account asks first." },
  { "giveup", "Give them up when I leave it", "What the call board wants from a dungeon and isn't done when you leave it goes back to the board, however far it was. When this addon takes you out it does that first. When you leave by yourself you have a few seconds for a No, and that one counts for good." },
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
  { "grace", "Seconds to say no", "0: each Echo is taken at once, and orbs go as fast as the server answers. With more seconds the bar says first which one it's going to be, with a No.", low = 0, high = 10, step = 1, look = "%d s" },
  { "banish", "Banish what my build doesn't want", "A banish takes an Echo out of this life and puts another card in its place. What's on your never list goes first. As long as something of your build is missing, others go that it doesn't "
    .. "want, so that the right ones come sooner." },
  { "special", "Ask me about special choices", "Your specialization at level 10, an Echo from your memory that isn't on your list, and three that are all on your never list. Without this your build decides those, too: it takes the "
    .. "specialization that it plays, and looks at three others instead of the one from your memory as long as something is missing." },
  { "tomes", "At level 1: tomes off that my build doesn't want", "Ebonhold lets you switch learned tomes on and off while you're level 1. Echoes whose tome is off never come up, so the right ones come more often. It says what it switches eight "
    .. "seconds before, with a No." },
  { "keep", "Rerolls that stay for later", low = 0, high = 30, step = 1, look = "%d" },
  { "talents", "Learn talents for me", "Only with a build that you follow. It says where the points go a few seconds before, with a No. Without this the pointer has a button for it." },
  { "got", "Show me each Echo of my build that I get", "A small popup says what it is, how many of it you have, and how far the build is. It goes away by itself. Drag it where you want to have it." },
  { "dice", "Moophisto rolls the dice for my orbs", "Whenever an Orb of Lost Memories is spent, he shakes two dice and throws them. He cheers when the new choice has an Echo of your build, and he's sad when it hasn't. "
    .. "A click puts it away, and you can drag it where you want to have it." },
}, {
  "Later on",
  { "swap", "Offer to swap Echoes with orbs", "At level 80, when you have three Orbs of Lost Memories or more and Echoes that aren't in your build, it asks. No orb is spent without your Yes. Then it "
    .. "forgets them one after the other and takes what your build wants out of the new choices, not in a fight or a dungeon. By the Tomes has more under Swap: what you want to keep, and how many "
    .. "orbs stay.", function(on) BN.Swap.Switch(on) end },
  { "locks", "Lock the important Echoes for my next life", "Ebonhold has up to six places that keep an Echo when a life ends, one more for each milestone of Soul Ashes. This fills them for you: first with what the player of your build keeps, "
    .. "then with what most players of your class keep, and when you have none of those with the best of the rest. It asks before it unlocks anything that you've locked yourself." },
  { "affixpop", "Popup \"Unknown affix\" only for rank V", "Ebonhold's own popup comes for every affix that you haven't learned, whenever you pick up a piece of gear with one. With the tick it only comes for rank V. The lower ranks aren't worth taking your gear apart for." },
  { "tree", "Buy the next steps of my skill tree for me", "It says what it buys five seconds before, with a No. What's bought can never be taken back.", function(on) BN.Tree.Switch(on) end, function() return BN.Tree.Buys() end },
  { "regrow", "Fill my skill tree when I'm back at level 1", BN.Regrow.TIP, function(on) BN.Regrow.Switch(on) end, function() return BN.Regrow.On() end },
} }
local LOOK = { {
  "The pointer",
  { "strip", "Show it", "A click on it opens the window, and you can drag it anywhere. A right-click on its little minus hides it, everything goes on." },
  { "idle", "Show it when nothing is on, too" },
  { "lock", "Lock it: it stays where it is, and clicks go through", "Its buttons still work.", function() BN.LayoutPointer() end },
  { "small", "Small: Moophisto, task and one button", nil, function() BN.LayoutPointer() end },
  { "cheer", "Thumbs up when something is done", "When a quest is complete, when a stretch of the way is done, when the bonus of your contracts grows, or with a new level. With an arrow it's a green tick." },
  { "sound", "A sound when he goes on to the next place" },
  { "onward", "On to the next creatures", "On every way that leads to creatures: Moo's Routes, Moovelong, Moo's Farm. Once you've been at a place for so long he leads you to the next one by himself, a bit sooner when nothing is left to fight there, and never in "
    .. "the middle of a fight. /bull next goes on at once.", drop = function() return BN.Rounds.CHOICES end },
  { "dustask", "Popup when there's gear to disenchant", "After a fight a small popup at the pointer asks for a click that disenchants the next piece. Without the tick it never comes, and the gear waits in the Toolbelt under Vendor, on the list \"Disenchant\"." },
  { "scale", "Size", low = 60, high = 160, step = 10, look = "%d%%" },
}, {
  "Map over the screen (beta)",
  { "over", "Show it", "A see-through map, with you in the middle of it. The minimap is gone meanwhile. /bull map does the same.", function(on) BN.Over.Switch(on) end },
  { "overworld", "Out in the world, too", "Without the tick it only comes in dungeons and raids. In towns it stays away, there you have your minimap.", function() BN.Over.Look() end },
  { "overmini", "Hide the minimap meanwhile", nil, function() BN.Over.Look() end },
  { "overnodes", "Herbs, ore, chests and pools on it", "Small dots: places where one can come up. A picture: somebody has seen it there. Gray with a clock: it's been gathered, and that's when the next one is due." },
  { "overplaces", "Portals, Gifts, waystones and doors on it", "Out in the world: where Moophisto leads you, open Demonic Portals, Gifts and Presents that you haven't opened, waystones and the doors of dungeons." },
  { "overdots", "The minimap's own dots, too (beta)", "What you're tracking, quest givers and so on, as long as the minimap is gone. Nobody but the game knows where those are, so it draws them once more. If your minimap has no ground afterwards, take the tick out and type /reload." },
  { "overroute", "Show the way to the next boss", "Each dungeon has one set route, from the door to the last boss. The way to the next one has the moving arrows. It goes around every wall, and where Ebonhold has changed a dungeon it learns from your own steps.", function() BN.Over.Look() end },
  { "overtour", "And the rest of the route", "A thin line from the next boss to all the others, so that you see where it goes.", function() BN.Over.Look() end },
  { "overcut", "Only the rooms and corridors of a dungeon", "Cuts away the empty picture around them. Where you've walked always stays.", function() BN.Over.Look() end },
  { "overlock", "Lock it: it stays where it is, as it is", "Without the tick there's a small bar at its top while your mouse is at its edge. Drag it to move the map, turn the wheel on it to get closer, or with Shift to make it more or less see-through. Pull at the lower right corner for another size. /bull map reset puts everything back." },
  { "overalpha", "How solid it is", low = 5, high = 100, step = 5, look = "%d%%" },
  { "oversize", "How big it is", low = 40, high = 250, step = 10, look = "%d%%" },
  { "overzoom", "How close it is", low = 30, high = 400, step = 10, look = "%d%%" },
  "World map",
  { "arrow", "A flat arrow for yourself on the world map", "The game's own one is a small model that gets out of shape while the mouse moves. This one stays an arrow." },
  "Teleport",
  { "dalaran", "Ctrl-T takes you to Dalaran", "With its waystone, as soon as you've found that one. Stand still until the cast is done. When the key does something else for you, that goes on as long as there's no tick in "
    .. "here. For any other key: press Escape, then Key Bindings. /bull dalaran does the same.", function(on)
    BN.opt.dalaran = on and "yes" or "no"
    BN.Dalaran.Look()
  end, function() return BN.Dalaran.On() end },
} }
local ROOMS = { {
  "The windows",
  { "winsize", "Size of all windows", "For all of them that you haven't given a size of their own. Every window has a corner at its lower right: pull at it, and that one gets bigger or smaller. A right-click on the corner brings this size back.", low = 50,
    high = 200, step = 10, look = "%d%%" },
  { "barsize", "Size of the small bars", "The one with the modules, the Toolbelt's, and the one with your ashes and shards.", low = 50, high = 200, step = 10, look = "%d%%" },
  { "overview", "All modules in one window", "With the menu at its left. Without the tick every module has a simple window of its own, and several can be open at once. The button \"All modules\" in each window does the same.",
    function(on) BN.SetOverview(on) end, function() return BN.opt.overview end },
  { "headings", "Menu under headings", "In the window with all modules: five headings at the left, and one of them is unfolded at a time.",
    function(on) BN.Heads.Set(on) end, function() return BN.opt.headings end },
  { "barheads", "Small bar under headings", "The small bar has five tabs instead of one for each module, and a click on one of them lists its modules.",
    function(on) BN.Heads.SetBar(on) end, function() return BN.Heads.OnBar() end },
  { "modules", "Bar with all modules", "A tab for every module, right on the screen. It folds up and can be dragged anywhere. /bull modules does the same." },
  { "purse", "Bar with ashes, shards, orbs and essence", "What you can spend, always in sight. Drag it anywhere, and right-click it for more: upright, Artisan Souls, or without what this life has brought. /bull purse does the same." },
  { "tradebar", "Bar with your professions", "A tab for every profession that you have, and for Disenchant, Prospecting and Milling. Click: your recipes. Right-click: the game's own window, or a campfire. /bull tradebar does the same." },
  { "looks" },
  { "ways" },
  { "nogryphons", "Hide the gryphons at the action bar", "The two at the ends of the game's own bar. Without the tick they're back.", function() BN.Gryphons() end },
  { "norun", "Hide Ebonhold's Torment window", "The small one with your Torment, your ashes and your shards. The bar with ashes, shards, orbs and essence has all of that, too. Without the tick it's back at its place.",
    function(on) BN.HideRunWindow(on) end },
  { "nopoints", "Close Ebonhold's \"You have points to spend!\"", "The yellow bubble over the game's small buttons, which comes back with every ash that you get. The button under it still flashes, and when a class of yours reaches a new level the bubble still says so. Without the tick it comes as before.",
    function() BN.PointsBubble() end },
  { "button", "Button at the minimap", "A click opens the window, a right-click hides the pointer or brings it back.", function() BN.LayoutButton() end },
  { "gamemenu", "Two buttons in the game's menu", "The menu that Escape opens: \"Bull Necessities\" opens the window, and with \"MooUI\" you move the pieces of your own layout.", function() BN.LayoutGameMenu() end },
  { "bell", "Messages from Moophisto", "When he has something to say to everybody who plays with this addon, a small note comes up at the top of the screen, never during a fight, and it goes away by itself. "
    .. "/bull bell shows the last ones again." },
}, {
  "Tooltips, and other players",
  { "tips", "Show in tooltips what your build wants of an item" },
  { "meet", "Tooltips and whispers say who has this addon, too", "When your mouse is over a player, the game's tooltip has a line that says whether he has Bull Necessities by Moophisto, and which version. And when you whisper somebody, a small Moophisto shows it: in color for a yes, gray for a no. For that his addon gets asked." },
  { "bullmark", "Chats mark who has this addon with a green bull", "In front of what they write: world, trade, guild, group, raid, whispers and Moo Chat. It knows them from the hidden channel, and nobody gets asked.",
    function() BN.Changed() end },
  { "chatall", "Talks go on with all characters, theirs and mine", "With players who have Bull Necessities by Moophisto and this tick, too: as soon as both of you have written something, the talk in Moo Chat is there on all of your characters, and what you write finds the one that they're on. "
    .. "You see the names of each other's characters on this realm then. With single players the button at the top of the talk undoes it.", function(on) BN.People.Switch(on) end },
  { "says", "Everybody with this addon shares what they play, and sees what all the others play.", "What goes out: the name of your character, its class and level, Echoes, talents, glyphs, affixes, gear with enchants and gems, stats, Torment, prestige and skill tree, and what it presses in fights. Nothing else about you, and nobody sees a message. That's where the list of everybody's builds comes from, and what the builds here learn from." },
  "Dungeon Lockout Countdown",
  { "timer", "Timer on the screen", "Ten marks for the ten dungeons an hour of your account, and when all of them are taken it counts down until the next one lets you in. Drag it anywhere, and right-click it for more. /bull timer does the same.", function() BN.Countdown.Look() end },
  { "timeridle", "Also when there was no dungeon in the last hour", nil, function() BN.Countdown.Look() end },
  { "timernote", "Say when the next dungeon is free", "With a small note and a sound, never in a fight." },
  "When you're away",
  { "awaytimer", "Show how long I've been away", "As soon as the game marks you as away, a small timer counts how long already, and about when the game logs you out. It only shows that, and doesn't keep you in the game. /bull afk does the same.", function() BN.Away.Look() end },
  { "awaysound", "With a sound five minutes before the logout" },
  "Cowsino For Moogenerates",
  { "cowsino", "The Cowsino (off: only the timer stays)", "Roulette, blackjack, craps, slots and poker for free cowpies, on a floor with everybody else. Without the tick it's completely gone, with its notes and its hidden chat channel, and only the timer stays.", function(on) BN.Switch.Set("casino", on) end,
    function() return BN.Switch.On("casino") end },
  { "casinooffer", "Offer it when no dungeon is left this hour", "After the last of ten dungeons a small note asks whether you want to go there. Never in a dungeon or a fight." },
  { "casinosound", "Its sounds: cowpies, cards and the wheel" },
} }

-- every tick and every number of these pages: { view, option, words, tip }, for the search
function BN.Settings()
  local list = {}

  for _, view in ipairs({ { "self", SELF }, { "tomes", TOMES }, { "look", LOOK }, { "rooms", ROOMS } }) do
    for _, column in ipairs(view[2]) do
      for _, one in ipairs(column) do
        if type(one) == "table" and type(one[2]) == "string" and one[1] ~= "says" then
          list[#list + 1] = { view = view[1], head = type(column[1]) == "string" and column[1] or nil, option = one[1], words = one[2], tip = type(one[3]) == "string" and one[3] or "" }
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

-- how high such a column gets when nothing in it moves together
local function High(list)
  local high = 0

  for index, one in ipairs(list) do
    high = high + (type(one) == "string" and (index > 1 and 20 or 17) or (one.step or one.drop) and 20 or one[1] == "says" and 30 or (one[1] == "home" or one[1] == "looks" or one[1] == "ways") and 20 or 18)
  end

  return high
end

-- less: so many pixels go from each tick, because there are many of them
local function Column(frame, list, x, y, width, less)
  for index, one in ipairs(list) do
    if type(one) == "string" then
      y = y - (index > 1 and 3 or 0)

      local line = UI.Line(frame, "GameFontNormal", x, y, width)

      line:SetText(one)
      heads[#heads + 1] = HEADS[one] and { line, one, HEADS[one] } or nil
      y = y - 17
    elseif one.step then
      Number(frame, one, x, y, width)
      y = y - 20
    elseif one[1] == "home" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 116):SetText("Its place")
      parts.home = UI.Button(frame, "", x + width - 112, y, 110, NextHome, "quiet", 18)
      UI.Tip(parts.home, "Spirit Healer for the teleport", "Where it brings you for the next contract. Kharanos has an inn right next to him, and in an inn you can change your Torment. Click for another "
        .. "one. When you don't have that waystone it's the next one of them that you have.")
      y = y - 20
    elseif one[1] == "says" then
      -- only words, for what nobody can switch off
      local says = CreateFrame("Frame", nil, frame)

      says:SetPoint("TOPLEFT", x + IN, y - 2)
      says:SetWidth(width - IN)
      says:SetHeight(26)
      says:EnableMouse(true)
      says.text = UI.Label(says, "GameFontHighlightSmall", 0, 0, width - IN)
      says.text:SetText(one[2])
      says.text:SetTextColor(0.75, 0.7, 0.77)
      UI.Tip(says, "What everybody shares", one[3])
      y = y - 30
    elseif one.drop then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 164):SetText(one[2])
      parts[one[1]] = UI.Drop(frame, x + width - 162, y, 162, one.drop(), function() return BN.opt[one[1]] end, one.set or function(value)
        BN.opt[one[1]] = value
        BN.Changed()
      end, 18)
      drops[#drops + 1] = parts[one[1]]
      UI.Tip(parts[one[1]], one[2], one[3])
      y = y - 20
    elseif one[1] == "looks" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 164):SetText("Tabs of the bars")
      parts.looks = UI.Drop(frame, x + width - 162, y, 162, BN.BARLOOKS, BN.BarLook, BN.SetBarLook, 18)
      UI.Tip(parts.looks, "How the bars look", "The one with the modules, and the Toolbelt's: Moophisto's pictures, simple icons, or words. A right-click on the bull at the end of a bar shows the same list.")
      y = y - 20
    elseif one[1] == "ways" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 220):SetText("Unfold")

      for index, way in ipairs({ "modway", "barway" }) do
        parts[way] = UI.Button(frame, "", x + width - 222 + (index - 1) * 112, y, 110, function() BN.TurnStrip(way) end, "quiet", 18)
        UI.Tip(parts[way], way == "modway" and "Bar with all modules" or "Bar with the tools of the Toolbelt",
          "Where its tabs unfold: right, down, left or up. Click for the next one. A right-click on the end of the bar has all of them, too.")
      end

      y = y - 20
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
      y = y - 18 + (less or 0)
    end
  end

  return y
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
    tile.back = UI.Fill(tile, 0.12, 0.09, 0.16, 1)
    tile.edge = UI.Edge(tile, 0.4)
    -- two lines each, so that five of them fit next to each other
    tile.words = UI.Label(tile, "GameFontHighlightSmall", 1, -63, 59)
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

local ROWS = 292                        -- the windows whose list this is: all of them fit into so much, above the button for the questions
local ROOM, MOST = 308, 24              -- the same for the modules: all of them fit into so much, and they're at most so far apart
local RIGHT, NAMES = 344, 128           -- where the windows begin, and how wide their names are
local PICK = 86                         -- each of the two buttons
local mods, wins = {}, {}

local function Pair(frame, y, theirs, tip, get, set, height)
  return UI.Choice(frame, RIGHT + NAMES, y, { { true, "Moo's", PICK, tip }, { false, theirs, PICK, tip } }, get, set, height or 20)
end

local function Switches(frame)
  local Switch = BN.Switch

  local row = math.min(MOST, math.floor(ROOM / #BN.AllPages()))
  local size = math.min(22, row - 1)

  UI.Line(frame, "GameFontNormal", 4, 0, 300):SetText("Which modules are on")

  for index, one in ipairs(BN.AllPages()) do
    local name = one.name
    local tick = UI.Tick(frame, one.title .. (one.second and " " .. one.second or ""), 4, -19 - (index - 1) * row, 316, function(on)
      -- those that are addons of their own need the interface to load again, so they ask before
      if Switch.Folder(name) then
        Switch.Ask(name, on)
      else
        Switch.Set(name, on)
      end
    end)

    tick:SetHeight(size)
    UI.Moo(tick, one.moo, 22, 0, size)
    tick.label:ClearAllPoints()
    tick.label:SetPoint("TOPLEFT", 50, (12 - size) / 2 - 1)
    tick.label:SetWidth(one.plain and 140 or 260)

    if one.plain then
      tick.plain = UI.Line(tick, "GameFontHighlightSmall", 194, (12 - size) / 2 - 1, 122)
      tick.plain:SetText(one.plain)
      tick.plain:SetTextColor(0.7, 0.64, 0.72)
    end

    UI.Tip(tick, one.title .. (one.second and " " .. one.second or ""), function()
      return BN.Tongue(one.tip) .. "\n\n" .. BN.Tongue(Switch.On(name) and "Click: switches it off. Its tab goes away, and it does nothing by itself any more." or "Click: switches it on again.")
    end)
    mods[index] = { tick, name }
  end

  UI.Line(frame, "GameFontNormal", RIGHT, 0, 300):SetText("Whose windows open")
  parts.all = Pair(frame, -19, "The others", "All of them at once.", Switch.All, Switch.SetAll)
  UI.Line(frame, "GameFontHighlight", RIGHT, -23, NAMES - 6):SetText("All of them")

  local line = math.min(25, math.floor((ROWS - 22) / #Switch.WINDOWS))
  local tall = math.min(20, line - 2)

  for index, one in ipairs(Switch.WINDOWS) do
    local y = -44 - (index - 1) * line
    local label = UI.Line(frame, "GameFontHighlightSmall", RIGHT, y - (tall - 10) / 2, NAMES - 6)

    label:SetText(one[2])
    wins[index] = { one, label, Pair(frame, y, one[3], one.tip, function() return Switch.Own(one) end, function(mine)
      local off = Switch.Missing(one)

      if off and mine then
        Switch.Ask(off, true, function() Switch.SetOwn(one, true) end)
      elseif not off then
        Switch.SetOwn(one, mine)
      end
    end, tall) }
  end

  -- everything that somebody has ticked off with "Never ask this again"
  parts.asks = UI.Button(frame, "", RIGHT + NAMES, -16 - #BN.AllPages() * row, 2 * PICK + 3, function()
    BN.db.unasked = nil
    BN.Say("I ask you everything again.")
    BN.Changed()
  end, "quiet", 20)
  UI.Tip(parts.asks, "Bring the questions back", "All of those that you've ticked off with \"Never ask this again\".")
  parts.hint = UI.Line(frame, "GameFontHighlightSmall", 4, -21 - #BN.AllPages() * row, RIGHT + NAMES - 12)
  parts.hint:SetTextColor(0.7, 0.64, 0.72)
  parts.hint:SetText("A right-click on a tab of the small bar switches that module off, too.")
end

local VIEWS = { { "modules", "Modules", 74 }, { "self", "What it does for you", 146 }, { "tomes", "Echoes and tree", 118 }, { "look", "Pointer and map", 118 }, { "rooms", "Windows", 74 },
  { "thanks", "Special Thanks", 106 } }
local LISTS = { self = SELF, tomes = TOMES, look = LOOK, rooms = ROOMS }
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

    local less = High(list[1]) > MANY and 1 or 0
    local low = Column(part, list[1], 4, 0, 316, less)
    local y = Column(part, list[2], 344, 0, 304, less) - 4

    if name == "tomes" then
      local note = UI.Label(part, "GameFontHighlightSmall", 344, y - 4, 302)

      note:SetText(BN.RULES)
      note:SetTextColor(0.75, 0.7, 0.77)
    elseif name == "look" then
      UI.Line(part, "GameFontNormal", 4, low - 6, 316):SetText("Who points: Moophisto, or only an arrow")
      parts.guides = Guides(part, 2, low - 25)
      UI.Button(part, "Pointer to the middle", 2, low - 124, 130, function() BN.ResetPointer() end, "quiet", 22)

      local center = UI.Button(part, "Map to the middle", 138, low - 124, 130, function() BN.Over.Center() end, "quiet", 22)

      UI.Tip(center, "Map to the middle", "Puts the map over the screen into the middle again. Whenever you switch it on it comes up there, too, unless it's locked.")
    elseif name == "rooms" then
      low = low - 8
      UI.Line(part, "GameFontNormal", 4, low, 70):SetText("Language")
      UI.Line(part, "GameFontHighlightSmall", 78, low - 1, 242):SetText("American made, in plain English")
      parts.tongues = BN.LanguageChoice(part, 4, low - 17)

      y = y - 8
      UI.Line(part, "GameFontNormal", 344, y, 304):SetText("Help")
      UI.Button(part, "How it works", 344, y - 18, 96, function() BN.ShowGuide() end, "quiet", 22)
      UI.Button(part, "Walkthroughs", 444, y - 18, 96, function() BN.Tour:Menu(BN.LastPage()) end, "quiet", 22)
      parts.hidden = UI.Button(part, "Hidden channels", 544, y - 18, 103, function() BN.ToggleDebug() end, "quiet", 22)
      UI.Tip(parts.hidden, "Hidden channels", "Shows what addons say to each other in channels that your chat doesn't show. /moo debug does the same.")

      local foot = UI.Label(part, "GameFontHighlightSmall", 344, y - 48, 304)

      foot:SetText(format("Version %s. /bull help shows all commands.", (BN.VERSION or "") .. (BN.BETA and " " .. BN.BETA or "")))
      foot:SetTextColor(0.6, 0.55, 0.62)
    end
  end
end

-- more: which part of it
function page.show(more)
  view = (LISTS[more or ""] or more == "modules" or more == "thanks") and more or view
end

function page.refresh()
  parts.views:Refresh()
  parts.tongues:Refresh()

  for _, one in ipairs(VIEWS) do
    UI.Show(parts[one[1]], view == one[1])
  end

  for _, one in ipairs(mods) do
    one[1]:Set(BN.Switch.On(one[2]))
  end

  parts.all:Refresh()

  for _, one in ipairs(wins) do
    local there = BN.Switch.Has(one[1])

    UI.Show(one[2], there)
    one[3]:Show(there)
    one[3]:Refresh()
    one[2]:SetAlpha(BN.Switch.Missing(one[1]) and 0.5 or 1)
  end

  -- what belongs to a module that's off is gray
  for _, one in ipairs(heads) do
    one[1]:SetText(BN.Switch.On(one[3]) and one[2] or BN.Speak("%s (off)", BN.Tongue(one[2])))
  end

  for _, one in ipairs(drops) do
    one:Refresh()
  end

  parts.home:Words(HomeWord())
  parts.looks:Refresh()
  parts.modway:Words(BN.Speak("Modules: %s", BN.WayWord("modway")))
  parts.barway:Words(BN.Speak("Tools: %s", BN.WayWord("barway")))

  for name, tile in pairs(parts.guides) do
    local on = name == BN.opt.guide

    tile.back:SetTexture(on and 0.27 or 0.12, on and 0.19 or 0.09, on and 0.33 or 0.16, 1)
    tile.words:SetTextColor(on and 1 or 0.9, on and 0.87 or 0.84, on and 0.6 or 0.86)
  end

  for _, one in ipairs(ticks) do
    one[1]:Set(one[2]())
    one[1]:Usable(BN.Switch.Counts(one[3]))

    -- the one that somebody has just looked for
    if lit[1] == one[3] and GetTime() < lit[2] then
      one[1].label:SetTextColor(1, 0.72, 0.2)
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

  local off = UI.Silent()

  parts.asks:Words(off > 0 and format("Bring %d questions back", off) or "No question is off")
  parts.asks:Usable(off > 0)
end

-- what a walkthrough can point at
page.parts = function() return { views = parts.views } end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
