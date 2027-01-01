-- Blackjack for the Cowsino, against Moophisto. Six decks, he stands on every 17, a blackjack pays 3 to 2, one can double on any two cards, and split a pair once. The table is in ViewBlackjack.lua.

local _, BN = ...

local Cards = BN.Cards
local floor = math.floor

local DECKS, LOW = 6, 80                -- with fewer cards than the second number the stack is shuffled again
local STANDS = 17                       -- he takes cards until he has so much

local Blackjack = { phase = "bet", hands = {}, dealer = {} }

BN.Blackjack = Blackjack

-- phase: "bet", "play" while it's your turn, "over" when all of it is known. at: the hand that's on.
-- a hand: { cards, bet, done, doubled, split, result = "blackjack", "win", "push", "lose" or "bust", back = what it brings }

local stack

local function Draw()
  if not stack or #stack < LOW then
    stack = Cards.Deck(DECKS)
  end

  return table.remove(stack)
end

-- what's on the table right now
function Blackjack.Sum()
  local sum = 0

  for _, hand in ipairs(Blackjack.hands) do
    sum = sum + hand.bet
  end

  return sum
end

-- how a hand ends against these cards of Moophisto's, and what it brings
local function Ends(hand, dealer)
  local sum, his = Cards.Sum(hand.cards), Cards.Sum(dealer)
  local own, natural = Cards.Blackjack(hand.cards) and not hand.split, Cards.Blackjack(dealer)
  local result = hand.result or own and (natural and "push" or "blackjack") or natural and "lose" or (his > 21 or sum > his) and "win" or sum == his and "push" or "lose"

  return result, result == "blackjack" and floor(hand.bet * 2.5) or result == "win" and hand.bet * 2 or result == "push" and hand.bet or 0
end

Blackjack.STANDS, Blackjack.Ends = STANDS, Ends

-- Whoever leaves in the middle of a hand stands on what he has. Moophisto's cards are the next ones of the stack then, so nobody gets a better hand by leaving.
local function Leaves()
  local his, at, alive, back = {}, #stack, false, 0

  for index, card in ipairs(Blackjack.dealer) do
    his[index] = card
  end

  for _, hand in ipairs(Blackjack.hands) do
    alive = alive or not hand.result
  end

  while alive and Cards.Sum(his) < STANDS do
    his[#his + 1], at = stack[at], at - 1
  end

  for _, hand in ipairs(Blackjack.hands) do
    back = back + select(2, Ends(hand, his))
  end

  BN.Casino.Owe("blackjack", back, Blackjack.Sum())
end

-- everybody has what he wants: Moophisto plays, and it's counted
local function Finish()
  local alive, back = false, 0

  for _, hand in ipairs(Blackjack.hands) do
    alive = alive or not hand.result
  end

  while alive and Cards.Sum(Blackjack.dealer) < STANDS do
    Blackjack.dealer[#Blackjack.dealer + 1] = Draw()
  end

  for _, hand in ipairs(Blackjack.hands) do
    hand.result, hand.back = Ends(hand, Blackjack.dealer)
    back = back + hand.back
  end

  Blackjack.phase, Blackjack.at, Blackjack.back = "over", nil, back
  BN.Casino.Owe("blackjack", back, Blackjack.Sum())
end

-- the next hand that still wants something, or the end
local function Next()
  for index, hand in ipairs(Blackjack.hands) do
    if not hand.done then
      Blackjack.at = index
      Leaves()

      return
    end
  end

  Finish()
end

-- The first cards. false when there aren't enough chips
function Blackjack.Deal(bet)
  if Blackjack.phase == "play" or not BN.Casino.Stake(bet) then
    return false
  end

  Blackjack.hands = { { cards = { Draw() }, bet = bet } }
  Blackjack.dealer = { Draw() }
  Blackjack.hands[1].cards[2] = Draw()
  Blackjack.dealer[2] = Draw()
  Blackjack.phase, Blackjack.at, Blackjack.back = "play", 1, nil

  -- he looks under his card when the open one makes a blackjack possible
  if Cards.Blackjack(Blackjack.hands[1].cards) or Cards.Blackjack(Blackjack.dealer) then
    Finish()
  else
    Leaves()
  end

  return true
end

-- a card for the hand that's on
function Blackjack.Hit()
  local hand = Blackjack.phase == "play" and Blackjack.hands[Blackjack.at]

  if hand then
    local before = Cards.Sum(hand.cards)

    hand.cards[#hand.cards + 1] = Draw()

    local sum = Cards.Sum(hand.cards)

    -- that was brave, or it was just stupid
    if sum == 21 or sum == 20 then
      BN.Casino.Play("good")
    elseif before >= 17 and sum > 21 then
      BN.Casino.Play("bad")
    end

    if sum > 21 then
      hand.result, hand.done = "bust", true
    elseif sum == 21 then
      hand.done = true
    end

    if hand.done then
      Next()
    else
      Leaves()
    end
  end
end

function Blackjack.Stand()
  local hand = Blackjack.phase == "play" and Blackjack.hands[Blackjack.at]

  if hand then
    if Cards.Sum(hand.cards) <= 11 then
      BN.Casino.Play("bad")
    end

    hand.done = true
    Next()
  end
end

function Blackjack.CanDouble()
  local hand = Blackjack.phase == "play" and Blackjack.hands[Blackjack.at]

  return hand and #hand.cards == 2 and BN.Casino.Chips() >= hand.bet or false
end

-- twice as much on it, for one more card
function Blackjack.Double()
  local hand = Blackjack.CanDouble() and Blackjack.hands[Blackjack.at]

  if hand and BN.Casino.Stake(hand.bet) then
    hand.bet, hand.doubled = hand.bet * 2, true
    hand.cards[3] = Draw()
    hand.done = true
    hand.result = Cards.Sum(hand.cards) > 21 and "bust" or nil
    Next()
  end
end

-- a pair, by what the two cards count: a ten and a king are one, too
function Blackjack.CanSplit()
  local hand = Blackjack.phase == "play" and #Blackjack.hands == 1 and Blackjack.hands[1]

  return hand and #hand.cards == 2 and Cards.Sum({ hand.cards[1] }) == Cards.Sum({ hand.cards[2] }) and BN.Casino.Chips() >= hand.bet or false
end

-- two hands out of one, each with its own bet. Aces get one card each and that's it.
function Blackjack.Split()
  if Blackjack.CanSplit() and BN.Casino.Stake(Blackjack.hands[1].bet) then
    local hand = Blackjack.hands[1]
    local aces = Cards.Rank(hand.cards[1]) == 1

    Blackjack.hands = { { cards = { hand.cards[1], Draw() }, bet = hand.bet, split = true }, { cards = { hand.cards[2], Draw() }, bet = hand.bet, split = true } }

    for _, one in ipairs(Blackjack.hands) do
      one.done = aces or Cards.Sum(one.cards) == 21
    end

    Next()
  end
end

-- everybody has seen how it went: the chips go where they belong
function Blackjack.Pay()
  if Blackjack.phase == "over" and Blackjack.back then
    local sum = Blackjack.Sum()

    BN.Casino.Back(Blackjack.back, "blackjack")
    BN.Casino.Count("blackjack", sum, Blackjack.back)
    Blackjack.won, Blackjack.back = Blackjack.back - sum, nil
  end
end

-- the cards are put away
function Blackjack.Away()
  if Blackjack.phase == "over" then
    Blackjack.Pay()
    Blackjack.phase, Blackjack.hands, Blackjack.dealer = "bet", {}, {}
  end
end
