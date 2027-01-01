-- Make your own build (Moophisto's order, December 30, 2026: "turns off auto rolling and lets people pick and learn themselves"). While it's on nothing is taken, rolled, banished, locked, learned or spent by itself. Each
-- card says what there is to know about it as soon as it lies on the table: who takes it, what it goes with, what it's good for. What you take is written down as a build of yours, and in your next life it can be picked for
-- you. The window and the words on Ebonhold's cards are in ViewMyOwn.lua.

local _, BN = ...

local Echoes, Know = BN.Echoes, BN.Know
local floor, max, min = math.floor, math.max, math.min
local concat, insert, remove, sort = table.concat, table.insert, table.remove, table.sort
local match = string.match

local VOICES = 5                        -- with fewer builds than that nobody can say how usual an Echo is
local MOST, MANY, FEW = 0.5, 0.25, 0.1  -- the parts of all builds from which on most, many or only a few of them have it
local BEST = 10                         -- so many at the top of the list are the best ones
local PAIR = { both = 4, part = 0.5, more = 1.25 } -- two Echoes go together when so many builds have both, when that's such a part of those with the one, and so much more often than otherwise
local ALIKE = { most = 8, least = 4, common = 3 } -- so many builds that are most like yours say what fits, if there are so many of them, and with so many Echoes in common
local STATS = 4                         -- so many of the stats that count most for your role
local SETTLE = 5                        -- seconds until an Echo that's gone is taken off the list
local ENOUGH = 8                        -- with so many Echoes they say what you play, when your talents don't
local ECHOES = 80                       -- more don't go into a build
local WEAK, STRONG = 3.5, 6             -- points of a card: below the one three others may well be better, and from the other on it's a good one

local MyOwn = {}

BN.MyOwn = MyOwn

local function State()
  return BN.me and type(BN.me.myown) == "table" and BN.me.myown or nil
end

-- which life it is: the moment in which it has begun
local function Stamp()
  return BN.me and type(BN.me.life) == "table" and BN.me.life.at or 0
end

-- the build that's being made, or nil
function MyOwn.Build()
  local state = State()

  return state and BN.BuildById(state.build) or nil
end

-- Do you pick everything yourself right now?
function MyOwn.On()
  local build = State() and MyOwn.Build()

  return build ~= nil and build == BN.Build()
end

-- What you play

local TREES = { WARRIOR = { "melee", "melee", "tank" }, PALADIN = { "healer", "tank", "melee" }, HUNTER = { "ranged", "ranged", "ranged" }, ROGUE = { "melee", "melee", "melee" }, PRIEST = { "healer", "healer", "caster" },
  DEATHKNIGHT = { "tank", "melee", "melee" }, SHAMAN = { "caster", "melee", "healer" }, MAGE = { "caster", "caster", "caster" }, WARLOCK = { "caster", "caster", "caster" }, DRUID = { "caster", "melee", "healer" } }

-- By your talents, or by your Echoes when there aren't enough of those yet. nil when neither says it.
function MyOwn.Role()
  local best, most = nil, 4

  for tab, sum in ipairs({ match(BN.Talents.Short(BN.Talents.Mine()) or "", "^(%d+)/(%d+)/(%d+)$") }) do
    if tonumber(sum) > most then
      best, most = tab, tonumber(sum)
    end
  end

  if best then
    return (TREES[BN.class] or {})[best]
  end

  return select(2, Echoes.Mine()) >= ENOUGH and Know.MyRole() or nil
end

-- the role of the build, and the stats that the best players with that role go for, as long as nobody has changed them by hand
local function Fill(state, build)
  local role = MyOwn.Role()

  if role and role ~= build.role and (not state.role or state.role == build.role) then
    build.role = role
  end

  state.role = build.role

  local own = concat(build.stats, ",")

  if own == "" or own == state.stats then
    local top = BN.Gear.Top(BN.class, { role = build.role, stats = {} })

    build.stats = BN.Copy(top and top.order or {})
    state.stats = concat(build.stats, ",")
  end
end

-- Writing it down

local lessAt                            -- since when something on the list isn't there any more

-- What you have goes onto the list, the better ones further up, because that's the order in which it picks them later. What you've moved by hand stays where it is.
local function Keep(state, build)
  local mine, all = Echoes.Mine()
  local level = UnitLevel("player") or 1

  -- while nothing is known, and between two lives, nothing is taken off
  if all == 0 or level < (state.level or 1) then
    lessAt = nil
    return
  end

  local grown = level > (state.level or 0)

  state.level = level

  local listed, changed, less = {}, false, false
  local late = lessAt and GetTime() - lessAt >= SETTLE

  for index = #build.echoes, 1, -1 do
    local wish = build.echoes[index]
    local count = mine[wish.g] and mine[wish.g].count or 0

    listed[wish.g] = true

    if count > wish.n then
      wish.n, changed = count, true
    elseif count < wish.n and late then
      changed = true

      if count == 0 then
        remove(build.echoes, index)
      else
        wish.n = count
      end
    elseif count < wish.n then
      less = true
    end
  end

  lessAt = less and (lessAt or GetTime()) or nil

  local fresh = {}

  for group, one in pairs(mine) do
    fresh[#fresh + 1] = not listed[group] and { group = group, best = one.best, count = one.count, kept = one.locked } or nil
  end

  sort(fresh, function(a, b)
    if a.best ~= b.best then
      return a.best > b.best
    elseif a.count ~= b.count then
      return a.count > b.count
    end

    return a.group < b.group
  end)

  for _, one in ipairs(fresh) do
    local place = #build.echoes + 1

    while place > 1 and (mine[build.echoes[place - 1].g] or { best = 0 }).best < one.best do
      place = place - 1
    end

    if #build.echoes < ECHOES then
      insert(build.echoes, place, { g = one.group, n = one.count, q = 0, k = one.kept and true or nil })
      changed = true
    end
  end

  if changed or grown then
    Fill(state, build)
  end

  if changed then
    BN.Touch(build)
  end
end

-- a name that no other build of yours has
local function Title()
  local name, number = BN.Tongue("My own build"), 1
  local taken = {}

  for _, build in ipairs(BN.db.builds) do
    taken[build.name] = true
  end

  while taken[number == 1 and name or name .. " " .. number] do
    number = number + 1
  end

  return number == 1 and name or name .. " " .. number
end

local function New()
  return BN.AddBuild({ name = Title(), class = BN.class, goal = "farm", echoes = {}, never = {}, affixes = {}, stats = {}, making = true })
end

-- your talents, glyphs, affixes and gear, as far as there are any right now
local function Wear(build)
  if UnitIsDeadOrGhost("player") then
    return
  end

  local now = BN.Wearing()

  for name, value in pairs(now) do
    if type(value) ~= "table" or next(value) then
      build[name] = value
    end
  end
end

-- From now on you pick yourself. In the same life it goes on with the build that was begun in it.
function MyOwn.Start()
  if MyOwn.On() then
    return MyOwn.Build()
  end

  local was, done = BN.Build(), type(BN.me.myowndone) == "table" and BN.me.myowndone or nil
  local build = done and done.life == Stamp() and BN.BuildById(done.build) or New()

  build.making = true
  BN.me.myown = { build = build.id, life = Stamp(), was = was and was ~= build and was.id or nil, last = done and done.build ~= build.id and done.build or nil }
  BN.me.myowndone, lessAt = nil, nil
  BN.StopSoon("echo")
  BN.Follow(build)
  Keep(State(), build)
  Fill(State(), build)
  BN.Say("You pick every Echo yourself from now on, and I write down what you take: %s. /bull own opens the window for it.", build.name)
  BN.Changed()

  return build
end

-- The end of it. pick: from now on the Echoes of this build are picked for you. Without that the build that you followed before counts again.
function MyOwn.Stop(pick, quiet)
  local state, build = State(), MyOwn.Build()

  if not state then
    return
  end

  if build then
    Wear(build)
    build.making = nil
  end

  BN.me.myown, BN.me.myowndone = nil, { build = state.build, life = state.life }
  lessAt = nil

  if pick then
    BN.opt.echoes = true
    BN.Say(build and "Your build is ready: %s. From now on I pick its Echoes for you." or "I pick for you again.", build and build.name)
  elseif not quiet then
    BN.Follow(state.was and BN.BuildById(state.was) or nil)
    BN.Say(build and "Your build stays in your list: %s. Everything is like before now." or "Everything is like before now.", build and build.name)
  end

  BN.Changed()
end

-- the tick "Take Echoes for me", wherever it is
function MyOwn.Take(on)
  if on then
    BN.PickAgain()
  end

  if on and MyOwn.On() then
    MyOwn.Stop(true)
  else
    BN.opt.echoes = on and true or false
  end

  BN.Changed()
end

-- are Echoes taken for you by a build that you follow?
function MyOwn.Takes()
  return BN.opt.echoes and not MyOwn.On()
end

-- the last build that you've made this way: in the life before this one, or the one before that
function MyOwn.Last()
  local state = State()

  return state and state.last and BN.BuildById(state.last) or nil
end

-- A life is over. Its build stays as it is, and the next one begins.
local function NextLife(state, build)
  if not build.echoes[1] then
    state.life, state.level = Stamp(), nil
    return
  end

  local fresh = New()

  build.making = nil
  state.last, state.build, state.life, state.level, state.role, state.stats, state.ask = build.id, fresh.id, Stamp(), nil, nil, nil, true
  lessAt = nil
  BN.Follow(fresh)
  BN.Changed()
end

-- once in a new life, when it's quiet: pick the last one for you now, or make another one?
local function AskAgain(state)
  local last = MyOwn.Last()

  if not last then
    state.ask = nil
  elseif not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") and not BN.Traveling() and not BN.UI.Asking() and not BN.GuideOpen() then
    state.ask = nil
    BN.UI.Ask({ "myownnext", "A new life, and your build is ready", offer = true }, BN.Speak("%s has %d Echoes from your last life. Shall I pick those for you this time? Or you pick yourself again, and it becomes a new build.",
      last.name, #last.echoes), "Pick it for me", function()
        local now = MyOwn.Build()

        MyOwn.Stop(false, true)

        -- nothing was picked for the new one yet, so nobody needs it
        if now and not now.echoes[1] then
          BN.me.myowndone = nil
          BN.DropBuild(now)
        end

        BN.opt.echoes = true
        BN.Follow(last)
        BN.Say("From now on I pick the Echoes of %s for you.", last.name)
      end, "I pick again")
  end
end

local wornAt = 0

local function Watch()
  local state = State()

  if not state then
    return
  end

  local build = MyOwn.Build()

  if not build then
    -- it has been deleted
    BN.me.myown = nil
    BN.Say("The build that you were making is gone, so it's over. Follow another one, or begin again with /bull own.")
    BN.Changed()
  elseif BN.Build() ~= build then
    local other = BN.Build()

    MyOwn.Stop(false, true)
    BN.Say(other and "You follow another build now, so I'm done with writing yours down. It stays in your list: %s." or "You don't follow your own build any more, so I'm done with writing it down. It stays in your list: %s.",
      build.name)
  elseif state.life == 0 then
    state.life = Stamp()
  elseif Stamp() ~= 0 and state.life ~= Stamp() then
    NextLife(state, build)
  else
    Keep(state, build)

    -- gear and talents don't change that often, and they're only read while you're alive
    if GetTime() - wornAt > 60 then
      wornAt = GetTime()
      Wear(build)
    end

    if state.ask then
      AskAgain(state)
    end
  end
end

-- What there is to know about a card

-- how many of the good builds of your class have it: { part, of, best, bestOf, yours = only those for your role count, part of all of them }
local function Usual(list, group, role)
  local all, hits, same, both, best = 0, 0, 0, 0, 0

  for index, one in ipairs(list) do
    local has = one.groups[group] and 1 or 0

    all, hits = all + 1, hits + has
    best = best + (index <= BEST and has or 0)

    if one.role == role then
      same, both = same + 1, both + has
    end
  end

  local yours = same >= VOICES

  return { part = yours and both / same or all > 0 and hits / all or 0, of = yours and same or all, best = best, bestOf = min(BEST, all), yours = yours, all = all > 0 and hits / all or 0 }
end

-- the one of yours that it goes with best: { echo, quality = the best one that you have of it, both, of }
local function Pair(list, group, mine, usual)
  local best, most

  for own in pairs(mine) do
    local of, both = 0, 0

    for _, one in ipairs(own ~= group and list or {}) do
      if one.groups[own] then
        of, both = of + 1, both + (one.groups[group] and 1 or 0)
      end
    end

    local part = of > 0 and both / of or 0

    if both >= PAIR.both and part >= PAIR.part and part >= usual * PAIR.more then
      -- five of five say less than thirty of thirty-three
      local sure = both / (of + 2)
      local points = sure * min(3, sure / max(usual, 0.05))

      if not most or points > most then
        best, most = { echo = Echoes.Echo(own), quality = mine[own].best, both = both, of = of }, points
      end
    end
  end

  return best and best.echo and best or nil
end

-- the builds that are most like what you have
local function Alike(list, mine)
  local count, near = 0, {}

  for _ in pairs(mine) do
    count = count + 1
  end

  for _, one in ipairs(count >= ALIKE.common and list or {}) do
    local common, size = 0, 0

    for group in pairs(one.groups) do
      common, size = common + (mine[group] and 1 or 0), size + 1
    end

    if common >= ALIKE.common then
      near[#near + 1] = { one = one, like = common / (count + size - common) }
    end
  end

  sort(near, function(a, b)
    if a.like ~= b.like then
      return a.like > b.like
    end

    return a.one.key < b.one.key
  end)

  for index = #near, ALIKE.most + 1, -1 do
    near[index] = nil
  end

  return #near >= ALIKE.least and near or {}
end

local function Among(near, group)
  local hits = 0

  for _, one in ipairs(near) do
    hits = hits + (one.one.groups[group] and 1 or 0)
  end

  return hits
end

-- How much of your damage an Echo that you have has done, in percent, since the meter was cleared the last time. nil when nobody knows it.
local function Does(echo)
  local fight = BN.Meter.All()
  local me = fight and fight.people and fight.people[UnitGUID("player")]

  if not me or (me.damage or 0) <= 0 then
    return nil
  end

  for _, part in ipairs((BN.Meter.Parts(me, "damage"))) do
    if part.kind == "echo" and part.name == echo.name then
      return floor(part.share * 100 + 0.5)
    end
  end
end

-- for which role an Echo is made: "yours", the key of another one, or nil when it's for everybody
local function For(echo, role)
  local other

  for _, one in ipairs(BN.ROLES) do
    if Echoes.InFamily(echo, one[1]) then
      if one[1] == role then
        return "yours"
      end

      other = other or one[1]
    end
  end

  return other
end

-- is this the choice at level 10 that decides the specialization?
local function Path()
  local spec = BN.Part("Perks", "currentSpecDraw")

  return type(spec) == "table" and spec.chosen == 0
end

local GOLD, GREEN, WHITE, GRAY, RED = { 1, 0.83, 0.4 }, { 0.56, 0.88, 0.6 }, { 0.88, 0.86, 0.92 }, { 0.62, 0.6, 0.66 }, { 0.93, 0.4, 0.35 }
local OTHER = { melee = "More for melee", ranged = "More for ranged", caster = "More for casters", healer = "More for healers", tank = "More for tanks" }
local MADE = { melee = "It's made for those who fight up close.", ranged = "It's made for those who shoot from far away.", caster = "It's made for casters.", healer = "It's made for healers.", tank = "It's made for tanks." }
local GOOD = { farm = "It's good against many at once, so it helps you farm.", push = "It's good in long fights and against bosses, so it helps you push.",
  both = "It's good against one and against many." }

-- one word for a card, a few why, its color, and which of the sentences below says the same: that one comes first
local function Verdict(one)
  local usual = one.usual
  local percent = floor(usual.part * 100 + 0.5)
  local known = usual.of >= VOICES

  if one.never then
    return "Never", "on your never list", RED, "never"
  elseif one.full then
    return "Full", "you can't have more of it", GRAY, "full"
  elseif one.path then
    return "Your path", "it decides your specialization", GOLD, "path"
  elseif one.pair then
    return "Fits what you have", BN.Speak("with %s in %d of %d builds", one.pair.echo.name, one.pair.both, one.pair.of), GOLD, "pair"
  elseif one.alike and one.alike.hits * 2 >= one.alike.of then
    return "Fits what you have", BN.Speak("in %d of %d builds like yours", one.alike.hits, one.alike.of), GOLD, "alike"
  elseif known and usual.part >= MOST then
    return "Most take it", BN.Speak("in %d%% of the builds", percent), GOLD, "usual"
  elseif one.made and one.made ~= "yours" then
    return OTHER[one.made], known and BN.Speak("in %d%% of the builds", percent) or "it's made for another role", GRAY, "made"
  elseif known and usual.part >= MANY then
    return "Many take it", BN.Speak("in %d%% of the builds", percent), GREEN, "usual"
  elseif one.last then
    return "You had it last time", BN.Speak("%d of it in your last build", one.last), GREEN, "last"
  elseif one.stats[1] then
    return "Good for your role", BN.Speak("it gives %s", BN.Tongue(one.stats[1])), GREEN, "stats"
  elseif one.made == "yours" then
    return "Good for your role", "it's made for it", GREEN, "made"
  elseif known and usual.part < FEW then
    return "Few take it", percent > 0 and BN.Speak("in %d%% of the builds", percent) or "in none of the builds", WHITE, "usual"
  end

  return "Up to you", known and BN.Speak("in %d%% of the builds", percent) or "nobody has told me about it", WHITE, "usual"
end

local QUALITIES = { [0] = "white", "green", "blue", "purple" }

-- everything about it in whole sentences: first the one that its label comes from, then what helps most
local function Lines(one, because)
  local list, first, usual, echo = {}, nil, one.usual, one.echo

  local function Add(kind, text, ...)
    if not text then
      return
    elseif kind == because and not first then
      first = BN.Speak(text, ...)
    else
      list[#list + 1] = BN.Speak(text, ...)
    end
  end

  if one.never then
    Add("never", "It's on your never list.")
  end

  if one.full then
    Add("full", "You have all of it that you can have: %d.", one.most)
  end

  if one.path then
    Add("path", "It's your path for this run: every ten levels you choose one of three strong Echoes that belong to it.")
  end

  local function Like()
    if one.alike and one.alike.hits > 0 then
      Add("alike", "%d of the %d builds that are most like yours have it.", one.alike.hits, one.alike.of)
    end
  end

  if one.pair then
    Add("pair", "It goes with %s: %d of the %d builds with that one have both.", Echoes.Color(one.pair.echo.name, one.pair.quality), one.pair.both, one.pair.of)
  else
    Like()
  end

  if usual.of >= VOICES then
    local percent = floor(usual.part * 100 + 0.5)

    if percent == 0 then
      Add("usual", "None of the %d builds that I know for your class has it. That doesn't make it a bad one.", usual.of)
    else
      Add("usual", usual.yours and "%d%% of the %d builds for your class and role have it." or "%d%% of the %d builds for your class have it.", percent, usual.of)
      Add("best", "%d of the %d best ones have it.", usual.best, usual.bestOf)
    end
  end

  if one.made then
    Add("made", one.made == "yours" and "It's made for your role." or MADE[one.made])
  end

  if one.stats[1] then
    local names = {}

    for index, name in ipairs(one.stats) do
      names[index] = BN.Tongue(name)
    end

    Add("stats", "It gives %s, and that counts for your role.", concat(names, ", "))
  end

  if one.good then
    Add("good", GOOD[one.good])
  end

  if one.pair then
    Like()
  end

  if one.does then
    Add("does", "What you have of it has done %d%% of your damage.", one.does)
  end

  if not one.full and one.have > 0 then
    Add("have", "You have %d of it, and up to %d stack.", one.have, one.most)
  elseif not one.full and one.most > 1 then
    Add("have", "Up to %d of it stack, so it can grow.", one.most)
  end

  if one.last then
    Add("last", "You had %d of it in your last build.", one.last)
  end

  local better = {}

  for quality = one.quality + 1, 3 do
    better[#better + 1] = echo and echo.ids[quality] and BN.Tongue(QUALITIES[quality]) or nil
  end

  if better[1] then
    Add("better", "It also comes in %s. A better one can still come, or orbs raise it later.", concat(better, BN.Tongue(" and ")))
  end

  if echo and echo.tome then
    Add("tome", "It only comes because its tome is learned.")
  end

  if first then
    table.insert(list, 1, first)
  end

  return list
end

local function Points(one)
  local usual = one.usual
  local points = one.quality * 1.5 + (usual.of >= VOICES and usual.part * 8 or 0) + (one.pair and 4 * one.pair.both / one.pair.of or 0) + (one.alike and 5 * one.alike.hits / one.alike.of or 0)

  points = points + (one.made == "yours" and 2 or one.made and -4 or 0) + min(2, #one.stats) + (one.last and 2 or 0) + (one.have > 0 and 1 or 0)

  return one.never and points - 100 or one.full and points - 50 or points
end

local face, table_                      -- the cards for which it has been worked out, as a text, and what came of it

-- Every card on the table with what there is to know about it, or nil when there's none: { { index, card, id, echo, name, quality, have, most, full, never, path, usual, pair, alike, made, stats, good, does, last, word, why,
-- red, green, blue, lines, points }, ... }
function MyOwn.Table(cards)
  cards = cards or Echoes.Choice()

  if not cards then
    face, table_ = nil, nil
    return nil
  end

  local build = BN.Build()
  local mine, all = Echoes.Mine()
  local list, reading = Know.List(BN.class)
  local own = MyOwn.On()
  local role = own and build.role or MyOwn.Role() or build and build.role or nil
  local parts = { all, #list, reading and 1 or 0, role or "", own and 1 or 0, build and #build.never or 0, build and build.id or 0 }

  for _, card in ipairs(cards) do
    parts[#parts + 1] = tostring(card.spellId) .. ":" .. tostring(card.quality) .. (card.isFrozen and "f" or "")
  end

  local now = concat(parts, ",")

  if table_ and now == face then
    return table_
  end

  local top = BN.Gear.Top(BN.class, { role = role, stats = {} })
  local order = own and build.stats or top and top.order or {}
  local near, last, path = Alike(list, mine), MyOwn.Last(), Path()

  face, table_ = now, {}

  for index, card in ipairs(cards) do
    local id = card.spellId
    local group = Echoes.Group(id)
    local echo = group and Echoes.Echo(group)
    local quality = card.quality or Echoes.Quality(id)
    local one = { index = index, card = card, id = id, group = group, echo = echo, quality = quality, name = GetSpellInfo(id) or echo and echo.name or "?", have = group and mine[group] and mine[group].count or 0,
      most = echo and echo.stacks or 1, path = path, stats = {} }

    one.full = one.have >= one.most
    one.usual = Usual(list, group or 0, role)
    one.pair = group and Pair(list, group, mine, one.usual.all)
    one.alike = near[1] and { hits = Among(near, group or 0), of = #near } or nil
    one.made = echo and For(echo, role)
    one.good = echo and Know.GoodFor(echo)
    one.does = echo and one.have > 0 and Does(echo) or nil

    for _, never in ipairs(build and build.never or {}) do
      one.never = one.never or never == group
    end

    for _, wish in ipairs(last and last.echoes or {}) do
      one.last = wish.g == group and max(1, wish.n or 1) or one.last
    end

    local text = BN.SpellText(id)

    for place = 1, text ~= "" and min(STATS, #order) or 0 do
      if BN.Stat(order[place]) and BN.TalksOf(text, order[place]) then
        one.stats[#one.stats + 1] = BN.Stat(order[place]).name
      end
    end

    local color, because

    one.word, one.why, color, because = Verdict(one)
    one.red, one.green, one.blue = color[1], color[2], color[3]
    one.points, one.lines = Points(one), Lines(one, because)
    table_[index] = one
  end

  return table_
end

-- Which one Moophisto would take, and why. It only says it when somebody asks. Returns the card or nil, and the words.
function MyOwn.Advice(list)
  local best

  for _, one in ipairs(list or {}) do
    best = (not best or one.points > best.points) and one or best
  end

  if not best then
    return nil, ""
  end

  local rolls = Echoes.Tools()

  if best.points < WEAK and rolls > 0 and not Echoes.OrbOffer() and not best.path then
    return nil, BN.Speak("None of them is great for you. I'd roll again, you have %s left.", BN.Tongue(BN.Plural(rolls, "reroll")))
  end

  return best, BN.Speak("I'd take %s.", Echoes.Color(best.name, best.quality)) .. " " .. (best.lines[1] or BN.Tongue("It's the best of them for you."))
end

-- is there a good one among them? For the dice.
function MyOwn.Lucky(cards)
  local best = MyOwn.Advice(MyOwn.Table(cards))

  return best and best.points >= STRONG and best.card or nil
end

-- What goes well with what you have, isn't full, and can still come: { { echo, why }, ... }, the best first
function MyOwn.Next(most)
  local list = Know.List(BN.class)
  local mine, build, level = Echoes.Mine(), BN.Build(), UnitLevel("player")
  local near = Alike(list, mine)
  local never, points, order = {}, {}, {}

  for _, group in ipairs(build and build.never or {}) do
    never[group] = true
  end

  for _, one in ipairs(near) do
    for group in pairs(one.one.groups) do
      points[group] = (points[group] or 0) + 1
    end
  end

  local usual = {}

  for _, one in ipairs(list) do
    if not build or near[1] or one.role == build.role then
      for group in pairs(one.groups) do
        usual[group] = (usual[group] or 0) + 1
      end
    end
  end

  for group, count in pairs(near[1] and points or usual) do
    local echo = Echoes.Echo(group)

    if echo and not never[group] and echo.level <= level and (mine[group] and mine[group].count or 0) < echo.stacks and count > 1 and Echoes.Unlocked(echo) then
      order[#order + 1] = { echo = echo, count = count, usual = usual[group] or 0, have = mine[group] and mine[group].count or 0 }
    end
  end

  sort(order, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    elseif a.usual ~= b.usual then
      return a.usual > b.usual
    end

    return a.echo.name < b.echo.name
  end)

  for index = #order, 1, -1 do
    if index > most then
      order[index] = nil
    else
      local one = order[index]

      one.why = near[1] and BN.Speak("%d of the %d builds that are most like yours have it.", one.count, #near) or BN.Speak("%d of the %d builds for your class have it.", one.usual, #list)
    end
  end

  return order
end

BN.Start(function()
  BN.Every(0.5, function() BN.Safe(Watch) end)
end)
