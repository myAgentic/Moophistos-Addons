-- Step by step: the whole way of a profession, from the first lesson at a trainer up to 450. It looks at what you can do, what you have and where you are, and says one thing at a time: go to this trainer and
-- learn that, get so many of these over there, buy those from that vendor, make so many of them until you're at 60. What it knows about recipes, trainers and places is in Data/Crafts.lua and comes from the
-- original game. What the game itself shows, in the window of a profession or at a trainer, goes before that. PagePath.lua shows all of it.

local _, BN = ...

local Path = {}

BN.Path = Path

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local find, format, gmatch, lower, match = string.find, string.format, string.gmatch, string.lower, string.match
local sort = table.sort

local LAST = 450                        -- as high as it goes
local TIER = 75                         -- and so much each rank of a trainer adds
local RANKS = { "Apprentice", "Journeyman", "Expert", "Artisan", "Master", "Grand Master" }
local NEAR = 14                         -- yards to an anvil or a forge that are close enough
local FAR = 1000000                     -- where nobody can get to right now
local STONE = 500                       -- yards that a waystone counts like
local LEVELS = 3                        -- a vendor in a zone that's so many levels above yours is the last choice
local KEEP = 20                         -- seconds that the nearest trainer or vendor stays the nearest one
local PART = 0.34                       -- with less than this part of what it takes you get the rest first, and then make all of it at once
local GREEN = 12                        -- pieces to take apart are enough for one time
local FIRE = 818                        -- the spell for a campfire
local SMELT = 2656
-- who can make or find it: kind of a source -> why it's easier to buy
local RAW = { n = true, k = true, f = true, p = true, m = true, d = true, t = true, s = true }
-- cloth that creatures of a level drop, and green gear with it
local CLOTHS = { { 69, 33470 }, { 59, 21877 }, { 50, 14047 }, { 40, 4338 }, { 28, 4306 }, { 16, 2592 }, { 1, 2589 } }
-- recipes that can be made once a day, or not at all without somebody else
local DAILY = { [61177] = true }
local GONE = 8                          -- seconds without its quest, and a contract is over

Path.RANKS = RANKS
Path.LIST = { "alchemy", "blacksmithing", "enchanting", "engineering", "inscription", "jewelcrafting", "leatherworking", "tailoring", "herbalism", "mining", "skinning", "cooking", "firstaid", "fishing" }

local data = BN.CRAFTS
local now                               -- the step that's on, and when it was worked out
local stamp = -99
local ours = false                      -- we're beginning a trip to a farm ourselves

-- What this character has told it: which profession, what it's made from, and the recipes that the game has shown
local function Me()
  return BN.Under(BN.me, "path")
end

local function Books()
  return BN.Under(BN.me, "recipes")
end

local function Side()
  return UnitFactionGroup("player") == "Horde" and "H" or "A"
end

-- What there is

local recipes = {}

-- one recipe: { spell, trade, lo = always a point up to this skill, hi = none from here on, makes, n, focus, learn = { kind, ... }, parts = { { item, count }, ... }, tools }
local function Recipe(spell)
  local one = recipes[spell]

  if one then
    return one
  end

  local trade, lo, hi, makes, n, focus, learn, parts, tools, name = match(data.recipes[spell] or "", "^(%l+);(%d+);(%d+);(%d+);([%d%.]+);(%d*);([^;]*);([^;]*);([^;]*);(.+)$")

  if not trade then
    return nil
  end

  one = { spell = spell, trade = trade, lo = tonumber(lo), hi = tonumber(hi), makes = makes ~= "0" and tonumber(makes) or nil, n = tonumber(n), focus = tonumber(focus), parts = {}, tools = {}, name = name }

  for item, count in gmatch(parts, "(%d+):(%d+)") do
    one.parts[#one.parts + 1] = { tonumber(item), tonumber(count) }
  end

  for tool in gmatch(tools, "%-?%d+") do
    one.tools[#one.tools + 1] = tonumber(tool)
  end

  -- the two sides can learn it in different ways
  learn = Side() == "H" and match(learn, "|(.+)$") or match(learn, "^[^|]+")

  local kind = string.sub(learn, 1, 1)
  local ids = {}

  one.learn = { kind = kind, skill = 1 }

  if kind == "t" then
    local skill, level, cost, who = match(learn, "^t(%d+):(%d+):(%d+):(.+)$")

    one.learn.skill, one.learn.level, one.learn.cost, one.learn.who = tonumber(skill), tonumber(level), tonumber(cost), who
  elseif kind ~= "a" then
    local items, skill = match(learn, "^%l([%d%.]+):(%d+)$")

    for id in gmatch(items, "%d+") do
      ids[#ids + 1] = tonumber(id)
    end

    one.learn.items, one.learn.skill = ids, tonumber(skill)
  end

  recipes[spell] = one

  return one
end

Path.Recipe = Recipe

function Path.Name(recipe)
  return GetSpellInfo(recipe.spell) or recipe.name
end

function Path.Item(id)
  local thing = data.things[id]

  return GetItemInfo(id) or thing and thing[2] or format("Item %d", id)
end

local ways = {}

-- does one choose what it's made from? The keys of the ways that there are, the first one is the usual one
function Path.Kinds(trade)
  return trade == "cooking" and { "meat", "fish" } or nil
end

function Path.Kind(trade)
  return trade == "cooking" and (Me().cooking == "fish" and "fish" or "meat") or "all"
end

-- The way of a profession: { from, to, spell } or { from, to, item = what one gathers, places }, one after the other
function Path.Way(trade)
  local key = trade .. Path.Kind(trade) .. Side()

  if ways[key] then
    return ways[key]
  end

  local list = {}

  if data.ways[trade] then
    for from, to, spell in gmatch(data.ways[trade][Path.Kind(trade)][Side()], "(%d+):(%d+):(%d+)") do
      list[#list + 1] = { from = tonumber(from), to = tonumber(to), spell = tonumber(spell) }
    end
  elseif data.gather[trade] then
    for _, row in ipairs(data.gather[trade]) do
      list[#list + 1] = { from = row[1], to = row[2], item = row[3], texts = row[4] and { select(4, unpack(row)) } or nil }
    end
  else
    -- a fish counts wherever it's caught
    for tier = 1, #RANKS do
      list[tier] = { from = max(1, (tier - 1) * TIER), to = tier * TIER, fish = true }
    end
  end

  ways[key] = list

  return list
end

-- How good you are

-- rank, the highest that you can have now, the name of the profession in the game's language, and the spell that opens it. nil: you haven't learned it
function Path.Rank(trade)
  for _, one in ipairs(BN.Trades.Mine()) do
    if one.name == trade then
      return max(1, one.rank or 1), one.top or TIER, one.title, one.one[2]
    end
  end
end

function Path.Title(trade)
  return BN.Trades.Title(trade)
end

-- how many it takes to get from one skill to another, when each one brings a point as often as the game's colors say
function Path.Tries(recipe, from, to)
  local sum = 0

  for skill = from, to - 1 do
    local chance = skill <= recipe.lo and 1 or (recipe.hi - skill) / max(1, recipe.hi - recipe.lo)

    sum = sum + 1 / max(0.05, min(1, chance))
  end

  return ceil(sum - 0.01)
end

-- What the window of a profession shows

local function Live()
  local line = GetTradeSkillLine and GetTradeSkillLine()

  if not line or line == "UNKNOWN" or IsTradeSkillLinked and IsTradeSkillLinked() then
    return nil
  end

  for _, one in ipairs(BN.Trades.Mine()) do
    -- the game calls the window for smelting by the name of the skill, and the spell is called otherwise
    if one.title == line or GetSpellInfo(one.one[2]) == line then
      return one.name
    end
  end
end

local rests = {}                        -- recipe -> when it can be made again
local EASY = { optimal = "o", medium = "m", easy = "e", trivial = "t" }

-- Keeps which recipes you have, and how hard the game finds them. There can be a filter on, so nothing is taken away here.
local function Learn()
  local trade = Live()

  if not trade then
    return
  end

  local book = BN.Under(Books(), trade)
  local whole = true

  for index = 1, GetNumTradeSkills() or 0 do
    local name, kind, _, open = GetTradeSkillInfo(index)

    if kind == "header" then
      whole = whole and open ~= nil and open ~= false
    elseif name then
      local spell = tonumber(match(GetTradeSkillRecipeLink(index) or "", "enchant:(%d+)"))

      if spell then
        book[spell] = EASY[kind] or "o"
      end

      -- a recipe that rests until tomorrow says so in its window
      if spell and DAILY[spell] then
        local wait = GetTradeSkillCooldown and GetTradeSkillCooldown(index)

        rests[spell] = wait and GetTime() + wait or nil
      end
    end
  end

  book.seen = true
  book.whole = whole
  stamp = -99
  BN.Changed()
end

-- its place in the window that's open, or nil
local function Index(spell)
  for index = 1, GetNumTradeSkills() or 0 do
    if tonumber(match(GetTradeSkillRecipeLink(index) or "", "enchant:(%d+)")) == spell then
      return index
    end
  end
end

function Path.Knows(recipe)
  local book = Books()[recipe.trade]

  return book ~= nil and book[recipe.spell] ~= nil
end

local function Seen(trade)
  local book = Books()[trade]

  return book ~= nil and book.seen or false
end

-- it doesn't bring anything anymore, says the game
local function Gray(recipe)
  local book = Books()[recipe.trade]

  return book ~= nil and book[recipe.spell] == "t"
end

local function Resting(spell)
  return rests[spell] ~= nil and rests[spell] > GetTime()
end

-- Where somebody is

local spots = {}                        -- key -> { at, zone, row }

local function Reach(row)
  local x, y, _, map = BN.Here()
  local far = x and map == row.map and BN.Yards(x, y, row.x, row.y) or FAR

  for _, stone in ipairs(BN.Stones() or {}) do
    if stone.open and stone.map == row.map then
      far = min(far, STONE + BN.Yards(stone.x, stone.y, row.x, row.y))
    end
  end

  local level = row.zone and BN.ZoneLevel(row.zone)

  return far + (level and level > UnitLevel("player") + LEVELS and FAR / 2 or 0)
end

local function Row(text)
  local side, map, x, y, zone, name = match(text, "^(%u+);(%d+);(%-?%d+);(%-?%d+);(%d+);(.+)$")

  return side and { side = side, map = tonumber(map), x = tonumber(x), y = tonumber(y), zone = BN.ZONES[tonumber(zone)], name = name } or nil
end

-- the nearest one of a list of texts, for your side. It's looked up again after a while, or in another zone.
local function Nearest(key, texts)
  local kept = spots[key]

  if kept and kept.zone == BN.zone and GetTime() - kept.at < KEEP then
    return kept.row
  end

  local best, cost

  -- Somebody who only deals with the other races is better than nobody: some recipes are only sold by one.
  for _, side in ipairs({ Side(), Side() == "H" and "A" or "H" }) do
    for _, text in ipairs(best and {} or texts) do
      local row = Row(text)

      if row and find(row.side, side, 1, true) then
        local far = Reach(row)

        if not best or far < cost then
          best, cost = row, far
        end
      end
    end
  end

  spots[key] = { at = GetTime(), zone = BN.zone, row = best }

  return best
end

-- who: "66.67.68", the numbers of those who teach it
function Path.Trainer(who)
  local texts = {}

  for id in gmatch(who, "%d+") do
    for _, text in ipairs(data.teachers[tonumber(id)] or {}) do
      texts[#texts + 1] = text
    end
  end

  return Nearest("t" .. who, texts)
end

-- who sells this item, or as much as possible of these
function Path.Vendor(items)
  local most, texts, key = 1, {}, "v"

  for _, item in ipairs(items) do
    key = key .. item .. "."
  end

  if spots[key] and spots[key].zone == BN.zone and GetTime() - spots[key].at < KEEP then
    return spots[key].row
  end

  for _, shop in ipairs(data.shops) do
    local count = 0

    for _, item in ipairs(items) do
      count = count + (find(shop[2], "." .. item .. ".", 1, true) and 1 or 0)
    end

    if count > most then
      most, texts = count, {}
    end

    if count == most and count > 0 then
      texts[#texts + 1] = shop[1]
    end
  end

  return Nearest(key, texts)
end

-- the nearest anvil or forge
local function Place(focus)
  local key = "f" .. focus
  local kept = spots[key]

  if kept and kept.zone == BN.zone and GetTime() - kept.at < 4 then
    return kept.row
  end

  local best, cost

  for map, text in pairs(data.spots[focus] or {}) do
    for x, y in gmatch(text, "(%-?%d+):(%-?%d+)") do
      local row = { map = map, x = tonumber(x), y = tonumber(y), reach = NEAR }
      local far = Reach(row)

      if not best or far < cost then
        best, cost = row, far
      end
    end
  end

  if best then
    best.zone = BN.ZoneAt(best.map, best.x, best.y)
  end

  spots[key] = { at = GetTime(), zone = BN.zone, row = best }

  return best
end

-- What you have, and what's missing

local function Count(id)
  local bags, banks = BN.Have(id)

  return (bags or 0) + (banks or 0)
end

Path.Count = Count

-- so many times it can be made with what's in your bags
local function Makes(recipe)
  local many = 9999

  for _, part in ipairs(recipe.parts) do
    many = min(many, floor((GetItemCount(part[1]) or 0) / part[2]))
  end

  return many
end

Path.Makes = Makes

-- do you have a tool that does for it? The better ones do, too.
local function Tool(code)
  for _, id in ipairs(code < 0 and { -code } or data.tools[code] or {}) do
    if Count(id) > 0 then
      return true, id
    end
  end

  return false, code < 0 and -code or data.tools[code] and data.tools[code][1]
end

local function Gathers(id)
  local thing = BN.Farm.Thing(id)

  if not thing then
    return false
  end

  local skill, mine = BN.Farm.Skill(thing)

  return not skill or mine, skill, thing
end

local function Put(list, id, count, more)
  for _, one in ipairs(list) do
    if one.id == id then
      one.count = one.count + count
      return one
    end
  end

  local one = more or {}

  one.id, one.count = id, count
  list[#list + 1] = one

  return one
end

-- What's missing for so many of one item: into plan.farm, plan.buy = from a vendor, plan.work = to take apart, plan.craft = to make before, and plan.ask = somebody else has to, or the auction house. count is what it takes in all.
local Need

local function Goods(recipe, count, plan, deep)
  for _, code in ipairs(recipe.tools) do
    local there, id = Tool(code)

    if not there and id and not plan.tools[id] then
      plan.tools[id] = true
      Need(id, 1, plan, deep + 1)
    end
  end

  for _, part in ipairs(recipe.parts) do
    Need(part[1], part[2] * count, plan, deep + 1)
  end
end

Need = function(id, count, plan, deep)
  plan.left[id] = plan.left[id] or Count(id)

  local used = min(plan.left[id], count)

  plan.left[id] = plan.left[id] - used
  plan.goal[id] = (plan.goal[id] or 0) + count

  local missing = count - used

  if missing <= 0 then
    return
  end

  local thing = data.things[id]
  local from = thing and thing[1] or ""
  local kind = string.sub(from, 1, 1)

  if kind == "v" then
    Put(plan.buy, id, missing)
  elseif Me().buy and RAW[kind] or deep > 7 then
    Put(plan.ask, id, missing, { why = "buy" })
  elseif kind == "n" or kind == "k" or kind == "s" then
    local can, skill = Gathers(id)

    if kind == "s" then
      can, skill = Path.Rank("skinning") ~= nil, "Skinning"
    end

    if can then
      Put(plan.farm, id, missing)
    else
      Put(plan.ask, id, missing, { why = skill and "skill" or "buy", skill = skill })
    end
  elseif kind == "f" then
    if Path.Rank("fishing") then
      Put(plan.fish, id, missing)
    else
      Put(plan.ask, id, missing, { why = "skill", skill = "Fishing" })
    end
  elseif kind == "c" then
    local recipe = Recipe(tonumber(string.sub(from, 2)))

    -- there are still those that can be made
    if recipe and Path.Rank(recipe.trade) and (Path.Knows(recipe) or Path.Rank(recipe.trade) >= recipe.learn.skill) and recipe.learn.kind ~= "d" then
      local times = ceil(missing / recipe.n)

      Goods(recipe, times, plan, deep)
      Put(plan.craft, id, times, { recipe = recipe })
    else
      Put(plan.ask, id, missing, { why = "make", recipe = recipe })
    end
  elseif kind == "t" then
    local raw, many = match(from, "^t(%d+):(%d+)$")

    Need(tonumber(raw), missing * many, plan, deep + 1)
    Put(plan.work, id, missing, { kind = "t", raw = tonumber(raw), many = tonumber(many) })
  elseif kind == "p" or kind == "m" then
    local best, most, gives

    -- what you already have the most of, or the one that brings the most
    for raw, out in gmatch(from, "(%d+):([%d%.]+)") do
      raw, out = tonumber(raw), tonumber(out)

      local has = Count(raw) * out + (best and 0 or 0.5)

      if not best or has > most then
        best, most, gives = raw, has, out
      end
    end

    local stacks = ceil(missing / gives)

    Need(best, stacks * 5, plan, deep + 1)
    Put(plan.work, id, missing, { kind = kind, raw = best, many = 5, stacks = stacks })
  elseif kind == "d" then
    local low, high, out = match(from, "^d(%d+):(%d+):([%d%.]+)$")

    Put(plan.work, id, missing, { kind = "d", low = tonumber(low), high = tonumber(high), stacks = ceil(missing / max(0.1, tonumber(out))) })
  else
    Put(plan.ask, id, missing, { why = kind })
  end
end

local function Plan(recipe, count)
  local plan = { farm = {}, buy = {}, work = {}, craft = {}, ask = {}, fish = {}, left = {}, goal = {}, tools = {} }

  Goods(recipe, count, plan, 0)

  return plan
end

Path.Plan = Plan

-- green gear in your bags with these item levels
local function Greens(low, high)
  local many = 0

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link then
        local _, _, quality, level, _, _, _, _, place = GetItemInfo(link)

        if quality == 2 and place and place ~= "" and place ~= "INVTYPE_BAG" and (level or 0) >= low and level <= high then
          many = many + 1
        end
      end
    end
  end

  return many
end

-- "12 Silk Cloth, 3 Fine Thread and 2 more"
local function Words(list, most)
  local text = ""

  for index, one in ipairs(list) do
    if index > (most or 3) then
      return BN.Speak("%s and %d more", text, #list - index + 1)
    end

    text = text .. (index > 1 and ", " or "") .. one.count .. " " .. Path.Item(one.id)
  end

  return text
end

-- The steps. Each one is { kind, title, line, note, spot, button, other, ... }: what the pointer and the page say.

local function Lead(step, spot)
  step.spot = spot and { map = spot.map, x = spot.x, y = spot.y, zone = spot.zone, reach = spot.reach or 6 } or nil

  return step
end

-- the rank of a trainer that comes after the one you have
local function Train(trade, tier)
  local row = data.ranks[trade][tier]
  local skill, level, cost, who = row[1], row[2], row[3], row[4]
  local real = BN.Under(BN.db, "trainers")[row[5]]

  -- what a trainer on Ebonhold has said about it goes first
  if real then
    level, cost = real[1], real[2]
  end

  local name = BN.Speak("%s, %s", Path.Title(trade), BN.Tongue(RANKS[tier]))

  if UnitLevel("player") < level then
    return { kind = "level", tier = tier, title = name, line = BN.Speak("The trainer wants level %d, you're %d", level, UnitLevel("player")), note = "Leveling first, then it goes on here", level = level }
  end

  local who_ = Path.Trainer(who)

  return Lead({ kind = "train", trade = trade, tier = tier, spells = { [row[5]] = true }, title = name, line = who_ and BN.Speak("Learn it from %s", who_.name) or "Learn it from a trainer", who = who_,
    cost = cost, skill = skill, note = BN.Money and (GetMoney() or 0) < cost and BN.Speak("It costs %s, you have %s", BN.Money(cost), BN.Money(GetMoney() or 0)) or nil }, who_)
end

local function Teach(recipe)
  local learn = recipe.learn
  local name = Path.Name(recipe)
  local quest = learn.kind == "q" and data.quests[learn.items[1]]

  if quest then
    local who = Row(quest[3])

    return Lead({ kind = "learn", recipe = recipe, title = BN.Speak("Learn: %s", name), line = BN.Speak("The quest \"%s\" teaches it", quest[1]), note = UnitLevel("player") < quest[2] and BN.Speak("From level %d on", quest[2])
      or BN.Speak("%s has it", who.name) }, who)
  end

  if learn.kind == "t" then
    local who = Path.Trainer(learn.who)

    return Lead({ kind = "train", trade = recipe.trade, spells = { [recipe.spell] = true }, recipe = recipe, title = BN.Speak("Learn: %s", name), line = who and BN.Speak("The trainer is %s", who.name) or "from a trainer", who = who,
      cost = learn.cost }, who)
  end

  for _, id in ipairs(learn.items or {}) do
    if (GetItemCount(id) or 0) > 0 then
      return { kind = "read", item = id, recipe = recipe, title = BN.Speak("Learn: %s", name), line = "The recipe is in your bags, use it", macro = "/use " .. Path.Item(id) }
    end
  end

  if learn.kind == "b" then
    local who = Path.Vendor(learn.items)

    return Lead({ kind = "buy", list = { { id = learn.items[1], count = 1 } }, recipe = recipe, title = BN.Speak("Buy: %s", Path.Item(learn.items[1])), line = who and BN.Speak("The vendor is %s", who.name) or "from a vendor",
      who = who, note = data.honored[learn.items[1]] and BN.Speak("Only for people who are honored with this faction: %s", BN.Tongue(data.honored[learn.items[1]])) or "He can be out of them for a while" }, who)
  elseif learn.kind == "w" then
    local who = Path.Vendor(learn.items)

    return Lead({ kind = "buy", award = true, list = { { id = learn.items[1], count = 1 } }, recipe = recipe, title = BN.Speak("Buy: %s", Path.Item(learn.items[1])), line = who and BN.Speak("The vendor is %s", who.name) or
      "from a vendor", who = who, note = "He takes the awards of Dalaran's daily cooking quest" }, who)
  end

  return { kind = "farm", id = learn.items[1], goal = 1, recipe = recipe, title = Path.Item(learn.items[1]), line = "Creatures drop this recipe, or it's at the auction house" }
end

-- makes so many of one. last: it's the one that brings the points, and not something that goes into it
local function Make(recipe, count, last, to)
  local rank, _, title, spell = Path.Rank(recipe.trade)
  local able = Makes(recipe)
  local step = { kind = "make", recipe = recipe, count = count, able = able, title = BN.Speak("Make %d x %s", count, Path.Name(recipe)), until_ = last and to or nil,
    line = last and BN.Speak("until %d, you're at %d", to, rank) or "It goes into the next one" }

  if recipe.focus == 1 or recipe.focus == 3 then
    local place = Place(recipe.focus)
    local far = place and BN.Far(place)

    if place and not (far and far <= NEAR) then
      step.note = recipe.focus == 1 and "at an anvil" or "at a forge"

      return Lead(step, place)
    end
  end

  step.fire = recipe.focus == 4
  step.index = Live() == recipe.trade and Index(recipe.spell) or nil

  if not step.index then
    step.macro = "/cast " .. (GetSpellInfo(recipe.trade == "mining" and SMELT or spell) or title)
    step.open = true
  end

  if not recipe.makes then
    step.note = "Click it, then the piece of yours that gets it"
  end

  return step
end

-- a thing of Moo's Farm
local function Fetch(id, goal, step)
  step = step or {}
  step.kind, step.id, step.goal = "farm", id, goal
  step.title = step.title or BN.Speak("Get %d x %s", goal, Path.Item(id))
  step.line = step.line or BN.Speak("You have %d of them", Count(id))

  local clam = data.clams[id]

  step.note = clam == true and "Pearls are in clams. Open every clam that drops" or clam and BN.Speak("It's inside of %s, open those", Path.Item(clam)) or step.note

  return step
end

local function Cloth(level)
  for _, one in ipairs(CLOTHS) do
    if level >= one[1] then
      return one[2]
    end
  end
end

local function Work(one)
  local name = Path.Item(one.id)
  local raw = one.raw and Path.Item(one.raw)

  if one.kind == "t" then
    return { kind = "work", work = "t", title = BN.Speak("Make %d x %s", one.count, name), line = BN.Speak("Right-click %d of %s", one.many, raw), macro = "/use " .. raw, id = one.id, count = one.count, raw = one.raw, many = one.many }
  elseif one.kind == "d" then
    local have = Greens(one.low, one.high)
    local want = min(GREEN, one.stacks)

    if have >= want or have > 0 and Me().dust then
      Me().dust = true

      return { kind = "work", work = "d", title = BN.Speak("Disenchant for %s", name), line = BN.Speak("%d green pieces in your bags are right for it", have), low = one.low, high = one.high, id = one.id, count = one.count }
    end

    Me().dust = nil

    -- up to there gear has about five item levels more than who drops it
    local level = one.low > 125 and 72 or one.high > 70 and one.low > 65 and 62 or max(5, floor((one.low + min(one.high, 65)) / 2) - 5)

    return { kind = "farm", id = Cloth(min(level, UnitLevel("player"))), green = { one.low, one.high, want }, title = BN.Speak("Green gear for %s", name), line = BN.Speak("%d of %d pieces, item level %d to %d", have, want, one.low, one.high),
      note = "You get cloth on top of it", dust = one.id }
  end

  return { kind = "work", work = one.kind, title = BN.Speak(one.kind == "p" and "Prospect for %s" or "Mill for %s", name), line = BN.Speak("about %d stacks of five %s", one.stacks, raw), raw = one.raw, id = one.id, count = one.count, stacks = one.stacks }
end

-- what nobody can farm
local WHY = { o = "The last bosses of Northrend's heroic dungeons have it", a = "From the daily cooking quest in Dalaran", x = "Ask around, or look at the auction house" }

local function Ask(list)
  local one = list[1]
  local step = { kind = "ask", list = list, title = BN.Speak("Get %s", Words(list, 1)), line = WHY[one.why] or "at the auction house" }

  if one.why == "skill" then
    step.line = BN.Speak("You'd need %s for it", Path.Title(string.lower(one.skill)))
    step.note = "Learn that one too, or buy it at the auction house"
  elseif one.why == "make" and one.recipe then
    step.line = BN.Speak("%s makes it, ask around or buy it", Path.Title(one.recipe.trade))
  elseif #list > 1 then
    step.note = Words(list, 2)
  end

  return step
end

-- What to do to get ready for so many of a recipe. nil: you have all of it.
local function Ready(recipe, count)
  local plan = Plan(recipe, count)
  local going = now and now.kind == "farm" and now.id

  if plan.farm[1] then
    local pick = plan.farm[1]

    -- what's on goes on, then what's in this zone
    for _, one in ipairs(plan.farm) do
      local thing = BN.Farm.Thing(one.id)
      local best = thing and BN.Farm.Best(thing)[1]

      if one.id == going then
        pick = one
        break
      elseif best and best.zone == BN.zone and pick == plan.farm[1] then
        pick = one
      end
    end

    return Fetch(pick.id, plan.goal[pick.id])
  elseif plan.fish[1] then
    return { kind = "fish", item = plan.fish[1].id, goal = plan.goal[plan.fish[1].id], title = BN.Speak("Catch %d x %s", plan.goal[plan.fish[1].id], Path.Item(plan.fish[1].id)) }
  elseif plan.ask[1] then
    return Ask(plan.ask)
  elseif plan.work[1] then
    return Work(plan.work[1])
  elseif plan.buy[1] then
    local items = {}

    for index, one in ipairs(plan.buy) do
      items[index] = one.id
    end

    local who = Path.Vendor(items)

    return Lead({ kind = "buy", list = plan.buy, title = BN.Speak("Buy %s", Words(plan.buy, 1)), line = who and BN.Speak("The vendor is %s", who.name) or "from a vendor", who = who,
      note = #plan.buy > 1 and Words(plan.buy, 3) or nil }, who)
  elseif plan.craft[1] then
    local one = plan.craft[1]

    if not Seen(one.recipe.trade) then
      return { kind = "open", trade = one.recipe.trade }
    elseif not Path.Knows(one.recipe) then
      return Teach(one.recipe)
    elseif Makes(one.recipe) > 0 then
      return Make(one.recipe, one.count)
    end
  end

  -- it's all there, but not with you
  for _, recipe_ in ipairs({ recipe, plan.craft[1] and plan.craft[1].recipe or nil }) do
    for _, part in ipairs(recipe_.parts) do
      if (GetItemCount(part[1]) or 0) < part[2] and Count(part[1]) > 0 then
        return { kind = "bank", title = BN.Speak("Fetch %s", Path.Item(part[1])), line = "It's in one of your banks" }
      end
    end
  end
end

-- Another one that you can make, when the one of the way doesn't bring anything here, rests until tomorrow, or isn't there at all
local function Other(trade, rank, but)
  local best, cost

  for spell, color in pairs(Books()[trade] or {}) do
    local recipe = type(spell) == "number" and spell ~= but and color ~= "t" and Recipe(spell)

    if recipe and recipe.trade == trade and not DAILY[spell] and not Resting(spell) and recipe.hi > rank then
      local price = #recipe.parts * Path.Tries(recipe, rank, rank + 1)

      if not best or price < cost or price == cost and spell < best.spell then
        best, cost = recipe, price
      end
    end
  end

  return best
end

local function Open(trade)
  local _, _, title, spell = Path.Rank(trade)

  return { kind = "open", trade = trade, title = BN.Speak("Open %s once", title), line = "So that I see which recipes you have", macro = "/cast " .. (GetSpellInfo(trade == "mining" and SMELT or spell) or title) }
end

-- the part of the way that you're on
function Path.At(trade)
  local rank = Path.Rank(trade) or 1

  for index, one in ipairs(Path.Way(trade)) do
    if rank < one.to then
      return one, index
    end
  end
end

-- a place for beasts isn't one for a certain leather, so it's a thing of its own
local function Hides(part)
  part.thing = part.thing or { id = part.item, name = Path.Item(part.item), group = { key = "leather" }, places = BN.Farm.Places(part.texts), bosses = {} }

  return part.thing
end

-- a water where nothing gets away: here, or the nearest one. item: a fish that has to bite there
local function Water(rank, item)
  local best, cost, other

  for _, row in ipairs(data.waters) do
    local zone = BN.ZONES[row[2]]

    if zone and (not item or find(row[5], "." .. item .. ".", 1, true)) and (item or row[1] <= max(rank, 25)) then
      if zone == BN.zone then
        return { zone = zone, here = true, need = row[1] }
      end

      if row[3] then
        local spot = { map = zone.map, x = row[3], y = row[4], zone = zone, reach = 30, need = row[1] }
        local far = Reach(spot) + (row[1] > rank and 20000 or 0)

        if not best or far < cost then
          best, cost = spot, far
        end
      else
        -- nobody has written down a good spot there
        other = other or { zone = zone, need = row[1] }
      end
    end
  end

  return best or other
end

local function Fishing(rank, to, step)
  local key = "w" .. (step.item or 0) .. ":" .. floor(rank / 25)
  local kept = spots[key]

  if not kept or kept.zone ~= BN.zone or GetTime() - kept.at > KEEP then
    kept = { at = GetTime(), zone = BN.zone, row = Water(rank, step.item) }
    spots[key] = kept
  end

  local water = kept.row

  step.water = water
  step.line = step.item and BN.Speak("%d so far", Count(step.item)) or BN.Speak("until %d, you're at %d", to, rank)

  if water and water.here then
    step.note = BN.Speak("Any water in %s will do", water.zone.name)
  elseif water then
    step.note = BN.Speak("in %s", water.zone.name)

    if water.x then
      Lead(step, water)
    end
  end

  if water and water.need > rank then
    step.note = BN.Speak("Much gets away below %d, a lure helps", water.need)
  end

  return step
end

-- A profession contract from the call board, from the recipe to the turn-in: { quest = its number, item, need = so many of it, spell = the recipe, trade }, or nil
function Path.Job()
  return Me().job
end

local function Order(job)
  local recipe = Recipe(job.spell)
  local rank = Path.Rank(job.trade)
  local name = Path.Item(job.item)
  local have = GetItemCount(job.item) or 0
  local left = job.need - Count(job.item)

  if have >= job.need then
    local step = { kind = "board", title = BN.Speak("Turn in %d x %s", job.need, name), line = "At any call board" }

    if BN.CanBoard() then
      return step
    end

    local board, stone = BN.NextBoard()

    return Lead(step, board and BN.ToBoard(board, stone))
  elseif left <= 0 then
    return { kind = "bank", title = BN.Speak("Fetch %s", name), line = "It's in one of your banks" }
  elseif not rank and (job.trade == "cooking" or job.trade == "firstaid") then
    return Train(job.trade, 1)
  elseif not rank then
    return Ask({ { id = job.item, count = left, why = "make", recipe = recipe } })
  elseif not Seen(job.trade) then
    return Open(job.trade)
  elseif not Path.Knows(recipe) then
    if rank < recipe.learn.skill then
      return { kind = "skill", trade = job.trade, title = BN.Speak("%s up to %d", Path.Title(job.trade), recipe.learn.skill), line = BN.Speak("You're at %d, and the recipe takes more", rank), note = BN.Speak("for %s", name) }
    end

    return Teach(recipe)
  end

  local many = ceil(left / recipe.n)
  local step = Ready(recipe, many)

  if step and step.kind == "open" then
    step = Open(step.trade)
  elseif step and step.kind == "fish" then
    step = Fishing(Path.Rank("fishing") or 1, 0, step)
  elseif not step then
    step = Make(recipe, many)
    step.line = "For the call board"
  end

  step.for_ = recipe
  step.note = step.note or BN.Speak("for %s", name)

  return step
end

-- Begins with one. row: a line of MooQuest's list. false: nobody knows how to make it, or how to get it.
function Path.Order(row)
  local best, item

  for spell in pairs(data.recipes) do
    local recipe = Recipe(spell)
    local thing = recipe and recipe.makes and data.things[recipe.makes]

    if thing and (not best or spell < best.spell) and (lower(thing[2]) == lower(row.title) or lower(Path.Item(recipe.makes)) == lower(row.title)) then
      best = recipe
    end
  end

  if best and row.id then
    if BN.Switch.Blocks("path", function() Path.Order(row) end) then
      return true
    end

    local me = Me()

    -- a trip for another profession ends here, this one begins
    Path.Begin(best.trade, nil, { quest = row.id, item = best.makes, need = max(1, row.need or 1), spell = best.spell, trade = best.trade })

    return me.job ~= nil
  end

  -- what nobody makes grows somewhere, or somebody carries it
  for _, group in pairs(BN.Farm.Groups()) do
    for _, thing in ipairs(group.things) do
      if not item and (lower(thing.name or "") == lower(row.title) or tonumber(thing.id) and lower(Path.Item(tonumber(thing.id))) == lower(row.title)) then
        item = BN.Farm.Thing(thing.id)
      end
    end
  end

  if item and BN.Farm.Best(item)[1] then
    BN.Farm.Begin(item, nil, row.need)

    return true
  end

  return false
end

-- What comes next for a profession
local function Next(trade)
  local rank, top = Path.Rank(trade)
  local job = Path.On() and Me().job

  if job and job.trade == trade and Recipe(job.spell) then
    return Order(job)
  end

  if not rank then
    return Train(trade, 1)
  elseif rank >= LAST then
    return { kind = "done", title = Path.Title(trade), line = BN.Speak("You're at %d, that's all there is", rank) }
  elseif rank >= top then
    return top < LAST and Train(trade, floor(top / TIER) + 1) or { kind = "done", title = Path.Title(trade), line = BN.Speak("You're at %d, that's all there is", rank) }
  end

  local part = Path.At(trade)
  local to = min(part.to, top)

  if part.fish then
    return Fishing(rank, to, { kind = "fish", title = BN.Speak("Fish up to %d", to), skill = true })
  elseif part.item then
    return { kind = "farm", id = part.item, thing = part.texts and Hides(part) or nil, skill = to, title = BN.Speak(trade == "skinning" and "Skin beasts up to %d" or "%s up to %d", trade == "skinning" and to or Path.Item(part.item), to),
      line = BN.Speak("You're at %d", rank) }
  end

  if not Seen(trade) then
    return Open(trade)
  end

  local recipe = Recipe(part.spell)
  local other

  if Gray(recipe) or Resting(recipe.spell) or recipe.learn.kind == "a" and not Path.Knows(recipe) then
    other = Other(trade, rank, recipe.spell)

    if not other and Resting(recipe.spell) then
      return { kind = "wait", title = Path.Name(recipe), line = "You can make it once a day, so tomorrow it goes on" }
    end
  elseif DAILY[recipe.spell] and Path.Knows(recipe) then
    -- once a day, and besides that whatever brings a point
    other = Makes(recipe) < 1 and Other(trade, rank, recipe.spell) or nil
  end

  recipe = other or recipe

  if not Path.Knows(recipe) then
    return Teach(recipe)
  end

  local left = DAILY[recipe.spell] and 1 or Path.Tries(recipe, rank, to)
  local able = Makes(recipe)
  local me = Me()

  -- First everything for it, and then all of them in one go
  if me.making ~= recipe.spell and (able >= left or able >= left * PART) then
    me.making = recipe.spell
  elseif me.making == recipe.spell and able < 1 then
    me.making = nil
  end

  if me.making ~= recipe.spell or able < 1 then
    local step = Ready(recipe, left)

    if step then
      if step.kind == "open" then
        step = Open(step.trade)
      elseif step.kind == "fish" then
        step = Fishing(Path.Rank("fishing") or 1, 0, step)
      end

      step.for_ = recipe

      return step
    elseif able < 1 then
      -- the game counts something that we don't know about
      return { kind = "ask", list = {}, title = Path.Name(recipe), line = "Something for it is missing, its recipe says what" }
    end
  end

  return Make(recipe, left, true, to)
end

-- the profession that's on
function Path.Trade()
  return Me().trade
end

function Path.On()
  return Me().on and Me().trade ~= nil or false
end

-- What to do now for a profession. It's worked out twice a second at most.
local others = {}

function Path.Now(trade)
  trade = trade or Me().trade

  if not trade then
    return nil
  elseif trade ~= Me().trade or not Path.On() then
    local kept = others[trade]

    if not kept or GetTime() - kept.at > 1 then
      others[trade] = { at = GetTime(), step = Next(trade) }
    end

    return others[trade].step
  end

  if not now or GetTime() - stamp > 0.5 then
    now, stamp = Next(trade), GetTime()
    now.trade = now.trade or trade
  end

  return now
end

-- On the way

-- is the trip to the farm one of ours?
function Path.Farming()
  local run = BN.Farm.Run()

  return run ~= nil and run.path ~= nil
end

local function Same(step)
  local run = BN.Farm.Run()

  return step.kind == "farm" and run ~= nil and run.path ~= nil and run.thing.id == step.id and (not step.thing or run.thing == step.thing) and (run.goal or 0) == (step.goal or 0)
end

-- the best place for a step of farming, and whether it's too much for you
function Path.Spot(step)
  local thing = step.thing or BN.Farm.Thing(step.id)

  return thing, thing and BN.Farm.Best(thing)[1]
end

local function Farm(step, anyway)
  local thing, place = Path.Spot(step)

  if not place or BN.Farm.TooHard(place) and not anyway then
    return false
  end

  ours = true
  BN.Farm.Begin(thing, place, step.goal)
  ours = false

  local run = BN.Farm.Run()

  if run and run.thing == thing then
    -- the words for it, as long as it takes
    run.path = function()
      local one = Path.Now()

      if not one or one.kind ~= "farm" then
        return nil
      end

      return one.skill and BN.Speak("until %d, you're at %d", one.skill, Path.Rank(one.trade) or 0) or one.green and one.line or one.note or BN.Speak("for %s", Path.Title(one.trade))
    end
    run.before = { "path" }
    -- after the next login the way goes on, and that knows where to
    BN.me.farm = nil
    BN.me.mode = "path"

    return true
  end
end

-- Begins with a profession, or goes on with it. job: with a contract for it, see Path.Job. Without one the profession itself is what counts.
function Path.Begin(trade, anyway, job)
  if BN.Switch.Blocks("path", function() Path.Begin(trade, anyway, job) end) then
    return
  end

  local me = Me()

  if trade then
    me.job = job
  end

  me.trade = trade or me.trade

  if not me.trade then
    return BN.OpenPage("path")
  end

  me.on = true
  now, stamp = nil, -99

  local step = Path.Now()

  -- your choice counts until something else is needed
  me.anyway = anyway and step.id or me.anyway

  if step.kind == "farm" and Farm(step, me.anyway == step.id) then
    return BN.Changed()
  end

  ours = true
  BN.SetMode("path")
  ours = false
end

function Path.Stop()
  BN.SetMode(nil)
end

-- something else has begun
function Path.End()
  if not ours and BN.me then
    Me().on, Me().job = nil, nil
    now = nil
  end
end

-- for the farm: a trip that somebody begins himself leads back here, too
function Path.Ours()
  return ours
end

function Path.Choose(trade)
  local me = Me()

  if me.trade ~= trade then
    local on = Path.On()

    me.making, me.dust = nil, nil

    if on then
      return Path.Begin(trade)
    end

    me.trade = trade
  end

  BN.Changed()
end

-- what: "buy" with true or false, or "cooking" with "meat" or "fish"
function Path.Set(what, value)
  local me = Me()

  me[what], me.making = value or nil, nil
  now, stamp, others = nil, -99, {}

  if Path.On() then
    Path.Begin()
  end

  BN.Changed()
end

function Path.Buys()
  return Me().buy and true or false
end

-- What the buttons do

local atTrainer = false

function Path.AtTrainer()
  return atTrainer
end

-- at a trainer: everything that the way wants from him
local function Wanted(trade)
  local list = {}

  local function Add(recipe)
    if recipe and recipe.trade == trade and not list[recipe.spell] then
      list[recipe.spell] = true

      for _, part in ipairs(recipe.parts) do
        local thing = data.things[part[1]]

        Add(thing and Recipe(tonumber(match(thing[1], "^c(%d+)$"))))
      end

      for _, code in ipairs(recipe.tools) do
        local _, id = Tool(code)
        local thing = data.things[id or 0]

        Add(thing and Recipe(tonumber(match(thing[1], "^c(%d+)$"))))
      end
    end
  end

  for _, part in ipairs(Path.Way(trade)) do
    Add(part.spell and Recipe(part.spell))
  end

  Add(Me().job and Recipe(Me().job.spell))

  for _, row in ipairs(data.ranks[trade]) do
    list[row[5]] = true
  end

  return list
end

-- what he has for you: { place in his list, name, cost }, the last one first, because the list gets shorter while one buys
function Path.Lessons(trade)
  local list, names = {}, {}

  if not Path.AtTrainer() then
    return list, 0
  end

  for spell in pairs(Wanted(trade)) do
    names[GetSpellInfo(spell) or Recipe(spell) and Recipe(spell).name or spell] = spell
  end

  local sum = 0

  for index = GetNumTrainerServices() or 0, 1, -1 do
    local name, _, kind = GetTrainerServiceInfo(index)

    if kind == "available" and names[name or ""] then
      local cost = GetTrainerServiceCost(index) or 0

      list[#list + 1] = { index = index, name = name, cost = cost, spell = names[name] }
      sum = sum + cost
    end
  end

  return list, sum
end

-- your click: he teaches you what the way needs, as far as your money goes
function Path.Study(trade)
  local money, many = GetMoney() or 0, 0

  for _, one in ipairs((Path.Lessons(trade))) do
    if one.cost <= money then
      BuyTrainerService(one.index)
      money, many = money - one.cost, many + 1

      if data.recipes[one.spell] then
        BN.Under(Books(), trade)[one.spell] = "o"
      end
    end
  end

  if many > 0 then
    BN.Say("Learned for %s: %s.", Path.Title(trade), BN.Plural(many, "thing"))
  end

  stamp = -99
  BN.Changed()
end

-- your click in the window of the profession
function Path.Craft(step)
  local index = Live() == step.recipe.trade and Index(step.recipe.spell)

  if index then
    DoTradeSkill(index, step.recipe.makes and max(1, min(step.count, Makes(step.recipe))) or 1)
  end
end

-- the best place of a step is above your level
local function Hard(step)
  local _, place = Path.Spot(step)

  return place and BN.Farm.TooHard(place) and place or nil
end

Path.Hard = Hard

-- { words, what it does, tip, macro = for what the game wants a click of its own } for a step, and a second one
function Path.Buttons(step)
  local stop = { "Stop", Path.Stop, "Moophisto is free again." }

  if step.kind == "train" and atTrainer then
    local list, sum = Path.Lessons(step.trade)

    if list[1] then
      return { "Learn it", function() Path.Study(step.trade) end, BN.Speak("%s for %s, all that the way needs from him.", BN.Tongue(BN.Plural(#list, "thing")), BN.Money(sum)) }, stop
    end
  elseif step.kind == "level" then
    return { "Start leveling", function() BN.Level.Begin() end, "Moovelong: one step after the other, up to level 80." }, stop
  elseif step.kind == "skill" then
    return { "Level it up", function() Path.Begin(step.trade) end, "Step by step, until you're good enough for the recipe." }, stop
  elseif step.kind == "board" and not step.spot and BN.CanBoard() then
    return { "Turn it in", function() BN.MooQuest.TurnIn() end, "Turns in everything that's done." }, stop
  elseif step.kind == "make" and not step.spot then
    local fire = step.fire and { "Campfire", function() end, "Lights a campfire where you stand.", macro = "/cast " .. (GetSpellInfo(FIRE) or "Basic Campfire") } or stop

    if step.index then
      return { step.recipe.makes and BN.Speak("Make %d", max(1, min(step.count, step.able))) or "Make one", function() Path.Craft(step) end, "Makes them one after the other. Stand still until it's done." }, fire
    end

    return { "Open it", function() end, "Opens the window of the profession. The next click makes them.", macro = step.macro }, fire
  elseif step.kind == "open" then
    return { "Open it", function() end, "Opens the window of the profession.", macro = step.macro }, stop
  elseif step.kind == "read" then
    return { "Learn it", function() end, "Uses the recipe in your bags.", macro = step.macro }, stop
  elseif step.kind == "work" and step.work == "t" then
    return { "Do it", function() end, step.line, macro = step.macro }, stop
  elseif step.kind == "work" and step.work == "d" then
    return { "Disenchant", function() BN.Dusting.Toggle() end, "Shows what goes, one thing after the other." }, stop
  elseif step.kind == "work" then
    local spell = GetSpellInfo(step.work == "p" and 31252 or 51005)

    return { step.work == "p" and "Prospect" or "Mill", function() end, "One stack of five with each click.", macro = spell and format("/cast %s\n/use %s", spell, Path.Item(step.raw)) or nil }, stop
  elseif step.kind == "farm" and Hard(step) then
    return { "Go anyway", function() Path.Begin(nil, true) end, "Moophisto leads you there all the same." }, { "Start leveling", function() BN.Level.Begin() end, "Moovelong: one step after the other, up to level 80." }
  elseif step.kind == "fish" and not step.spot or step.kind == "fish" and BN.Far(step.spot) and BN.Far(step.spot) <= 60 then
    if BN.HasPage("fishing") then
      return { "Start fishing", function() BN.OpenPage("fishing") end, "Opens the page for fishing, with one button for all of it." }, stop
    end

    return { "Start fishing", function() end, "Throws out your line.", macro = "/cast " .. (GetSpellInfo(7620) or "Fishing") }, stop
  elseif step.kind == "ask" and step.list[1] then
    return BN.PanelState() == "on" and { "Buy it", function() BN.BuyNamed(Path.Item(step.list[1].id)) end, "Looks for it in Moophisto's Tradesman Panel." } or stop, BN.PanelState() == "on" and stop or nil
  elseif step.kind == "done" then
    return { "Another one", function()
      Path.Stop()
      BN.OpenPage("path")
    end, "Shows all professions." }, stop
  end

  local stone = step.spot and BN.Trip(step.spot)

  if stone then
    return { "Teleport", function() BN.Go(stone) end, format("To %s, it's close to it.", stone.name) }, stop
  end

  return stop
end

-- The words for the pointer
function Path.Show()
  local step = Path.Now()

  if not step then
    return nil
  end

  local one, two = Path.Buttons(step)
  local spot = step.spot
  local far = spot and BN.Far(spot)
  local there = far and far <= spot.reach
  local view = { title = step.title, line = step.line, note = step.note, target = spot, button = one, other = two, sign = "Head" }

  if step.kind == "farm" then
    local hard = Hard(step)

    view.note = hard and BN.Speak("It's in %s, for level %d and up", hard.zone.name, hard.low) or "I don't know a place for it"
  elseif spot and not there and step.kind ~= "fish" then
    view.note = step.note or BN.Where(spot)
  end

  return view
end

BN.Start(function()
  -- "You have learned how to create a new item: ..." comes from books, too
  BN.On("CHAT_MSG_SYSTEM", function(text)
    local trade = BN.me and Me().trade

    if trade and type(text) == "string" and data.ways[trade] then
      for spell in pairs(Wanted(trade)) do
        local name = data.recipes[spell] and GetSpellInfo(spell)

        if name and (text == format(ERR_LEARN_RECIPE_S or "%s", name) or text == format(ERR_LEARN_SPELL_S or "%s", name) or text == format(ERR_LEARN_ABILITY_S or "%s", name)) then
          BN.Under(Books(), trade)[spell] = "o"
          stamp = -99
          BN.Changed()
        end
      end
    end
  end)

  BN.On("TRADE_SKILL_SHOW", function() BN.Safe(Learn) end)

  -- The game says this several times in a row, and for a profession with hundreds of recipes each look is a long one. So all of them together are one look, a moment later.
  local looks = false

  BN.On("TRADE_SKILL_UPDATE", function()
    if not looks then
      looks = true
      BN.After(0.2, function()
        looks = false
        Learn()
      end)
    end
  end)

  BN.On("TRADE_SKILL_CLOSE", function()
    stamp = -99
    BN.Changed()
  end)

  BN.On("TRAINER_CLOSED", function()
    atTrainer = false
    BN.Changed()
  end)

  -- what he wants for the ranks: the original game's numbers may not be the ones here
  local function Look()
    atTrainer = true

    local real = BN.Under(BN.db, "trainers")
    local names = {}

    for _, ranks in pairs(data.ranks) do
      for _, row in ipairs(ranks) do
        names[GetSpellInfo(row[5]) or row[5]] = row[5]
      end
    end

    for index = 1, GetNumTrainerServices() or 0 do
      local name, rank = GetTrainerServiceInfo(index)
      local spell = names[name or ""] or names[(name or "") .. " " .. (rank or "")]

      if spell then
        real[spell] = { GetTrainerServiceLevelReq(index) or 0, GetTrainerServiceCost(index) or 0 }
      end
    end

    stamp = -99
    BN.Changed()
  end

  BN.On("TRAINER_SHOW", function() BN.Safe(Look) end)
  BN.On("TRAINER_UPDATE", function() BN.Safe(Look) end)

  for _, event in ipairs({ "SKILL_LINES_CHANGED", "BAG_UPDATE", "MERCHANT_CLOSED" }) do
    BN.On(event, function()
      if Path.On() then
        stamp = -99
      end
    end)
  end

  -- from one step to the next: to the farm and back, without a click
  local said
  local gone = 0

  BN.Every(1, function()
    if not Path.On() or UnitIsDeadOrGhost("player") then
      return
    end

    local mode = BN.Mode()

    if mode ~= "path" and not (mode == "farm" and Path.Farming()) then
      return
    end

    -- The contract has been turned in or given up. One that can be done several times a day is back in a moment, and then it goes on.
    local job = Me().job

    if job and (GetNumQuestLogEntries() or 0) > 0 then
      gone = BN.Quest(job.quest) and 0 or gone + 1

      if gone > GONE then
        gone = 0
        BN.Say("That contract is done.")

        return Path.Stop()
      end
    end

    local step = Path.Now()
    local key = step.kind .. (step.title or "") .. (step.line or "")

    if mode == "farm" then
      if not Same(step) then
        Path.Begin()
      end
    elseif step.kind == "farm" and (Path.Spot(step)) and (not Hard(step) or Me().anyway == step.id) then
      Path.Begin()
    end

    if key ~= said then
      said = key
      BN.Changed()
    end
  end)
end)
