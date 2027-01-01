-- Moo's Bossmods: knows which boss you're fighting and when he does what. This file only thinks; the bars and the big words are in BossBars.lua, and the page is in PageFights.lua.
--
-- Where the times come from: Data\Fights.lua has those of the original game. Ebonhold can have changed every one of them, and Torments change more, so each fight is measured, and after a few of them what was
-- seen here counts instead of the old number. A boss that nobody knows is learned from nothing in the same way. Everything here only looks on: it casts nothing, targets nobody and marks nobody.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local gmatch, match, sub = string.gmatch, string.match, string.sub
local insert, sort = table.insert, table.sort

local Fights = {}

BN.Fights = Fights

local LOOK = 0.25                       -- seconds between two looks at who fights whom
local CALM = 4                          -- nobody of the group has fought for so many seconds: it's over
local GAP = 3                           -- the same spell within so many seconds is the same one: its cast, its end and everybody that it hits
local LATE = 3                          -- a bar stays so long after its time, and then the boss hasn't done it
local KEEP = 8                          -- so many of the last times are kept of each spell
local SURE = 3                          -- so many of them have to be alike before they count
local OFTEN = 8                         -- what comes more often than every so many seconds has no bar, unless it's in the list
local MOST = 24                         -- so many spells at most are kept of one boss
local SOON = 5                          -- seconds before it that one is told, when there's something to get ready for
local NEAR = 4                          -- percent of health before a phase
local PULLS = 30                        -- the longest countdown to a pull
local PREFIX = "BullPull"

-- What to do about a spell: { the words, how much it matters (3 = with a loud sound, 2 = big words, 1 = small words), tell it before, too }. Written for this addon, and short on purpose.
Fights.KINDS = {
  v = { "Don't stand in it", 2 },
  r = { "Get away from him", 3 },
  o = { "Away from the others, if it's on you", 2 },
  s = { "Spread out", 2 },
  g = { "Stand together", 3, true },
  i = { "Interrupt it", 3 },
  d = { "Dispel it", 2 },
  t = { "Watch the tank", 1 },
  b = { "A hard hit for the tank", 2 },
  a = { "New enemies", 2 },
  z = { "Change your target", 3 },
  h = { "Hide behind something", 3, true },
  c = { "Stop casting", 3, true },
  f = { "Don't stand in front of him", 1 },
  q = { "Don't stand behind him", 1 },
  l = { "Look away", 3, true },
  w = { "Everybody gets hurt", 2, true },
  k = { "Free them", 3 },
  e = { "He's enraged", 2 },
  p = { "He makes you run in fear", 2, true },
  x = { "Somebody fights for him now", 2 },
  u = { "Pull him away from it", 2 },
  y = { "Look at your charge, then pick your side", 3, true },
  H = { "Heal them", 2 },
  S = { "Get on a pile of snow", 3, true },
  B = { "Into a black hole", 3, true },
  W = { "Get out of his way", 3 },
  Y = { "Look at the color, and change yours", 3, true },
  U = { "Another one of them counts now", 2 },
  K = { "Keep it up in the air", 2 },
  V = { "Bite somebody in time", 3, true },
  G = { "Into the portals", 2, true },
  C = { "Away from the beam", 3, true },
}

-- what comes by time although nobody casts it where the game tells it
local LOOPS = { adds = { "New enemies", "Interface\\Icons\\Spell_Shadow_RaiseDead" }, special = { "Light or dark", "Interface\\Icons\\Spell_Holy_SurgeOfLight" },
  portals = { "Portals", "Interface\\Icons\\Spell_Arcane_PortalDalaran" } }

local places, byEntry, byName, byNumber -- all bosses, read when the first one is needed
local entries = {}                      -- GUID -> boss, or false
local sizes = 0
local now                               -- the fight: { boss, at, mode, bars, last, ... }
local pull                              -- the countdown to a pull: { at, all, who }
local watchers = {}                     -- run(what, ...): what there is to show
local trying                            -- a made-up fight, to see how it looks

local function Tell(what, ...)
  for _, run in ipairs(watchers) do
    BN.Safe(run, what, ...)
  end
end

function Fights.Watch(run)
  watchers[#watchers + 1] = run
end

-- Reading the list

local function Numbers(text)
  local list = {}

  for number in gmatch(text or "", "%d+") do
    list[#list + 1] = tonumber(number)
  end

  return list
end

local function Spell(text)
  local id, kind, first, again, til = match(text, "^(%S+) (%S+) (%S+) (%S+) ?!?(%d*)$")
  local loop = match(id or "", "^loop:(%a+)$")
  local after, wait, once = match(first or "", "^@(%d+)%+([%d.]+)(!?)$")

  return { id = tonumber(id), loop = loop, kind = kind ~= "-" and kind or nil, first = not after and first or "-", again = again, after = tonumber(after), wait = tonumber(wait), once = once == "!" or nil,
    til = tonumber(til) }
end

local function Read()
  places, byEntry, byName, byNumber = {}, {}, {}, {}

  local place

  for line in gmatch(BN.FIGHTS or "", "[^\n]+") do
    local map, title = match(line, "^=(%d+)|(.+)$")

    if map then
      place = { map = tonumber(map), name = title }
      places[#places + 1] = place
    else
      local number, name, who, parts, berserk, spells = match(line, "^(%d+)|([^|]+)|([^|]*)|([^|]*)|([^|]*)|(.*)$")

      if number then
        local must, also = match(who, "^([^:]*):?(.*)$")
        local boss = { number = tonumber(number), name = name, place = place, must = Numbers(must), also = Numbers(also), parts = Numbers(parts), berserk = berserk ~= "" and berserk or nil, spells = {} }

        for spell in gmatch(spells, "[^;]+") do
          boss.spells[#boss.spells + 1] = Spell(spell)
        end

        for _, list in ipairs({ boss.must, boss.also }) do
          for _, entry in ipairs(list) do
            byEntry[entry] = boss
          end
        end

        place[#place + 1] = boss
        byNumber[boss.number], byName[name] = boss, boss
      end
    end
  end

  -- those that were learned here, and that nobody else knows
  for number, own in pairs(BN.Under(BN.Under(BN.db, "fights"), "own")) do
    Fights.Own(number, own.name, own.place)
  end
end

local function Ready()
  if not places then
    Read()
  end
end

local function PlaceOf(name)
  for _, place in ipairs(places) do
    if place.name == name then
      return place
    end
  end

  local place = { name = name, own = true }

  places[#places + 1] = place

  return place
end

-- a boss that isn't in the list. number: the one of the creature.
function Fights.Own(number, name, where)
  local place = PlaceOf(where or UNKNOWN or "?")
  local boss = { number = "n" .. number, name = name, place = place, must = { number }, also = {}, parts = {}, spells = {}, own = true }

  place[#place + 1] = boss
  byEntry[number], byNumber[boss.number], byName[name] = boss, boss, byName[name] or boss

  return boss
end

function Fights.Places()
  Ready()

  return places
end

function Fights.Boss(number)
  Ready()

  return byNumber[number]
end

-- the list of where you are right now
function Fights.Here()
  Ready()

  if not IsInInstance() then
    return nil
  end

  local name = GetInstanceInfo()
  local _, list = BN.BossList()
  local map = list and tonumber(list.map)

  for _, place in ipairs(places) do
    if place.name == name or map and place.map == map then
      return place
    end
  end

  -- the game calls many of them in another way, or in another language: whose bosses are these?
  for _, one in ipairs(list or {}) do
    local boss = byName[strtrim(one.name or "")]

    if boss then
      return boss.place
    end
  end
end

-- Times

-- "15-20", "110/90" (ten and twenty-five players) and "60h45" (heroic) as two numbers, or nil
local function Span(text, mode)
  local normal, hard, heroic = match(text or "-", "^([^h]*)(h?)(.*)$")

  if hard == "h" then
    if heroic == "" and not mode.heroic then
      return nil
    elseif heroic ~= "" and mode.heroic then
      normal = heroic
    end
  end

  local ten, more = match(normal, "^([^/]+)/(.+)$")

  normal = ten and (mode.big and more or ten) or normal

  local low, high = match(normal, "^([%d.]+)%-?([%d.]*)$")

  return tonumber(low), tonumber(high) or tonumber(low)
end

-- what kind of a fight it is: 5, 10 or 25, and heroic
local function Mode()
  local _, kind, hard, _, most, more, flexible = GetInstanceInfo()
  local raid = kind == "raid"
  local big = raid and (most or 0) > 10
  local heroic = raid and ((hard or 1) >= 3 or flexible and more == 1) or not raid and hard == 2

  return { big = big, heroic = heroic and true or false, key = (raid and (big and "25" or "10") or "5") .. (heroic and "h" or "") }
end

-- the spells of a boss as they were seen here: name of the spell -> { id, f = { first times }, a = { times between two } }
local function Seen(boss, mode, make)
  local all = BN.Under(BN.Under(BN.db, "fights"), "seen")
  local key = tostring(boss.number)

  if make then
    return BN.Under(BN.Under(all, key), mode.key)
  end

  return all[key] and all[key][mode.key] or nil
end

-- The lowest and the highest of the times that are alike, and how many those are. One that's far off is from a new phase, or somebody has interrupted it.
local function Alike(list)
  if not list or #list < SURE then
    return nil
  end

  local sorted = {}

  for index, value in ipairs(list) do
    sorted[index] = value
  end

  sort(sorted)

  local middle = sorted[floor((#sorted + 1) / 2)]
  local low, high, count = nil, nil, 0

  for _, value in ipairs(sorted) do
    if value >= middle * 0.75 and value <= middle * 1.25 + 0.5 then
      low, high, count = low or value, value, count + 1
    end
  end

  if count >= SURE and count >= #sorted * 0.6 then
    return low, high, count
  end
end

local function NameOf(spell)
  if spell.loop then
    return LOOPS[spell.loop][1], LOOPS[spell.loop][2]
  end

  local name, _, icon = GetSpellInfo(spell.id)

  return name or "#" .. spell.id, icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

Fights.NameOf = NameOf

local function Key(boss, name)
  return boss.number .. ":" .. name
end

-- has somebody switched this spell off?
function Fights.Off(boss, name)
  return BN.Under(BN.Under(BN.db, "fights"), "off")[Key(boss, name)] or false
end

function Fights.SetOff(boss, name, off)
  BN.Under(BN.Under(BN.db, "fights"), "off")[Key(boss, name)] = off and true or nil

  if off and now and now.boss == boss then
    now.bars[name] = nil
  end

  BN.Changed()
end

-- All spells of a boss for the page and for the fight: { name, icon, id, kind, old1, old2 = the original first time, olda, oldb = and until the next one, new1, new2, newa, newb, count = the ones seen here }
function Fights.Spells(boss, mode)
  mode = mode or Fights.LastMode(boss)

  local list, have, seen = {}, {}, Seen(boss, mode) or {}

  local function Add(name, icon, id, spell)
    local one = have[name]

    if not one then
      one = { name = name, icon = icon, id = id }
      have[name], list[#list + 1] = one, one
    end

    if spell then
      one.spell, one.kind = one.spell or spell, one.kind or spell.kind

      if not one.old1 then
        one.old1, one.old2 = Span(spell.first, mode)
      end

      if not one.olda then
        one.olda, one.oldb = Span(spell.again, mode)
      end
    end

    return one
  end

  for _, spell in ipairs(boss.spells) do
    local name, icon = NameOf(spell)

    Add(name, icon, spell.id, spell)
  end

  for name, was in pairs(seen) do
    local _, _, icon = GetSpellInfo(was.id)
    local one = Add(name, icon, was.id)

    one.new1, one.new2, one.firsts = Alike(was.f)
    one.newa, one.newb, one.count = Alike(was.a)
    -- nobody has to see a bar for what comes all the time
    one.often = not one.spell and (not one.newa or one.newa < OFTEN) or nil
  end

  sort(list, function(one, other)
    if (one.spell ~= nil) ~= (other.spell ~= nil) then
      return one.spell ~= nil
    end

    local first, second = one.new1 or one.old1 or one.newa or one.olda or 9999, other.new1 or other.old1 or other.newa or other.olda or 9999

    if first ~= second then
      return first < second
    end

    return one.name < other.name
  end)

  return list, have
end

-- the kind of fight that the page shows: the one where you are, or the one of the last time
function Fights.LastMode(boss)
  if now and now.boss == boss then
    return now.mode
  elseif boss.place and boss.place == Fights.Here() then
    return Mode()
  end

  local was = Fights.Record(boss).mode
  local raid = boss.place and #boss.place > 0 and (was and was ~= "5" and was ~= "5h")

  return { big = raid and sub(was, 1, 2) == "25" or false, heroic = was ~= nil and sub(was, -1) == "h", key = was or "10" }
end

-- { k = kills, w = wipes, best = seconds, last = when, mode }
function Fights.Record(boss)
  return BN.Under(BN.Under(BN.Under(BN.db, "fights"), "done"), tostring(boss.number))
end

-- Another addon that does the same. Two of them at once would say everything twice, so this one is silent then, until somebody wants both. It learns and counts in any case.
local OTHERS = { { "DBM-Core", "Deadly Boss Mods" }, { "BigWigs", "BigWigs" }, { "DXE", "Deus Vox Encounters" } }

function Fights.Other()
  for _, one in ipairs(OTHERS) do
    if IsAddOnLoaded(one[1]) then
      return one[2]
    end
  end
end

function Fights.Silent()
  return not BN.opt.bossboth and Fights.Other() or nil
end

-- is the module there at all?
local function On()
  return BN.opt and BN.Switch.On("bossmods")
end

-- The fight

function Fights.Now()
  return trying or now
end

function Fights.Trying()
  return trying ~= nil
end

local function Left(at)
  return at - GetTime()
end

-- a bar for what comes next. low, high: seconds from now
local function Bar(fight, one, low, high)
  if not low or Fights.Off(fight.boss, one.name) then
    return
  end

  local time = GetTime()

  fight.bars[one.name] = { name = one.name, icon = one.icon, id = one.id, kind = one.kind, from = time, at = time + low, high = time + max(high or low, low), loop = one.spell and one.spell.loop }
end

-- how long until the next one: what was seen here, or what the original game has
local function Next(one)
  if one.newa then
    return one.newa, one.newb
  end

  return one.olda, one.oldb
end

local function First(one)
  if one.new1 then
    return one.new1, one.new2
  end

  return one.old1, one.old2
end

local function Advice(one)
  return one.kind and Fights.KINDS[one.kind] or nil
end

Fights.Advice = Advice

local function Make(boss, mode)
  local list, have = Fights.Spells(boss, mode)
  local fight = { boss = boss, mode = mode, at = GetTime(), calm = GetTime(), bars = {}, last = {}, cast = {}, dead = {}, told = {}, have = have, parts = {}, health = 1, lost = false }

  for _, one in ipairs(list) do
    if not one.often then
      Bar(fight, one, First(one))
    end
  end

  local berserk = Span(boss.berserk, mode)

  if berserk then
    fight.berserk = fight.at + berserk
  end

  return fight
end

local function Begin(boss)
  trying, pull = nil, nil
  now = Make(boss, Mode())
  Tell("begin", now)
end

-- who of the group fights, and is somebody dead?
local function Group()
  local raid = GetNumRaidMembers()
  local fights, dead = UnitAffectingCombat("player"), UnitIsDeadOrGhost("player")

  for index = 1, raid > 0 and raid or GetNumPartyMembers() do
    local unit = (raid > 0 and "raid" or "party") .. index

    if UnitExists(unit) then
      fights = fights or UnitAffectingCombat(unit)
      dead = dead or UnitIsDeadOrGhost(unit)
    end
  end

  return fights and true or false, dead and true or false
end

-- does the server say that this one is dead?
local function Listed(boss)
  local _, list = BN.BossList()

  for _, one in ipairs(list or {}) do
    if strtrim(one.name or "") == boss.name then
      return one.dead and true or false
    end
  end
end

local function Learn(fight)
  local seen

  for name, was in pairs(fight.fresh or {}) do
    seen = seen or Seen(fight.boss, fight.mode, true)

    local one, count = seen[name], 0

    for _ in pairs(seen) do
      count = count + 1
    end

    if one or count < MOST then
      one = one or { id = was.id, f = {}, a = {} }
      seen[name] = one
      one.id = was.id

      for _, part in ipairs({ "f", "a" }) do
        for _, value in ipairs(was[part]) do
          insert(one[part], floor(value * 10 + 0.5) / 10)
        end

        while #one[part] > KEEP do
          table.remove(one[part], 1)
        end
      end
    end
  end
end

-- killed: true, false (lost), or nil when nobody can know
local function Finish(killed)
  local fight = now

  if not fight then
    return
  end

  now = nil

  local record, long, best = Fights.Record(fight.boss), (fight.over or GetTime()) - fight.at, nil

  Learn(fight)
  record.mode = fight.mode.key

  if killed then
    -- a record is only one among fights of the same size
    local times = BN.Under(record, "best")

    best = not times[fight.mode.key] or long < times[fight.mode.key]
    record.k, record.last = (record.k or 0) + 1, time()

    if best then
      times[fight.mode.key] = floor(long * 10 + 0.5) / 10
    end
  elseif killed == false then
    record.w = (record.w or 0) + 1
  end

  Tell("end", fight, killed, long, best)
  BN.Changed()
end

-- The fight is over, but who has won? Some bosses give up and never die, and the server needs a moment for its list.
local function Over(dead)
  local fight = now

  if fight.over then
    return
  end

  fight.over, fight.bars = GetTime(), {}

  BN.After(2, function()
    if now ~= fight then
      return
    elseif Listed(fight.boss) and not fight.listed or fight.health <= 0.02 then
      Finish(true)
    elseif dead or fight.lost then
      Finish(false)
    else
      Finish(nil)
    end
  end)
end

-- a creature's number out of its GUID
local function Entry(guid)
  if type(guid) == "string" and match(guid, "^0[xX]F1[35]") then
    return tonumber(sub(guid, 9, 12), 16)
  end
end

local function BossOf(guid)
  local boss = entries[guid]

  if boss == nil and guid then
    Ready()

    if sizes > 400 then
      entries, sizes = {}, 0
    end

    local entry = Entry(guid)

    boss = entry and byEntry[entry] or false
    entries[guid], sizes = boss, sizes + 1
  end

  return boss or nil
end

-- who's on the list here by his name, or looks like a boss and nobody knows him
local function Stranger(unit, guid)
  local entry, name = Entry(guid), UnitName(unit)

  if not entry or not name or UnitPlayerControlled(unit) then
    return nil
  end

  local _, list = BN.BossList()
  local listed

  for _, one in ipairs(list or {}) do
    listed = listed or strtrim(one.name or "") == name
  end

  if not listed and sub(unit, 1, 4) ~= "boss" and UnitClassification(unit) ~= "worldboss" then
    return nil
  end

  local known, here = byName[name], Fights.Here()

  -- Ebonhold has given a few of them another number
  if known and (not here or known.place == here) then
    byEntry[entry] = known
    insert(known.must, entry)
    known.any = true
    entries[guid] = known

    return known
  end

  local place = here and here.name or GetInstanceInfo()

  BN.Under(BN.Under(BN.db, "fights"), "own")[entry] = { name = name, place = place }
  entries[guid] = Fights.Own(entry, name, place)

  return entries[guid]
end

local UNITS = { "boss1", "boss2", "boss3", "boss4", "target", "focus" }

-- the boss at one of these
local function Look(unit)
  if not UnitExists(unit) or UnitIsDead(unit) then
    return nil
  end

  local guid = UnitGUID(unit)
  local boss = BossOf(guid) or not (now and now.boss) and UnitCanAttack("player", unit) and UnitAffectingCombat(unit) and Stranger(unit, guid) or nil

  return boss, guid
end

local function EachTarget(run)
  for _, unit in ipairs(UNITS) do
    run(unit)
  end

  local raid = GetNumRaidMembers()

  for index = 1, raid > 0 and raid or GetNumPartyMembers() do
    run((raid > 0 and "raid" or "party") .. index .. "target")
  end
end

local function Health(unit, boss, guid)
  local entry, most = Entry(guid), UnitHealthMax(unit) or 0

  if now and now.boss == boss and not now.over and most > 0 and (entry == boss.must[1] or boss.any) then
    now.health = UnitHealth(unit) / most

    for index, part in ipairs(boss.parts) do
      if not now.parts[index] and now.health * 100 <= part + NEAR then
        now.parts[index] = true

        -- somebody who comes late doesn't need to hear about those that are long over
        if now.health * 100 > part - 1 then
          Tell("phase", part)
        end
      end
    end
  end
end

local listedAs = {}

local function Scan()
  if not On() then
    now = nil
    return
  elseif not IsInInstance() then
    if now then
      Over(false)
    end

    return
  end

  Ready()

  local fighting, dead = Group()
  local time = GetTime()

  if now then
    now.lost = now.lost or dead

    if fighting then
      now.calm = time
    elseif time - now.calm > CALM then
      Over(dead)
    end
  end

  EachTarget(function(unit)
    local boss, guid = Look(unit)

    if not boss then
      return
    elseif not now and fighting and UnitAffectingCombat(unit) then
      Begin(boss)
      now.listed = Listed(boss)
    end

    Health(unit, boss, guid)
  end)
end

-- What the boss does. event: what the log calls it. to: who it hits, if it's somebody
local function Does(id, name, cast, target)
  local fight, time = now, GetTime()
  local one = fight.have[name]
  local last = fight.last[name]

  -- what has a cast is counted by its casts, because what it does to everybody comes later and more than once
  if cast then
    fight.cast[name] = true
  elseif fight.cast[name] then
    return
  end

  if last and time - last < GAP then
    return
  end

  fight.last[name] = time

  if not one then
    local _, _, icon = GetSpellInfo(id)

    one = { name = name, id = id, icon = icon }
    fight.have[name] = one
  end

  -- remembered until the end of the fight
  fight.fresh = fight.fresh or {}
  fight.fresh[name] = fight.fresh[name] or { id = id, f = {}, a = {} }

  local fresh = fight.fresh[name]

  if last then
    insert(fresh.a, time - last)
  else
    insert(fresh.f, time - fight.at)
  end

  if not one.often then
    fight.bars[name] = nil
    Bar(fight, one, Next(one))

    if (one.spell or one.newa) and not Fights.Off(fight.boss, name) then
      Tell("does", one, target)
    end
  end

  -- what this one brings with it
  for _, other in pairs(fight.have) do
    local spell = other.spell

    if spell and spell.after and NameOf({ id = spell.after }) == name and not (spell.once and fight.told["after" .. other.name]) then
      fight.told["after" .. other.name] = true
      Bar(fight, other, spell.wait)
    elseif spell and spell.til and NameOf({ id = spell.til }) == name then
      fight.bars[other.name], other.spell = nil, nil
    end
  end
end

local stood, stoodAt = 0, -9            -- how often you were hit by what one shouldn't stand in

local HITS = { SPELL_DAMAGE = true, SPELL_PERIODIC_DAMAGE = true }
-- what the log's flags say about somebody, as the game numbers them
local HOSTILE, PLAYERS = 0x40, 0x100

local function Has(flags, bit)
  return floor((flags or 0) / bit) % 2 == 1
end

local function Line(_, event, from, _, flags, to, name, flagged, id, spell)
  if not now and not (event == "SPELL_CAST_START" or event == "SPELL_DAMAGE") or not On() then
    return
  end

  if event == "UNIT_DIED" then
    local boss = BossOf(to)

    if now and not now.over and boss == now.boss then
      now.dead[Entry(to)] = true

      local left = false

      for _, entry in ipairs(boss.must) do
        left = left or not now.dead[entry] and not boss.any
      end

      if not left then
        now.over = GetTime()
        Finish(true)
      end
    end

    return
  elseif not now then
    -- the log is faster than a look at everybody's target, but a boss who talks to himself isn't a fight
    local boss = IsInInstance() and BossOf(from)

    if boss and Group() and Has(flagged, PLAYERS) then
      Begin(boss)
      now.listed = Listed(boss)
    else
      return
    end
  end

  if now.over or not spell or Has(flags, PLAYERS) then
    return
  end

  local mine = BossOf(from) == now.boss
  local one = now.have[spell]

  -- his helpers count when what they do is in the list
  if not mine and not (one and one.spell and (Has(flags, HOSTILE) or from == nil or Entry(from))) then
    return
  end

  local me = to ~= nil and to == UnitGUID("player")

  if HITS[event] then
    if me and one and (one.kind == "v" or one.kind == "u") and not Fights.Off(now.boss, spell) then
      stood = GetTime() - stoodAt < 4 and stood + 1 or 1
      stoodAt = GetTime()

      if stood >= 2 then
        stood = 0
        Tell("out", one)
      end
    end

    if event == "SPELL_PERIODIC_DAMAGE" then
      return
    end
  elseif event == "SPELL_AURA_APPLIED" and me and one and one.kind and not Has(flags, PLAYERS) and (one.kind == "o" or one.kind == "s" or one.kind == "H" or one.kind == "d") and not Fights.Off(now.boss, spell) then
    Tell("you", one)
  end

  Does(id, spell, event == "SPELL_CAST_START" or event == "SPELL_CAST_SUCCESS", to and Has(flagged, PLAYERS) and name or nil)
end

-- A countdown to the pull

local function Lead(name)
  local raid = GetNumRaidMembers()

  for index = 1, raid do
    local who, rank = GetRaidRosterInfo(index)

    if who == name then
      return (rank or 0) > 0
    end
  end

  if raid == 0 then
    -- a party has no assistants, so there everybody may
    return name == UnitName("player") or UnitExists("party1") ~= nil and (UnitName("party1") == name or UnitName("party2") == name or UnitName("party3") == name or UnitName("party4") == name)
  end

  return false
end

function Fights.Pulling()
  return pull
end

local function SetPull(seconds, who)
  pull = seconds > 0 and { at = GetTime() + seconds, all = seconds, who = who } or nil
  Tell("pull", pull)
  BN.Changed()
end

-- seconds: 0 calls it off
function Fights.Pull(seconds)
  seconds = max(0, min(PULLS, floor(tonumber(seconds) or 10)))

  local raid = GetNumRaidMembers() > 0

  if not On() then
    BN.Say("Moo's Bossmods is switched off.")
  elseif raid and not Lead(UnitName("player")) then
    BN.Say("In a raid only the leader and the assistants can count down to a pull.")
  elseif UnitAffectingCombat("player") and seconds > 0 then
    BN.Say("Not in the middle of a fight.")
  else
    SetPull(seconds, UnitName("player"))

    if raid or GetNumPartyMembers() > 0 then
      SendAddonMessage(PREFIX, "pull;" .. seconds, raid and "RAID" or "PARTY")
    end
  end
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, _, from)
  if prefix == PREFIX and from ~= UnitName("player") and On() then
    local seconds = tonumber(match(text or "", "^pull;(%d+)$"))

    if seconds and seconds <= PULLS and Lead(from) and not UnitAffectingCombat("player") then
      SetPull(seconds, from)
    end
  end
end)

-- What time brings: bars that are over, and words before something comes

local function Tick()
  local fight, time = trying or now, GetTime()

  if pull and time >= pull.at then
    pull = nil
    Tell("go")
  end

  if trying and time > trying.ends then
    Fights.Try(nil)
    return
  elseif not fight or fight.over then
    return
  end

  for name, bar in pairs(fight.bars) do
    local advice = bar.kind and Fights.KINDS[bar.kind]

    if advice and advice[3] and not bar.told and bar.at - bar.from > SOON * 2 and Left(bar.at) <= SOON then
      bar.told = true
      Tell("soon", bar)
    end

    if (bar.loop or trying) and time >= bar.at then
      local one = fight.have[name]

      if trying or one.spell and not bar.old then
        Tell("does", one)
      end

      if one.spell then
        Bar(fight, one, Next(one))
      end

      -- no other one after it
      if fight.bars[name] == bar then
        fight.bars[name] = nil
      end
    elseif time > bar.high + LATE then
      fight.bars[name] = nil
    end
  end

  if fight.berserk then
    for _, mark in ipairs({ 60, 10 }) do
      local left = Left(fight.berserk)

      if left <= mark and left > mark - 2 and not fight.told[mark] then
        fight.told[mark] = true
        Tell("berserk", mark)
      end
    end
  end
end

-- the bars of right now, the next one first: { name, icon, left, all, late = it can come any moment, kind }
function Fights.Bars()
  local list, time, fight = {}, GetTime(), trying or now

  if pull then
    list[1] = { name = "Pull", icon = "Interface\\Icons\\Ability_Warrior_Charge", left = pull.at - time, all = pull.all, pull = true }
  end

  if fight and not fight.over then
    for _, bar in pairs(fight.bars) do
      list[#list + 1] = { name = bar.name, icon = bar.icon, left = max(0, bar.at - time), all = max(1, bar.at - bar.from), late = time >= bar.at, kind = bar.kind }
    end

    if fight.berserk and fight.berserk > time then
      list[#list + 1] = { name = "Berserk", icon = "Interface\\Icons\\Racial_Troll_Berserk", left = fight.berserk - time, all = fight.berserk - fight.at, berserk = true }
    end
  end

  sort(list, function(one, other)
    if one.left ~= other.left then
      return one.left < other.left
    end

    return one.name < other.name
  end)

  return list
end

-- A made-up fight of half a minute, to see how it looks and to put it where you want it. nil ends it.
function Fights.Try(boss)
  if now then
    return false
  elseif trying and not boss then
    local fight = trying

    trying = nil
    Tell("end", fight)
  elseif boss then
    trying = Make(boss, Fights.LastMode(boss))
    trying.ends = GetTime() + 30

    -- soon enough to see something of it
    local at = 4

    for _, one in ipairs(Fights.Spells(boss)) do
      if not one.often and at <= 28 and not Fights.Off(boss, one.name) then
        Bar(trying, one, at + 2)
        at = at + 4
      end
    end

    Tell("begin", trying)
  end

  BN.Changed()

  return true
end

BN.Log(Line, "SPELL_CAST_START", "SPELL_CAST_SUCCESS", "SPELL_AURA_APPLIED", "SPELL_SUMMON", "SPELL_DAMAGE", "SPELL_PERIODIC_DAMAGE", "UNIT_DIED")

BN.Start(function()
  BN.Every(LOOK, function() BN.Safe(Scan) end)
  BN.Every(0.1, function() BN.Safe(Tick) end)
end)
