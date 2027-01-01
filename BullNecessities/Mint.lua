-- What each prestige takes and gives, from the first one to the 75th, where Ebonhold's list of rewards ends. The rules are the server's (December 2026):
--   * a prestige needs so many Soul Ashes that ended runs or offerings have banked, spent or not, and all of them are gone afterwards. They don't turn into anything.
--   * it turns Soul Shards into Soul Essence: 50 for one the first time, 50 more each time, and 375 from the eighth one on.
--   * each of the first 15 gives at most as much essence as one essence costs in shards, and the rest of the shards stays in the bank. From the 16th on there's no limit.
-- Whatever the server says about the next one goes before that.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min

local LAST = 75                         -- up to here there are rewards
local LIMITED = 15                      -- so many have a limit
local FIRST, EACH, TOP = 50, 50, 375    -- shards for one essence: the first time, more each time, and never more than that
local GATE = 10771440                   -- ashes, as long as the server hasn't said it

local Mint = { LAST = LAST, LIMITED = LIMITED }

BN.Mint = Mint

local what = {}                         -- numbers that somebody has typed in: ashes, shards

local function Ask(name, ...)
  return tonumber((BN.Call(BN.Part("PrestigeService", name), ...)))
end

-- how many prestiges are done
function Mint.Done()
  return Ask("GetTotalPrestiges") or 0
end

function Mint.Known()
  return type(BN.Part("PrestigeService")) == "table" and Ask("GetTotalPrestiges") ~= nil
end

function Mint.Gate()
  local gate = Ask("GetGateThreshold")

  return gate and gate > 0 and gate or GATE
end

-- shards for one essence, after so many prestiges
function Mint.Rate(done)
  local now, rate = Mint.Done(), Ask("GetShardsPerEssence")
  local top = TOP

  -- Ebonhold has changed this once before. Beyond the steps the number of today is the one that counts.
  if rate and rate > 0 then
    if done == now then
      return rate
    elseif FIRST + EACH * now >= TOP then
      top = rate
    end
  end

  return min(FIRST + EACH * done, top)
end

-- is it still what this addon knows?
function Mint.Same()
  local rate = Ask("GetShardsPerEssence")

  return not rate or rate == 0 or rate == min(FIRST + EACH * Mint.Done(), TOP)
end

-- What this prestige can take and give at most: shards, essence. nil when there's no limit.
function Mint.Most(done)
  if done >= LIMITED then
    return nil
  end

  local rate = Mint.Rate(done)

  return rate * rate, rate
end

-- What so many shards bring at that prestige: essence, the shards that are gone, and those that stay
function Mint.Brings(done, shards)
  local rate = Mint.Rate(done)
  local most = Mint.Most(done)
  local used = most and min(shards, most) or shards
  local essence = floor(used / rate)

  -- without a limit the server takes all of them, and what doesn't make a whole one is lost
  return essence, used, shards - used
end

-- What you have: the ashes and the shards that you've banked, or what has been typed in. The third is true when it's your own.
function Mint.Have()
  local ashes, shards = Ask("GetGateProgress") or 0, tonumber((BN.Call(BN.Part("PrestigeService", "GetPendingEssence")))) or 0

  return what.ashes or ashes, what.shards or shards, what.ashes == nil and what.shards == nil
end

-- another number to calculate with, or nil for your own one again
function Mint.Try(name, number)
  what[name] = number and max(0, min(number, 2000000000)) or nil
end

function Mint.Mine()
  what = {}
end

-- The next prestige with what you have: { ashes = missing, gate, rate, shards = missing for the first essence, essence = what it would give, most = the most that it gives, room = shards that are missing for
-- that, more = shards that are missing for one essence more, stay = shards that stay in the bank }
function Mint.Next()
  local done = Mint.Done()
  local ashes, shards = Mint.Have()
  local gate, rate = Mint.Gate(), Mint.Rate(done)
  local limit, most = Mint.Most(done)
  local essence, used, stay = Mint.Brings(done, shards)

  return { done = done, gate = gate, rate = rate, ashes = max(0, gate - ashes), shards = max(0, rate - shards), essence = essence, used = used, stay = stay, most = most, limit = limit,
    room = limit and max(0, limit - shards) or nil, more = (not limit or shards < limit) and rate - shards % rate or nil }
end

-- What's still missing until this prestige is done: ashes, shards when each one gives the most that it can, and the shards that it takes at least. Without a limit one essence counts.
function Mint.Until(to)
  local done = Mint.Done()
  local ashes, shards = Mint.Have()

  if to <= done then
    return 0, 0, 0
  end

  local most, least = 0, 0

  for step = done, to - 1 do
    most, least = most + (Mint.Most(step) or Mint.Rate(step)), least + Mint.Rate(step)
  end

  -- the first gate is the only one that your ashes of today count for: what's more than enough is gone, too
  return max(0, Mint.Gate() - ashes) + (to - done - 1) * Mint.Gate(), max(0, most - shards), max(0, least - shards)
end

-- the rank that a prestige brings, with its number, or nil
function Mint.Rank(to)
  local list = BN.Part("PrestigeData", "Milestones")

  for index, one in ipairs(type(list) == "table" and list or {}) do
    if tonumber(one.totalPrestiges) == to then
      return index, one
    end
  end
end

-- All of them: { to, done, now, gate, rate, limit, most, sum = essence of all of them together so far, when each gives its most }
function Mint.Table()
  local list, sum, done = {}, 0, Mint.Done()

  for to = 1, max(LAST, done + 1) do
    local limit, most = Mint.Most(to - 1)

    sum = sum + (most or 0)
    list[to] = { to = to, done = to <= done, now = to == done + 1, gate = Mint.Gate(), rate = Mint.Rate(to - 1), limit = limit, most = most, sum = sum, rank = (Mint.Rank(to)) }
  end

  return list
end

-- What it takes to make so much essence, from now on: how many prestiges, all of the shards for them, and how many of those you don't have yet
function Mint.Cost(essence)
  local count, sum, step = 0, 0, Mint.Done()
  local _, shards = Mint.Have()

  essence = math.ceil(essence)

  while essence > 0 and count < LIMITED + 1 do
    local rate, _, most = Mint.Rate(step + count), Mint.Most(step + count)
    local part = most and min(essence, most) or essence

    count, sum, essence = count + 1, sum + part * rate, essence - part
  end

  return count, sum, max(0, sum - shards)
end

-- how many prestiges it takes until so much essence is there, with as many shards as it needs
function Mint.For(essence)
  local count, step = 0, Mint.Done()

  while essence > 0 and count < LIMITED + 1 do
    local _, most = Mint.Most(step + count)

    count, essence = count + 1, most and essence - most or 0
  end

  return count
end
