-- Short results for Moophisto: how your fights went, and with which build, so that better builds can be worked out from them, also from players without EbonForge (his own wish). They travel through the hidden channel, in
-- which everybody with this addon already tells the others what he plays. Everybody's addon says them, and only Moophisto's keeps them. His EbonForge passes them on.
--
--   result;<letters>;<part><parts>;<piece>;?
--
-- The pieces together are fields with "/" between them, and numbers are written with 36 signs, so that it's only a few lines. What the other side can look up by its number has no name in here. Your name isn't in
-- there, but the server says who has said a line, as with everything in that channel. Moophisto's addon writes the fight down without it. It only remembers which letters belong to whom, so that nobody can be
-- a hundred players.
--
-- It's one fight every five minutes at most, and fewer when many are there. A test of your damage goes first, then a boss. The tick in the fight log switches it off.

local _, BN = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local concat, find, format, gmatch, gsub, lower, match, sub = table.concat, string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local WORD, VERSION = "result", 1
local PIECE, PIECES = 170, 9            -- letters of one line, and so many lines at most
local ROOM = PIECE * PIECES - 3 * PIECES  -- a piece can be up to three letters shorter, so that no sign gets cut
local GAP, EACH = 300, 10               -- seconds between two fights of yours, and for each one who's there so many more
local FIRST = 60                        -- and after the login
local OLD = 1800                        -- a fight that had to wait that long isn't said any more
local PATIENCE = 120                    -- so long the lines of one fight may take
local BETWEEN = 200                     -- nobody is believed more often than that
local SOURCES, AURAS = 12, 16           -- where the most damage came from, and the buffs and debuffs that were on the longest
local PLAYERS = 3000                    -- so many are remembered
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local STATS = { "str", "agi", "sta", "int", "spi", "ap", "sp", "crit", "haste", "hit", "exp", "arp", "mastery", "vers", "armor" }
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local QUALITY = "ABCDE"

local Results = {}

BN.Results = Results

local waiting                           -- { at, rank, body }: the fight that goes out next
local saidAt                            -- when the last one went out
local halves = {}                       -- sender -> { id, at, parts, have, all }
local took = {}                         -- sender -> when the last one of his came

-- Numbers and names

local function Short(number)
  local text = ""

  number = floor(max(0, min(1e15, tonumber(number) or 0)) + 0.5)

  repeat
    local digit = number % 36

    text, number = sub(DIGITS, digit + 1, digit + 1) .. text, (number - digit) / 36
  until number < 1

  return text
end

local function Long(text)
  return type(text) == "string" and #text < 11 and match(text, "^%w+$") and tonumber(text, 36) or nil
end

-- a name without the signs that mean something in here, and without a dot, which other addons take for a web address
local function Name(text)
  text = strtrim((gsub(gsub(tostring(text or ""), "[%c|;:,/?%^~%.]", " "), " +", " ")))

  return (gsub(sub(text, 1, 40), "[\192-\255][\128-\191]*$", ""))
end

local function Split(text, sign)
  local list = {}

  for part in gmatch((text or "") .. sign, "([^" .. sign .. "]*)" .. sign) do
    list[#list + 1] = part
  end

  return list
end

-- a list of parts as one field, and nothing for none
local function Field(list, run)
  local parts = {}

  for _, one in ipairs(list) do
    parts[#parts + 1] = run(one)
  end

  return concat(parts, ",")
end

-- Saying it

-- a piece of gear with its enchant and its gems: item:enchant:gem:gem:gem, without the empty ones at the end
local function Worn(piece, count)
  local parts, last = {}, 1

  for index = 1, count do
    parts[index] = Short(piece[index])
    last = (tonumber(piece[index]) or 0) > 0 and index or last
  end

  return concat(parts, ":", 1, last)
end

local function Body(one, raw, groups, tag)
  local class
  local person, seconds = one.person, max(1, one.seconds)

  for index, name in ipairs(CLASSES) do
    class = name == BN.class and index or class
  end

  local flags = (one.test and 1 or 0) + (one.boss and 2 or 0) + (one.killed and 4 or 0) + (one.inside and 8 or 0) + (one.changed and 16 or 0)
  local head = { VERSION, class or 0, UnitLevel("player"), (BN.Gear.Level() or 0) * 10, one.torment or 0, seconds * 10, person.damage, min(seconds, one.active or seconds) * 10, one.players or 1, one.enemies or 0, (one.share or 1) * 1000,
    one.healing or 0, one.taken or 0, one.deaths or 0, flags }
  local echoes = Field(raw.echoes, function(echo)
    local counts, text = {}, ""

    for id, count in pairs(echo[2].ids) do
      local quality = min(4, max(0, BN.Echoes.Quality(id) or 0)) + 1

      counts[quality] = (counts[quality] or 0) + count
    end

    for quality = 1, 5 do
      text = text .. (counts[quality] and sub(QUALITY, quality, quality) .. Short(counts[quality]) or "")
    end

    return Short(echo[1]) .. text
  end)
  local affixes, gear, stats = {}, {}, {}

  for family, worn in pairs(raw.worn) do
    affixes[#affixes + 1] = Short(family) .. "A" .. Short(worn.rank) .. "B" .. Short(raw.often[family] or 1)
  end

  table.sort(affixes)

  for slot = 1, 19 do
    gear[slot] = raw.gear[slot] and Worn(raw.gear[slot], 5) or ""
  end

  local said = one.stats or BN.Logs.Stats()

  for index, name in ipairs(STATS) do
    stats[index] = Short((tonumber(match(said, '"' .. name .. '":([%d%.]+)')) or 0) * 10)
  end

  local parts, sources = BN.Logs.Parts(person), {}

  for index = 1, min(SOURCES, #parts) do
    local part = parts[index]
    local group = part.kind == "echo" and groups[lower(part.name)]
    local key = group and "e" .. Short(group) or part.kind == "own" and part.id and "o" .. Short(part.id) or part.kind == "pet" and "p" .. (part.id and Short(part.id) or "") or "x" .. Name(part.name)

    sources[index] = concat({ key, Short(floor(part.amount / person.damage * 1000)), Short(part.hits), Short(part.crits) }, ":")
  end

  local auras, seen = {}, {}

  for _, aura in pairs(one.auras or {}) do
    seen[#seen + 1] = aura.spell > 0 and aura or nil
  end

  -- what's from you says more about a build than what somebody else has put there
  table.sort(seen, function(a, b)
    if a.mine ~= b.mine then
      return a.mine > b.mine
    end

    return a.time > b.time or a.time == b.time and a.key < b.key
  end)

  for index = 1, min(AURAS, #seen) do
    local aura = seen[index]

    auras[index] = concat({ Short(aura.spell), Short(aura.on + 2 * aura.bad + 4 * aura.mine), Short(min(100, aura.time / seconds * 100)), Short(aura.stacks) }, ":")
  end

  local body = {}

  for index, text in ipairs({ Field(head, Short), tag, Name(one.zone), Name(one.target), (gsub(BN.SAYS, "%.", "-")), raw.talents or "", Field(raw.glyphs, function(spell) return spell > 0 and Short(spell) or nil end), echoes, concat(affixes, ","),
    concat(gear, ","), concat(stats, ","), concat(sources, ","), concat(auras, ",") }) do
    body[index] = text
  end

  -- When it's too long for the lines, the buffs that were on the shortest go first, and then the enchants and gems. A fight without them is better than none.
  while #concat(body, "/") > ROOM and #auras > 0 do
    auras[#auras] = nil
    body[13] = concat(auras, ",")
  end

  if #concat(body, "/") > ROOM then
    for slot = 1, 19 do
      gear[slot] = raw.gear[slot] and Worn(raw.gear[slot], 1) or ""
    end

    body[10] = concat(gear, ",")
  end

  return concat(body, "/")
end

-- does this go out?
function Results.On()
  return BN.opt.fightsend and BN.Logs.On() and _G.MooHerd ~= nil
end

-- A fight was written down, see Logs.lua. It waits for its turn, and a better one takes its place.
function Results.Offer(one, raw, groups, tag)
  if not Results.On() or UnitLevel("player") < 80 then
    return
  end

  local rank = one.test and 3 or one.boss and 2 or 1

  if not waiting or rank >= waiting.rank or GetTime() - waiting.at > OLD then
    waiting = { at = GetTime(), rank = rank, body = Body(one, raw, groups, tag) }
  end
end

-- the body in pieces, and no letter gets cut into halves
local function Pieces(body)
  local list, at = {}, 1

  while at <= #body do
    local til = min(#body, at + PIECE - 1)

    while til < #body and find(sub(body, til + 1, til + 1), "[\128-\191]") do
      til = til - 1
    end

    list[#list + 1], at = sub(body, at, til), til + 1
  end

  return list
end

local function Look()
  local now = GetTime()

  saidAt = saidAt or now - GAP + FIRST

  if not waiting or not Results.On() or not MooHerd:Inside() or UnitAffectingCombat("player") or UnitIsAFK("player") or now - saidAt < max(GAP, (MooHerd:Live(BN.LETTER) or 1) * EACH) then
    return
  end

  local one = waiting

  waiting = nil

  if now - one.at > OLD then
    return
  end

  local pieces, id = Pieces(one.body), Short(random(36, 46655))

  if #pieces > PIECES then
    return
  end

  saidAt = now

  for index, piece in ipairs(pieces) do
    MooHerd:Tell(function() return Results.On() and format("%s;%s;%d%d;%s;?", WORD, id, index, #pieces, BN.Channel.Sober(piece)) or nil end)
  end
end

-- Moophisto's side

-- Each player has letters of his own, and each letters belong to one player. The names stay in the addon's own saved file.
local function Known(sender, tag)
  local book = BN.Under(BN.db, "results")
  local players, tags = BN.Under(book, "players"), BN.Under(book, "tags")
  local key = lower(sender)

  if players[key] or tags[tag] then
    return players[key] == tag and tags[tag] == key
  end

  if (book.count or 0) >= PLAYERS then
    return false
  end

  players[key], tags[tag], book.count = tag, key, (book.count or 0) + 1

  return true
end

-- makes the two lines out of it that the fight log would have. Returns nil when something in it can't be.
local function Read(body)
  local Object, Text, Number = BN.Logs.Json.Object, BN.Logs.Json.Text, BN.Logs.Json.Number
  local field = Split(body, "/")
  local head = Split(field[1], ",")

  for index = 1, 15 do
    head[index] = Long(head[index])

    if not head[index] then
      return nil
    end
  end

  local class, seconds, damage, flags, tag = CLASSES[head[2]], head[6] / 10, head[7], head[15], field[2]

  if #field ~= 13 or head[1] ~= VERSION or not class or head[3] ~= 80 or seconds < 5 or seconds > 14400 or damage < 1 or damage > 1e13 or head[9] < 1 or head[9] > 40 or head[11] > 1000 or flags > 31 or head[8] > head[6]
    or not match(tag, "^%w%w%w%w%w%w%w%w%w%w$") or tag ~= lower(tag) or not match(field[5], "^%d[%d%-]*$") or #field[5] > 12 or not match(field[6], "^[%d%-]*$") or #field[6] > 120 then
    return nil
  end

  local function Flag(value)
    return floor(flags / value) % 2 == 1
  end

  local glyphs, echoes, affixes, gear, stats, sources, auras = {}, {}, {}, {}, {}, {}, {}

  for one in gmatch(field[7], "[^,]+") do
    glyphs[#glyphs + 1] = Long(one) and Number(Long(one)) or nil
  end

  for one in gmatch(field[8], "[^,]+") do
    local group, counts = match(one, "^([%l%d]+)([%w]+)$")
    local echo = group and BN.Echoes.Echo(Long(group) or 0)
    local list = { 0, 0, 0, 0, 0 }

    if not echo or not find(counts, "^%u") then
      return nil
    end

    for quality, count in gmatch(counts, "(%u)([%l%d]+)") do
      local place = find(QUALITY, quality, 1, true)

      if not place or not Long(count) or Long(count) > 200 then
        return nil
      end

      list[place] = Long(count)
    end

    echoes[#echoes + 1] = format("[%d,%s,[%s]]", Long(group), Text(echo.name), concat(list, ","))
  end

  for one in gmatch(field[9], "[^,]+") do
    local family, rank, often = match(one, "^([%l%d]+)A([%l%d]+)B([%l%d]+)$")
    local affix = family and BN.Affix(Long(family))

    if not affix then
      return nil
    end

    affixes[#affixes + 1] = format("[%d,%s,%d,%d]", Long(family), Text(affix.name or "?"), min(100, Long(rank)), max(1, min(19, Long(often))))
  end

  for slot, one in ipairs(Split(field[10], ",")) do
    local piece = Split(one, ":")

    -- up to 1.7 it was the item alone
    if slot <= 19 and Long(piece[1]) and Long(piece[1]) > 0 and #piece <= 5 then
      for index = 2, 5 do
        piece[index] = min(1e7, Long(piece[index]) or 0)
      end

      gear[#gear + 1] = format("[%d,%d,%d,%d,%d,%d]", slot, Long(piece[1]), piece[2], piece[3], piece[4], piece[5])
    end
  end

  for index, one in ipairs(Split(field[11], ",")) do
    stats[index] = STATS[index] and Long(one) and { STATS[index], min(1e7, Long(one) / 10) } or nil
  end

  if #stats ~= #STATS or #glyphs > 6 or #echoes > 150 or #affixes > 20 then
    return nil
  end

  local rest = damage

  for one in gmatch(field[12], "[^,]+") do
    local kind, key, part, hits, crits = match(one, "^(%l)([^:]*):(%w+):(%w+):(%w+)$")
    local id = (kind == "e" or kind == "o" or kind == "p") and Long(key) or nil
    local echo = kind == "e" and id and BN.Echoes.Echo(id)
    local name = kind == "p" and (id and GetSpellInfo(id) or "Pet") or kind == "x" and key ~= "" and key or echo and echo.name or kind == "o" and id and (GetSpellInfo(id)) or nil

    part, hits, crits = Long(part), Long(hits), Long(crits)

    if part and hits and crits and crits <= hits and part <= 1000 and name and part > 0 and #sources < SOURCES then
      local amount = min(rest, floor(damage * part / 1000))

      rest = rest - amount
      sources[#sources + 1] = Object({ { "name", name }, { "from", kind == "e" and "echo" or kind == "o" and "own" or kind == "p" and "pet" or "other" }, { "echo", kind == "e" and id or nil }, { "spell", (kind == "o" or kind == "p") and id or nil },
        { "damage", amount }, { "hits", hits }, { "crits", crits } })
    end
  end

  if rest > 0 then
    sources[#sources + 1] = Object({ { "name", "The rest" }, { "from", "other" }, { "damage", rest } })
  end

  for one in gmatch(field[13], "[^,]+") do
    local id, how, part, stacks = match(one, "^(%w+):(%w+):(%w+):(%w+)$")

    id, how, part, stacks = Long(id), Long(how), Long(part), Long(stacks)

    local name = id and how and part and stacks and GetSpellInfo(id)

    if name and how < 8 and part <= 100 and stacks <= 1000 and #auras < AURAS then
      auras[#auras + 1] = format("[%d,%s,%d,%d,%s,%d,%d]", id, Text(name), how % 2, floor(how / 2) % 2, Number(seconds * part / 100), stacks, floor(how / 4))
    end
  end

  local talents = field[6] ~= "" and field[6] or nil
  local setup, number = BN.Logs.Numbered({ { "class", class }, { "talents", talents and (BN.Talents.Short(talents)) or nil }, { "ranks", talents }, { "glyphs", glyphs }, { "echoes", echoes }, { "affixes", affixes }, { "gear", gear } })
  local at = time()
  local line = Object({ { "kind", "fight" }, { "v", 1 }, { "addon", (gsub(field[5], "%-", ".")) }, { "via", "game" }, { "at", at }, { "char", tag }, { "setup", number }, { "changed", Flag(16) }, { "test", Flag(1) }, { "class", class },
    { "level", head[3] }, { "gear", head[4] / 10 }, { "torment", head[5] }, { "zone", field[3] }, { "inside", Flag(8) }, { "players", head[9] }, { "target", field[4] }, { "boss", Flag(2) }, { "killed", Flag(4) }, { "enemies", head[10] },
    { "seconds", seconds }, { "active", head[8] / 10 }, { "damage", damage }, { "dps", damage / seconds }, { "share", head[11] / 1000 }, { "healing", head[12] }, { "taken", head[13] }, { "deaths", head[14] }, { "buffs", {} },
    { "auras", auras }, { "foes", {} }, { "stats", Object(stats), true }, { "sources", sources } })

  return tag, at, number, setup, line
end

local function Hear(rest, sender)
  if not BN.Bell.CanRing() then
    return
  end

  local id, index, all, piece = match(rest, "^(%w+);(%d)(%d);([^;?]*);")
  local now = GetTime()

  index, all = tonumber(index), tonumber(all)

  if not id or #id > 4 or index < 1 or index > all or now - (took[sender] or -9999) < BETWEEN then
    return
  end

  local half = halves[sender]

  if not half or half.id ~= id or half.all ~= all or now - half.at > PATIENCE then
    half = { id = id, at = now, all = all, have = 0, parts = {} }
    halves[sender] = half
  end

  if not half.parts[index] then
    half.parts[index], half.have = piece, half.have + 1
  end

  if half.have < all then
    return
  end

  halves[sender], took[sender] = nil, now

  local tag, at, number, setup, line = Read(BN.Channel.Unsober(concat(half.parts)))

  if tag and Known(sender, tag) then
    BN.Logs.Other(at, number, setup, line)
    BN.Changed()
  end
end

BN.Start(function()
  if _G.MooHerd and MooHerd.Listen then
    MooHerd:Listen(WORD, Hear)
    BN.Every(5, function() BN.Safe(Look) end)
  end
end)
