-- Swapping with Orbs of Lost Memories: forgets what isn't in the build that you follow, the poorest first, and Echoes.lua takes what the build wants out of
-- the new choices. One orb is one new choice of three, whether it forgets another Echo or rolls again.
--
-- As many stacks as the build still has room for are forgotten in one go. The server lines up one new choice for each of them, and they come right after each other, so nothing waits for anything. A choice without
-- anything for the build is rolled again at once. Only when its best card is better than the poorest one that you still have, it's taken, and that one goes for the same orb. During a fight it all goes on, only with
-- fewer places empty at the same time.
--
-- Of an Echo that the build wants only what's over its number goes, the poorest first: 12 of 10, and two can go. By the Tomes has a button for that on the line of each of those. (Moophisto, January 2, 2027)
--
-- It begins with your click. With the tick it asks by itself at level 80 when you have orbs. No orb is ever spent without a Yes of yours.
-- After that it goes as fast as the server answers, and Stop ends it. Whoever has seconds for a No before each Echo has them before each orb, too, and then they go one by one.
--
-- The same orbs can draw for a better one of an Echo that is in your build: see Swap.Hunt, and Grades.lua for what it costs and how likely it is. And they hunt for whatever is on the rope, see Lasso.lua.

local _, BN = ...

local Echoes = BN.Echoes
local format, max, min = string.format, math.max, math.min

local TOP = 80                          -- up to here level-ups bring new choices for nothing
local QUICK = 0.8                       -- seconds for each step when there's a bar that says what it is, and has a No: for whoever wants to have one before each Echo, too
local GAP = 0.12                        -- seconds between two orbs at least
local CALM = 0.6                        -- the server's list of what you have comes a moment after a pick. Without a word of it, it goes on after so many seconds,
local LATE = 3                          -- and after so many when the list has come, but the new one isn't in it
local ANSWER = 8                        -- seconds without a new choice, and it ends
local SOME = 3                          -- with so many orbs it asks whether it shall spend them. That's what one dungeon of the finder pays.
local PATIENT = 3600                    -- the small question lets everything else go first
local MANY, FEW = 20, 5                 -- so many places are empty at once at most, and during a fight, when you need what you have

local Swap = {}

BN.Swap = Swap
Swap.QUICK, Swap.TOP = QUICK, TOP

-- "Chronoboost, First Strike and 3 more"
local function Names(list, most)
  local text = table.concat(list, ", ", 1, math.min(#list, most))

  return #list > most and format("%s and %d more", text, #list - most) or text
end

-- { build, only = the number of the single Echo that goes, or nil for all of them, used = orbs, got = { names }, total = stacks at the start,
-- asked = when an Echo was forgotten and no choice has come yet, last = that one, spent = when the last orb went, calm = when the last choice was made, list = what you had then, hunt = while it draws for better ones, see Swap.Hunt, took = the last card,
-- from = the group of the only Echo that goes, when it's for what's over its number, over = group -> so many of those may still go in this run,
-- going = the one that was forgotten last, unsure = since when Ebonhold's count of the choices that orbs have paid for doesn't fit }
local run
local last                              -- how the last one ended: { used, got, why }
local declined = false                  -- you've said no, so it doesn't ask again until the next login
local agreed = false                    -- you've said yes since the login, so from then on the question is a small one below the pointer
local asking = false                    -- the big one is open
local stuck = {}                        -- what the server didn't want to forget
local peace = false                     -- it doesn't take orbs during a fight, as it has turned out

-- Which of your Echoes stay although they aren't in a build: group -> true
local function Kept()
  return BN.Under(BN.me, "kept")
end

function Swap.Keep(group, on)
  Kept()[group] = on or nil
  BN.Changed()
end

-- the wishes of a build by their group. One that stands there twice is false: nobody knows then how many are too many, so all of them stay.
local function Wished(build)
  local wished = {}

  for _, wish in ipairs(build.echoes) do
    wished[wish.g] = wished[wish.g] == nil and wish or false
  end

  return wished
end

-- What can go of an Echo that's in the build: { { id, quality, count }, ... }, the poorest first, how many that are together, and whether they are in the way of a better one.
-- That's what's over the number that the build asks for, and never so many that fewer good ones are left than it wants. Locked stacks count, but they don't go.
local function Loose(wish, have, build)
  local echo = Echoes.Echo(wish.g)
  local list, sum = {}, 0

  if not echo then
    return list, sum, false
  end

  local asked, good = Echoes.Asked(wish, build.class), Echoes.Have(Echoes.Mine(), wish)
  local room = have.count >= echo.stacks and max(0, asked - good) or 0
  local over = max(0, have.count - asked)

  -- The server's list can be behind for a moment. So a run never forgets more of them than there were too many when it began, and as came after that.
  if run and run.over then
    over = min(over, run.over[wish.g] or 0)
  end

  local left, fine = max(room, over), max(0, good - asked)
  local ids = {}

  for id in pairs(have.ids) do
    local quality = Echoes.Quality(id)

    if not stuck[id] and not BN.Lasso.Holds(wish.g, quality) then
      ids[#ids + 1] = { id = id, quality = quality }
    end
  end

  table.sort(ids, function(a, b)
    if a.quality ~= b.quality then
      return a.quality < b.quality
    end

    return a.id < b.id
  end)

  for _, one in ipairs(ids) do
    local right = one.quality >= (wish.q or 0)

    one.count = max(0, min(left, Echoes.Free(have, one.id), right and fine or left))

    if one.count > 0 then
      left, sum, list[#list + 1] = left - one.count, sum + one.count, one
      fine = right and fine - one.count or fine
    end
  end

  return list, sum, room > 0
end

-- What one that's too many is worth. It's the same as for a card of it, so that it isn't swapped for just another one like it.
local function Spare(wish, id, build)
  local quality = Echoes.Quality(id)

  return max(Echoes.Worth(id, build), (quality < (wish.q or 0) and 40 or 30) + quality * 10)
end

-- What can go, the poorest first: { id = its poorest copy, group, echo, name, quality, best, count, points, kept, room, over, asked }. Most of them aren't in the build. room: it is in the build,
-- but only in a better quality, and there's no room for that one as long as this one is there. over: it is in the build, and there are so many more than it asks for, which is asked.
-- What's permanent is never in the list.
function Swap.Others(build)
  local mine = Echoes.Mine()
  local wished, list = Wished(build), {}

  for group, one in pairs(mine) do
    local wish, echo = wished[group], Echoes.Echo(group)
    local id, quality, count, room, over

    if wish then
      local loose, sum, way = Loose(wish, one, build)

      if loose[1] then
        id, quality, count, room, over = loose[1].id, loose[1].quality, sum, way, not way and sum or nil
      end
    end

    for number in pairs(wish == nil and not one.locked and one.ids or {}) do
      local this = Echoes.Quality(number)

      if (not quality or this < quality) and not stuck[number] and not BN.Lasso.Holds(group, this) then
        id, quality = number, this
      end
    end

    if id then
      list[#list + 1] = { id = id, group = group, echo = echo, name = echo and echo.name or GetSpellInfo(id) or "?", quality = quality, best = one.best, count = count or one.count,
        points = over and Spare(wish, id, build) or Echoes.Worth(id, build), kept = Kept()[group] or false, room = room or false, over = over, asked = over and Echoes.Asked(wish, build.class) or nil }
    end
  end

  table.sort(list, function(a, b)
    if a.points ~= b.points then
      return a.points < b.points
    end

    return a.name < b.name
  end)

  return list
end

-- so many of an Echo of the build are too many and can go, or 0. Not when you keep it.
function Swap.Over(build, group)
  for _, one in ipairs(build and Swap.Others(build) or {}) do
    if one.group == group then
      return not one.kept and one.over or 0
    end
  end

  return 0
end

-- for the questions: which Echoes of the build are among what goes, because there are too many of them. from: only this one.
function Swap.OverWords(build, from)
  local names = {}

  for _, one in ipairs(Swap.Others(build)) do
    if one.over and not one.kept and (not from or one.group == from) then
      names[#names + 1] = BN.Speak("%s (%d of %d go)", Echoes.Color(one.name, one.quality), one.over, one.over + one.asked)
    end
  end

  return names[1] and "\n\n" .. BN.Speak("Your build has more than it asks for of these, and only what's too many goes: %s.", Names(names, 4)) or ""
end

-- The build wants a better one of this, but what's on the rope has taken all of its places, and that stays. So no orb is spent on it.
function Swap.Roped(mine, wish, echo)
  local have = mine[wish.g]

  if not have or not BN.Lasso.At(wish.g) or have.count < echo.stacks then
    return false
  end

  for id in pairs(have.ids) do
    if Echoes.Quality(id) < (wish.q or 0) and not BN.Lasso.Holds(wish.g, Echoes.Quality(id)) then
      return false
    end
  end

  return true
end

-- Every single stack that can go, the poorest first: { { id, name, points, over = its group, when it's one too many of the build }, ... }. What you want to keep isn't among them. from: only those of this Echo.
local function Singles(build, from)
  local mine, list, wished = Echoes.Mine(), {}, Wished(build)

  from = from or run and run.from

  for _, one in ipairs(not (run and run.only) and Swap.Others(build) or {}) do
    local have, wish = mine[one.group], wished[one.group]
    local goes = not one.kept and (not from or one.group == from)

    if goes and wish then
      for _, loose in ipairs((Loose(wish, have, build))) do
        for _ = 1, loose.count do
          list[#list + 1] = { id = loose.id, name = one.name, points = one.over and Spare(wish, loose.id, build) or Echoes.Worth(loose.id, build), over = one.over and one.group or nil }
        end
      end
    end

    for id in pairs(goes and wish == nil and have.ids or {}) do
      if not stuck[id] and not BN.Lasso.Holds(one.group, Echoes.Quality(id)) then
        for _ = 1, Echoes.Free(have, id) do
          list[#list + 1] = { id = id, name = one.name, points = Echoes.Worth(id, build) }
        end
      end
    end
  end

  table.sort(list, function(a, b)
    if a.points ~= b.points then
      return a.points < b.points
    end

    return a.id < b.id
  end)

  return list
end

-- what goes for so many orbs at most, for the question before it. from: only what's too many of this Echo.
function Swap.Going(build, most, from)
  local list, all = {}, Singles(build, from)

  for index = 1, min(most, #all) do
    list[index] = { id = all[index].id, name = all[index].name, quality = Echoes.Quality(all[index].id) }
  end

  return list
end

-- so many places the build can still fill with what a choice can bring
local function Room(build)
  local mine, level, room = Echoes.Mine(), UnitLevel("player"), 0

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo and echo.level <= level and Echoes.Unlocked(echo) and not Swap.Roped(mine, wish, echo) then
      room = room + max(0, Echoes.Asked(wish, build.class) - Echoes.Have(mine, wish))
    end
  end

  return room
end

-- While it draws for better ones: the stack that's next. One that has gone away in the meantime, or is protected by now, is left out.
local function Prey(hunt)
  local mine = Echoes.Mine()

  while hunt.list[hunt.at] do
    local one = hunt.list[hunt.at]

    if Echoes.Free(mine[one.group], one.id) > 0 and not stuck[one.id] and (one.hand or not BN.Guard.Why(one.group, one.quality)) then
      return one
    end

    hunt.at = hunt.at + 1
  end
end

-- the one that goes next. from: see Singles
local function Next(build, from)
  from = from or run and run.from

  if run and run.hunt then
    return Prey(run.hunt)
  end

  for _, one in ipairs(Swap.Others(build)) do
    if run and run.only then
      if one.id == run.only then
        return one
      end
    elseif not one.kept and (not from or one.group == from) then
      return one
    end
  end
end

-- What the build still wants: how many of them a choice can bring, and the names of those that can't come, because their tome isn't learned or your level is too low
function Swap.Missing(build)
  local mine, level = Echoes.Mine(), UnitLevel("player")
  local can, never = 0, {}

  for _, wish in ipairs(build.echoes) do
    local echo = Echoes.Echo(wish.g, build.class)

    if echo and Echoes.Have(mine, wish) < Echoes.Asked(wish, build.class) then
      if echo.level <= level and Echoes.Unlocked(echo) and not Swap.Roped(mine, wish, echo) then
        can = can + 1
      else
        never[#never + 1] = echo.name
      end
    end
  end

  return can, never
end

-- orbs that may be spent
function Swap.Left()
  return max(0, Echoes.Orbs() - BN.opt.orbkeep)
end

function Swap.On()
  return run ~= nil
end

-- Does every step go out as soon as the server has answered the one before it? Whoever wants seconds for a No before each Echo has them here, too.
function Swap.Swift()
  return (BN.opt.grace or 0) <= 0
end

-- what the questions say about that
function Swap.Pace()
  return Swap.Swift() and "\n\n" .. BN.Tongue("It goes as fast as the server answers. Stop on the pointer, or /bull stop, ends it at any time.") or ""
end

-- has it been long enough since the last orb?
function Swap.May()
  return not run or GetTime() - (run.spent or 0) >= GAP
end

Swap.GAP = GAP

local function Granted()
  return (BN.Call(BN.Part("PerkService", "GetGrantedPerks")))
end

-- for the page: how far it is, and how the last one ended
function Swap.State()
  return run, last
end

-- None of the cards on the table is on the list, and this is the best one. Shall another orb roll again? One orb is one new choice of three, here or for the next Echo that goes. So a card
-- that's better than the poorest one that you have stays, and that one goes next. A single one costs one orb and no more.
function Swap.Again(best)
  if not run or run.only or Swap.Left() < 1 or run.most and run.used >= run.most then
    return false
  elseif run.hunt then
    return run.used < run.hunt.most
  elseif run.from then
    -- what's too many of one Echo goes for what's missing, and not for something that would have to go again
    return true
  end

  local one

  if run.spare then
    one = run.spare[1]
  else
    one = Next(run.build)
  end

  return best.never or not one or best.points <= one.points
end

-- There are cards on the table that an orb has paid for, but Ebonhold says that there aren't. That's only so for a moment, so it asks the server, and waits a little.
function Swap.Unsure()
  if not run then
    return false
  elseif not run.unsure then
    run.unsure = GetTime()
    BN.Call(BN.Part("OrbService", "RequestCharges"))
  end

  return GetTime() - run.unsure < LATE
end

-- why no orb may be spent
function Swap.Empty()
  return Echoes.Orbs() > 0 and format("The last %s stay.", BN.Plural(Echoes.Orbs(), "orb")) or "You have no orbs left."
end

-- why there's nothing to do, or nil. from: with what's too many of this Echo
function Swap.Idle(build, from)
  local can, never = Swap.Missing(build)

  if can == 0 and #never > 0 then
    return format("What's still missing can't come yet: %s.", Names(never, 3))
  elseif can == 0 then
    return "Your build is complete."
  elseif not Next(build, from) then
    return "There's nothing left to forget."
  elseif Swap.Left() < 1 then
    return Swap.Empty()
  end
end

-- what's still missing of those that you wanted: true when there's nothing more
local function Reached()
  local mine = Echoes.Mine()

  for _, wish in ipairs(run.aims and run.build.echoes or {}) do
    if run.aims[wish.g] and Echoes.Have(mine, wish) < Echoes.Asked(wish, run.build.class) then
      return false
    end
  end

  return run.aims ~= nil
end

-- what the chat says after drawing for better ones
local function Told(hunt, orbs)
  local lines = {}

  if hunt.better[1] then
    lines[1] = BN.Speak("%s spent, and it worked: %s.", BN.Tongue(BN.Plural(orbs, "orb")), Names(hunt.better, 6))
  end

  if hunt.other[1] then
    lines[#lines + 1] = BN.Speak("Something else for your build came first: %s.", Names(hunt.other, 6))
  end

  if hunt.extra[1] then
    lines[#lines + 1] = BN.Speak("Better on the way, for the same orbs: %s.", Names(hunt.extra, 6))
  end

  if hunt.back[1] then
    lines[#lines + 1] = BN.Speak(hunt.rope and "Nothing was caught, but you got this one back: %s." or "No better one came, but you got this one back: %s.", Names(hunt.back, 6))
  end

  if hunt.gone[1] then
    lines[#lines + 1] = BN.Speak("No luck, and it's gone: %s. You have this for it: %s.", Names(hunt.gone, 6), Names(hunt.instead, 6))
  end

  return lines
end

-- why: the last sentence of what the chat says, or nil when a single one went and everything has been said
local function Finish(why)
  local one = run

  if not one then
    return
  end

  run, last = nil, { used = one.used, got = one.got, why = why }

  -- what has gone for it, and how many were safe
  local function Gone()
    local words = one.gone[1] and BN.Guard.Gone(one.gone) or nil

    if words then
      BN.Say(one.spared > 0 and BN.Speak("Gone for it: %s. Protected, so still there: %s.", words, BN.Tongue(BN.Plural(one.spared, "stack"))) or BN.Speak("Gone for it: %s.", words))
    end
  end

  BN.StopSoon("swap")
  BN.StopSoon("echo")

  if one.hunt then
    local lines = Told(one.hunt, one.used)

    lines[#lines + 1] = why or not lines[1] and (one.hunt.rope and "Nothing was caught." or "There's nothing left that could be better.") or nil

    for _, line in ipairs(lines) do
      BN.Say(line)
    end

    if one.used > 0 and not one.hunt.gone[1] then
      Gone()
    elseif one.used > 0 and one.spared > 0 then
      -- the line below says what has gone
      BN.Say("Protected, so still there: %s.", BN.Plural(one.spared, "stack"))
    end

    (one.hunt.rope and BN.Lasso or BN.Grades).Last(table.concat(lines, " "), one.hunt.better[1] ~= nil)

    if one.hunt.better[1] then
      BN.Cheer()
    end

    BN.Changed()
    return
  elseif one.used > 0 then
    BN.Say("%s spent, %s for your build.", BN.Plural(one.used, "orb"), one.got[1] and Names(one.got, 6) or "nothing")
    Gone()

    if one.got[1] then
      BN.Cheer()
    end
  end

  if why then
    BN.Say(why)
  end

  -- what's left of the orbs is still good for something
  if Swap.Left() > 0 and not one.only and Swap.Missing(one.build) == 0 and BN.Grades.Count(BN.Grades.Rows(one.build)) > 0 then
    BN.Say("Orbs can still make its Echoes better: /bull upgrade shows how.")
  end

  BN.Changed()
end

-- why: what the chat says, false when it says something else already
function Swap.Stop(why)
  if run then
    declined = declined or not run.hunt
    Finish(why == nil and "I've stopped." or why or nil)

    -- why: then it says that itself
    if Echoes.HandOver() and why == nil then
      BN.Say("This choice is yours. I look after the next one again.")
    end
  end
end

-- Echoes.lua has taken one, or has rolled again with an orb. goes: it's another Echo of the build in a better quality, and this poorer stack of it goes next
function Swap.Took(card, wanted, goes)
  if run then
    -- with the tick for it another Echo of the build is what you wanted, too
    run.took, run.good, run.list, run.unsure = card, run.hunt and run.hunt.any and wanted or false, Granted(), nil
  end

  if run and run.hunt then
    run.hunt.goes = goes
  end

  -- one more of it has come that nobody needs, so one more may go
  local group = run and run.over and not wanted and Echoes.Group(card.spellId)

  if group then
    run.over[group] = (run.over[group] or 0) + 1
  end

  if run and wanted then
    run.got[#run.got + 1] = GetSpellInfo(card.spellId) or "?"
  end

  -- One place is filled. When it's nothing for the build the next one goes, for the same orb that another roll would have cost.
  if run and run.owed then
    run.owed, run.room = max(0, run.owed - 1), max(0, run.room - (wanted and 1 or 0))
    Swap.Fill()
  end
end

-- One more choice of three for the one that's on the table. Ebonhold remembers how many orbs you want to spend for that, and here it's always one.
function Swap.Roll()
  local service = BN.Part("OrbService")
  local own = run and tonumber((BN.Call(service.GetRerollSpend))) or 1
  local set = own > 1 and type(service.SetRerollSpend) == "function"

  if set then
    BN.Call(service.SetRerollSpend, 1)
  end

  BN.Call(service.RerollOffer)

  if set then
    BN.Call(service.SetRerollSpend, own)
  end

  if run then
    run.used, run.spent, run.unsure = run.used + 1, GetTime(), nil
  end

  BN.Dice.Roll()
end

-- Begins, or says why not. id: only this one goes, for one orb. most: so many orbs at most. aims: it's over as soon as you have these: { [group] = true, ... }
-- from: only what's too many of this Echo of the build goes.
function Swap.Start(id, most, aims, from)
  local build = BN.Build()
  local why = not build and "Follow a build first." or BN.Rival("echoes") and BN.RivalWhy()
    or not id and Swap.Idle(build, from) or Swap.Left() < 1 and Swap.Empty() or Echoes.Choice() and id and "First make the choice that's on the table."
    or BN.Grades.On() and "Something else is still going on with your orbs."

  if why or run then
    BN.Say(why or "I'm still swapping.")
    return false
  end

  -- whoever begins it himself doesn't have to be asked whether he wants it
  declined, last, BN.db.askedSwap = false, nil, true

  local over = {}

  for _, one in ipairs(Swap.Others(build)) do
    over[one.group] = one.over
  end

  run = { build = build, only = id, from = from, over = over, used = 0, got = {}, gone = {}, spared = (id or from) and 0 or BN.Guard.Spared(build), total = select(2, Echoes.Mine()), calm = 0, most = most, aims = aims }
  BN.Changed()

  return true
end

-- Draws for better ones: each of these stacks goes away for an orb, one after the other and never two at once. Then every orb more brings three new cards, until a better one of the same Echo is among
-- them, or so many orbs are spent. So at most one stack is lost when there's no luck.
-- list: { { id, group, name, quality }, ... }, most = orbs for all of them together, any: another Echo of the build is fine, too, when it's better than what has gone away for it. rope: it draws for what's on the rope
-- instead (Lasso.lua), also without a build, and these stacks are what goes for it. spared: so many were left out, because they're protected.
function Swap.Hunt(list, most, any, rope, spared)
  local build = BN.Build()
  local why = not build and not rope and "Follow a build first." or BN.Rival("echoes") and BN.RivalWhy()
    or Swap.Left() < 1 and Swap.Empty() or Echoes.Choice() and "First make the choice that's on the table." or not list[1] and (rope and "There's nothing that can go for it." or
    "There's nothing left that could be better.")

  if why or run or BN.Grades.On() then
    BN.Say(why or "Something else is still going on with your orbs.")
    return false
  end

  last = nil
  run = { build = build, used = 0, got = {}, gone = {}, spared = spared or 0, total = select(2, Echoes.Mine()), calm = 0, hunt = { list = list, at = 1, most = most, any = any, rope = rope or false, better = {}, other = {}, extra = {}, back = {}, gone = {}, instead = {} } }
  BN.Changed()

  return true
end

-- What the cards on the table are for while it draws for a better one: { id, group, name, quality = what has gone away, any, used, most, at, of = the how manieth one of how many }, or nil. rope: it's for what's on the
-- rope, and that's the name then.
function Swap.Hunted()
  local hunt = run and run.hunt
  local one = hunt and run.last

  return one and { id = one.id, group = one.group, rope = hunt.rope, name = hunt.rope and BN.Lasso.Names(1) or one.name, quality = one.quality, any = hunt.any, used = run.used, most = hunt.most, at = math.min(hunt.at, #hunt.list), of = #hunt.list } or nil
end

-- how many stacks of an Echo you have in each of its qualities: the number of a spell -> stacks
local function Stacks(group)
  local have = Echoes.Mine()[group]

  return have and BN.Copy(have.ids) or {}
end

-- The choice for one of them has been made: what has become of it? It goes by what you have, whoever has picked.
local function Drawn()
  local hunt, one, before = run.hunt, run.last, run.before
  local now, better = Stacks(one.group), nil

  for id, count in pairs(hunt.rope and {} or now) do
    if Echoes.Quality(id) > one.quality and count > (before[id] or 0) then
      better = id
    end
  end

  if better then
    hunt.better[#hunt.better + 1] = Echoes.Color(one.name, Echoes.Quality(better))
  elseif hunt.rope and run.took and BN.Lasso.Caught() > run.caught then
    hunt.better[#hunt.better + 1] = Echoes.Color(GetSpellInfo(run.took.spellId) or "?", run.took.quality or 0)
  elseif (now[one.id] or 0) >= (before[one.id] or 1) then
    hunt.back[#hunt.back + 1] = Echoes.Color(one.name, one.quality)

    for index = #run.gone, 1, -1 do
      if run.gone[index].id == one.id then
        table.remove(run.gone, index)
        break
      end
    end
  else
    local card = run.took
    local name = card and Echoes.Color(GetSpellInfo(card.spellId) or "?", card.quality or 0) or "?"

    if run.good then
      hunt.other[#hunt.other + 1] = name
    else
      hunt.gone[#hunt.gone + 1], hunt.instead[#hunt.instead + 1] = Echoes.Color(one.name, one.quality), name
    end
  end

  run.last, run.took, run.good, run.chosen = nil, nil, nil, nil
  hunt.at = hunt.at + 1
end

-- over: the group, when it's one too many of an Echo of the build
local function Went(id, over)
  run.gone[#run.gone + 1] = { id = id, over = over or nil }

  if over and run.over then
    run.over[over] = max(0, (run.over[over] or 0) - 1)
  end
end

local function Forget(one)
  if not run then
    return
  end

  if run.hunt and run.hunt.goes == one then
    -- it makes room for a better one of the same, and what it's drawing for stays what it was
    run.hunt.goes, run.took, run.good, run.chosen = nil, nil, nil, nil
    run.hunt.extra[#run.hunt.extra + 1] = one.got
  else
    run.last, run.before, run.caught = one, run.hunt and Stacks(one.group), run.hunt and run.hunt.rope and BN.Lasso.Caught()
  end

  run.going, run.fought, run.batch = one, UnitAffectingCombat("player") and true or false, 1
  run.spare, run.owed, run.queue = nil, nil, nil

  local ok, why = Echoes.Forget(one.id)

  if ok then
    run.used, run.asked, run.spent = run.used + 1, GetTime(), GetTime()
    Went(one.id, one.over and one.group)
  else
    Finish(why)
  end

  BN.Changed()
end

-- Not while there's something else to choose. During a fight it goes on, as long as the server doesn't mind.
local function Quiet()
  if UnitIsDeadOrGhost("player") then
    return false, "goes on when you're alive again"
  elseif peace and UnitAffectingCombat("player") then
    return false, "goes on after the fight"
  elseif Echoes.Choice() then
    -- a new level has brought one in the meantime
    return false, "goes on after the choice on the table"
  end

  return true
end

Swap.Quiet = Quiet

-- The server takes one request with orbs in a tenth of a second. So when there's more than one list of them, the next one goes out a moment later, also while there are cards on the table: it lines up the new choices.
local function Send()
  local ids = run.queue and run.queue[1]

  if not ids or not Swap.May() or UnitIsDeadOrGhost("player") or BN.Traveling() then
    return
  end

  local ok, why = Echoes.ForgetMany(ids, true)

  table.remove(run.queue, 1)

  if not ok then
    run.queue, run.why = {}, why
    return
  end

  run.owed, run.used, run.spent, run.asked, run.batch = run.owed + #ids, run.used + #ids, GetTime(), GetTime(), #ids
  run.fought = UnitAffectingCombat("player") and true or false

  for index, id in ipairs(ids) do
    Went(id, ids.over[index])
  end

  BN.Changed()
end

-- the server hasn't taken the last ones
local function Undo()
  for _ = 1, min(run.batch or 1, #run.gone) do
    local over = table.remove(run.gone).over

    if over and run.over then
      run.over[over] = (run.over[over] or 0) + 1
    end
  end
end

-- so many are on their way to the server, but not out yet
local function Queued()
  local count = 0

  for _, ids in ipairs(run.queue or {}) do
    count = count + #ids
  end

  return count
end

-- Forgets the next ones, all of them in one go: as many as the build still has room for, minus those whose new choice is on its way already. Returns how many.
function Swap.Fill()
  local fight = UnitAffectingCombat("player") and true or false

  -- what has been protected since the round began stays
  for index = #run.spare, 1, -1 do
    local id = run.spare[index].id

    if BN.Guard.Why(Echoes.Group(id), Echoes.Quality(id)) then
      table.remove(run.spare, index)
    end
  end

  -- and the number that the build asks for can have changed
  local loose, mine, wished = {}, Echoes.Mine(), Wished(run.build)

  for index = 1, #run.spare do
    local group = run.spare[index] and run.spare[index].over

    if group then
      loose[group] = loose[group] or wished[group] and mine[group] and select(2, Loose(wished[group], mine[group], run.build)) or 0
      loose[group] = loose[group] - 1
      run.spare[index].out = loose[group] < 0
    end
  end

  for index = #run.spare, 1, -1 do
    if run.spare[index].out then
      table.remove(run.spare, index)
    end
  end

  local most, coming = fight and FEW or MANY, run.owed + Queued()
  local count = min(most - coming, #run.spare, run.room - coming, Swap.Left() - Queued(), run.most and run.most - run.used - Queued() or most)

  -- not for every single one, as long as there are some to come
  if count < 1 or UnitIsDeadOrGhost("player") or peace and fight or coming > most / 2 then
    return 0
  end

  -- Ebonhold takes a list in which every number stands once. So the second stack of the same Echo is in the next list.
  local lists, times = {}, {}

  for _ = 1, count do
    local one = table.remove(run.spare, 1)
    local id = one.id

    times[id] = (times[id] or 0) + 1
    lists[times[id]] = lists[times[id]] or { over = {} }

    local ids = lists[times[id]]

    ids[#ids + 1] = id
    ids.over[#ids] = one.over
  end

  run.queue = run.queue or {}

  for _, ids in ipairs(lists) do
    run.queue[#run.queue + 1] = ids
  end

  Send()

  return count
end

-- Why nothing happens right now, in a few words, or nil: for the window of whoever has begun it
function Swap.Waits()
  if not run or run.asked or run.chosen then
    return
  end

  local now = BN.SoonNow()
  local ok, why = Quiet()

  return not ok and why or now and now.key == "swap" and BN.SoonAsks() and "waits for your click on the pointer" or nil
end

-- Is what the last pick has brought in the server's list by now? That list is a new one each time.
local function Come()
  local since = GetTime() - run.calm

  if since < CALM and (not run.list or Granted() == run.list) then
    return false
  end

  return since >= LATE or select(2, Echoes.Mine()) >= run.total
end

local function Work()
  local build = BN.Build()

  if build ~= run.build then
    return Finish("You don't follow that build any more.")
  elseif BN.Rival("echoes") then
    return Finish("Another addon takes Echoes by itself now, so I've stopped.")
  end

  Send()

  if Echoes.Choice() or BN.Part("Perks", "pendingSelectSpellId") then
    -- Echoes.lua looks after the choice. One that was there before the first orb went out is none of ours: nothing has gone away for it. (A player's report, January 1, 2027: the lasso stood at 0 orbs for good.)
    run.chosen, run.asked, run.calm = run.last ~= nil or not run.hunt and run.used > 0, nil, GetTime()
    return
  elseif run.only and run.chosen then
    return Finish()
  elseif run.asked then
    if GetTime() - run.asked <= ANSWER then
      return
    elseif run.fought and not peace then
      -- nothing has come of it during a fight, so it goes on after that
      peace = true
      BN.Say("The server doesn't take orbs during a fight, so I go on after it.")
      Undo()
      run.used, run.owed, run.spare, run.queue, run.asked, run.last = max(0, run.used - (run.batch or 1)), nil, nil, nil, nil, nil
    elseif run.spare then
      -- maybe it doesn't like something in the list: then one after the other
      Undo()
      run.used, run.owed, run.spare, run.queue, run.asked, run.single = max(0, run.used - run.batch), nil, nil, nil, nil, true
    else
      stuck[run.going.id] = true
      Undo()
      Finish(format("The server hasn't answered when I wanted to forget %s, so I've stopped.", run.going.name))
    end

    return
  elseif run.owed and (Queued() > 0 or run.owed > 0 and GetTime() - run.calm < ANSWER) then
    -- the next choice is on its way
    return
  elseif BN.HasSoon("swap") or not Come() then
    return
  end

  if run.hunt and run.chosen then
    -- between two draws there may be nothing on the table for a moment, but the choice is still owed
    if BN.Call(BN.Part("OrbService", "IsOfferPending")) and GetTime() - run.calm < ANSWER then
      return
    end

    -- with an orb left the poorer stack goes, and otherwise what came is instead of the one that it was drawing for
    if run.hunt.goes and (run.used >= run.hunt.most or Swap.Left() < 1 or Echoes.Free(Echoes.Mine()[run.hunt.goes.group], run.hunt.goes.id) < 1) then
      run.hunt.goes, run.good = nil, true
    end

    if not run.hunt.goes then
      Drawn()
    end
  end

  if run.hunt and (run.used >= run.hunt.most or Swap.Left() < 1 or run.hunt.rope and not run.hunt.goes and not BN.Lasso.Open()[1]) then
    return Finish()
  elseif Reached() then
    return Finish("You have all of those that you wanted.")
  elseif run.most and run.used >= run.most then
    return Finish("That was the last of the orbs that you wanted to spend.")
  end

  local why = not run.only and not run.hunt and Swap.Idle(build)
  local one = run.hunt and run.hunt.goes or Next(build)

  if why or not one then
    return Finish(why or not run.hunt and "It isn't there any more." or nil)
  end

  if Swap.Swift() and Quiet() then
    if not Swap.May() then
      return
    elseif run.only or run.hunt or run.single then
      return Forget(one)
    end

    -- a new round, with what you have now
    run.spare, run.room, run.owed, run.queue, run.why = Singles(build), Room(build), 0, {}, nil

    if Swap.Fill() == 0 or run.why then
      Finish(run.why or not run.spare[1] and "There's nothing left to forget." or nil)
    end

    return
  end

  BN.Soon({ key = "swap", text = format("Forgetting %s", Echoes.Color(one.name, one.quality)), why = run.hunt and BN.Speak(run.hunt.rope and "for the lasso, %d of %d orbs" or "to draw a better one, %d of %d orbs", run.used + 1, run.hunt.most) or
    format(one.room and "makes room for a better one, %s left" or one.over and "more than your build asks for, %s left" or "not in your build, %s left", BN.Plural(Swap.Left(), "orb")), spell = one.id, seconds = QUICK, can = Quiet, run = function() Forget(one) end,
    stop = function() Swap.Stop() end })
end

function Swap.Work()
  if run then
    Work()
  end
end

-- the tick: ask me at level 80
function Swap.Switch(on)
  BN.opt.swap = on and true or false
  BN.db.askedSwap, declined = true, false
  BN.Changed()
end

-- Could it begin right now? This is only for the question that comes by itself, so not in the middle of a fight.
local function Ready(build)
  return build and not UnitAffectingCombat("player") and UnitLevel("player") >= TOP and not run and not Echoes.Choice() and not BN.Rival("echoes") and Quiet() and not Swap.Idle(build)
end

local function Count(build)
  local count = 0

  for _, one in ipairs(Swap.Others(build)) do
    count = count + (one.kept and 0 or one.count)
  end

  return count
end

-- is one of them an Echo of the build, only too many of it?
local function Over(build)
  for _, one in ipairs(Swap.Others(build)) do
    if one.over and not one.kept then
      return true
    end
  end

  return false
end

local function Yes()
  asking, agreed, BN.opt.swap = false, true, true
  Swap.Start()
end

-- quiet: it's always no, and nobody has asked
local function No(_, quiet)
  asking, declined = false, true

  if not quiet then
    BN.Say("Alright, your orbs stay. By the Tomes has it under Swap whenever you want it.")
  end
end

-- The question whether it shall spend orbs, at level 80, and not in the middle of a dungeon. Whoever hasn't set the tick is only asked once.
local function Offer()
  local build = BN.Build()

  if declined or asking or BN.MyOwn.On() or BN.Grades.On() or not (BN.opt.swap or not BN.db.askedSwap) or IsInInstance() or not Ready(build) or Swap.Left() < SOME then
    BN.StopSoon("swap")
    return
  end

  local names = {}

  for _, one in ipairs(Swap.Others(build)) do
    names[#names + 1] = not one.kept and Echoes.Color(one.name, one.quality) or nil
  end

  if agreed and BN.opt.strip then
    if not BN.HasSoon("swap") then
      BN.Soon({ key = "swap", click = true, lazy = PATIENT, text = format("Swap %s?", BN.Plural(Count(build), "Echo", "Echoes")), why = format(Over(build) and "too many or not in your build, for up to %s" or "not in your build, for up to %s",
        BN.Plural(Swap.Left(), "orb")), more = BN.Guard.Before(Swap.Going(build, Swap.Left()), true), run = Yes, stop = No })
    end

    return
  elseif BN.UI.Asking() or BN.SoonNow() then
    return
  end

  asking, BN.db.askedSwap = true, true
  BN.Guard.Ask({ "orbs", "Use your Orbs of Lost Memories?", offer = true }, function() return BN.Speak(Over(build) and "You have %s, and %s too many or not in your build %s: %s.\n\nI can forget them, as many at once as your build has room for, and take what it wants out of "
    .. "three new ones for each. Every new choice costs one orb, so that's up to %d. What's forgotten is gone for good.\n\nNo orb is spent without your Yes." or "You have %s, and %s not in your build %s: %s.\n\nI can forget them, as many at once as your build has room for, and take what it wants out of "
    .. "three new ones for each. Every new choice costs one orb, so that's up to %d. What's forgotten is gone for good.\n\nNo orb is spent without your Yes.", BN.Tongue(BN.Plural(Swap.Left(), "orb")),
    BN.Tongue(Over(build) and BN.Plural(Count(build), "Echo", "Echoes") or BN.Plural(Count(build), "Echo that's", "Echoes that are")), build.name, BN.Tongue(Names(names, 6)), Swap.Left()) .. Swap.OverWords(build) .. Swap.Pace() end, function() return Swap.Going(build, Swap.Left()) end, "Yes, use my orbs", Yes, "Not now", nil, No, true, true)
end

-- What the pointer says meanwhile
function Swap.Show()
  if not run then
    return BN.Grades.Show()
  elseif run.hunt then
    local one = run.last or run.hunt.list[run.hunt.at] or run.hunt.list[#run.hunt.list]

    return { title = run.hunt.rope and BN.Speak("Lasso: %s", BN.Lasso.Names(1)) or BN.Speak("Drawing for a better %s", one.name), line = BN.Speak("%d of %d orbs spent", run.used, run.hunt.most), sign = "Head", button = { "Stop", function() Swap.Stop() end,
      "The choice that's on the table is yours then." } }
  end

  return { title = "Swapping Echoes", line = format("%s for your build, %s left", BN.Number(#run.got), BN.Plural(Swap.Left(), "orb")), sign = "Head",
    button = { "Stop", function() Swap.Stop() end, "The choice that's on the table is yours then." } }
end

BN.Start(function()
  BN.Every(0.2, Swap.Work)
  BN.Every(1, function()
    if not run then
      Offer()
    end
  end)
end)
