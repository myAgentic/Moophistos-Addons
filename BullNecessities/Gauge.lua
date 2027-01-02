-- What does each module cost? (Moophisto's order, January 1, 2027.) The game counts memory for a whole addon and never for a part of it. So there are two kinds of numbers here, and the page says which is which:
-- what the game has counted, for each addon, and what each module's files weigh once they're loaded, which was measured outside of the game (Data/Weights.lua). How long each module works is timed in the game
-- itself, and only while the page is open: until then nothing of this runs.

local _, BN = ...

local Gauge = {}

BN.Gauge = Gauge

local max = math.max
local clock = debugprofilestop or function() return 0 end

-- which files belong to which module. What isn't in here is shared by all of them.
local FILES = {
  routes = "Board Rounds Routes Pools Wings PageRoutes ViewBoard Data/Spots",
  level = "Level Finder Healer Leave Ward Possible PageLevel Mint ViewMint Gem Lead Data/Levels",
  goals = "Today Checkup PageGoals ViewGoals ViewActivity Summit ViewSummit Data/Reach",
  school = "School Lessons PageSchool ViewLesson ViewLearn",
  tomes = "Discs Echoes Swap Grades Lasso Loads Locks Lives Affixes Drops Talents Glyphs Data/Glyphs Gear Builds Setups Skills Know Live Share TalentTrees ViewGear ViewGlyphs ViewPeek Wanted ViewAffix ViewGive ViewSkills PageTomes "
    .. "ViewGrades ViewLasso Quick ViewQuick Pitch ViewLoads PageEchoes PageAnvil ViewDrops Picker ViewPicker MyOwn ViewMyOwn Got Dice Data/Sets",
  tree = "Tree Chosen Limbs Regrow PageTree ViewLimbs AshMap PageAsh PagePrestige Takings ViewCalc Data/Trees",
  web = "PageWeb Heard Far",
  meter = "Meter Results Logs Feed MeterBars PageMeter",
  maker = "Macros Maker ViewMaker",
  mooui = "UiCore UiLooks UiStyles UiUnits UiFeats UiBars UiLine UiMove UiOwn UiRoom UiMarket PageUi",
  elv = "Elv PageElv",
  path = "Path PagePath Data/Paths Data/Crafts Data/Wanted",
  fishing = "Fishing FishBar PageFishing",
  farm = "Farm PageFarm Hordes Nodes Tracks NodeMini NodeTrip OverNodes PageNodes Data/Farms Data/Hordes Data/Nodes",
  herdbook = "Herdbook PageHerdbook Data/Creatures Data/People",
  belt = "Belt Dust Dusting Grinding Tools PageBelt PageVendor Instead ViewDusting ViewGrinding",
  chat = "Chat HerdChat Later Invite NameMenu NameTip Spelling Emotes Emojis ChatCopy PageChat ChatGame HerdLog BullMark Coords Data/Spelling",
  casino = "TourCasino Till Twin Casino Doll Wardrobe Moves Floor Tokens Riches Scores Guests Felt ViewTalk Feel Cards Roulette Blackjack Craps Slots Poker PokerCows PokerTable Tables TableGames ViewFloor ViewRoulette "
    .. "ViewBlackjack ViewCraps ViewSlots ViewPoker ViewTables ViewWardrobe ViewRiches ViewTab PageCasino Data/Samurai Data/Fall Data/Dice Data/Craps Data/Dolls Data/Floor",
  medals = "Medals Circle PageMedals Feats",
  stable = "Stable PageStable Looks PageMoomog",
  moodex = "Moodex PageMoodex Data/Mounts",
  atlas = "Atlas Folders PageAtlas",
  zoo = "Zoo PageZoo Data/Pets",
  mooquest = "QuestList QuestBar PageQuest",
  portal = "Portals PagePortals PortalBar Pins",
  raids = "Raids PageRaids Siege PageSiege Data/Leaders",
  bossmods = "Fights BossBars PageFights Data/Fights",
  over = "Over ViewOver OverPlaces MapBug Halls Data/Rooms Data/Mini",
  words = "Data/Words",
}

-- rows that aren't modules
Gauge.OTHERS = {
  over = { "Map over the screen", 8 },
  words = { "French, German and Spanish", 12 },
  shared = { "Core, for all modules", 27 },
}

local of = {}

for name, files in pairs(FILES) do
  for file in string.gmatch(files, "%S+") do
    of[file] = name
  end
end

-- the module that a file belongs to
function Gauge.Of(file)
  return file and of[file] or "shared"
end

-- for tests/weigh.py
function Gauge.Files()
  return of
end

-- Memory

local OURS = { "MoophistosTradesmanPanel", "FrostveilFinder", "MooRanks", "DungeonLockoutCountdown" }
local FOLDER = { panel = "MoophistosTradesmanPanel", ranks = "MooRanks" }
local counted                           -- { suite, ours = the other ones of Moophisto, all, list = { { name, KB }, ... }, by = folder -> KB }

-- The game's own numbers. tidy: throws away first what nobody needs any more, or else that's counted along. Both take a short moment, so it's only done when the page opens and on a click.
function Gauge.Count(tidy)
  if tidy then
    collectgarbage("collect")
  end

  UpdateAddOnMemoryUsage()

  local sum = { suite = 0, ours = 0, all = 0, list = {}, by = {}, tidy = tidy }

  for index = 1, GetNumAddOns() do
    local name = GetAddOnInfo(index)
    local size = IsAddOnLoaded(index) and GetAddOnMemoryUsage(index) or 0

    if size > 0 then
      sum.by[name] = size
      sum.all = sum.all + size
      sum.list[#sum.list + 1] = { name, size }
    end
  end

  sum.suite = sum.by.BullNecessities or 0

  for _, name in ipairs(OURS) do
    sum.ours = sum.ours + (sum.by[name] or 0)
  end

  table.sort(sum.list, function(one, other) return one[2] > other[2] end)
  counted = sum
end

function Gauge.Counted()
  return counted
end

-- what a module needs: KB, and whether the game has counted that. nil when nobody knows.
function Gauge.Weight(name)
  if FOLDER[name] then
    local size = counted and counted.by[FOLDER[name]]

    return size, size ~= nil
  end

  return BN.WEIGHTS[name], false
end

function Gauge.Folder(name)
  return FOLDER[name]
end

-- Work. Everything that the clock, the game's events and other pieces of this addon call is timed. What runs inside of something else counts for the one that it belongs to, not for both.

local work = {}                         -- module -> { ms, longest, KB }
local began                             -- since when it's timed, nil when it isn't
local file, kids, kept = {}, {}, {}     -- for each level: whose work, and what has been counted inside of it
local deep = 0

local function Add(name, spent, made)
  local one = work[name]

  if not one then
    one = { 0, 0, 0 }
    work[name] = one
  end

  one[1] = one[1] + spent
  one[2] = max(one[2], spent)
  one[3] = one[3] + made
end

local watch = {}

function watch.Call(run, whose, ...)
  deep = deep + 1

  local level = deep

  file[level], kids[level], kept[level] = whose or file[level - 1] or false, 0, 0

  local size, at = collectgarbage("count"), clock()
  local ok = BN.Plainly(run, ...)
  -- another addon may have set the game's clock back, and the game may have tidied up meanwhile
  local spent, made = max(0, clock() - at), max(0, collectgarbage("count") - size)

  deep = level - 1

  if began then
    Add(Gauge.Of(file[level] or nil), max(0, spent - kids[level]), max(0, made - kept[level]))
  end

  if deep > 0 then
    kids[deep], kept[deep] = kids[deep] + spent, kept[deep] + made
  end

  return ok
end

function watch.File()
  return deep > 0 and file[deep] or nil
end

function Gauge.Anew()
  wipe(work)
  began = GetTime()
end

function Gauge.Watch(on)
  if on == (began ~= nil) then
    return
  elseif on then
    Gauge.Anew()
    BN.SetWatch(watch)
  else
    began, deep = nil, 0
    wipe(work)
    BN.SetWatch(nil)
  end
end

function Gauge.On()
  return began ~= nil
end

-- seconds that it's been timed
function Gauge.Since()
  return began and GetTime() - began or 0
end

-- ms in each second, the longest piece of work in ms, and KB of new memory in each second
function Gauge.Work(name)
  local one, since = work[name], max(1, Gauge.Since())

  if not one then
    return 0, 0, 0
  end

  return one[1] / since, one[2], one[3] / since
end

-- how it stands with a module: "never", "rests", "always", or "on"
function Gauge.State(name)
  if BN.Switch.Never(name) then
    return "never"
  elseif BN.Activity.Rests(name) then
    return "rests"
  end

  return BN.Activity.Can(name) and BN.Activity.Always(name) and "always" or "on"
end
