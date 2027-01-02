-- Setups: everything that a character has, for a bigger picture of what works. Echoes, talents, glyphs, affixes, gear with its enchants and gems, stats, the path through the skill tree, the Torment and the
-- prestige. Everybody who plays with this addon gives his and gets those of the others, first of all for his own class. That's what one gives for all the builds that one gets, so there's no switch for it, and the
-- settings say so. Those at level 80 with a whole set of Echoes are what the addon learns from. Whoever still levels shares, too, and shows up in the list of everybody's builds, see PageFriends.lua.
--
-- In the hidden channel there's only one short line when somebody comes in, one when his setup has changed, and one in half an hour for those who came later.
-- The setup itself goes from one player to another as a whisper between the two addons, once, and stays here for the next time.

local _, BN = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local format, gmatch, match, sub = string.format, string.gmatch, string.match, string.sub

local FULL = 80                         -- only at this level
local EARLY, FEW = 10, 5                -- from this level on somebody who still levels tells his, and with so many Echoes
local KEPT, OTHERS = 100, 40            -- setups that are kept of your class, and of each other one
local YOUNG, SHORT = 12, 10 * 86400     -- those of players who still level, for each class, and for how long
local OLD = 45 * 86400                  -- and for how long
local EVERY = 20                        -- seconds between two that are asked for
local CALM = 240                        -- a change has to be this old, so that trying something out isn't told
local GROWS = 1200                      -- while somebody levels something changes all the time, so that's only told so often
local LATER = 1800                      -- seconds until somebody who hasn't answered is asked again
local BUSY, AWAY = 150, 600             -- the same when too many others have asked him, and when a whisper doesn't get to him right now
local AGAIN, EACH = 1800, 6             -- seconds until the line is said again, and more of them for every player that's known
local WHOLE = 60                        -- fewer Echoes than that aren't a setup yet
local HARDEST = 254                     -- Torment CCLIV is the last one, so nothing above it is believed
local STATS = { "str", "agi", "sta", "int", "spi", "ap", "sp", "crit", "haste", "hit", "exp", "arp", "mastery", "vers" }

local Setups = {}

BN.Setups = Setups

local heard = {}                        -- name -> { class, torment, level, prestige, at, char = the level of somebody who still levels }
local tried = {}                        -- name -> when he may be asked again
local mine                              -- { code, sum, since = when it became like that, told = the time in our line }
local lookedAt, askedAt, sayAt = -9999, -9999, 0
local read = {}                         -- code -> what's in it

local function Store()
  BN.db.setups = type(BN.db.setups) == "table" and BN.db.setups or {}

  return BN.db.setups
end

-- the same for those who still level
local function Small()
  BN.db.young = type(BN.db.young) == "table" and BN.db.young or {}

  return BN.db.young
end

-- the Torment that you're in, 0 for Normal
function Setups.Torment()
  return BN.Healer.Torment() or 0
end

local function Prestige()
  local service = BN.Part("PrestigeService")

  return type(service) == "table" and tonumber(BN.Call(service.GetTotalPrestiges)) or 0
end

-- a number without the signs that StatNow writes for people: "1,847" and "12.3%"
local function Plain(text)
  return tonumber((string.gsub(match(text or "", "[%d,%.]+") or "", ",", ""))) or 0
end

-- { { number, count }, ... } as "id.count,id.count"
local function Pairs(list)
  local parts = {}

  for index, one in ipairs(list) do
    parts[index] = BN.Pack(one[1]) .. "." .. BN.Pack(one[2])
  end

  return table.concat(parts, ",")
end

local function ReadPairs(text)
  local list = {}

  for a, b in gmatch(text or "", "(%w+)%.(%w+)") do
    a, b = BN.Unpack(a), BN.Unpack(b)

    if a and b and b > 0 and #list < 14 then
      list[#list + 1] = { a, b }
    end
  end

  return list
end

-- the best Torment with a boss, and the best ten minutes of farming, see Feats.lua: "Torment.raid.players.share in percent" and "creatures.Torment"
local function FeatCode()
  local push, farm = BN.Feats.Mine()

  return (push and table.concat({ BN.Pack(push.torment), push.raid and 1 or 0, BN.Pack(push.players), BN.Pack(floor(push.share * 100 + 0.5)) }, ".") or "") .. ";" .. (farm and BN.Pack(
    farm.kills) .. "." .. BN.Pack(farm.torment) or "")
end

local function ReadFeats(text)
  local torment, raid, players, share = match(text, "^(%w+)%.(%w+)%.(%w+)%.(%w+);")
  local kills, tier = match(text, ";(%w+)%.(%w+)$")

  return torment and { torment = min(HARDEST, BN.Unpack(torment) or 0), raid = raid == "1", players = min(40, BN.Unpack(players) or 1), share = min(1, (BN.Unpack(share) or 0) / 100) } or nil,
    kills and { kills = min(2000, BN.Unpack(kills) or 0), torment = min(HARDEST, BN.Unpack(tier) or 0) } or nil
end

-- What you have right now as one text: "SET1~Torment~your level~level of the gear~prestige~stats~path of the skill tree~skills;skills;bar~feats~build". nil as
-- long as it isn't a whole setup. any: whatever there is, for somebody who asks you.
local function Make(any)
  if UnitLevel("player") < FULL and not any then
    return nil
  end

  local echoes, all = BN.Echoes.Mine()

  if all < WHOLE and not any then
    return nil
  end

  local build = { name = BN.name, class = BN.class, goal = "farm", echoes = {}, never = {}, affixes = {}, stats = {}, talents = BN.Talents.Mine(), glyphs = BN.Glyphs.Mine(), armor = BN.WornArmor(),
    gear = BN.Gear.Mine() }
  local followed = BN.Build()
  local stats = {}

  for group, one in pairs(echoes) do
    build.echoes[#build.echoes + 1] = { g = group, n = one.count, q = 0 }
  end

  table.sort(build.echoes, function(a, b)
    if a.n ~= b.n then
      return a.n > b.n
    end

    return a.g < b.g
  end)

  for index = 81, #build.echoes do
    build.echoes[index] = nil
  end

  for family in pairs(BN.WornAffixes()) do
    build.affixes[#build.affixes + 1] = family
  end

  table.sort(build.affixes)
  build.spots = BN.WornSpots()
  build.role, build.goal = followed and followed.role, followed and followed.goal or "farm"
  build.stats = followed and followed.stats or {}

  for index, key in ipairs(STATS) do
    stats[index] = BN.Pack(floor(Plain(BN.StatNow(key)) * 10 + 0.5))
  end

  local path = BN.Tree.FromNow and BN.Call(BN.Tree.FromNow)

  local bar = {}

  for slot, spell in ipairs(BN.Feats.Bar() or {}) do
    bar[slot] = BN.Pack(spell)
  end

  return table.concat({ "SET1", BN.Pack(Setups.Torment()), BN.Pack(UnitLevel("player")), BN.Pack(BN.Gear.Level()), BN.Pack(Prestige()), table.concat(stats, "."), path and BN.Call(BN.Tree.Code, path) or "", Pairs(
    BN.Feats.Casts(1)) .. ";" .. Pairs(BN.Feats.Casts(2)) .. ";" .. table.concat(bar, "."), FeatCode(), BN.BuildCode(BN.Mend(build)) }, "~")
end

-- your own one, the same that the others get
function Setups.Code()
  return mine and mine.code or nil
end

-- For somebody who asks you: the whole setup, or what you have so far while you level
function Setups.Answer()
  return Setups.Code() or Make(true)
end

-- a text like that from somebody else: { torment, char = his level, level = that of his gear, prestige, stats = { str = 1847, ... }, path, boss, mobs = what he presses, bar, push, farm = his
-- feats, build, gear }, or nil
function Setups.Read(code)
  if read[code] ~= nil then
    return read[code] or nil
  end

  local torment, char, level, prestige, stats, path, casts, feats, rest = match(code or "", "^SET1~(%w+)~(%w+)~(%w+)~(%w+)~([%w%.]*)~([^~]*)~([%w%.,;]*)~([%w%.;]*)~(BULL1:.+)$")
  local build = rest and BN.ReadBuild(rest)

  read[code or ""] = false

  if not build or build.class == nil then
    return nil
  end

  local one = { torment = min(HARDEST, BN.Unpack(torment) or 0), char = min(FULL, BN.Unpack(char) or 0), level = min(999, BN.Unpack(level) or 0), prestige = min(9999, BN.Unpack(prestige) or 0), stats = {}, path = path ~= "" and path
    or nil, build = BN.Mend(build) }
  local index = 0

  for number in gmatch(stats .. ".", "(%w*)%.") do
    index = index + 1

    if STATS[index] then
      one.stats[STATS[index]] = (BN.Unpack(number) or 0) / 10
    end
  end

  local boss, mobs, bar = match(casts, "^([^;]*);([^;]*);([^;]*)$")

  one.boss, one.mobs, one.bar = ReadPairs(boss), ReadPairs(mobs), {}

  for number in gmatch((bar or "") ~= "" and bar .. "." or "", "(%w*)%.") do
    one.bar[#one.bar + 1] = #one.bar < 12 and (BN.Unpack(number) or 0) or nil
  end

  one.push, one.farm = ReadFeats(feats)
  one.gear, one.code, read[code] = one.build.gear, code, one

  return one
end

-- all setups of a class that are known, the ones from the highest Torment first: { by, at, torment, level, prestige, stats, path, build, gear }
function Setups.List(class)
  local list = {}

  if not BN.db then
    return list
  end

  local names = {}

  local function Add(name, kept)
    local one = type(kept) == "table" and type(kept[2]) == "string" and Setups.Read(kept[2])

    if one and one.build.class == class then
      one.by, one.at = name, tonumber(kept[1]) or 0
      list[#list + 1], names[name] = one, true
    end
  end

  for name, kept in pairs(type(Store()[class]) == "table" and Store()[class] or {}) do
    Add(name, kept)
  end

  -- the ones that came with the addon, until somebody has told a newer one, see Data/Players.lua
  for _, one in ipairs(BN.TOLD_SETUPS or {}) do
    if one[1] == class and not names[one[2]] and one[2] ~= BN.name and time() - one[3] < OLD then
      Add(one[2], { one[3], one[4] })
    end
  end

  table.sort(list, function(a, b)
    if a.torment ~= b.torment then
      return a.torment > b.torment
    elseif a.level ~= b.level then
      return a.level > b.level
    end

    return a.by < b.by
  end)

  return list
end

-- somebody's by name, or nil
function Setups.Of(name, class)
  for _, one in ipairs(Setups.List(class)) do
    if string.lower(one.by) == string.lower(name) then
      return one
    end
  end
end

-- The last thing that a player has told, whatever class that was with: the code, and when. nil when nothing is known.
function Setups.Told(name)
  local code, last

  name = string.lower(name)

  for _, store in ipairs({ Store(), Small() }) do
    for _, list in pairs(store) do
      for who, kept in pairs(type(list) == "table" and list or {}) do
        local at = type(kept) == "table" and type(kept[2]) == "string" and string.lower(who) == name and tonumber(kept[1])

        if at and at > (last or 0) then
          code, last = kept[2], at
        end
      end
    end
  end

  return code, last
end

function Setups.Count(class)
  return #Setups.List(class or BN.class)
end

-- Everybody whose setup is known, those who still level, too: the same as above, for one class or for all of them
function Setups.Everybody(class)
  local list = {}

  for one in pairs(BN.CLASSES) do
    if not class or class == one then
      local there = {}

      for _, setup in ipairs(Setups.List(one)) do
        list[#list + 1], there[setup.by] = setup, true
      end

      for name, kept in pairs(type(Small()[one]) == "table" and Small()[one] or {}) do
        local setup = not there[name] and type(kept) == "table" and type(kept[2]) == "string" and Setups.Read(kept[2])

        if setup and setup.build.class == one then
          setup.by, setup.at = name, tonumber(kept[1]) or 0
          list[#list + 1] = setup
        end
      end
    end
  end

  return list
end

-- has this player said something since you've come in, and not left?
function Setups.Here(name)
  return heard[name] ~= nil
end

BN.Channel.OnLeft(function(name, still)
  heard[name] = still and heard[name] or nil
end)

-- is it one of those that others can learn from?
local function Whole(setup)
  local count = 0

  for _, wish in ipairs(setup.build.echoes) do
    count = count + max(1, wish.n or 1)
  end

  return setup.char >= FULL and count >= WHOLE
end

-- one more into such a list, and the ones that are too old, or too many, go
local function Into(store, class, name, at, code, most, old)
  local list, names = type(store[class]) == "table" and store[class] or {}, {}

  store[class], list[name] = list, { at, code }

  for one, kept in pairs(list) do
    if type(kept) ~= "table" or time() - (tonumber(kept[1]) or 0) > old then
      list[one] = nil
    else
      names[#names + 1] = { one, tonumber(kept[1]) or 0 }
    end
  end

  table.sort(names, function(a, b) return a[2] > b[2] end)

  for index = most + 1, #names do
    list[names[index][1]] = nil
  end
end

-- Keeps what somebody has told. Returns whether it's a whole setup that others can learn from.
function Setups.Keep(name, class, at, code)
  local setup = Setups.Read(code)

  if not setup or #setup.build.echoes == 0 then
    return false
  elseif not Whole(setup) then
    Into(Small(), class, name, at, code, YOUNG, SHORT)

    return false
  end

  Into(Store(), class, name, at, code, class == BN.class and KEPT or OTHERS, OLD)

  if type(Small()[class]) == "table" then
    Small()[class][name] = nil
  end

  BN.Know.Forget()

  return true
end

-- "set" for a whole one, and "one" with the level in front for somebody who still levels. Older versions only know the first.
local function Line()
  local one = Setups.Code() and Setups.Read(mine.code)

  return one and format("%s%s%s;%d;%d;%d;%d;?", mine.whole and "set;" or format("one;%d;", one.char), match(mine.code, "BULL1:[^:]*:(%w)"), sub(one.build.role or "m", 1, 1), one.torment, one.level, one.prestige,
    mine.told) or nil
end

local function Heard(rest, sender, char)
  local letters, torment, level, prestige, at = match(rest, "^(%a%a);(%d+);(%d+);(%d+);(%d+);")
  local build = letters and BN.ReadBuild(format("BULL1:x:%sf%s:::::::::", sub(letters, 1, 1), sub(letters, 2, 2)))

  if build then
    heard[sender] = { class = build.class, torment = tonumber(torment), level = tonumber(level), prestige = tonumber(prestige), at = min(time() + 86400, tonumber(at)), char = char }
  end
end

BN.Channel.On("set", Heard)
BN.Channel.On("one", function(rest, sender)
  local char, more = match(rest, "^(%d%d?);(.*)$")

  if char then
    Heard(more, sender, tonumber(char))
  end
end)

-- how many there are of a class, and when the oldest of them was told
local function Size(store, class)
  local count, oldest = 0, nil

  for _, kept in pairs(type(store[class]) == "table" and store[class] or {}) do
    local at = type(kept) == "table" and tonumber(kept[1]) or 0

    count, oldest = count + 1, min(oldest or at, at)
  end

  return { count, oldest or 0 }
end

-- One that isn't here yet, or that has changed. When there are as many as are kept, a newer one takes the place of the oldest. Your own class first, then the others, always the highest Torment first, and at the end those who still level.
local function Next()
  local best, most
  local sizes = {}

  for name, one in pairs(heard) do
    local store, own = one.char and Small() or Store(), one.class == BN.class
    local kept = type(store[one.class]) == "table" and store[one.class][name]
    local key = one.class .. (one.char and "small" or "")
    local worth = one.torment + (own and 1000 or 0) - (one.char and 5000 or 0)

    sizes[key] = sizes[key] or Size(store, one.class)

    if GetTime() >= (tried[name] or 0) and (not kept and (sizes[key][1] < (one.char and YOUNG or own and KEPT or OTHERS) or sizes[key][2] < one.at) or kept and (tonumber(kept[1]) or 0) < one.at)
      and (not best or worth > most) then
      best, most = name, worth
    end
  end

  return best
end

-- What there is of yours right now: the code, and whether it's a whole one
local function Now()
  local code = Make()

  if code then
    return code, true
  end

  local _, all = BN.Echoes.Mine()

  return UnitLevel("player") >= EARLY and all >= FEW and Make(true) or nil, false
end

-- looks at your own setup now and then
local function Look()
  local code, whole = Now()

  if not code then
    mine = nil
  elseif not mine or mine.code ~= code then
    local first = mine == nil
    local last = BN.me.setup

    mine = { code = code, whole = whole, since = GetTime(), told = first and last and last[1] == #code and last[2] or nil }
  end

  if mine and not mine.told and GetTime() - mine.since > CALM and (mine.whole or time() - (BN.me.setup and tonumber(BN.me.setup[2]) or 0) > GROWS) then
    mine.told, sayAt = time(), 0
    BN.me.setup = { #mine.code, mine.told }
  end
end

function Setups.Work()
  if UnitAffectingCombat("player") then
    return
  end

  if GetTime() - lookedAt > 30 then
    lookedAt = GetTime()
    Look()

    if mine and mine.told then
      BN.Channel.Want()
    end
  end

  local state = BN.Channel.State()

  if state ~= "in" and state ~= "asked" then
    return
  end

  if mine and mine.told and GetTime() >= sayAt then
    local count = 0

    for _ in pairs(heard) do
      count = count + 1
    end

    sayAt = GetTime() + max(AGAIN, count * EACH) * (0.9 + 0.2 * random())
    BN.Channel.Say(Line)
  end

  if GetTime() - askedAt > EVERY then
    local name = Next()

    askedAt = GetTime()

    if name then
      local one = heard[name]

      tried[name] = GetTime() + LATER
      BN.Share.GetSetup(name, function(code, why)
        local setup = code and Setups.Read(code)

        if setup and setup.build.class == one.class then
          Setups.Keep(name, one.class, one.at, code)
        elseif why == "busy" or why == "gone" then
          tried[name] = GetTime() + (why == "busy" and BUSY or AWAY) * (0.8 + 0.4 * random())
        end
      end)
    end
  end
end

BN.Start(function()
  BN.After(25, function() BN.Every(5, Setups.Work) end)
end)
