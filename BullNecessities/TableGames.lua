-- What roulette, blackjack and craps do at a table with several players, see Tables.lua. All of this has to come out the same in every addon, so nothing in here looks at the purse, the clock or the game's own
-- chance: what's drawn comes from draw(), and that's the same for everybody.

local _, BN = ...

local Blackjack, Cards, Craps, Roulette, Tables = BN.Blackjack, BN.Cards, BN.Craps, BN.Roulette, BN.Tables
local max = math.max

local function Nothing() end

-- Roulette: one step, and the ball lies still

local function Number(field)
  return Roulette.FIELDS[field] ~= nil
end

Tables.GAMES.roulette = {
  letter = "R", time = 20, show = 5, chain = 1,
  Rules = function() return Roulette.RULES or "1" end,
  Field = Number, Known = Number, Keeps = Nothing, Turns = Nothing, May = Nothing,
  Costs = function() return 0 end,
  New = function(seats) return { seats = seats } end,
  Ask = function(state) return not state.number and "*" end,
  Play = function(state, _, draw) state.number = draw(37) - 1 end,
  Pay = function(state, seat)
    local bets = state.seats[seat].bets

    return Tables.Sum(bets), Roulette.Pay(bets, state.number), {}
  end,
  Keep = function() return "" end,
  Takes = function() return 5.4 end,
}

-- Blackjack: everybody plays at the same time, each against the same cards of Moophisto's. His second card is only drawn when all are done, so nobody can know it before. Alone he looks under it, and with a
-- blackjack the round is over at once. Here it only turns up at the end, so then one loses no more than the first bet: what came on top for a double or a split comes back.

local DECKS = 6

-- a card that's still in the stack
local function Card(state, draw)
  local at = draw(state.left)

  for card = 1, 52 do
    at = at - state.stack[card]

    if at <= 0 then
      state.stack[card], state.left = state.stack[card] - 1, state.left - 1

      return card
    end
  end
end

-- the hand of somebody that's on, and which one it is
local function On(state, index)
  for number, hand in ipairs(state.hands[index] or {}) do
    if not hand.done then
      return hand, number
    end
  end
end

local function Look(hand)
  local sum = Cards.Sum(hand.cards)

  hand.result = sum > 21 and "bust" or nil
  hand.done = hand.done or sum >= 21
end

local function Ten(card)
  return Cards.Sum({ card })
end

local MOVES = {}

function MOVES.h(state, hand, draw)
  hand.cards[#hand.cards + 1] = Card(state, draw)
  Look(hand)
end

function MOVES.s(_, hand)
  hand.done = true
end

MOVES.t = MOVES.s

function MOVES.d(state, hand, draw)
  hand.bet, hand.doubled, hand.done = hand.bet * 2, true, true
  hand.cards[3] = Card(state, draw)
  Look(hand)
end

function MOVES.p(state, hand, draw, hands)
  local aces = Cards.Rank(hand.cards[1]) == 1

  for index = 2, 1, -1 do
    hands[index] = { cards = { hand.cards[index] }, bet = hand.bet, split = true }
  end

  for _, one in ipairs(hands) do
    one.cards[2] = Card(state, draw)
    one.done = aces
    Look(one)
  end
end

local function Everybody(state)
  for index in ipairs(state.seats) do
    if On(state, index) then
      return false
    end
  end

  return true
end

Tables.GAMES.blackjack = {
  letter = "B", time = 15, show = 5, chain = 60,
  Rules = function() return "1" end,
  Field = function(field) return field == "bet" end,
  Known = function(field) return field == "bet" end,
  Keeps = Nothing,
  New = function(seats)
    local state = { seats = seats, hands = {}, dealer = {}, stack = {}, left = 52 * DECKS }

    for card = 1, 52 do
      state.stack[card] = DECKS
    end

    return state
  end,
  Ask = function(state)
    if state.over then
      return false
    end

    return (#state.dealer == 0 or Everybody(state)) and "*" or nil
  end,
  Turns = function(state, seat) return #state.dealer > 0 and not state.over and On(state, seat) ~= nil end,
  May = function(state, seat, what)
    local hand = #state.dealer > 0 and not state.over and On(state, seat)

    if not hand then
      return false
    elseif what == "h" or what == "s" then
      return true
    elseif what == "d" then
      return #hand.cards == 2
    end

    return what == "p" and #state.hands[seat] == 1 and #hand.cards == 2 and Ten(hand.cards[1]) == Ten(hand.cards[2])
  end,
  Costs = function(state, seat, what) return (what == "d" or what == "p") and On(state, seat).bet or 0 end,
  Play = function(state, moves, draw)
    if #state.dealer == 0 then
      for index, seat in ipairs(state.seats) do
        local hand = { cards = { Card(state, draw) }, bet = seat.bets.bet }

        hand.cards[2] = Card(state, draw)
        hand.done = Cards.Blackjack(hand.cards)
        state.hands[index] = { hand }
      end

      state.dealer[1] = Card(state, draw)
    elseif Everybody(state) then
      local alive = false

      for index in ipairs(state.seats) do
        for _, hand in ipairs(state.hands[index]) do
          alive = alive or not hand.result and (hand.split or not Cards.Blackjack(hand.cards))
        end
      end

      state.dealer[2] = Card(state, draw)

      while alive and Cards.Sum(state.dealer) < Blackjack.STANDS do
        state.dealer[#state.dealer + 1] = Card(state, draw)
      end

      local natural = Cards.Blackjack(state.dealer)

      for index, seat in ipairs(state.seats) do
        local put, back = 0, 0

        for _, hand in ipairs(state.hands[index]) do
          hand.result, hand.back = Blackjack.Ends(hand, state.dealer)
          put, back = put + hand.bet, back + hand.back
        end

        if natural and back == 0 then
          back = put - seat.bets.bet
          state.spared = state.spared or {}
          state.spared[index] = back > 0 and back or nil
        end

        seat.put, seat.back = put, back
      end

      state.over = true
    else
      -- always in the order of the seats, so that everybody draws the same
      for index in ipairs(state.seats) do
        local hand = moves[index] and On(state, index)

        if hand then
          MOVES[moves[index]](state, hand, draw, state.hands[index])
        end
      end
    end
  end,
  Pay = function(state, seat) return state.seats[seat].put, state.seats[seat].back, {} end,
  Keep = function() return "" end,
  -- his cards come one by one
  Takes = function(state) return 0.3 + 0.55 + 0.4 * max(0, #state.dealer - 2) end,
}

-- Craps: one throw for everybody at the table. What isn't decided by it stays there for the next one, and so does the point. That's what goes on from round to round here, as a text.

Tables.GAMES.craps = {
  letter = "D", time = 15, show = 2.5, chain = 1,
  Rules = function() return Craps.RULES end,
  Field = function(field, kept) return Craps.FIELDS[field] ~= nil and (Craps.Allowed(field, tonumber(kept))) end,
  Known = function(field) return Craps.FIELDS[field] ~= nil end,
  Keeps = function(field, kept) return not select(2, Craps.Allowed(field, tonumber(kept))) end,
  Fine = function(bets, kept) return Craps.Fine(bets, tonumber(kept)) end,
  Most = function(bets, field, kept) return Craps.Most(bets, field, tonumber(kept)) end,
  Turns = Nothing, May = Nothing,
  Costs = function() return 0 end,
  New = function(seats, kept) return { seats = seats, point = tonumber(kept), got = {} } end,
  Ask = function(state) return not state.one and "*" end,
  Play = function(state, _, draw)
    state.one, state.two = Craps.Dice(draw)
    state.next = Craps.Settle({}, state.point, state.one, state.two).point

    for index, seat in ipairs(state.seats) do
      state.got[index] = Craps.Settle(seat.bets, state.point, state.one, state.two)
    end
  end,
  Pay = function(state, seat)
    local got = state.got[seat]

    return got.stake, got.back, got.left, got.played
  end,
  Keep = function(state) return state.next and tostring(state.next) or "" end,
  -- until the dice lie still
  Takes = function() return 3.2 end,
  Worth = function(bets, kept) return Craps.Worth(bets, tonumber(kept)) end,
  Sits = function() Craps.Clear() end,
  Away = function(bets, kept) return Craps.Alone(bets, tonumber(kept)) end,
}

-- the hand of a seat that's on right now: itself and its number
function Tables.Hand(state, seat)
  return On(state, seat)
end
