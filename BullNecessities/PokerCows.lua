-- The cows at the poker table. Each of them only knows its own two cards and what lies open on the table, like everybody else, and tries out in its head how often that wins. What it makes of that is a
-- matter of its temper.

local _, BN = ...

local Cards, Poker = BN.Cards, BN.Poker
local floor, max, min, random = math.floor, math.max, math.min, math.random

local TRIES = 140                       -- so many ends of the hand does a cow play through

-- brave: how much worse than it should be a hand can be that it still pays for. wild: how often it raises with a good one. liar: how often it bets with nothing.
Poker.COWS = {
  { name = "Mooberta", moo = 10, brave = 0.02, wild = 0.45, liar = 0.05 },
  { name = "Hoofington", moo = 15, brave = 0, wild = 0.65, liar = 0.1 },
  { name = "Bullwinkle", moo = 13, brave = 0.06, wild = 0.8, liar = 0.2 },
  { name = "Milkshake", moo = 11, brave = 0.1, wild = 0.3, liar = 0.06 },
}

local by = {}

for _, cow in ipairs(Poker.COWS) do
  by[cow.name] = cow
end

function Poker.Cow(name)
  return by[name]
end

-- rounded to halves of a blind, so that nobody bets 137
local function Even(game, amount)
  local unit = max(1, floor(game.blind / 2))

  return max(unit, floor(amount / unit + 0.5) * unit)
end

-- What a cow does when it's its turn: the same words as in Game:Act
function Poker.Think(game, index)
  local seat = game.seats[index]
  local cow = by[seat.name] or Poker.COWS[1]
  local call, low, high = game:Options(index)
  local others = game:Count(Poker.In) - 1
  local pot = game:Pot()
  local odds = Cards.Odds(seat.cards, game.board, min(others, 5), TRIES)
  -- a hand as good as everybody else's wins so often
  local fair = 1 / (others + 1)
  local dice = random()

  -- whoever puts in a lot has something, most of the time
  if call > game.blind then
    odds = odds - min(0.16, 0.22 * call / (pot + call)) * (1 - cow.brave * 3)
  end

  -- how much of a raise that would be: half of the pot to all of it, and with all that it has only when that's nearly for sure
  local function Raise(size)
    local amount = Even(game, game.top + max(game.raise, (pot + call) * size))

    if amount >= high * 0.7 then
      return odds > 0.72 and high or nil
    end

    return max(low, min(high, amount))
  end

  if call == 0 then
    local good = odds > fair + 0.16
    local amount = low and (good and dice < cow.wild + 0.2 or not good and dice < cow.liar and others < 3) and Raise(0.4 + 0.4 * random())

    if amount and (amount < high or odds > 0.72) then
      return "r", amount
    end

    return "c"
  end

  if low and odds > fair + 0.22 and odds > 0.42 and dice < cow.wild then
    local amount = Raise(0.6 + 0.5 * random())

    if amount then
      return "r", amount
    end
  end

  -- what it costs, measured by what there is to win
  local price = call / (pot + call)

  if odds + cow.brave >= price or call <= game.blind / 2 and odds + cow.brave > price * 0.6 then
    -- nobody goes all in with a hand that isn't better than the others
    if call < seat.chips * 0.6 or odds > max(fair + 0.08, price + 0.04) then
      return "c"
    end
  end

  return "f"
end
