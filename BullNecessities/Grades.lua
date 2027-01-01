-- Better grades. An Echo for stats comes in up to three qualities, white, green and blue, and each of them is an Echo of its own. This makes what you have of your build better with Orbs of Lost
-- Memories, in two ways. The draw takes a stack away, and then every orb brings three new cards, until a better one of the same Echo lies there. That's cheap most of the time, and a gamble: Swap.lua
-- does it. The upgrade costs 250 orbs to green and 500 to blue, and nothing can go wrong: that one is in here. Neither of them begins without your Yes, and the question says what both cost and what
-- one can lose. The window for it is in ViewGrades.lua.

local _, BN = ...

local Echoes, Swap = BN.Echoes, BN.Swap
local format, lower, max = string.format, string.lower, math.max

-- Out of 100 cards that orbs bring at level 80 so many are white, green, blue and purple. That was counted on 1,371 cards that players really got. Within a quality all Echoes that can come for you
-- come about equally often, so it also counts how many of those there are.
local SHARE = { [0] = 35.8, 42.5, 15.1, 6.6 }
local CARDS = 3                         -- on the table at once
local FRESH = 10                        -- seconds that it's good to know what can come for you
local QUICK = 0.8                       -- seconds for each step when there's a bar that says what it is, and has a No, see Swap.Swift
local LATE = 8                          -- seconds without an answer, and it ends
local ASK = 2                           -- seconds until it asks the server for the new list of what you have

local Grades = {}

BN.Grades = Grades

local run                               -- the upgrades that are going on: { list, at, done, used = orbs, up = the step that the server hasn't answered yet, asked = when that was, before = stacks }
local last                              -- how it ended the last time, also after drawing: { text, good, at }

-- What could be better: a row for each Echo of the build and each quality that you have of it and that isn't its best one, in the order of the build:
-- { id, group, echo, name, icon, quality, count, place, kept = all of them are locked for your next life, so the server doesn't change them, safe = why it's protected, see Guard.lua }. extra: this Echo, too, although it isn't in the build.
function Grades.Rows(build, extra)
  local mine, list, seen = Echoes.Mine(), {}, {}

  local function Add(group, place)
    local echo, have = Echoes.Echo(group), mine[group]

    if seen[group] or not echo or not have then
      return
    end

    seen[group] = true

    for id, count in pairs(have.ids) do
      local quality, free = Echoes.Quality(id), Echoes.Free(have, id)

      if quality < echo.best then
        list[#list + 1] = { id = id, group = group, echo = echo, name = echo.name, icon = echo.icon, quality = quality, count = free > 0 and free or count, place = place, kept = free < 1, safe = BN.Guard.Why(group, quality) }
      end
    end
  end

  if extra then
    Add(extra, BN.HasEcho(build or { echoes = {} }, extra) or 0)
  end

  for place, wish in ipairs(build and build.class == BN.class and build.echoes or {}) do
    Add(wish.g, place)
  end

  table.sort(list, function(a, b)
    if a.place ~= b.place then
      return a.place < b.place
    end

    return a.quality < b.quality
  end)

  return list
end

-- how many stacks that is. open: without the protected ones
function Grades.Count(rows, open)
  local count = 0

  for _, row in ipairs(rows) do
    count = count + ((row.kept or open and row.safe) and 0 or row.count)
  end

  return count
end

-- So many stacks out of these rows, one entry for each: { id, group, name, quality, hand }. hand: you've picked the row yourself. Without that the protected ones are left out. The poorest ones go first, because those get better most easily, and then it's the order of the build.
function Grades.Pick(rows, count, hand)
  local list, sorted = {}, {}

  for index, row in ipairs(rows) do
    sorted[index] = row
  end

  table.sort(sorted, function(a, b)
    if a.quality ~= b.quality then
      return a.quality < b.quality
    end

    return a.place < b.place
  end)

  for _, row in ipairs(sorted) do
    for _ = 1, (row.kept or row.safe and not hand) and 0 or row.count do
      if #list < count then
        list[#list + 1] = { id = row.id, group = row.group, name = row.name, quality = row.quality, hand = hand }
      end
    end
  end

  return list
end

-- the quality that a stack goes up to: its next one, or its best one
function Grades.Goal(one, top)
  local echo = Echoes.Echo(one.group)
  local best = echo and echo.best or one.quality

  if top then
    -- as far as Ebonhold sells it
    while best > one.quality and not Echoes.Price(best) do
      best = best - 1
    end

    return best
  end

  return one.quality + 1
end

-- what it costs to bring one stack there for sure, or nil when Ebonhold doesn't sell that
function Grades.Price(from, to)
  local sum = 0

  for quality = from + 1, to do
    local cost = Echoes.Price(quality)

    if not cost then
      return nil
    end

    sum = sum + cost
  end

  return sum
end

-- The sum for these stacks, and for how many of them so many orbs are enough: they go one after the other
function Grades.Sum(list, top, orbs)
  local sum, enough, paid = 0, 0, 0

  for index, one in ipairs(list) do
    local cost = Grades.Price(one.quality, Grades.Goal(one, top))

    if not cost then
      return nil, 0, 0
    end

    sum = sum + cost

    if sum <= orbs and enough == index - 1 then
      enough, paid = index, sum
    end
  end

  return sum, enough, paid
end

-- Luck

local pool                              -- { at, ids = { number of a spell -> true }, [quality] = how many of them }

-- What orbs can bring you right now: every Echo of your class in each of its qualities. Not without its tome, its talent or your level, not when it's banished, and not when you can't have more of it.
local function Pool()
  if pool and GetTime() - pool.at < FRESH then
    return pool
  end

  local source, mine, level, banished = BN.Part("PerkDatabase") or {}, Echoes.Mine(), UnitLevel("player"), {}

  for _, one in ipairs(BN.Lives.Banished()) do
    banished[Echoes.Group(one.id) or 0] = true
  end

  pool = { at = GetTime(), ids = {}, [0] = 0, 0, 0, 0, 0 }

  for _, echo in ipairs(Echoes.All().list) do
    local open, have = echo.tome and Echoes.Unlocked(echo), mine[echo.group]

    for quality, id in pairs(banished[echo.group] and {} or echo.ids) do
      local one = source[id] or {}
      local spell = tonumber(one.requiredSpell) or 0
      local shut = one.isTome and not open or not one.isTome and spell > 0 and IsSpellKnown and not IsSpellKnown(spell)

      if not shut and (one.minLevel or 1) <= level and (have and have.ids[id] or 0) < (one.maxStack or 1) then
        pool.ids[id], pool[quality] = true, (pool[quality] or 0) + 1
      end
    end
  end

  return pool
end

-- can a better one come at all? Not when it's banished, for example.
function Grades.Comes(one)
  local can = Pool()

  for quality, id in pairs((Echoes.Echo(one.group) or {}).ids or {}) do
    if quality > one.quality and can.ids[id] then
      return true
    end
  end

  return false
end

-- Adds up how likely it is that one card is one of those that you want. Add(echo, above) takes one in with every quality above that one. The second is what comes of it: the chance of one draw of three.
local function Cards()
  local can = Pool()
  local all, card = 0, 0

  for quality, share in pairs(SHARE) do
    all = all + (can[quality] > 0 and share or 0)
  end

  return function(echo, above)
    for quality, id in pairs(echo and echo.ids or {}) do
      if quality > above and can.ids[id] and SHARE[quality] then
        card = card + SHARE[quality] / all / can[quality]
      end
    end
  end, function()
    return 1 - (1 - card) ^ CARDS
  end
end

-- How likely it is that one draw of three has something better than this stack, from 0 to 1. nil when nobody knows: below level 80 the cards may be others. any: another Echo of the build is fine,
-- too, see Swap.Hunt.
function Grades.Chance(one, build, any)
  if UnitLevel("player") < Swap.TOP then
    return nil
  end

  local Add, Sum = Cards()

  Add(Echoes.Echo(one.group), one.quality)

  if any and build then
    local mine = Echoes.Mine()

    for _, wish in ipairs(build.echoes) do
      if wish.g ~= one.group and Echoes.Have(mine, wish) < Echoes.Asked(wish, build.class) then
        Add(Echoes.Echo(wish.g), max(mine[wish.g] and one.quality or -1, (wish.q or 0) - 1))
      end
    end
  end

  return Sum()
end

-- the same for one of these: { { g = group, q = its least quality }, ... }
function Grades.Odds(wishes)
  if UnitLevel("player") < Swap.TOP or not wishes[1] then
    return nil
  end

  local Add, Sum = Cards()

  for _, wish in ipairs(wishes) do
    Add(Echoes.Echo(wish.g), (wish.q or 0) - 1)
  end

  return Sum()
end

-- the same for so many draws
function Grades.Luck(chance, draws)
  return 1 - (1 - chance) ^ draws
end

-- Upgrading

function Grades.On()
  return run ~= nil
end

function Grades.State()
  return run
end

-- how the last one ended, for the window. text: of Swap.lua, too
function Grades.Last(text, good)
  if text then
    last = { text = text, good = good, at = GetTime() }
    BN.Changed()
  end

  return last
end

-- why: why it doesn't go on, or nil when everything is done
local function Finish(why)
  local one = run

  run = nil
  BN.StopSoon("grade")

  if one.used > 0 then
    local text = #one.names == 1 and BN.Speak("%s for %d orbs.", one.names[1], one.used) or BN.Speak("%d steps up for %d orbs: %s.", #one.names, one.used, table.concat(one.names, ", ", 1, math.min(6, #one.names)))

    Grades.Last(text, true)
    BN.Say(text)
    BN.Cheer()
  end

  if why then
    Grades.Last(why, false)
    BN.Say(why)
  end

  BN.Changed()
end

function Grades.Stop()
  if run then
    Finish("I've stopped.")
  end
end

-- why it can't begin, or nil
function Grades.Blocked()
  return type(BN.Part("OrbService", "ConfirmUpgrade")) ~= "function" and "This version of Ebonhold has no upgrades yet." or (run or Swap.On()) and "Something else is still going on with your orbs." or
    Echoes.Choice() and "First make the choice that's on the table." or nil
end

-- Upgrades these stacks for sure, one after the other: each of them to its next quality, or with top to its best one
function Grades.Start(list, top)
  local why = Grades.Blocked()

  if why or not list[1] then
    BN.Say(why or "There's nothing that could be better.")
    return false
  end

  run = { list = {}, at = 1, used = 0, names = {} }

  for index, one in ipairs(list) do
    run.list[index] = { id = one.id, group = one.group, name = one.name, quality = one.quality, goal = Grades.Goal(one, top) }
  end

  BN.Changed()

  return true
end

local function Stacks(one, id)
  local have = Echoes.Mine()[one.group]

  return have and have.ids[id] or 0
end

local function Upgrade()
  local one = run and run.list[run.at]
  local up = one and Echoes.NextUp(one.id)

  if not up then
    return
  end

  local before = Stacks(one, up.id)
  local ok, paid = Echoes.Raise(one.id)

  if ok then
    run.up, run.paid, run.asked, run.before, run.looked, run.last = up, paid, GetTime(), before, nil, GetTime()
  else
    Finish(paid)
  end
end

-- the server has done it
local function Done(one)
  local up = run.up

  one.id, one.quality = up.id, up.quality
  run.used = run.used + run.paid
  run.names[#run.names + 1] = BN.Speak("%s is %s now", one.name, Echoes.Color(BN.Tongue(BN.QUALITY[up.quality]), up.quality))
  run.up, run.asked = nil, nil
  BN.Got.Better(up.id, one.name, up.quality, run.paid)

  if run.paid ~= up.cost then
    return Finish(BN.Speak("Ebonhold took %d orbs for that and not %d. I've stopped, and from now on I say the new price.", run.paid, up.cost))
  elseif one.quality >= one.goal then
    run.at = run.at + 1
  end

  BN.Changed()
end

local function Work()
  local one = run.list[run.at]

  if not one then
    return Finish()
  elseif run.asked then
    if Stacks(one, run.up.id) > run.before then
      Done(one)
    elseif GetTime() - run.asked > LATE and not BN.Traveling() then
      Finish(BN.Speak("The server hasn't upgraded %s, so I've stopped. Look at how many orbs you have before you try it again.", one.name))
    elseif GetTime() - run.asked > ASK and not run.looked then
      run.looked = true
      BN.Call(BN.Part("PerkService", "RequestGrantedPerks"))
    end

    return
  elseif Echoes.Choice() or BN.HasSoon("grade") then
    return
  end

  local up = Echoes.Free(Echoes.Mine()[one.group], one.id) > 0 and Echoes.NextUp(one.id)

  if not up then
    -- it has gone away in the meantime
    run.at = run.at + 1
  elseif up.why or up.cost > Swap.Left() then
    Finish(up.why or BN.Speak("The next one takes %d orbs, and more than %d don't go: %d stay, that's what you want.", up.cost, Swap.Left(), Echoes.Orbs() - Swap.Left()))
  elseif Swap.Swift() and Swap.Quiet() then
    if GetTime() - (run.last or 0) >= Swap.GAP then
      Upgrade()
    end
  else
    BN.Soon({ key = "grade", text = BN.Speak("Upgrading %s", Echoes.Color(one.name, one.quality)), why = BN.Speak("to %s, for %d orbs", lower(BN.Tongue(BN.QUALITY[up.quality])), up.cost),
      spell = up.id, seconds = QUICK, can = Swap.Quiet, run = Upgrade, stop = Grades.Stop })
  end
end

-- what the pointer says meanwhile
function Grades.Show()
  local one = run and run.list[run.at]

  return one and { title = "Upgrading Echoes", line = BN.Speak("%d of %d, %d orbs spent", run.at, #run.list, run.used), sign = "Head", button = { "Stop", Grades.Stop, "What's done stays done." } } or nil
end

function Grades.Work()
  if run then
    Work()
  end
end

BN.Start(function()
  BN.Every(0.2, Grades.Work)
end)
