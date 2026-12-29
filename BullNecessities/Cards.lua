-- Playing cards for the Cowsino: a deck, how good a hand is at poker and at blackjack, and how a card looks.
-- A card is a number: 1 to 13 are the spades from the ace to the king, then come the hearts, the clubs and the diamonds.

local _, BN = ...

local floor, max, random = math.floor, math.max, math.random

local Cards = {}

BN.Cards = Cards

local FACES = { "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K" }
local LETTERS = "A23456789TJQK"         -- one letter for each, for what goes to other players
local SUITS = "shcd"
-- the names of the ranks, from the two to the ace, for the words about a hand
local ONE = { [2] = "Two", [3] = "Three", [4] = "Four", [5] = "Five", [6] = "Six", [7] = "Seven", [8] = "Eight", [9] = "Nine", [10] = "Ten", [11] = "Jack", [12] = "Queen", [13] = "King", [14] = "Ace" }
local MORE = { [2] = "Twos", [3] = "Threes", [4] = "Fours", [5] = "Fives", [6] = "Sixes", [7] = "Sevens", [8] = "Eights", [9] = "Nines", [10] = "Tens", [11] = "Jacks", [12] = "Queens", [13] = "Kings",
  [14] = "Aces" }

-- 1 for an ace to 13 for a king
function Cards.Rank(card)
  return (card - 1) % 13 + 1
end

-- 1 spades, 2 hearts, 3 clubs, 4 diamonds
function Cards.Suit(card)
  return floor((card - 1) / 13) + 1
end

function Cards.Face(card)
  return FACES[Cards.Rank(card)]
end

-- "Ah" for the ace of hearts, and back
function Cards.Code(card)
  local rank, suit = Cards.Rank(card), Cards.Suit(card)

  return LETTERS:sub(rank, rank) .. SUITS:sub(suit, suit)
end

function Cards.Read(code)
  local rank, suit = LETTERS:find(code:sub(1, 1), 1, true), SUITS:find(code:sub(2, 2), 1, true)

  return rank and suit and #code == 2 and (suit - 1) * 13 + rank or nil
end

-- "AhKd" and back
function Cards.Codes(list)
  local text = ""

  for _, card in ipairs(list) do
    text = text .. Cards.Code(card)
  end

  return text
end

function Cards.ReadAll(text)
  local list = {}

  for code in (text or ""):gmatch("..") do
    list[#list + 1] = Cards.Read(code)
  end

  return list
end

-- so many decks in one stack, shuffled. Cards are taken from its end.
function Cards.Deck(count)
  local list = {}

  for index = 1, 52 * (count or 1) do
    list[index] = (index - 1) % 52 + 1
  end

  for index = #list, 2, -1 do
    local other = random(index)

    list[index], list[other] = list[other], list[index]
  end

  return list
end

-- One deck, shuffled by a text: the same text always makes the same deck, so everybody can look whether it was really this one
function Cards.From(text)
  local list, bytes, at, round = {}, "", 1, 0

  for index = 1, 52 do
    list[index] = index
  end

  for index = 52, 2, -1 do
    if at + 3 > #bytes then
      round = round + 1
      bytes, at = BN.Seal.Hash(text .. ":" .. round), 1
    end

    local a, b, c, d = string.byte(bytes, at, at + 3)
    local other = (((a * 256 + b) * 256 + c) * 256 + d) % index + 1

    at = at + 4
    list[index], list[other] = list[other], list[index]
  end

  return list
end

-- Blackjack: what a hand counts, and whether an ace in it counts eleven
function Cards.Sum(list)
  local sum, aces = 0, 0

  for _, card in ipairs(list) do
    local rank = Cards.Rank(card)

    sum = sum + (rank == 1 and 11 or rank > 10 and 10 or rank)
    aces = aces + (rank == 1 and 1 or 0)
  end

  while sum > 21 and aces > 0 do
    sum, aces = sum - 10, aces - 1
  end

  return sum, aces > 0
end

function Cards.Blackjack(list)
  return #list == 2 and Cards.Sum(list) == 21
end

-- Poker: the best five of up to seven cards as one number, the higher the better, and what it is: { kind, high, low }.
-- kinds: 9 royal flush, 8 straight flush, 7 four of a kind, 6 full house, 5 flush, 4 straight, 3 three of a kind, 2 two pair, 1 pair, 0 nothing
local STEP = 15

-- has: rank -> true, with the ace as 14. The highest card of five in a row, or nil. An ace also goes below a two.
local function Row(has)
  local count, high = has[14] and 1 or 0, nil

  for rank = 2, 14 do
    count = has[rank] and count + 1 or 0
    high = count >= 5 and rank or high
  end

  return high
end

function Cards.Best(list)
  local counts, suits, of = {}, { 0, 0, 0, 0 }, { {}, {}, {}, {} }

  for _, card in ipairs(list) do
    local rank, suit = Cards.Rank(card), Cards.Suit(card)

    rank = rank == 1 and 14 or rank
    counts[rank] = (counts[rank] or 0) + 1
    suits[suit] = suits[suit] + 1
    of[suit][rank] = true
  end

  local kind, picked, flush = 0, {}, nil

  for suit = 1, 4 do
    flush = suits[suit] >= 5 and suit or flush
  end

  local straight = Row(counts)
  local inside = flush and Row(of[flush])
  local four, three, pair, second

  for rank = 14, 2, -1 do
    local count = counts[rank] or 0

    if count == 4 then
      four = four or rank
    elseif count == 3 and not three then
      three = rank
    elseif count >= 2 then
      -- a second three of a kind is only good for its pair
      if not pair then
        pair = rank
      else
        second = second or rank
      end
    end
  end

  -- the highest cards that aren't part of it already
  local function Fill(count, no, never)
    for rank = 14, 2, -1 do
      if count > 0 and counts[rank] and rank ~= no and rank ~= never then
        picked[#picked + 1], count = rank, count - 1
      end
    end
  end

  if inside then
    kind, picked = inside == 14 and 9 or 8, { inside }
  elseif four then
    kind, picked = 7, { four }
    Fill(1, four)
  elseif three and pair then
    kind, picked = 6, { three, pair }
  elseif flush then
    kind = 5

    for rank = 14, 2, -1 do
      if of[flush][rank] and #picked < 5 then
        picked[#picked + 1] = rank
      end
    end
  elseif straight then
    kind, picked = 4, { straight }
  elseif three then
    kind, picked = 3, { three }
    Fill(2, three)
  elseif second then
    kind, picked = 2, { pair, second }
    Fill(1, pair, second)
  elseif pair then
    kind, picked = 1, { pair }
    Fill(3, pair)
  else
    Fill(5)
  end

  local score = kind

  for index = 1, 5 do
    score = score * STEP + (picked[index] or 0)
  end

  return score, { kind, picked[1], picked[2] }
end

-- "Two pair, Kings and Tens"
function Cards.Words(what)
  local kind, high, low = unpack(what)

  if kind == 9 then
    return BN.Tongue("Royal flush")
  elseif kind == 8 then
    return BN.Speak("Straight flush, up to the %s", BN.Tongue(ONE[high]))
  elseif kind == 7 then
    return BN.Speak("Four of a kind, %s", BN.Tongue(MORE[high]))
  elseif kind == 6 then
    return BN.Speak("Full house, %s and %s", BN.Tongue(MORE[high]), BN.Tongue(MORE[low]))
  elseif kind == 5 then
    return BN.Speak("Flush, up to the %s", BN.Tongue(ONE[high]))
  elseif kind == 4 then
    return BN.Speak("Straight, up to the %s", BN.Tongue(ONE[high]))
  elseif kind == 3 then
    return BN.Speak("Three of a kind, %s", BN.Tongue(MORE[high]))
  elseif kind == 2 then
    return BN.Speak("Two pair, %s and %s", BN.Tongue(MORE[high]), BN.Tongue(MORE[low]))
  elseif kind == 1 then
    return BN.Speak("A pair of %s", BN.Tongue(MORE[high]))
  end

  return BN.Speak("High card, %s", BN.Tongue(ONE[high]))
end

-- only what it is, for places with little room
local KINDS = { [0] = "High card", "Pair", "Two pair", "Three of a kind", "Straight", "Flush", "Full house", "Four of a kind", "Straight flush", "Royal flush" }

function Cards.Kind(what)
  return KINDS[what[1]]
end

-- How often a hand wins against so many others who hold anything, from 0 to 1. It plays the rest of it out so many times.
function Cards.Odds(mine, board, others, tries)
  local gone, left, won = {}, {}, 0

  for _, list in ipairs({ mine, board }) do
    for _, card in ipairs(list) do
      gone[card] = true
    end
  end

  for card = 1, 52 do
    left[#left + 1] = not gone[card] and card or nil
  end

  for _ = 1, tries do
    -- only as many as are needed come to the front
    local at = 0

    local function Draw()
      at = at + 1

      local other = random(at, #left)

      left[at], left[other] = left[other], left[at]

      return left[at]
    end

    local all, best, same = {}, nil, 1

    for index = 1, 5 do
      all[index] = board[index] or Draw()
    end

    all[6], all[7] = mine[1], mine[2]
    best = Cards.Best(all)

    for _ = 1, others do
      all[6], all[7] = Draw(), Draw()

      local score = Cards.Best(all)

      if score > best then
        same = 0
        break
      elseif score == best then
        same = same + 1
      end
    end

    won = won + (same > 0 and 1 / same or 0)
  end

  return won / max(1, tries)
end
