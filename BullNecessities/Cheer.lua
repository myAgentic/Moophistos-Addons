-- Thumbs up! Moophisto gives you one when a quest is complete, when a stretch of the way is done, when the bonus of your contracts grows, and for the like.
-- This file only notices it, Pointer.lua shows it.

local _, BN = ...

local GAP = 4                           -- seconds between two of them. What comes in between belongs to the same thing.

local at = -99
local before = {}                       -- the numbers of the last look

-- Something is done.
function BN.Cheer()
  if BN.opt.cheer and GetTime() - at >= GAP then
    at = GetTime()
  end
end

-- seconds since the last one
function BN.CheerAge()
  return GetTime() - at
end

-- has this number grown since the last look? The first look only takes it down.
local function Grown(key, number)
  local was = before[key]

  before[key] = number

  return was ~= nil and number ~= nil and number > was
end

BN.Start(function()
  -- a quest that's complete, or one that you've turned in
  BN.OnQuestDone(function() BN.Cheer() end)
  -- a part of one: that's where the hand goes on to the next place
  BN.OnProgress(function(_, part)
    if part.done and BN.Mode() then
      BN.Cheer()
    end
  end)
  -- a contract of the Spirit Healer, something from the call board, a gift, or the thing that you farm for
  BN.Every(1, function()
    local bonus = Grown("bonus", BN.Healer.Ready() and BN.Healer.Bonus() or nil)
    local paid = Grown("paid", BN.earned.count)
    local gifts = Grown("gifts", BN.Frost.Found())
    local farmed = Grown("farmed", BN.Farm.Full() and 1 or 0)

    if bonus or paid or gifts or farmed then
      BN.Cheer()
    end
  end)
end)

-- a dungeon of the finder is done, or you've got a new level
BN.On("LFG_COMPLETION_REWARD", function() BN.Cheer() end)
BN.On("PLAYER_LEVEL_UP", function() BN.Cheer() end)
