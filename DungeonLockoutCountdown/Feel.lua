-- How your figure in the Cowsino takes it: a win, a loss, a good or a bad play, all in, a comeback after a bad streak, or nothing left at all. It shows on the floor, in the row below the game and at the
-- poker table, and the others see it, too.

local _, BN = ...

local Casino, Guests = BN.Casino, BN.Guests
local time_ = GetTime

local LONG = { win = 4, hot = 6, good = 3, bad = 3.5, loss = 3.5, allin = 9, bust = 9, think = 4 }
local STREAK = 3                        -- after so many losses in a row a win is a comeback
local BIG = 10                          -- and so is one of so many times what was on the table
local STRONG = { bust = 5, hot = 4, allin = 3, win = 2, loss = 2, bad = 1, good = 1 }  -- the stronger feeling stays

local lost, now, till = 0, nil, 0

-- strong: also when it feels something stronger already
function Casino.Feel(which, strong)
  if not strong and now and time_() < till and STRONG[which] and STRONG[now] and STRONG[now] > STRONG[which] then
    return
  end

  now, till = which, time_() + (LONG[which] or 3)
  Casino.Mood(which, LONG[which] or 3)
  Casino.RowMood(BN.name, which, LONG[which] or 3)
  Guests.Mood(which)
end

-- a round is over. won: how much more or less it is, put: what was on the table
function Casino.Joy(won, put)
  local which

  if won > 0 then
    which = (lost >= STREAK or won >= put * BIG) and "hot" or "win"
    lost = 0
  elseif won < 0 then
    lost = lost + 1
    which = Casino.Broke() and "bust" or "loss"
  else
    which = "good"
  end

  Casino.Feel(which, true)
end

-- "good" or "bad": what you've just done at a table
function Casino.Play(which)
  Casino.Feel(which)
end

-- everything that you have lies on the table now
function Casino.AllIn()
  Casino.Feel("allin", true)
end

-- a new level of a Moogenerate is something to celebrate, in a way
function Casino.Leveled()
  Casino.Feel("hot", true)
end
