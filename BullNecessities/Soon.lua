-- What this addon is about to do for you. Nothing happens behind your back: each of these steps is written below the pointer first, a bar runs
-- down, and one click says no. One at a time. One that can't happen right now, like buying while you walk, lets the others go first.
--
-- With "Wait for my click before each step" the bar stands still and nothing happens without your yes. It's the same while you're away.

local _, BN = ...

local max = math.max

local now                               -- { key, text, why, seconds, run, stop, can, click, at, stuck }
local line = {}
local held, last = false, 0             -- your mouse is on the bar, and when we've looked last

function BN.SoonNow()
  return now
end

-- 1 at the beginning, 0 when it happens
function BN.SoonPart()
  return now and max(0, 1 - (GetTime() - now.at) / max(0.1, now.seconds)) or 0
end

-- does the one that's on wait for your click?
function BN.SoonAsks()
  return now ~= nil and (BN.opt.ask or now.click or UnitIsAFK("player")) and true or false
end

-- the bar waits as long as your mouse is on it, so that there's time to read
function BN.HoldSoon(on)
  held = on
end

local function Begin(one)
  now = one
  now.at = GetTime()
  BN.Changed()
end

local function Next()
  now = nil

  if line[1] then
    Begin(table.remove(line, 1))
  end

  BN.Changed()
end

-- one: { key, text = what happens ("Leaving"), why = a second line, seconds, run(clicked), stop = what "No" does, click = it needs your yes, can =
-- function that says whether it may happen now, and if not, what it's waiting for }. The same key again replaces the one before.
function BN.Soon(one)
  one.seconds = max(0, one.seconds or 3)

  if now and now.key == one.key then
    Begin(one)
    return
  end

  for index, other in ipairs(line) do
    if other.key == one.key then
      line[index] = one
      return
    end
  end

  if now then
    line[#line + 1] = one
  else
    Begin(one)
  end
end

-- other words for one that's waiting already. Its bar runs on.
function BN.SoonText(key, text, why)
  if now and now.key == key and (now.text ~= text or now.why ~= why) then
    now.text, now.why = text, why
    BN.Changed()
  end

  for _, one in ipairs(line) do
    if one.key == key then
      one.text, one.why = text, why
    end
  end
end

-- takes it back without a word
function BN.StopSoon(key)
  for index = #line, 1, -1 do
    if line[index].key == key then
      table.remove(line, index)
    end
  end

  if now and now.key == key then
    Next()
  end
end

function BN.HasSoon(key)
  if now and now.key == key then
    return true
  end

  for _, one in ipairs(line) do
    if one.key == key then
      return true
    end
  end

  return false
end

-- your click on No
function BN.SayNo()
  local one = now

  if one then
    Next()

    if one.stop then
      BN.Safe(one.stop)
    end
  end
end

-- the bar has run down, or it was your click on Yes
function BN.SayYes(clicked)
  local one = now

  if one then
    Next()
    BN.Safe(one.run, clicked or false)
  end
end

-- can it happen now? nil, or what it's waiting for
local function Stuck(one)
  -- nobody can read a question and a bar at the same time
  if BN.UI.Asking() then
    return "Waiting for your answer"
  elseif one.can then
    local ok, why = one.can()

    return not ok and (why or "One moment") or nil
  end
end

BN.Start(function()
  BN.Every(0.1, function()
    local passed = GetTime() - last

    last = GetTime()

    if not now then
      return
    end

    local stuck, asks = Stuck(now), BN.SoonAsks()

    if stuck ~= now.stuck or asks ~= now.asks then
      now.stuck, now.asks = stuck, asks
      BN.Changed()
    end

    if stuck then
      -- it waits with a full bar, and whatever can happen goes first
      now.at = GetTime()

      for index, one in ipairs(line) do
        if not Stuck(one) then
          line[#line + 1] = now
          Begin(table.remove(line, index))
          return
        end
      end
    elseif asks then
      now.at = GetTime()
    elseif held then
      now.at = now.at + passed
    elseif GetTime() - now.at >= now.seconds then
      BN.SayYes()
    end
  end)
end)
