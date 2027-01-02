-- What others play: every build that this addon knows of, with its ratings, and one for those who don't want to choose. They come from
--   web    the community page of Ebonhold's website, since December 1, 2026, because older ones are from before the fresh start servers
--   setup  level 80 players with this addon, who share everything that they have
--   herd   builds that players with this addon share themselves
--   api    all other players who tell theirs in the game
--   game   Ebonhold's own Echo journal
--   top    the ten highest ranked players of the class on the season's leaderboard. They have a list of their own, because the website only shows their gear.
-- A build with an Echo that isn't in the game any more is from before that, too, and never shows. Only on the website, where every build has its day, a few
-- of them may have gone since then.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local find, format, gmatch, lower, match = string.find, string.format, string.gmatch, string.lower, string.match

local RUN, KINDS = 85, 35               -- Echoes at level 80, and how many different ones a whole build has
local POOR = 4                          -- a build that's rated so low isn't even listed
local SOON = 20                         -- seconds until the ratings are made again
local ENOUGH, GOOD, SIMPLE = 40, 5.5, 4 -- a build for somebody new has that many Echoes and that Moo rating at least, and isn't harder to get than that
local GONE = 0.15                       -- the part of a dated build that may have gone from the game
local VOICES = 3                        -- with fewer builds than that nobody can say what's usual
local WISHES = 46                       -- Echoes in the build that's put together here
local EASY = 4                          -- a tome that drops in a normal dungeon at least so often, in percent, is easy enough
-- How hard a tome is to get, in points: creatures of a kind have it, a boss in a dungeon often or rarely, a raid's boss, or nobody drops it, so it only comes out
-- of a call board cache or from the auction house. So many points together make a build one step harder.
local HARD, STEP = { foes = 1, often = 2, rarely = 3, raid = 5, cache = 7 }, 8
local ALONE = 75                        -- so many percent of the best players have to wear a type of armor before it's a rule
local LIKED = 3                         -- so many likes are as good as it gets
-- What an Echo is worth for the build that's put together here, when hardly anybody of the class has shared one: what builds of other classes with the same
-- kind of role have, too, the stats that the best players of the class wear, and the skills of the tree that people usually play
-- For a hero that only farms: kill many small creatures quickly, and be quickly at the next ones. None of these is behind a tome, so everybody can have them from level 1 on.
-- group -> { points, how many stacks of it, 0 = as many as come }
local QUICK = {
  [70] = { 100, 1 },                    -- Lifeburn: a lot of haste for a bit of your life. It always comes first, and it's locked (Moophisto's order, December 30, 2026).
  [101] = { 12, 8 },                    -- Swift Step: quicker on your feet
  [50] = { 11, 0 },                     -- Immolation Aura: burns everything around you
  [225] = { 10, 8 },                    -- Tempest Vortex: pulls them together and hits them
  [95] = { 10, 1 },                     -- Storm Conductor: a chain of lightning through all of them
  [170] = { 10, 1 },                    -- Battle Tempo: with each kill your abilities come back sooner
  [252] = { 8, 8 },                     -- Toxic Phials: pools of poison around you
  [143] = { 8, 8 },                     -- Scorched Path: burns what runs after you
  [189] = { 7, 1 },                     -- Overtime Conversion: a kill hurts the others, too
  [62] = { 7, 5 },                      -- Opening Split: hits one more
  [81] = { 7, 1 },                      -- Second Edge: so do your melee attacks
  [36] = { 6, 1 },                      -- First Strike: twice the damage at the beginning of a fight
  [158] = { 6, 1 },                     -- Rolling Momentum: more damage while you move
  [107] = { 6, 5 },                     -- Warm-Blooded: gives you back what Lifeburn takes
  [18] = { 5, 1 }, [173] = { 5, 1 }, [103] = { 5, 1 }, [32] = { 5, 1 }, -- Chronoboost, Sudden Insight, Temporal Flow, Energy Overflow: everything goes quicker
  [69] = { 4, 10 },                     -- Quick Hands: more haste
  [16] = { 4, 2 },                      -- Cavalry Instincts: quicker on your mount
}
-- These are no good for that: they want you to stand still or to stay with one enemy. true: not at all, it makes you slow.
local SLOW = { [175] = true, [64] = 7, [169] = 8, [38] = 5 }

local OTHERS, WEARS, PRESSES = 6, 0.4, 1.5
-- What counts for the two ratings, out of 10: what it has really done, whether others of the class use the same Echoes, too, and whether its Echoes are made
-- for that. All of it only as far as it's a whole run.
local PUSH, FARM = { proof = 5, usual = 2.5, fit = 2.5 }, { proof = 4, usual = 2.5, fit = 3.5 }
local SAID = 0.45                       -- the proof of a build that's played, but nobody says how well
-- the Moo rating of both: pushing counts twice, because most people don't want a second build for farming
local TWICE = 2
-- What an Echo is good for, by the words that the game has for it: a long fight against one, many at once, or simply more damage, which is worth a part of both.
-- The Echoes of real builds are between the two numbers of RANGE, from hardly made for it to made for nothing else.
local WORDS = { { "critical strike damage", "critical strikes deal", "same target", "that target", "below 35%", "below 20%", "stacking up", "maximum health", "damage taken", "damage you take",
  "taking damage", "absorb", "leech", "heals you", "healing received", "dodge", "parry", "damage-over-time", "periodic", "over time", "stamina", "armor by", "killing blow", "death" }, {
  "nearby enem", "all enem", "enemies within", "enemies in", "each enem", "additional enem", "additional target", "chain", "explo", "yards", "kill", "movement speed", "area", "enemies struck",
  "enemies hit" } }
local BOTH, PART = { "more damage", "increased damage", "damage done by", "damage dealt", "damage by", "increases your damage", "additional damage", "haste", "remaining cooldown", "attack power by",
  "spell power by" }, 0.6
local RANGE = { 0.25, 0.6 }
local AFFIXES = { 7, 6, 1, 2, 1 }       -- how many of each kind go into a build: offense, defense, resource, utility, movement

local Echoes = BN.Echoes
local Know = {}

BN.Know = Know
Know.SOURCES = { { "all", "All builds" }, { "top", "Top Leaderboard Builds" }, { "web", "From the website" }, { "setup", "Level 80 setups" }, { "herd", "Players with this addon" }, { "api", "Other players" }, {
  "game", "Echo journal" } }

local made = {}                         -- class -> { at, list, common, most, voices }

-- How an Echo's tome comes: "none", "have", "foes", "often", "rarely", "raid" or "cache"
local function Way(echo, mine)
  if not echo.tome then
    return "none"
  end

  if mine then
    local open, sure = Echoes.Unlocked(echo)

    if open and sure then
      return "have"
    end
  end

  if not echo.way then
    local way = "cache"

    for _, id in pairs(echo.ids) do
      local thing = BN.Farm.Thing(id + 100000)

      if thing and thing.places and thing.places[1] then
        way = "foes"
      end

      for _, drop in ipairs(thing and thing.bosses or {}) do
        local this = drop.raid and "raid" or drop.best >= EASY and "often" or "rarely"

        way = HARD[this] < HARD[way] and this or way
      end
    end

    echo.way = way
  end

  return echo.way
end

-- is it easy to get? 1 = it can come right away, 0.5 = its tome isn't hard to find, 0 = that one is rare
local function Ease(echo, mine)
  local way = Way(echo, mine)

  return (way == "none" or way == "have") and 1 or (way == "foes" or way == "often") and 0.5 or 0
end

Know.Ease, Know.Way = Ease, Way

-- What it takes to get a build: how hard that is from 1 to 10, the tomes that are missing, how many of them come from where, and what they cost at the
-- auction house, as far as Moophisto's Tradesman Panel has seen them there. groups: group -> count
function Know.Cost(groups, class)
  local cost = { points = 0, missing = 0, gold = 0, priced = 0, ways = {} }

  for group in pairs(groups) do
    local echo = Echoes.Echo(group, class)
    local way = echo and Way(echo, class == BN.class) or "none"

    if HARD[way] then
      cost.points, cost.missing, cost.ways[way] = cost.points + HARD[way], cost.missing + 1, (cost.ways[way] or 0) + 1

      local cheapest

      for _, id in pairs(echo.ids) do
        local price = BN.Worth("item:" .. id + 100000)

        cheapest = price and price > 0 and min(cheapest or price, price) or cheapest
      end

      if cheapest then
        cost.gold, cost.priced = cost.gold + cheapest, cost.priced + 1
      end
    end
  end

  cost.hard = min(10, floor((1 + cost.points / STEP) * 2 + 0.5) / 2)

  return cost
end

local WAYS = { { "foes", "from creatures" }, { "often", "from dungeon bosses" }, { "rarely", "rare in dungeons" }, { "raid", "from raid bosses" }, { "cache", "only from call board caches or the auction house" } }

Know.WAYS = WAYS

-- that in words: "5 of 10, 12 tomes missing: 7 from creatures, 5 from raid bosses. About 3,400g at the auction house for 9 of them."
function Know.CostWords(cost)
  local parts = {}

  for _, way in ipairs(WAYS) do
    parts[#parts + 1] = cost.ways[way[1]] and cost.ways[way[1]] .. " " .. way[2] or nil
  end

  if cost.missing == 0 then
    return "no tome missing"
  end

  return format("%s missing: %s.%s", BN.Plural(cost.missing, "tome"), table.concat(parts, ", "), cost.priced > 0 and format(" About %s at the auction house for %s.", BN.Money(cost.gold),
    cost.priced == cost.missing and "all of them" or cost.priced .. " of them") or "")
end

-- { { id, count }, ... } as group -> count, and all of them together. nil when too many of them aren't in the game any more.
local function Count(echoes, dated)
  local groups, all, gone = {}, 0, 0

  for _, one in ipairs(echoes) do
    local group = Echoes.Group(one[1])

    if not Echoes.Alive(one[1]) then
      gone = gone + 1
    elseif group then
      groups[group] = (groups[group] or 0) + one[2]
      all = all + one[2]
    end
  end

  if gone > (dated and #echoes * GONE or 0) then
    return nil
  end

  return groups, all
end

local function Numbers(text)
  local list = {}

  for id, count in gmatch(text, "(%d+)%.%d+%.(%d+)") do
    list[#list + 1] = { tonumber(id), tonumber(count) }
  end

  return list
end

-- the role that most of its Echoes are for, or nil
local function RoleOf(groups, class)
  local points, best = {}, nil

  for group, count in pairs(groups) do
    local echo = Echoes.Echo(group, class)

    for _, role in ipairs(BN.ROLES) do
      if Echoes.InFamily(echo, role[1]) then
        points[role[1]] = (points[role[1]] or 0) + min(count, 5)
      end
    end
  end

  for _, role in ipairs(BN.ROLES) do
    best = points[role[1]] and (not best or points[role[1]] > points[best]) and role[1] or best
  end

  return best
end

-- your own one, by the Echoes that you have
function Know.MyRole()
  local groups = {}

  for group, one in pairs((Echoes.Mine())) do
    groups[group] = one.count
  end

  return RoleOf(groups, BN.class)
end

-- one of ours out of such a list of Echoes
local function Turn(one)
  return function()
    local list = {}

    for _, echo in ipairs(one.echoes) do
      list[#list + 1] = Echoes.Alive(echo[1]) and { spellId = echo[1], stacks = echo[2] } or nil
    end

    local build = BN.FromEbonhold({ name = one.name, class = one.class, by = one.by, echoes = list })

    build.role, build.goal, build.note = one.role or build.role, one.goal or build.goal, one.note

    -- what this player keeps for the next life
    for _, id in ipairs(one.locked or {}) do
      local wish = build.echoes[BN.HasEcho(build, Echoes.Group(id)) or 0]

      if wish then
        wish.k = true
      end
    end

    BN.KeptFirst(build)

    if one.said then
      build.talents, build.glyphs = one.said.talents, one.said.glyphs
      build.from = { talents = one.said.talents and (one.maybe and "Real, but this player may use them with another build." or BN.REAL) or nil, glyphs = one.said.glyphs and BN.REAL or nil }
      build.note = format("Echoes, %s as this player has told them.", BN.Heard.Words(one.said))
    end

    return build
  end
end

-- With hundreds of builds this takes a while, so it's done in small pieces, and the game never stops for it.
local SLICE = 20                        -- how much one piece is. Rating one build counts as 1.
local jobs = {}                         -- class -> the work that's going on
local load = 0

local function Rest(weight)
  load = load + weight

  if load >= SLICE and coroutine.running() then
    load = 0
    coroutine.yield()
  end
end

local function Collect(class)
  local list, trouble = {}, false
  local told = {}                       -- who has told a newer one than those that came with this addon

  local function Add(one)
    Rest(0.2)

    local groups, all = Count(one.echoes, one.day)

    if groups and all > 0 then
      one.groups, one.all, one.class, one.role = groups, all, class, one.role or RoleOf(groups, class)
      -- these players also say which talents they play, for each role
      one.said = one.source == "api" and BN.Heard.Of(one.by, class, BN.Api.Role(one.role)) or nil

      -- the addon that said it may see another role in the same Echoes. Then it's what this player has told last.
      if one.source == "api" and not one.said then
        one.said = BN.Heard.Of(one.by, class)
        one.maybe = one.said ~= nil or nil
      end
      one.build = one.build or Turn(one)
      list[#list + 1] = one
    end
  end

  for _, one in ipairs(BN.COMMUNITY or {}) do
    if one[2] == class then
      Add({ key = "web" .. one[1], source = "web", name = one[3] ~= "" and one[3] or format("Build %d", one[1]), by = one[4], likes = one[5], day = one[6], note = one[7], echoes = Numbers(
        one[8]) })
    end
  end

  for _, setup in ipairs(BN.Setups.List(class)) do
    local echoes = {}

    told[setup.by] = true

    for _, wish in ipairs(setup.build.echoes) do
      local echo = Echoes.Echo(wish.g, class)

      echoes[#echoes + 1] = echo and { echo.ids[echo.best], max(1, wish.n or 1) } or nil
    end

    Add({ key = "setup" .. setup.by, source = "setup", name = setup.by, by = setup.by, torment = setup.torment, level = setup.level, prestige = setup.prestige, echoes = echoes, role =
      setup.build.role, setup = setup, build = function() return BN.Copy(setup.build) end })
  end

  -- what players of this addon share: a build is fetched once, and then it's known
  for _, offer in ipairs(BN.Share.List()) do
    local build = offer.class == class and BN.Share.Known(offer)

    if build then
      local echoes = {}

      told[offer.by] = true

      for _, wish in ipairs(build.echoes) do
        local echo = Echoes.Echo(wish.g, class)

        echoes[#echoes + 1] = echo and { echo.ids[echo.best], max(1, wish.n or 1) } or nil
      end

      Add({ key = "herd" .. offer.by .. ":" .. offer.number, source = "herd", name = offer.name, by = offer.by, echoes = echoes, role = offer.role, goal = offer.goal, build = function()
        return BN.Copy(build) end })
    elseif offer.class == class then
      trouble = BN.Share.Fetch(offer) or trouble
    end
  end

  local theirs, reading = BN.Api.Builds(class)

  trouble = reading or trouble

  for _, one in ipairs(theirs) do
    -- the day is only there for those that came with this addon
    if not one.day or not told[one.by] then
      Add({ key = format("api%s:%d", one.by, one.slot), source = "api", name = format("%s's build %d", one.by, one.slot), by = one.by, echoes = one.echoes, day = one.day, at = one.at, locked = one.locked })
    end
  end

  for _, one in ipairs(BN.EbonholdBuilds()) do
    if not one.own and one.class == class and not Know.Old(one) then
      local echoes = {}

      for _, echo in ipairs(one.echoes) do
        echoes[#echoes + 1] = not echo.avoid and { echo.spellId, echo.stacks or 1 } or nil
      end

      Add({ key = "game" .. (one.by or "?") .. ":" .. one.name, source = "game", name = one.name, by = one.by, echoes = echoes, build = function() return BN.FromEbonhold(one) end })
    end
  end

  return list, trouble
end

-- Ebonhold's own list says nothing about when a build was made. The website does, so the ones that it knows from before December are left out by a number
-- that's made from their author and name.
function Know.Old(one)
  local hash = 7

  local function Add(text)
    local count = 0

    for index = 1, #text do
      local byte = string.byte(lower(text), index)

      if byte >= 97 and byte <= 122 or byte >= 48 and byte <= 57 or byte >= 128 then
        hash, count = (hash * 31 + byte) % 2147483647, count + 1

        if count == 20 then
          return
        end
      end
    end
  end

  Add(one.by or "")
  hash = (hash * 31 + 47) % 2147483647
  Add(one.name or "")

  return BN.OLD_BUILDS ~= nil and BN.OLD_BUILDS[hash] and true or false
end

local function Has(text, words)
  for _, word in ipairs(words) do
    if string.find(text, word, 1, true) then
      return true
    end
  end

  return false
end

-- What a single Echo is good for, by the words that the game has for it: "push", "farm", "both", or nil when it doesn't say, or in another language
function Know.GoodFor(echo)
  echo.text = echo.text or BN.SpellText(echo.ids[echo.best])

  local text = lower(echo.text or "")
  local push, farm = text ~= "" and Has(text, WORDS[1]), text ~= "" and Has(text, WORDS[2])

  return push and farm and "both" or push and "push" or farm and "farm" or nil
end

-- how much of a build is made for pushing (1) or for farming (2), from 0 to 1
local function Fit(one, what)
  local hits, sum = 0, 0

  for group, count in pairs(one.groups) do
    local echo = Echoes.Echo(group, one.class)
    local weight = min(count, 5)

    if echo then
      echo.text = echo.text or BN.SpellText(echo.ids[echo.best])

      if echo.text ~= "" then
        echo.fit = echo.fit or {}

        -- the same text again and again, for every build that has it
        if not echo.fit[what] then
          local text = lower(echo.text)

          echo.fit[what] = Has(text, WORDS[what]) and 1 or Has(text, BOTH) and PART or 0
        end

        hits, sum = hits + weight * echo.fit[what], sum + weight
      end
    end
  end

  -- As long as the game hasn't told what they do it's somewhere in the middle. The same when hardly any of these words is in there, because then the game
  -- runs in another language.
  return sum > 0 and hits / sum >= 0.05 and max(0, min(1, (hits / sum - RANGE[1]) / (RANGE[2] - RANGE[1]))) or 0.5
end

local function Half(number)
  return max(1, floor(number * 2 + 0.5) / 2)
end

-- Two ratings from 1 to 10, and half a point counts, too: skulls for pushing (one.push) and ears of corn for farming (one.farm). one.moo is both together.
local function Rate(one, common, most, voices)
  local kinds, share, sum = 0, 0, 0

  for group, count in pairs(one.groups) do
    local weight = min(count, 5)

    kinds, share, sum = kinds + 1, share + (common[group] or 0) * weight, sum + weight
  end

  -- a list of wishes doesn't always say how many, so many different ones are as good as a full count
  local whole = min(1, max(one.all / RUN, kinds / KINDS))
  local usual = voices < VOICES and 0.7 or sum > 0 and most > 0 and min(1, share / sum / most) or 0
  local setup = one.setup
  -- likes on the website say something about both
  local said = one.source == "web" and SAID + (0.85 - SAID) * min(1, (one.likes or 0) / LIKED) or SAID
  local push = setup and max(BN.Feats.Push(setup.push), SAID * 0.6 + min(0.35, setup.torment / 60 + setup.prestige / 200)) or said
  local farm = setup and max(BN.Feats.Farm(setup.farm), SAID * 0.6 + min(0.2, setup.torment / 100)) or said

  one.usual, one.known = usual, voices >= VOICES
  one.push = Half(whole * (PUSH.proof * push + PUSH.usual * usual + PUSH.fit * Fit(one, 1)))
  one.farm = Half(whole * (FARM.proof * farm + FARM.usual * usual + FARM.fit * Fit(one, 2)))
  one.moo = Half((TWICE * one.push + one.farm) / (TWICE + 1))
  one.cost = Know.Cost(one.groups, one.class)
end

local function Compute(class, count)
  local list, reading = Collect(class)
  local voices, common, most, all = {}, {}, 0, 0

  -- what share of the builds has an Echo. Somebody with five of them still has only one voice.
  for _, one in ipairs(list) do
    voices[one.by or one.key] = (voices[one.by or one.key] or 0) + 1
  end

  for _, one in ipairs(list) do
    local voice = 1 / voices[one.by or one.key]

    Rest(0.1)
    all = all + voice

    for group in pairs(one.groups) do
      common[group] = (common[group] or 0) + voice
    end
  end

  for group, count in pairs(common) do
    common[group] = count / all
  end

  -- the highest share that a build of them reaches is as good as it gets
  for _, one in ipairs(list) do
    local share, sum = 0, 0

    Rest(0.1)

    for group, count in pairs(one.groups) do
      share, sum = share + common[group] * min(count, 5), sum + min(count, 5)
    end

    most = max(most, sum > 0 and share / sum or 0)
  end

  local good, low, poor = {}, {}, 0

  for _, one in ipairs(list) do
    Rest(1)
    Rate(one, common, most, all)

    if one.moo > POOR then
      good[#good + 1] = one
    else
      low[#low + 1], poor = one, poor + 1
    end
  end

  list = good

  table.sort(list, function(a, b)
    if a.moo ~= b.moo then
      return a.moo > b.moo
    elseif a.push ~= b.push then
      return a.push > b.push
    end

    return a.key < b.key
  end)
  made[class] = { at = GetTime(), list = list, common = common, most = most, voices = all, reading = reading, poor = poor, low = low, count = count }
end

local function Piece(class)
  local ok, problem = coroutine.resume(jobs[class])

  if not ok or coroutine.status(jobs[class]) == "dead" then
    jobs[class] = nil
  end

  if not ok then
    -- not again at once, or it would never end
    made[class] = made[class] or { list = {}, low = {}, common = {}, most = 0, voices = 0, poor = 0, count = #BN.EbonholdBuilds() }
    made[class].at = GetTime()
    geterrorhandler()(problem)
  end
end

local function Work(class)
  if jobs[class] then
    Piece(class)

    if jobs[class] then
      BN.After(0.03, function() Work(class) end)
    else
      BN.Changed()
    end
  end
end

local NONE = { list = {}, low = {}, common = {}, most = 0, voices = 0, poor = 0, count = 0 }

-- All builds of a class with a Moo rating above 4, the best first: { key, source, name, by, class, role, all = its Echoes, push, farm, moo = its ratings, cost =
-- what it takes to get it, build = a function that makes one of ours out of it, ... }. The second value: are there more on their way? whole: it has to be the
-- whole list, even if the game has to wait a moment for it.
function Know.List(class, whole)
  class = class or BN.class

  -- Ebonhold's own list comes when it wants, so a new one is a reason, too
  local now, count = made[class], #BN.EbonholdBuilds()

  if now and GetTime() - now.at < SOON and not now.reading and now.count == count then
    return now.list, false, now
  elseif not jobs[class] then
    jobs[class], load = coroutine.create(function() Compute(class, count) end), 0
    -- a short list is done with the first piece
    Piece(class)

    if jobs[class] then
      BN.After(0.03, function() Work(class) end)
    end
  end

  while whole and jobs[class] do
    Piece(class)
  end

  now = made[class] or NONE

  return now.list, jobs[class] ~= nil or now.reading, now
end

function Know.Forget()
  made = {}
end

-- in which order they show: { value, words }
Know.ORDERS = { { "moo", "Moo rating" }, { "push", "Pushing" }, { "farm", "Farming" }, { "hard", "Easy first" }, { "new", "Newest" }, { "torment", "Torment" }, { "gear", "Gear level" }, { "name", "By name" } }

-- Is the list of a class there, without the game having to wait for it? Asking for it starts the work.
function Know.Ready(class)
  local _, more, now = Know.List(class or BN.class)

  return now ~= NONE and not jobs[class or BN.class] and not (more and #now.list == 0 and GetTime() - now.at < 3)
end

-- The fresh start was in December, so everything from January on is later than that
local MONTHS = { Dec = 12, Jan = 13, Feb = 14, Mar = 15, Apr = 16, May = 17, Jun = 18, Jul = 19, Aug = 20, Sep = 21, Oct = 22, Nov = 23 }

-- from when it is, 0 when nobody knows
local function When(one)
  if one.setup and one.setup.at or one.at then
    return one.setup and one.setup.at or one.at
  end

  local month, day = match(one.day or "", "^(%a+) (%d+)")

  return MONTHS[month or ""] and (MONTHS[month] - 12) * 2635200 + (tonumber(day) - 1) * 86400 + 1796083200 or 0
end

-- what a build is worth in an order. More comes first.
local WORTH = {
  hard = function(one) return one.cost and -one.cost.hard or -99 end,
  new = When,
  torment = function(one) return one.setup and one.setup.torment or one.torment or 0 end,
  gear = function(one) return one.setup and one.setup.level or one.level or 0 end,
  prestige = function(one) return one.setup and one.setup.prestige or one.prestige or 0 end }

-- the same list in another order
function Know.Sorted(list, order)
  local sorted, worth = {}, {}

  for index, one in ipairs(list) do
    sorted[index] = one
    worth[one] = order ~= "name" and (WORTH[order] and WORTH[order](one) or one[order]) or 0
  end

  if order == "name" then
    table.sort(sorted, function(a, b)
      local one, two = lower(a.name or ""), lower(b.name or "")

      if one ~= two then
        return one < two
      end

      return a.key < b.key
    end)
  elseif order ~= "moo" or list[1] and list[1].loose then
    table.sort(sorted, function(a, b)
      if worth[a] ~= worth[b] then
        return worth[a] > worth[b]
      elseif (a.moo or 0) ~= (b.moo or 0) then
        return (a.moo or 0) > (b.moo or 0)
      end

      return a.key < b.key
    end)
  end

  return sorted
end

-- Everything that one can look for in a build, in small letters: its name, whose it is, class, role and talent tree, Echoes and affixes
local function Words(one)
  if not one.words then
    local build = one.setup and one.setup.build
    local role = one.role and BN.Role(one.role)
    local list = { one.name or "", one.by or "", BN.CLASSES[one.class] or "", BN.Tongue(BN.CLASSES[one.class] or ""), role and role[2] or "", role and BN.Tongue(role[2]) or "", one.note or "", build and
      BN.Talents.Main(build) or "" }

    for group in pairs(one.groups or {}) do
      local echo = Echoes.Echo(group, one.class)

      list[#list + 1] = echo and echo.name or nil
    end

    for _, family in ipairs(build and build.affixes or {}) do
      local affix = BN.Affix(family)

      list[#list + 1] = affix and affix.name or nil
    end

    one.words = lower(table.concat(list, "|"))
  end

  return one.words
end

-- Is it this player that somebody looks for? Then his builds show even when they're rated low.
function Know.By(by, text)
  text = strtrim(lower(text or ""))

  return #text >= 3 and by ~= nil and find(lower(by), text, 1, true) ~= nil
end

-- "Jan 02", the day when its player has told it, or nil when nobody knows
function Know.Day(one)
  local at = one.setup and one.setup.at or one.at

  return at and at > 0 and date("%b %d", at) or one.day
end

-- are all of these words in there?
function Know.Matches(one, text)
  for word in gmatch(lower(text or ""), "%S+") do
    if not find(Words(one), word, 1, true) then
      return false
    end
  end

  return true
end

-- Somebody's setup as an entry like those of the list. Its ratings take a moment, so they only come with rate.
function Know.Entry(setup, rate)
  local one = setup.entry

  if not one then
    one = { key = "setup" .. (setup.by or "?"), source = "setup", name = setup.by or "?", by = setup.by, class = setup.build.class, role = setup.build.role, setup = setup, groups = {}, all = 0, loose = true }

    for _, wish in ipairs(setup.build.echoes) do
      one.groups[wish.g] = max(1, wish.n or 1)
      one.all = one.all + one.groups[wish.g]
    end

    setup.entry = one
  end

  if rate and not one.moo then
    local rated = Know.Of(setup.build)

    for _, name in ipairs({ "push", "farm", "moo", "cost", "usual", "known" }) do
      one[name] = rated and rated[name] or one[name]
    end

    one.moo = one.moo or 0
  end

  return one
end

-- Where the parts of a build are from that its player hasn't told: build.from = { echoes = words, talents = words, affixes = words, stats = words }. The tabs show them.
local function From(build)
  build.from = type(build.from) == "table" and build.from or {}

  return build.from
end

-- The talents and glyphs of a player go into a build: his own, when they have been heard. Without them it gets the talents that most of the class with that role have, and says so, and no glyphs.
local function Dress(build, said)
  local from = From(build)

  if said and said.talents then
    build.talents, from.talents = said.talents, BN.REAL
  end

  if not build.talents then
    local usual = BN.Heard.Usual(build.class, BN.Api.Role(build.role))

    if usual then
      build.talents = usual.talents
      from.talents = usual.n > 1 and format("Not known. The most used ones for this role: %d of %d have these.", usual.n, usual.of) or usual.of > 1 and
        format("Not known. The closest to what %d others of this role have.", usual.of) or "Not known. These are from another player of this role."
    end
  end

  if said and said.glyphs then
    build.glyphs, from.glyphs = said.glyphs, BN.REAL
  end
end

-- Top Leaderboard Builds: the ten highest ranked players of a class. The website shows what they wear and their stats, and nothing of their Echoes, affixes or talents. When one of
-- them has shared a build somewhere else, that one's Echoes go with it. When he has told his talents, those are real, and so are his affixes when somebody has looked at him.
local leaders = {}

local function LeaderGear(text)
  local gear, at = {}, 0

  for piece in gmatch(text .. ".", "([^%.]*)%.") do
    local number, millions, enchant = match(piece, "^(%w+)_?(%d*)%-?(%w*)$")

    at = at + 1

    if number and BN.LEADERS_PLACES[at] then
      gear[BN.LEADERS_PLACES[at]] = { tonumber(number, 36) + (millions ~= "" and tonumber(millions) or 4) * 1000000, enchant ~= "" and BN.LEADERS_ENCHANTS[tonumber(enchant, 36) + 1] or 0 }
    end
  end

  return gear
end

local SHEET = { "crit", "haste", "hit", "exp", "arp", "vers", "mastery" }

-- { { rank, name, main = its main stat, level, points, first = in so many places, gear, class, order = his stats, the ones that he has most of first, values = stat -> "16.9%" }, ... }
function Know.Leaders(class)
  if not leaders[class] then
    leaders[class] = {}

    for place, one in ipairs(BN.LEADERS and BN.LEADERS[class] or {}) do
      local order, values = {}, {}

      for key in gmatch(one[9], "%a+") do
        order[#order + 1] = BN.Stat(key) and key or nil
      end

      for number in gmatch(one[10], "[%d%.]+") do
        values[#values + 1] = number
      end

      for index, key in ipairs(SHEET) do
        local number = tonumber(values[index]) or 0

        values[key], values[index] = number > 0 and (key == "exp" and format("%d", number) or format("%.1f%%", number)) or nil, nil
      end

      leaders[class][place] = { rank = one[8], name = one[1], main = one[2], level = one[4], points = one[5], first = one[6], gear = LeaderGear(one[7]), class = class, order = order, values =
        values }
    end
  end

  return leaders[class]
end

-- the build that somebody has shared himself, the best one of them, or nil
local function Shared(list, name)
  local theirs

  for _, build in ipairs(list) do
    if build.by and lower(build.by) == lower(name) and (not theirs or build.moo > theirs.moo) then
      theirs = build
    end
  end

  return theirs
end

-- are the Echoes of this one of the ten known?
function Know.IsShared(one)
  return Shared((Know.List(one.class)), one.name) ~= nil
end

-- which part of a build's Echoes talks of each stat: stat -> 0 to 1
local function Talks(one)
  if not one.talks then
    local sum = 0

    one.talks = {}

    for group, count in pairs(one.groups) do
      local echo = Echoes.Echo(group, one.class)
      local weight = min(count, 5)

      if echo then
        echo.text = echo.text or BN.SpellText(echo.ids[echo.best])

        if not echo.talks and echo.text ~= "" then
          echo.talks = {}

          for _, stat in ipairs(BN.STATS) do
            echo.talks[stat.key] = BN.TalksOf(echo.text, stat.key) or nil
          end
        end

        for key in pairs(echo.talks or {}) do
          one.talks[key] = (one.talks[key] or 0) + weight
        end

        sum = sum + weight
      end
    end

    for key, weight in pairs(one.talks) do
      one.talks[key] = weight / sum
    end
  end

  return one.talks
end

-- For the ones of the ten who haven't shared their Echoes: the real build of somebody else that goes best with their stats. Each of them gets another one, as long as there are enough.
local CLOSE = 60                        -- so many of the best builds are looked at for that
local LIKES = 2                         -- how much the stats count for it, compared to the rating
local pairings = {}                     -- class -> { list, by = name -> entry of the list }

local function Near(leader, list)
  local now = pairings[leader.class]

  if not now or now.list ~= list then
    local taken = {}

    now = { list = list, by = {} }
    pairings[leader.class] = now

    -- nobody gets the one of another one of the ten
    for _, one in ipairs(Know.Leaders(leader.class)) do
      for _, other in ipairs(list) do
        taken[other] = taken[other] or other.by ~= nil and lower(other.by) == lower(one.name) or nil
      end
    end

    for _, one in ipairs(Know.Leaders(leader.class)) do
      local best, most

      for index = 1, Shared(list, one.name) and 0 or min(CLOSE, #list) do
        local other = list[index]

        if not taken[other] and other.all >= ENOUGH and (other.role == "caster" or other.role == "healer") == (one.main == "int") then
          local talks, worth = Talks(other), other.moo / 10

          for place, key in ipairs(one.order) do
            worth = worth + LIKES * (talks[key] or 0) / place
          end

          if not most or worth > most then
            best, most = other, worth
          end
        end
      end

      if best then
        now.by[one.name], taken[best] = best, true
      end
    end
  end

  return now.by[leader.name]
end

-- The affixes for these stats: the ones that belong to the class alone, the ones that raise what counts most, and the ones that many players of the class
-- wear
local function Affixes(class, stats)
  local list, counts, picked = {}, {}, {}
  local share, players = BN.Live.Affixes(class)

  for _, affix in ipairs(BN.Affixes()) do
    if BN.AffixFits(affix, class) then
      local points = affix.classes ~= 0 and 3 or 0

      for place = 1, min(5, #stats) do
        points = points + (BN.TalksOf(affix.what, stats[place]) and 6 - place or 0)
      end

      points = points + (share[affix.family] or 0) * 8 * min(1, players / VOICES)

      list[#list + 1] = points > 0 and { affix, points } or nil
    end
  end

  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1].name < b[1].name
  end)

  for _, one in ipairs(list) do
    local sort = one[1].sort

    if (counts[sort] or 0) < (AFFIXES[sort] or 1) then
      counts[sort], picked[#picked + 1] = (counts[sort] or 0) + 1, one[1].family
    end
  end

  return picked
end

-- one of them as a build of ours, and whether the Echoes are really theirs
function Know.FromLeader(one)
  local list = Know.List(one.class, true)
  local theirs = Shared(list, one.name)
  local near = not theirs and Near(one, list) or nil
  local given = theirs or near
  local role = given and given.role or one.main == "int" and "caster" or one.class == "HUNTER" and "ranged" or "melee"
  local said = BN.Heard.Of(one.name, one.class, BN.Api.Role(role)) or not theirs and BN.Heard.Of(one.name, one.class) or nil
  local build = given and BN.Mend(given.build()) or Know.Make(one.class, role, one.order)
  local seen = BN.Live.Of(one.name, one.class)
  local from = {}

  -- only the gear and the stats are really theirs, and the name says so
  build.name, build.by, build.gear = format(theirs and "%s, number %d" or "Gear of %s, number %d", one.name, one.rank), theirs and one.name or nil, one.gear
  build.guess = not theirs and (said and said.talents and "talents" or "gear") or nil
  build.role, build.from = given and build.role or role, from
  build.stats, build.values, build.armor = BN.Copy(one.order), BN.Copy(one.values), nil
  build.macros = theirs and build.macros or nil

  for _, top in ipairs(BN.TOP_PLAYERS or {}) do
    if top.class == one.class and (top.main == one.main or not build.armor) then
      build.armor = (top.part or 0) >= ALONE and top.armor or nil
    end
  end

  from.echoes = near and format("Not public. These are from %s's build, it goes best with these stats.", near.by or "another player") or not theirs and
    "Not public. Put together from what others use, for these stats." or nil

  if seen and seen.affixes[1] then
    build.affixes, build.spots, from.affixes = BN.Copy(seen.affixes), seen.spots and BN.Copy(seen.spots), "Real: seen on this player's gear."
  elseif not theirs or #build.affixes == 0 then
    build.affixes, from.affixes = Affixes(one.class, one.order), "Not public. These go with the stats that this player has."
  end

  -- a real build that was only borrowed brings its own talents along
  if near and build.talents and not (said and said.talents) then
    from.talents = format("Not public. These are %s's, too.", near.by or "the other player")
  elseif not given then
    build.talents, build.glyphs = nil, nil
  end

  Dress(build, said)
  build.note = theirs and "Gear and stats from the armory, Echoes from a build that this player has shared." or format("Gear, enchants and stats from the armory. %s", from.echoes)

  return BN.Mend(build), theirs ~= nil
end

-- group -> how many of the builds of other classes have an Echo, from 0 to 1, among those with the same kind of role: weapons or spells
local general = {}

local function Theirs(class, role)
  local magic = role == "caster" or role == "healer"
  local key = class .. (magic and "1" or "2")

  if general[key] then
    return general[key]
  end

  local counts, all = {}, 0

  for _, one in ipairs(BN.COMMUNITY or {}) do
    local groups = one[2] ~= class and Count(Numbers(one[8]), one[6])
    local as = groups and RoleOf(groups, one[2])

    if as and (as == "caster" or as == "healer") == magic then
      all = all + 1

      for group in pairs(groups) do
        counts[group] = (counts[group] or 0) + 1
      end
    end
  end

  for group, count in pairs(counts) do
    counts[group] = count / all
  end

  general[key] = counts

  return counts
end

-- the role that most of the best players of a class have, by their main stat
local function Usual(class)
  local best

  for _, top in ipairs(BN.TOP_PLAYERS or {}) do
    best = top.class == class and (not best or top.count > best.count) and top or best
  end

  return best and (best.main == "int" and "caster" or class == "HUNTER" and "ranged" or "melee") or nil
end

-- Puts a build together for somebody who doesn't want to choose: the Echoes that most of the others have, first of all those that are easy to get,
-- filled up with Echoes for the role that need no tome. Stats, armor and gear are those of the highest ranked players of the class, talents the
-- most used ones, as far as somebody has told them. It says no glyphs, the tab shows what others have in. stats: go by these, and not by the ones of the best players.
-- farm: the one for a hero that only farms, see above. Builds that are good at it count more, and none of its Echoes needs a tome.
function Know.Make(class, role, stats, farm)
  class = class or BN.class

  local _, _, all = Know.List(class, true)
  local build = { name = farm and "Farm alt" or "Moophisto's pick", class = class, role = role, goal = farm and "farm" or "level", echoes = {}, never = {}, affixes = {}, stats = {} }
  local points, order, builds = {}, {}, 0

  build.role = role or Usual(class)
  BN.Mend(build)
  role = build.role

  local top = BN.Gear.Top(class, build)
  local wish = stats or top and top.order or {}
  local voices = all.voices or 0
  local others = Theirs(class, role)
  local mine, foreign = BN.Skills.Words(class, role)

  local weight = 0

  for _, one in ipairs(all.list) do
    -- how much this one has to say
    local says = farm and max(0.1, ((one.farm or 0) - 3.5) / 2) or 1

    builds, weight = builds + 1, weight + says

    -- a build for another role only counts a little
    for group, count in pairs(one.groups) do
      local now = points[group] or { 0, 0, 0 }

      points[group] = now
      now[1], now[2], now[3] = now[1] + (one.role == role and 1 or 0.25) * says, max(now[2], count), now[3] + 1
    end
  end

  for _, echo in ipairs(Echoes.All(class).list) do
    local now = points[echo.group]
    local ease = Ease(echo, class == BN.class)
    local worth = (now and now[1] / max(1, weight) * 10 or 0) + (Echoes.InFamily(echo, role) and 2 or 0) + echo.best * 0.4
    local share = others[echo.group] or 0

    -- with a few builds of the class these say more, and with none this is all that there is
    worth = worth + share * OTHERS / (1 + voices)
    echo.text = echo.text or BN.SpellText(echo.ids[echo.best])

    for place = 1, echo.text ~= "" and min(5, #wish) or 0 do
      worth = worth + (BN.TalksOf(echo.text, wish[place]) and (6 - place) * WEARS or 0)
    end

    local presses, elsewhere = 0, false

    for _, name in ipairs(mine) do
      presses = presses + (string.find(echo.text, name, 1, true) and 1 or 0)
    end

    for _, name in ipairs(presses == 0 and foreign or {}) do
      elsewhere = elsewhere or string.find(echo.text, name, 1, true) ~= nil
    end

    worth = worth + min(2, presses) * PRESSES - (elsewhere and 2 * PRESSES or 0)

    local quick = farm and QUICK[echo.group]

    if quick then
      worth = worth + quick[1]
      order[#order + 1] = { echo, worth, min(quick[2], echo.stacks) }
    elseif farm then
      -- somebody who farms doesn't want to look for tomes first
      if ease == 1 and (now or share > 0 or Echoes.InFamily(echo, role)) and SLOW[echo.group] ~= true then
        order[#order + 1] = { echo, worth - (SLOW[echo.group] or 0), now and now[2] > 1 and min(now[2], echo.stacks) or 0 }
      end
    -- what a few of them have even though its tome is rare stays on the list, further down
    elseif ease > 0 and (now or share > 0 or Echoes.InFamily(echo, role)) or now and now[3] > 1 then
      order[#order + 1] = { echo, worth * (ease == 1 and 1 or ease == 0.5 and 0.7 or 0.4), now and now[2] > 1 and min(now[2], echo.stacks) or 0 }
    end
  end

  table.sort(order, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1].name < b[1].name
  end)

  for index = 1, min(WISHES, #order) do
    build.echoes[index] = { g = order[index][1].group, n = order[index][3], q = 0 }
  end

  if farm and build.echoes[1] then
    build.echoes[1].k = true            -- the mark that it's locked before all others, see Locks.lua
  end

  if top then
    build.stats = BN.Copy(wish)
    build.armor = (top.part or 0) >= ALONE and top.armor or nil
  end

  build.affixes = Affixes(class, build.stats)
  build.guess = builds == 0 and "all" or nil

  if class == BN.class then
    for _, one in ipairs(BN.Api.Trees()) do
      if one.role == BN.Api.Role(role) and not build.talents then
        build.talents = one.talents
      end
    end
  end

  for _, setup in ipairs(BN.Setups.List(class)) do
    if setup.build.role == role then
      build.talents = build.talents or setup.build.talents
    end
  end

  build.note = format("%sEchoes without rare tomes%s.", builds > 0 and format("From %s of this class, ", BN.Plural(builds, "build")) or "A guess, because nobody of this class has shared a build yet: ", top and format(", gear and stats of %s", BN.Plural(
    top.count, "top player")) or "")

  if farm then
    build.note = "For a hero that farms: many small creatures quickly, and quickly on to the next ones. Lifeburn comes first and is locked for the next life. None of its Echoes needs a tome."
  end

  return BN.Mend(build), builds, top
end

-- The ratings of a build that isn't from the list, for example one of yours: like an entry of it, with push, farm, moo and cost
function Know.Of(build)
  local _, _, all = Know.List(build.class)
  local one = { key = "own", source = "own", class = build.class, groups = {}, all = 0 }

  for _, wish in ipairs(build.echoes) do
    one.groups[wish.g] = max(1, wish.n or 1)
    one.all = one.all + one.groups[wish.g]
  end

  if one.all == 0 then
    return nil
  end

  Rate(one, all and all.common or {}, all and all.most or 0, all and all.voices or 0)

  return one
end

-- Does this one stay off the lists of the others because its rating is too low? Returns the rating then.
function Know.Hidden(build)
  local one = Know.Of(build)

  return one and one.moo <= POOR and one.moo or nil
end

-- What fits the stats and armor of the top players into a build that somebody made of Echoes alone, and the talents. The tabs say that it wasn't in there.
function Know.Fill(build)
  local top, from = BN.Gear.Top(build.class, build), From(build)

  if top and #build.stats == 0 then
    build.stats, from.stats = BN.Copy(top.order), "None in this build. What the best of the class go for."
    build.armor = build.armor or (top.part or 0) >= ALONE and top.armor or nil
  end

  if #build.affixes == 0 then
    build.affixes = Affixes(build.class, build.stats)
    from.affixes = #build.affixes > 0 and "None in this build. These go with its stats." or nil
  end

  Dress(build)

  return build
end

-- The one for somebody without a build: the best of the others that's whole and easy enough, or else the one from above. Returns a build of ours, the
-- entry of the list or nil, and in words why.
function Know.Default(class)
  class = class or BN.class

  local best

  -- Among good ones the easier one wins, because it's for somebody who has just begun. One from the website needs some likes for that.
  for _, one in ipairs((Know.List(class, true))) do
    if (one.source ~= "web" or (one.likes or 0) >= LIKED) and one.all >= ENOUGH and one.moo >= GOOD and one.cost.hard <= SIMPLE and (not best or one.moo - one.cost.hard / 2 > best.moo - best.cost.hard / 2) then
      best = one
    end
  end

  if best then
    return Know.Fill(BN.Mend(best.build())), best, format("%s. To get it: %s", Know.Why(best), Know.CostWords(best.cost))
  end

  local build, builds, top = Know.Make(class)

  return build, nil, format("%s It takes the Echoes that %s, leaves out those with rare tomes%s.", builds == 0 and format("Nobody has shared a build for a %s yet, so this one is a guess.", lower(
    BN.CLASSES[class])) or format("Put together from %s for your class.", BN.Plural(builds, "build")), builds > 0 and "most of them have" or "players of other classes use, too, or that fit yours", top and format(", and goes by the stats of %s on the leaderboard", BN.Plural(top.count, "player")) or "")
end

-- the reasons for its ratings
function Know.Why(one)
  local parts = { format("%d of %d Echoes", one.all, RUN) }
  local setup = one.setup

  if one.known and one.usual >= 0.8 then
    parts[#parts + 1] = "with what most others use"
  end

  if (one.likes or 0) > 0 then
    parts[#parts + 1] = BN.Plural(one.likes, "like")
  end

  if setup and setup.push and setup.push.torment > 0 then
    parts[#parts + 1] = format("killed a %s on Torment %d with %d%% of the damage", setup.push.raid and "raid boss" or "boss", setup.push.torment, floor(setup.push.share * 100 + 0.5))
  elseif (one.torment or 0) > 0 then
    parts[#parts + 1] = "played on Torment " .. one.torment
  end

  if setup and setup.farm then
    parts[#parts + 1] = format("%d kills in ten minutes", setup.farm.kills)
  end

  return table.concat(parts, ", ")
end

-- "Moo rating 7.5: 8 skulls for pushing, 6.5 ears of corn for farming"
function Know.Words(one)
  return format("Moo rating %s of 10: %s skulls for pushing, %s ears of corn for farming", one.moo, one.push, one.farm)
end

-- asks somebody who begins with Moovelong without a build. run(): what comes after that
function Know.Offer()
  local build, one, why = Know.Default(BN.class)
  local name = one and BN.Speak("%s by %s", build.name, one.by or "?") or build.name

  BN.UI.Ask({ "nobuild", "You have no build yet", offer = true }, format("With a build I know which Echoes to take when you level up. My pick for you: %s%s|r%s\n\n%s\n\nYou can change it at any time on the page By the Tomes.", BN.UI.GOLD, name, one
    and format(", Moo rating %s of 10", one.moo) or "", why), "Take that one", function()
      BN.Follow(BN.AddBuild(build))
      BN.Say("You follow %s. %s", build.name, BN.opt.echoes and "I take its Echoes for you when you level up." or "The pointer says which Echo to pick.")
      BN.Macros.Came(build)
    end, "Let me choose", false, function()
      BN.OpenPage("tomes", "others")
    end, nil, { "I make my own", function() BN.MyOwn.Ask() end })
end
