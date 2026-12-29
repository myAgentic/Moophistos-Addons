-- Poker for the Cowsino: Texas Hold'em without a limit, for two to six. This file only knows the rules, and it runs where the table is: with whoever has opened it. PokerTable.lua gives it its time, lets
-- other players sit down and tells them how it stands. PokerCows.lua plays for the cows.

local _, BN = ...

local Cards = BN.Cards
local floor, max, min = math.floor, math.max, math.min

local SEATS = 6

local Poker = { SEATS = SEATS }

BN.Poker = Poker

-- A game: { blind = the big one, the small one is half of it, hand = how many there have been, phase = 0 between two hands, 1 before the flop, 2 the flop, 3 the turn, 4 the river, 5 it's over and paid,
-- button, turn = the seat that it waits for, or nil, top = the highest bet of this round, raise = the least that somebody can raise it by, pot = what's in the middle, board = cards,
-- shown = the cards lie open at the end, gone = what those have put in who have left, seats = { [1] = seat, ... } }
-- A seat: { name, kind = "me", "cow" or "player", chips, bet = in this round, all = in this hand, cards = two, folded, acted, did = "b" for a blind, "f", "k" for a check, "c", "r" for a raise, or "a" when
-- it's all in, won, what = what its cards are worth, for Cards.Words }
local Game = {}

Game.__index = Game

function Poker.New(blind)
  return setmetatable({ blind = blind, hand = 0, phase = 0, pot = 0, top = 0, raise = blind, button = 0, board = {}, seats = {}, gone = {} }, Game)
end

-- still in this hand
local function In(seat)
  return seat.cards and not seat.folded and true or false
end

-- and has chips left to do something
local function Can(seat)
  return In(seat) and seat.chips > 0
end

-- gets cards in the next one
local function Ready(seat)
  return seat.chips > 0 and not seat.away
end

Poker.In, Poker.Can, Poker.Ready = In, Can, Ready

function Game:Count(is)
  local count = 0

  for _, seat in pairs(self.seats) do
    count = count + (is(seat) and 1 or 0)
  end

  return count
end

-- the next seat after this one of which that's true, once around the table
function Game:After(index, is)
  for step = 0, SEATS - 1 do
    local other = (index + step) % SEATS + 1
    local seat = self.seats[other]

    if seat and is(seat) then
      return other, seat
    end
  end
end

-- everything that's in this hand, with what lies in front of the players
function Game:Pot()
  local pot = self.pot

  for _, seat in pairs(self.seats) do
    pot = pot + (seat.bet or 0)
  end

  return pot
end

-- Somebody sits down, and plays from the next hand on. The number of the seat, or nil when all of them are taken.
function Game:Sit(name, kind, chips)
  for index = 1, SEATS do
    if not self.seats[index] then
      self.seats[index] = { name = name, kind = kind, chips = chips, bet = 0, all = 0 }

      return index
    end
  end
end

local function Pay(seat, chips)
  chips = min(chips, seat.chips)
  seat.chips, seat.bet, seat.all = seat.chips - chips, seat.bet + chips, seat.all + chips
end

-- The next hand. false when there are less than two with chips.
function Game:Start()
  if self.phase ~= 0 or self:Count(Ready) < 2 then
    return false
  end

  self.hand, self.phase, self.shown = self.hand + 1, 1, nil
  self.pot, self.board, self.gone = 0, {}, {}

  for _, seat in pairs(self.seats) do
    seat.bet, seat.all = 0, 0
    seat.cards, seat.folded, seat.acted, seat.did, seat.won, seat.what = nil, nil, nil, nil, nil, nil
  end

  self.button = self:After(self.button, Ready)

  -- with only two of them the button has the small blind
  local two = self:Count(Ready) == 2
  local small = two and self.button or self:After(self.button, Ready)
  local big = self:After(small, Ready)

  self.deck = Cards.Deck()
  self.whole = Cards.Codes(self.deck)

  -- one card for everybody, and then the second one, from the seat after the button on
  for card = 1, 2 do
    local index = self.button

    for _ = 1, self:Count(Ready) do
      local seat

      index, seat = self:After(index, Ready)
      seat.cards = seat.cards or {}
      seat.cards[card] = table.remove(self.deck)
    end
  end

  Pay(self.seats[small], max(1, floor(self.blind / 2)))
  Pay(self.seats[big], self.blind)
  self.seats[small].did, self.seats[big].did = "b", "b"
  self.top, self.raise = self.blind, self.blind
  self:Next(big)

  return true
end

-- Whose turn is it now? Nobody's when all have done what they wanted, or when nobody is left who could.
function Game:Next(from)
  if self:Count(In) == 1 then
    self:End()
    return
  end

  local many = self:Count(Can) > 1

  self.turn = self:After(from, function(seat)
    return Can(seat) and (seat.bet < self.top or many and not seat.acted)
  end)
end

-- What the seat that's on can do: how much it has to put in to stay, and from what to what it can raise its bet to. Without a raise only the first one.
function Game:Options(index)
  local seat = self.seats[index]
  local call, all = min(seat.chips, self.top - seat.bet), seat.bet + seat.chips

  if all <= self.top or self:Count(Can) < 2 then
    return call
  end

  return call, min(all, self.top + self.raise), all
end

-- what: "f" gives up, "c" stays in, for nothing when there's nothing to pay, "r" raises its bet to that amount. false when it isn't its turn.
function Game:Act(index, what, amount)
  local seat = self.seats[index]

  if self.turn ~= index or not seat then
    return false
  end

  local call, low, high = self:Options(index)

  if what == "f" then
    seat.folded, seat.did = true, "f"
  elseif what == "r" and low then
    amount = max(low, min(high, floor(amount or low)))
    Pay(seat, amount - seat.bet)
    -- less than a whole raise is only possible with all that one has, and it doesn't change how much the next one has to raise by
    self.raise, self.top = max(self.raise, amount - self.top), amount
    seat.did = "r"

    for _, other in pairs(self.seats) do
      other.acted = nil
    end
  else
    Pay(seat, call)
    seat.did = call > 0 and "c" or "k"
  end

  seat.acted = true
  seat.did = seat.did ~= "f" and seat.chips == 0 and "a" or seat.did
  self:Next(index)

  return true
end

-- What nobody has matched goes back: it was never in danger
function Game:Return()
  local most, second, owner = 0, 0, nil

  for _, list in ipairs({ self.seats, self.gone }) do
    for _, one in pairs(list) do
      if one.all > most then
        most, second, owner = one.all, most, one
      elseif one.all > second then
        second = one.all
      end
    end
  end

  if owner and owner.chips and most > second then
    local back = min(owner.bet, most - second)

    owner.chips, owner.bet, owner.all = owner.chips + back, owner.bet - back, owner.all - back
  end
end

-- the bets go to the middle
function Game:Collect()
  self:Return()

  for _, seat in pairs(self.seats) do
    self.pot, seat.bet = self.pot + seat.bet, 0
  end
end

-- Nobody has anything to do: the next cards come, or it's over. Somebody who's all in only gets as much from everybody as he has put in himself.
function Game:Step()
  if self.phase < 1 or self.phase > 4 or self.turn then
    return
  end

  self:Collect()

  if self.phase == 4 then
    self.shown = true
    self:Share()
    return
  end

  for _ = 1, self.phase == 1 and 3 or 1 do
    self.board[#self.board + 1] = table.remove(self.deck)
  end

  self.phase, self.top, self.raise = self.phase + 1, 0, self.blind

  for _, seat in pairs(self.seats) do
    seat.acted, seat.did = nil, seat.did == "a" and "a" or seat.folded and "f" or nil
  end

  self:Next(self.button)
end

-- everybody else has given up
function Game:End()
  self:Collect()
  self:Share()
end

-- who gets what
function Game:Share()
  local paid, levels, known = {}, {}, {}
  local best

  self.turn = nil

  for index, seat in pairs(self.seats) do
    if seat.all > 0 then
      paid[#paid + 1] = { all = seat.all, index = In(seat) and index or nil }
    end

    if self.shown and In(seat) then
      seat.score, seat.what = Cards.Best({ seat.cards[1], seat.cards[2], unpack(self.board) })
    end
  end

  for _, one in ipairs(self.gone) do
    paid[#paid + 1] = { all = one.all }
  end

  for _, one in ipairs(paid) do
    if not known[one.all] then
      known[one.all] = true
      levels[#levels + 1] = one.all
    end
  end

  table.sort(levels)

  local before = 0

  for _, level in ipairs(levels) do
    local sum, high, winners = 0, -1, {}

    for _, one in ipairs(paid) do
      sum = sum + max(0, min(one.all, level) - before)

      if one.index and one.all >= level then
        local score = self.seats[one.index].score or 0

        if score > high then
          high, winners = score, { one.index }
        elseif score == high then
          winners[#winners + 1] = one.index
        end
      end
    end

    -- somebody who has given up had more in it than all who are left: that belongs to those who have won the rest
    best = winners[1] and winners or best or {}
    before = level

    -- what can't be split goes to the first ones after the button
    table.sort(best, function(a, b) return (a - self.button - 1) % SEATS < (b - self.button - 1) % SEATS end)

    for place, index in ipairs(best) do
      local seat = self.seats[index]

      seat.won = (seat.won or 0) + floor(sum / #best) + (place <= sum % #best and 1 or 0)
    end
  end

  for _, seat in pairs(self.seats) do
    seat.chips, seat.score = seat.chips + (seat.won or 0), nil
  end

  self.pot, self.phase = 0, 5
end

-- everybody has seen it
function Game:Over()
  if self.phase == 5 then
    self.phase, self.turn = 0, nil

    for _, seat in pairs(self.seats) do
      seat.cards, seat.folded, seat.did, seat.won, seat.what, seat.acted = nil, nil, nil, nil, nil, nil
      seat.all, seat.bet = 0, 0
    end

    self.board, self.shown = {}, nil
  end
end

-- Somebody gets up. What he has in this hand stays there. Returns the chips that he takes along.
function Game:Rise(index)
  local seat = self.seats[index]

  if not seat then
    return 0
  end

  if self.phase >= 1 and self.phase <= 4 and In(seat) then
    if self.turn == index then
      self:Act(index, "f")
    else
      seat.folded, seat.did = true, "f"

      if self:Count(In) == 1 then
        self:End()
      end
    end
  end

  if self.phase >= 1 and self.phase <= 4 and seat.all > 0 then
    self.pot = self.pot + seat.bet
    self.gone[#self.gone + 1] = { all = seat.all }
  end

  self.seats[index] = nil

  return seat.chips
end
