-- Bull Necessities for Project Ebonhold: routes for the call board, a leveling guide, Echo builds and a skill tree that remembers its path.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
-- This file: settings, events, timers and numbers in words.

local ADDON, BN = ...
local CreateFrame = MooSize.Frame

local floor, max, min = math.floor, math.max, math.min
local format, gsub, reverse = string.format, string.gsub, string.reverse

BN.TITLE = "Bull Necessities by Moophisto"
BN.LETTER = "B"                         -- the one that it has in the hidden channel, see Herd.lua
-- The game reads the .toc only when it starts, and this file again with every /reload. So the number stands here, too, and an update that EbonForge puts in while the game is open counts right after a /reload.
-- publish/setver.py writes both of them. PUBLIC is only there in a test version: the one that everybody has.
BN.VERSION, BN.PUBLIC = "1.2", nil
-- Which files belong to this version: the .toc has the same code. When it hasn't, somebody has put an update with new files into the folder while the game was open, and the version that runs is
-- still the one that the .toc says.
BN.LIST = "5108f25a"
BN.HALF = not MooSize.Files(ADDON, function() return BN.TITLE end, BN.LIST)
BN.RUNS = BN.HALF and GetAddOnMetadata(ADDON, "Version") or BN.VERSION
-- what others hear in the channel and in chat: a version that isn't out yet calls itself the one that is
BN.SAYS = BN.PUBLIC or BN.VERSION
BN.BETA = GetAddOnMetadata(ADDON, "X-Beta") -- "Beta" as long as it's one
BN.ART = "Interface\\AddOns\\" .. ADDON .. "\\Art\\"
-- Another addon that many players have, by the name that it has in the game. What its players tell each other can be heard, see Api.lua, Ear.lua and Heard.lua, and for some
-- jobs only one of the two should be at work, see Ebonhold.lua.
BN.OTHER = "EbonAPI"

-- Settings. What isn't in the saved ones comes from here.

local DEFAULTS = {
  first = true,                         -- nobody has seen the first card yet
  lang = "en",                          -- the language, see Lang.lua: en, fr, de or es
  button = true,                        -- button at the minimap
  gamemenu = true,                      -- two buttons in the menu that Escape opens, see GameMenu.lua
  strip = true,                         -- the pointer is on the screen
  begun = false,                        -- something has been started at least once
  idle = false,                         -- the pointer stays when nothing is on
  lock = false,                         -- it can't be moved, and clicks go through it
  small = false,                        -- with one button at most
  guide = "mini",                       -- who points: "mini" = the small Moophisto who turns around, "head" = his head and his arm, "hand" = only that, "horns" = an arrow with horns, "arrow"
  cheer = true,                         -- thumbs up when something is done
  onward = 20,                          -- seconds at a place with creatures until the pointer goes on to the next one, half of them when nobody fights there. 0: only with your click, see Rounds.lua
  bar = "auto",                         -- the bar with the tools: "on", "off", or by itself for those who have a few of them
  barfold = false,                      -- only its head is left of it
  barway = "left",                      -- where its tabs unfold: right, down, left or up
  modules = true,                       -- the bar with a tab for every module
  modfold = false,                      -- folded up
  modway = "left",                      -- or "drop": a drop-down list
  favbar = false,                       -- the small bar with only your favorites and quick functions, see Stars.lua
  favfold = false,
  favway = "right",
  tradebar = false,                     -- the bar with your professions
  tradefold = false,
  tradeway = "right",
  barlook = "text",                     -- how the bars look: "text" with words, "moo" with pictures, "plain" with simple icons
  purse = true,                         -- the small bar with ashes, shards, orbs and essence
  purseup = false,                      -- one below the other
  purselife = true,                     -- with what this life has brought so far
  purseartisan = false,                 -- and with Artisan Souls
  pursetorment = false,                 -- and with your Torment
  pursesiege = false,                   -- and with the time until the next battle for Wintergrasp
  siegecall = true,                     -- a question 15 minutes before one, see Siege.lua
  siegemap = true,                      -- who signs one up for it, on the maps of the cities
  nopoints = true,                      -- Ebonhold's yellow boxes over the game's small buttons stay closed, and a small mark says it instead, see RunWindow.lua
  ownrun = true,                        -- a panel of this addon in the place of that one, see RunPanel.lua
  runcog = true,                        -- the cog at Ebonhold's one that brings this one back
  runfold = false,                      -- only one line is left of it
  runlock = false,                      -- it can't be moved
  norun = false,                        -- Ebonhold's own small window with the Torment, ashes and shards is put away, see RunWindow.lua
  bullmark = true,                      -- a tiny green bull in all chats in front of what players with this addon write
  saveown = true,                       -- Ebonhold's own items are always picked up, and never sold
  selltomes = false,                    -- the vendor gets tomes and recipes, epic ones too, but none that you can still learn, see Belt.lua
  savemats = "all",                     -- which materials that means: "all", or "needed" for those that something is known to need, see Belt.lua
  saveboard = true,                     -- and so are materials that profession contracts ask for
  typos = true,                         -- fixes them while you write in Moo Chat
  offline = "ask",                      -- a whisper to somebody who isn't online: "ask", "keep" it until he's back, or "never"
  echolook = "names",                   -- My Echoes as tiles with "names", or only "pictures"
  ashtab = "web",                       -- the skill tree opens with the tree as Ebonhold shows it, "soul" with its branches
  ownash = true,                        -- own windows in the place of Ebonhold's: the skill tree, Echoes, prestige, looks
  ownechoes = true,
  ownprestige = true,
  ownanvil = true,
  ownfriends = true,                    -- and in the place of the game's one for friends and guild
  ownmog = true,
  ownvendor = true,                     -- and in the place of the game's one at a vendor
  ownboard = true,                      -- and in the place of Ebonhold's one at a call board
  ownquests = true,                     -- and in the place of Ebonhold's list of objectives, see QuestBar.lua
  questcog = true,                      -- the cog at Ebonhold's list that brings this one back
  questplace = true, questhealer = true, questboard = true, questevent = true, questcraft = true, questinside = true, questother = true, questlog = true, questmedal = true,  -- what it has
  questall = false,                     -- all quests of the log, and not only those that are watched
  questinfo = true,                     -- the small line with the way, the tally and what it pays
  questsort = "near",                   -- the nearest first, or "pays": what pays most
  questback = 80,                       -- how dark the ground behind it is, in percent
  questsize = 100,                      -- how big all of it is
  questlock = false,                    -- it stays where it is
  questfold = false,                    -- and it's folded up to its title
  overview = false,                     -- all modules in one window with a menu, instead of one window for each
  emotes = true,                        -- the bar with quick emotes at Moo Chat
  emotefold = true,                     -- and folded up to one button
  saveboe = true,                       -- and gear that binds when it's equipped, blue or better
  boelow = 0,                           -- from which item level
  boehigh = 0,                          -- to which one, 0: without an end
  dust = false,                         -- gear is disenchanted instead of sold
  dustlow = 0,                          -- the same for that
  dusthigh = 0,
  dustask = true,                       -- after a fight the pointer asks for a click for the next piece
  dustboe = true,                       -- the disenchant key keeps gear that binds when it's equipped, blue or better, see Dusting.lua
  dustyours = true,                     -- and what has come by mail, from a vendor or in a trade
  dusttomes = false,                    -- and it takes tomes of Echoes that you know
  grindseen = false,                    -- the same for milling and prospecting
  grindtold = false,                    -- the chat has said once that there's a key for it
  dustseen = false,                     -- you've seen what it does and said yes to it
  dustmost = 3,                         -- green 2, blue 3 or purple 4 at most
  saveyours = true,                     -- what comes by mail, from a vendor or in a trade isn't sold by itself, see Yours.lua
  savegood = true,                      -- gear that's better than yours, new V affixes and what the auction house pays a lot more for isn't sold
  lowranks = false,                     -- the list of old gear shows affixes below rank V, too. They're only ever learned one by one.
  autosell = false,                     -- the vendor's list gets sold by itself, with a bar and a No
  sellfull = false,                     -- only when your bags are nearly full
  sellmany = 8,                         -- or as soon as so many things have come together
  sellwait = 2,                         -- seconds that you have to say no. With 0 it sells at once
  light = false,                        -- the light look of all windows, see Skin.lua
  winsize = 100,                        -- how big windows are that have no size of their own, in percent
  barsize = 100,                        -- the same for the two bars
  scale = 100,                          -- its size in percent
  arrow = true,                         -- a flat arrow for yourself on the world map
  -- the map over the screen, see Over.lua
  over = false,                         -- show it
  overworld = false,                    -- also out in the world, and not only in dungeons and raids
  overmini = true,                      -- the minimap goes away meanwhile
  overroute = true,                     -- with the way to the next boss
  overtour = true,                      -- and from there to all the others, as a thin line
  overcut = true,                       -- only the rooms and corridors of a dungeon, without the empty picture around them
  overalpha = 30, oversize = 241, overzoom = 130,  -- in percent, the way Moophisto plays with it. It's smaller on a screen where that wouldn't fit.
  overshape = 1.92,                     -- how much wider than high it is
  overlock = false,                     -- nothing on it to move it or to change its size
  overnew = false,                      -- has the first look of it, which was too solid, been put away?
  headings = true,                      -- the menu of the overview has its modules under headings, see Heads.lua
  barheads = false,                     -- the small bar, too
  head = "way",
  askgoal = false,                      -- "What do you want to do today?" at the login, see PageGoals.lua
  overnodes = true,                     -- herbs, ore, chests and fishing pools on it, see Nodes.lua and OverNodes.lua
  overplaces = true,                    -- out in the world: where he leads you, portals, Gifts and Presents, waystones and the doors of dungeons, see OverPlaces.lua
  overdots = false,                     -- and the dots of the game's own minimap while that's gone. Off: the second minimap that it takes can leave the first one without its ground, see OverNodes.lua
  overbig = false,                      -- and the first size, which was small?
  sound = true,                         -- a sound when the hand goes on to the next place
  ask = false,                          -- whatever it does for you waits for your click
  resetleft = false,                    -- also after a dungeon that isn't done
  resettell = true,                     -- as the leader, tell the party or raid which dungeons are new
  nodes = true,                         -- what you gather and point at is remembered, and the others hear of it
  nodeherb = true, nodeore = true, nodepool = true, nodechest = true,  -- what's shown of it
  nodemine = true,                      -- but only what you can gather
  nodemap = true,                       -- also on the world map
  atlaskey = true,                      -- the key for the world map opens Moo's Map, see Atlas.lua
  atlastold = false,                    -- has the line been there that says so?
  atlasbutton = true,                   -- a small button on the game's map that leads there
  atlasmarks = false,                   -- at its left side are the bookmarks, not what's on the map
  atlasfog = false,                     -- the parts of a zone that you haven't discovered, in gray
  nodemini = true,                      -- and on the minimap
  trackturns = true,                    -- the spells that find herbs, ore and fish take turns, see Tracks.lua
  trackherb = true, trackore = true, trackfish = true, trackchest = true,  -- those of them that do
  trackpace = "speed",                  -- so many seconds for each, or "speed": the more often the faster you move
  overset = true,                       -- the small window with the sliders for the map over the screen, see ViewOver.lua
  aimwhere = "level",                   -- where attacks take the nearest enemy by themselves: "off", "level" for dungeons below 80, "dungeons" or "all", see Aim.lua
  aimhow = "near",                      -- "near" = the nearest enemy in front of you with every attack, "none" = only without a living target
  scanwhere = "level",                  -- where it looks out for bosses, see Spotter.lua
  rarescan = false,                     -- out in the world it looks out for rare creatures, when somebody wants that, see Rares.lua
  reset = true,                         -- all instances are reset by itself once every boss of a dungeon is dead and you've left it
  -- Moo's Routes
  again = true,                         -- take a contract again until its tally is full
  board = true,                         -- the main switch for the call board: without it nothing is taken, turned in or given back by itself
  localquests = false,                  -- by itself: everything that the call board has for the zone where you are, see Local.lua
  boardway = true,                      -- take and turn in what belongs to the route that's on
  taught = 0,                           -- how often the chat has said what was taken by itself, and where one switches that off
  claim = true,                         -- turn in whatever is done, also when nothing is on
  raids = true,                         -- take the daily and weekly contracts for a raid by itself, once you're in it
  dungeons = true,                      -- and those for dungeons
  other = false,                        -- and everything on the board's page "Other", wherever you are
  levels = true,                        -- and those that only want you to reach a level, while Moovelong is on
  once = true,                          -- ask before the ones that work once for the whole account, like those for a Torment
  outgrown = 40,                        -- leave out contracts that pay less than this many percent because you're past their level
  forty = false,                        -- has the first number for that, 60, been put away?
  -- Moovelong
  take = true,                          -- take the chosen contract by itself when the Spirit Healer's window is open
  travel = true,                        -- teleport to the next Spirit Healer by itself when a contract or a dungeon is done
  home = 10101,                         -- the waystone for that: Kharanos, or another one of BN.HOMES, or 0 for the nearest healer
  boardtoo = true,                      -- and the call board's contracts for the same dungeon
  giveup = true,                        -- give those up that aren't done when you leave it
  meet = true,                          -- the tooltip of a player says when they have this addon, too
  quests = true,                        -- take and turn in the quests of the guide by itself
  find = true,                          -- join the random dungeon finder by itself when a contract is for a dungeon
  possible = true,                      -- and a small window with what can come up at your level while it looks
  findlevel = true,                     -- on the Torment that you're on
  pause = 2,                            -- seconds before it leaves or joins a dungeon by itself
  northrend = true,                     -- contracts for dungeons in Northrend, with a warning
  outland = false,                      -- and for these only with a tick, or when you choose one yourself
  gnomeregan = false,
  deeps = false,
  ward = true,                          -- a button for Last Resort as long as it isn't on you
  outdoors = true,                      -- at level 80 creatures out in the world come before dungeons
  dalaran = "auto",                     -- Ctrl-T takes you to Dalaran. "auto": as long as that key does nothing else for you, "yes" or "no"
  -- Moo's Portals
  portalfit = true,                     -- only those in zones for your level
  portalrich = false,                   -- only those where at least half of the horde are humanoids, see Hordes.lua
  portalzone = "all",                   -- or "here", only those of the zone that you're in, or the number of one zone
  portaltrip = false,                   -- teleport to the next one by itself when you've survived one
  portalmap = true,                     -- all open ones are on the world map
  portalbar = true,                     -- a bar on the screen counts down until a portal ends, see PortalBar.lua
  portalwait = true,                    -- and until you can open the next one
  portallock = false,                   -- it can't be moved
  -- Moo's Bossmods
  bossbars = true,                      -- a bar for everything that a boss does next, see BossBars.lua
  bosswarn = true,                      -- big words for what to do right now
  bosssound = true,                     -- and a sound with them
  bossboth = false,                     -- also when another addon for bosses is on
  -- The timer for when you're away
  awaytimer = true,                     -- how long you've been away, and when the game logs you out, see Away.lua
  awaylimit = 0,                        -- after so many minutes without a key. 0: as the game does it
  awaysound = false,                    -- a sound five minutes before that
  -- Moo's Fishing
  fishpole = true,                      -- a press puts the fishing pole on first, see Fishing.lua
  fishlure = false,                     -- and the lures of your bags onto it
  fishloot = true,                      -- what your key has caught is taken by itself
  fishbar = true,                       -- a small window while you fish, see FishBar.lua
  fishlock = false,                     -- it can't be moved
  -- By the Tomes
  ear = true,                           -- listen to what other players tell each other about their builds
  echoes = true,                        -- take the Echoes of the build that you follow
  mooalone = true,                      -- with MooUI on the small bar and the purse aren't there, because its line at the bottom has all of that, see UiLine.lua
  combatglow = true,                    -- your health bar in MooUI glows red while you fight, see UiUnits.lua
  elvframes = true,                     -- Torment and prestige on the frames of ElvUI, see Elv.lua
  picks = "show",                       -- while Echoes aren't taken for you: "show" says which one is best, "off" says nothing, see Picker.lua
  pickerwin = true,                     -- the picker's window comes up by itself when a choice is yours
  rarest = false,                       -- without a build: take the card with the best quality
  pickspace = false,                    -- the space bar takes the best one then
  grace = 0,                            -- seconds that you have to say no before an Echo is taken. With 0 it's taken at once
  bell = true,                          -- a small note when Moophisto has a message for everybody
  got = true,                           -- a small popup for each Echo of your build that you get
  dice = true,                          -- Moophisto rolls the dice when an orb is spent, and one sees on him how it went
  -- Dungeon Lockout Countdown
  timer = true,                         -- the timer on the screen for the ten dungeons an hour
  timeridle = false,                    -- also when there was none in the last hour
  timernote = true,                     -- a small note says when the next one is free
  timerlock = false,                    -- it can't be moved
  timerraids = true,                    -- with a button for the raid lockouts of all characters
  casinooffer = true,                   -- after the last dungeon of an hour a small note offers the Cowsino
  casinosound = true,                   -- cowpies and cards can be heard there
  petalong = false,                     -- one of your companions comes along by itself
  getdown = "ask",                      -- a skill gets you off your mount in the air, too: "ask" = it asks once, "yes", "no". On the ground it always does.
  ownstable = true,                     -- Moo's Stable in the place of Ebonhold's pages for mounts and companions
  talents = false,                      -- put talent points where the build wants them, by itself
  keep = 3,                             -- rerolls that stay for later
  swap = false,                         -- at level 80: forget what isn't in the build with orbs, by itself
  orbkeep = 0,                          -- orbs that stay
  draworbs = 25,                        -- so many orbs at most draw for a better one of an Echo
  drawany = false,                      -- and another Echo of the build is fine, too
  lassotake = true,                     -- what's on the rope is taken as soon as it comes up, see Lasso.lua
  lassoorbs = 25,                       -- so many orbs at most for one throw
  drawmany = 1,                         -- so many stacks of an Echo at once, 999: all of them
  gradeask = false,                     -- asks by itself as soon as the orbs are enough for the next upgrade
  tomes = true,                         -- at level 1: switch off the tomes that the build doesn't want
  tally = false,                        -- the small list with the Echoes of the build
  medallist = false,                    -- the small list with achievements that bring more ashes
  medalpop = true,                      -- a small popup for each new one of them
  affixpop = true,                      -- Ebonhold's own popup "Unknown affix" only for rank V, see Affixes.lua
  locks = true,                         -- lock the important Echoes of the build that you follow, so that they come along into the next life
  banish = true,                        -- banish what's on the never list
  special = false,                      -- ask about a specialization, an Echo from the memory, and three that are never wanted
  tips = true,                          -- which stats of your build an item has, in its tooltip
  -- Moo Chat
  chat = true,                          -- it writes down what's said
  chatopen = true,                      -- a whisper opens the small window
  chatown = false,                      -- the normal chat does without whispers
  chatgroups = true,                    -- guild, group, raid and world chat, too
  chatworld = true,                     -- the world chat is in the tab "Main", too, and not only in its own
  chatherd = true,                      -- The Herd, the channel for everybody who has this addon, see HerdChat.lua
  chatgame = false,                     -- what the game and addons say is in "Main", too, and not only in the tab "Game"
  chatenter = true,                     -- Enter writes in here, in the talk that you had last
  nogryphons = true,                    -- the two at the ends of the game's action bar are hidden, see Gryphons.lua
  emojis = true,                        -- little taurens for :) ;) =P and the like, see Emojis.lua
  emojisgame = true,                    -- in the game's own chat, too
  chatall = true,                       -- talks with players who have this addon, too, go on by themselves with all characters of both, see People.lua
  chatpeek = true,                      -- the last lines of Main stay above a talk with somebody
  chatback = "stay",                    -- what becomes of a talk that you're in: "stay", "sent" = back to Main as soon as you've sent something, "time" = after some quiet minutes
  textsize = 100,                       -- how large the words in the windows are, in percent
  chatletters = 0,                      -- how much bigger the letters of the talks are than the game's, or smaller when it's below 0
  chatquiet = 5,                        -- so many minutes
  chatchoices = false,                  -- the choices below Moo Chat are unfolded
  chatflash = true,                     -- tabs and names with something new light up
  chatonly = false,                     -- the game's own chat is hidden, this one takes its place
  -- Moo's Meter
  quickroute = "bonus",                 -- see Quick.lua
  quickbonus = 400,
  quickashes = 0,
  quickearly = false,
  quickothers = true,
  quickaccept = true,
  quickprestige = false,
  quickask = true,
  quickshow = "fall",                   -- what Moophisto does when a run ends: "fall" or "pole"
  pitchend = "words",                   -- what the texts of Pitch.lua end with
  regrow = "auto",                      -- back at level 1 the skill tree fills itself: "on", "off", or "auto" = only for Moophisto, see Regrow.lua
  feed = false,                         -- the combat feed: a line for each skill with all that it has done in the last seconds, see Feed.lua
  feedgot = true,                       -- and what hits and heals you, at its left
  feedheals = true,                     -- and your own heals
  feednames = false,                    -- with the names of the skills
  feedmin = 0,                          -- only hits of at least so many thousands
  feedsize = 100,                       -- how big it is, in percent
  meterbars = "fight",                  -- "fight" = as long as you fight, "auto" = in dungeons and raids, both when there's no other meter, "on", or "off". It always counts.
  metermode = "damage",                 -- what the bars show, see Meter.MODES
  meteralone = true,                    -- Details, which comes inside Ebonhold's own addon, is off while Moo's Meter is on, see MeterBars.lua
  fightlog = true,                      -- your own fights are written down, see Logs.lua
  fightsend = true,                     -- and a short form of them goes to Moophisto, see Results.lua
  lookup = false,                       -- testers with a pass from Moophisto get an answer when they ask about you, see Lookup.lua
  meterfresh = true,                    -- the sum begins at zero in every new dungeon
  -- the Toolbelt
  belt = true,                          -- its page takes the place of Ebonhold's own two windows
}

BN.DEFAULTS = DEFAULTS

local failed = {}

-- an error, for the game's own window (each one only once) and for "Ideas or bugs?" (which counts them)
local function Trouble(problem)
  if MooHerd then
    MooHerd:Trouble(BN.LETTER, problem)
  end

  if not failed[problem] then
    failed[problem] = true
    -- The game's own window for errors can trip over one of ours itself. That must not stop what comes after it.
    pcall(geterrorhandler(), problem)
  end
end

-- An error in one part must not stop the others, and the game should still show it. The way to an error is only there as long as it's happening, so Report.lua looks at it right then. The game's xpcall can't hand
-- anything on, that's what the hand is for.
local task, many, hand = nil, 0, {}

local function Go()
  return task(unpack(hand, 1, many))
end

local function Safe(run, ...)
  local ok, problem

  many = select("#", ...)

  if many == 0 then
    -- most of them, many times a second
    ok, problem = xpcall(run, MooHerd and MooHerd.Catch or tostring)
  else
    task = run

    for index = 1, many do
      hand[index] = (select(index, ...))
    end

    ok, problem = xpcall(Go, MooHerd and MooHerd.Catch or tostring)
  end

  if not ok then
    Trouble(problem)
  end

  return ok
end

BN.Safe, BN.Plainly, BN.Trouble = Safe, Safe, Trouble

-- What a module wants to add to a report. run returns a few words in English, or nil.
local notes = {}

function BN.Noted(run)
  notes[#notes + 1] = run
end

function BN.Notes()
  local list = {}

  for _, run in ipairs(notes) do
    local ok, words = pcall(run)

    list[#list + 1] = ok and words or nil
  end

  return table.concat(list, "; ")
end

-- What's done, for a report: "page tomes", "click Lock"
function BN.Step(what, name)
  if MooHerd and MooHerd.Step and type(name) == "string" and name ~= "" then
    MooHerd:Step(what .. " " .. name)
  end
end

function BN.Say(text, ...)
  DEFAULT_CHAT_FRAME:AddMessage("|cffffb347[" .. BN.TITLE .. "]|r " .. BN.Tongue(select("#", ...) > 0 and format(text, ...) or text))
end

-- Events

-- Whose work is it? For the page that shows what each module costs (Gauge.lua): the file that each of them comes from is written down once, when it's handed in. watch is only there while that page is open.
local whose = {}
local watch

local function Mark(run)
  if debugstack and not whose[run] then
    for file in string.gmatch(debugstack(2, 6, 0) or "", "([%w_]+)%.lua:%d+") do
      if file ~= "Core" then
        whose[run] = file
        break
      end
    end
  end
end

-- one: { Call = function(run, file, ...), File = function() }, or nil when nobody looks any more
function BN.SetWatch(one)
  watch = one
  BN.Safe = one and function(run, ...) return one.Call(run, whose[run], ...) end or Safe
end

local function Run(run, ...)
  if watch then
    return watch.Call(run, whose[run], ...)
  end

  return Safe(run, ...)
end

local frame = CreateFrame("Frame")
local handlers = {}

function BN.On(event, run)
  Mark(run)

  if not handlers[event] then
    handlers[event] = {}
    frame:RegisterEvent(event)
  end

  handlers[event][#handlers[event] + 1] = run
end

-- The combat log. In a raid hundreds of lines come in a second, so everybody only gets the kinds that he has asked for, by the short way: run(time, kind, from, name, flags, to, name, flags, ...).
-- Without a kind he gets all of them.
local LOG = "COMBAT_LOG_EVENT_UNFILTERED"
local logs, every = {}, {}

function BN.Log(run, ...)
  Mark(run)

  if select("#", ...) == 0 then
    every[#every + 1] = run
  end

  for index = 1, select("#", ...) do
    local kind = select(index, ...)

    logs[kind] = logs[kind] or {}
    logs[kind][#logs[kind] + 1] = run
  end

  if not handlers[LOG] then
    handlers[LOG] = {}
    frame:RegisterEvent(LOG)
  end
end

-- whoever has asked for all of them doesn't want any more. BN.Log brings him back.
function BN.LogOff(run)
  for index = #every, 1, -1 do
    if every[index] == run then
      table.remove(every, index)
    end
  end
end

local function Tell(list, ...)
  if watch then
    for index = 1, #list do
      Run(list[index], ...)
    end

    return
  end

  for index = 1, #list do
    local ok, problem = pcall(list[index], ...)

    if not ok then
      Trouble(problem)
    end
  end
end

-- Before the login there are no settings yet, and the game sends some events that early, like the one about the keys (a player's report about the Tradesman Panel). Only these two are meant then.
local EARLY = { ADDON_LOADED = true, PLAYER_LOGIN = true }

frame:SetScript("OnEvent", function(_, event, ...)
  if not BN.opt and not EARLY[event] then
    return
  elseif event == LOG then
    local _, kind = ...

    if logs[kind] then
      Tell(logs[kind], ...)
    end

    if every[1] then
      Tell(every, ...)
    end

    return
  end

  for _, run in ipairs(handlers[event]) do
    Run(run, ...)
  end
end)

-- What starts when everything is loaded, in the order of the files
local starts = {}

function BN.Start(run)
  starts[#starts + 1] = run
end

-- Timers. The clock runs ten times a second, that's enough for everything but the hand.

local timers = {}
local ticks = {}
local since = 0

function BN.After(seconds, run)
  local timer = { at = GetTime() + seconds, run = run }

  timers[#timers + 1] = timer

  if watch then
    timer.file = watch.File()
  end

  return timer
end

-- run() every so many seconds
function BN.Every(seconds, run)
  Mark(run)
  ticks[#ticks + 1] = { every = seconds, at = 0, run = run }
end

local dirty = false
local due = {}                          -- the timers of one look whose time has come

local function Earlier(one, other)
  return one.at < other.at
end

frame:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed

  if since < 0.1 then
    return
  end

  since = 0

  local now, count = GetTime(), 0

  for index = #timers, 1, -1 do
    local timer = timers[index]

    if not timer.run then
      table.remove(timers, index)
    elseif timer.at <= now then
      table.remove(timers, index)
      count = count + 1
      due[count] = timer
    end
  end

  if count > 1 then
    table.sort(due, Earlier)
  end

  for index = 1, count do
    local timer = due[index]

    due[index] = nil

    if timer.run and watch then
      watch.Call(timer.run, timer.file)
    elseif timer.run then
      Safe(timer.run)
    end
  end

  if BN.ready then
    for _, tick in ipairs(ticks) do
      if now >= tick.at then
        tick.at = now + tick.every
        Run(tick.run)
      end
    end
  end

  if dirty then
    dirty = false
    Safe(BN.Refresh)
  end
end)

-- Something that the pointer or the window shows has changed. Both are drawn again at the next tick, however often this is called until then.
function BN.Changed()
  dirty = true
end

-- Strip.lua and Window.lua add themselves here
local views = {}

function BN.View(run)
  Mark(run)
  views[#views + 1] = run
end

function BN.Refresh()
  for _, run in ipairs(views) do
    Run(run)
  end
end

-- What gets saved

local function Under(parent, name)
  if type(parent[name]) ~= "table" then
    parent[name] = {}
  end

  return parent[name]
end

BN.Under = Under

local function Load()
  local fresh = type(DungeonLockoutCountdownDB) ~= "table"      -- nobody has ever had it on this account

  if fresh then
    DungeonLockoutCountdownDB = {}
  end

  local db = DungeonLockoutCountdownDB
  local who, realm = UnitName("player"), GetRealmName()
  local _, class = UnitClass("player")
  local key = who .. "-" .. realm
  local new, people = type(Under(db, "characters")[key]) ~= "table", {}
  local me = Under(db.characters, key)

  for _, one in pairs(db.characters) do
    people[#people + 1] = type(one) == "table" and one or nil
  end

  BN.db = db
  BN.opt = BN.Same.Open({ db = db, me = me, new = new, people = people })

  -- The map over the screen was too solid at first. Whoever hasn't touched that gets the new look.
  if not BN.opt.overnew then
    BN.opt.overalpha = BN.opt.overalpha == 60 and 30 or BN.opt.overalpha
    BN.opt.overnew = true
  end

  -- And it was small. The same for that, see Over.lua for the rest.
  if not BN.opt.overbig and BN.opt.oversize == 100 and BN.opt.overzoom == 100 and BN.opt.overshape == 1.33 then
    BN.opt.oversize, BN.opt.overzoom, BN.opt.overshape = nil, nil, nil
  end

  -- The same for contracts that pay less because of your level
  if not BN.opt.forty then
    BN.opt.outgrown = BN.opt.outgrown == 60 and 40 or BN.opt.outgrown
    BN.opt.forty = true
  end

  -- It used to wait for 4 seconds before it joined or left a dungeon. Whoever has chosen another number keeps it.
  if BN.opt.wait then
    BN.opt.pause, BN.opt.wait = BN.opt.pause or BN.opt.wait ~= 4 and tonumber(BN.opt.wait) or nil, nil
  end

  -- The same before it took an Echo, and that happens at once now
  if BN.opt.think then
    BN.opt.grace, BN.opt.think = BN.opt.grace or BN.opt.think ~= 4 and tonumber(BN.opt.think) or nil, nil
  end

  -- The first try asked before it took an Echo. Who was never asked gets what a new player gets.
  if BN.opt.asked == false then
    BN.opt.echoes = nil
  end

  BN.opt.asked = nil

  -- there were two ticks for auto target and the scan for bosses, one for below level 80 and one for 80
  if type(BN.opt.aim) == "boolean" or type(BN.opt.aimtop) == "boolean" then
    BN.opt.aimwhere = BN.opt.aimwhere or BN.opt.aimtop and "dungeons" or BN.opt.aim == false and "off" or "level"
    BN.opt.scanwhere = BN.opt.scanwhere or BN.opt.aimwhere
    BN.opt.aim, BN.opt.aimtop = nil, nil
  end

  -- MooQuest was off at first, and that was saved for everybody. Now it's on. Only who has had it on the screen and switched it off again keeps it off: the list of folded parts is there as soon as it has been drawn once.
  if not BN.opt.questson then
    if type(db.questfolds) ~= "table" then
      BN.opt.ownquests = nil
    end

    BN.opt.questson = true
  end

  -- The scan for rare creatures was on in 1.6.4, and that was saved for everybody. Now it's off until somebody switches it on. Nobody can tell who wanted it, so it goes off once for all of them.
  if not BN.opt.rareown then
    BN.opt.rarescan, BN.opt.rareown = nil, true
  end

  -- The dots of the minimap on the map over the screen were on up to 1.6.5, and with them Moophisto's minimap had no ground any more. So they go off once for all, too.
  if not BN.opt.dotsown then
    BN.opt.overdots, BN.opt.dotsown = nil, true
  end

  -- The bars had Moophisto's pictures up to 1.7, and that was saved for everybody. Now they begin with words. Whoever has chosen simple icons keeps those.
  if not BN.opt.wordsown then
    BN.opt.barlook, BN.opt.wordsown = BN.opt.barlook ~= "moo" and BN.opt.barlook or nil, true
  end

  -- The meter's bars stood there for the whole dungeon. Now they come with a fight and go with it (Moophisto's order, January 1, 2027). Who has said "Always" or "Never" keeps that.
  if not BN.opt.meterfight then
    BN.opt.meterbars = BN.opt.meterbars ~= "auto" and BN.opt.meterbars or nil
    BN.opt.meterfight = true
  end

  -- Talks with all characters were off up to 1.6.8, with a question in the first talk. Now they go by themselves (Moophisto's order, January 1, 2027). Whoever has said no to that question keeps the no.
  if not BN.opt.allown then
    if BN.opt.chatasked ~= true then
      BN.opt.chatall = nil
    end

    BN.opt.chatasked, BN.opt.allown = nil, true
  end

  -- In 2.0 the map key was the game's until somebody ticked it. Now it opens Moo's Map from the start (Moophisto's order, January 2, 2027). What was saved up to then only says what it was, not who wanted it.
  if not BN.opt.atlasown then
    BN.opt.atlaskey, BN.opt.atlasown = nil, true
  end

  -- Whoever installs it for the first time gets a bar with five headings instead of thirty words. Everybody else keeps what he has. Without this line the bar of a new player is the long one again.
  BN.opt.barheads = fresh or BN.opt.barheads

  for name, value in pairs(DEFAULTS) do
    if type(BN.opt[name]) ~= type(value) then
      BN.opt[name] = value
    end
  end

  Under(db, "boards")                   -- where a call board stands: "continent:x:y" -> { map, x, y, name }
  Under(db, "learned")                  -- where a contract went on: its number -> { { map, x, y }, ... }
  Under(db, "builds")                   -- your Echo builds, see Builds.lua
  Under(db, "paths")                    -- your skill trees, see Tree.lua
  Under(db, "trees")                    -- realm -> which of them your account follows there, and whether it's bought by itself
  Under(db, "places")                   -- where you've put the windows, and how big they are

  me.class = class
  Under(me, "steps")                    -- steps of the leveling guide that are done or skipped: name -> true or "skip"

  BN.me, BN.name, BN.class = me, who, class
end

BN.On("PLAYER_LOGOUT", function()
  BN.Same.Close()
end)

-- where a window was put: { x, y }, or its size. BN.SetPlace(name, nil) forgets it.
function BN.Place(name)
  return BN.db and BN.db.places[name]
end

function BN.SetPlace(name, value)
  BN.db.places[name] = value
end

BN.On("PLAYER_LOGIN", function()
  -- the small one that's only the timer with the Cowsino has nothing to do when the whole suite is there
  if BN.Idle and BN.Idle() then
    return
  end

  Load()
  BN.Till.Open()

  if type(DungeonLockoutCountdownDB.herd) ~= "table" then
    DungeonLockoutCountdownDB.herd = {}
  end

  MooHerd:Join(BN.LETTER, BN.TITLE, BN.RUNS, DungeonLockoutCountdownDB.herd, BN.PUBLIC)
  MooHerd.addons[BN.LETTER].other = BN.OTHER
  MooHerd:Note(BN.LETTER, BN.Notes)

  MooSkin.Set(BN.opt.light and "light" or "dark")

  for _, run in ipairs(starts) do
    Safe(run)
  end

  BN.ready = true
  BN.Changed()
end)

-- Numbers in words

-- A Torment the way it's written everywhere: "Normal" or "Torment XXX". From its level, 0 is Normal. The numbers are those of Ladder.lua, they go as far as the Torments do. BN.ROMAN is only for ranks of affixes.
function BN.TormentWord(level)
  return (level or 0) <= 0 and BN.Tongue("Normal") or BN.Speak("Torment %s", MooLadder.Roman(level))
end

-- the same from the server's tier, where 1 is Normal
function BN.TormentName(tier)
  return BN.TormentWord((tier or 1) - 1)
end

function BN.Number(number)
  local text = reverse(gsub(reverse(tostring(floor((number or 0) + 0.5))), "(%d%d%d)", "%1,"))

  text = gsub(gsub(text, "^,", ""), "^%-,", "-")

  -- the other languages write 12.400
  return BN.opt and BN.opt.lang ~= "en" and (gsub(text, ",", ".")) or text
end

-- 12,400 is "12.4k", and 1,680,000,000 is "1.68B", like Ebonhold writes it
function BN.Short(number)
  number = number or 0

  if number >= 1000000000 then
    return (gsub(gsub(format("%.2f", number / 1000000000), "0+$", ""), "%.$", "")) .. "B"
  elseif number >= 10000000 then
    return format("%dM", floor(number / 1000000 + 0.5))
  elseif number >= 1000000 then
    return (gsub(format("%.1fM", number / 1000000), "%.0M", "M"))
  elseif number >= 100000 then
    return format("%dk", floor(number / 1000 + 0.5))
  elseif number >= 10000 then
    return (gsub(format("%.1fk", number / 1000), "%.0k", "k"))
  end

  return BN.Number(number)
end

function BN.Plural(count, word, words)
  return format("%s %s", BN.Number(count), count == 1 and word or words or word .. "s")
end

-- 452 is "7:32"
function BN.Clock(seconds)
  seconds = max(0, floor(seconds + 0.5))

  if seconds >= 3600 then
    return format("%d:%02d:%02d", floor(seconds / 3600), floor(seconds / 60) % 60, seconds % 60)
  end

  return format("%d:%02d", floor(seconds / 60), seconds % 60)
end

-- a longer time in words: "3 h", "2 days"
function BN.Long(seconds)
  if seconds >= 172800 then
    return BN.Plural(floor(seconds / 86400), "day")
  elseif seconds >= 5400 then
    return format("%d h", floor(seconds / 3600 + 0.5))
  end

  return format("%d min", max(1, floor(seconds / 60 + 0.5)))
end

-- A name that can be compared: "The Deadmines" and "Deadmines" are the same. Only letters and digits stay.
function BN.Plain(name)
  local text = string.lower(tostring(name or ""))

  text = gsub(text, "^the ", "")

  return (gsub(text, "[^%w\128-\255]", ""))
end

-- the pattern for a text of the game with %s and %d in it
function BN.Pattern(text)
  local pattern = gsub(text, "([%(%)%.%[%]%*%+%-%?%^%$])", "%%%1")

  pattern = gsub(pattern, "%%%d%%%$s", "(.+)")
  pattern = gsub(pattern, "%%%d%%%$d", "(%%d+)")
  pattern = gsub(pattern, "%%s", "(.+)")
  pattern = gsub(pattern, "%%d", "(%%d+)")

  return "^" .. pattern .. "$"
end

function BN.Clamp(number, low, high)
  return max(low, min(high, number))
end

function BN.Copy(source)
  if type(source) ~= "table" then
    return source
  end

  local copy = {}

  for key, value in pairs(source) do
    copy[key] = BN.Copy(value)
  end

  return copy
end
