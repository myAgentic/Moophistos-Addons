-- The Spirit Healer's death contracts. A living player who talks to a Spirit Healer gets a list: kill 50 creatures in a zone, or every boss of
-- a dungeon. Each one that you finish makes the bonus of this run bigger, up to 400%, and an offering at a healer pays the run out with it.
-- You can have one at a time, and each one once a run. When you die the bonus is gone.

local _, BN = ...

local max, min = math.max, math.min
local format = string.format

local TOP = 400                         -- percent: more than that isn't paid
local FROM, NEWS = 15, 2                -- the first level with contracts, and after how many more it's worth another look

local Healer = {}

BN.Healer = Healer
BN.TOP_BONUS = TOP

local seen                              -- Ebonhold's list, to notice a new one
local windows = {}
local wasOpen, openAt, told = false, 0, true  -- told: the list of this visit has come

local function Book()
  local book = BN.Part("Contracts")

  return type(book) == "table" and type(book.list) == "table" and book or nil
end

function Healer.Ready()
  local book = Book()

  return book ~= nil and book.received and true or false
end

-- the bonus of this run in percent, how many offerings are left this week, and the ashes that wait for one
function Healer.Bonus()
  local book = Book()

  return book and tonumber(book.gauge) or 0
end

function Healer.Offerings()
  local book = Book()

  return book and max(0, (tonumber(book.max) or 0) - (tonumber(book.used) or 0)) or 0, book and tonumber(book.ashes) or 0
end

function Healer.Ask()
  local book = Book()

  if book then
    BN.Call(book.Request)
  end
end

-- Away from a healer the server may only name the contract that you've taken and those that are done. Then the rest is from your last visit, that's
-- what BN.me.offers is: { level = your level then, list = what could be taken }. And what has come since then is from Pools.lua.
local both, bothFrom, bothWith, bothAt
local gone = false                      -- is something of your last visit too low by now, so that he may not have it any more?

function Healer.List()
  local book, offers = Book(), BN.me.offers
  local list = book and book.list or {}

  if not book or not offers then
    return list
  elseif bothFrom == list and bothWith == offers and bothAt == UnitLevel("player") then
    return both
  end

  local known = {}

  both, bothFrom, bothWith, bothAt, gone = {}, list, offers, UnitLevel("player"), false

  for _, one in ipairs(list) do
    if one.state == 0 then
      -- it does name all of them
      both = list
      return list
    end

    known[one.key], known[Healer.PoolOf(one)] = true, true
    both[#both + 1] = one
  end

  for _, one in ipairs(offers.list) do
    if not known[one.key] then
      known[Healer.PoolOf(one)] = true

      if offers.level == bothAt or Healer.Offered(one) then
        both[#both + 1] = one
      else
        gone = true
      end
    end
  end

  for _, one in ipairs(Healer.Opened(offers.level or 0, known)) do
    both[#both + 1] = one
  end

  return both
end

local function Shown()
  local frame = _G.EbonholdContractsFrame

  return frame and frame:IsShown() and true or false
end

-- is the healer's window open?
function Healer.Open()
  return Shown() or UnitName("npc") == "Spirit Healer"
end

-- keeps what the healer has for you right now
local function Keep()
  local book = Book()
  local list = {}

  for _, one in ipairs(book and book.list or {}) do
    Healer.Learn(one)

    if one.state == 0 then
      list[#list + 1] = { key = one.key, kind = one.kind, state = 0, torment = one.torment, level80 = one.level80, required = one.required, progress = 0, bonus = one.bonus,
        name = one.name, title = one.title, mapId = one.mapId, zoneId = one.zoneId, level = one.level, levelMax = one.levelMax, duration = one.duration }
    end
  end

  BN.me.offers = { level = UnitLevel("player"), list = list }
end

-- Is it worth a visit, because he may have contracts that we don't know of? He has some from level 15 on, and others every few levels. When those of
-- your last visit are too low by now, too: nobody knows for sure that he doesn't have them any more.
function Healer.Unseen()
  local book, offers, level = Book(), BN.me.offers, UnitLevel("player")

  if not book or level < FROM then
    return false
  end

  for _, one in ipairs(book.list) do
    if one.state == 0 then
      return false
    end
  end

  return not offers or level < offers.level or level >= offers.level + NEWS or gone and level > offers.level or level >= 80 and offers.level < 80
end

-- not now: he's asked again a few levels later
function Healer.Pass()
  BN.me.offers = { level = UnitLevel("player"), list = {} }
end

function Healer.Taken()
  for _, one in ipairs(Healer.List()) do
    if one.state == 1 then
      return one
    end
  end
end

-- past its level nothing counts any more
function Healer.Outgrown(one)
  return (one.levelMax or 0) > 0 and UnitLevel("player") > one.levelMax
end

-- seconds left, or nil when it hasn't begun
function Healer.TimeLeft(one)
  return one.endsAt and max(0, one.endsAt - GetTime()) or nil
end

-- your Torment, 0 is Normal. nil while Ebonhold hasn't said it.
function Healer.Torment()
  local service = BN.Part("HardmodeService")
  local tier = type(service) == "table" and tonumber((BN.Call(service.GetCurrentDifficulty)))

  return tier and max(0, tier - 1) or nil
end

-- the dungeon that a contract is about: { map, name, x, y, ... }
function Healer.Dungeon(one)
  local dungeon = one.kind == 2 and BN.Dungeon(one.mapId, one.name) or nil

  -- "Scarlet Monastery - Cathedral" is only that part of it
  return dungeon and (BN.WingIn((one.name or "") .. " " .. (one.title or ""), dungeon, true) or dungeon)
end

-- What isn't for everybody: { its name in the settings, its name, why, a shorter name for its tick, and how wide that is }. Only with the tick for it, or when you choose one yourself.
Healer.EXTRAS = {
  { "northrend", "Northrend", "The harder Northrend dungeons are set to heroic here, whatever your level. Everything in there hits a lot harder.", nil, 76 },
  { "outland", "Outland", "Outland's dungeons hit harder than others for your level.", nil, 70 },
  { "gnomeregan", "Gnomeregan", "Most people don't like Gnomeregan: it's long and easy to get lost in.", nil, 88 },
  { "deeps", "Blackfathom Deeps", "The guide leaves Blackfathom Deeps out.", "Blackfathom", 88 },
}

local WHY = {}

for _, extra in ipairs(Healer.EXTRAS) do
  WHY[extra[1]] = extra[3]
end

local ONE = { [90] = "gnomeregan", [48] = "deeps" }
local AGE = { "outland", "northrend" }
local EASY = { [109] = "Easier and quicker than Maraudon." }
local FIRST, FIRST_TIL = 36, 19         -- the guide begins with the Deadmines, up to this level a healer has the contract for them
local THEN, THEN_TIL = 33, 40           -- and goes on with Stranglethorn Vale, that's the number of its area
local GEM = 500                         -- the Sunken Temple goes before all others while its best quest is open, see Gem.lua
local LATER = 1e-6                      -- what isn't taken unless you choose it
local FINDER, WALK = 15, 3000           -- below this level no dungeons, and no contract that's more yards away than this
local SOON, FULL = 1, 0.8               -- so many levels before its end a contract comes first if two bring the same, and not when your last level is that full
local HOUR = 60

-- the guide's own order, for two that bring the same
local function Planned(one)
  local level = UnitLevel("player")

  return one.kind == 2 and one.mapId == FIRST and level <= FIRST_TIL or one.kind == 1 and one.zoneId == THEN and level <= THEN_TIL
end

-- Which of the extras a contract is, and why it's one. A raid has no tick, because nobody does it alone on the way up.
function Healer.Extra(one)
  if one.kind ~= 2 then
    return nil
  end

  local dungeon = Healer.Dungeon(one)

  if not dungeon then
    return "raid", "A raid needs a group."
  end

  local name = ONE[dungeon.id] or AGE[dungeon.age]

  return name, WHY[name]
end

-- does it wait until you choose it yourself?
function Healer.OnlyIfChosen(one)
  local extra, why = Healer.Extra(one)

  return extra and not BN.opt[extra] and why or nil
end

-- What everybody should know before he goes there: the whole sentence, and one for where there's little room.
function Healer.Warning(one)
  local extra, why = Healer.Extra(one)

  if extra == "northrend" then
    return why, "Careful, it may be heroic here"
  elseif extra == "outland" then
    return why, "Careful, Outland hits hard"
  end
end

-- the same in two words, for a list
function Healer.Careful(one)
  local extra = Healer.Extra(one)

  return extra == "northrend" and "may be heroic" or extra == "outland" and "hits hard" or extra == "raid" and "needs a group" or Healer.Warning(one) and "careful" or nil
end

-- has this one been finished in this run?
function Healer.IsDone(key)
  for _, one in ipairs(Healer.List()) do
    if one.key == key then
      return one.state == 2
    end
  end

  return false
end

-- does it still wait for you, as far as we know?
function Healer.FirstWaits()
  for _, one in ipairs(Healer.List()) do
    if one.kind == 2 and one.mapId == FIRST and one.state == 2 then
      return false
    end
  end

  return UnitLevel("player") <= FIRST_TIL
end

-- At level 80 a contract only counts on its own Torment or a higher one. Says so when yours is too low.
function Healer.TooLow(one)
  return UnitLevel("player") >= 80 and (one.torment or 0) > (Healer.Torment() or 0) and "It only counts on " .. BN.TormentWord(one.torment) or nil
end

-- Can it be taken, and how good is it? Returns a number, higher is better, or nil and why not.
function Healer.Rate(one)
  local level = UnitLevel("player")

  if one.state == 2 then
    return nil, "done in this run"
  elseif Healer.Outgrown(one) then
    return nil, format("only up to level %d", one.levelMax)
  elseif Healer.TooLow(one) then
    return nil, "needs " .. BN.TormentWord(one.torment)
  elseif one.kind ~= 1 and one.kind ~= 2 then
    return nil, "another kind"
  elseif one.kind == 2 and level < FINDER then
    return nil, format("from level %d", FINDER)
  elseif one.kind == 1 then
    -- somebody without waystones can't go anywhere
    local zone = BN.ZoneByArea(one.zoneId)
    local spot = zone and (BN.Crowd(zone, level) or { map = zone.map, x = (zone.top + zone.bottom) / 2, y = (zone.left + zone.right) / 2 })
    local walk = spot and BN.Walk(spot)

    if spot and (not walk or level < FINDER and walk > WALK) then
      return nil, "no way there yet"
    end
  end

  -- The highest bonus comes first, that's the rule. All the rest only decides between two that bring the same.
  local bonus, tie, note = one.bonus or 0, 0, nil
  local dungeon = one.kind == 2 and Healer.Dungeon(one) or nil
  local left = Healer.LevelsLeft(one)
  local why = Healer.OnlyIfChosen(one)

  if BN.me.noContract and BN.me.noContract[one.key] then
    return bonus * LATER, why
  elseif why then
    return bonus * LATER, why
  elseif left == 0 and UnitXP("player") >= UnitXPMax("player") * FULL then
    return bonus * LATER, "You'd be too high for it before it's done."
  end

  if one.kind == 2 then
    local missing = BN.NotInFinder(dungeon)

    if missing and not BN.Walk(dungeon) then
      return nil, "no way there yet"
    end

    note = Healer.Warning(one) or missing or EASY[dungeon.id]
    tie = missing and -20 or EASY[dungeon.id] and 5 or 0

    -- one that's worth more than its bonus says
    if BN.Gem.For(dungeon) then
      bonus, note = bonus + GEM, "Do this one for the green gem in there!"
    elseif BN.Gem.Early(dungeon) then
      note = "At level 48 its green gem is worth a lot."
    elseif BN.Discs.For(dungeon) then
      note = note or "The quest of the discs at its end is worth a lot."
    end
  else
    local zone = BN.ZoneByArea(one.zoneId)
    local crowd = zone and BN.Crowd(zone, level)

    if not crowd then
      tie, note = -20, "I don't know a good place for it."
    else
      -- of two zones the one with more of them, or where they're back sooner
      tie = min(15, crowd.count * (crowd.back <= 120 and 1.8 or 1) / 12)

      if crowd.high > level + 2 and not (crowd.own and crowd.low <= level + 3) then
        tie, note = tie - 20, format("The creatures there go up to level %d.", crowd.high)
      end
    end

    -- at the top it's quicker out there than in a dungeon
    if level >= 80 and BN.opt.outdoors then
      bonus, note = bonus + 1000, note or "At level 80 that's quicker than a dungeon."
    end
  end

  if Planned(one) then
    tie = tie + 30
  elseif left and left <= SOON then
    tie, note = tie + 25 - left * 5, note or format("Only up to level %d.", one.levelMax)
  end

  -- the quicker one
  tie = tie + 10 * (1 - min(HOUR, (one.duration or 0) / 60) / HOUR)

  return bonus * 100 + max(0, min(99, tie + 40)), note
end

-- All that can be taken now, best first: { one, points, note }
function Healer.Choices()
  local list = {}

  for _, one in ipairs(Healer.List()) do
    local points, note = Healer.Rate(one)

    if points and one.state == 0 then
      list[#list + 1] = { one = one, points = points, note = note }
    end
  end

  table.sort(list, function(a, b)
    if a.points ~= b.points then
      return a.points > b.points
    end

    return a.one.key < b.one.key
  end)

  return list
end

-- the one that you want next: what you've chosen, or the best
function Healer.Next()
  local list = Healer.Choices()

  for _, item in ipairs(list) do
    if item.one.key == BN.me.chosen then
      return item.one, item.note, true
    end
  end

  if list[1] and list[1].points >= 1 then
    return list[1].one, list[1].note
  end
end

function Healer.Choose(one)
  BN.me.chosen = one and one.key or nil
  BN.Changed()
end

function Healer.Take(one)
  local book = Book()

  if book and one and not Healer.Taken() then
    BN.Call(book.Act, one.key, "accept")
    BN.After(0.4, Healer.Ask)
    return true
  end

  return false
end

function Healer.Give(one)
  local book = Book()

  if book and one then
    BN.Call(book.Act, one.key, "abandon")
    BN.After(1, Healer.Ask)
  end
end

-- "Kill 50 in Westfall" or "Clear The Deadmines"
-- short: "Clear SM Cathedral", where there's little room
function Healer.Name(one, short)
  if one.kind == 1 then
    return format("Kill %d in %s", one.required or 50, one.name)
  end

  local dungeon = Healer.Dungeon(one)

  -- a part of a dungeon with the same words everywhere
  return "Clear " .. (short and dungeon and dungeon.short or dungeon and dungeon.wing and dungeon.name or one.name)
end

-- does another contract still bring something? Each one counts once in a run, so one that's finished while the bonus is full is lost.
function Healer.Full()
  return Healer.Bonus() >= BN.TOP_BONUS
end

-- run(): the healer's window has opened
function Healer.OnOpen(run)
  windows[#windows + 1] = run
end

BN.Start(function()
  BN.Every(0.1, function()
    local book = Book()

    if not book then
      return
    end

    local open = Healer.Open()

    if open and not wasOpen then
      openAt, told = GetTime(), false
    end

    -- every message from the server makes a new list there
    local new = book.list ~= seen

    -- his window opens together with the list of what he has
    if open and book.received and (new or Shown() and not told) then
      Keep()
    end

    if new then
      seen = book.list
      BN.Changed()
    end

    if open and not told and (new or Shown() or GetTime() - openAt > 3) then
      told = true
      BN.After(0.1, function()
        for _, run in ipairs(windows) do
          BN.Safe(run)
        end
      end)
    end

    -- you've closed it: nothing is taken any more
    if wasOpen and not open then
      BN.StopSoon("contract")
    end

    wasOpen = open
  end)
  BN.After(8, function()
    if not Healer.Ready() then
      Healer.Ask()
    end
  end)
end)

BN.On("PLAYER_LEVEL_UP", function() BN.After(2, Healer.Ask) end)
BN.On("PLAYER_DEAD", function() BN.After(3, Healer.Ask) end)

-- Dungeons

local dungeons
local SHORT = { [619] = "Ahn'kahet", [560] = "Old Hillsbrad", [595] = "Old Stratholme" }

-- the name where there's little room
function BN.ShortName(dungeon)
  return dungeon.short or dungeon.name
end

-- From which level to which one the dungeon finder has a dungeon: the game itself knows that, and also when Ebonhold has changed it. Its names are
-- like "Scarlet Monastery - Graveyard". In a game that speaks another language the levels of our own list have to do.
local DUNGEON, MOST = 1, 400            -- the finder's number for normal dungeons, and up to where its list goes

local function FinderLevels(list)
  for id = 1, GetLFGDungeonInfo and MOST or 0 do
    local name, kind, low, high, _, _, _, _, _, _, hard = GetLFGDungeonInfo(id)

    if name and kind == DUNGEON and (hard or 0) == 0 and (low or 0) > 0 then
      local plain = BN.Plain(string.match(name, "^(.-) %- ") or name)

      for _, one in pairs(list) do
        for _, other in ipairs(one.names) do
          if other == plain then
            one.from, one.til = min(one.from or low, low), max(one.til or 0, high or 0)
            break
          end
        end
      end
    end
  end

  -- the parts of a dungeon have numbers of their own, whatever language the game has
  local english = string.sub(GetLocale(), 1, 2) == "en"

  for _, one in pairs(list) do
    for _, wing in ipairs(GetLFGDungeonInfo and BN.Wings(one) or {}) do
      local name, kind, low, high = GetLFGDungeonInfo(wing.number)

      if kind == DUNGEON and (low or 0) > 0 and (not english or BN.WingIn(name, one, true) == wing) then
        wing.from, wing.til = low, high
      end
    end
  end
end

-- why the dungeon finder can't bring you there at your level, or nil when it can: by the levels of the dungeon alone
function BN.NotAtLevel(dungeon)
  local level = UnitLevel("player")
  local from, til = dungeon.from or dungeon.level or 0, dungeon.til or 0

  if level < from then
    return format("The dungeon finder only has it from level %d on.", from)
  elseif til > 0 and level > til then
    return format("The dungeon finder only has it up to level %d.", til)
  end
end

-- The same, and the server has the last word: at 59 the random dungeon is one of Outland, so Stratholme never comes up, whatever its levels say. Looking for it would go on forever.
function BN.NotInFinder(dungeon)
  return BN.NotAtLevel(dungeon) or BN.Possible.Never(dungeon) and "At your level the dungeon finder never picks it." or nil
end

function BN.Dungeons()
  if not dungeons then
    dungeons = {}

    for map, one in pairs(BN.DUNGEONS) do
      local names = { BN.Plain(one[1]) }

      for name in string.gmatch(one[2], "[^|]+") do
        names[#names + 1] = BN.Plain(name)
      end

      dungeons[map] = { id = map, name = one[1], names = names, map = one[3], x = one[4], y = one[5], level = one[6], age = one[7], hint = one[8], short = SHORT[map], stone = BN.GATES[map] }
    end

    FinderLevels(dungeons)
  end

  return dungeons
end

-- a dungeon by the number of its map, or by its name
function BN.Dungeon(map, name)
  local list = BN.Dungeons()

  if list[map or 0] then
    return list[map]
  end

  local plain = BN.Plain(name)

  for _, one in pairs(plain ~= "" and list or {}) do
    for _, other in ipairs(one.names) do
      if other == plain then
        return one
      end
    end
  end

  -- "Scarlet Monastery - Library"
  local first = string.match(name or "", "^(.-) %- ")

  return first and BN.Dungeon(nil, first) or nil
end

-- In a game that speaks another language the names are others. You say once which one it is, or that it's not the one that you want.
function BN.NameDungeon(name, id, right)
  if right then
    BN.Under(BN.db, "dungeonNames")[name] = id
  else
    BN.Under(BN.Under(BN.db, "notDungeon"), name)[id] = true
  end
end

function BN.NotDungeon(name, id)
  local others = BN.db.notDungeon and BN.db.notDungeon[name]

  return others ~= nil and others[id] or false
end

-- The dungeon that you're in, or nil. This client only says its name, and its map and its zone don't always have the same one.
function BN.InDungeon()
  local inside, kind = IsInInstance()

  if not inside or kind ~= "party" then
    return nil
  end

  local name = GetInstanceInfo()
  -- the server says it in English, whatever language the game has
  local one = BN.Dungeon(BN.db.dungeonNames and BN.db.dungeonNames[name or ""], name) or BN.Dungeon(nil, GetRealZoneText()) or BN.Dungeon(nil, (BN.BossList()))

  return one and (BN.WingHere(one) or one) or { name = name or GetRealZoneText() or "?", names = {} }
end
