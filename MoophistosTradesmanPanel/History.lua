-- The history of the auction house: what you've sold and bought, for how much, and what came back. All of it comes from the mails, at the moment when their
-- gold or items are taken out, no matter whether this panel, another addon or your own hand does that. A sale is in it earlier: from the moment when the game says that somebody has bought it.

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

-- Sales that the game has told you about, and whose gold isn't out of the mailbox yet: { { when, name, count, copper = about what it went for }, ... }, for each of your characters

local function Fresh(person)
  person = person or TP.me

  if type(person.fresh) ~= "table" then
    person.fresh = {}
  end

  return person.fresh
end

-- its gold is here, so it isn't on its way any more. Returns when it was sold, if anybody knows.
local function Arrived(name, copper)
  local list, found = Fresh(), nil

  for index, one in ipairs(list) do
    if one.name == name and (not found or one.copper == copper and list[found].copper ~= copper) then
      found = index
    end
  end

  return found and table.remove(list, found).when or nil
end

-- Everything that all of your characters have sold since then, as far as it's known how many pieces it was: { { key, count, copper, when }, ... }. Those whose gold still lies in the mailbox, too.
function TP.SalesSince(since)
  local list, entries = {}, Entries()

  for at = #entries, 1, -1 do
    local one = entries[at]

    if one.when < since then
      break
    elseif one.kind == "s" and one.count > 0 and one.copper > 0 then
      local key = one.key or TP.FindKey(one.name)

      list[#list + 1] = key and { key = key, count = one.count, copper = one.copper, when = one.when } or nil
    end
  end

  for _, person in pairs(TP.realm.people) do
    for _, one in ipairs(type(person) == "table" and type(person.fresh) == "table" and person.fresh or {}) do
      local key = (tonumber(one.when) or 0) >= since and (tonumber(one.count) or 0) > 0 and (tonumber(one.copper) or 0) > 0 and TP.FindKey(one.name)

      list[#list + 1] = key and { key = key, count = one.count, copper = one.copper, when = one.when } or nil
    end
  end

  return list
end

-- The last things that were sold, the newest first: { { name, count, copper, when }, ... }, on all of your characters, those whose gold still lies in the mailbox, too. No buyers.
function TP.LastSales(most)
  local list, entries = {}, Entries()

  for _, person in pairs(TP.realm.people) do
    for _, one in ipairs(type(person) == "table" and type(person.fresh) == "table" and person.fresh or {}) do
      list[#list + 1] = { name = one.name, count = one.count, copper = one.copper, when = tonumber(one.when) or 0 }
    end
  end

  local found = 0

  for at = #entries, 1, -1 do
    local one = entries[at]

    if found >= most then
      break
    elseif one.kind == "s" then
      found, list[#list + 1] = found + 1, { name = one.name, count = one.count, copper = one.copper, when = one.when }
    end
  end

  table.sort(list, function(a, b) return a.when > b.when end)

  for index = #list, most + 1, -1 do
    list[index] = nil
  end

  return list
end

local function Save(kind, count, copper, net, name, other, key)
  local lines = Lines()
  local when = kind == "s" and Arrived(name, copper) or time()
  local line = format("%d|%s|%d|%.0f|%.0f|%s|%s|%s|%s", when, kind, count, copper, net, (string.gsub(name, "|", "")), (string.gsub(other or "", "|", "")), TP.name, key or "")
  local at = #lines + 1

  -- the lines stay in the order of their times
  while at > 1 and #lines - at < 200 and (tonumber(match(lines[at - 1], "^%d+")) or 0) > when do
    at = at - 1
  end

  table.insert(lines, at, line)

  if at < #lines then
    parsed = {}
  end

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

-- what it was, most likely: the cheapest one of this name that's up. Returns how many pieces and the price, or nothing.
local function Guess(name)
  local count, copper

  for id, text in pairs(Offers()) do
    local what, buyout = match(id, "^(.*)|(%d+)$")
    local pieces, when = match(text, "^(%d+)|(%d+)$")

    pieces, buyout = tonumber(pieces), tonumber(buyout)

    if what == name and pieces and buyout and time() - tonumber(when) < 2 * DAY + 3600 and (not copper or buyout / max(1, pieces) < copper / max(1, count)) then
      count, copper = pieces, buyout
    end
  end

  return count, copper
end

local sold                              -- how the game says that somebody has bought something of yours, as a pattern

TP.On("CHAT_MSG_SYSTEM", function(text)
  if not sold and type(_G.ERR_AUCTION_SOLD_S) == "string" then
    sold = "^" .. string.gsub(string.gsub(_G.ERR_AUCTION_SOLD_S, "[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"), "%%s", "(.+)") .. "$"
  end

  local name = sold and TP.me and type(text) == "string" and match(text, sold)

  if name then
    local list, count, copper = Fresh(), Guess(name)

    list[#list + 1] = { when = time(), name = (string.gsub(name, "|", "")), count = count or 0, copper = copper or 0 }

    -- after a month its mail is gone, too
    while #list > 200 or list[1] and time() - (tonumber(list[1].when) or 0) > 31 * DAY do
      table.remove(list, 1)
    end

    TP.Turn()
  end
end)

local function Pieces(name, copper)
  return tonumber(match(Offers()[format("%s|%.0f", name, copper)] or "", "^(%d+)")) or 0
end

-- Watching the mails that another addon or your own hand empties. What is asked for is only written down once the server has given it. That comes in two steps: first the gold or the item is
-- out, and a moment later the empty mail leaves the list. So a list that got shorter says nothing yet about the next one that has been asked for.

local waiting, leaving, last = {}, {}, 0          -- leaving: the empty ones that are still on the list, last: how many there were at the last look

local function Alike(index)
  local _, _, sender, subject, _, cod = GetInboxHeaderInfo(index)

  return format("%s/%s/%s", sender or "", subject or "", cod or 0)
end

local function Empty(index)
  local _, _, _, _, money, _, _, items = GetInboxHeaderInfo(index)

  return (money or 0) == 0 and (items or 0) == 0
end

local function Expect(index, place, save)
  -- a second try for the same thing
  for _, one in ipairs(waiting) do
    if one.index == index and one.place == place and one.mail == Alike(index) then
      one.at = GetTime()
      return
    end
  end

  last = (GetInboxNumItems())
  waiting[#waiting + 1] = { index = index, place = place, mail = Alike(index), at = GetTime(), save = save }
end

local function Shift(from, by)
  for _, list in ipairs({ waiting, leaving }) do
    for _, one in ipairs(list) do
      one.index = one.index > from and one.index + by or one.index
    end
  end
end

-- one mail less than before: which one was it?
local function Gone()
  for at, one in ipairs(leaving) do
    if Alike(one.index) ~= one.mail or not Empty(one.index) then
      table.remove(leaving, at)

      return Shift(one.index, -1)
    end
  end

  -- not an empty one, so it has given everything and left at once
  for round = 1, 2 do
    for at, one in ipairs(waiting) do
      if round == 2 or Alike(one.index) ~= one.mail then
        table.remove(waiting, at)
        TP.Safe(one.save)

        return Shift(one.index, -1)
      end
    end
  end
end

local function Look()
  local shown = (GetInboxNumItems())

  for _, list in ipairs({ waiting, leaving }) do
    for at = #list, 1, -1 do
      if GetTime() - list[at].at > PATIENCE then
        table.remove(list, at)
      end
    end
  end

  if #waiting > 0 or #leaving > 0 then
    -- new mail comes in at the front
    if shown > last then
      Shift(0, shown - last)
    end

    for _ = shown + 1, last do
      Gone()
    end

    for at = #waiting, 1, -1 do
      local one = waiting[at]

      if Alike(one.index) == one.mail and (one.place and not GetInboxItem(one.index, one.place) or not one.place and (select(5, GetInboxHeaderInfo(one.index)) or 0) == 0) then
        table.remove(waiting, at)
        TP.Safe(one.save)

        if Empty(one.index) then
          leaving[#leaving + 1] = { index = one.index, mail = one.mail, at = GetTime() }
        end
      end
    end
  end

  last = shown
end

-- what gets written down when the gold in this mail comes out, or nil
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

    return function() Save("s", count, copper, money, name, other, key) end
  end
end

-- the same for the thing at this place in it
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

    return function() Save("b", count or 1, copper, copper, name, other, key) end
  elseif sort == "back" then
    return function()
      Save(word == "Expired" and "x" or "c", count or 1, 0, 0, name, "", key)

      if key and TP.Returns.Meant(word) then
        TP.Returns.Came(key, count or 1)
        TP.Excess.Came(key, count or 1)
      end
    end
  end
end

-- kind: "money", "item" or "all", as in Mail.lua. run(place, save) for each thing that will be written down.
local function Each(kind, index, place, run)
  local save = kind ~= "item" and Money(index)

  if save then
    run(nil, save)
  end

  for at = place or 1, kind == "money" and 0 or place or ATTACHMENTS_MAX_RECEIVE or 16 do
    save = GetInboxItem(index, at) and Item(index, at)

    if save then
      run(at, save)
    end
  end
end

-- For "Collect all mail", which knows best when it has got something: what's to be written down then, as a list of functions
function TP.MailNotes(kind, index, place)
  local notes = {}

  Each(kind, index, place, function(_, save) notes[#notes + 1] = save end)

  return notes
end

-- somebody else takes something out
local function Watch(kind, index, place)
  if TP.taking ~= GetTime() then
    TP.Safe(Each, kind, index, place, function(at, save) Expect(index, at, save) end)
  end
end

-- what lay in the auction house's sell slot, because it can be empty already when an auction starts
local slot

TP.On("NEW_AUCTION_UPDATE", function() slot = GetAuctionSellItemInfo() or slot end)

TP.OnStart(function()
  hooksecurefunc("TakeInboxMoney", function(index) Watch("money", index) end)
  hooksecurefunc("TakeInboxItem", function(index, place) Watch("item", index, place) end)
  hooksecurefunc("AutoLootMailItem", function(index) Watch("all", index) end)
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

  -- what has just been sold is on top, with its gold still on its way
  for who, person in pairs((not what or what == "s") and TP.realm.people or {}) do
    for _, one in ipairs(type(person) == "table" and type(person.fresh) == "table" and person.fresh or {}) do
      if type(one) == "table" and tonumber(one.when) and one.when >= since and type(one.name) == "string" and (not text or text == "" or TP.HasWord(one.name, text)) then
        list[#list + 1] = { when = one.when, kind = "s", fresh = true, count = tonumber(one.count) or 0, copper = tonumber(one.copper) or 0, net = TP.Net(tonumber(one.copper) or 0), name = one.name,
          small = lower(one.name), other = "", who = who, key = TP.FindKey(one.name) }
      end
    end
  end

  local fresh = #list

  for index = #entries, 1, -1 do
    local one = entries[index]

    if one.when >= since and one.kind ~= "?" and (not what or one.kind == what or what == "back" and (one.kind == "x" or one.kind == "c")) and (not text or text == ""
      or TP.HasWord(one.name .. " " .. one.other, text)) then
      list[#list + 1] = one
    end
  end

  if fresh > 0 then
    local place = {}

    for index, one in ipairs(list) do
      place[one] = index
    end

    table.sort(list, function(a, b)
      if a.when ~= b.when then
        return a.when > b.when
      end

      return place[a] < place[b]
    end)
  end

  return list
end

-- what has sold since midnight: how many auctions, and what's left of it after the fee
function TP.SoldToday()
  local now = date("*t")
  local from, count, copper = time() - now.hour * 3600 - now.min * 60 - now.sec, 0, 0

  for _, one in ipairs(TP.History("s", 1)) do
    if one.when >= from then
      count, copper = count + 1, copper + one.net
    end
  end

  return count, copper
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
