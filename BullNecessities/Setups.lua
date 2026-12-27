-- Setups: everything that a character at level 80 has, for a bigger picture of what works. Echoes, talents, glyphs, affixes, gear with its enchants and
-- gems, stats, the path through the skill tree, the Torment and the prestige. Each player with this addon gives his and gets those of the others, first
-- of all for his own class. Whoever switches that off in the settings neither gives nor gets.
--
-- In the hidden channel there's only one short line when somebody comes in, one when his setup has changed, and one in half an hour for those who came later.
-- The setup itself goes from one player to another as a whisper between the two addons, once, and stays here for the next time.

local _, BN = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local format, gmatch, match, sub = string.format, string.gmatch, string.match, string.sub

local FULL = 80                         -- only at this level
local KEPT, OTHERS = 40, 12             -- setups that are kept of your class, and of each other one
local OLD = 45 * 86400                  -- and for how long
local EVERY = 45                        -- seconds between two that are asked for
local CALM = 240                        -- a change has to be this old, so that trying something out isn't told
local LATER = 1800                      -- seconds until somebody who hasn't answered is asked again
local AGAIN, EACH = 1800, 6             -- seconds until the line is said again, and more of them for every player that's known
local WHOLE = 60                        -- fewer Echoes than that aren't a setup yet
local HARDEST = 254                     -- Torment CCLIV is the last one, so nothing above it is believed
local STATS = { "str", "agi", "sta", "int", "spi", "ap", "sp", "crit", "haste", "hit", "exp", "arp", "mastery", "vers" }

local Setups = {}

BN.Setups = Setups

local heard = {}                        -- name -> { class, torment, level, prestige, at }
local tried = {}                        -- name -> when he was asked
local mine                              -- { code, sum, since = when it became like that, told = the time in our line }
local lookedAt, askedAt, sayAt = -9999, -9999, 0
local read = {}                         -- code -> what's in it

local function Store()
  BN.db.setups = type(BN.db.setups) == "table" and BN.db.setups or {}

  return BN.db.setups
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
  return BN.opt.setup and mine and mine.code or nil
end

-- For somebody who asks you: the whole setup, or what you have so far while you level. The second value is false when you don't share at all.
function Setups.Answer()
  if not BN.opt.setup then
    return nil, false
  end

  return Setups.Code() or Make(true), true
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
  one.gear, read[code] = one.build.gear, one

  return one
end

-- all setups of a class that are known, the ones from the highest Torment first: { by, at, torment, level, prestige, stats, path, build, gear }
function Setups.List(class)
  local list = {}

  if not BN.opt or not BN.opt.setup or not BN.db then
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

function Setups.Count(class)
  return #Setups.List(class or BN.class)
end

-- is it one of those that others can learn from?
local function Whole(setup)
  local count = 0

  for _, wish in ipairs(setup.build.echoes) do
    count = count + max(1, wish.n or 1)
  end

  return setup.char >= FULL and count >= WHOLE
end

-- Keeps what somebody has told. Returns whether it's a whole setup that shows up in the list.
function Setups.Keep(name, class, at, code)
  local store, setup = Store(), Setups.Read(code)

  if not setup or not Whole(setup) then
    return false
  end

  local list, names = type(store[class]) == "table" and store[class] or {}, {}

  store[class], list[name] = list, { at, code }

  for one, kept in pairs(list) do
    if type(kept) ~= "table" or time() - (tonumber(kept[1]) or 0) > OLD then
      list[one] = nil
    else
      names[#names + 1] = { one, tonumber(kept[1]) or 0 }
    end
  end

  -- the oldest ones go
  table.sort(names, function(a, b) return a[2] > b[2] end)

  for index = (class == BN.class and KEPT or OTHERS) + 1, #names do
    list[names[index][1]] = nil
  end

  BN.Know.Forget()

  return true
end

local function Line()
  local one = Setups.Code() and Setups.Read(mine.code)

  return one and format("set;%s%s;%d;%d;%d;%d;?", match(mine.code, "BULL1:[^:]*:(%w)"), sub(one.build.role or "m", 1, 1), one.torment, one.level, one.prestige, mine.told) or nil
end

BN.Channel.On("set", function(rest, sender)
  local letters, torment, level, prestige, at = match(rest, "^(%a%a);(%d+);(%d+);(%d+);(%d+);")
  local build = letters and BN.ReadBuild(format("BULL1:x:%sf%s:::::::::", sub(letters, 1, 1), sub(letters, 2, 2)))

  if build and BN.opt.setup then
    heard[sender] = { class = build.class, torment = tonumber(torment), level = tonumber(level), prestige = tonumber(prestige), at = min(time() + 86400, tonumber(at)) }
  end
end)

-- One that isn't here yet, or that has changed: your own class first, then a few of the others, and always the highest Torment first.
local function Next()
  local best, most
  local sizes = {}

  for class, list in pairs(Store()) do
    sizes[class] = 0

    for _ in pairs(type(list) == "table" and list or {}) do
      sizes[class] = sizes[class] + 1
    end
  end

  for name, one in pairs(heard) do
    local list = type(Store()[one.class]) == "table" and Store()[one.class] or {}
    local kept, mine = list[name], one.class == BN.class
    local worth = one.torment + (mine and 1000 or 0)

    if GetTime() - (tried[name] or -9999) > LATER and (not kept and (mine or (sizes[one.class] or 0) < OTHERS) or kept and (tonumber(kept[1]) or 0) < one.at) and (not best or worth > most) then
      best, most = name, worth
    end
  end

  return best
end

-- looks at your own setup now and then
local function Look()
  local code = Make()

  if not code then
    mine = nil
  elseif not mine or mine.code ~= code then
    local first = mine == nil

    mine = { code = code, since = GetTime(), told = first and BN.me.setup and BN.me.setup[1] == #code and BN.me.setup[2] or nil }
  end

  if mine and not mine.told and GetTime() - mine.since > CALM then
    mine.told, sayAt = time(), 0
    BN.me.setup = { #mine.code, mine.told }
  end
end

function Setups.Work()
  if not BN.opt.setup or UnitAffectingCombat("player") then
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

      tried[name] = GetTime()
      BN.Share.GetSetup(name, function(code)
        local setup = code and Setups.Read(code)

        if setup and setup.build.class == one.class then
          Setups.Keep(name, one.class, one.at, code)
        end
      end)
    end
  end
end

BN.Start(function()
  BN.After(25, function() BN.Every(5, Setups.Work) end)
end)
