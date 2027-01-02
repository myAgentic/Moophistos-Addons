-- Moo's Meter: who does how much. The game tells every blow within reach, and here they're added up, fight by fight: damage, healing, what one takes, deaths, kicks and dispels.
--
-- On Ebonhold a good part of the damage comes from Echoes and affixes, but the game only says the name of what they set off: "Darkburst", not "Twilight Equilibrium". The text of an Echo says what it sets off, so
-- a name that isn't one of your own spells is looked up in the texts of your Echoes and affixes, and its damage counts for the one that has it in there. That works in every language, and also for new ones.
--
-- A test of your own damage has a clean start: the clock begins with your first blow after the button, only your blows count, and it ends to the second.
--
-- Two things keep the game's lines away. They sometimes just stop, on every client of this version, until somebody empties their list: see Stuck. And what somebody does far away is never told: so everybody with
-- this addon tells his group how much he has done himself, see Told.

local _, BN = ...
local CreateFrame = MooSize.Frame

local band = bit.band
local floor, max, min = math.floor, math.max, math.min
local concat, find, format, gsub, lower, sub = table.concat, string.find, string.format, string.gsub, string.lower, string.sub

local MINE, GROUP, PLAYER = 1, 7, 0x400 -- of the flags that the game gives to everybody in its lines: yours, one of the group (you, party, raid), and a player
local FRIEND = 0x10
local THEIRS = 0x500                    -- a player, or something that belongs to one
local KEPT, GREAT = 14, 14              -- so many fights stay, and so many against bosses
local IDLE = 3                          -- seconds without a blow until a fight is over, when nobody is fighting any more
local LEAST = 8                         -- a shorter one is only in the sum, unless it was a boss
local AGAIN = 20                        -- seconds until your Echoes and affixes are looked up again
local TESTS = 30                        -- so many tests of each character stay
local CALM = 12                         -- a test without a blow for so long is given up
local MELEE, SHOT = 6603, 75
local MUTE, EMPTIES = 1.5, 5            -- so many seconds may the lines be missing although somebody loses health, and from one emptying of their list to the next one
local REACH = 200                       -- so many yards away the game should still tell what happens, as far as it lets us
local PREFIX, TELLS = "BULLM", 2        -- what you've done yourself, for the others in your group: every so many seconds
local PAUSE = 3                         -- a longer gap between two blows of yours isn't fighting
local SOME = 0.03                       -- a smaller part of somebody's sum than this that nobody has seen here isn't worth a line

local Meter = { fights = {}, KINDS = { "own", "echo", "affix", "pet", "other" }, TIMES = { 30, 60, 180, 300 } }

BN.Meter = Meter

local now                               -- the fight that's going on: { at, started, last, name, boss, torment, zone, people = { guid -> person }, foes = { name -> damage }, inside }
local all                               -- all of them since you've cleared it, or since this dungeon began: the same, with time = how long all of them were together
local owners = {}                       -- the number of a pet, a totem or a guardian -> the number of its master
local owned = 0                         -- how many there are. Every totem has a number of its own, so without an end there would be thousands after an evening.
local ENOUGH = 300
local classes = {}                      -- the number of a player -> { name, class }
local origins = {}                      -- the number of a player -> { at, list = { { name, text, kind, icon } }, found = { name of a blow -> { kind, parent, icon } } }
local test                              -- { state = "ready", "runs" or "done", seconds, started, last, person, foes, foreign, ... }
local bosses = {}                       -- the names of those that the game calls a boss
local lookedAt = -99
local sum = 0                           -- goes up with everything that's new, so that nobody draws the same twice

local function Time()
  return GetTime()
end

-- Everybody has books: skills, heals and hurts, each one name of a blow -> { name, id, amount, hits, crits, top, over }. pets: name of a pet -> such a book.
local function Person(guid, name, class)
  return { guid = guid, name = name, class = class, damage = 0, healing = 0, over = 0, taken = 0, deaths = 0, kicks = 0, dispels = 0, skills = {}, pets = {}, heals = {}, hurts = {}, heard = {}, far = {} }
end

-- Something more that the game has said about somebody. heard: what came from the game. far: what he says about himself. The higher one counts.
local function Count(person, what, much)
  person.heard[what] = (person.heard[what] or 0) + much
  person[what] = max(person.heard[what], person.far[what] or 0)
end

local function Group(run)
  run("player", "pet")

  local raid = GetNumRaidMembers() or 0

  for index = 1, raid > 0 and raid or GetNumPartyMembers() or 0 do
    run((raid > 0 and "raid" or "party") .. index, (raid > 0 and "raidpet" or "partypet") .. index)
  end
end

local function Owns(pet, master)
  if master and not owners[pet] then
    owned = owned + 1
  end

  owners[pet] = master
end

local function Look()
  if Time() - lookedAt < 1 then
    return
  end

  lookedAt = Time()
  Group(function(unit, pet)
    local guid, his = UnitGUID(unit), UnitGUID(pet)

    if guid and his then
      Owns(his, guid)
    end

    if guid and not (classes[guid] and classes[guid].class) then
      classes[guid] = { name = UnitName(unit), class = select(2, UnitClass(unit)) }
    end
  end)
end

local function Class(guid, name)
  local one = classes[guid]

  if not one or not one.class then
    local class = GetPlayerInfoByGUID and select(2, GetPlayerInfoByGUID(guid)) or guid == UnitGUID("player") and BN.class or nil

    if class then
      classes[guid] = { name = name, class = class }
    else
      Look()
    end
  end

  return classes[guid] and classes[guid].class
end

-- Whose blow is it? The number of the player and his name, and the name of the pet when it was one.
local function Who(guid, name, flags)
  if band(flags, PLAYER) ~= 0 then
    return guid, name
  end

  local owner = owners[guid]

  if not owner then
    if band(flags, MINE) ~= 0 then
      owner = UnitGUID("player")
    else
      Look()
      owner = owners[guid]
    end

    Owns(guid, owner)
  end

  -- a totem of a pet, or something that a guardian has called
  if owner and owners[owner] then
    owner = owners[owner]
  end

  return owner, owner and (classes[owner] and classes[owner].name or owner == UnitGUID("player") and BN.name) or nil, name
end

local function Torment()
  return BN.Torment.Now() or 0
end

-- where one is, in words
local function Place()
  return GetInstanceInfo and IsInInstance() and (GetInstanceInfo()) or GetZoneText() or ""
end

local function Fight()
  local raid = GetNumRaidMembers() or 0

  return { at = time(), started = Time(), last = Time(), torment = Torment(), zone = Place(), inside = IsInInstance() and true or nil, count = raid > 0 and raid or (GetNumPartyMembers() or 0) + 1, people = {}, foes = {} }
end

local function Of(fight, guid, name)
  local person = fight.people[guid]

  if not person then
    person = Person(guid, name, Class(guid, name))
    fight.people[guid] = person
  end

  person.class = person.class or classes[guid] and classes[guid].class

  return person
end

local function Put(book, name, id, amount, critical, over)
  local one = book[name]

  if not one then
    one = { name = name, id = id, amount = 0, hits = 0, crits = 0, top = 0, over = 0 }
    book[name] = one
  end

  one.amount, one.hits, one.over = one.amount + amount, one.hits + 1, one.over + (over or 0)

  if critical then
    one.crits = one.crits + 1
  end

  if amount > one.top then
    one.top = amount
  end
end

-- For the fight log, see Logs.lua: whom you've hit yourself, and how long you've been at it. A fight with a player doesn't go in there.
local function Mine(person, name, flags, amount)
  local foes = person.foes or {}

  person.active = (person.active or 0) + min(PAUSE, Time() - (person.hitAt or Time()))
  person.foes, person.hitAt = foes, Time()
  foes[name or "?"] = (foes[name or "?"] or 0) + amount

  if band(flags, THEIRS) ~= 0 then
    now.players = true
  end
end

local function Book(person, pet)
  if not pet then
    return person.skills
  end

  person.pets[pet] = person.pets[pet] or {}

  return person.pets[pet]
end

-- The game's lines

local function Blow(source, sourceName, sourceFlags, dest, destName, destFlags, id, name, amount, overkill, absorbed, critical)
  amount = tonumber(amount) or 0

  -- what somebody of the group does. What goes beyond the last bit of health didn't hurt anybody any more.
  if band(sourceFlags, GROUP) ~= 0 and band(destFlags, FRIEND) == 0 then
    local real = amount - max(0, tonumber(overkill) or 0) + (tonumber(absorbed) or 0)
    local guid, who, pet = Who(source, sourceName, sourceFlags)

    if guid and who and real > 0 then
      now = now or Fight()
      now.last = Time()
      now.foes[destName or "?"] = (now.foes[destName or "?"] or 0) + real

      local person = Of(now, guid, who)

      Count(person, "damage", real)
      Put(Book(person, pet), name, id, real, critical)

      if guid == UnitGUID("player") then
        Mine(person, destName, destFlags, real)
      end

      if test and test.state ~= "done" and guid == test.person.guid then
        if test.state == "ready" then
          test.state, test.started, test.at, test.torment = "runs", Time(), time(), Torment()
        end

        test.last = Time()

        if test.last - test.started <= test.seconds then
          test.person.damage = test.person.damage + real
          test.foes[destName or "?"] = (test.foes[destName or "?"] or 0) + real
          test.players = test.players or band(destFlags, THEIRS) ~= 0
          Put(Book(test.person, pet), name, id, real, critical)
        end
      end

      sum = sum + 1
    end
  end

  -- and what somebody of the group takes
  if band(destFlags, GROUP) ~= 0 and band(destFlags, PLAYER) ~= 0 and (now or band(sourceFlags or 0, GROUP) == 0 and source) then
    local hurt = amount + (tonumber(absorbed) or 0)

    if hurt > 0 then
      now = now or Fight()

      local person = Of(now, dest, destName)

      now.last = Time()
      Count(person, "taken", hurt)
      Put(person.hurts, (sourceName and sourceName ~= destName and sourceName .. ": " or "") .. name, id, hurt, critical)
      sum = sum + 1
    end
  end
end

local function Heal(source, sourceName, sourceFlags, _, _, _, id, name, _, amount, over, _, critical)
  if not now or band(sourceFlags, GROUP) == 0 then
    return
  end

  local guid, who, pet = Who(source, sourceName, sourceFlags)

  if guid and who then
    local person, lost = Of(now, guid, who), max(0, tonumber(over) or 0)
    local real = max(0, (tonumber(amount) or 0) - lost)

    Count(person, "healing", real)
    person.over = person.over + lost
    Put(person.heals, pet and pet .. ": " .. name or name, id, real, critical, lost)
    sum = sum + 1
  end
end

-- kicks and dispels: only how many
local function Tally(what)
  return function(source, sourceName, sourceFlags)
    if now and band(sourceFlags, GROUP) ~= 0 then
      local guid, who = Who(source, sourceName, sourceFlags)

      if guid and who then
        local person = Of(now, guid, who)

        person[what] = person[what] + 1
        sum = sum + 1
      end
    end
  end
end

local function Spell(source, sourceName, sourceFlags, dest, destName, destFlags, id, name, _, amount, overkill, _, _, _, absorbed, critical)
  Blow(source, sourceName, sourceFlags, dest, destName, destFlags, id, name or "?", amount, overkill, absorbed, critical)
end

local melee, falling                    -- what the game calls these

local EVENTS = {
  SWING_DAMAGE = function(source, sourceName, sourceFlags, dest, destName, destFlags, amount, overkill, _, _, _, absorbed, critical)
    melee = melee or GetSpellInfo(MELEE) or "Attack"
    Blow(source, sourceName, sourceFlags, dest, destName, destFlags, MELEE, melee, amount, overkill, absorbed, critical)
  end,
  RANGE_DAMAGE = Spell, SPELL_DAMAGE = Spell, SPELL_PERIODIC_DAMAGE = Spell, DAMAGE_SHIELD = Spell, DAMAGE_SPLIT = Spell,
  SPELL_HEAL = Heal, SPELL_PERIODIC_HEAL = Heal,
  SPELL_INTERRUPT = Tally("kicks"), SPELL_DISPEL = Tally("dispels"), SPELL_STOLEN = Tally("dispels"),
  ENVIRONMENTAL_DAMAGE = function(_, _, _, dest, destName, destFlags, kind, amount)
    if now then
      falling = "ACTION_ENVIRONMENTAL_DAMAGE_" .. tostring(kind)
      Blow(nil, nil, 0, dest, destName, destFlags, nil, _G[falling] or tostring(kind), amount)
    end
  end,
  SPELL_SUMMON = function(source, _, sourceFlags, dest)
    if band(sourceFlags, GROUP) ~= 0 then
      Owns(dest, band(sourceFlags, PLAYER) ~= 0 and source or owners[source] or band(sourceFlags, MINE) ~= 0 and UnitGUID("player") or nil)
    end
  end,
  UNIT_DIED = function(_, _, _, dest, destName, destFlags)
    if now and band(destFlags, GROUP) ~= 0 and band(destFlags, PLAYER) ~= 0 then
      local person = Of(now, dest, destName)

      Count(person, "deaths", 1)
      sum = sum + 1
    elseif now and band(destFlags, THEIRS) == 0 then
      now.gone = now.gone or {}
      now.gone[destName or "?"] = true
    end
  end,
}

local lineAt = 0                        -- when the game's last line has come

local function Heard(_, _, _, event, source, sourceName, sourceFlags, dest, destName, destFlags, ...)
  local run = EVENTS[event]

  lineAt = Time()

  if run then
    run(source, sourceName, sourceFlags or 0, dest, destName, destFlags or 0, ...)
  end
end

-- One fight after the other

-- all of a fight into another one
local function Join(to, from)
  for guid, one in pairs(from.people) do
    local person = to.people[guid]

    if not person then
      person = Person(guid, one.name, one.class)
      to.people[guid] = person
    end

    person.class = person.class or one.class

    for _, what in ipairs({ "damage", "healing", "over", "taken", "deaths", "kicks", "dispels" }) do
      person[what] = person[what] + one[what]
    end

    local function Books(mine, his)
      for name, skill in pairs(his) do
        local sum_ = mine[name]

        if not sum_ then
          sum_ = { name = skill.name, id = skill.id, amount = 0, hits = 0, crits = 0, top = 0, over = 0 }
          mine[name] = sum_
        end

        sum_.amount, sum_.hits, sum_.crits, sum_.top, sum_.over = sum_.amount + skill.amount, sum_.hits + skill.hits, sum_.crits + skill.crits, max(sum_.top, skill.top), sum_.over + skill.over
      end
    end

    Books(person.skills, one.skills)
    Books(person.heals, one.heals)
    Books(person.hurts, one.hurts)

    for pet, book in pairs(one.pets) do
      Books(Book(person, pet), book)
    end
  end

  for name, damage in pairs(from.foes) do
    to.foes[name] = (to.foes[name] or 0) + damage
  end

  to.time = (to.time or 0) + Meter.Length(from)
  to.last, to.torment = from.last, from.torment
end

-- how long a fight took, in seconds: at least one
function Meter.Length(fight)
  return max(1, fight.time or (fight == now and Time() - fight.last < IDLE and Time() or fight.last) - fight.started)
end

local function Name(fight)
  local best, most, count = nil, 0, 0

  for name, damage in pairs(fight.foes) do
    count = count + 1

    if damage > most or damage == most and best and name < best then
      best, most = name, damage
    end

    if bosses[name] then
      fight.boss = name
    end
  end

  fight.name = fight.boss or best or "?"
  fight.more = count > 1 and not fight.boss and count - 1 or nil
end

local function Keep(fight)
  local fights, count, great = Meter.fights, 0, 0

  table.insert(fights, 1, fight)

  for index = #fights, 1, -1 do
    count, great = count + (fights[index].boss and 0 or 1), great + (fights[index].boss and 1 or 0)
  end

  -- the oldest ones go, those against bosses only among themselves
  for index = #fights, 1, -1 do
    if fights[index].boss and great > GREAT then
      great = great - 1
      table.remove(fights, index)
    elseif not fights[index].boss and count > KEPT then
      count = count - 1
      table.remove(fights, index)
    end
  end
end

local TellMine

local function Close()
  local fight = now

  TellMine(true)
  now = nil
  Name(fight)
  fight.time = max(1, fight.last - fight.started)
  all = all or Fight()
  Join(all, fight)

  if fight.time >= LEAST or fight.boss then
    Keep(fight)
  end

  Meter.latest = fight
  sum = sum + 1
  BN.Safe(BN.Logs.Fight, fight)

  -- a new beginning for those: the pets of your group are found again with the next blow
  if owned > ENOUGH then
    owned, lookedAt = 0, -9
    wipe(owners)
  end
end

local function Fighting()
  local yes = false

  Group(function(unit) yes = yes or UnitAffectingCombat(unit) end)

  return yes
end

-- Who has a skull instead of a level is a boss, and who's in the game's own frames for them, too. And those of the server's list for this dungeon: they have a level there.
local LOOKS = { "target", "focus", "boss1", "boss2", "boss3", "boss4", "mouseover" }

local function Bosses()
  if not now then
    return
  end

  local _, list = BN.BossList()

  for _, boss in ipairs(list or {}) do
    bosses[strtrim(boss.name or "")] = true
  end

  for _, unit in ipairs(LOOKS) do
    if UnitExists(unit) and UnitCanAttack("player", unit) and (sub(unit, 1, 4) == "boss" or UnitLevel(unit) == -1 or UnitClassification(unit) == "worldboss") and UnitName(unit) then
      bosses[UnitName(unit)] = true
    end
  end
end

-- The game's lines can stop in the middle of a session, and then no addon hears anything any more until their list has been emptied. One sees it when an enemy of somebody in the group loses health and not a
-- single line comes. The game's own window for them is empty after that, nothing else happens.
local health = {}                       -- the one that somebody is fighting: unit -> { number, health }
local hurtAt, emptiedAt                 -- since when somebody loses health without a line, and when the list has been emptied the last time

local foes = { player = "target" }      -- unit -> the word for its target
local hurt

local function Bleeds(unit)
  local foe = foes[unit]

  if not foe then
    foe = unit .. "target"
    foes[unit] = foe
  end

  local guid, before = UnitExists(foe) and UnitCanAttack("player", foe) and UnitGUID(foe) or nil, health[unit]

  if not guid then
    health[unit] = nil
  elseif before then
    local left = UnitHealth(foe) or 0

    hurt = hurt or before[1] == guid and left < before[2]
    before[1], before[2] = guid, left
  else
    health[unit] = { guid, UnitHealth(foe) or 0 }
  end
end

local function Stuck()
  hurt = false
  Group(Bleeds)

  if hurt then
    hurtAt = hurtAt or Time()
  end

  if hurtAt and lineAt > hurtAt - 0.5 then
    hurtAt = nil
  elseif hurtAt and Time() - hurtAt > MUTE and Time() - (emptiedAt or -99) > EMPTIES then
    hurtAt, emptiedAt = nil, Time()
    CombatLogClearEntries()
  end
end

-- How far away something may happen so that the game still tells it: 50 yards, as long as nobody says more. Not every client knows all of these words. What was there before comes back when this module goes off.
local FAR = { "CombatLogRangeParty", "CombatLogRangePartyPet", "CombatLogRangeFriendlyPlayers", "CombatLogRangeFriendlyPlayersPets", "CombatLogRangeCreature", "CombatDeathLogRange" }

local function Reach(on)
  local before = BN.Under(BN.db, "reach")

  for _, name in ipairs(FAR) do
    local ok, value = pcall(GetCVar, name)

    value = ok and tonumber(value) or nil

    if on and value and value < REACH then
      before[name] = before[name] or value
      pcall(SetCVar, name, tostring(REACH))
    elseif not on and before[name] then
      pcall(SetCVar, name, tostring(before[name]))
      before[name] = nil
    end
  end
end

-- What you've done yourself, for everybody in your group who's too far away to hear it: "now;seconds;damage;healing;taken;deaths;is it a boss;zone;enemy", and with "end" when the fight is over
local toldAt, toldSum = -99, nil

TellMine = function(ends)
  local me = now and now.people[UnitGUID("player")]
  local raid = GetNumRaidMembers() > 0

  if not me or not raid and GetNumPartyMembers() == 0 or not ends and Time() - toldAt < TELLS then
    return
  end

  local much = me.heard.damage or 0
  local all_ = much + (me.heard.healing or 0) + (me.heard.taken or 0) + (me.heard.deaths or 0)

  -- the same as before, or nothing at all
  if all_ == 0 or not ends and all_ == toldSum then
    return
  end

  Name(now)
  toldAt, toldSum = Time(), not ends and all_ or nil
  SendAddonMessage(PREFIX, format("%s;%.0f;%.0f;%.0f;%.0f;%.0f;%d;%s;%s", ends and "end" or "now", now.last - now.started, much, me.heard.healing or 0, me.heard.taken or 0, me.heard.deaths or 0, now.boss and 1 or 0,
    GetRealZoneText() or "", now.name), raid and "RAID" or "PARTY")
end

-- And what somebody else says about himself. Only when he's in the same place: what he does elsewhere is a fight of his own.
local WHAT = { "damage", "healing", "taken", "deaths" }

local function Told(name, text)
  local kind, long, damage, healing, taken, deaths, boss, place, foe = string.match(text, "^(%a+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d);([^;|]*);([^;|]*)$")
  local who

  BN.Mates.Others(function(unit) who = who or UnitName(unit) == name and unit or nil end)

  if not kind or not who or place ~= GetRealZoneText() then
    return
  end

  local guid, fight = UnitGUID(who), now
  local values = { tonumber(damage), tonumber(healing), tonumber(taken), tonumber(deaths) }

  long = tonumber(long)

  -- the end of a fight that's over here, too: what he has done is all here already
  if not fight and kind == "end" then
    return
  elseif not fight then
    fight = Fight()
    now = fight
  end

  local person = Of(fight, guid, name)
  local far = person.far

  person.class = person.class or select(2, UnitClass(who))

  -- he has begun with the next one: what he has said before that stays
  if far.long and long < far.long then
    for _, what in ipairs(WHAT) do
      far.before[what] = (far.before[what] or 0) + far.last[what]
    end
  end

  far.before, far.last, far.long = far.before or {}, {}, kind == "now" and long or 1e9

  for index, what in ipairs(WHAT) do
    far.last[what] = values[index]
    far[what] = (far.before[what] or 0) + values[index]
    person[what] = max(person.heard[what] or 0, far[what])
  end

  -- it has begun when the first one of the group has hit something
  fight.started, fight.last = min(fight.started, Time() - long), kind == "now" and Time() or fight.last

  if foe ~= "" then
    fight.foes[foe] = max(fight.foes[foe] or 0, values[1])
    bosses[foe] = boss == "1" or bosses[foe]
  end

  sum = sum + 1
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix == PREFIX and (way == "PARTY" or way == "RAID") and type(text) == "string" and sender ~= BN.name and Meter.on then
    Told(sender, text)
  end
end)

-- the fight that's going on, or the last one
function Meter.Now()
  return now or Meter.latest
end

function Meter.Runs()
  return now ~= nil
end

-- everything since the last time that somebody has cleared it
function Meter.All()
  if not now then
    return all
  end

  local both = Fight()

  both.at, both.started, both.zone = all and all.at or now.at, all and all.started or now.started, all and all.zone or now.zone

  if all then
    Join(both, all)
  end

  Join(both, now)

  return both
end

function Meter.Clear()
  all, Meter.latest, Meter.fights = nil, nil, {}
  now = now and Fight() or nil
  sum = sum + 1
end

function Meter.Sum()
  return sum
end

-- What a fight is called, and the rest in small letters: "3:12, Torment IV"
function Meter.Title(fight)
  if fight == all or fight.time and not fight.name then
    return BN.Speak("Everything in %s", fight.zone or "?")
  elseif not fight.name then
    Name(fight)
  end

  return fight.more and BN.Speak("%s and %d more", BN.Tongue(fight.name), fight.more) or BN.Tongue(fight.name)
end

function Meter.Level(torment)
  return (torment or 0) > 0 and "Torment " .. MooLadder.Roman(torment) or "Normal"
end

-- Who has done how much

local VALUES = {
  damage = function(person) return person.damage end, dps = function(person) return person.damage end, healing = function(person) return person.healing end, taken = function(person) return person.taken end,
  deaths = function(person) return person.deaths end, kicks = function(person) return person.kicks + person.dispels end,
}

Meter.MODES = { { "damage", "Damage" }, { "dps", "DPS" }, { "healing", "Healing" }, { "taken", "Damage taken" }, { "deaths", "Deaths" }, { "kicks", "Kicks and dispels" } }

-- { { person, value, share = of all, rate = in a second }, ... }, the highest first, and the sum of all
function Meter.Ranks(fight, mode)
  local list, total, value = {}, 0, VALUES[mode] or VALUES.damage

  if not fight then
    return list, 0
  end

  local long = Meter.Length(fight)

  for _, person in pairs(fight.people) do
    local much = value(person)

    if much > 0 then
      list[#list + 1] = { person = person, value = much, rate = much / long }
      total = total + much
    end
  end

  table.sort(list, function(a, b)
    if a.value ~= b.value then
      return a.value > b.value
    end

    return a.person.name < b.person.name
  end)

  for _, one in ipairs(list) do
    one.share = one.value / total
  end

  return list, total
end

-- your own damage in a second, of a fight or of nothing
function Meter.Mine(fight)
  local me = fight and fight.people[UnitGUID("player")]

  return me and me.damage / Meter.Length(fight) or 0
end

-- Where it comes from

-- a name as a whole word in a text
local function Has(text, name)
  local from, to = find(text, name, 1, true)

  while from do
    if not find(sub(text, from - 1, from - 1), "[%a\128-\255]") and not find(sub(text, to + 1, to + 1), "[%a\128-\255]") then
      return true
    end

    from, to = find(text, name, to + 1, true)
  end

  return false
end

-- The Echoes and the affixes of a player with their texts: yours, or those of somebody whose build is known
local function Sources(guid)
  local list, class = {}, classes[guid] and classes[guid].class
  local mine = guid == UnitGUID("player")
  local groups, affixes = {}, {}

  if mine then
    class = BN.class

    for group in pairs((BN.Echoes.Mine())) do
      groups[#groups + 1] = group
    end

    for family in pairs((BN.WornAffixes())) do
      affixes[#affixes + 1] = family
    end
  else
    local build = classes[guid] and class and BN.Live.Known(classes[guid].name, class)

    for _, one in ipairs(build and build.echoes or {}) do
      groups[#groups + 1] = type(one) == "table" and one.group or one
    end

    for _, family in ipairs(build and build.affixes or {}) do
      affixes[#affixes + 1] = family
    end
  end

  local whole = true

  for _, group in ipairs(groups) do
    local echo = BN.Echoes.Echo(group, class)

    if echo then
      local text = BN.SpellText(echo.ids[echo.best])

      whole = whole and text ~= ""
      list[#list + 1] = { kind = "echo", name = echo.name, icon = echo.icon, text = text, group = group }
    end
  end

  for _, family in ipairs(affixes) do
    local affix = BN.Affix(family)

    if affix then
      list[#list + 1] = { kind = "affix", name = affix.name, icon = affix.icon, text = affix.what or "" }
    end
  end

  table.sort(list, function(a, b)
    if a.kind ~= b.kind then
      return a.kind == "echo"
    end

    return a.name < b.name
  end)

  return list, whole
end

local OWN = { kind = "own" }

-- What a blow counts for: { kind = "own", "echo", "affix" or "other", name = of the Echo or the affix, icon }
function Meter.Origin(guid, name, id)
  local mine = guid == UnitGUID("player")
  local one = origins[guid]

  if not one or Time() - one.at > AGAIN and (mine or not one.whole) then
    local list, whole = Sources(guid)

    one = { at = Time(), list = list, whole = whole, found = {} }
    origins[guid] = one
  end

  local known = one.found[name]

  if known then
    return known
  end

  -- the Echo itself has the same name
  for _, source in ipairs(one.list) do
    if lower(source.name) == lower(name) then
      known = source
      break
    end
  end

  -- a spell out of your own book, and what everybody can: hitting and shooting
  if not known and (id == MELEE or id == SHOT or mine and GetSpellInfo(name)) then
    known = OWN
  end

  for _, source in ipairs(not known and #name > 3 and one.list or {}) do
    if Has(source.text, name) then
      known = source
      break
    end
  end

  -- of others only the names of their Echoes are sure
  known = known or (mine and { kind = "other" } or OWN)
  one.found[name] = known

  return known
end

-- The parts of somebody's damage: { { name, icon, kind, amount, share, hits, crits, top, parts = what an Echo has set off }, ... }, the highest first, and the sums: kind -> amount.
-- what: "damage", "healing" or "taken"
function Meter.Parts(person, what)
  local list, kinds, by, total = {}, {}, {}, 0

  local function Add(skill, kind, parent, icon, pet)
    local key = pet and "pet " .. pet .. " " .. skill.name or parent and kind .. " " .. parent or "skill " .. skill.name
    local part = by[key]

    if not part then
      part = { name = pet and pet .. ": " .. skill.name or parent or skill.name, icon = icon or select(3, GetSpellInfo(skill.id or 0)), kind = kind, amount = 0, hits = 0, crits = 0, top = 0, over = 0, skill = pet and skill.name or nil, id = not parent and skill.id or nil, parts = {} }
      by[key] = part
      list[#list + 1] = part
    end

    part.amount, part.hits, part.crits, part.top, part.over = part.amount + skill.amount, part.hits + skill.hits, part.crits + skill.crits, max(part.top, skill.top), part.over + skill.over
    part.parts[#part.parts + 1] = skill
    kinds[kind] = (kinds[kind] or 0) + skill.amount
    total = total + skill.amount
  end

  if what == "healing" or what == "taken" then
    for _, skill in pairs(what == "healing" and person.heals or person.hurts) do
      local from = what == "healing" and Meter.Origin(person.guid, skill.name, skill.id) or OWN

      Add(skill, from.kind, from.name, from.icon)
    end
  else
    for _, skill in pairs(person.skills) do
      local from = Meter.Origin(person.guid, skill.name, skill.id)

      Add(skill, from.kind, from.name, from.icon)
    end

    for pet, book in pairs(person.pets) do
      for _, skill in pairs(book) do
        Add(skill, "pet", nil, nil, pet)
      end
    end
  end

  -- what he has done too far away: he only says how much
  local far = (what == "healing" and person.healing or what == "taken" and person.taken or person.damage) - total

  if far > SOME * (far + total) and far > 0.5 then
    Add({ name = BN.Tongue("Too far away to see"), amount = far, hits = 0, crits = 0, top = 0, over = 0 }, "other")
  end

  table.sort(list, function(a, b)
    if a.amount ~= b.amount then
      return a.amount > b.amount
    end

    return a.name < b.name
  end)

  for _, part in ipairs(list) do
    part.share = total > 0 and part.amount / total or 0
    table.sort(part.parts, function(a, b) return a.amount > b.amount end)
  end

  return list, kinds, total
end

-- The test

-- Buffs that somebody else has put on you: with them it isn't only your own damage
local function Foreign()
  local list = {}

  for index = 1, 40 do
    local name, _, _, _, _, _, _, caster = UnitBuff("player", index)

    if not name then
      break
    elseif caster and not UnitIsUnit(caster, "player") and caster ~= "pet" and caster ~= "vehicle" then
      list[#list + 1] = name
    end
  end

  return list
end

Meter.Foreign = Foreign

function Meter.Test()
  return test
end

-- Your own tests, the newest one first
function Meter.Tests()
  return BN.Under(BN.me, "meter")
end

function Meter.Start(seconds)
  test = { state = "ready", seconds = seconds or Meter.TIMES[2], person = Person(UnitGUID("player"), BN.name, BN.class), foes = {}, foreign = {}, since = Time() }
  sum = sum + 1
  BN.Changed()
end

function Meter.Stop()
  test = nil
  sum = sum + 1
  BN.Changed()
end

local function Finish()
  local one = test
  local parts, kinds, total = Meter.Parts(one.person, "damage")
  local hits, crits, top = 0, 0, {}
  local foe, most, foes = nil, 0, 0

  for name, damage in pairs(one.foes) do
    foes = foes + 1

    if damage > most then
      foe, most = name, damage
    end
  end

  for index, part in ipairs(parts) do
    hits, crits = hits + part.hits, crits + part.crits

    if index <= 6 then
      top[index] = { part.name, part.kind, floor(part.share * 1000 + 0.5) / 10 }
    end
  end

  local shares = {}

  for kind, amount in pairs(kinds) do
    shares[kind] = total > 0 and floor(amount / total * 1000 + 0.5) / 10 or 0
  end

  local build = BN.Build()

  one.state = "done"
  one.result = { at = one.at, seconds = one.seconds, damage = total, dps = total / one.seconds, foe = foe, foes = foes, torment = one.torment, build = build and build.name or nil, shares = shares, top = top, hits = hits,
    crits = crits, foreign = #one.foreign > 0 and concat(one.foreign, ", ", 1, min(4, #one.foreign)) or nil }

  local tests = Meter.Tests()

  table.insert(tests, 1, one.result)

  while #tests > TESTS do
    table.remove(tests)
  end

  sum = sum + 1

  if now then
    now.tested = true
  end

  BN.Safe(BN.Logs.Test, one)
  PlaySound("ReadyCheck")
  BN.Changed()
end

-- the last one with the same length, to see whether something has made a difference
function Meter.Before(result)
  local seen = false

  for _, one in ipairs(Meter.Tests()) do
    if one == result then
      seen = true
    elseif seen and one.seconds == result.seconds then
      return one
    end
  end
end

local function Watch()
  if not test then
    return
  elseif test.state == "runs" then
    local passed = Time() - test.started

    if passed >= test.seconds then
      Finish()
    elseif Time() - test.last > CALM then
      -- nobody hits anything any more
      Meter.Stop()
      BN.Say("The test has stopped, because there was no blow of yours for %d seconds.", CALM)
    else
      for _, name in ipairs(Foreign()) do
        if not test.foreign[name] then
          test.foreign[name] = true
          test.foreign[#test.foreign + 1] = name
        end
      end

      sum = sum + 1
    end
  end
end

-- Telling others

-- 12400 as "12.4k": for a line in English, whatever language the windows have
local function Short(number)
  if number >= 1e9 then
    return format("%.2fB", number / 1e9)
  elseif number >= 1e6 then
    return format("%.2fM", number / 1e6)
  elseif number >= 1e4 then
    return format("%.1fk", number / 1e3)
  end

  return format("%.0f", number)
end

Meter.Short = Short

local function Clock(seconds)
  return format("%d:%02d", floor(seconds / 60), floor(seconds) % 60)
end

local LONG = 235                        -- letters of one line, with some room for what the server puts in front

-- One line about a test
function Meter.TestLine(one)
  local line = format("Moo's Meter: %s DPS over %s on %s, %s.", Short(one.dps), Clock(one.seconds), one.foe or "?", Meter.Level(one.torment))
  local shares = one.shares

  if (shares.echo or 0) + (shares.affix or 0) > 0 then
    line = format("%s Echoes %.0f%%%s.", line, shares.echo or 0, (shares.affix or 0) > 0 and format(", affixes %.0f%%", shares.affix) or "")
  end

  local top = {}

  for index = 1, min(3, #one.top) do
    top[index] = format("%s %.0f%%", one.top[index][1], one.top[index][3])
  end

  local more = " Top: " .. concat(top, ", ")

  if one.hits > 0 then
    line = format("%s Crit %.0f%%.", line, one.crits / one.hits * 100)
  end

  return #line + #more <= LONG and line .. more or line
end

local WORD = { damage = "Damage", dps = "DPS", healing = "Healing", taken = "Damage taken", deaths = "Deaths", kicks = "Kicks and dispels" }

local function Value(one, mode)
  if mode == "deaths" or mode == "kicks" then
    return tostring(one.value)
  elseif mode == "taken" then
    return format("%s, %.0f%%", Short(one.value), one.share * 100)
  end

  return format("%s DPS, %.0f%%", Short(one.rate), one.share * 100)
end

-- What goes into a chat. single: all of it in one line, for the world chat. count: so many players at most.
function Meter.Lines(fight, mode, single, count)
  local ranks = Meter.Ranks(fight, mode)
  local head = format("Moo's Meter: %s, %s, %s, %s", WORD[mode] or WORD.damage, fight.name and gsub(fight.name, "|", "") .. (fight.more and format(" and %d more", fight.more) or "") or "Everything in " .. (fight.zone or "?"),
    Clock(Meter.Length(fight)), Meter.Level(fight.torment))
  local lines = { head }

  for index = 1, min(count or 5, #ranks) do
    local text = format("%d. %s %s", index, ranks[index].person.name, gsub(Value(ranks[index], mode), " DPS", mode == "healing" and " HPS" or " DPS"))

    if not single then
      lines[#lines + 1] = text
    elseif #lines[1] + #text + 2 <= LONG then
      lines[1] = lines[1] .. (index == 1 and ": " or ", ") .. text
    end
  end

  return lines
end

-- The same about one player: where it comes from
function Meter.PersonLines(fight, person, mode, single)
  local what = (mode == "healing" or mode == "taken") and mode or "damage"
  local parts, kinds, total = Meter.Parts(person, what)
  local line = format("Moo's Meter: %s, %s %s, %s, %s.", person.name, Short(total / Meter.Length(fight)), what == "healing" and "HPS" or what == "taken" and "taken a second" or "DPS", Clock(Meter.Length(fight)), Meter.Level(fight.torment))

  if what ~= "taken" and total > 0 and ((kinds.echo or 0) > 0 or (kinds.affix or 0) > 0) then
    line = format("%s Echoes %.0f%%, affixes %.0f%%.", line, (kinds.echo or 0) / total * 100, (kinds.affix or 0) / total * 100)
  end

  local lines = { line }

  for index = 1, min(5, #parts) do
    local text = format("%s %.0f%%", parts[index].name, parts[index].share * 100)

    if not single then
      lines[#lines + 1] = format("%d. %s", index, text)
    elseif #lines[1] + #text + 2 <= LONG then
      lines[1] = lines[1] .. (index == 1 and " " or ", ") .. text
    end
  end

  return lines
end

local out, outAt = {}, 0

-- where: "SAY", "PARTY", "RAID", "GUILD", "WORLD", or the name of a player
function Meter.Send(lines, where)
  for _, line in ipairs(lines) do
    out[#out + 1] = { sub(line, 1, 250), where }
  end
end

local function Post()
  local one = out[1]

  if one and Time() - outAt > 0.4 then
    outAt = Time()
    table.remove(out, 1)

    if one[2] == "WORLD" then
      local number = BN.WorldChat()

      if number then
        SendChatMessage(one[1], "CHANNEL", nil, number)
      end
    elseif one[2] == "SAY" or one[2] == "PARTY" or one[2] == "RAID" or one[2] == "GUILD" then
      SendChatMessage(one[1], one[2])
    else
      SendChatMessage(one[1], "WHISPER", nil, one[2])
    end
  end
end

-- the chats that you can put it into right now: { { where, words }, ... }
function Meter.Chats()
  local list = {}

  if GetNumRaidMembers() > 0 then
    list[#list + 1] = { "RAID", "Raid" }
  elseif GetNumPartyMembers() > 0 then
    list[#list + 1] = { "PARTY", "Party" }
  end

  if IsInGuild() then
    list[#list + 1] = { "GUILD", "Guild" }
  end

  list[#list + 1] = { "SAY", "Say" }

  if BN.WorldChat() then
    list[#list + 1] = { "WORLD", "World chat", "In one line, and in English." }
  end

  if UnitExists("target") and UnitIsPlayer("target") and UnitIsFriend("player", "target") and not UnitIsUnit("target", "player") then
    list[#list + 1] = { UnitName("target"), BN.Speak("Whisper to %s", UnitName("target")) }
  end

  return list
end

-- Going on

local frame = CreateFrame("Frame")

frame:SetScript("OnEvent", function(...)
  local ok, problem = pcall(Heard, ...)

  if not ok then
    BN.Trouble(problem)
  end
end)

local zone                              -- where the sum belongs to

function Meter.On(on)
  Reach(on)

  if on then
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  else
    frame:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  end
end

BN.Start(function()
  Meter.On(BN.Switch.On("meter"))
  BN.Every(0.25, function()
    local on = BN.Switch.On("meter")

    if on ~= Meter.on then
      Meter.on = on
      Meter.On(on)
    end

    Post()

    if not on then
      return
    end

    Bosses()
    BN.Safe(BN.Logs.Look, now, test and test.state == "runs" and test or nil)
    Stuck()
    TellMine()

    if now and Time() - now.last > IDLE and not Fighting() then
      Close()
    end

    Watch()
  end)
  -- a new dungeon or raid begins at zero, and what was before stays in the list as one entry
  BN.On("PLAYER_ENTERING_WORLD", function()
    local inside = IsInInstance()
    local place = Place()

    lookedAt, health = -99, {}

    -- behind a loading screen is where the lines stop most of the time
    if Meter.on and not now then
      CombatLogClearEntries()
    end

    if inside and place ~= zone and BN.opt.meterfresh then
      if now then
        Close()
      end

      if all and all.inside and (all.time or 0) > 30 then
        Keep(all)
      end

      all, zone = nil, place
      sum = sum + 1
    end
  end)

  for _, event in ipairs({ "RAID_ROSTER_UPDATE", "PARTY_MEMBERS_CHANGED", "UNIT_PET" }) do
    BN.On(event, function() lookedAt = -99 end)
  end
end)
