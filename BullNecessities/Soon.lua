-- What this addon is about to do for you. Nothing happens behind your back: each of these steps is written below the pointer first, a bar runs
-- down, and one click says no. Only contracts and Echoes are taken without that, and the chat says which. One at a time. One that can't happen right now, like buying while you walk, lets the others go first.
--
-- With "Wait for my click before each step" the bar stands still and nothing happens without your yes. It's the same while you're away.

local _, BN = ...

local max = math.max

local now                               -- { key, text, why, seconds, run, stop, can, click, at, stuck }
local line = {}
local held, last = false, 0             -- your mouse is on the bar, and when we've looked last
local REST = 2                          -- seconds that a lazy one has at least when it goes on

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

local function Lazy(one)
  return one.lazy ~= nil and GetTime() < one.lazy
end

-- a lazy one makes room, and has the rest of its time afterwards
local function Yield()
  now.seconds = max(REST, now.seconds - (GetTime() - now.at))
  line[#line + 1] = now
end

local function Next()
  now = nil

  if line[1] then
    Begin(table.remove(line, 1))
  end

  BN.Changed()
end

-- one: { key, text = what happens ("Leaving"), why = a second line, seconds, run(clicked), stop = what "No" does, click = it needs your yes, macro = and that click is for the game: a function that returns the macro for it, clicked(), can =
-- function that says whether it may happen now, and if not, what it's waiting for, lazy = so many seconds long everything else goes first, never = what the button "Never" does, for a question that somebody doesn't want to hear again, later = { words, tip } of the button "No" when it only means that it comes again }. The same key again replaces the one before.
function BN.Soon(one)
  one.seconds = max(0, one.seconds or 3)
  one.lazy, one.keeps = one.lazy and GetTime() + one.lazy, one.lazy ~= nil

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

  if not now then
    Begin(one)
  elseif Lazy(now) and not Lazy(one) then
    Yield()
    Begin(one)
  else
    local at = #line + 1

    while not Lazy(one) and at > 1 and Lazy(line[at - 1]) do
      at = at - 1
    end

    table.insert(line, at, one)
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

-- your click on Never
function BN.SayNever()
  local one = now

  if one and one.never then
    Next()
    BN.Safe(one.never)
  end
end

-- the bar has run down, or it was your click on Yes
function BN.SayYes(clicked)
  local one = now

  -- one that needs the game's own kind of click stays until there's nothing left to do
  if one and not one.macro then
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

    for index, one in ipairs(Lazy(now) and line or {}) do
      if not Lazy(one) and not Stuck(one) then
        table.remove(line, index)
        Yield()
        Begin(one)
        break
      end
    end

    local stuck, asks = Stuck(now), BN.SoonAsks()

    if stuck ~= now.stuck or asks ~= now.asks then
      now.stuck, now.asks = stuck, asks
      BN.Changed()
    end

    if stuck then
      -- It waits with a full bar, and whatever can happen goes first. A lazy one has been interrupted often enough, so what has run down of it stays down.
      if now.keeps then
        now.seconds = max(REST, now.seconds - max(0, GetTime() - now.at - passed))
      end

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
