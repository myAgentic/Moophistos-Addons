-- MooQuest: what's still to do, for everything that one does on Ebonhold (Moophisto's wish, December 31): the bosses of the dungeon that you're in, the Spirit Healer's contract, the call board's contracts for the zone,
-- for professions, dungeons, raids and events, the game's own quests and the achievements that somebody follows. This file makes the list, QuestBar.lua shows it on the screen, and PageQuest.lua has its choices.
--
-- Whatever is known about a thing stands with it: how far it is, how often it can still be done today, what it pays, where the nearest place is, and how long it takes at the pace of the last minutes.

local _, BN = ...

local abs, ceil, floor, max = math.abs, math.ceil, math.floor, math.max
local find, format, lower, match = string.find, string.format, string.lower, string.match

local SPAN, LATE, LEAST = 300, 100, 3   -- the pace: counts of the last so many seconds, the last one not longer ago than that, and at least so many
local MOST = 12                         -- so many counts are remembered
local FROM = 15                         -- Spirit Healers have contracts from this level on
local JOURNEY, TIL = 610010, 610016     -- Ebonhold's own row of quests for level 80 is always there, and first
local TOP = 80
local CRITERIA = 5                      -- so many open parts of an achievement

local Quests = {}

BN.MooQuest = Quests

-- what kind of thing it is -> its sign in Flat.tga
Quests.SIGNS = { kill = 49, bounty = 50, gather = 51, talk = 52, boss = 49, gate = 53, healer = 54, quest = 55, done = 56, any = 57, craft = 12, event = 9, raid = 28, torment = 14, medal = 34 }

-- None of them has a golden color: that's for what comes next.
-- { key, title, red, green, blue, sign, option, what it is }
Quests.SECTIONS = {
  { "place", "This dungeon", 0.95, 0.55, 0.5, 53, "questplace", "The bosses that are left where you are, what it pays when all are dead, and the contracts that count in there." },
  { "healer", "Spirit Healer", 0.46, 0.84, 0.78, 54, "questhealer", "The contract that brings your bonus, how high that is, and how long it still counts. Without one: how far the next healer is." },
  { "board", "Call board", 0.5, 0.7, 1, 17, "questboard", "Contracts out in the world. Those of the zone where you are come first, the others have one line for each zone." },
  { "event", "Events", 0.62, 0.86, 1, 9, "questevent", "Contracts of an event, like Frostveil." },
  { "craft", "Professions", 0.84, 0.66, 0.5, 12, "questcraft", "Contracts for your professions." },
  { "inside", "Dungeons and raids", 0.76, 0.64, 0.98, 28, "questinside", "Contracts that count in a dungeon or a raid, while you aren't in the right one." },
  { "other", "Anywhere", 0.72, 0.82, 0.56, 57, "questother", "What the call board has on its page \"Other\", and contracts for a Torment." },
  { "quest", "Quests", 0.88, 0.86, 0.8, 55, "questlog", "The game's own quests that you're watching, and Ebonhold's for level 80." },
  { "medal", "Achievements", 0.92, 0.66, 0.78, 34, "questmedal", "The achievements that you're following." },
}

local pace = {}                         -- "13204:Clattering Scorpid" -> { { when, how many }, ... }
local flash = {}                        -- number of a quest -> when something of it was counted last

Quests.flash = flash

BN.OnProgress(function(quest, part, before)
  local key = format("%d:%s", quest.id, part.name)
  local list = pace[key] or {}

  pace[key], flash[quest.id] = list, GetTime()
  list[#list + 1] = { GetTime(), max(1, (part.have or 1) - before) }

  if #list > MOST then
    table.remove(list, 1)
  end
end)

-- Seconds until a part is done, at the pace of the last minutes. nil when nobody can say.
function Quests.Time(id, part)
  local list, now = pace[format("%d:%s", id, part.name)], GetTime()

  if not list or not part.need or part.done then
    return nil
  end

  local first, count, times = nil, 0, 0

  for _, one in ipairs(list) do
    if now - one[1] <= SPAN then
      -- the first one only says when it began
      count, times, first = first and count + one[2] or 0, times + 1, first or one[1]
    end
  end

  if times < LEAST or now - list[#list][1] > LATE or now <= first or count <= 0 then
    return nil
  end

  return (part.need - (part.have or 0)) * (now - first) / count
end

-- "Culling: Clattering Scorpid" is about Clattering Scorpid
local function Short(title)
  return match(title or "", "^%a+: (.+)$") or title or "?"
end

Quests.Short = Short

local function Kind(quest, one)
  local part, title = quest.parts[1], lower(quest.title)

  if one and one.category == 4 then
    return "craft"
  elseif find(title, "^bounty") or find(title, "^wanted") or find(title, "^hunt") then
    return "bounty"
  elseif part and part.kill then
    return "kill"
  elseif part and part.kind == "item" then
    return "gather"
  elseif not part or find(lower(part.text), "speak") or find(lower(part.text), "talk") then
    return "talk"
  end

  return "quest"
end

-- which section a quest of the log belongs to
local function Section(one, raid, dungeon)
  local category = one and one.category

  if not one then
    return "quest"
  elseif category == 4 then
    return "craft"
  elseif category == 1 or category == 2 then
    return (raid and BN.Raids.About(one, raid) or dungeon and (BN.Level.About(one, dungeon) or BN.WantsBoss(one))) and "place" or "inside"
  elseif category == 3 then
    return "board"
  elseif category == 8 then
    return "event"
  end

  return "other"
end

-- the quests that Ebonhold's own list has
local function Theirs()
  local saved = type(ProjectEbonholdDB) == "table" and ProjectEbonholdDB.questTracker

  return type(saved) == "table" and type(saved.watchedQuests) == "table" and saved.watchedQuests or nil
end

local function Journey(id)
  return id >= JOURNEY and id <= TIL
end

-- Is a quest of the game's own watched? The game's list only holds a few, and Ebonhold has one of its own.
function Quests.Watched(quest)
  return Journey(quest.id) or Theirs() ~= nil and Theirs()[quest.id] and true or IsQuestWatched(quest.index) and true or false
end

function Quests.Watch(id, on)
  local quest = BN.Quest(id)

  if quest then
    if on then
      AddQuestWatch(quest.index)
    else
      RemoveQuestWatch(quest.index)
    end

    if Theirs() then
      Theirs()[id] = on or nil
    end

    BN.Changed()
  end
end

-- the ones with a clock: number in the quest log -> when it runs out
local function Clocks()
  local list = {}

  for index, seconds in ipairs({ GetQuestTimers() }) do
    local quest = GetQuestIndexForTimer(index)

    if quest and tonumber(seconds) then
      list[quest] = GetTime() + seconds
    end
  end

  return list
end

local function Row(quest, one, clocks)
  local row = { key = "q" .. quest.id, id = quest.id, quest = quest, one = one, done = quest.done, failed = quest.failed, kind = Kind(quest, one), parts = quest.parts, til = clocks[quest.index],
    first = Journey(quest.id) }

  for _, part in ipairs(quest.parts) do
    row.part = row.part or not part.done and part or nil
  end

  -- one thing to do takes one line, and with several each has its own below the title
  local only = #quest.parts == 1 and quest.parts[1] or nil

  if only and only.need and only.need > 1 then
    row.title, row.have, row.need = only.name, only.have or 0, only.need
  else
    row.title = Short(quest.title)

    -- "Caliph Scorpidsting" with "Caliph Scorpidsting slain: 0/1" below it says it twice
    if #quest.parts > 0 and not quest.done and not quest.failed and not (only and (BN.Mentions(row.title, only.name) or one and BN.Mentions(only.name, row.title))) then
      row.lines = quest.parts
    end
  end

  if one then
    row.zone, row.ashes, row.tally, row.left = BN.Routes.ZoneOf(one), one.ashes or 0, ((one.max or 1) > 1 or one.cadence == 0 or one.cadence == 1) and (one.max or 1) or nil, BN.Left(one)
    row.again = Quests.Again(one)
  elseif find(lower(quest.title .. (row.part and row.part.text or "")), "spirit healer", 1, true) then
    row.healer = true
  end

  return row
end

-- What comes only once a day or once a week: how long it takes until it's there again.

-- "4d 6h", "5h 12m", "9 min", and brief "4d", "5h"
function Quests.Until(seconds, brief)
  local minutes = max(1, ceil(seconds / 60))

  if brief and minutes >= 60 then
    return minutes >= 1440 and BN.Speak("%dd", floor(minutes / 1440)) or BN.Speak("%dh", floor(minutes / 60))
  end

  if minutes >= 1440 then
    return BN.Speak("%dd %dh", floor(minutes / 1440), floor(minutes / 60) % 24)
  elseif minutes >= 60 then
    return BN.Speak("%dh %dm", floor(minutes / 60), minutes % 60)
  end

  return BN.Speak("%d min", minutes)
end

-- seconds until the loot and the shards of a raid are there again
function Quests.Weekly()
  return BN.Week.Reset() - time()
end

-- seconds until a contract counts from zero again. nil for one that only works once, and as long as the board hasn't said it.
function Quests.Again(one)
  local daily, weekly = BN.Resets()
  local left = one.cadence == 0 and daily or one.cadence == 1 and weekly or 0

  return left > 0 and left or nil
end

-- where you are, out in the world and in a dungeon
local function Here()
  if IsInInstance() then
    local north, west = BN.Over.World()

    return north, west, "inside"
  end

  local x, y, _, map = BN.Here()

  return x, y, map
end

Quests.Here = Here

-- Where the door of the dungeon or the raid is that a contract is about. nil when it's about any of them, or when nobody knows.
local doors = {}

function Quests.Door(one)
  if doors[one.questId] == nil then
    local best

    for _, dungeon in pairs(BN.Dungeons()) do
      if dungeon.x and BN.Level.About(one, dungeon) and (not best or dungeon.id < best.id) then
        best = dungeon
      end
    end

    for id, raid in pairs(best and {} or BN.RAIDS) do
      if raid[3] and BN.Mentions(format("%s %s", one.title or "", one.objectives or ""), raid[1]) then
        best = { id = id, name = raid[1], map = raid[2], x = raid[3], y = raid[4] }
      end
    end

    doors[one.questId] = best or false
  end

  return doors[one.questId] or nil
end

-- The nearest place for a row, and how many yards away it is. Only on this continent, and only when somebody knows one.
function Quests.Near(row, x, y, map)
  local best, far

  if not x or row.done then
    return nil
  elseif row.boss then
    local north, west = BN.Over.Place(row.title)

    if north and map == "inside" then
      best = { map = map, x = north, y = west }

      return best, BN.Yards(x, y, north, west)
    end

    return nil
  elseif map == "inside" then
    return nil
  elseif row.healer or row.kind == "healer" and not row.spot and not row.ground then
    return BN.HealerNear(map, x, y)
  elseif row.spot then
    return row.spot.map == map and row.spot.x and row.spot or nil, row.spot.map == map and row.spot.x and BN.Yards(x, y, row.spot.x, row.spot.y) or nil
  elseif not row.one or not row.zone or row.zone.map ~= map or row.one.category ~= 3 then
    return nil
  end

  for line, part in ipairs(#row.parts > 0 and row.parts or { { name = "" } }) do
    if not part.done then
      for _, spot in ipairs((BN.Routes.Places(row.one, part, line, row.zone))) do
        local this = BN.Yards(x, y, spot.x, spot.y)

        if not far or this < far then
          best, far = spot, this
        end
      end
    end
  end

  return best, far
end

-- What Moophisto leads to right now, and since when somebody has clicked for that
local led                               -- the key of the row that somebody has clicked on, as long as he leads there without a route

function Quests.Led()
  local run, mode = BN.Routes.Run(), BN.Mode()

  if mode == "routes" and run and run.target and run.target.item then
    return "q" .. run.target.item.one.questId
  elseif mode == "lead" then
    return led
  elseif BN.Path.On() and BN.Path.Job() then
    return "q" .. BN.Path.Job().quest
  end
end

local alive = {}                        -- the bosses of this place that you've seen alive: name -> true. Once one of them is dead his loot lies there for you.

-- the bosses where you are, out of the server's own list
local function Bosses(add)
  local place, list = BN.BossList()

  if alive.place ~= place then
    alive = { place = place }
  end

  local goal = BN.Over.Goal()
  local left = 0

  for _, boss in ipairs(list or {}) do
    local again = BN.Week.Left(place, boss.name) or boss.looted and Quests.Weekly() or nil

    left = left + (boss.dead and 0 or 1)
    alive[boss.name] = not boss.dead or alive[boss.name]
    add("place", { key = "b" .. boss.name, title = boss.name, boss = true, done = boss.dead, kind = "boss", parts = {}, raid = list.raid, looted = again ~= nil, again = again, lies = list.raid and boss.dead and not again and alive[boss.name] or nil, next = goal and goal.name == boss.name and goal.yards or nil })
  end

  return place, list, left
end

-- What of this place comes only once a week or once a day, and whether you've had it: the loot of a raid's bosses, and at level 80 what the dungeon finder gives on top
local function Once(bosses, rows, feet)
  if bosses.raid then
    local had = 0

    for _, row in ipairs(rows) do
      had = had + (row.looted and 1 or 0)
    end

    feet[#feet + 1] = BN.Speak("Looted: %d of %d, all new in %s", had, #bosses, Quests.Until(Quests.Weekly()))

    -- the server says minus one when they're yours already, and nothing at all when there are none
    if bosses.shards == -1 then
      feet[#feet + 1] = BN.Speak("Shards: had them, new in %s", Quests.Until(Quests.Weekly()))
    end

    return
  end

  local day, week, known = BN.FinderBonus()

  if known and UnitLevel("player") >= TOP then
    feet[#feet + 1] = week and BN.Tongue("Finder's weekly cache: not yet") or BN.Speak("Finder's weekly cache: had it, new in %s", Quests.Until(Quests.Weekly()))
    feet[#feet + 1] = BN.Tongue(day and "Finder's daily orbs: not yet" or "Finder's daily orbs: had them today")
  end
end

-- The contracts for this place that you've turned in as often as they count. Without a line they'd just be gone from the list.
local function Over(add, raid, dungeon)
  local board = BN.Board()

  for _, one in ipairs((raid or dungeon) and board and board.quests or {}) do
    if (one.category == 1 or one.category == 2) and BN.State(one) == BN.OVER and Quests.Again(one) and (raid and BN.Raids.About(one, raid) or not raid and BN.Level.About(one, dungeon)) then
      add("place", { key = "o" .. one.questId, title = Short(one.title), one = one, over = true, done = true, kind = "quest", parts = {}, ashes = one.ashes or 0, again = Quests.Again(one) })
    end
  end
end

-- What it pays when all bosses are dead. Shards that are yours already have their line in Once.
local function Pays(list)
  local words = {}

  if (list.shards or 0) > 0 then
    words[#words + 1] = BN.Plural(list.shards, "shard")
  end

  if (list.orbs or 0) > 0 then
    words[#words + 1] = BN.Plural(list.orbs, "orb")
  end

  if (list.cache or 0) > 0 then
    words[#words + 1] = BN.Tongue("a cache")
  end

  if words[1] then
    return BN.Speak("All dead: %s", table.concat(words, ", "))
  end
end

local function Healers(add, dungeon)
  local one, bonus = BN.Healer.Taken(), tonumber((BN.Healer.Bonus())) or 0

  if one then
    local inside = BN.Healer.Dungeon(one)
    local count = one.kind == 1 and tonumber(one.progress) or nil

    add("healer", { key = "h" .. (one.key or one.name or "?"), title = BN.Tongue(BN.Healer.Name(one, true)), kind = one.kind == 1 and "kill" or "gate", parts = {}, contract = one, ground = one.kind == 1, spot = inside,
      here = inside and dungeon and (inside == dungeon or inside.name == dungeon.name) or false, have = count, need = count and one.required or nil, bonus = bonus, adds = tonumber(one.bonus), til = one.endsAt })
  elseif BN.Healer.Ready() and UnitLevel("player") >= FROM and not BN.Healer.Full() and not IsInInstance() then
    add("healer", { key = "h", title = BN.Tongue("No active contract"), kind = "healer", parts = {}, bonus = bonus, none = true })
  end
end

local function Medals(add)
  for _, id in ipairs({ GetTrackedAchievements() }) do
    local _, name, _, done = GetAchievementInfo(id)
    local parts = {}

    for index = 1, name and GetAchievementNumCriteria(id) or 0 do
      local text, _, over, have, need, _, flags = GetAchievementCriteriaInfo(id, index)
      local bar = need and need > 1 and (flags or 0) % 2 == 1

      if text and not over and #parts < CRITERIA then
        parts[#parts + 1] = { text = text, name = text ~= "" and text or name, done = false, have = bar and have or nil, need = bar and need or nil }
      end
    end

    if name then
      local single = #parts == 1 and parts[1].need and parts[1] or nil

      add("medal", { key = "m" .. id, title = name, kind = "medal", medal = id, done = done and true or false, parts = parts, have = single and single.have or nil, need = single and single.need or nil,
        lines = not single and parts[1] and parts or nil })
    end
  end
end

-- All of it: a list of sections, each { key, title, color, sign, rows, note, feet, all, done, waits }. Only what there is, and only what's ticked. whole: everything that's in the quest log, for the page.
function Quests.Sections(whole)
  local by, order = {}, {}

  for _, one in ipairs(Quests.SECTIONS) do
    by[one[1]] = { key = one[1], title = BN.Tongue(one[2]), color = { one[3], one[4], one[5] }, sign = one[6], option = one[7], rows = {}, all = 0, done = 0, waits = 0 }
    order[#order + 1] = by[one[1]]
  end

  local function Add(key, row)
    local section = by[key]

    row.section = key
    section.rows[#section.rows + 1] = row
    section.all, section.done = section.all + 1, section.done + (row.done and 1 or 0)
  end

  local raid, dungeon = BN.Raids.Now(), BN.InDungeon()
  local place, bosses, left = Bosses(Add)
  local x, y, map = Here()
  local clocks, elsewhere = Clocks(), {}

  if bosses then
    by.place.title = place ~= "" and place or by.place.title
    by.place.note = left == 0 and BN.Tongue("all dead") or BN.Speak("%d of %d left", left, #bosses)
    by.place.feet = { left > 0 and Pays(bosses) or nil }
    Once(bosses, by.place.rows, by.place.feet)
  end

  Over(Add, raid, dungeon)

  Healers(Add, dungeon)
  Medals(Add)

  for id, quest in pairs(BN.Quests()) do
    local one = BN.Contract(id)
    local key = Section(one, raid, dungeon)

    if key ~= "quest" or whole or BN.opt.questall or Quests.Watched(quest) then
      local row = Row(quest, one, clocks)

      -- contracts of other zones: one line for each zone
      if key == "board" and row.zone and BN.zone and row.zone ~= BN.zone and not whole then
        local other = elsewhere[row.zone]

        if not other then
          other = { key = "z" .. row.zone.id, title = row.zone.name, kind = "any", parts = {}, zone = row.zone, all = 0, ready = 0, away = true }
          elsewhere[row.zone] = other
        end

        other.all, other.ready = other.all + 1, other.ready + (row.done and 1 or 0)
      else
        row.spot = key == "inside" and not row.done and Quests.Door(one) or nil

        -- one for a raid: how much of that raid you've looted already
        local there = key == "inside" and one.category == 2 and row.spot and BN.Week.Raid(row.spot.name)

        if there then
          row.looted, row.bosses = BN.Week.Own(there)
        end

        Add(key, row)
      end
    end
  end

  for _, other in pairs(elsewhere) do
    other.done = other.ready == other.all
    Add("board", other)
  end

  -- a contract that only wants one of the bosses where you are belongs to that boss, and not into a line of its own
  for index = #by.place.rows, 1, -1 do
    local row = by.place.rows[index]

    for _, boss in ipairs(row.one and not row.boss and not row.done and #row.parts <= 1 and not row.need and by.place.rows or {}) do
      if boss.boss and not boss.done and BN.Names(row.title, boss.title) then
        boss.wanted, boss.one, boss.quest, boss.id, boss.ashes = row, row.one, row.quest, row.id, (boss.ashes or 0) + (row.ashes or 0)
        table.remove(by.place.rows, index)
        by.place.all = by.place.all - 1
        break
      end
    end
  end

  for _, section in ipairs(order) do
    for _, row in ipairs(section.rows) do
      row.near, row.far = Quests.Near(row, x, y, map)
    end
  end

  -- what the call board still has for the place where you are
  local waits = BN.Local.Count()

  if IsInInstance() then
    by.place.waits = waits
  elseif BN.zone then
    by.board.title, by.board.waits = BN.Speak("Call board: %s", BN.zone.name), waits
  end

  local list = {}

  -- part: how much of a section is done, from 0 to 1. The line below its title shows it.
  if bosses then
    by.place.part = (#bosses - left) / #bosses
  end

  if by.healer.rows[1] and by.healer.rows[1].bonus > 0 then
    by.healer.note = BN.Speak("bonus %d%%", by.healer.rows[1].bonus)
    by.healer.part = by.healer.rows[1].bonus / BN.TOP_BONUS
  end

  if not IsInInstance() and BN.zone then
    local times, most = 0, 0

    for _, item in ipairs(BN.Routes.List(BN.zone)) do
      if item.wanted and item.fits then
        times, most = times + item.left, most + max(1, item.one.max or 1)
      end
    end

    local daily = BN.Resets()

    by.board.note, by.board.part = times > 0 and BN.Speak("%d more today", times) or most > 0 and daily > 0 and BN.Speak("all done, new in %s", Quests.Until(daily)) or nil, most > 0 and (most - times) / most or nil
  end

  local have, need = 0, 0

  for _, row in ipairs(by.craft.rows) do
    have, need = have + (row.done and (row.need or 1) or row.have or 0), need + (row.need or 1)
  end

  by.craft.part = need > 0 and have / need or nil

  for _, section in ipairs(order) do
    if whole and section.rows[1] or not whole and (section.rows[1] or section.waits > 0) and BN.opt[section.option] then
      list[#list + 1] = section
    end
  end

  return list
end

-- The order inside of a section: what can be done now, the nearest first, then what's in other zones, and what's done comes last.
local function Rank(row)
  return row.first and 0 or row.over and 5 or row.done and 4 or row.away and 3 or row.far and 1 or 2
end

-- places: key -> number, the order that it has had so far, when nothing may jump
function Quests.Sort(rows, places)
  for index, row in ipairs(rows) do
    row.place = places and places[row.key] or row.boss and index or nil
  end

  table.sort(rows, function(a, b)
    if a.place and b.place and a.place ~= b.place then
      return a.place < b.place
    elseif (a.place ~= nil) ~= (b.place ~= nil) then
      return a.place ~= nil
    elseif Rank(a) ~= Rank(b) then
      return Rank(a) < Rank(b)
    elseif BN.opt.questsort == "pays" and (a.ashes or 0) ~= (b.ashes or 0) then
      return (a.ashes or 0) > (b.ashes or 0)
    elseif BN.opt.questsort == "near" and a.far and b.far and abs(a.far - b.far) > 1 then
      return a.far < b.far
    elseif a.title ~= b.title then
      return a.title < b.title
    end

    return a.key < b.key
  end)

  return rows
end

-- things that a quest wants you to use, like a net or a torch
function Quests.Things()
  local list = {}

  for id, quest in pairs(BN.Quests()) do
    local link, icon, charges = GetQuestLogSpecialItemInfo(quest.index)

    if link and not quest.done then
      list[#list + 1] = { id = id, index = quest.index, link = link, item = tonumber(match(link, "item:(%d+)")), icon = icon, charges = charges or 0, title = quest.title }
    end
  end

  table.sort(list, function(a, b) return a.id < b.id end)

  return list
end

-- What one can do

function Quests.TurnIn()
  BN.AllowBoard()

  for _, one in ipairs(BN.Finished()) do
    BN.Queue("claim", one.questId, true)
  end
end

local function To(row, spot, title)
  led = row.key
  BN.Lead.Begin(spot, title)

  return true
end

-- Moophisto leads to it, or whatever else a click on it does. Returns whether there was something to do.
function Quests.Lead(row)
  if row.over then
    return false
  elseif row.away then
    return BN.Routes.Begin(row.zone)
  elseif row.done and row.one then
    if BN.CanBoard() then
      Quests.TurnIn()

      return true
    end

    local board, stone = BN.NextBoard()

    if board then
      return To(row, BN.ToBoard(board, stone), "Call board")
    end

    BN.Say("I don't know a call board yet: open any one once, and I remember where it stands.")

    return false
  elseif row.one and row.one.category == 3 and row.zone then
    return BN.Routes.First(row.id)
  elseif row.healer or row.none then
    local x, y, _, map = BN.Here()
    local spot = x and BN.HealerNear(map, x, y)

    return spot ~= nil and To(row, spot, "Spirit Healer")
  elseif row.contract then
    -- Moovelong knows how: the finder, a waystone, or the best place in the zone
    return not row.here and BN.Level.Begin() ~= false
  elseif row.spot and row.spot.x then
    return To(row, row.spot, row.spot.name or row.title)
  elseif row.medal then
    if not IsAddOnLoaded("Blizzard_AchievementUI") then
      AchievementFrame_LoadUI()
    end

    if _G.AchievementFrame then
      ShowUIPanel(_G.AchievementFrame)
      AchievementFrame_SelectAchievement(row.medal)
    end

    return true
  elseif row.kind == "craft" then
    if BN.Path.Order(row) then
      return true
    end

    BN.OpenPage(BN.HasPage("crafts") and "crafts" or "panel")

    return true
  end

  -- the game's own quests: Ebonhold's pin in the world shows where they go on
  local theirs = BN.Part("SuperTracker", "SetQuest")

  if theirs and row.id and not row.one and not row.done then
    BN.Call(theirs, row.id)

    return true
  end

  return false
end

-- out of the quest log. It asks before.
function Quests.GiveUp(row)
  local quest = row.id and BN.Quest(row.id)

  if not quest then
    return
  end

  BN.UI.Ask({ "questgiveup", BN.Speak("Give up \"%s\"?", quest.title) }, row.one and "What you've done for it is lost. The call board still has it." or "It leaves your quest log, and what you've done for it is lost.",
    "Give it up", function()
      local now = BN.Quest(row.id)

      if now then
        SelectQuestLogEntry(now.index)
        SetAbandonQuest()
        AbandonQuest()
      end
    end, "Keep it", true)
end

function Quests.ToGroup(row)
  local quest = row.id and BN.Quest(row.id)

  if quest and GetNumPartyMembers() > 0 then
    SelectQuestLogEntry(quest.index)
    QuestLogPushQuest()
  else
    BN.Say("You aren't in a group.")
  end
end

function Quests.InLog(row)
  local quest = row.id and BN.Quest(row.id)

  if quest and type(QuestLog_OpenToQuest) == "function" then
    QuestLog_OpenToQuest(quest.index)
  end
end
