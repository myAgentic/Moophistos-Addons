-- By the Tomes: builds. A build says which Echoes you want and in which order, which ones never, your talents, which affixes, which stats count
-- most, which type of armor it wears, and if somebody has shared all of that, their glyphs and gear, too. Macros only when somebody has put them in.
-- You can make one from what you have, bring one in with a code or a link, and give yours to others.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format, gmatch, gsub, match, sub = string.format, string.gmatch, string.gsub, string.match, string.sub

local ECHOES, NEVER, AFFIXES, STATS, NOTE, NAME = 80, 30, 24, 8, 140, 28
local RUN = 85                          -- Echoes that one has at level 80
local SITE = "https://www.project-ebonhold.com/tools/"

BN.GOALS = { { "boss", "Pushing", "Interface\\Icons\\Achievement_Boss_LichKing" }, { "farm", "Farming", "Interface\\Icons\\Ability_Warrior_Cleave" },
  { "level", "All-round", "Interface\\Icons\\Achievement_Level_80" } }

local CLASSES = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", DEATHKNIGHT = "Death Knight",
  SHAMAN = "Shaman", MAGE = "Mage", WARLOCK = "Warlock", DRUID = "Druid" }
-- the letters of the classes in a code
local LETTERS = { WARRIOR = "W", PALADIN = "P", HUNTER = "H", ROGUE = "R", PRIEST = "I", DEATHKNIGHT = "K", SHAMAN = "N", MAGE = "M", WARLOCK = "L",
  DRUID = "D" }
local BACK = {}

for class, letter in pairs(LETTERS) do
  BACK[letter] = class
end

BN.CLASSES = CLASSES

local ROLE = { WARRIOR = "melee", PALADIN = "melee", HUNTER = "ranged", ROGUE = "melee", PRIEST = "caster", DEATHKNIGHT = "melee", SHAMAN = "caster",
  MAGE = "caster", WARLOCK = "caster", DRUID = "caster" }

function BN.Goal(key)
  for _, goal in ipairs(BN.GOALS) do
    if goal[1] == key then
      return goal
    end
  end

  return BN.GOALS[1]
end

function BN.Role(key)
  for _, role in ipairs(BN.ROLES) do
    if role[1] == key then
      return role
    end
  end

  return BN.ROLES[1]
end

-- without the signs that a code or the game's colors need
local function Clean(text, long)
  text = strtrim((gsub(gsub(tostring(text or ""), "[|:;~\r\n]", " "), "%s+", " ")))

  if #text <= long then
    return text
  end

  -- not cut in the middle of a letter
  return (gsub(sub(text, 1, long), "[\192-\255][\128-\191]*$", ""))
end

BN.Clean = Clean

local function List()
  return BN.db.builds
end

local function Number()
  local number = 1

  for _, build in ipairs(List()) do
    number = max(number, (tonumber(build.id) or 0) + 1)
  end

  return number
end

-- where talents, glyphs and affixes of others are from, when they've told them
BN.REAL = "Real: told by this player's own addon."

-- brings a build into order, wherever it's from
local function Mend(build)
  local from = type(build.from) == "table" and build.from or nil

  -- up to 1.3.1 it got the glyphs of others when it didn't say any
  if from and from.glyphs and from.glyphs ~= BN.REAL then
    build.glyphs, from.glyphs = nil, nil
  end

  build.name = Clean(build.name, NAME)
  build.name = build.name ~= "" and build.name or "My build"
  build.class = CLASSES[build.class or ""] and build.class or BN.class
  build.goal = BN.Goal(build.goal)[1]
  build.role = build.role and BN.Role(build.role)[1] or ROLE[build.class]
  build.note = Clean(build.note, NOTE)

  build.talents = BN.Talents.Mend(build.talents)
  build.armor = BN.Armor(build.armor) and build.armor or nil
  build.spots = type(build.spots) == "table" and next(build.spots) and build.spots or nil
  build.glyphs, build.gear = BN.Glyphs.Mend(build.glyphs), BN.Gear.Mend(build.gear)
  build.glyphs = not BN.Glyphs.Filled(build.glyphs) and build.glyphs or nil
  build.macros = BN.Macros.Mend(build.macros)

  for _, name in ipairs({ "echoes", "never", "affixes", "stats" }) do
    build[name] = type(build[name]) == "table" and build[name] or {}
  end

  return build
end

BN.Mend = Mend

function BN.AddBuild(build)
  build = Mend(build)
  build.id, build.at, build.values = Number(), time(), nil
  List()[#List() + 1] = build
  BN.Changed()

  return build
end

function BN.NewBuild(name)
  return BN.AddBuild({ name = name or "My build", class = BN.class, goal = "farm" })
end

-- the builds that this character can use come first
function BN.Builds()
  local list = {}

  for _, build in ipairs(List()) do
    list[#list + 1] = build
  end

  table.sort(list, function(a, b)
    local mineA, mineB = a.class == BN.class, b.class == BN.class

    if mineA ~= mineB then
      return mineA
    elseif a.goal ~= b.goal then
      return a.goal < b.goal
    end

    return a.id < b.id
  end)

  return list
end

function BN.BuildById(id)
  for _, build in ipairs(List()) do
    if build.id == id then
      return build
    end
  end
end

-- the build that this character follows
function BN.Build()
  local build = BN.me and BN.me.build and BN.Switch.On("tomes") and BN.BuildById(BN.me.build)

  return build and build.class == BN.class and build or nil
end

function BN.Follow(build)
  BN.me.build = build and build.id or nil
  BN.Changed()
end

local gone = {}                         -- what has been deleted since you've logged in: { build, its place in the list, whether you've followed it }

function BN.DropBuild(build)
  for index = #List(), 1, -1 do
    if List()[index] == build then
      table.remove(List(), index)
      gone[#gone + 1] = { build, index, BN.me.build == build.id }
    end
  end

  if BN.me.build == build.id then
    BN.me.build = nil
  end

  if BN.Share then
    BN.Share.Drop(build)
  end

  BN.Changed()
end

-- Brings the last deleted one back, until you log out. Returns it, or nil when there's none.
function BN.UndropBuild()
  local one = table.remove(gone)

  if not one then
    return nil
  end

  table.insert(List(), max(1, min(one[2], #List() + 1)), one[1])

  -- whether others may find it is asked again
  one[1].shared = nil

  if one[3] and not BN.Build() then
    BN.me.build = one[1].id
  end

  BN.Changed()

  return one[1]
end

-- the same build again, for yourself
function BN.CopyBuild(build)
  local copy = BN.Copy(build)

  copy.by, copy.shared, copy.from = nil, nil, nil
  copy.name = Clean(build.name, NAME - 5) .. " copy"

  return BN.AddBuild(copy)
end

-- Changing one

function BN.HasEcho(build, group)
  for index, wish in ipairs(build.echoes) do
    if wish.g == group then
      return index
    end
  end
end

function BN.WantEcho(build, group, count, quality)
  if not BN.HasEcho(build, group) and #build.echoes < ECHOES then
    for index = #build.never, 1, -1 do
      if build.never[index] == group then
        table.remove(build.never, index)
      end
    end

    build.echoes[#build.echoes + 1] = { g = group, n = count or 0, q = quality or 0 }
    BN.Touch(build)

    return true
  end

  return false
end

function BN.NeverEcho(build, group)
  local index = BN.HasEcho(build, group)

  if index then
    table.remove(build.echoes, index)
  end

  for _, one in ipairs(build.never) do
    if one == group then
      return
    end
  end

  if #build.never < NEVER then
    build.never[#build.never + 1] = group
  end

  BN.Touch(build)
end

-- takes something out of a list, or moves it: way -1 is up, 1 is down
function BN.Move(list, index, way)
  local other = index + way

  if way == 0 then
    table.remove(list, index)
  elseif list[index] and list[other] then
    list[index], list[other] = list[other], list[index]
  end
end

-- what has the place from gets the place to, and the others move on
function BN.MoveTo(list, from, to)
  to = max(1, min(#list, to))

  if list[from] and from ~= to then
    table.insert(list, to, table.remove(list, from))
  end
end

-- The Echoes that are kept for the next life are the most important ones, so they come first, and the rest stays in its order.
function BN.KeptFirst(build)
  local list = {}

  for _, kept in ipairs({ true, false }) do
    for _, wish in ipairs(build.echoes) do
      if (wish.k or false) == kept then
        list[#list + 1] = wish
      end
    end
  end

  build.echoes = list
end

-- something about a build is different now
function BN.Touch(build)
  -- once somebody has changed it, it's his own and no guess any more
  build.at, build.guess, build.from = time(), nil, nil

  if BN.Share then
    BN.Share.Touch(build)
  end

  BN.Changed()
end

-- A list of Echoes as a build, the best and most first: group -> { count, best }
local function Filled(build, mine)
  for group, one in pairs(mine) do
    build.echoes[#build.echoes + 1] = { g = group, n = one.count, q = 0, best = one.best, k = one.locked or nil }
  end

  table.sort(build.echoes, function(a, b)
    if a.k ~= b.k then
      return a.k == true
    elseif a.best ~= b.best then
      return a.best > b.best
    elseif a.n ~= b.n then
      return a.n > b.n
    end

    return a.g < b.g
  end)

  for index, wish in ipairs(build.echoes) do
    wish.best = nil

    if index > ECHOES then
      build.echoes[index] = nil
    end
  end

  return build
end

-- Everything of a build but its Echoes, as it is right now: talents, glyphs, and the gear that you wear with its affixes, enchants and gems
function BN.Wearing()
  local affixes = {}

  for family in pairs(BN.WornAffixes()) do
    affixes[#affixes + 1] = family
  end

  table.sort(affixes)

  return { affixes = affixes, talents = BN.Talents.Mine(), armor = BN.WornArmor(), glyphs = BN.Glyphs.Mine(), gear = BN.Gear.Mine(), spots = BN.WornSpots() }
end

-- What you have right now as a build: your Echoes and all of that
function BN.BuildFromNow(name)
  local build = Filled({ name = name or "What I have", class = BN.class, goal = "farm", echoes = {}, affixes = {} }, BN.Echoes.Mine())

  for part, value in pairs(BN.Wearing()) do
    build[part] = value
  end

  return BN.AddBuild(build)
end

-- The Echoes that a life had at its end, or has right now, as a build. nil when there are none.
function BN.BuildFromLife(one, class)
  local mine = {}

  local function Add(id)
    local group = BN.Echoes.Group(id)

    if group then
      local echo = mine[group] or { count = 0, best = 0 }

      mine[group], echo.count, echo.best = echo, echo.count + 1, math.max(echo.best, BN.Echoes.Quality(id))
    end
  end

  for _, pick in ipairs(BN.Lives.Picks(one)) do
    if pick.lost == 0 then
      Add(pick.id)
    end
  end

  for _, id in ipairs(type(one.perm) == "table" and one.perm or {}) do
    Add(id)
  end

  if next(mine) then
    return BN.AddBuild(Filled({ name = format("Life of %s", BN.Day(one.ended or one.at)), class = class, goal = "farm", echoes = {}, affixes = {} }, mine))
  end
end

-- Codes

-- without s, because whoever is drunk says sh in the chat
local ABC = "0123456789abcdefghijklmnopqrtuvwxyzABCDEFGHIJKLMNOPQRTUVWXYZ"
local BASE = #ABC

-- a number in few letters
local function Pack(number)
  local text = ""

  number = floor(max(0, number or 0))

  repeat
    local rest = number % BASE

    text = sub(ABC, rest + 1, rest + 1) .. text
    number = (number - rest) / BASE
  until number == 0

  return text
end

local function Unpack(text)
  local number = 0

  for letter in gmatch(text or "", ".") do
    local at = string.find(ABC, letter, 1, true)

    if not at then
      return nil
    end

    number = number * BASE + at - 1
  end

  return text and text ~= "" and number or nil
end

BN.Pack, BN.Unpack = Pack, Unpack

local function Join(list, run)
  local parts = {}

  for index, one in ipairs(list) do
    parts[index] = run(one)
  end

  return table.concat(parts, ",")
end

-- "BULL1:My build:Mfc:echoes:never:affixes:stats:by:note:armor:talents:glyphs:gear:spots:locks:macros". The three letters are class, goal and role, armor is one letter,
-- the talents are a digit for each, see Talents.lua, for the gear see Gear.lua, and spots is where the affixes are, see Affixes.lua. The macros are in Macros.lua, and older
-- versions don't look at them.
function BN.BuildCode(build)
  local spots = BN.WriteSpots(build.affixes, build.spots)
  local code = table.concat({ "BULL1", Clean(build.name, NAME), LETTERS[build.class] .. sub(build.goal, 1, 1) .. sub(build.role, 1, 1), Join(build.echoes, function(wish)
    return Pack(wish.g) .. (((wish.n or 0) > 0 or (wish.q or 0) > 0) and "." .. Pack(wish.n or 0) or "") .. ((wish.q or 0) > 0 and "." .. Pack(wish.q) or "")
  end), Join(build.never, Pack), Join(build.affixes, function(family) return Pack(family + 1) end), Join(build.stats, tostring), build.by or BN.name, Clean(
    build.note, NOTE), sub(build.armor or "", 1, 1), build.talents or "", Join(build.glyphs or {}, Pack), BN.Gear.Write(build.gear) }, ":")

  local locks = {}

  -- the Echoes that are worth a place for the next life
  for _, wish in ipairs(build.echoes) do
    locks[#locks + 1] = wish.k and wish.g or nil
  end

  if build.macros then
    code = code .. ":" .. spots .. ":" .. Join(locks, Pack)

    return code .. ":" .. BN.Macros.Write(build.macros, #code)
  elseif spots ~= "" or locks[1] then
    return code .. ":" .. spots .. (locks[1] and ":" .. Join(locks, Pack) or "")
  end

  -- without glyphs and gear it's as long as it was before there were any
  return (gsub(code, "^([^:]*" .. string.rep(":[^:]*", 10) .. "):+$", "%1"))
end

-- Ebonhold's own code with the Echoes alone. Its Echo journal takes it, and so does the Echo Builder on its website, where a build can be published
-- for everybody. There an Echo is one of its qualities, so each goes in at its best one, and there's no room for more than a run has.
function BN.EbonholdCode(build)
  local parts, counts, left = {}, {}, RUN

  -- first everything that has a number, and one of each where you take as many as you can get. What's left goes to those.
  for _, more in ipairs({ false, true }) do
    for index, wish in ipairs(build.echoes) do
      local echo, asked = BN.Echoes.Echo(wish.g, build.class), wish.n or 0
      local add = echo and (more and (asked == 0 and echo.stacks - counts[index] or 0) or asked > 0 and asked or 1) or 0

      add = min(left, add)
      counts[index], left = (counts[index] or 0) + add, left - add
    end
  end

  for index, wish in ipairs(build.echoes) do
    if counts[index] > 0 then
      local echo = BN.Echoes.Echo(wish.g, build.class)

      parts[#parts + 1] = format("%d.%d.%d", echo.ids[echo.best], echo.best, counts[index])
    end
  end

  return format("EBH1:%s:%s:%s", table.concat(parts, ","), build.class, (gsub(build.name, "[;,]", "")))
end

-- the talents as a link to the calculator on Ebonhold's website
function BN.TalentLink(build)
  local _, points = BN.Talents.Short(build.talents)

  return format("%stalent-calculator?c=%s%s&t=%s", SITE, build.class == "DEATHKNIGHT" and "death-knight" or string.lower(build.class), points > 71 and "&x=1" or "", (gsub(
    build.talents, "%-+$", "")))
end

local function ByLetter(list, letter, fallback)
  for _, one in ipairs(list) do
    if sub(one[1], 1, 1) == letter then
      return one[1]
    end
  end

  return fallback
end

local function ReadOwn(code)
  local parts = {}

  for part in gmatch(code .. ":", "([^:]*):") do
    parts[#parts + 1] = part
  end

  local class = BACK[sub(parts[3] or "", 1, 1)]

  if #parts < 8 or not class then
    return nil
  end

  local build = { name = parts[2], class = class, goal = ByLetter(BN.GOALS, sub(parts[3], 2, 2), "farm"), role = ByLetter(BN.ROLES, sub(parts[3], 3, 3)),
    echoes = {}, never = {}, affixes = {}, stats = {}, by = Clean(parts[8], 12), note = parts[9],
    armor = parts[10] and parts[10] ~= "" and ByLetter(BN.ARMORS, parts[10]) or nil, talents = parts[11], gear = BN.Gear.Read(parts[13]),
    macros = BN.Macros.ReadAll(parts[16]) }

  if parts[12] and parts[12] ~= "" then
    build.glyphs = {}

    for one in gmatch(parts[12], "%w+") do
      build.glyphs[#build.glyphs + 1] = Unpack(one) or 0
    end
  end

  for one in gmatch(parts[4], "[^,]+") do
    local group, count, quality = match(one, "^(%w+)%.?(%w*)%.?(%w*)$")

    group = Unpack(group)

    if group and #build.echoes < ECHOES then
      build.echoes[#build.echoes + 1] = { g = group, n = min(80, Unpack(count) or 0), q = min(4, Unpack(quality) or 0) }
    end
  end

  for one in gmatch(parts[15] or "", "%w+") do
    local wish = build.echoes[BN.HasEcho(build, Unpack(one)) or 0]

    if wish then
      wish.k = true
    end
  end

  for one in gmatch(parts[5], "%w+") do
    if #build.never < NEVER then
      build.never[#build.never + 1] = Unpack(one)
    end
  end

  for one in gmatch(parts[6], "%w+") do
    if #build.affixes < AFFIXES and Unpack(one) then
      build.affixes[#build.affixes + 1] = Unpack(one) - 1
    end
  end

  build.spots = BN.ReadSpots(build.affixes, parts[14])

  for one in gmatch(parts[7], "%w+") do
    if #build.stats < STATS and BN.Stat(one) then
      build.stats[#build.stats + 1] = one
    end
  end

  return build
end

local function Class(text)
  local class = string.upper((gsub(text or "", "[^%a]", "")))

  return CLASSES[class] and class or nil
end

-- Fills a build with Echoes from somewhere else. There every quality of an Echo is one of its own. Here they're one wish with all the stacks
-- together, in any quality: while you level you take what comes, and the better one first.
local function Adder(build)
  local seen = {}

  return function(id, count, no)
    local group = BN.Echoes.Group(tonumber(id) or 0)
    local wish = group and seen[group]

    count = max(1, tonumber(count) or 1)

    if not group or wish and (no or wish == true) then
      return
    elseif no then
      build.never[#build.never + 1], seen[group] = group, true
    elseif wish then
      wish.n = min(80, wish.n + count)
    elseif #build.echoes < ECHOES then
      wish = { g = group, n = count, q = 0 }
      build.echoes[#build.echoes + 1], seen[group] = wish, wish
    end
  end
end

-- Ebonhold's own code, "EBH1:200632.3.1,201262.3.1.1:MAGE:My build": number, quality, stacks, and a 1 for "not this one". And links of the builders on
-- project-ebonhold.com: "...echo-builder-v2?b=200632-201262.3!200044&c=death-knight" and "...talent-calculator?c=hunter&x=1&t=2-01".
local function ReadTheirs(text)
  local build = { echoes = {}, never = {}, affixes = {}, stats = {} }
  local Add = Adder(build)

  local code = match(text, "[Ee][Bb][Hh]1:([^\r\n]+)")
  local query = not code and (match(text, "echo%-builder[%w%-]*/?%?(%S+)") or match(text, "talent%-calculator[%w%-]*/?%?(%S+)"))

  if code then
    local list, rest = match(code, "^([^:]*):?(.*)$")
    local class, name = match(rest, "^([^:]*):(.*)$")

    build.name, build.class = name or rest, Class(class or rest)

    for one in gmatch(list, "[^,]+") do
      local id, _, count, no = match(one, "^%s*(%d+)%.?(%d*)%.?(%d*)%.?(%d*)%s*$")

      if id then
        Add(id, count, no == "1")
      end
    end
  elseif query then
    query = gsub(gsub(query, "#.*$", ""), "%%(%x%x)", function(sign) return string.char(tonumber(sign, 16)) end)

    for name, value in gmatch(query, "([^&=]+)=([^&]*)") do
      if name == "b" then
        for one in gmatch(value, "([^%-!]+)") do
          local id, count = match(one, "^(%d+)%.?(%d*)$")

          Add(id, count)
        end
      elseif name == "t" then
        build.talents = BN.Talents.Mend(value)
      elseif name == "c" then
        build.class = Class(value)
      end
    end
  end

  if #build.echoes == 0 and not build.talents then
    return nil
  end

  build.name = Clean(build.name, NAME) ~= "" and build.name or build.talents and "Talents" or "Echo Builder"

  return build
end

-- The code of another addon that picks Echoes: "EP2;pick=g12,g34;fallback=g5;avoid=g8;banish=g9;hunt=g12;targets=g12:3;desired=g12:3". g is the number of a group, s that of a spell. What it
-- picks stands first, then what it rolls for, then what it takes when there's nothing better. It doesn't say for which class it is, so it's for yours.
local function ReadPicks(text)
  local code, parts, seen = match(text, "EP[12];([^\r\n]+)"), {}, {}

  if not code then
    return nil
  end

  for name, list in gmatch(code, "(%a+)=([^;]*)") do
    parts[name] = list
  end

  local build = { name = "Echo picks", class = BN.class, echoes = {}, never = {}, affixes = {}, stats = {} }

  local function Group(key)
    local kind, number = match(key, "^%s*([gs])(%d+)")
    local group = kind == "s" and BN.Echoes.Group(tonumber(number)) or kind == "g" and tonumber(number) or nil

    return group and BN.Echoes.Echo(group) and group or nil
  end

  for _, name in ipairs({ "pick", "hunt", "fallback" }) do
    for key in gmatch(parts[name] or "", "[^,]+") do
      local group = Group(key)

      if group and not seen[group] and #build.echoes < ECHOES then
        seen[group] = { g = group, n = 0, q = 0 }
        build.echoes[#build.echoes + 1] = seen[group]
      end
    end
  end

  for _, name in ipairs({ "targets", "desired" }) do
    for key, count in gmatch(parts[name] or "", "([^,:]+):(%d+)") do
      local wish = seen[Group(key) or 0]

      if wish then
        wish.n = min(80, tonumber(count))
      end
    end
  end

  for _, name in ipairs({ "banish", "avoid" }) do
    for key in gmatch(parts[name] or "", "[^,]+") do
      local group = Group(key)

      if group and not seen[group] and #build.never < NEVER then
        build.never[#build.never + 1], seen[group] = group, {}
      end
    end
  end

  return build.echoes[1] and build or nil
end

-- a build out of a text, or nil
function BN.ReadBuild(text)
  text = tostring(text or "")

  local own = match(text, "BULL1:[^\r\n]+")

  if own then
    return ReadOwn(own)
  end

  return ReadPicks(text) or ReadTheirs(text)
end

-- Builds that Ebonhold's own addon knows: your loadouts and wishlists, and the ones that others have put there. { name, by, class, echoes, own }
function BN.EbonholdBuilds()
  local service, list = BN.Part("PerkService"), {}

  if type(service) ~= "table" then
    return list
  end

  -- kind: "live" is a loadout that one can play, "wish" a wishlist that the server keeps, and "file" one that's only on this computer
  local function Add(source, own, kind)
    for key, one in pairs(type(source) == "table" and source or {}) do
      if type(one) == "table" and type(one.echoes) == "table" and #one.echoes > 0 then
        list[#list + 1] = { name = one.name or "?", by = one.author, class = one.class or BN.class, echoes = one.echoes, own = own, kind = kind or own and (one.verified == false and "wish" or "live") or nil,
          slot = tonumber(one.slot) or tonumber(key), from = one }
      end
    end
  end

  Add(BN.Call(service.GetServerBuildSlots), true)
  Add(BN.Call(service.GetEchoLoadouts), true, "file")
  Add(BN.Call(service.GetSharedEchoLoadouts), false)

  return list
end

-- Deletes one of yours out of Ebonhold's Echo journal, for good. The server does that with wishlists, but never with a loadout that one can play. Returns false when it can't be done.
function BN.DropEbonhold(one)
  local service = BN.Part("PerkService")

  if type(service) ~= "table" then
    return false
  elseif one.kind == "file" and type(service.DeleteEchoLoadout) == "function" then
    -- by what it is and not by its number, that may have changed
    for index, other in ipairs(BN.Call(service.GetEchoLoadouts) or {}) do
      if other == one.from then
        BN.Call(service.DeleteEchoLoadout, index)
        BN.Changed()

        return true
      end
    end
  elseif one.kind == "wish" and type(service.DeleteServerBuildSlot) == "function" and BN.Call(service.DeleteServerBuildSlot, one.slot) ~= false then
    BN.After(1.5, BN.AskEbonholdBuilds)
    BN.After(3, BN.Changed)

    return true
  end

  return false
end

function BN.AskEbonholdBuilds()
  local service = BN.Part("PerkService")

  if type(service) == "table" then
    BN.Call(service.RequestServerBuildSlots)
    BN.Call(service.RequestSharedEchoLoadouts, BN.class)
  end
end

-- one of those as a build of ours
function BN.FromEbonhold(one)
  local build = { name = one.name, class = one.class, by = one.by, goal = one.goal or "farm", echoes = {}, never = {} }
  local Add = Adder(build)

  for _, echo in ipairs(one.echoes) do
    Add(echo.spellId, echo.stacks, echo.avoid)
  end

  return build
end

BN.Start(function()
  for index = #List(), 1, -1 do
    if type(List()[index]) ~= "table" or not tonumber(List()[index].id) then
      table.remove(List(), index)
    else
      Mend(List()[index])
    end
  end
end)
