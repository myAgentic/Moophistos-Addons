-- How many of a thing the call board's profession contracts ask for. Whoever buys something for a contract wants exactly that many, so that's the size in which trade goods go up for sale. The board only
-- shows what's there today, and the quest log what you've taken, so every amount is remembered. And whoever has seen one tells it to the others: with each greeting of the addons in their hidden channel goes
-- one of them, "a<number of the item>.<amount>". What you've seen yourself counts more than what others say.

local _, TP = ...

local floor, random = math.floor, math.random
local format, match = string.format, string.match

local DAY, OLD = 86400, 60              -- seconds, and days that an amount counts after somebody has seen it for the last time
local MOST = 5000

-- TP.realm.amounts[name of the item] = { [amount] = the day on which it was seen last }

function TP.LearnAmount(name, amount)
  amount = tonumber(amount)

  if not TP.realm or type(name) ~= "string" or name == "" or not amount or amount < 1 or amount > MOST then
    return
  end

  local known, today = TP.realm.amounts[name], floor(time() / DAY)

  if type(known) ~= "table" then
    known = {}
    TP.realm.amounts[name] = known
  end

  if not known[amount] then
    -- the size that you've used before nobody knew that doesn't count any more
    local key = TP.FindKey(name)

    if key then
      TP.realm.stacks[TP.Id(key)] = nil
    end
  end

  known[amount] = today
end

-- What others say: the amount that most of them have seen, or nil
local function Told(id)
  local best, most = nil, 0

  for amount, votes in pairs(id and TP.realm.toldamounts[id] or {}) do
    if votes > most or votes == most and best and amount < best then
      best, most = amount, votes
    end
  end

  return best
end

-- The amount that contracts ask for, or nil. When there are several it's the smallest one, because two or three of those are often one of the others. id: the number of the item
function TP.Amount(name, id)
  local best, today = nil, floor(time() / DAY)

  for amount, day in pairs(type(name) == "string" and TP.realm.amounts[name] or {}) do
    if today - (tonumber(day) or 0) > OLD then
      TP.realm.amounts[name][amount] = nil
    elseif not best or amount < best then
      best = amount
    end
  end

  return best or Told(id)
end

-- How many pieces of something go into one auction: the number that you've used for it the last time, what a contract asks for, or a full stack. The second return is true when it's for a contract.
-- item: { key, name, stack = how many fit into one }
function TP.SizeOf(item)
  local most, own = item.stack or 1, TP.realm.stacks[TP.Id(item.key)]
  local amount = not own and TP.opt.byamount and TP.Amount(item.name, TP.Id(item.key)) or nil

  if amount and amount <= most then
    return amount, true
  end

  return math.max(1, math.min(own or most, most)), false
end

-- In what sizes a number of them goes up: { { pieces in each, how many of those }, ... }. What's left goes up on its own. A contract that wants more than fits into one stack gets several.
function TP.SizesOf(item, count)
  local most, sizes = item.stack or 1, {}
  local size = TP.SizeOf(item)
  local amount = not TP.realm.stacks[TP.Id(item.key)] and TP.opt.byamount and TP.Amount(item.name, TP.Id(item.key)) or 0

  local function Add(pieces, times)
    if pieces < 1 or times < 1 then
      return
    end

    for _, one in ipairs(sizes) do
      if one[1] == pieces then
        one[2] = one[2] + times
        return
      end
    end

    sizes[#sizes + 1] = { pieces, times }
  end

  if amount > most then
    local times = floor(count / amount)

    Add(most, times * floor(amount / most))
    Add(amount % most, times)
    count = count - times * amount
  end

  Add(size, floor(count / size))
  Add(count % size, 1)

  return sizes
end

-- Telling each other

local FRESH, FEWEST = 14, 2             -- only what you've seen in so many days goes out, and nothing that's sold one by one anyway
local voted = {}                        -- who, item and amount -> true

local function Mine()
  local list, today = {}, floor(time() / DAY)

  for name, amounts in pairs(TP.realm and TP.realm.amounts or {}) do
    local id = TP.Id(TP.FindKey(name) or "")

    for amount, day in pairs(id and type(amounts) == "table" and amounts or {}) do
      if amount >= FEWEST and today - day <= FRESH then
        list[#list + 1] = format("a%d.%d", id, amount)
      end
    end
  end

  return list[1] and list[random(#list)] or nil
end

local function Theirs(sender, _, more)
  local id, amount = match(more or "", "a(%d+)%.(%d+);")

  id, amount = tonumber(id), tonumber(amount)

  local key = format("%s:%s:%s", tostring(sender), tostring(id), tostring(amount))

  if not TP.realm or not id or amount < FEWEST or amount > MOST or voted[key] then
    return
  end

  local known = TP.realm.toldamounts[id] or {}

  voted[key], TP.realm.toldamounts[id] = true, known
  known[amount] = (known[amount] or 0) + 1
end

TP.OnStart(function() MooHerd:Greet(Mine, Theirs) end)
