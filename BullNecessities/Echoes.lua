-- Echoes: what there is, what you have, and taking the right ones. While you level you get a choice of three again and again. With a build
-- chosen this takes what the build wants, rolls again while something is still missing, and leaves alone what is yours to decide.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local BITS = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256,
  DRUID = 1024 }
local QUALITY = { [0] = "Common", "Uncommon", "Rare", "Epic", "Legendary" }
-- the game's colors, a bit lighter, because blue and purple are hard to read on a dark window
local COLOR = { [0] = "f0f0f0", "4be04b", "4d9dff", "c07cf7", "ff9a33" }
local RAISE = { 250, 500 }              -- Orbs that a stack costs on its way to green, and to blue. When Ebonhold has another price it's remembered, see Echoes.Raise.
local LOG = 12                          -- choices that are remembered for the page
local LAST = 75                         -- from this level on no reroll is kept for later, because there's hardly any later

local Echoes = {}

BN.Echoes = Echoes
BN.QUALITY = QUALITY
Echoes.RUN = 79                         -- one for each level from 2 to 80. Ebonhold's own journal counts the same.
Echoes.PLACES = 6                       -- so many more can come along from the life before, see Locks.lua
Echoes.ORBS = 100                       -- more don't go into one choice

-- The catalog. An Echo comes in up to four qualities, and each of them has a number of its own. They share the number of their group.

local catalog = {}                      -- class -> { group -> echo, list = sorted by name }
local groupOf = {}

local function Source()
  local source = BN.Part("PerkDatabase")

  return type(source) == "table" and source or {}
end

function Echoes.Group(id)
  if groupOf[id] == nil then
    local one = Source()[id]

    groupOf[id] = type(one) == "table" and one.groupId or false
  end

  return groupOf[id] or nil
end

-- Is this Echo still in the game? Ebonhold has taken some out, and a build that has one of them is from before that. While nothing is known all are.
function Echoes.Alive(id)
  local one = Source()[id]

  if type(one) ~= "table" then
    return next(Source()) == nil
  end

  return not one.disabled
end

-- "Warrior - Ember Spark - Common" is "Ember Spark"
local function Name(id, one)
  local name = GetSpellInfo(id)

  if name then
    return name
  end

  name = gsub(one.comment or "?", " %- %a+$", "")

  return match(name, "^%a[%a ]- %- (.+)$") or name
end

-- All Echoes of a class: { group, name, icon, ids = { [quality] = number }, best, least, families, tome, stacks, level }
function Echoes.All(class)
  class = class or BN.class

  if catalog[class] then
    return catalog[class]
  end

  local mine, bit_ = { list = {} }, BITS[class] or 0

  for id, one in pairs(Source()) do
    if type(one) == "table" and not one.disabled and one.groupId and bit.band(one.classMask or 0, bit_) > 0 then
      local echo = mine[one.groupId]

      if not echo then
        echo = { group = one.groupId, ids = {}, families = one.families or {}, stacks = one.maxStack or 1, level = one.minLevel or 1 }
        mine[one.groupId] = echo
        mine.list[#mine.list + 1] = echo
      end

      local quality = one.quality or 0

      echo.ids[quality] = id
      echo.best = max(echo.best or 0, quality)
      echo.least = min(echo.least or 9, quality)
      echo.tome = echo.tome or one.isTome or nil
    end
  end

  for _, echo in ipairs(mine.list) do
    local id = echo.ids[echo.best]

    echo.name, echo.icon = Name(id, Source()[id]), select(3, GetSpellInfo(id))
  end

  table.sort(mine.list, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.group < b.group
  end)

  -- as long as the game's own addon isn't there the list would be empty for good
  if mine.list[1] then
    catalog[class] = mine
  end

  return mine
end

function Echoes.Echo(group, class)
  return Echoes.All(class)[group]
end

-- the one of its numbers that has the tome, or the best one when it needs none
function Echoes.TomeOf(echo)
  for _, id in pairs(echo.tome and echo.ids or {}) do
    if Source()[id].isTome then
      return id
    end
  end

  return echo.ids[echo.best]
end

-- What can be found of an Echo: its name, its families, and what it does as soon as that has been read. Reading takes a moment, so while somebody
-- looks at the page Echoes.Learn reads a few at a time.
function Echoes.Words(echo)
  if echo.words then
    return echo.words
  end

  local words = lower(echo.name .. " " .. table.concat(echo.families, " "))

  if echo.text then
    echo.words = words .. " " .. lower(echo.text)
  end

  return echo.words or words
end

function Echoes.Learn(class)
  local list, count = Echoes.All(class).list, 0

  for _, echo in ipairs(list) do
    if not echo.text then
      echo.text, count = BN.SpellText(echo.ids[echo.best]), count + 1

      if count >= 8 then
        return
      end
    end
  end
end

-- the quality of one, by the number of its spell
function Echoes.Quality(id)
  local one = Source()[id]

  return type(one) == "table" and one.quality or 0
end

-- An Echo with a tome only comes when this character has learned it and hasn't switched its tome off. Returns whether it can come, and whether
-- that's sure: without an answer from the server it counts as learned.
function Echoes.Unlocked(echo)
  if not echo.tome then
    return true, true
  end

  for _, id in pairs(echo.ids) do
    if BN.Call(BN.Part("PerkService", "IsTomeEchoDisabled"), id) then
      return false, true
    end
  end

  local found = BN.Call(BN.Part("PerkService", "GetDiscoveredEchoes"))

  if type(found) ~= "table" or not next(found) then
    return true, false
  end

  for _, id in pairs(echo.ids) do
    if found[id] then
      return true, true
    end
  end

  return false, true
end

function Echoes.Color(name, quality)
  return "|cff" .. (COLOR[quality or 0] or COLOR[0]) .. name .. "|r"
end

-- the same color as three numbers
function Echoes.Tint(quality)
  local red, green, blue = match(COLOR[quality or 0] or COLOR[0], "(%x%x)(%x%x)(%x%x)")

  return tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255
end

-- What you have: group -> { count = stacks, best = quality, ids = { number -> stacks }, locked, kept = { number -> stacks that are locked for your next life } }
-- more: a list of cards that count, too
function Echoes.Mine(more)
  local mine, all = {}, 0
  local service = BN.Part("PerkService")

  if type(service) ~= "table" then
    return mine, 0
  end

  local function Add(id, count, quality, locked)
    local group = Echoes.Group(id)

    if group then
      local one = mine[group] or { count = 0, best = 0, ids = {}, byQuality = {} }

      mine[group] = one
      one.count, one.best = one.count + count, max(one.best, quality or 0)
      one.ids[id] = (one.ids[id] or 0) + count
      one.byQuality[quality or 0] = (one.byQuality[quality or 0] or 0) + count
      one.locked = one.locked or locked
      all = all + count
    end
  end

  local granted = BN.Call(service.GetGrantedPerks)

  for _, list in pairs(type(granted) == "table" and granted or {}) do
    for _, one in ipairs(list) do
      Add(one.spellId, one.stack or 1, one.quality)
    end
  end

  local locked = BN.Call(service.GetLockedPerks)

  for _, one in ipairs(type(locked) == "table" and locked or {}) do
    local group = Echoes.Group(one.spellId)

    Add(one.spellId, one.stack or 1, one.quality, true)

    if group then
      mine[group].kept = mine[group].kept or {}
      mine[group].kept[one.spellId] = (mine[group].kept[one.spellId] or 0) + (one.stack or 1)
    end
  end

  for _, card in ipairs(more or {}) do
    Add(card.spellId, 1, card.quality)
  end

  return mine, all
end

-- How many stacks of one you have that aren't locked for your next life: only those can be forgotten or upgraded. have: an entry of Echoes.Mine(), or nil.
function Echoes.Free(have, id)
  return have and (have.ids[id] or 0) - (have.kept and have.kept[id] or 0) or 0
end

-- how many stacks of a wish you have, only those that are good enough
local function Have(mine, wish)
  local one = mine[wish.g]
  local count = 0

  for quality, stacks in pairs(one and one.byQuality or {}) do
    if quality >= (wish.q or 0) then
      count = count + stacks
    end
  end

  return count
end

-- how many a wish asks for. 0 means as many as you can get.
local function Asked(wish, class)
  local echo = Echoes.Echo(wish.g, class)
  local most = echo and echo.stacks or 1

  return (wish.n or 0) > 0 and min(wish.n, most) or most
end

Echoes.Have, Echoes.Asked = Have, Asked

-- All Echoes of a build together, and how many one can have: 79 from the levels, and one for each place that keeps an Echo for the next life. For your own class those are the places that you've opened,
-- else all six. An Echo never counts more often than it can come, and "as many as you can get" counts as one.
-- { sum, most, places, mine = they're your own places, open = how many are "as many as you can get", more = so many of those could still come, lost = asked for more often than they can come,
-- over = too many, left = still room }
function Echoes.Tally(build)
  local _, places = BN.Locks.State()
  local mine = build.class == BN.class and places > 0
  local result = { sum = 0, open = 0, more = 0, lost = 0, mine = mine, places = mine and places or Echoes.PLACES }

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo then
      local number = wish.n or 0
      local asked = number > 0 and Asked(wish, build.class) or 1

      result.sum = result.sum + asked
      result.lost = result.lost + max(0, number - asked)

      if number == 0 then
        result.open, result.more = result.open + 1, result.more + echo.stacks - 1
      end
    end
  end

  result.most = Echoes.RUN + result.places
  result.over, result.left = max(0, result.sum - result.most), max(0, result.most - result.sum)

  return result
end

-- that in a few words
function Echoes.TallyWords(tally)
  return tally.over > 0 and BN.Speak("%d too many", tally.over) or tally.left > 0 and BN.Speak("room for %d more", tally.left) or BN.Tongue("exactly full")
end

-- How far a build is: { have, want, missing = { wish, ... }, others = { { group, count, best, ids } , ... } }
function Echoes.Progress(build)
  local mine = Echoes.Mine()
  local result = { have = 0, want = 0, missing = {}, others = {} }
  local wished = {}

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo then
      -- "as many as you can" counts as one for the bar
      local asked = (wish.n or 0) > 0 and Asked(wish, build.class) or 1
      local have = Have(mine, wish)

      wished[wish.g] = true
      result.want = result.want + asked
      result.have = result.have + min(asked, have)

      if have < asked then
        result.missing[#result.missing + 1] = wish
      end
    end
  end

  for group, one in pairs(mine) do
    if not wished[group] and not one.locked then
      local echo = Echoes.Echo(group)

      result.others[#result.others + 1] = { group = group, count = one.count, best = one.best, ids = one.ids, name = echo and echo.name or "?", echo =
        echo }
    end
  end

  table.sort(result.others, function(a, b)
    if a.best ~= b.best then
      return a.best < b.best
    end

    return a.name < b.name
  end)

  return result
end

-- Choosing

BN.ROLES = { { "melee", "Melee", "Melee DPS" }, { "ranged", "Ranged", "Ranged DPS" }, { "caster", "Caster", "Caster DPS" }, { "healer", "Healer",
  "Healer" }, { "tank", "Tank", "Tank" } }

local FAMILY = {}

for _, role in ipairs(BN.ROLES) do
  FAMILY[role[1]] = role[3]
end

local function InFamily(echo, role)
  for _, family in ipairs(echo and echo.families or {}) do
    if family == FAMILY[role or ""] then
      return true
    end
  end

  return false
end

Echoes.InFamily = InFamily

-- "1st", "12th", "22nd"
local function Place(index)
  local last = floor(index / 10) % 10 ~= 1 and index % 10 or 0

  return index .. (last == 1 and "st" or last == 2 and "nd" or last == 3 and "rd" or "th")
end

Echoes.Place = Place

-- What an Echo is worth that isn't on the list: its points, and why
local function Extra(echo, id, quality, build)
  local points, why = quality * 14, "not on your list, but " .. lower(QUALITY[quality] or "?")

  if InFamily(echo, build.role) then
    points, why = points + 12, "not on your list, but good for your role"
  end

  local text = #build.stats > 0 and BN.SpellText(id) or ""

  for place = 1, min(5, #build.stats) do
    if text ~= "" and BN.Stat(build.stats[place]) and BN.TalksOf(text, build.stats[place]) then
      points, why = points + 16 - place * 2, "not on your list, but it gives " .. BN.Stat(build.stats[place]).name
      break
    end
  end

  return points, why
end

-- the points of one that you have and that isn't on the list, by the number of its spell
function Echoes.Worth(id, build)
  local group = Echoes.Group(id)

  for _, never in ipairs(build.never) do
    if never == group then
      return -1000
    end
  end

  return (Extra(group and Echoes.Echo(group), id, Echoes.Quality(id), build))
end

local ROPE = 1000000                     -- points for what you've lassoed: more than for anything else

-- Judges one card. Returns its points, why, whether the build wants it, whether it's on the never list, whether you can't have more of it, and whether it's on the rope.
local function Judge(card, build, mine)
  local group = Echoes.Group(card.spellId)
  local echo = group and Echoes.Echo(group)
  local quality = card.quality or 0

  -- that comes before everything else, see Lasso.lua
  if echo and BN.Lasso.Wants(group, quality, mine) and (mine[group] and mine[group].ids[card.spellId] or 0) < echo.stacks then
    return ROPE + quality, "you've lassoed it", true, nil, nil, true
  end

  for _, never in ipairs(build.never) do
    if never == group then
      return -1000 + (Extra(echo, card.spellId, quality, build)), "on your never list", false, true
    end
  end

  if echo and mine[group] and mine[group].count >= echo.stacks then
    return quality, "you can't have more of it", false, nil, true
  end

  for index, wish in ipairs(build.echoes) do
    if wish.g == group then
      local short, least = BN.Lasso.Short(group, mine)

      -- a poorer one than what you've lassoed doesn't take the place that the better one needs
      if quality < least and short > 0 and echo and min(Asked(wish, build.class) - Have(mine, wish), echo.stacks - (mine[group] and mine[group].count or 0)) <= short then
        return 3 + quality, "your lasso waits for a better one", false
      end

      if quality < (wish.q or 0) then
        -- while it swaps with orbs, a poor one that leaves no room for the right one would only have to go again
        local full = BN.Swap.On() and (mine[group] and mine[group].count or 0) + 1 >= (echo and echo.stacks or 1)

        return (full and 3 or 40) + quality * (full and 1 or 10), format("only %s", lower(QUALITY[quality] or "?")), false
      elseif Have(mine, wish) < Asked(wish, build.class) then
        return 10000 - index * 20 + quality * 8, format("%s on your list", Place(index)), true
      end

      return 30 + quality * 10, "you have enough of it", false
    end
  end

  local points, why = Extra(echo, card.spellId, quality, build)

  -- one that you have already gets better with another stack
  if mine[group or 0] then
    points = points + 3
  end

  return points, why, false
end

-- What you have done against a card: whatever the server says no to twice isn't tried again as long as they lie there, see below
local No

-- While orbs draw for a better one of your Echoes (hunt, see Swap.Hunt): the best card on the table that will do. That's the same Echo in a better quality, or with any also another one of the build
-- that's better than what has gone away for it, or that you don't have at all.
local function Prey(judged, mine, hunt, any)
  local best, most

  for _, one in ipairs(judged) do
    local group, quality = Echoes.Group(one.card.spellId), one.card.quality or Echoes.Quality(one.card.spellId)
    local points

    if No("take", one.card) then
      points = nil
    elseif hunt.rope then
      points = (one.rope or any and one.wanted) and one.points or nil
    elseif group == hunt.group then
      points = quality > hunt.quality and 1000000 + quality or nil
    elseif any and one.wanted and (quality > hunt.quality or not mine[group]) then
      points = one.points
    end

    if points and (not most or points > most) then
      best, most = one, points
    end
  end

  return best
end

-- And another Echo of the build in a better quality than the poorest stack of it that you have, although there are enough of them. Taking that costs nothing: the poor stack goes for the orb that another roll would
-- have cost, and the drawing goes on. Returns the card and that stack. (A player's report: with 28 white stacks of one Echo a blue one of it was rolled away while it drew for another.)
-- It's the same with what's on the rope: then one goes that you can do without.
local function Trade(judged, mine, hunt, build)
  local best, goes, most

  for _, one in ipairs(hunt.rope and {} or judged) do
    local spare = one.rope and not No("take", one.card) and BN.Lasso.Goes(1)[1]

    -- nothing that's protected goes by itself, see Guard.lua
    if spare and spare.id ~= hunt.id and not BN.Guard.Why(spare.group, spare.quality) then
      return one, { id = spare.id, group = spare.group, name = spare.name, quality = spare.quality, got = Echoes.Color(GetSpellInfo(one.card.spellId) or "?", one.card.quality or 0) }
    end
  end

  for _, one in ipairs(judged) do
    local id = one.card.spellId
    local group = Echoes.Group(id)
    local place = group and group ~= hunt.group and BN.HasEcho(build, group)
    local echo, have, quality = place and Echoes.Echo(group), mine[group or 0], one.card.quality or Echoes.Quality(id)

    if place and echo and have and not one.never and not No("take", one.card) and (have.ids[id] or 0) < echo.stacks then
      for old in pairs(have.ids) do
        local low = Echoes.Quality(old)
        -- the biggest step up, and then the order of the build
        local worth = (quality - low) * 1000 - place

        if low < quality and Echoes.Free(have, old) > 0 and not BN.Guard.Why(group, low) and (not most or worth > most) then
          best, most, goes = one, worth, { id = old, group = group, name = echo.name, quality = low, got = Echoes.Color(echo.name, quality) }
        end
      end
    end
  end

  return best, goes
end

-- the best card on the table that your build wants, or nil. While orbs draw for a better one it's that one.
function Echoes.Lucky(cards, build)
  local mine, best, most = Echoes.Mine(), nil, nil
  local hunt = BN.Swap.Hunted()

  if hunt then
    local judged = {}

    for index, card in ipairs(cards) do
      local points, _, wanted, never, _, rope = Judge(card, build, mine)

      judged[index] = { card = card, points = points, wanted = wanted, never = never, rope = rope }
    end

    best = Prey(judged, mine, hunt, hunt.any) or (Trade(judged, mine, hunt, build))

    return best and best.card
  end

  for _, card in ipairs(cards) do
    local points, _, wanted = Judge(card, build, mine)

    if wanted and (not most or points > most) then
      best, most = card, points
    end
  end

  return best
end

local function Left(run, used, all)
  return max(0, (tonumber(run[all]) or 0) - (tonumber(run[used]) or 0))
end

-- A reroll or a banish that this addon has sent counts at once. The server's own numbers come some time later, and waiting for them would make every roll slow.
local COUNTS = 5                        -- so many seconds without them, and only the server's word counts again
local ahead = {}                        -- "reroll" or "banish" -> { base = what the server said before, left = what's left now, at }

local function Rest(act, left)
  local own = ahead[act]

  -- more than before: there are new ones, or it's a new life
  if own and left <= own.base and GetTime() - own.at < COUNTS then
    return min(left, own.left)
  end

  ahead[act] = nil

  return left
end

-- how many rerolls, banishes and freezes are left in this run
function Echoes.Tools()
  local run = BN.Run()

  return Rest("reroll", Left(run, "usedRerolls", "totalRerolls")), Rest("banish", max(0, tonumber(run.remainingBanishes) or 0)), Left(run, "usedFreezes", "totalFreezes")
end

local function Spent(act)
  local rerolls, banishes = Echoes.Tools()
  local left, own = act == "reroll" and rerolls or banishes, ahead[act]

  ahead[act] = { base = own and own.base or left, left = max(0, left - 1), at = GetTime() }
end

-- The next cards come some time before the server's list of what you have does. So the last picks count at once, too. Otherwise one would be taken once too often.
local LATE = 3                          -- so many seconds a pick counts without the server's word for it
local fresh = {}                        -- { spellId, quality, at } those that aren't in the list yet, the oldest first
local held = {}                         -- number of each of them -> how many stacks of it the list has
local seen                              -- the list, as it was looked at last

local function Stacks(list, id)
  local count = 0

  for _, some in pairs(type(list) == "table" and list or {}) do
    for _, one in ipairs(some) do
      count = count + (one.spellId == id and (one.stack or 1) or 0)
    end
  end

  return count
end

local function First(id)
  for index, one in ipairs(fresh) do
    if one.spellId == id then
      return index
    end
  end
end

-- those that have come are in the list now
local function Catch()
  local list = BN.Call(BN.Part("PerkService", "GetGrantedPerks"))

  while fresh[1] and GetTime() - fresh[1].at >= LATE do
    table.remove(fresh, 1)
  end

  if list ~= seen then
    seen = list

    for id, count in pairs(held) do
      local now = Stacks(list, id)

      for _ = 1, now - count do
        local index = First(id)

        if index then
          table.remove(fresh, index)
        end
      end

      held[id] = First(id) and now or nil
    end
  end
end

-- a pick is on its way
local function Newest(id)
  Catch()
  held[id] = First(id) and held[id] or Stacks(seen, id)
  fresh[#fresh + 1] = { spellId = id, quality = Echoes.Quality(id), at = GetTime() }
end

-- what you have right now, with the last picks
local function Now()
  Catch()

  return Echoes.Mine(fresh)
end

-- is it the choice after an Orb of Lost Memories? Rolling again there costs orbs.
local function OrbOffer()
  return BN.Call(BN.Part("OrbService", "IsOfferPending")) and true or false
end

-- a card that stays on the table by itself can't be frozen or banished
local function Kept(card)
  return card.isFrozen or card.justFrozen or card.isCarried or card.isGuaranteed or false
end

-- Are choices made for you? While it swaps Echoes with orbs they are, without the tick, too.
local function Auto()
  return BN.MyOwn.Takes() or BN.Swap.On()
end

local CLASS = { WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest", DEATHKNIGHT = "Death Knight", SHAMAN = "Shaman", MAGE = "Mage",
  WARLOCK = "Warlock", DRUID = "Druid" }

-- the tree of a class that a tank or a healer plays, for a build whose talents and Echoes don't say it
local KEEPS = { tank = { WARRIOR = 3, PALADIN = 2, DEATHKNIGHT = 1, DRUID = 2 }, healer = { PALADIN = 1, PRIEST = 2, SHAMAN = 3, DRUID = 3 } }

-- The specialization that a build plays, as Ebonhold calls it ("Warrior - Fury"), and its short name. That's the tree with the most talents, or the one that most of its Echoes
-- belong to when it has none, or else the one for a tank or a healer. nil when that isn't clear.
function Echoes.Spec(build)
  local class, points = build.class or BN.class, {}
  local start = (CLASS[class] or "?") .. " - "

  local function Family(tab)
    local name = match(BN.TALENT_TREES and BN.TALENT_TREES[class] and BN.TALENT_TREES[class][tab] or "", "^([^/]+)/")

    return name and start .. gsub(name, "_", " ") or nil
  end

  for tab, sum in ipairs({ match(build.talents and BN.Talents.Short(build.talents) or "", "^(%d+)/(%d+)/(%d+)$") }) do
    if Family(tab) then
      points[Family(tab)] = tonumber(sum)
    end
  end

  local function Most()
    local best, second

    for family, sum in pairs(points) do
      if sum > 0 and (not best or sum > points[best]) then
        best, second = family, best
      elseif sum > 0 and (not second or sum > points[second]) then
        second = family
      end
    end

    return best and (not second or points[best] > points[second]) and best or nil
  end

  local family = Most()

  if not family then
    points = {}

    for place, wish in ipairs(build.echoes) do
      for _, one in ipairs((Echoes.Echo(wish.g, class) or {}).families or {}) do
        if one:sub(1, #start) == start then
          points[one] = (points[one] or 0) + max(1, 20 - place)
        end
      end
    end

    family = Most() or Family(KEEPS[build.role] and KEEPS[build.role][class] or 0)
  end

  return family, family and family:sub(#start + 1)
end

-- What the server hasn't done for the cards that are on the table: a step as a text -> how often. Whatever it says no to twice isn't tried again as long as they lie there.
local noes = {}
local ENOUGH = 2

local function Key(act, card)
  return act .. (card and card.spellId or "")
end

No = function(act, card)
  return (noes[Key(act, card)] or 0) >= ENOUGH
end

-- is there anything on the list that can still come?
local function MoreToCome(build, mine)
  local level = UnitLevel("player")

  if BN.Lasso.Open(mine)[1] then
    return true
  end

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo and echo.level <= level and Have(mine, wish) < Asked(wish, build.class) and Echoes.Unlocked(echo) and not BN.Swap.Roped(mine, wish, echo) then
      return true
    end
  end

  return false
end

-- The card that's worth a banish: it's gone for this life then, and another one takes its place on the table. First what you never want, and as long as your build misses something also what it
-- doesn't want. An Echo with more qualities comes more often, so it's the bigger nuisance. The earlier they go the better, only one banish is kept for the never list.
local function Nuisance(judged, build, banishes)
  local worst, points

  for _, one in ipairs(judged) do
    local group = Echoes.Group(one.card.spellId)
    local echo = group and Echoes.Echo(group)

    -- one that you can't have more of doesn't come again anyway
    if echo and not one.wanted and not one.full and not one.listed and not Kept(one.card) and not BN.Guard.Kept(group) and not No("banish", one.card) then
      local count = 0

      for _ in pairs(echo.ids) do
        count = count + 1
      end

      count = count + (one.never and 100 or 0)

      if (one.never or banishes > (build.never[1] and 1 or 0)) and (not points or count > points) then
        worst, points = one, count
      end
    end
  end

  return worst
end

-- Ebonhold deals the specialization at level 10, one card for each of them, and every ten levels after that three Echoes of the one that was taken. As long as none was taken the cards for all of them
-- come again. The one that the build plays gets taken, or the one that fits it best when the build doesn't say.
local function Specialize(cards, build, mine)
  local family, name = Echoes.Spec(build)
  local best, most

  if BN.opt.special then
    return { act = "ask", why = "it decides your specialization", yours = true }
  end

  for index, card in ipairs(cards) do
    if not No("take", card) then
      local group = Echoes.Group(card.spellId)
      local echo = group and Echoes.Echo(group)
      local points = Judge(card, build, mine)

      for _, one in ipairs(family and echo and echo.families or {}) do
        if one == family then
          return { act = "take", index = index, card = card, why = format("your build plays %s, so that's your specialization", name), wanted = true, slow = true }
        end
      end

      if not best or points > most then
        best, most = index, points
      end
    end
  end

  return best and { act = "take", index = best, card = cards[best], why = "it fits your build best, so that's your specialization", wanted = true, slow = true } or
    { act = "ask", why = "it decides your specialization", yours = true }
end

-- What to do with a choice: { act = "take", "reroll", "banish", "freeze", "orb", "draw" or "ask", index, card, why, yours, wanted, slow }. yours: it's never done for you,
-- the pointer only says it. With "ask" there's nothing to advise either. wanted: the card is on the list. slow: there's more time for a No. only: all but what's on the rope is yours. With "best" nobody
-- follows a build, and it's the card with the best quality, see Guide.
function Echoes.Decide(cards, build, only)
  local mine = Now()
  local best, second, memory
  local spec = BN.Part("Perks", "currentSpecDraw")
  local souvenir = false

  for _, card in ipairs(cards) do
    souvenir = souvenir or card.isGuaranteed and true or false
  end

  -- With a souvenir on top of them the cards for the specialization don't lie on the table yet. So that one is decided first, like any other.
  if type(spec) == "table" and spec.chosen == 0 and (BN.opt.special or not souvenir) then
    return only and { act = "ask", why = "it decides your specialization", yours = true } or Specialize(cards, build, mine)
  end

  local judged = {}

  for index, card in ipairs(cards) do
    local points, why, wanted, never, full, rope = Judge(card, build, mine)

    if No("take", card) then
      points, wanted, rope = min(points, ROPE / 2) - ROPE, false, nil
    end

    local one = { index = index, card = card, points = points, why = why, wanted = wanted, never = never, full = full, rope = rope, listed = BN.HasEcho(build, Echoes.Group(card.spellId)) ~= nil or BN.Lasso.At(Echoes.Group(card.spellId)) ~= nil }

    judged[index] = one

    if card.isGuaranteed then
      memory = one
    end

    if not best or points > best.points then
      best, second = one, best
    elseif not second or points > second.points then
      second = one
    end
  end

  if not best then
    return { act = "ask", why = "there's nothing to choose from", yours = true }
  end

  if only == "best" and not best.rope and not memory and not OrbOffer() then
    return { act = "take", index = best.index, card = best.card, why = "the best quality of the three", all = judged }
  elseif only then
    return best.rope and { act = "take", index = best.index, card = best.card, why = best.why, wanted = true, all = judged } or { act = "ask", why = "none of them is on your rope", yours = true, all = judged }
  end

  local missing = MoreToCome(build, mine)

  -- An Echo out of your memory lies on the table alone, or with one that you've frozen. Whoever wants three others loses it for this climb.
  if memory and BN.Rival("memory") then
    return { act = "ask", card = memory.card, why = "from your memory. Another addon decides about those, its switch for souvenirs is on", yours = true, all = judged }
  elseif memory and not best.wanted then
    if BN.opt.special then
      return { act = "ask", card = memory.card, why = memory.never and "from your memory, and on your never list" or "from your memory, not on your list", yours = true, all = judged }
    elseif (missing or memory.never) and not No("draw") then
      return { act = "draw", index = memory.index, card = memory.card, why = memory.never and "from your memory, and on your never list" or "from your memory, not on your list", all = judged }
    end

    return { act = "take", index = memory.index, card = memory.card, why = "from your memory, and your list is complete", all = judged }
  end

  local orb = OrbOffer()
  local rerolls, banishes, freezes = Echoes.Tools()
  local hunt = BN.Swap.Hunted()

  -- Orbs draw for a better one of your Echoes. As long as they last nothing else is taken, unless it makes another one of the build better for the same orb.
  if hunt then
    local prey = Prey(judged, mine, hunt, hunt.any)
    local trade, goes = Trade(judged, mine, hunt, build)

    if not prey and BN.Swap.Again() and trade then
      return { act = "take", index = trade.index, card = trade.card, why = trade.rope and trade.why or "better than one that you have, and that one goes for it", wanted = true, goes = goes, all = judged }
    elseif not prey and BN.Swap.Again() and not No("orb") then
      if BN.Call(BN.Part("OrbService", "CanRerollOffer")) then
        return { act = "orb", why = BN.Speak(hunt.rope and "%s hasn't come yet, %d of %d orbs" or "no better %s yet, %d of %d orbs", hunt.name, hunt.used, hunt.most), all = judged }
      elseif BN.Swap.Unsure() then
        -- Ebonhold's count of what orbs have paid for can be behind for a moment, so it asks once more instead of taking just anything
        return { act = "wait", why = "One moment", all = judged }
      end
    end

    -- That was the last one. Then it's something better for the build, or the same one once more, or else what any other choice would take.
    prey = prey or Prey(judged, mine, hunt, true)

    if prey then
      return { act = "take", index = prey.index, card = prey.card, why = not prey.rope and Echoes.Group(prey.card.spellId) == hunt.group and "that's a better one" or prey.why, wanted = true, all = judged }
    end

    for _, one in ipairs(judged) do
      if Echoes.Group(one.card.spellId) == hunt.group and not No("take", one.card) then
        return { act = "take", index = one.index, card = one.card, why = hunt.rope and "nothing was caught, but you get it back" or "no better one came, but you get it back", wanted = true, all = judged }
      end
    end

    if trade then
      return { act = "take", index = trade.index, card = trade.card, why = trade.rope and trade.why or "better than one that you have", wanted = true, all = judged }
    end
  end

  if best.wanted then
    if second and second.wanted and freezes > 0 and not Kept(second.card) and not orb and not No("freeze", second.card) then
      return { act = "freeze", index = second.index, card = second.card, why = format("%s, so that it comes again", second.why), all = judged }
    end

    return { act = "take", index = best.index, card = best.card, why = best.why, wanted = true, all = judged }
  end

  -- A new card for nothing, before a reroll brings three. On a choice that an orb has paid for the server takes no banish, no freeze and no reroll, only another orb. So asking there only cost
  -- time: some seconds each, until it was sure that no answer comes.
  local nuisance = missing and BN.opt.banish and banishes > 0 and not orb and Nuisance(judged, build, banishes)

  if nuisance then
    return { act = "banish", index = nuisance.index, card = nuisance.card, why = nuisance.never and nuisance.why or "your build doesn't want it, and it won't come again", all = judged }
  elseif orb then
    -- While it swaps for you it may roll on. Without that it's one orb for one Echo, and rolling again is up to you.
    local roll = missing and not No("orb") and BN.Call(BN.Part("OrbService", "CanRerollOffer"))

    if roll and BN.Swap.Again(best) then
      return { act = "orb", why = format("nothing for your build, %s left", BN.Plural(BN.Swap.Left(), "orb")), all = judged }
    end

    local price = tonumber((BN.Call(BN.Part("OrbService", "GetEffectiveRerollSpend")))) or 1

    if roll and not Auto() and price <= BN.Swap.Left() then
      return { act = "orb", why = "none is on your list, costs " .. BN.Plural(price, "orb"), yours = true, all = judged }
    end
  elseif missing then
    if rerolls > (UnitLevel("player") >= LAST and 0 or BN.opt.keep) and not No("reroll") then
      return { act = "reroll", why = format("none is on your list, %s left", BN.Plural(rerolls, "reroll")), all = judged }
    end
  end

  if best.never and BN.opt.special then
    return { act = "ask", why = "all of them are on your never list", yours = true, all = judged }
  elseif best.never then
    return { act = "take", index = best.index, card = best.card, why = "all three are on your never list, so the least bad one", all = judged }
  end

  return { act = "take", index = best.index, card = best.card, why = best.why, all = judged }
end

-- Doing it

-- After a pick Ebonhold waits for the server's answer, and until that comes nobody can pick anything. In a loading screen or while the server is slow an answer can get lost, and then it would wait
-- for good. So after a while the wait is ended here, and the server says again what's on the table. It never gives up: a choice only goes back to you when you want that.
local LOCKS = { "pendingSelectSpellId", "pendingReroll", "pendingBanishIndex", "pendingFreezeIndex" }
local LOST = 6                          -- seconds, and an answer is taken for lost
local PAUSES = { 4, 5, 8, 12, 20, 30 }  -- seconds from one try to the next, the longer nothing comes of it
local SILENT = 4                        -- so many tries without an answer, and the pointer says so
local THINK = 10                        -- seconds for a No when it decides more than one Echo, for those who want to have any
local EAGER = 0.04                      -- so often it looks while there's something to do
local GAP = 0.1                         -- and so many seconds are between two steps at least
local SETTLE = 1                        -- the cards after an orb come within so many seconds, once the last ones are gone

local locks = {}                        -- since when Ebonhold waits for which answer
local drawn                             -- since when it waits for the three others that you've asked for in its own window: there it doesn't lock anything, but its cards take no clicks
local face                              -- the cards on the table as a text: the server can send the same ones again
local handled                           -- and as Ebonhold's list
local picked = false                    -- one of them has been picked, by whomever. So when the same ones come once more, that's the next choice.
local came = 0                          -- when they came
local stepped = 0                       -- when the last step was made
local missed                            -- the step whose answer got lost, until the server says again what's on the table
local refused                           -- the ones that you want to choose from yourself
local told                              -- the ones that the chat has said something about
local free                              -- the ones whose window stays, whatever happens
local away                              -- the ones whose window is put away
local handed                            -- when orbs were stopped in the middle, so that what they bring next is yours, too
local again = 0                         -- when to look again at the same ones
local did                               -- the step whose answer isn't there yet: a plan, and key = the same as a text
local tried                             -- the key of the last step that nothing came of
local fails = 0                         -- how often in a row that was so

local function Face(cards)
  local list = {}

  for index, card in ipairs(cards) do
    list[index] = format("%s:%s:%s", tostring(card.spellId), tostring(card.quality), card.isGuaranteed and 1 or 0)
  end

  return table.concat(list, ",")
end

function Echoes.Choice()
  local cards = BN.Call(BN.Part("PerkService", "GetCurrentChoice"))

  return type(cards) == "table" and cards[1] and cards or nil
end

-- the server says again what's on the table and what you have
local function Ask()
  BN.Call(BN.Part("PerkService", "RequestChoice"))
  BN.Call(BN.Part("PerkService", "RequestGrantedPerks"))
end

-- does Ebonhold wait for an answer? The one that has been missing for too long is given up.
local function Waits()
  local perks = BN.Part("Perks")
  local waits, lost = false, false

  for _, lock in ipairs(type(perks) == "table" and LOCKS or {}) do
    if not perks[lock] then
      locks[lock] = nil
    elseif not locks[lock] then
      locks[lock], waits = GetTime(), true
    elseif GetTime() - locks[lock] < LOST or BN.Traveling() then
      waits = true
    else
      perks[lock], locks[lock], lost = nil, nil, true
    end
  end

  if drawn and GetTime() - drawn >= LOST and not BN.Traveling() then
    drawn, lost = nil, true
  end

  if lost then
    if did then
      -- a server that's away hasn't said no, so it takes many of these until something else is tried
      noes[did.key], fails, tried, missed, did = (noes[did.key] or 0) + 0.2, fails + 1, did.key, did.key, nil
    end

    picked = false
    again = max(again, GetTime() + 1)
    -- the cards take clicks again, even when the server stays silent
    BN.Call(BN.Part("PerkUI", "ResetSelection"))
    Ask()
  end

  return waits or lost
end

-- cards, taken: what lay on the table, and what was taken of it. The others are remembered, too.
local function Remember(text, cards, taken)
  local list, over = BN.Under(BN.me, "picks"), nil

  for _, card in ipairs(cards or {}) do
    if card ~= taken then
      over = over or {}
      over[#over + 1] = card.spellId
    end
  end

  table.insert(list, 1, { text = text, at = time(), level = UnitLevel("player"), over = over })

  while #list > LOG do
    table.remove(list)
  end
end

local function CardName(card)
  local name = GetSpellInfo(card.spellId) or "Echo"

  return Echoes.Color(name, card.quality)
end

-- with a link, for the chat
local function CardLink(card)
  return Echoes.Color(format("|Hecho:%d|h[%s]|h", card.spellId, GetSpellInfo(card.spellId) or "Echo"), card.quality)
end

-- What was taken without a bar before it: the chat says what it was, why, and what else there was
local function Report(plan, cards)
  local others = {}

  for _, card in ipairs(cards) do
    others[#others + 1] = card ~= plan.card and CardLink(card) or nil
  end

  if others[1] then
    BN.Say("Took %s: %s. Also offered: %s.", CardLink(plan.card), plan.why, table.concat(others, ", "))
  else
    BN.Say("Took %s: %s.", CardLink(plan.card), plan.why)
  end
end

-- the same thing in two plans?
local function Same(a, b)
  return a.act == b.act and a.index == b.index and (a.card and a.card.spellId) == (b.card and b.card.spellId)
end

-- Whose list decides: the build that you follow. Without one, or when you pick yourself, it's only what's on the rope, see Lasso.lua. Then the second one is true, and all the other choices stay yours.
-- Whoever follows no build can have the best quality taken, with the tick for it. Then it's "best".
local function Guide()
  local build = BN.Build()

  if build and Auto() then
    return build, false
  elseif not build and BN.opt.rarest and BN.opt.echoes and not BN.Swap.On() then
    return BN.Lasso.Blank(), "best"
  elseif BN.Swap.On() or BN.Lasso.Takes() then
    return build or BN.Lasso.Blank(), not BN.Swap.On()
  end

  return build, false
end

-- quick: there was no bar before it. only: see Guide.
local function Do(plan, quick, only)
  local service, cards = BN.Part("PerkService") or {}, Echoes.Choice()
  local build = Guide()
  local fresh = build and cards and Echoes.Decide(cards, build, only)

  -- What you have may have come in after the choice. When that changes something it says so first.
  if not fresh or not Same(fresh, plan) then
    again = 0
    return
  end

  plan, did, stepped = fresh, fresh, GetTime()
  did.key = Key(plan.act, plan.card)
  again = GetTime() + PAUSES[min(fails + 1, #PAUSES)]

  if plan.act == "take" then
    Newest(plan.card.spellId)

    -- so that the web knows who it was
    BN.Lives.mine = true
    BN.Call(service.SelectPerk, plan.card.spellId)
    BN.Lives.mine = nil

    if did.key ~= tried then
      BN.Swap.Took(plan.card, plan.wanted, plan.goes)
      Remember(format("%s, %s", CardName(plan.card), plan.why), cards, plan.card)

      if quick and not BN.Swap.On() then
        Report(plan, cards)
      end
    end
  elseif plan.act == "reroll" then
    Spent("reroll")
    BN.Call(service.RequestReroll)
    Remember(format("Rolled again: %s", plan.why))
  elseif plan.act == "banish" then
    Spent("banish")
    BN.Call(service.BanishPerk, plan.index - 1)
    Remember(format("Banished %s", CardName(plan.card)))
  elseif plan.act == "freeze" then
    -- Ebonhold's own window counts it before the server has answered, and takes it back when the server says no
    local run = BN.Run()

    if BN.Call(service.FreezePerk, plan.index - 1) then
      run.usedFreezes = (tonumber(run.usedFreezes) or 0) + 1
    end

    Remember(format("Froze %s", CardName(plan.card)))
  elseif plan.act == "orb" then
    BN.Swap.Roll()

    -- a long draw isn't worth a line for every orb
    if not BN.Swap.Hunted() then
      Remember("Rolled again with an orb")
    end
  elseif plan.act == "draw" then
    BN.Call(BN.Part("sendToServer"), BN.Part("CS", "REQUEST_PERK_MEMORY_DRAW"), "")
    Remember(format("Three others instead of %s", CardName(plan.card)))
  end

  BN.Changed()
end

-- Has the last step worked, although the same cards are still there? That's so with a card that has been frozen.
local function Worked(cards)
  local card = did.act == "freeze" and cards[did.index]

  return card and (card.justFrozen or card.isFrozen) or false
end

-- the words of the bar, of the pointer when nothing is done for you, and of its button
local WORDS = { take = "Taking %s", reroll = "Rolling again", banish = "Banishing %s", freeze = "Freezing %s", orb = "Rolling again", draw = "Three others instead of %s" }
local SAYS = { take = "Pick %s", reroll = "Roll again", banish = "Banish %s", freeze = "Freeze %s", orb = "Roll again", draw = "Give up %s" }
local CLICK = { take = "Take it", reroll = "Roll again", banish = "Banish it", freeze = "Freeze it", orb = "Roll again", draw = "Three others" }

local function Words(list, plan)
  return plan.card and format(list[plan.act], CardName(plan.card)) or list[plan.act]
end

-- Ebonhold's own window for it, "Select an Echo" or "Choose Echo Spec". While your build picks for you it only gets in the way, so it's put away. It comes back when a
-- choice is yours after all: after a No, or when you want to be asked.

-- is this choice made for you?
local function Picks(cards)
  local build, only = Guide()

  return cards and build and (Auto() or only) and (picked or Face(cards) ~= refused) and not BN.Rival("echoes") and not Echoes.Decide(cards, build, only).yours or false
end

local function PutAway(cards)
  away = Face(cards)
  BN.Call(BN.Part("PerkUI", "Hide"))
end

local function BringBack()
  local cards = Echoes.Choice()

  if away and cards and Face(cards) == away then
    free = away
    BN.Call(BN.Part("PerkUI", "Show"), cards)
  end

  away = nil
end

local watched = false

local function Watch()
  local window, service = BN.Part("PerkUI"), BN.Part("PerkService")

  if not watched and type(window) == "table" and type(window.Show) == "function" then
    watched = true

    if type(service) == "table" and type(service.SelectPerk) == "function" then
      hooksecurefunc(service, "SelectPerk", function(id)
        picked = true

        -- one that you've picked by hand
        if not did and type(id) == "number" then
          Newest(id)
        end
      end)
    end

    local question = StaticPopupDialogs and StaticPopupDialogs.PROJECTEBONHOLD_MEMORY_DRAW

    if type(question) == "table" and type(question.OnAccept) == "function" then
      hooksecurefunc(question, "OnAccept", function() drawn = GetTime() end)
    end

    hooksecurefunc(window, "Show", function()
      local cards = Echoes.Choice()
      local ok, picks = pcall(Picks, cards)

      if ok and picks and (picked or Face(cards) ~= free) then
        PutAway(cards)
      end
    end)
  end
end

-- are the game's cards on the screen? One can hide them for a while.
local function OnScreen()
  local frame = _G.ProjectEbonholdPerkFrame

  return type(frame) == "table" and frame:IsShown() and not frame.perksHidden and true or false
end

-- you want to choose yourself this time
local function Yours()
  refused = face
  BN.StopSoon("echo")
  BringBack()
end

-- Orbs were stopped while their cards lie on the table, or are still on their way: then this choice is yours, also when all others are made for you. Returns whether there is one.
function Echoes.HandOver()
  local cards = Echoes.Choice()

  if picked or not OrbOffer() or BN.Part("Perks", "pendingSelectSpellId") then
    return false
  end

  handed = GetTime()

  if cards then
    face = Face(cards)
    Yours()
  end

  return true
end

-- What the pointer says while the cards are on the screen and nothing is done for you: which one to pick, with a button for it
function Echoes.Show()
  local cards, build = Echoes.Choice(), BN.Build()
  local rival = (build and BN.MyOwn.Takes() or BN.RivalOpen() and BN.Picker.Mode() ~= "off") and BN.RivalView("echoes", "takes Echoes", function() BN.opt.echoes = false end)

  if rival then
    return rival
  elseif cards and build and away and fails >= SILENT and not BN.HasSoon("echo") then
    return { title = "The server doesn't answer", line = "I keep trying to take your Echo", sign = "Head", button = { "Show the cards", Yours, "Then this choice is yours, and I look after the next one again." } }
  elseif not cards or not build or Face(cards) == refused or not OnScreen() or BN.HasSoon("echo") or next(locks) then
    return BN.Swap.Show()
  elseif BN.MyOwn.On() and not BN.Swap.On() then
    -- you pick everything yourself, so it doesn't say which one
    return not BN.MyOwn.Shown() and { title = "Your choice", line = "Hold the mouse on a card, and I tell you about it.", sign = "Head", button = { "Tell me more", function() BN.MyOwn.Open(true) end,
      "All cards with what I know about them, next to each other." } } or BN.Swap.Show()
  end

  local plan = Echoes.Decide(cards, build)

  if plan.act == "ask" then
    return { title = "Your choice", line = plan.why, sign = "Head" }
  elseif Auto() and not plan.yours or BN.Picker.Shown() then
    return BN.Swap.Show()
  end

  return { title = Words(SAYS, plan), line = plan.why, sign = "Head", button = { CLICK[plan.act], function() Do(plan) end, "Does it for you, this one time." } }
end

local yielded = false                   -- has the chat said that another addon does it?
local shown = false                     -- were the cards on the screen the last time?

-- it goes on when you're alive again, and not in the middle of a trip, where the answer would get lost
local function Can()
  if UnitIsDeadOrGhost("player") then
    return false, "goes on when you're alive again"
  elseif BN.Traveling() then
    return false, "goes on after the trip"
  end

  return true
end

local function Work()
  local cards, build, only = Echoes.Choice(), Guide()
  local on = build and (Auto() or only)
  local now, waits = cards and Face(cards) or nil, Waits()

  Catch()

  if OnScreen() ~= shown then
    shown = not shown
    BN.Changed()
  end

  -- the choice that you were handed has been made
  if handed and not cards and not OrbOffer() and GetTime() - handed > SETTLE then
    handed = nil
  end

  if now ~= face or picked and cards ~= handled then
    -- the next choice: whatever was tried has worked, or somebody else has picked
    BN.StopSoon("echo")
    picked, drawn, came = false, nil, GetTime()
    face, again, did, tried, missed, fails, refused, free = now, 0, nil, nil, nil, 0, nil, nil

    -- the last orb was on its way already when you've stopped, or you roll on yourself now
    if cards and handed then
      refused = OrbOffer() and now or nil
      handed = refused and handed
    end

    for key in pairs(noes) do
      noes[key] = nil
    end

    if cards and build and not only then
      BN.Dice.Fell(cards, build, OrbOffer())
    end

    BN.Changed()
  elseif missed and cards ~= handled then
    -- it's there after all, and the step hasn't been done
    noes[missed], missed = noes[missed] + 0.3, nil
  end

  handled = cards

  if not on then
    BN.StopSoon("echo")
  end

  if away and away ~= now then
    away = nil
  elseif away and (not on or now == refused or BN.Rival("echoes") or fails >= 2 * SILENT and not BN.opt.strip) then
    BringBack()
  end

  if did and cards and not waits and Worked(cards) then
    did, tried, fails, again = nil, nil, 0, 0
  elseif did and cards and not waits and GetTime() >= again then
    -- the server has said no, or nothing at all
    if did.act == "take" then
      -- it hasn't come
      table.remove(fresh)
    end

    noes[did.key], fails, tried, did, picked = (noes[did.key] or 0) + 1, fails + 1, did.key, nil, false
    again = GetTime() + 1
    Ask()
    BN.Changed()
  end

  if not cards or not on or now == refused or waits or did or GetTime() < again or BN.HasSoon("echo") or GetTime() - stepped < GAP then
    return
  elseif BN.Rival("echoes") then
    -- the pointer asks which one stays. When it's hidden the chat has to say it.
    if not yielded and not BN.opt.strip and BN.RivalPicks() then
      yielded = BN.RivalAsk(function() BN.opt.echoes = false end)
    elseif not yielded and not only and not BN.opt.strip then
      yielded = true
      BN.Say("Another addon takes Echoes by itself, too, so I leave them to it. Switch it off there, or mine on the page By the Tomes.")
    end

    return
  end

  local plan = Echoes.Decide(cards, build, only)

  if plan.act == "wait" or plan.act == "orb" and not BN.Swap.May() then
    return
  end

  if plan.yours then
    BringBack()

    -- the pointer says what's best. When it's hidden the chat says that it's your turn.
    if told ~= now and not only and not BN.opt.strip then
      told = now
      BN.Say("This Echo is your choice: %s.", plan.why)
    end

    return
  end

  -- the window was there first, because the build is followed only now
  if not away and now ~= free then
    PutAway(cards)
  end

  local grace = BN.opt.grace

  -- the same step once more doesn't ask again
  if tried == Key(plan.act, plan.card) and Can() then
    return Do(plan, nil, only)
  elseif grace <= 0 and not BN.opt.ask and not UnitIsAFK("player") then
    -- At once, without a bar. When it can't be done right now it's tried again in a moment.
    if Can() then
      Do(plan, true, only)
    end

    return
  end

  -- the game's window is away, so this says what else was offered, and its tooltip what this one does
  local others, icons = {}, {}

  for _, card in ipairs(plan.act == "take" and cards or {}) do
    if card ~= plan.card then
      others[#others + 1] = CardName(card)
      icons[#icons + 1] = format("|T%s:12|t", select(3, GetSpellInfo(card.spellId)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
  end

  BN.Soon({ key = "echo", text = Words(WORDS, plan), why = BN.Tongue(plan.why) .. (icons[1] and ", " .. BN.Tongue("not") .. " " .. table.concat(icons, " ") or ""), spell = plan.card and
    plan.card.spellId, more = others[1] and BN.Tongue("Also offered") .. ": " .. table.concat(others, ", ") .. "." or nil, seconds = BN.Swap.On() and BN.Swap.QUICK or plan.slow and
    max(THINK, grace) or grace, can = Can, run = function() Do(plan, nil, only) end, stop = function()
    Yours()

    if BN.Swap.On() then
      BN.Swap.Stop("I've stopped, and this choice is yours.")
    else
      BN.Say("This choice is yours. I look after the next one again.")
    end
  end })
end

-- For the picker's window: every card on the table with what it's worth, and the plan for all of them. { { index, card, points, why, wanted, never, full, best = this one, act = "take", "banish", ... }, ... }
function Echoes.Verdicts(cards, build)
  local mine, plan, list = Echoes.Mine(), Echoes.Decide(cards, build), {}

  for index, card in ipairs(cards) do
    local points, why, wanted, never, full = Judge(card, build, mine)

    list[index] = { index = index, card = card, points = points, why = why, wanted = wanted, never = never, full = full, best = plan.index == index, act = plan.index == index and plan.act or nil }
  end

  return list, plan
end

-- What you do yourself with a card: "take", "banish" or "freeze", or "reroll" for all of them. Returns false when that isn't possible.
function Echoes.ByHand(act, index)
  local service, cards = BN.Part("PerkService") or {}, Echoes.Choice()
  local card = cards and cards[index or 1]
  local rerolls, banishes, freezes = Echoes.Tools()

  if not card or next(locks) or act == "reroll" and (rerolls < 1 or OrbOffer()) or act == "banish" and (banishes < 1 or Kept(card)) or act == "freeze" and (freezes < 1 or Kept(card)) then
    return false
  end

  BN.StopSoon("echo")

  if act == "take" then
    BN.Call(service.SelectPerk, card.spellId)
    Remember(format("%s, %s", CardName(card), "picked by you"), cards, card)
  elseif act == "reroll" then
    BN.Call(service.RequestReroll)
    Remember("Rolled again by you")
  elseif act == "banish" then
    BN.Call(service.BanishPerk, index - 1)
    Remember(format("Banished %s", CardName(card)))
  elseif act == "freeze" then
    BN.Call(service.FreezePerk, index - 1)
    Remember(format("Froze %s", CardName(card)))
  end

  BN.Changed()

  return true
end

-- the best thing to do right now, with one key or one click
function Echoes.DoBest()
  local cards, build = Echoes.Choice(), BN.Build()
  local plan = cards and build and Echoes.Decide(cards, build)

  if not plan or plan.act == "ask" then
    return false
  end

  Do(plan)

  return true
end

Echoes.OrbOffer = OrbOffer

BN.Start(function()
  Watch()
  BN.Every(0.2, Work)

  -- While a choice is on the table, or orbs are at work, it looks many times a second. So the next step goes out as soon as the server has answered, and not some time later.
  local eager, since = MooSize.Frame("Frame"), 0

  eager:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since < EAGER then
      return
    end

    since = 0

    if BN.Grades.On() then
      BN.Safe(BN.Grades.Work)
    elseif BN.Swap.On() or Auto() and Echoes.Choice() then
      BN.Safe(BN.Lives.Watch)
      BN.Safe(BN.Swap.Work)
      BN.Safe(Work)
    end
  end)
end)

-- Orbs of Lost Memories: forget one stack of an Echo, and choose again

function Echoes.Orbs()
  return tonumber((BN.Call(BN.Part("OrbService", "GetCharges")))) or 0
end

-- "12 orbs", with their icon. It's the one that Ebonhold has for them.
function Echoes.OrbWords()
  return "|TInterface\\Icons\\inv_112_arcane_orb:13|t " .. BN.Plural(Echoes.Orbs(), "orb")
end

-- why no orb can be spent right now, or nil. count: so many of them. queue: also while there are choices to come, the server lines up the new ones behind those
local function NoOrb(count, queue, up)
  if Echoes.Orbs() < 1 then
    return "You have no Orb of Lost Memories. The dungeon finder gives three for every dungeon."
  elseif Echoes.Orbs() < count then
    return format("That takes %d orbs, and you have %d.", count, Echoes.Orbs())
  elseif not up and BN.Swap.Left() < count then
    return BN.Speak("That takes %d orbs, and %d of your %d shall stay.", count, BN.opt.orbkeep, Echoes.Orbs())
  elseif not queue and (OrbOffer() or Echoes.Choice()) then
    return "Choose the Echo that's waiting first."
  end
end

-- Forgets one stack of an Echo for a new choice of three. orbs: so many for that one choice, one when nothing's said. It stays one stack, and each orb more
-- adds one percent to the chance for the best quality.
function Echoes.Forget(id, orbs)
  orbs = max(1, min(Echoes.ORBS, orbs or 1))

  local why = NoOrb(orbs)

  if why then
    return false, why
  end

  BN.Call(BN.Part("OrbService", "ConfirmSpend"), id, orbs)
  BN.Dice.Roll()
  Remember(format(orbs > 1 and "Forgot %s for %d orbs" or "Forgot %s for an orb", GetSpellInfo(id) or "an Echo", orbs))

  return true
end

-- One stack of each of these for one orb each. The new choices come one after the other. queue: see NoOrb
function Echoes.ForgetMany(ids, queue)
  local service, why = BN.Part("OrbService"), NoOrb(#ids, queue)

  if why then
    return false, why
  end

  BN.Call(service.ClearMarks)

  for _, id in ipairs(ids) do
    if not BN.Call(service.IsMarked, id) then
      BN.Call(service.ToggleMark, id)
    end
  end

  if BN.Call(service.GetMarkedCount) ~= #ids then
    BN.Call(service.ClearMarks)

    return false, "That didn't work."
  end

  BN.Call(service.ConfirmSpendMarked)
  BN.Dice.Roll()

  if #ids == 1 then
    Remember(format("Forgot %s for an orb", GetSpellInfo(ids[1]) or "an Echo"))
  else
    Remember(format("Forgot %d Echoes for %d orbs", #ids, #ids))
  end

  return true
end

-- orbs that a stack costs on its way to this quality, or nil when Ebonhold doesn't sell that
function Echoes.Price(quality)
  return BN.Under(BN.db, "raise")[quality] or RAISE[quality]
end

-- The next quality of an Echo that you have: { id, quality, cost, why = why it doesn't go right now }, or nil when there's none. Only Echoes for stats have several.
function Echoes.NextUp(id)
  local quality, echo = Echoes.Quality(id), Echoes.Echo(Echoes.Group(id))
  local better, cost = echo and echo.ids[quality + 1], Echoes.Price(quality + 1)
  local one = better and Source()[better]

  if not one or not cost or UnitLevel("player") < (one.minLevel or 1) then
    return nil
  end

  local mine = Echoes.Mine()[echo.group]
  local why = NoOrb(cost, nil, true)

  if mine and (mine.ids[better] or 0) >= (one.maxStack or 1) then
    why = "You have all stacks of that quality already."
  elseif mine and mine.kept and mine.kept[better] then
    why = "The better one is kept for your next life, and a kept one takes no more stacks."
  end

  return { id = better, quality = quality + 1, cost = cost, why = why }
end

-- One stack goes up to its next quality. There's no new choice for it, and nobody can undo it. Returns whether that has begun, and the orbs for it or why it hasn't.
function Echoes.Raise(id)
  local up = Echoes.NextUp(id)

  if not up or up.why then
    return false, up and up.why or "There's no better quality of it."
  end

  local before = Echoes.Orbs()

  BN.Call(BN.Part("OrbService", "ConfirmUpgrade"), id)

  -- Ebonhold's own addon takes its price off the number of orbs right away. If that's another one than here, it's the right one from now on.
  local paid = before - Echoes.Orbs()

  paid = paid > 0 and paid or up.cost

  if paid ~= up.cost then
    BN.Under(BN.db, "raise")[up.quality] = paid
  end

  Remember(format("%s is %s now, for %d orbs", GetSpellInfo(id) or "An Echo", lower(QUALITY[up.quality]), paid))
  BN.After(1, BN.Changed)

  return true, paid
end

-- does something else take Echoes by itself right now, and what does that mean?
function Echoes.Rival()
  return BN.Rival("echoes") and BN.RivalPicks() and BN.RivalWhy() or BN.Rival("echoes") and "Another addon takes Echoes by itself, too. The pointer asks which one stays." or BN.Setting("autoAcceptLoadoutEchoes") and
    "Ebonhold's own auto accept is on, too: it goes first, with the Echoes of your loadout there." or nil
end
