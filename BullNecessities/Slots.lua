-- The slot machine of the Cowsino: three reels with Moophisto's hats on them, three rows, and five lines. The croupier stands for every other hat. It gives back about 95 of 100 chips in the long run.
-- ViewSlots.lua shows it.

local _, BN = ...

local random = math.random

local Slots = {}

BN.Slots = Slots

local WILD, PAIR = 1, 8                 -- the croupier, and the one of which two are enough
local TWO = 1                           -- what two of those pay

-- What's on the reels: the place of its picture, what three in a line pay for each chip on that line, and its name
Slots.SIGNS = {
  { 17, 500, "The croupier" }, { 14, 200, "The guild leader" }, { 15, 80, "The pot helmet" }, { 16, 50, "The star" }, { 13, 25, "The one on fire" }, { 11, 12, "The frozen one" }, { 10, 10, "The farmer" },
  { 1, 5, "The explorer" },
}

-- the reels, from the top down, as places in the list above
Slots.REELS = {
  { 8, 6, 7, 2, 8, 5, 6, 8, 3, 7, 8, 4, 6, 7, 8, 5, 1, 7, 8, 6, 3, 8, 7, 4 },
  { 7, 8, 5, 6, 8, 3, 7, 8, 2, 6, 7, 8, 4, 5, 8, 6, 7, 1, 8, 4, 7, 6, 8, 3 },
  { 6, 8, 4, 7, 8, 5, 6, 8, 3, 7, 8, 1, 6, 7, 8, 2, 5, 8, 7, 6, 4, 8, 7, 3 },
}

-- the lines: the row on each of the reels
Slots.LINES = { { 2, 2, 2 }, { 1, 1, 1 }, { 3, 3, 3 }, { 1, 2, 3 }, { 3, 2, 1 } }

-- which sign a reel shows in a row, when it has stopped there
function Slots.Sign(reel, stop, row)
  local strip = Slots.REELS[reel]

  return strip[(stop + row - 2) % #strip + 1]
end

-- what a line pays for one chip on it
local function Pay(a, b, c)
  local kind

  for _, sign in ipairs({ a, b, c }) do
    if sign ~= WILD then
      if kind and kind ~= sign then
        kind = false
        break
      end

      kind = sign
    end
  end

  if kind ~= false then
    return Slots.SIGNS[kind or WILD][2]
  end

  return (a == WILD or a == PAIR) and (b == WILD or b == PAIR) and TWO or 0
end

-- { { line, pay }, ... } and the sum of it, for three stops
function Slots.Wins(stops)
  local wins, sum = {}, 0

  for index, line in ipairs(Slots.LINES) do
    local pay = Pay(Slots.Sign(1, stops[1], line[1]), Slots.Sign(2, stops[2], line[2]), Slots.Sign(3, stops[3], line[3]))

    if pay > 0 then
      wins[#wins + 1] = { index, pay }
      sum = sum + pay
    end
  end

  return wins, sum
end

-- Pulls the lever, with so many chips on each line: { stops, wins, back, sum, pay() }, or nil. The chips come with pay(), when the reels stand still.
function Slots.Pull(each)
  local sum = each * #Slots.LINES

  if each < 1 or not BN.Casino.Stake(sum) then
    return nil
  end

  local stops = {}

  for reel, strip in ipairs(Slots.REELS) do
    stops[reel] = random(#strip)
  end

  local wins, pay = Slots.Wins(stops)
  local back = pay * each

  BN.Casino.Owe("slots", back, sum)

  return { stops = stops, wins = wins, back = back, sum = sum, pay = function()
    BN.Casino.Back(back, "slots")
    BN.Casino.Count("slots", sum, back)
  end }
end
