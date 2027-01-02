-- The fight log of Moo's Meter: what each of your own fights was like, and with what you've fought it. For whoever wants to work out which build is the best one, in a spreadsheet or a program of his own.
--
-- Each fight and each build is one line of JSON. A build has a number that's made out of what's in it, so the same one is only kept once, and a fight says which one it was with.
-- There's only you in here, and without your name: a character is a few random letters. Of the others it only says how many there were. Fights against players aren't written down at all.
-- It's kept on this computer, in BullNecessitiesLogs, which has nothing else in it. A short form of some fights goes out to Moophisto, see Results.lua.

local _, BN = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, concat, format, gmatch, gsub, lower, match, sub = string.byte, table.concat, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local VERSION = 1                       -- of the lines
local KEPT = 400                        -- so many fights stay
local THEIRS = 1000                     -- and so many of other players, which only Moophisto has
local LONG, SHORT = 20, 5               -- so many seconds at least, and against a boss
local FULL = 80                         -- only at this level, but a test counts at each one
local SOURCES = 60                      -- so many lines about where the damage came from
local FOES, AURAS = 25, 80              -- so many targets, and so many buffs and debuffs
local GLANCE = 0.5                      -- seconds between two looks at the buffs and debuffs
local LETTERS = 28000                   -- of one part of the text to copy. With more in one text box the game would stop for a moment.
local STATS = { "str", "agi", "sta", "int", "spi", "ap", "sp", "crit", "haste", "hit", "exp", "arp", "mastery", "vers", "armor" }

local Logs = { WHICH = { "all", "boss", "test" } }

BN.Logs = Logs

local sum = 0                           -- goes up with everything that's new

-- JSON

local SIGNS = { ['"'] = '\\"', ["\\"] = "\\\\" }

-- without the signs that the game would read as a color or a link
local function Text(text)
  text = gsub(gsub(tostring(text or ""), "[%c|]", " "), '["\\]', SIGNS)

  return '"' .. text .. '"'
end

local function Number(number)
  number = tonumber(number) or 0

  if number ~= number or number >= 1e18 or number <= -1e18 then
    return "0"
  elseif number == floor(number) then
    return format("%.0f", number)
  end

  return (gsub(gsub(format("%.3f", number), "0+$", ""), "%.$", ""))
end

local function Value(value)
  if type(value) == "table" then
    return "[" .. concat(value, ",") .. "]"
  elseif type(value) == "number" then
    return Number(value)
  elseif type(value) == "boolean" then
    return tostring(value)
  end

  return Text(value)
end

-- { { name, value }, ... } in this order. A table has to be one of parts that are JSON already.
local function Object(list)
  local parts = {}

  for _, one in ipairs(list) do
    if one[2] ~= nil then
      parts[#parts + 1] = format('"%s":%s', one[1], one[3] and one[2] or Value(one[2]))
    end
  end

  return "{" .. concat(parts, ",") .. "}"
end

-- a short number for a text: the same text has the same one on every computer
local function Sign(text)
  local one, two = 7, 11

  for index = 1, #text do
    local letter = byte(text, index)

    one, two = (one * 131 + letter) % 2147483647, (two * 257 + letter) % 2147483629
  end

  return format("%08x%08x", one, two)
end

Logs.Json = { Object = Object, Text = Text, Number = Number }

-- a build as a line, and its number. parts: as for Object
local function Numbered(parts)
  local number = Sign(Object(parts))

  table.insert(parts, 1, { "setup", number })
  table.insert(parts, 1, { "v", VERSION })
  table.insert(parts, 1, { "kind", "setup" })

  return Object(parts), number
end

Logs.Numbered = Numbered

-- What's kept

local function Store()
  if type(BullNecessitiesLogs) ~= "table" or BullNecessitiesLogs.version ~= VERSION then
    BullNecessitiesLogs = { version = VERSION }
  end

  local store = BullNecessitiesLogs

  store.fights = type(store.fights) == "table" and store.fights or {}
  store.setups = type(store.setups) == "table" and store.setups or {}

  return store
end

-- this character in the log
local function Tag()
  if type(BN.me.logtag) ~= "string" then
    local letters = {}

    for index = 1, 10 do
      local place = random(1, 36)

      letters[index] = sub("abcdefghijklmnopqrstuvwxyz0123456789", place, place)
    end

    BN.me.logtag = concat(letters)
  end

  return BN.me.logtag
end

-- the numbers themselves, and not the words for them as in Stats.lua: those look different in each language
local function Stats()
  local power, crit = 0, 0
  local base, plus, minus = UnitAttackPower("player")

  for school = 2, 7 do
    power, crit = max(power, GetSpellBonusDamage(school) or 0), max(crit, GetSpellCritChance(school) or 0)
  end

  base = (base or 0) + (plus or 0) + (minus or 0)

  local caster = power > base
  local function Stat(index) return (select(2, UnitStat("player", index))) end
  local values = { Stat(1), Stat(2), Stat(3), Stat(4), Stat(5), base, power, caster and crit or GetCritChance(), GetCombatRatingBonus(caster and 20 or 18), GetCombatRatingBonus(caster and 8 or 6),
    (GetExpertise()), GetArmorPenetration and GetArmorPenetration() or 0, GetCombatRating(17), GetCombatRating(2), (select(2, UnitArmor("player"))) }
  local list = {}

  for index, name in ipairs(STATS) do
    list[index] = { name, tonumber(values[index]) or 0 }
  end

  return Object(list)
end

Logs.Stats = Stats

-- What you have on and in you right now as a line, its number, and name of an Echo in small letters -> its group
local function Setup()
  local echoes, affixes, gear, glyphs, groups = {}, {}, {}, {}, {}
  local all = {}

  for group, one in pairs((BN.Echoes.Mine())) do
    all[#all + 1] = { group, one }
  end

  table.sort(all, function(a, b) return a[1] < b[1] end)

  for index, one in ipairs(all) do
    local echo, counts = BN.Echoes.Echo(one[1]), { 0, 0, 0, 0, 0 }

    for id, count in pairs(one[2].ids) do
      local quality = min(4, max(0, BN.Echoes.Quality(id) or 0)) + 1

      counts[quality] = counts[quality] + count
    end

    local name = echo and echo.name or "?"

    groups[lower(name)] = one[1]
    echoes[index] = format("[%d,%s,%s]", one[1], Text(name), Value(counts))
  end

  local worn, places = BN.WornAffixes()
  local often = {}

  for _, family in pairs(places) do
    often[family] = (often[family] or 0) + 1
  end

  for family, one in pairs(worn) do
    affixes[#affixes + 1] = { family, one.rank or 0 }
  end

  table.sort(affixes, function(a, b) return a[1] < b[1] end)

  for index, one in ipairs(affixes) do
    local affix = BN.Affix(one[1])

    affixes[index] = format("[%d,%s,%d,%d]", one[1], Text(affix and affix.name or "?"), one[2], often[one[1]] or 1)
  end

  local mine = BN.Gear.Mine() or {}

  for slot = 1, 19 do
    local piece = mine[slot]

    if piece then
      gear[#gear + 1] = format("[%d,%d,%d,%d,%d,%d]", slot, piece[1] or 0, piece[2] or 0, piece[3] or 0, piece[4] or 0, piece[5] or 0)
    end
  end

  for _, spell in ipairs(BN.Glyphs.Mine() or {}) do
    glyphs[#glyphs + 1] = spell > 0 and Number(spell) or nil
  end

  -- the skill tree, as far as Ebonhold has said what's in it
  local applied = BN.Tree and BN.Tree.Applied()
  local tree = applied and {} or nil

  for id, rank in pairs(applied or {}) do
    if type(id) == "number" and type(rank) == "number" and rank > 0 then
      tree[#tree + 1] = { id, rank }
    end
  end

  if tree then
    table.sort(tree, function(a, b) return a[1] < b[1] end)

    for index, one in ipairs(tree) do
      tree[index] = format("[%d,%d]", one[1], one[2])
    end
  end

  local talents = BN.Talents.Mine()
  local parts = { { "class", BN.class }, { "talents", talents and (BN.Talents.Short(talents)) or nil }, { "ranks", talents }, { "glyphs", glyphs }, { "echoes", echoes }, { "affixes", affixes }, { "gear", gear }, { "tree", tree } }
  local line, number = Numbered(parts)

  return line, number, groups, { echoes = all, worn = worn, often = often, gear = mine, glyphs = BN.Glyphs.Mine() or {}, talents = talents }
end

-- the same Echoes as before? That's a lot quicker than all of the above.
local function Echoes()
  local parts = {}

  for _, one in pairs((BN.Echoes.Mine())) do
    for id, count in pairs(one.ids) do
      parts[#parts + 1] = id .. "." .. count
    end
  end

  table.sort(parts)

  return concat(parts, ",")
end

-- the oldest ones go, those against bosses and the tests last
local function Trim(store)
  local fights = store.fights

  for _, all in ipairs({ false, true }) do
    for index = #fights, 2, -1 do
      if #fights > KEPT and (all or not fights[index].boss and not fights[index].test) then
        table.remove(fights, index)
      end
    end
  end

  local used = {}

  for _, one in ipairs(fights) do
    used[one.setup or ""] = true
  end

  for number in pairs(store.setups) do
    store.setups[number] = used[number] and store.setups[number] or nil
  end
end

-- where your damage came from. A pet has a name that somebody has given it, so here are only its skills, those of all pets together.
local function Parts(person)
  local list, pets = {}, {}

  for _, part in ipairs((BN.Meter.Parts(person, "damage"))) do
    if part.kind == "pet" then
      local one = pets[part.skill]

      if not one then
        one = { name = part.skill, kind = "pet", id = part.id, amount = 0, hits = 0, crits = 0, top = 0 }
        pets[part.skill], list[#list + 1] = one, one
      end

      for _, what in ipairs({ "amount", "hits", "crits" }) do
        one[what] = one[what] + part[what]
      end

      one.top = max(one.top, part.top)
    else
      list[#list + 1] = part
    end
  end

  table.sort(list, function(a, b) return a.amount > b.amount end)

  return list
end

Logs.Parts = Parts

local function Sources(person, groups)
  local lines, rest = {}, 0

  for index, part in ipairs(Parts(person)) do
    if index <= SOURCES then
      lines[index] = Object({ { "name", part.name }, { "from", part.kind }, { "echo", part.kind == "echo" and groups[lower(part.name)] or nil }, { "spell", (part.kind == "own" or part.kind == "pet") and part.id or nil }, { "damage", part.amount },
        { "hits", part.hits }, { "crits", part.crits }, { "top", part.top } })
    else
      rest = rest + part.amount
    end
  end

  if rest > 0 then
    lines[#lines + 1] = Object({ { "name", "The rest" }, { "from", "other" }, { "damage", rest } })
  end

  return lines
end

-- The buffs and debuffs on you (0) and on your enemy (1): { spell, name, 0 or 1, 1 = a debuff, seconds, most stacks, 1 = it's from you }. The longest ones come first.
-- Nobody's name is in it, also not of who else it was from.
local function Auras(seen, seconds)
  local list, lines = {}, {}

  for _, one in pairs(seen or {}) do
    list[#list + 1] = one
  end

  table.sort(list, function(a, b) return a.time > b.time or a.time == b.time and a.key < b.key end)

  for index = 1, min(AURAS, #list) do
    local one = list[index]

    lines[index] = format("[%d,%s,%d,%d,%s,%d,%d]", one.spell, Text(one.name), one.on, one.bad, Number(min(seconds, one.time)), one.stacks, one.mine)
  end

  return lines
end

-- the damage that you've done to each target, by its name
local function Foes(foes)
  local list = {}

  for name, damage in pairs(foes or {}) do
    list[#list + 1] = { name, damage }
  end

  table.sort(list, function(a, b) return a[2] > b[2] or a[2] == b[2] and a[1] < b[1] end)

  for index = #list, 1, -1 do
    list[index] = index <= FOES and "[" .. Text(list[index][1]) .. "," .. Number(list[index][2]) .. "]" or nil
  end

  return list
end

-- one: what's known about the fight, see Logs.Fight and Logs.Test
local function Write(one)
  local store = Store()
  local setup, number, groups, raw = Setup()
  local person, seconds = one.person, max(1, one.seconds)
  local buffs = {}

  for index, name in ipairs(one.buffs) do
    buffs[index] = Text(name)
  end

  local line = Object({ { "kind", "fight" }, { "v", VERSION }, { "addon", BN.VERSION }, { "at", one.at }, { "char", Tag() }, { "setup", number }, { "changed", one.changed or false }, { "test", one.test or false }, { "class", BN.class },
    { "level", UnitLevel("player") }, { "gear", BN.Gear.Level() }, { "torment", one.torment or 0 }, { "zone", one.zone or "" }, { "inside", one.inside and true or false }, { "players", one.players or 1 }, { "target", one.target or "?" },
    { "boss", one.boss or false }, { "killed", one.killed or false }, { "enemies", one.enemies }, { "seconds", seconds }, { "active", min(seconds, one.active or seconds) }, { "damage", person.damage },
    { "dps", person.damage / seconds }, { "share", one.share or 1 }, { "healing", one.healing or 0 }, { "taken", one.taken or 0 }, { "deaths", one.deaths or 0 }, { "buffs", buffs }, { "auras", Auras(one.auras, seconds) }, { "foes", Foes(one.foes) }, { "stats", one.stats or Stats(), true },
    { "sources", Sources(person, groups) } })

  store.setups[number] = setup
  table.insert(store.fights, 1, { at = one.at, name = one.target, boss = one.boss or nil, test = one.test or nil, seconds = seconds, dps = floor(person.damage / seconds + 0.5), torment = one.torment or 0, setup = number, text = line })
  Trim(store)
  sum = sum + 1
  BN.Safe(BN.Results.Offer, one, raw, groups, Tag())
end

-- Moophisto's side: the fight of somebody else, with its build. The oldest ones go.
function Logs.Other(at, number, setup, text)
  local theirs = BN.Under(Store(), "theirs")

  table.insert(theirs, 1, { at = at, number = number, setup = setup, text = text })

  while #theirs > THEIRS do
    table.remove(theirs)
  end
end

-- how many of those there are
function Logs.Others()
  local theirs = Store().theirs

  return type(theirs) == "table" and #theirs or 0
end

-- the one that got most of it, and how many kinds there were
local function Target(foes, boss)
  local best, most, count = nil, 0, 0

  for name, damage in pairs(foes or {}) do
    count = count + 1

    if damage > most or damage == most and best and name < best then
      best, most = name, damage
    end
  end

  return boss and foes and foes[boss] and boss or best, count
end

local began                             -- { the fight that's going on, its Echoes, stats, buffs of others, auras, when it was looked at }
local trial                             -- the same for the test that's going on: { test, auras, at }

local function Merge(buffs, more)
  for _, name in ipairs(more) do
    if not buffs[name] then
      buffs[name], buffs[#buffs + 1] = true, name
    end
  end
end

function Logs.On()
  return BN.opt.fightlog and BN.Switch.On("meter")
end

-- what's on somebody right now goes into seen, for so many seconds more
local function Glance(seen, unit, on, seconds)
  for bad, Ask in pairs({ [0] = UnitBuff, [1] = UnitDebuff }) do
    for index = 1, 40 do
      local name, _, _, count, _, _, _, caster, _, _, spell = Ask(unit, index)

      if not name then
        break
      end

      local mine = (caster == "player" or caster == "pet" or caster == "vehicle") and 1 or 0
      local key = on .. bad .. mine .. ":" .. (spell or name)
      local one = seen[key]

      if not one then
        one = { key = key, name = name, spell = spell or 0, on = on, bad = bad, mine = mine, stacks = 1, time = 0, at = -1 }
        seen[key] = one
      end

      -- the same one of two others at the same time still only counts once
      if one.at ~= GetTime() then
        one.at, one.time = GetTime(), one.time + seconds
      end

      one.stacks = max(one.stacks, count or 1)
    end
  end
end

local function Watch(one)
  local passed = one.at and GetTime() - one.at or GLANCE

  if passed < GLANCE then
    return
  end

  one.at = GetTime()
  passed = min(passed, 2 * GLANCE)
  Glance(one.auras, "player", 0, passed)

  if UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsPlayer("target") and not UnitIsDeadOrGhost("target") then
    Glance(one.auras, "target", 1, passed)
  end
end

-- a few times a second: how things were when a fight began, and the buffs and debuffs. test: the one that's going on, if there is one
function Logs.Look(fight, test)
  trial = test and Logs.On() and (trial and trial.test == test and trial or { test = test, auras = {} }) or nil

  if trial then
    Watch(trial)
  end

  if not fight or not Logs.On() then
    began = nil
  elseif not began or began.fight ~= fight then
    began = { fight = fight, echoes = Echoes(), stats = Stats(), buffs = {}, auras = {} }
    Merge(began.buffs, BN.Meter.Foreign())
  end

  if began then
    Watch(began)
  end
end

-- A fight is over. Meter.lua says so.
function Logs.Fight(fight)
  local me = fight.people[UnitGUID("player")]
  local start = began and began.fight == fight and began or nil

  began = nil

  -- a test in it has a line of its own
  if not Logs.On() or not me or me.damage <= 0 or fight.players or fight.tested or UnitLevel("player") < FULL then
    return
  end

  local target, enemies = Target(me.foes, fight.boss)
  local boss = target ~= nil and target == fight.boss

  if not target or fight.time < (boss and SHORT or LONG) then
    return
  end

  local all, buffs = 0, start and start.buffs or {}

  for _, person in pairs(fight.people) do
    all = all + person.damage
  end

  Merge(buffs, BN.Meter.Foreign())
  Write({ person = me, at = fight.at, seconds = fight.time, active = me.active, torment = fight.torment, zone = fight.zone, inside = fight.inside, players = fight.count, target = target, boss = boss,
    killed = fight.gone and fight.gone[target] or false, enemies = enemies, share = me.damage / max(1, all), healing = me.healing, taken = me.taken, deaths = me.deaths, buffs = buffs, auras = start and start.auras, foes = me.foes, stats = start and start.stats,
    changed = start ~= nil and start.echoes ~= Echoes() })
end

-- A test of your own damage is done
function Logs.Test(one)
  local auras = trial and trial.test == one and trial.auras or nil

  trial = nil

  if not Logs.On() or one.person.damage <= 0 or one.players then
    return
  end

  local target, enemies = Target(one.foes)

  Write({ person = one.person, at = one.at, seconds = one.seconds, torment = one.torment, zone = GetZoneText(), inside = IsInInstance() and true or false, target = target, enemies = enemies, buffs = one.foreign, auras = auras, foes = one.foes, test = true })
end

-- For the page

function Logs.Sum()
  return sum
end

-- the fights of a kind, the newest first, and how many different builds they're from
function Logs.List(which)
  local list, count, seen = {}, 0, {}

  for _, one in ipairs(Store().fights) do
    if type(one) == "table" and type(one.text) == "string" and (which == "boss" and one.boss or which == "test" and one.test or which ~= "boss" and which ~= "test") then
      list[#list + 1] = one

      if one.setup and not seen[one.setup] then
        seen[one.setup], count = true, count + 1
      end
    end
  end

  return list, count
end

function Logs.Clear()
  BullNecessitiesLogs = nil
  sum = sum + 1
end

-- The columns of the table: what a line calls it, and the words on top
local COLUMNS = { { "at", "Time" }, { "test", "Test" }, { "class", "Class" }, { "level", "Level" }, { "gear", "Gear level" }, { "torment", "Torment" }, { "zone", "Zone" }, { "target", "Target" }, { "boss", "Boss" }, { "killed", "Killed" },
  { "enemies", "Enemies" }, { "players", "Players" }, { "seconds", "Seconds" }, { "active", "Active seconds" }, { "damage", "Damage" }, { "dps", "DPS" }, { "share", "Share of the group" }, { "setup", "Build" }, { "changed", "Echoes changed" } }

-- what a line says behind a name. Names of things come later in it, so the first one is always the right one.
local function Said(line, name)
  return match(line, '"' .. name .. '":"([^"]*)"') or match(line, '"' .. name .. '":([^,}%]]+)') or ""
end

-- A fight as a row of the table, with tabs between the columns, as a spreadsheet wants it
local function Row(one, setup)
  local cells, sources, echoes, auras = {}, {}, {}, {}

  for index, column in ipairs(COLUMNS) do
    cells[index] = column[1] == "at" and date("%Y-%m-%d %H:%M", one.at) or Said(one.text, column[1])
  end

  for name, damage in gmatch(match(one.text, '"sources":(.*)$') or "", '"name":"([^"]*)".-"damage":([%d%.]+)') do
    if #sources < 5 then
      sources[#sources + 1] = format("%s %.0f%%", name, (tonumber(damage) or 0) / max(1, tonumber(Said(one.text, "damage")) or 1) * 100)
    end
  end

  for name, counts in gmatch(match(setup, '"echoes":(.*)"affixes"') or "", '%[%d+,"([^"]*)",%[([%d,]+)%]%]') do
    local count = 0

    for number in gmatch(counts, "%d+") do
      count = count + tonumber(number)
    end

    echoes[#echoes + 1] = name .. " x" .. count
  end

  for name, on, bad, time in gmatch(match(one.text, '"auras":(.*)"foes"') or "", '%[%d+,"([^"]*)",(%d),(%d),([%d%.]+)') do
    if #auras < 20 then
      auras[#auras + 1] = format("%s%s %.0f%%", name, on == "1" and " (target)" or "", tonumber(time) / max(1, tonumber(Said(one.text, "seconds")) or 1) * 100)
    end
  end

  cells[#cells + 1], cells[#cells + 2] = concat(sources, "; "), Said(setup, "talents")
  cells[#cells + 1], cells[#cells + 2] = concat(echoes, "; "), concat(auras, "; ")

  return concat(cells, "\t")
end

-- These fights in parts that fit into a text box, and a line is never cut. As lines of JSON, where each build stands before its first fight, or as a table for a spreadsheet.
function Logs.Export(fights, plain)
  local parts, lines, size, seen = {}, {}, 0, {}
  local setups = Store().setups

  local function Add(line)
    if size > 0 and size + #line > LETTERS then
      parts[#parts + 1], lines, size = concat(lines, "\n"), {}, 0
    end

    lines[#lines + 1], size = line, size + #line + 1
  end

  if plain and fights[1] then
    local heads = {}

    for index, column in ipairs(COLUMNS) do
      heads[index] = column[2]
    end

    Add(concat(heads, "\t") .. "\tMost damage from\tTalents\tEchoes\tBuffs and debuffs")

    for _, one in ipairs(fights) do
      Add(Row(one, setups[one.setup] or ""))
    end

    fights = {}
  end

  for _, one in ipairs(fights) do
    if setups[one.setup] and not seen[one.setup] then
      seen[one.setup] = true
      Add(setups[one.setup])
    end

    Add(one.text)
  end

  parts[#parts + 1] = size > 0 and concat(lines, "\n") or nil

  return parts
end
