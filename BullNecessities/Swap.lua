-- Swapping with Orbs of Lost Memories: forgets what isn't in the build that you follow, the poorest first, and Echoes.lua takes what the build wants out of
-- the new choice. One orb is one new choice of three, whether it forgets another Echo or rolls again. So a choice without anything for the build is still worth
-- something: when its best card is better than the poorest one that you have, it's taken, and that one goes next.
--
-- It begins with your click. With the tick it asks by itself at level 80 when you have orbs. No orb is ever spent without a Yes of yours. Every step has a No, too, and that ends it.
--
-- The same orbs can draw for a better one of an Echo that is in your build: see Swap.Hunt, and Grades.lua for what it costs and how likely it is.

local _, BN = ...

local Echoes = BN.Echoes
local format, max = string.format, math.max

local TOP = 80                          -- up to here level-ups bring new choices for nothing
local QUICK = 0.8                       -- seconds for each step. The bar says what it is, and has a No.
local CALM = 0.6                        -- seconds after a pick until the next one goes, so that the server's list has come
local LATE = 3                          -- and so long it waits for that list at most
local ANSWER = 8                        -- seconds without a new choice, and it ends
local SOME = 3                          -- with so many orbs it asks whether it shall spend them. That's what one dungeon of the finder pays.
local PATIENT = 3600                    -- the small question lets everything else go first

local Swap = {}

BN.Swap = Swap
Swap.QUICK, Swap.TOP = QUICK, TOP

-- "Chronoboost, First Strike and 3 more"
local function Names(list, most)
  local text = table.concat(list, ", ", 1, math.min(#list, most))

  return #list > most and format("%s and %d more", text, #list - most) or text
end

-- { build, only = the number of the single Echo that goes, or nil for all of them, used = orbs, got = { names }, total = stacks at the start,
-- asked = when an Echo was forgotten and no choice has come yet, last = that one, calm = when the last choice was made, hunt = while it draws for better ones, see Swap.Hunt, took = the last card }
local run
local last                              -- how the last one ended: { used, got, why }
local declined = false                  -- you've said no, so it doesn't ask again until the next login
local agreed = false                    -- you've said yes since the login, so from then on the question is a small one below the pointer
local asking = false                    -- the big one is open
local stuck = {}                        -- what the server didn't want to forget

-- Which of your Echoes stay although they aren't in a build: group -> true
local function Kept()
  return BN.Under(BN.me, "kept")
end

function Swap.Keep(group, on)
  Kept()[group] = on or nil
  BN.Changed()
end

-- What you have that isn't in the build, the poorest first: { id = its poorest copy, group, echo, name, quality, best, count, points, kept, room }. room: it is in the build,
-- but only in a better quality, and there's no room for that one as long as this one is there. What's permanent is never in the list.
function Swap.Others(build)
  local mine = Echoes.Mine()
  local wished, list = {}, {}

  for _, wish in ipairs(build.echoes) do
    wished[wish.g] = wish
  end

  for group, one in pairs(mine) do
    local wish, echo = wished[group], Echoes.Echo(group)
    local room = wish and echo and one.count >= echo.stacks and Echoes.Have(mine, wish) < Echoes.Asked(wish, build.class) or false
    local id, quality

    for number in pairs(not one.locked and (not wish or room) and one.ids or {}) do
      local this = Echoes.Quality(number)

      if (not quality or this < quality) and not stuck[number] and not (wish and this >= (wish.q or 0)) then
        id, quality = number, this
      end
    end

    if id then
      list[#list + 1] = { id = id, group = group, echo = echo, name = echo and echo.name or GetSpellInfo(id) or "?", quality = quality, best = one.best, count = one.count,
        points = Echoes.Worth(id, build), kept = Kept()[group] or false, room = room }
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

-- While it draws for better ones: the stack that's next. One that has gone away in the meantime, or is locked for your next life by now, is left out.
local function Prey(hunt)
  local mine = Echoes.Mine()

  while hunt.list[hunt.at] do
    local one = hunt.list[hunt.at]

    if Echoes.Free(mine[one.group], one.id) > 0 and not stuck[one.id] then
      return one
    end

    hunt.at = hunt.at + 1
  end
end

-- the one that goes next
local function Next(build)
  if run and run.hunt then
    return Prey(run.hunt)
  end

  for _, one in ipairs(Swap.Others(build)) do
    if run and run.only then
      if one.id == run.only then
        return one
      end
    elseif not one.kept then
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
      if echo.level <= level and Echoes.Unlocked(echo) then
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
  end

  local one = Next(run.build)

  return best.never or not one or best.points <= one.points
end

-- why there's nothing to do, or nil
function Swap.Idle(build)
  local can, never = Swap.Missing(build)

  if can == 0 and #never > 0 then
    return format("What's still missing can't come yet: %s.", Names(never, 3))
  elseif can == 0 then
    return "Your build is complete."
  elseif not Next(build) then
    return "There's nothing left to forget."
  elseif Swap.Left() < 1 then
    return Echoes.Orbs() > 0 and format("The last %s stay.", BN.Plural(Echoes.Orbs(), "orb")) or "You have no orbs left."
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

  if hunt.back[1] then
    lines[#lines + 1] = BN.Speak("No better one came, but you got this one back: %s.", Names(hunt.back, 6))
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
  BN.StopSoon("swap")
  BN.StopSoon("echo")

  if one.hunt then
    local lines = Told(one.hunt, one.used)

    lines[#lines + 1] = why or not lines[1] and "There's nothing left that could be better." or nil

    for _, line in ipairs(lines) do
      BN.Say(line)
    end

    BN.Grades.Last(table.concat(lines, " "), one.hunt.better[1] ~= nil)

    if one.hunt.better[1] then
      BN.Cheer()
    end

    BN.Changed()
    return
  elseif one.used > 0 then
    BN.Say("%s spent, %s for your build.", BN.Plural(one.used, "orb"), one.got[1] and Names(one.got, 6) or "nothing")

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

-- Echoes.lua has taken one, or has rolled again with an orb
function Swap.Took(card, wanted)
  if run then
    -- with the tick for it another Echo of the build is what you wanted, too
    run.took, run.good = card, run.hunt and run.hunt.any and wanted or false
  end

  if run and wanted then
    run.got[#run.got + 1] = GetSpellInfo(card.spellId) or "?"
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
    run.used = run.used + 1
  end

  BN.Dice.Roll()
end

-- Begins, or says why not. id: only this one goes, for one orb. most: so many orbs at most. aims: it's over as soon as you have these: { [group] = true, ... }
function Swap.Start(id, most, aims)
  local build = BN.Build()
  local why = not build and "Follow a build first." or BN.Rival("echoes") and "Another addon takes Echoes by itself. Switch that off first, or both of us use up your orbs."
    or not id and Swap.Idle(build) or Echoes.Orbs() < 1 and "You have no orbs left." or Echoes.Choice() and id and "First make the choice that's on the table."
    or BN.Grades.On() and "Something else is still going on with your orbs."

  if why or run then
    BN.Say(why or "I'm still swapping.")
    return false
  end

  -- whoever begins it himself doesn't have to be asked whether he wants it
  declined, last, BN.db.askedSwap = false, nil, true
  run = { build = build, only = id, used = 0, got = {}, total = select(2, Echoes.Mine()), calm = 0, most = most, aims = aims }
  BN.Changed()

  return true
end

-- Draws for better ones: each of these stacks goes away for an orb, one after the other and never two at once. Then every orb more brings three new cards, until a better one of the same Echo is among
-- them, or so many orbs are spent. So at most one stack is lost when there's no luck.
-- list: { { id, group, name, quality }, ... }, most = orbs for all of them together, any: another Echo of the build is fine, too, when it's better than what has gone away for it
function Swap.Hunt(list, most, any)
  local build = BN.Build()
  local why = not build and "Follow a build first." or BN.Rival("echoes") and "Another addon takes Echoes by itself. Switch that off first, or both of us use up your orbs."
    or Swap.Left() < 1 and "You have no orbs left." or Echoes.Choice() and "First make the choice that's on the table." or not list[1] and "There's nothing left that could be better."

  if why or run or BN.Grades.On() then
    BN.Say(why or "Something else is still going on with your orbs.")
    return false
  end

  last = nil
  run = { build = build, used = 0, got = {}, total = select(2, Echoes.Mine()), calm = 0, hunt = { list = list, at = 1, most = most, any = any, better = {}, other = {}, back = {}, gone = {}, instead = {} } }
  BN.Changed()

  return true
end

-- What the cards on the table are for while it draws for a better one: { id, group, name, quality = what has gone away, any, used, most }, or nil
function Swap.Hunted()
  local hunt = run and run.hunt
  local one = hunt and run.last

  return one and { id = one.id, group = one.group, name = one.name, quality = one.quality, any = hunt.any, used = run.used, most = hunt.most } or nil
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

  for id, count in pairs(now) do
    if Echoes.Quality(id) > one.quality and count > (before[id] or 0) then
      better = id
    end
  end

  if better then
    hunt.better[#hunt.better + 1] = Echoes.Color(one.name, Echoes.Quality(better))
  elseif (now[one.id] or 0) >= (before[one.id] or 1) then
    hunt.back[#hunt.back + 1] = Echoes.Color(one.name, one.quality)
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

local function Forget(one)
  if not run then
    return
  end

  run.last, run.before = one, run.hunt and Stacks(one.group)

  local ok, why = Echoes.Forget(one.id)

  if ok then
    run.used, run.asked = run.used + 1, GetTime()
  else
    Finish(why)
  end

  BN.Changed()
end

-- it doesn't take an Echo away from you in the middle of a fight, or while there's something else to choose
local function Quiet()
  if UnitIsDeadOrGhost("player") then
    return false, "goes on when you're alive again"
  elseif UnitAffectingCombat("player") then
    return false, "goes on after the fight"
  elseif Echoes.Choice() then
    -- a new level has brought one in the meantime
    return false, "goes on after the choice on the table"
  end

  return true
end

Swap.Quiet = Quiet

local function Work()
  local build = BN.Build()

  if build ~= run.build then
    return Finish("You don't follow that build any more.")
  elseif BN.Rival("echoes") then
    return Finish("Another addon takes Echoes by itself now, so I've stopped.")
  elseif Echoes.Choice() or BN.Part("Perks", "pendingSelectSpellId") then
    -- Echoes.lua looks after the choice
    run.chosen, run.asked, run.calm = true, nil, GetTime()
    return
  elseif run.only and run.chosen then
    return Finish()
  elseif run.asked then
    if GetTime() - run.asked > ANSWER then
      stuck[run.last.id] = true
      Finish(format("The server hasn't answered when I wanted to forget %s, so I've stopped.", run.last.name))
    end

    return
  elseif BN.HasSoon("swap") or GetTime() - run.calm < CALM or select(2, Echoes.Mine()) < run.total and GetTime() - run.calm < LATE then
    return
  end

  if run.hunt and run.chosen then
    -- between two draws there may be nothing on the table for a moment, but the choice is still owed
    if BN.Call(BN.Part("OrbService", "IsOfferPending")) and GetTime() - run.calm < ANSWER then
      return
    end

    Drawn()
  end

  if run.hunt and (run.used >= run.hunt.most or Swap.Left() < 1) then
    return Finish()
  elseif Reached() then
    return Finish("You have all of those that you wanted.")
  elseif run.most and run.used >= run.most then
    return Finish("That was the last of the orbs that you wanted to spend.")
  end

  local why = not run.only and not run.hunt and Swap.Idle(build)
  local one = Next(build)

  if why or not one then
    return Finish(why or not run.hunt and "It isn't there any more." or nil)
  end

  BN.Soon({ key = "swap", text = format("Forgetting %s", Echoes.Color(one.name, one.quality)), why = run.hunt and BN.Speak("to draw a better one, %d of %d orbs", run.used + 1, run.hunt.most) or
    format(one.room and "makes room for a better one, %s left" or "not in your build, %s left", BN.Plural(Swap.Left(), "orb")), spell = one.id, seconds = QUICK, can = Quiet, run = function() Forget(one) end,
    stop = function() Swap.Stop() end })
end

-- the tick: ask me at level 80
function Swap.Switch(on)
  BN.opt.swap = on and true or false
  BN.db.askedSwap, declined = true, false
  BN.Changed()
end

-- could it begin right now?
local function Ready(build)
  return build and UnitLevel("player") >= TOP and not run and not Echoes.Choice() and not BN.Rival("echoes") and Quiet() and not Swap.Idle(build)
end

local function Count(build)
  local count = 0

  for _, one in ipairs(Swap.Others(build)) do
    count = count + (one.kept and 0 or one.count)
  end

  return count
end

local function Yes()
  asking, agreed, BN.opt.swap = false, true, true
  Swap.Start()
end

local function No()
  asking, declined = false, true
  BN.Say("Alright, your orbs stay. By the Tomes has it under Swap whenever you want it.")
end

-- The question whether it shall spend orbs, at level 80, and not in the middle of a dungeon. Whoever hasn't set the tick is only asked once.
local function Offer()
  local build = BN.Build()

  if declined or asking or BN.Grades.On() or not (BN.opt.swap or not BN.db.askedSwap) or IsInInstance() or not Ready(build) or Swap.Left() < SOME then
    BN.StopSoon("swap")
    return
  end

  local names = {}

  for _, one in ipairs(Swap.Others(build)) do
    names[#names + 1] = not one.kept and Echoes.Color(one.name, one.quality) or nil
  end

  if agreed and BN.opt.strip then
    if not BN.HasSoon("swap") then
      BN.Soon({ key = "swap", click = true, lazy = PATIENT, text = format("Swap %s?", BN.Plural(Count(build), "Echo", "Echoes")), why = format("not in your build, for up to %s",
        BN.Plural(Swap.Left(), "orb")), more = Names(names, 6) .. ".", run = Yes, stop = No })
    end

    return
  elseif BN.UI.Asking() or BN.SoonNow() then
    return
  end

  asking, BN.db.askedSwap = true, true
  BN.UI.Ask("Use your Orbs of Lost Memories?", format("You have %s, and %s not in your build %s: %s.\n\nI can forget them one after the other, and take what your build wants out of three new ones "
    .. "each time. Every new choice costs one orb, so that's up to %d. What's forgotten is gone for good.\n\nNo orb is spent without your Yes.", BN.Plural(Swap.Left(), "orb"),
    BN.Plural(Count(build), "Echo that's", "Echoes that are"), build.name, Names(names, 6), Swap.Left()), "Yes, use my orbs", Yes, "Not now", nil, No)
end

-- What the pointer says meanwhile
function Swap.Show()
  if not run then
    return BN.Grades.Show()
  elseif run.hunt then
    local one = run.last or run.hunt.list[run.hunt.at] or run.hunt.list[#run.hunt.list]

    return { title = BN.Speak("Drawing for a better %s", one.name), line = BN.Speak("%d of %d orbs spent", run.used, run.hunt.most), sign = "Head", button = { "Stop", function() Swap.Stop() end,
      "The choice that's on the table is yours then." } }
  end

  return { title = "Swapping Echoes", line = format("%s for your build, %s left", BN.Number(#run.got), BN.Plural(Swap.Left(), "orb")), sign = "Head",
    button = { "Stop", function() Swap.Stop() end, "The choice that's on the table is yours then." } }
end

BN.Start(function()
  BN.Every(0.2, function()
    if run then
      Work()
    end
  end)
  BN.Every(1, function()
    if not run then
      Offer()
    end
  end)
end)
