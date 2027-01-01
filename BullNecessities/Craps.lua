-- Craps for the Cowsino: two dice, and Moophisto throws them. The first throw wins on the pass line with a 7 or an 11 and loses with a 2, 3 or 12. Every other number is the point, and then it has to come
-- again before a 7 does. Beside that one can bet on single numbers and on single throws. What's on the table stays there until the dice decide it.
--
-- All that's here are the rules. The table and the throw are in ViewCraps.lua. Dice, Settle, Allowed, Most and Fine know nothing of the purse and change nothing, so that they come to the same on every
-- computer, also when several players sit at one table.

local _, BN = ...

local floor, min, random = math.floor, math.min, math.random

local SHOWN = 18                        -- so many of the last throws

local Craps = {}

BN.Craps = Craps

-- another number whenever something pays something else: only those with the same rules can sit at one table
Craps.RULES = "1"

-- the numbers that can be the point, and what a bet on them pays: when it's placed on the number, and as odds behind the pass line, which is what it's really worth
Craps.POINTS = { 4, 5, 6, 8, 9, 10 }

local PLACE = { [4] = { 9, 5 }, [5] = { 7, 5 }, [6] = { 7, 6 }, [8] = { 7, 6 }, [9] = { 7, 5 }, [10] = { 9, 5 } }
local ODDS = { [4] = { 2, 1 }, [5] = { 3, 2 }, [6] = { 6, 5 }, [8] = { 6, 5 }, [9] = { 3, 2 }, [10] = { 2, 1 } }
local TIMES = { [4] = 3, [5] = 4, [6] = 5, [8] = 5, [9] = 4, [10] = 3 }     -- so many times the pass line can lie behind it as odds
local HARD = { [4] = 7, [6] = 9, [8] = 9, [10] = 7 }

Craps.ODDS, Craps.PLACE, Craps.HARD = ODDS, PLACE, HARD

-- Every field of the table. What it does with a throw: nothing when that decides nothing, 0 when it's lost, or how much it pays as two numbers, 9 and 5 for "9 to 5", and true when the bet stays there after it
local FIELDS = {
  pass = function(sum, _, point)
    if point then
      return sum == point and 1 or sum == 7 and 0 or nil, 1
    end

    return (sum == 7 or sum == 11) and 1 or (sum == 2 or sum == 3 or sum == 12) and 0 or nil, 1
  end,
  -- the 12 changes nothing here, and that's what the house lives on
  dont = function(sum, _, point)
    if point then
      return sum == 7 and 1 or sum == point and 0 or nil, 1
    end

    return (sum == 2 or sum == 3) and 1 or (sum == 7 or sum == 11) and 0 or nil, 1
  end,
  odds = function(sum, _, point)
    if sum == 7 then
      return 0
    elseif point and sum == point then
      return ODDS[point][1], ODDS[point][2]
    end
  end,
  field = function(sum) return sum == 2 and 2 or sum == 12 and 3 or (sum == 3 or sum == 4 or sum >= 9) and 1 or 0, 1 end,
  seven = function(sum) return sum == 7 and 4 or 0, 1 end,
  craps = function(sum) return (sum == 2 or sum == 3 or sum == 12) and 7 or 0, 1 end,
  two = function(sum) return sum == 2 and 30 or 0, 1 end,
  eleven = function(sum) return sum == 11 and 15 or 0, 1 end,
  twelve = function(sum) return sum == 12 and 30 or 0, 1 end,
}

Craps.FIELDS = FIELDS

for number, pays in pairs(PLACE) do
  FIELDS["place" .. number] = function(sum)
    if sum == 7 then
      return 0
    elseif sum == number then
      return pays[1], pays[2], true
    end
  end
end

for number, pays in pairs(HARD) do
  FIELDS["hard" .. number] = function(sum, double)
    if sum == number and double then
      return pays, 1, true
    elseif sum == number or sum == 7 then
      return 0
    end
  end
end

-- Two dice. draw(n) gives a number from 1 to n.
function Craps.Dice(draw)
  return draw(6), draw(6)
end

-- What a throw does to these bets (field -> cowpies) with this point, or nil for the first throw. Returns { back = what goes to the purse, stake = what's gone from the table, left = the bets that stay there,
-- point = the next one or nil, played = what was on all fields that were decided, hits = { field = what it has won, or below zero what it has lost } }
function Craps.Settle(bets, point, one, two)
  local sum, got = one + two, { back = 0, stake = 0, left = {}, played = 0, hits = {} }

  for field, chips in pairs(bets) do
    local pays, each, stays = FIELDS[field](sum, one == two, point)

    if not pays then
      got.left[field] = chips
    else
      local wins = pays > 0 and floor(chips * pays / each) or 0

      got.played = got.played + chips
      got.hits[field] = pays > 0 and wins or -chips

      if stays then
        got.back, got.left[field] = got.back + wins, chips
      else
        got.back, got.stake = got.back + (pays > 0 and wins + chips or 0), got.stake + chips
      end
    end
  end

  if point then
    got.point = sum ~= 7 and sum ~= point and point or nil
  else
    got.point = PLACE[sum] and sum or nil
  end

  return got
end

-- May one put something there with this point, and may one take it back? The line can't be touched any more as soon as there's a point.
function Craps.Allowed(field, point)
  if field == "pass" or field == "dont" then
    return not point, not point
  elseif field == "odds" then
    return point ~= nil, true
  end

  return FIELDS[field] ~= nil, FIELDS[field] ~= nil
end

-- the most that can lie on a field, or nil when there's no end to it
function Craps.Most(bets, field, point)
  if field == "odds" then
    return point and (bets.pass or 0) * TIMES[point] or 0
  end
end

-- can these bets lie on the table with this point?
function Craps.Fine(bets, point)
  if point ~= nil and not PLACE[point] then
    return false
  end

  for field, chips in pairs(bets) do
    local most = Craps.Most(bets, field, point)

    if not FIELDS[field] or type(chips) ~= "number" or chips < 1 or chips ~= floor(chips) or most and chips > most then
      return false
    end
  end

  return true
end

-- Your own table

Craps.bets = {}                         -- field -> cowpies, all that lies there
Craps.point = nil

local down = {}                         -- as much of it has left the purse already, because the dice were thrown with it
local last = {}                         -- what was there at the last throw
local shown = {}                        -- the last throws, the newest first: { sum, whether it was a seven that ended it }
local coming = {}                       -- the next throws for somebody who leaves, see Guard
local rolling = false

local function Copy(bets)
  local copy = {}

  for field, chips in pairs(bets) do
    copy[field] = chips
  end

  return copy
end

function Craps.Sum(bets)
  local sum = 0

  for _, chips in pairs(bets or Craps.bets) do
    sum = sum + chips
  end

  return sum
end

-- what lies there but hasn't been paid yet
function Craps.New()
  return Craps.Sum() - Craps.Sum(down)
end

function Craps.Rolling()
  return rolling
end

-- What these bets would still bring when nobody touches them any more. The throws for it are the next ones that come if you stay, so nobody gets anything better by leaving.
local function Rest(bets, point)
  local back, index = 0, 0

  while next(bets) do
    index = index + 1
    coming[index] = coming[index] or { Craps.Dice(random) }

    local got = Craps.Settle(bets, point, coming[index][1], coming[index][2])

    back, bets, point = back + got.back, got.left, got.point
  end

  return back
end

-- whoever logs out now gets that
local function Guard()
  BN.Casino.Owe("craps", Rest(down, Craps.point), Craps.Sum(down))
end

-- More on a field. Returns how much has gone there, or false: there aren't enough cowpies, or it's not possible right now. Of the odds only as much as fits.
function Craps.Put(field, chips)
  local most = Craps.Most(Craps.bets, field, Craps.point)

  if most then
    chips = min(chips, most - (Craps.bets[field] or 0))
  end

  if rolling or chips < 1 or not Craps.Allowed(field, Craps.point) or Craps.New() + chips > BN.Casino.Chips() then
    return false
  end

  Craps.bets[field] = (Craps.bets[field] or 0) + chips

  return chips
end

-- Less on a field. What has been paid already comes back to the purse.
function Craps.Take(field, chips)
  local have, _, may = Craps.bets[field] or 0, Craps.Allowed(field, Craps.point)

  if rolling or have == 0 or not may then
    return false
  end

  local left = have - min(chips, have)
  local paid = (down[field] or 0) - left

  Craps.bets[field] = left > 0 and left or nil

  if paid > 0 then
    down[field] = left > 0 and left or nil
    BN.Casino.Back(paid)
    Guard()
  end

  return true
end

-- everything back that can come back
function Craps.Clear()
  for field, chips in pairs(Copy(Craps.bets)) do
    Craps.Take(field, chips)
  end
end

-- can something be taken back?
function Craps.CanClear()
  for field in pairs(Craps.bets) do
    if select(2, Craps.Allowed(field, Craps.point)) then
      return not rolling
    end
  end

  return false
end

-- what was there at the last throw and isn't any more, as far as it can go there now: field -> cowpies, and how much that is
local function Missing()
  local list = {}

  for field, chips in pairs(last) do
    if not Craps.bets[field] and field ~= "odds" and Craps.Allowed(field, Craps.point) then
      list[field] = chips
    end
  end

  return list, Craps.Sum(list)
end

function Craps.CanAgain()
  local _, sum = Missing()

  return not rolling and sum > 0 and sum + Craps.New() <= BN.Casino.Chips()
end

-- puts it there again. false when there's nothing, or not enough in the purse
function Craps.Again()
  if not Craps.CanAgain() then
    return false
  end

  for field, chips in pairs((Missing())) do
    Craps.Put(field, chips)
  end

  return true
end

-- The point of a table that you sit down at. Only as long as nothing of yours lies on your own one.
function Craps.Table(point)
  if rolling or next(Craps.bets) then
    return false
  end

  Craps.point = point

  return true
end

-- does something lie there that can't be taken back?
function Craps.Stuck()
  for field in pairs(Craps.bets) do
    if not select(2, Craps.Allowed(field, Craps.point)) then
      return true
    end
  end

  return false
end

-- For a table with others, see TableGames.lua. What these bets are worth for somebody who logs out now: what can be taken back comes back, and the line goes on until it's decided. Then also what it has
-- cost and what it brings, because that counts as lost or won.
function Craps.Worth(bets, point)
  local free, line = 0, {}

  for field, chips in pairs(bets) do
    if select(2, Craps.Allowed(field, point)) then
      free = free + chips
    else
      line[field] = chips
    end
  end

  local back = Rest(line, point)

  return free + back, Craps.Sum(line), back
end

-- You get up from a table with others, and something of yours has to stay until it's decided: you go on with all of it alone. false when nothing has to stay, then it can all come back.
function Craps.Alone(bets, point)
  local stuck = false

  for field in pairs(bets) do
    stuck = stuck or not select(2, Craps.Allowed(field, point))
  end

  if rolling or not stuck or next(Craps.bets) then
    return false
  end

  Craps.bets, down, Craps.point = Copy(bets), Copy(bets), point
  Guard()

  return true
end

-- Throws: what's new on the table is paid, and how it ends is known here already, so that the dice know how to lie. nil when there's nothing on the table or not enough in the purse.
-- one, two: the dice of a table with others. There one can also only watch. done() gives back what it has brought, when the dice lie still.
function Craps.Roll(one, two)
  local own, new = not one, Craps.New()

  if rolling or own and not next(Craps.bets) then
    return nil
  end

  if new > 0 and not BN.Casino.Stake(new) then
    if own then
      return nil
    end

    -- the others don't wait for somebody whose cowpies are gone meanwhile
    Craps.bets = Copy(down)
  end

  if own then
    local next_ = table.remove(coming, 1) or { Craps.Dice(random) }

    one, two = next_[1], next_[2]
  end

  local bets, point = Craps.bets, Craps.point
  local got = Craps.Settle(bets, point, one, two)
  local sum = Craps.Sum(bets)

  rolling, down = true, Copy(bets)
  last = sum > 0 and Copy(bets) or last

  if sum > 0 then
    BN.Casino.Owe("craps", got.back + Rest(got.left, got.point), sum)
  end

  return one, two, got, function()
    rolling = false
    Craps.bets, down, Craps.point = got.left, Copy(got.left), got.point

    if sum > 0 then
      BN.Casino.Back(got.back, "craps")

      if got.played > 0 then
        BN.Casino.Count("craps", got.played, got.back + got.played - got.stake)
      end

      Guard()
    end

    table.insert(shown, 1, { one + two, point ~= nil and one + two == 7 })
    shown[SHOWN + 1] = nil
  end
end

function Craps.Shown()
  return shown
end

function Craps.Last()
  return last
end
