-- Roulette for the Cowsino: one zero, like in Europe, so the house only keeps one chip of 37, but the green zero pays more than that. One puts chips on numbers, on colors or on a dozen, and Moophisto spins the wheel.
-- All that's here are the rules. The wheel and the table are in ViewRoulette.lua.

local _, BN = ...

local random = math.random

local Roulette = {}

BN.Roulette = Roulette

-- the numbers around the wheel
Roulette.WHEEL = { 0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26 }

local red = {}

for _, number in ipairs({ 1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36 }) do
  red[number] = true
end

-- "red", "black", or "green" for the zero
function Roulette.Color(number)
  return number == 0 and "green" or red[number] and "red" or "black"
end

-- What the green zero brings back, the stake included: 51 is 50 to 1, and the other numbers pay 35 to 1. With 37 pockets everything above 37 brings more than it takes in the long run, and that's wanted here:
-- it counts for the net winnings and for a contest like any other win. The page and its tips take the number from here.
Roulette.GREEN = 51

-- What the table pays, as a word: another one whenever anything in FIELDS pays something else, so that those who play at one table can tell whether they play by the same rules
Roulette.RULES = "3"

-- the fields of the table: how many times the stake one gets back, and whether a number belongs to it
Roulette.FIELDS = {
  red = { 2, function(number) return red[number] end },
  black = { 2, function(number) return number > 0 and not red[number] end },
  odd = { 2, function(number) return number % 2 == 1 end },
  even = { 2, function(number) return number > 0 and number % 2 == 0 end },
  low = { 2, function(number) return number >= 1 and number <= 18 end },
  high = { 2, function(number) return number >= 19 end },
}

for index = 1, 3 do
  Roulette.FIELDS["dozen" .. index] = { 3, function(number) return number > (index - 1) * 12 and number <= index * 12 end }
  Roulette.FIELDS["column" .. index] = { 3, function(number) return number > 0 and (number - index) % 3 == 0 end }
end

for number = 0, 36 do
  Roulette.FIELDS["n" .. number] = { number == 0 and Roulette.GREEN or 36, function(other) return other == number end }
end

-- What's on the table. A field -> chips
Roulette.bets = {}

local last = {}                         -- the same of the last spin
local shown = {}                        -- the last numbers, the newest first

function Roulette.Sum(bets)
  local sum = 0

  for _, chips in pairs(bets or Roulette.bets) do
    sum = sum + chips
  end

  return sum
end

-- one more chip on a field. false when there aren't enough
function Roulette.Put(field, chips)
  if not Roulette.FIELDS[field] or Roulette.Sum() + chips > BN.Casino.Chips() then
    return false
  end

  Roulette.bets[field] = (Roulette.bets[field] or 0) + chips

  return true
end

-- a chip less, or nothing any more
function Roulette.Take(field, chips)
  local left = (Roulette.bets[field] or 0) - chips

  Roulette.bets[field] = left > 0 and left or nil
end

function Roulette.Clear()
  Roulette.bets = {}
end

-- what was there at the last spin, as often as it's asked for. false when there aren't enough chips.
function Roulette.Again(times)
  local bets, sum = {}, 0

  for field, chips in pairs(next(Roulette.bets) and Roulette.bets or last) do
    bets[field] = chips * (times or 1)
    sum = sum + bets[field]
  end

  if sum == 0 or sum > BN.Casino.Chips() then
    return false
  end

  Roulette.bets = bets

  return true
end

-- can the last spin be played again?
function Roulette.CanAgain()
  local sum = Roulette.Sum(last)

  return sum > 0 and sum <= BN.Casino.Chips() and not next(Roulette.bets)
end

-- What these bets bring back with a number
function Roulette.Pay(bets, number)
  local back = 0

  for field, chips in pairs(bets) do
    local one = Roulette.FIELDS[field]

    back = back + (one[2](number) and one[1] * chips or 0)
  end

  return back
end

-- Spins it: the stakes are gone, and the number is known here already, so that the wheel knows where to stop. nil when there's nothing on the table or not enough in the purse.
-- done() gives back what it has brought, when the ball lies still.
function Roulette.Spin()
  local bets, sum = Roulette.bets, Roulette.Sum()

  if sum == 0 or not BN.Casino.Stake(sum) then
    return nil
  end

  local number = random(0, 36)
  local back = Roulette.Pay(bets, number)

  last = bets
  Roulette.bets = {}
  BN.Casino.Owe("roulette", back, sum)

  return number, back, sum, function()
    BN.Casino.Back(back, "roulette")
    BN.Casino.Count("roulette", sum, back)
    table.insert(shown, 1, number)
    shown[15] = nil
  end
end

function Roulette.Shown()
  return shown
end

function Roulette.Last()
  return last
end
