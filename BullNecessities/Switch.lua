-- Which modules are on, and whose window opens. A module that's off has no tab and no door, does nothing by itself, and whatever leads to it asks first whether it should come back. For some
-- windows this addon has one of its own in the place of Ebonhold's or the game's, and everybody can have the other one instead. The page with all of that is the first one in the settings.

local _, BN = ...

local Switch = {}

BN.Switch = Switch

-- what the ticks in the settings belong to: with its module off none of them does anything
local OF = {
  board = "routes", localquests = "routes", boardway = "routes", claim = "routes", raids = "routes", dungeons = "routes", other = "routes", once = "routes", again = "routes", outgrown = "routes",
  take = "level", travel = "level", home = "level", find = "level", possible = "level", pause = "level", boardtoo = "level", levels = "level", giveup = "level", quests = "level", ward = "level",
  outdoors = "level", grace = "tomes", keep = "tomes", tree = "tree",
  echoes = "tomes", talents = "tomes", swap = "tomes", tomes = "tomes", locks = "tomes", banish = "tomes", special = "tomes", tips = "tomes", got = "tomes", dice = "tomes", tally = "tomes",
  ownquests = "mooquest", ownechoes = "tomes", picks = "tomes", pickerwin = "tomes", pickspace = "tomes", rarest = "tomes",
  ownash = "tree", ownprestige = "tree",
  autosell = "belt", dust = "belt", belt = "belt", ownvendor = "belt", ownanvil = "belt", ownboard = "belt",
  portaltrip = "portal", portalbar = "portal", portalmap = "portal", bossbars = "bossmods", bosswarn = "bossmods", bosssound = "bossmods", bossboth = "bossmods", nodes = "farm", nodemap = "farm", nodemini = "farm", trackturns = "farm",
  chat = "chat", fishbar = "fishing",
  casinooffer = "casino", casinosound = "casino",
  petalong = "stable", ownstable = "stable",
  elvframes = "elv", mooalone = "mooui", combatglow = "mooui", feed = "meter", feedgot = "meter", feedheals = "meter", feednames = "meter",
  meteralone = "meter", fightlog = "meter", fightsend = "meter",
}

-- And these need another tick. A player's report: he had switched the first one for the call board off, which only counted for routes, and still got contracts for dungeons. Now that one is the main switch:
-- without it nothing is taken, turned in or given back by itself.
local NEEDS = { localquests = "board", boardway = "board", claim = "board", raids = "board", dungeons = "board", other = "board", once = "board", again = "board", outgrown = "board", boardtoo = "board", levels = "board", giveup = "board" }

-- These go on while their module rests, see Activity.lua: a contract that's done still pays, and the ones for a dungeon are still taken. Only whoever switches the module off himself is without them.
local GOES_ON = { board = true, claim = true, raids = true, dungeons = true, other = true, once = true, again = true, outgrown = true, levels = true, giveup = true, petalong = true, ownstable = true }

-- the modules that are addons of their own: the game only switches those when it loads the interface again
local FOLDERS = { ranks = "MooRanks", panel = "MoophistosTradesmanPanel" }

-- a page of another module
local PART = { crafts = "panel", money = "panel" }

-- The windows that take the place of others: { its page, what it is, whose the other one is, its option, what BN.Original calls that one, panel = it's one of the Tradesman Panel, tip }
Switch.WINDOWS = {
  { "echoes", "Echoes", "Ebonhold's", "ownechoes", "echoes", tip = "All that you have, with their buttons, and what your build still lacks. Or Ebonhold's window for Echoes." },
  { "ash", "Skill tree", "Ebonhold's", "ownash", "tree", tip = "The map with numbers, or Ebonhold's skill tree." },
  { "prestige", "Prestige", "Ebonhold's", "ownprestige", "prestige", tip = "What a prestige brings and what to do before, or Ebonhold's page for it." },
  { "stable", "Mounts and companions", "Ebonhold's", "ownstable", "mounts", tip = "Moo's Stable, with a picture of each and one button for those that you like, or Ebonhold's two pages for them." },
  { "moomog", "Looks of your gear", "Ebonhold's", "ownmog", "looks", tip = "Moomog, or Ebonhold's page for transmogrification." },
  { "anvil", "Affix forge", "Ebonhold's", "ownanvil", "anvil", tip = "A piece, an affix, one click. Or Ebonhold's window for the Enchanted Anvil." },
  { "board", "Call board", "Ebonhold's", "ownboard", "board", tip = "All contracts in one list with a button for each, or Ebonhold's window." },
  { "mooquest", "List of objectives", "Ebonhold's", "ownquests", tip = "What's to do, at the right of your screen: contracts, bosses, quests, with how far they are and what they pay. Or Ebonhold's list." },
  { "belt", "Rules for vendor and loot", "Ebonhold's", "belt", "rules", tip = "What the Toolbelt's button at the bottom of the screen opens: the page Toolbelt, or Ebonhold's two windows." },
  { "vendor", "Vendors", "The game's", "ownvendor", "vendor", tip = "Everything in one list with a search, or the game's window for vendors." },
  { "friends", "Friends and guild", "The game's", "ownfriends", "friends", tip = "What each of them plays, or the game's window." },
  { "house", "Auction house", "The game's", panel = true, tip = "What comes first at an auctioneer: Moophisto's Tradesman Panel, or the game's window. Each of them has a button that leads to the other one." },
  { "bag", "Banks", "The game's", panel = true, tip = "One bag with your bags and all banks in it, or the game's window and Ebonhold's two." },
  { "mail", "Mailbox", "The game's", panel = true, tip = "The page Mail of Moophisto's Tradesman Panel, or the game's window." },
}

local function Off()
  return BN.Under(BN.opt, "off")
end

-- the module that has the last word: a page of the panel is off with the panel
local function Whole(name)
  return PART[name] and Switch.Never(PART[name]) and PART[name] or name
end

-- has somebody switched it off himself? Then nothing but his own click brings it back.
function Switch.Never(name)
  local off = BN.opt and BN.opt.off

  return type(off) == "table" and (off[name] or PART[name] and off[PART[name]]) and true or false
end

-- May it be there? It is, or it only rests, and then it's back as soon as something opens it.
function Switch.May(name)
  return not Switch.Never(name)
end

-- is it there right now?
function Switch.On(name)
  return not Switch.Never(name) and not BN.Activity.Rests(name)
end

local function Works(option)
  return not OF[option] or (GOES_ON[option] and Switch.May or Switch.On)(OF[option])
end

-- does this addon do that by itself? option: one with a tick in the settings, see Core.lua
function BN.Does(option)
  return BN.opt[option] and Works(option) and (not NEEDS[option] or BN.opt[NEEDS[option]]) and true or false
end

-- can an option do anything, or is its module off, or the tick that it needs?
function Switch.Counts(option)
  return (not OF[option] or Switch.May(OF[option])) and (not NEEDS[option] or BN.opt[NEEDS[option]]) and true or false
end

-- the module that an option belongs to
function Switch.Of(option)
  return OF[option]
end

-- the folder of a module that's an addon of its own
function Switch.Folder(name)
  return FOLDERS[name]
end

-- its name, as the menu has it
function Switch.Title(name)
  for _, page in ipairs(BN.AllPages()) do
    if page.name == name then
      return BN.Tongue(page.title .. (page.second and " " .. page.second or ""))
    end
  end

  return name
end

-- is it an addon of its own that the game has to load or to leave out? Then the interface loads again.
local function Loads(name, on)
  local folder = FOLDERS[name]

  if not folder then
    return false
  end

  local there, _, _, _, _, reason = GetAddOnInfo(folder)

  return there ~= nil and reason ~= "MISSING" and (on and true or false) ~= (IsAddOnLoaded(folder) and true or false)
end

Switch.Loads = Loads

-- Can the game have it at all? Those that are addons of their own can be missing, and so can ElvUI.
function Switch.There(name)
  local folder = FOLDERS[PART[name] or name] or name == "elv" and "ElvUI"

  return not folder or GetAddOnInfo(folder) ~= nil and select(6, GetAddOnInfo(folder)) ~= "MISSING"
end

-- the game's own switch for it. It has one for each character, so this only does the one that you play, see below.
local function Turn(name, on)
  if on then
    EnableAddOn(FOLDERS[name])
  else
    DisableAddOn(FOLDERS[name])
  end

  BN.Under(BN.me, "disabled")[name] = not on or nil
end

function Switch.Set(name, on)
  if on and Switch.On(name) or not on and Switch.Never(name) then
    return
  elseif on and PART[name] then
    Switch.Set(PART[name], true)
  elseif not on and BN.Mode() == name then
    BN.SetMode(nil)
  end

  local before = Switch.Never(name)

  Off()[name] = not on or nil

  if on then
    BN.Activity.Wake(name)
  end

  -- whoever switches one on wants to see it, also when he learns it bit by bit
  if on then
    BN.School.Join(name)
  end

  if FOLDERS[name] and before == on then
    Turn(name, on)
  end

  if not on then
    BN.ClosePage(name)
  end

  BN.Modules.Fill()
  BN.LayoutDoors()
  BN.Changed()
end

-- on or off, with everything that somebody should know before. after: what comes then, when it's on
function Switch.Ask(name, on, after)
  name = on and Whole(name) or name

  local title, again = Switch.Title(name), Loads(name, on)
  local note = again and "\n\n" .. BN.Tongue("It's an addon of its own, so your interface loads again for that. That takes a few seconds.") or ""

  local function Run()
    Switch.Set(name, on)

    if again then
      ReloadUI()
    elseif after then
      after()
    end
  end

  if on then
    BN.UI.Ask({ "switchon", BN.Speak("%s is switched off", title) }, BN.Tongue("You've switched this module off in the settings. Should it come back?") .. note, "Switch it on", Run, "Leave it off")
  else
    BN.UI.Ask({ "switchoff", BN.Speak("Switch off %s?", title) },
      BN.Tongue("Its tab goes away, it does nothing by itself any more, and Ebonhold's own windows come back for it. What it knows stays. The settings bring it back, on their first page.") .. note,
      "Switch it off", Run, "Keep it")
  end
end

-- Is a module off that somebody wants something from? Then it asks whether it should come back, and run() comes after a Yes. One that only rests is back without a question.
function Switch.Blocks(name, run)
  if Switch.May(name) then
    BN.Activity.Wake(name)

    return false
  end

  Switch.Ask(name, true, run)

  return true
end

-- Whose window opens

local function Panel()
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Own) == "function" and type(panel.SetOwn) == "function" and panel or nil
end

-- the module that a window belongs to, when that one is off
function Switch.Missing(one)
  local module = one.panel and "panel" or OF[one[4]]

  return module and Switch.Never(module) and module or nil
end

-- is that one there to choose at all? The Tradesman Panel can be missing, or be an old one.
function Switch.Has(one)
  return not one.panel or Switch.Never("panel") or Panel() ~= nil
end

-- is it the one of this addon that opens?
function Switch.Own(one)
  if Switch.Missing(one) then
    return false
  elseif one.panel then
    return Panel() ~= nil and BN.Call(Panel().Own, one[1]) and true or false
  end

  return BN.opt[one[4]] and true or false
end

function Switch.SetOwn(one, on)
  if one.panel then
    BN.Call(Panel() and Panel().SetOwn, one[1], on)
  else
    BN.opt[one[4]] = on and true or false
  end

  BN.Changed()
end

-- all of them at once. Those of a module that's off stay as they are.
function Switch.SetAll(on)
  for _, one in ipairs(Switch.WINDOWS) do
    if Switch.Has(one) and not Switch.Missing(one) then
      Switch.SetOwn(one, on)
    end
  end
end

-- true, false, or nil when some are and others aren't
function Switch.All()
  local mine, theirs = 0, 0

  for _, one in ipairs(Switch.WINDOWS) do
    if Switch.Has(one) then
      if Switch.Own(one) then
        mine = mine + 1
      else
        theirs = theirs + 1
      end
    end
  end

  if theirs == 0 then
    return true
  elseif mine == 0 then
    return false
  end
end

-- the button "Ebonhold's window" on one of the pages: shows that one, and asks once whether it should always open. what: which one, when a page stands for several
function Switch.Theirs(page, what)
  for _, one in ipairs(Switch.WINDOWS) do
    if one[1] == page and one[5] then
      local asked = BN.Under(BN.db, "askedown")

      -- Moo's Stable takes the place of two of them
      BN.Original(what or page == "stable" and BN.Stable.Tab() or one[5])

      if BN.opt[one[4]] and not asked[page] then
        asked[page] = true
        BN.UI.Ask("Always this one?", one[3] == "Ebonhold's" and "Should Ebonhold's window for this open from now on, instead of Moophisto's? The first page of the settings has both, whenever you like."
          or "Should the game's window for this open from now on, instead of Moophisto's? The first page of the settings has both, whenever you like.", "Always this one", function()
          Switch.SetOwn(one, false)
        end, "Only this time")
      end

      return
    end
  end
end

-- The button "Stop": it ends what a module is doing right now, and the module stays on. It's in the head of every window, and small on the pointer.

local Halt = {}

BN.Halt = Halt

-- what the pointer can lead through, as a sentence wants it
local MODES = { routes = "Moo's Routes", level = "Moovelong", farm = "Moo's Farm", portal = "Moo's Portals", nodes = "the nodes", path = "the profession", zoo = "Moo's Zoo", lead = "the way" }

function Halt.Mode()
  return MODES[BN.Mode() or ""]
end

-- What each page can have going on, besides leading you. add(words, run, how): how = "says" when run() says so itself, "stays" when it's a tick that stays off then
local function Orbs(add)
  if BN.Swap.On() then
    add("swapping Echoes", function() BN.Swap.Stop() end, "says")
  end

  if BN.Grades.On() then
    add("upgrading Echoes", BN.Grades.Stop, "says")
  end
end

local function Affixes(add)
  -- the one that it's at is still finished, and then there's nothing left to stop
  local at, of = BN.Gear.Round()

  if at and at < of then
    add("putting affixes on your gear", BN.Gear.StopAll)
  end
end

local function Steps(add)
  if BN.Tree.Buys() then
    add("buying the skill tree", function() BN.Tree.Switch(false) end, "stays")
  end
end

local DOES = {
  echoes = Orbs, anvil = Affixes, tree = Steps, ash = Steps,
  tomes = function(add)
    Orbs(add)
    Affixes(add)

    if not BN.Build() then
      return
    end

    if BN.opt.swap then
      add("swapping by itself at level 80", function() BN.Swap.Switch(false) end, "stays")
    end

    if BN.MyOwn.Takes() then
      add("taking Echoes", function() BN.MyOwn.Take(false) end, "stays")
    end

    if BN.opt.talents then
      add("learning talents", function() BN.opt.talents = false end, "stays")
    end
  end,
  -- the dungeon finder also looks without Moovelong
  level = function(add)
    if BN.Finder.On() and BN.Mode() ~= "level" then
      add("looking for a dungeon", BN.Finder.Enough)
    end
  end,
  belt = function(add)
    if BN.Belt.SellsItself() and BN.Belt.Owns("vendor") then
      add("selling by itself", function() BN.Belt.SetSelling(false) end, "stays")
    end

    if BN.Belt.Looting() then
      add("auto loot", function() BN.Belt.SetLooting(false) end, "stays")
    end
  end,
  casino = function(add)
    if BN.Poker.Where() then
      add("poker, with what you have in this hand", BN.Poker.Leave)
    end

    if BN.Tables.Where() then
      add("the table with others, after this round", BN.Tables.Leave)
    end
  end,
  bossmods = function(add)
    local pull = BN.Fights.Pulling()

    if BN.Fights.Trying() then
      add("trying out the timers", function() BN.Fights.Try() end)
    end

    if pull and pull.who == UnitName("player") and pull.at > GetTime() then
      add("the countdown to the pull", function() BN.Fights.Pull(0) end)
    end
  end,
  fishing = function(add)
    if (not BN.Fishing.Taken or BN.Fishing.Taken()) and BN.Fishing.Weapons() and not InCombatLockdown() then
      add("fishing, and your weapons come back", BN.Fishing.Back)
    end
  end,
  meter = function(add)
    local test = BN.Meter.Test()

    if test and test.state ~= "done" then
      add("the damage test", BN.Meter.Stop)
    end
  end,
}

-- everything that a module is doing right now: { { words, run, how }, ... }
function Halt.List(name)
  local list = {}

  if name and BN.Mode() == name then
    list[1] = { Halt.Mode(), function() BN.SetMode(nil) end, "says" }
  end

  if DOES[name] then
    BN.Safe(DOES[name], function(...) list[#list + 1] = { ... } end)
  end

  return list
end

-- "Moo's Farm, taking Echoes", for the chat and for the tooltips. how: leaves out those
function Halt.Words(list, how)
  local words = {}

  for _, one in ipairs(list) do
    words[#words + 1] = (not how or one[3] ~= how) and BN.Tongue(one[1]) or nil
  end

  return table.concat(words, ", ")
end

function Halt.Run(list)
  local words, stays = Halt.Words(list, "says"), false

  for _, one in ipairs(list) do
    BN.Safe(one[2])
    stays = stays or one[3] == "stays"
  end

  if words ~= "" then
    BN.Say("Stopped: %s.", words)
  end

  if stays then
    BN.Say("That stays off. The settings have the ticks for it.")
  end

  BN.Changed()
end

-- What the pointer has to stop: the way that it shows, or else your orbs. Never a tick, because those aren't on the pointer.
function Halt.Way()
  local list = {}

  if BN.Mode() then
    list[1] = { Halt.Mode(), function() BN.SetMode(nil) end, "says" }
  end

  if BN.Finder.On() and BN.Mode() ~= "level" then
    list[#list + 1] = { "looking for a dungeon", BN.Finder.Enough }
  end

  return list
end

function Halt.Orbs()
  local list = {}

  Orbs(function(...) list[#list + 1] = { ... } end)

  return list
end

BN.Start(function()
  local disabled = BN.Under(BN.me, "disabled")

  -- The game keeps its list of addons for each character. So what you've chosen on one comes along to all others, and there it counts from the next login on.
  for name, folder in pairs(FOLDERS) do
    if Switch.May(name) then
      if disabled[name] then
        Turn(name, true)
      end
    elseif IsAddOnLoaded(folder) then
      if disabled[name] then
        -- somebody has switched it on again in the game's own list
        Off()[name], disabled[name] = nil, nil
      else
        Turn(name, false)
      end
    end
  end
end)
