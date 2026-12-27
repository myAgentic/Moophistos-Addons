-- The DP market. Donation Points can't be handed over themselves, but everything they buy on Ebonhold's website can be traded. So one
-- player says how many DP they'd spend for others and what they want for one, and another one says which things they need. An order that
-- comes out of it is between those two, see Orders.lua.
--
-- Both lists travel through the hidden channel, see Channel.lua. Everybody has one place on each of them:
--   dp;<how many>;<gold for one>;<minutes since it was posted>;<shop things in the bags, like 31x1,29x2>;?       and dpgone;?
--   want;<gold for one DP, 0: ask>;<minutes since it was posted>;<what is needed, like 31x1,29x2>;?              and wantgone;?

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, lower, match = string.format, string.lower, string.match

local Channel = TP.Channel
local MOST_DP, MOST_GOLD = 99999, 99999 -- in one offer, and gold for one DP
local THINGS = 20                       -- different things in one request
local LIST = 300                        -- offers and requests that are kept
local RETURN = 3 * 86400                -- seconds after a logout in which yours come back by themselves

TP.DP_THINGS = THINGS

local sellers, seekers = {}, {}         -- name -> what they have said

local function Size(list)
  local count = 0

  for _ in pairs(list) do
    count = count + 1
  end

  return count
end

Channel.Counts(function() return Size(sellers) + Size(seekers) end)

-- What a sum of DP costs, in gold
function TP.DPGold(gold)
  return TP.Number(gold) .. "|cffffd700g|r"
end

-- Yours: TP.me.dp = { amount, price, since, on, show }, TP.me.want = { items, price, since, on }. on: it's on the list.

-- things from the shop that lie in your bags and don't belong to an order
function TP.SpareGoods()
  local taken, spare, some = TP.OrderedGoods(), {}, false

  for _, good in ipairs(TP.Goods()) do
    local count = min(TP.InBags(good) - (taken[good.page] or 0), TP.GOODS_MOST)

    if count > 0 then
      spare[good.page], some = count, true
    end
  end

  return spare, some
end

Channel.Post("dp", function()
  local mine = TP.me.dp

  return mine and mine.on and format("dp;%d;%d;%d;%s;?", mine.amount, mine.price, max(0, floor((time() - mine.since) / 60)),
    mine.show and TP.WriteGoods((TP.SpareGoods())) or "") or nil
end)

Channel.Post("want", function()
  local mine = TP.me.want

  return mine and mine.on and format("want;%d;%d;%s;?", mine.price, max(0, floor((time() - mine.since) / 60)), mine.items) or nil
end)

-- Puts your offer on the list. show: also the things that you've bought already. Returns true, or false and why not.
function TP.PutDP(amount, price, show)
  amount, price = floor(tonumber(amount) or 0), floor(tonumber(price) or 0)

  if amount < 1 then
    return false, "How many DP do you sell?"
  elseif amount > MOST_DP then
    return false, format("%s DP is the most for one offer.", TP.Number(MOST_DP))
  elseif price < 1 then
    return false, "How much gold do you want for one DP?"
  end

  TP.me.dp = { amount = amount, price = min(price, MOST_GOLD), show = show and true or false, since = time(), on = true }
  Channel.Want()
  Channel.Soon("dp")
  TP.Changed()

  return true
end

-- Puts your request on the list. items: page in the shop -> how many. price: gold for one DP, or 0 when sellers should say theirs.
function TP.PutWant(items, price)
  local text = TP.WriteGoods(items)

  if text == "" then
    return false, "Pick what you need first."
  elseif Size(items) > THINGS then
    return false, format("%d different items is the most for one request.", THINGS)
  end

  TP.me.want = { items = text, price = max(0, min(floor(tonumber(price) or 0), MOST_GOLD)), since = time(), on = true }
  Channel.Want()
  Channel.Soon("want")
  TP.Changed()

  return true
end

-- takes yours off the list, or puts it up again. what: "dp" or "want"
function TP.SwitchTrade(what, on)
  local mine = TP.me[what]

  if not mine or mine.on == on then
    return
  end

  mine.on = on

  if on then
    mine.since = time()
    Channel.Want()
    Channel.Soon(what)
  else
    Channel.Stop(what, what .. "gone;?")
  end

  TP.Changed()
end

function TP.DropTrade(what)
  TP.SwitchTrade(what, false)
  TP.me[what] = nil
  TP.Changed()
end

-- An order has been agreed on, or called off again: that many DP less or more for sale, those things less or more needed.
function TP.Reserve(role, items, dp, back)
  if role == "sell" and TP.me.dp then
    local mine = TP.me.dp

    mine.amount = max(0, min(mine.amount + (back and dp or -dp), MOST_DP))

    if mine.on and mine.amount < 1 then
      TP.SwitchTrade("dp", false)
      TP.Say("All the DP that you had for sale are taken now, so your offer is off the list.")
    elseif mine.on then
      Channel.Soon("dp")
    end
  elseif role == "buy" and TP.me.want then
    local mine, left = TP.me.want, (TP.ReadGoods(TP.me.want.items))
    local changed = false

    for page, count in pairs(items) do
      if left[page] or back then
        left[page], changed = max(0, min((left[page] or 0) + (back and count or -count), TP.GOODS_MOST)), true
      end
    end

    if not changed then
      return
    end

    mine.items = TP.WriteGoods(left)

    if mine.items == "" then
      TP.DropTrade("want")
      TP.Say("Somebody gets you everything that you've asked for, so your request is off the list.")
    elseif mine.on then
      Channel.Soon("want")
    end
  end
end

-- The lists. Yours comes first, then the cheapest seller, and the newest request.

local function Add(list, one, words)
  if TP.HasWord(one.who, words) or TP.HasWord(TP.NameGoods(one.items), words) then
    list[#list + 1] = one
  end
end

-- More bad reviews than good ones: these go to the end, whatever their price is, and are never picked by themselves
function TP.Shady(name)
  local good, bad = TP.Reviews(name)

  return bad > good, bad
end

local function Judge(list)
  for _, one in ipairs(list) do
    one.shady = not one.mine and TP.Shady(one.who) or false
  end
end

function TP.Sellers(words)
  local list, mine = {}, TP.me.dp

  if mine then
    list[1] = { who = TP.name, mine = true, on = mine.on, amount = mine.amount, price = mine.price, since = mine.since, show = mine.show,
      items = mine.show and (TP.SpareGoods()) or {} }
  end

  for name, one in pairs(sellers) do
    if not TP.IsHidden(name) then
      Add(list, one, words)
    end
  end

  Judge(list)
  table.sort(list, function(a, b)
    if (a.mine or false) ~= (b.mine or false) then
      return a.mine or false
    elseif a.shady ~= b.shady then
      return b.shady
    elseif a.price ~= b.price then
      return a.price < b.price
    elseif a.amount ~= b.amount then
      return a.amount > b.amount
    end

    return a.who < b.who
  end)

  return list
end

function TP.Seekers(words)
  local list, mine = {}, TP.me.want

  if mine then
    local items, dp = TP.ReadGoods(mine.items)

    list[1] = { who = TP.name, mine = true, on = mine.on, items = items, dp = dp, price = mine.price, since = mine.since }
  end

  for name, one in pairs(seekers) do
    if not TP.IsHidden(name) then
      Add(list, one, words)
    end
  end

  Judge(list)
  table.sort(list, function(a, b)
    if (a.mine or false) ~= (b.mine or false) then
      return a.mine or false
    elseif a.shady ~= b.shady then
      return b.shady
    elseif a.since ~= b.since then
      return a.since > b.since
    end

    return a.who < b.who
  end)

  return list
end

function TP.Seller(name)
  return sellers[name]
end

-- who else asks for one of these things right now, for a seller who is left with them
function TP.WhoNeeds(items)
  local list = {}

  for name, one in pairs(seekers) do
    for page, count in pairs(items) do
      if count > 0 and one.items[page] and not TP.IsHidden(name) then
        list[#list + 1] = name
        break
      end
    end
  end

  table.sort(list)

  return list
end

-- what others want for one DP right now: the lowest, the one in the middle and the highest, or nil
function TP.DPPrice()
  local prices = {}

  for _, one in pairs(sellers) do
    prices[#prices + 1] = one.price
  end

  table.sort(prices)

  if #prices > 0 then
    return prices[1], prices[floor((#prices + 1) / 2)], prices[#prices]
  end
end

-- What others say

Channel.On("dp", function(rest, sender)
  local amount, price, minutes, goods = match(rest, "^(%d+);(%d+);(%d+);([%dx,]*);%?")

  amount, price, minutes = tonumber(amount), tonumber(price), tonumber(minutes)

  if amount and amount > 0 and amount <= MOST_DP and price > 0 and price <= MOST_GOLD and (sellers[sender] or Size(sellers) < LIST) then
    sellers[sender] = { who = sender, amount = amount, price = price, items = (TP.ReadGoods(goods)), since = time() - min(minutes, 100000)
      * 60, heard = GetTime() }
    TP.Changed()
  end
end)

Channel.On("want", function(rest, sender)
  local price, minutes, goods = match(rest, "^(%d+);(%d+);([%dx,]+);%?")
  local items, dp, pieces = TP.ReadGoods(goods)

  price, minutes = tonumber(price), tonumber(minutes)

  if price and pieces > 0 and price <= MOST_GOLD and Size(items) <= THINGS and (seekers[sender] or Size(seekers) < LIST) then
    seekers[sender] = { who = sender, items = items, dp = dp, price = price, since = time() - min(minutes, 100000) * 60, heard = GetTime() }
    TP.Changed()
  end
end)

Channel.On("dpgone", function(_, sender)
  sellers[sender] = nil
  TP.Changed()
end)

Channel.On("wantgone", function(_, sender)
  seekers[sender] = nil
  TP.Changed()
end)

Channel.OnLeft(function(name)
  for _, list in ipairs({ sellers, seekers }) do
    for known in pairs(list) do
      if lower(known) == lower(name) then
        list[known] = nil
        TP.Changed()
      end
    end
  end
end)

local function Sweep()
  TP.After(5, Sweep)

  local oldest = GetTime() - Channel.Again() * 2.6

  for _, list in ipairs({ sellers, seekers }) do
    for name, one in pairs(list) do
      if one.heard < oldest then
        list[name] = nil
        TP.Changed()
      end
    end
  end
end

-- Something from the shop has come into your bags or left them: the others should know, but not with every single piece.
local shown

local function Watch()
  TP.After(3, Watch)

  local mine = TP.me.dp

  if mine and mine.on and mine.show then
    local now = TP.WriteGoods((TP.SpareGoods()))

    if shown and shown ~= now then
      Channel.Soon("dp")
    end

    shown = now
  end
end

TP.OnStart(function()
  local away = time() - (TP.me.left or 0)
  local dp, want = TP.me.dp, TP.me.want

  if type(dp) ~= "table" or type(dp.amount) ~= "number" or type(dp.price) ~= "number" or type(dp.since) ~= "number" then
    TP.me.dp = nil
  end

  if type(want) ~= "table" or type(want.price) ~= "number" or type(want.since) ~= "number" or select(3, TP.ReadGoods(want.items)) == 0 then
    TP.me.want = nil
  end

  for _, what in ipairs({ "dp", "want" }) do
    local mine = TP.me[what]

    -- it changes without a click, so that shouldn't happen without a word
    if mine and mine.on and away > 600 then
      local offer, late = what == "dp" and format("Your offer of %s DP", TP.Number(mine.amount)) or "Your request", away > RETURN

      TP.After(15, function()
        TP.Say("%s is %s /mtp dp %s.", offer, late and "off the list." or "on the list again.", late and "puts it back" or "changes it")
      end)
    end

    if mine and away > RETURN then
      mine.on = false                   -- last week's offer may not be one today
    elseif mine and mine.on then
      Channel.Want()
    end
  end

  TP.After(5, Sweep)
  TP.After(6, Watch)
end)
