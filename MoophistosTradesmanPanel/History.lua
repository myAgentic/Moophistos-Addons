-- The history of the auction house: what you've sold and bought, for how much, and what came back. All of it comes from the mails, at the moment when their
-- gold or items are taken out, no matter whether this panel, another addon or your own hand does that.

local _, TP = ...

local floor, max = math.floor, math.max
local format, lower, match = string.format, string.lower, string.match

local MOST, ROLL = 4000, 800            -- that many lines stay one by one. After that, so many of the oldest ones become sums for each item.
local PATIENCE = 12                     -- seconds until a mail that hasn't given anything out is forgotten
local OFFERS = 35 * 86400               -- how long it's remembered how many pieces an auction had
local DAY = 86400

-- One line: when|kind|pieces|price|what you got or paid|name|other player|your character|key. Kinds: s sold, b bought, x expired, c taken back. A mail about a
-- sale doesn't say how many pieces it was, so 0 stands for "nobody knows".

local parsed, from = {}, nil            -- the same as tables, and which list they're from

local function Lines()
  if type(TP.realm.history) ~= "table" then
    TP.realm.history = {}
  end

  return TP.realm.history
end

local function Parse(text)
  local when, kind, count, copper, net, name, other, who, key = match(text, "^(%d+)|(%a)|(%d+)|(%d+)|(%d+)|([^|]*)|([^|]*)|([^|]*)|(.*)$")

  return when and { when = tonumber(when), kind = kind, count = tonumber(count), copper = tonumber(copper), net = tonumber(net), name = name, small = lower(name), other = other, who = who, key
    = key ~= "" and key or nil } or nil
end

local function Entries()
  local lines = Lines()

  if from ~= lines or #parsed > #lines then
    parsed, from = {}, lines
  end

  for index = #parsed + 1, #lines do
    parsed[index] = Parse(lines[index]) or { when = 0, kind = "?", count = 0, copper = 0, net = 0, name = "?", small = "?", other = "", who = "" }
  end

  return parsed
end

local function Sums()
  if type(TP.realm.totals) ~= "table" then
    TP.realm.totals = {}
  end

  return TP.realm.totals
end

-- sold, pieces of those with a known count, their price, all that came in, bought, pieces, price, came back
local function ReadSum(text)
  local list = {}

  for number in string.gmatch(text or "", "%d+") do
    list[#list + 1] = tonumber(number)
  end

  return { sold = list[1] or 0, pieces = list[2] or 0, gross = list[3] or 0, net = list[4] or 0, bought = list[5] or 0, got = list[6] or 0, paid = list[7] or 0, back = list[8] or 0 }
end

local function Count(sum, one)
  if one.kind == "s" then
    sum.sold, sum.net = sum.sold + 1, sum.net + one.net

    if one.count > 0 then
      sum.pieces, sum.gross = sum.pieces + one.count, sum.gross + one.copper
    end
  elseif one.kind == "b" then
    sum.bought, sum.got, sum.paid = sum.bought + 1, sum.got + max(1, one.count), sum.paid + one.net
  elseif one.kind == "x" or one.kind == "c" then
    sum.back = sum.back + 1
  end
end

-- the oldest lines become sums, so that the list doesn't grow for ever
local function Roll()
  local lines, entries, sums = Lines(), Entries(), Sums()

  if #lines <= MOST then
    return
  end

  local open = {}

  for index = 1, ROLL do
    local one = entries[index]

    if one.kind ~= "?" then
      open[one.name] = open[one.name] or ReadSum(sums[one.name])
      Count(open[one.name], one)
    end
  end

  for name, sum in pairs(open) do
    sums[name] = format("%d,%d,%.0f,%.0f,%d,%d,%.0f,%d", sum.sold, sum.pieces, sum.gross, sum.net, sum.bought, sum.got, sum.paid, sum.back)
  end

  local rest = {}

  for index = ROLL + 1, #lines do
    rest[#rest + 1] = lines[index]
  end

  TP.realm.history = rest
end

local function Save(kind, count, copper, net, name, other, key)
  local lines = Lines()

  lines[#lines + 1] = format("%d|%s|%d|%.0f|%.0f|%s|%s|%s|%s", time(), kind, count, copper, net, (string.gsub(name, "|", "")), (string.gsub(other or "", "|", "")), TP.name, key or "")
  Roll()
  TP.Turn()
end

-- How many pieces an auction of yours had, by its name and price, because the mail doesn't say it. name|buyout -> count|when

local function Offers()
  if type(TP.me.offers) ~= "table" then
    TP.me.offers = {}
  end

  return TP.me.offers
end

local function Offer(name, buyout, count)
  if name and buyout and buyout > 0 then
    Offers()[format("%s|%.0f", name, buyout)] = format("%d|%d", count or 1, time())
  end
end

local function Pieces(name, copper)
  return tonumber(match(Offers()[format("%s|%.0f", name, copper)] or "", "^(%d+)")) or 0
end

-- Watching the mails. What is asked for is only written down once the server has given it.

local waiting = {}

local function Alike(index)
  local _, _, sender, subject, _, cod = GetInboxHeaderInfo(index)

  return format("%s/%s/%s", sender or "", subject or "", cod or 0)
end

local function Expect(index, place, save)
  -- a second try for the same thing
  for _, one in ipairs(waiting) do
    if one.index == index and one.place == place and one.mail == Alike(index) and one.shown == GetInboxNumItems() then
      one.at = GetTime()
      return
    end
  end

  waiting[#waiting + 1] = { index = index, place = place, mail = Alike(index), shown = (GetInboxNumItems()), at = GetTime(), save = save }
end

local function Given(one)
  local shown = (GetInboxNumItems())

  if shown < one.shown or Alike(one.index) ~= one.mail then
    return true, shown < one.shown
  elseif one.place then
    return not GetInboxItem(one.index, one.place)
  end

  return (select(5, GetInboxHeaderInfo(one.index)) or 0) == 0
end

local function Look()
  for index = #waiting, 1, -1 do
    if GetTime() - waiting[index].at > PATIENCE then
      table.remove(waiting, index)
    end
  end

  local at = 1

  while waiting[at] do
    local one = waiting[at]
    local shown = (GetInboxNumItems())

    if shown > one.shown then
      one.index, one.shown = one.index + shown - one.shown, shown
    end

    local yes, gone = Given(one)

    if yes then
      table.remove(waiting, at)
      TP.Safe(one.save)

      -- the mails behind it have moved up
      for _, other in ipairs(waiting) do
        if gone then
          other.shown = other.shown - 1
          other.index = other.index > one.index and other.index - 1 or other.index
        end
      end
    else
      at = at + 1
    end
  end
end

local function Money(index)
  local kind, name, other, bid, buyout = GetInboxInvoiceInfo(index)
  local money = select(5, GetInboxHeaderInfo(index)) or 0

  if TP.realm and kind == "seller" and name and money > 0 then
    local copper = (bid or 0) > 0 and bid or buyout or money
    local key = TP.FindKey(name)
    local count = Pieces(name, copper)

    -- what doesn't stack can only have been one
    if count == 0 and key and select(8, GetItemInfo(TP.Link(key))) == 1 then
      count = 1
    end

    Expect(index, nil, function() Save("s", count, copper, money, name, other, key) end)
  end
end

local function Item(index, place)
  local kind, _, other, bid, buyout = GetInboxInvoiceInfo(index)
  local name, _, count = GetInboxItem(index, place)
  local link = GetInboxItemLink(index, place)
  local _, _, sender, subject, _, cod = GetInboxHeaderInfo(index)
  local sort, word = TP.SortMail(sender or "", subject or "", cod or 0, nil, kind)
  local key = link and TP.Key(link)

  if not TP.realm or not name then
    return
  elseif sort == "buys" and kind == "buyer" then
    local copper = (bid or 0) > 0 and bid or buyout or 0

    Expect(index, place, function() Save("b", count or 1, copper, copper, name, other, key) end)
  elseif sort == "back" then
    Expect(index, place, function() Save(word == "Expired" and "x" or "c", count or 1, 0, 0, name, "", key) end)
  end
end

-- what lay in the auction house's sell slot, because it can be empty already when an auction starts
local slot

TP.On("NEW_AUCTION_UPDATE", function() slot = GetAuctionSellItemInfo() or slot end)

TP.OnStart(function()
  hooksecurefunc("TakeInboxMoney", function(index) TP.Safe(Money, index) end)
  hooksecurefunc("TakeInboxItem", function(index, place) TP.Safe(Item, index, place) end)
  hooksecurefunc("AutoLootMailItem", function(index)
    TP.Safe(Money, index)

    for place = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
      if GetInboxItem(index, place) then
        TP.Safe(Item, index, place)
      end
    end
  end)
  hooksecurefunc("StartAuction", function(_, buyout, _, stack) Offer(GetAuctionSellItemInfo() or slot, buyout, stack) end)

  for name, text in pairs(Offers()) do
    if time() - (tonumber(match(text, "|(%d+)$")) or 0) > OFFERS then
      TP.me.offers[name] = nil
    end
  end
end)

TP.On("MAIL_INBOX_UPDATE", Look)

TP.On("AUCTION_OWNED_LIST_UPDATE", function()
  for _, row in ipairs(TP.me and (TP.Own()) or {}) do
    if not row.sold then
      Offer(row.name, row.buyout, row.count)
    end
  end
end)

-- For the pages

-- The lines, newest first. what: "s", "b", "back" or nil for all. days: how far back, nil for everything. text: words in the name or the player
function TP.History(what, days, text)
  local list, entries = {}, Entries()
  local since = days and time() - days * DAY or 0

  for index = #entries, 1, -1 do
    local one = entries[index]

    if one.when >= since and one.kind ~= "?" and (not what or one.kind == what or what == "back" and (one.kind == "x" or one.kind == "c")) and (not text or text == ""
      or TP.HasWord(one.name .. " " .. one.other, text)) then
      list[#list + 1] = one
    end
  end

  return list
end

-- one sum for each item, and one for all of them: { name, key, sold, average = the price for one piece, net, bought, paid, cost = what one piece has cost you, back, rate =
-- how many of a hundred auctions have sold, result = what's left after your purchases }
function TP.Totals(days, text)
  local byName, list, all = {}, {}, ReadSum()
  local since = days and time() - days * DAY or 0

  if not days then
    for name, sum in pairs(Sums()) do
      byName[name] = ReadSum(sum)
      byName[name].name = name
    end
  end

  for _, one in ipairs(Entries()) do
    if one.when >= since and one.kind ~= "?" then
      local sum = byName[one.name] or ReadSum()

      byName[one.name], sum.name, sum.key, sum.last = sum, one.name, one.key or sum.key, one.when
      Count(sum, one)
    end
  end

  for name, sum in pairs(byName) do
    if not text or text == "" or TP.HasWord(name, text) then
      sum.small = lower(name)
      sum.average = sum.pieces > 0 and sum.gross / sum.pieces or nil
      sum.cost = sum.got > 0 and sum.paid / sum.got or nil
      sum.rate = sum.sold + sum.back > 0 and floor(sum.sold / (sum.sold + sum.back) * 100 + 0.5) or nil
      sum.result = sum.net - sum.paid
      list[#list + 1] = sum

      for _, part in ipairs({ "sold", "net", "bought", "paid", "back" }) do
        all[part] = all[part] + sum[part]
      end
    end
  end

  all.result = all.net - all.paid

  return list, all
end

local quick, quickAt = {}, nil

-- the sum for one name, for tooltips
function TP.TotalOf(name)
  if quickAt ~= #Lines() then
    quick, quickAt = {}, #Lines()

    for _, sum in ipairs((TP.Totals())) do
      quick[sum.name] = sum
    end
  end

  return quick[name or ""]
end
