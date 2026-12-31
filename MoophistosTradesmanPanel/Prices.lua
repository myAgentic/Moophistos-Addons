-- Prices: what an item costs at the auction house, what it usually costs, and a good price for yours. A record is one short text per
-- item, because there can be ten thousand of them: "lowest:auctions:when:day=lowest,day=lowest,...", all prices in copper for one piece.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, gmatch, match = string.format, string.gmatch, string.match

local DAYS = 14                         -- how many days of prices are kept
local FORGET = 60 * 86400               -- seconds until an item that nobody has seen for sale is forgotten
local SURE = 3                          -- days of prices until "usually" is the right word
local CUT = 0.15                        -- what Ebonhold's auction house keeps, until a sale of yours has shown the real number

local cache = setmetatable({}, { __mode = "v" })

local function Today()
  return floor(time() / 86400)
end

-- { low, count, when, usual, sure }, or nil when nobody has looked yet. low is nil if there was never one for sale. usual: the middle one of the last
-- days. sure: there were enough days to call it that.
function TP.Price(key)
  local text = key and TP.realm.prices[key]

  if not text then
    return nil
  elseif cache[text] then
    return cache[text]
  end

  local low, count, when, days = match(text, "^(%d*):(%d+):(%d+):(.*)$")

  if not low then
    TP.realm.prices[key] = nil
    return nil
  end

  local price, list = { low = tonumber(low), count = tonumber(count), when = tonumber(when), days = days }, {}

  for value in gmatch(days, "=(%d+)") do
    list[#list + 1] = tonumber(value)
  end

  -- the middle one: one strange day doesn't change it
  table.sort(list)
  price.usual = list[floor(#list / 2) + 1]
  price.sure = #list >= SURE
  cache[text] = price

  return price
end

-- the lowest price for one piece that was seen just now, and how many auctions there were. low = nil: none for sale. quiet: there are many
-- more to come, and the lists in the window can wait for the last one.
function TP.SavePrice(key, low, count, quiet, look)
  local old, days, today = TP.Price(key), {}, Today()
  local lowest = low

  for day, value in gmatch(old and old.days or "", "(%d+)=(%d+)") do
    day, value = tonumber(day), tonumber(value)

    if day == today then
      lowest = low and min(low, value) or value
    elseif day > today - DAYS then
      days[#days + 1] = day .. "=" .. value
    end
  end

  if lowest then
    days[#days + 1] = today .. "=" .. floor(lowest + 0.5)
  end

  low = low and floor(low + 0.5) or old and old.low
  TP.realm.prices[key] = format("%s:%d:%d:%s", low or "", count, time(), table.concat(days, ","))

  if look then
    TP.KeepLook(key, look)
  end

  if not quiet then
    TP.Turn()
  end
end

-- When somebody has last looked whether this is for sale: at the item itself, or at the whole auction house. 0: never. A strong thing with a V
-- has two prices, so both have to be known.
function TP.CheckedAt(key)
  local affix = TP.AffixKey(key)

  if affix and affix ~= key then
    return min(TP.CheckedAt(affix), TP.IsStrong(key) and TP.CheckedAt(TP.Base(key)) or time())
  end

  local price = TP.Price(key)

  return max(price and price.when or 0, TP.ScannedAt() or 0)
end

-- for how many items there is one
function TP.CountPrices()
  local count = 0

  for _ in pairs(TP.realm.prices) do
    count = count + 1
  end

  return count
end

-- What one piece is worth at the auction house: our own price first, then what other addons know. Returns the price, when it was seen, that's
-- nil for a price from another addon, and the key that it comes from. A thing with a V is worth what its V is worth. When it's a strong one, the
-- thing itself can be worth more.
function TP.Value(key)
  local affix = TP.AffixKey(key)
  local price = TP.Price(affix or key)

  if affix then
    local value, when = price and price.low, price and price.when
    local base, seen

    if affix ~= key and TP.IsStrong(key) then
      base, seen = TP.Value(TP.Base(key))
    end

    if base and base > (value or 0) then
      return base, seen, TP.Base(key)
    end

    return value, value and when, affix
  elseif price and price.low then
    return price.low, price.when, key
  end

  local link = TP.Link(key)
  local name, full = GetItemInfo(link)

  if not name then
    return nil
  end

  for _, look in ipairs({
    function() return _G.TSMAPI and _G.TSMAPI.GetItemValue and _G.TSMAPI:GetItemValue(full, "DBMinBuyout") end,
    function() return _G.Atr_GetAuctionPrice and _G.Atr_GetAuctionPrice(name) end,
  }) do
    local ok, value = pcall(look)

    if ok and tonumber(value) and tonumber(value) > 0 then
      return tonumber(value), nil, key
    end
  end

  return nil
end

-- What one piece usually costs, or nil when nobody can say that: what it has really sold for when enough players have told about it (Sold.lua), and otherwise the middle of the last days' lowest prices
local function Middle(key)
  local price = TP.Price(key)
  local real = TP.Really(key)

  return real and real.sure and real.price or price and price.sure and price.usual or nil
end

-- What something usually costs, and the words for what has this price: "It", or the V on it, or the thing itself without its V. nil as long as
-- there are only one or two days of prices.
function TP.Usual(key)
  local top = TP.Affix(key)
  local _, _, basis = TP.Value(key)

  return Middle(basis or key), not top and "It" or basis == TP.Base(key) and "The thing itself" or top.name
end

-- What a tome is worth because builds want it, see Wanted.lua, and how many do: only when that's more than what it usually costs. nil for
-- everything else.
local function Wish(key, sellers)
  local worth, wanted = TP.TomeWorth(key, sellers)
  local price = worth and TP.Price(key)

  if worth and worth > 0 and not (price and price.sure and price.usual >= worth) then
    return worth, wanted
  end
end

-- somebody's typo is no price to follow: what one usually costs, when unit is far below that
local function Typo(key, unit)
  local usual = Middle(key)

  return usual and unit < usual * 0.5 and usual or nil
end

-- Is that far too little for one piece? Then it returns what it usually costs, or what a tome is worth, and with that how many builds want it.
function TP.TooCheap(key, unit, sellers)
  local price = TP.Price(key)
  local worth, wanted = Wish(key, sellers or price and price.count)

  if worth and unit < worth * 0.5 then
    return worth, wanted
  end

  return Typo(key, unit)
end

-- For somebody who buys: what one piece costs at the auction house, whatever it's worth. Returns the same as TP.Value.
function TP.Costs(key)
  local value, when, basis = TP.Value(key)

  return value and (Typo(basis or key, value) or value), when, basis
end

-- For somebody who sells: what one piece is worth. The lowest price that was seen, unless that's far below what it usually costs, or below what a tome is worth to those
-- who need it for a build. All pages go by this one, so that they say the same. Returns the same as TP.Value, and TP.Wanted(item) when that has
-- made the price.
function TP.Fair(key)
  local value, when, basis = TP.Value(key)

  if not value then
    local worth, wanted = Wish(key)
    local real = not worth and TP.Really(key)

    -- nobody has ever looked here, but others have sold some
    if real then
      return real.price, time(), TP.AffixKey(key) or key
    end

    return worth, nil, worth and key or nil, wanted
  end

  local more, wanted = TP.TooCheap(basis or key, value)

  return more or value, when, basis, wanted
end

-- The auction house's share. Your own sales show the real one, see Mail.lua.
function TP.Cut()
  return TP.realm.cut or CUT
end

function TP.Net(copper)
  return floor(copper * (1 - TP.Cut()))
end

function TP.LearnCut(price, share)
  if price and share and price >= 1000 and share > 0 and share < price / 2 then
    TP.realm.cut = floor(share / price * 100 + 0.5) / 100
  end
end

-- a round price below or at another one, that people can remember: 12g 34s 56c gets 12g 34s
function TP.Round(copper)
  if copper >= 1000000 then
    return floor(copper / 10000) * 10000
  elseif copper >= 10000 then
    return floor(copper / 100) * 100
  end

  return floor(copper)
end

-- A good price for one piece of yours. rows: the auctions of that item that have a buyout, { unit, count, mine }, cheapest first.
-- Returns the price and why:
--   "first"  nobody sells one, so this is what it usually costs
--   "once"   nobody sells one, and this is the last price that was seen
--   "sold"   nobody sells one, and this is what it has really sold for in the last two days
--   "mine"   yours are the cheapest already, so the same price again
--   "gap"    very few are much cheaper than all others. They are gone soon, so it's a bit below the others.
--   "under"  a bit below the cheapest
--   "wanted" a tome that many builds want, and those that are cheaper are nearly given away
function TP.Advice(rows, key)
  local first, known = rows[1], TP.Price(key)
  local usual = Middle(key) or known and (known.usual or known.low)
  local real = TP.Really(key)
  local worth = Wish(key, #rows)

  if worth and not first then
    return worth, "wanted"
  elseif worth and not first.mine and first.unit < worth * 0.5 then
    -- after all of those that nearly cost nothing
    for _, row in ipairs(rows) do
      if row.unit >= worth * 0.5 and row.unit <= worth then
        return row.mine and floor(row.unit) or max(1, floor(row.unit) - 1), "wanted"
      end
    end

    return worth, "wanted"
  elseif not first and real then
    return real.price, "sold"
  elseif not first then
    return usual, usual and (known.sure and "first" or "once") or nil
  elseif first.mine then
    return floor(first.unit), "mine"
  end

  -- one or two that cost less than half of the usual price are a mistake or a bargain, but no price to go below
  for index = 1, 2 do
    local row, after = rows[index], rows[index + 1]

    if not row or not TP.TooCheap(key, row.unit) then
      break
    elseif not after or not TP.TooCheap(key, after.unit) then
      return after and (after.mine and floor(after.unit) or max(1, floor(after.unit) - 1)) or usual, "gap"
    end
  end

  local all, below = 0, 0

  for _, row in ipairs(rows) do
    all = all + row.count
  end

  for index = 1, #rows - 1 do
    local row, after = rows[index], rows[index + 1]

    below = below + row.count

    if below > all / 5 then
      break
    elseif after.unit >= row.unit * 1.6 and (not usual or not (known and known.sure or real and real.sure) or usual >= row.unit * 1.4) then
      return after.mine and floor(after.unit) or max(1, floor(after.unit) - 1), "gap"
    end
  end

  return max(1, floor(first.unit) - 1), "under"
end

TP.OnStart(function()
  for key in pairs(TP.realm.prices) do
    local price = TP.Price(key)

    -- in the test versions every ending had prices of its own
    if not price or time() - price.when > FORGET or TP.LowAffix(tonumber(match(key, ":(%-?%d+)$"))) then
      TP.realm.prices[key] = nil
    end
  end

  for key in pairs(TP.realm.looks) do
    if not TP.realm.prices[key] then
      TP.realm.looks[key] = nil
    end
  end
end)

-- What you have sold, from the auction house's mails

function TP.SaveSale(name, copper)
  local sold = TP.realm.sold[name] or { count = 0, sum = 0 }

  sold.count, sold.sum, sold.last = sold.count + 1, sold.sum + copper, time()
  TP.realm.sold[name] = sold
end
