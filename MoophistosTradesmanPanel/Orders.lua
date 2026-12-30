-- Orders on the DP market. An order is between two players: these items from the shop, for that much gold. The seller buys them on the
-- website after both have said yes, and the shop doesn't take anything back. So the panels of both of them write down what was agreed on
-- and when, for the GMs if it goes wrong, and "agreed" only shows when both panels know that both have said yes.
--
-- The panels tell each other by addon messages, whispered from one to the other. Both only ever say what's theirs: yes or no, "I have the
-- things", "let's call it off", "it all went through". What an order's state is follows from that, so it doesn't matter when a message
-- comes late, twice or not at all. They are repeated until the other panel has said that it got them:
--   1;ask;<order>;<number>;<b: I buy, s: I sell>;<gold for one DP>;<DP>;<gold>;<items, like 31x1,29x2>;<1: the gold is there>;<1: again>
--   1;say;<order>;<number>;<yes 0-2><seen><have><stop><fine><agreed>;<gold paid>;<items handed over>;<why not>
--   1;ack;<order>;<number>          got it
--   1;lost;<order>                  never heard of that one
-- Asking and saying yes also goes out as a real whisper, on a click, so it's in the log of the server.
--
-- The game only saves what an addon knows when you log out, so after a crash one side may have forgotten something. That's why every
-- panel says how its orders stand after each login, and why the numbers of the messages are made from the time.

local _, TP = ...

-- May a small part of the gold go first when a single item costs more than one trade can move? Nobody pays up front here, so such an item can't be
-- ordered.
TP.UP_FRONT = false

local ceil, floor, max, min, random = math.ceil, math.floor, math.max, math.min, math.random
local format, lower, match, sub = string.format, string.lower, string.match, string.sub

local Channel = TP.Channel
local PREFIX = "MTPdeal"
local LETTERS = 240                     -- the longest line. The game sends 255, but not all of that came through on Ebonhold.
local PAUSE = 3                         -- seconds between two whispers
local GAP = 0.6                         -- between two messages to other panels
local RETRY = { 8, 20, 60, 300 }        -- seconds until a message without an answer goes out again
local GIVE_UP = 259200                  -- three days after that nobody needs to hear about it any more
local ANSWER = 86400                    -- a day: how long an order waits for a yes
local WEEK = 604800
local OPEN, EACH = 30, 3                -- orders from others that can wait for your answer, and from one player
local KEEP = 40                         -- orders that are over and stay in the saved file
local RICH = 100000000                  -- gold: more than that nobody has, and the game can't write much bigger numbers
local MOST = floor(TP.CAP / 10000)      -- gold that one trade can move
local TRADE = 210000                    -- and that goes into one at the most when there are several items, because the seller has some gold already
local PLACES = 6                        -- different things in one trade
local SIGNS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

local lastAt = -PAUSE
local queue, sentAt = {}, 0             -- messages to other panels
local told = {}                         -- name -> when the last one went to them, so their "isn't online" can be hidden
local spoken = {}                       -- name in small letters -> when you've really whispered to them
local away = {}                         -- name -> when the game said that they aren't there

-- All of them: number -> { with, role, first, items, dp, price, gold, at, mine, theirs, n, acked, heard, deal, over, log, ... }
--   role: what you do, "buy" or "sell". first: you have asked. mine, theirs: { yes, sees, have, stop, fine }
--   n: number of your last message, acked: the last one that the other panel has got, heard: the number of theirs
--   deal: when it was agreed on. over: why it's over. paid, got: what has changed hands. log: { { time, text }, ... }
--   public: who has said the price in public, and when, see Public.lua: { who, line, at, where }
local function Orders()
  return TP.me.orders
end

local function Note(order, text)
  order.log[#order.log + 1] = { time(), text }
  order.last = time()

  -- how it began stays: the public price, and who has asked for what
  if #order.log > 40 then
    table.remove(order.log, 3)
  end
end

-- How it stands: "asked" (they have to answer), "offered" (you have to), "wait" (their panel hasn't confirmed your yes), "agreed",
-- "ready" (the seller has the things) or "over"
function TP.OrderState(order)
  if order.over then
    return "over"
  elseif order.deal then
    return (order.role == "sell" and order.mine or order.theirs).have and "ready" or "agreed"
  elseif order.mine.yes and order.theirs.yes then
    return "wait"
  end

  return order.first and "asked" or "offered"
end

-- the next thing is up to you
function TP.OrderWaits(order)
  local state = TP.OrderState(order)

  return state == "offered" or order.deal and not order.over and (order.theirs.stop and not order.mine.stop or state == "ready"
    and order.role == "buy" and not order.mine.fine) or false
end

-- the list: those that wait for you, then the other open ones, then the old ones. all: also the open ones of your other characters, with order.of = their name. Those are only for
-- looking at, because an order is between two characters.
function TP.Orders(all)
  local list = {}

  for id, order in pairs(Orders()) do
    if not order.away then
      order.id = id
      list[#list + 1] = order
    end
  end

  for name, person in pairs(all and TP.realm.people or {}) do
    for id, order in pairs(name ~= TP.name and type(person.orders) == "table" and person.orders or {}) do
      if type(order) == "table" and type(order.at) == "number" and type(order.items) == "table" and not order.over and not order.away then
        list[#list + 1] = setmetatable({ id = name .. id, of = name }, { __index = order })
      end
    end
  end

  local function Rank(order)
    return order.over and 3 or order.of and 2.5 or TP.OrderWaits(order) and 1 or 2
  end

  table.sort(list, function(a, b)
    if Rank(a) ~= Rank(b) then
      return Rank(a) < Rank(b)
    elseif a.at ~= b.at then
      return a.at > b.at
    end

    return a.id < b.id
  end)

  return list
end

function TP.OrdersWaiting()
  local count = 0

  for _, order in pairs(Orders()) do
    count = count + (TP.OrderWaits(order) and 1 or 0)
  end

  return count
end

-- What still has to change hands: page -> how many, and gold
function TP.OrderRest(order)
  local rest, some = {}, false

  for page, count in pairs(order.items) do
    local left = count - (order.got[page] or 0)

    if left > 0 then
      rest[page], some = left, true
    end
  end

  return rest, max(0, order.gold - order.paid), some
end

-- what some of an order's items cost, in gold
local function Worth(order, items)
  local sum = 0

  for page, count in pairs(items) do
    sum = sum + count * TP.Good(page).dp * order.price
  end

  return sum
end

-- Shares things out over as many trades as it takes, the way the shop lists them. ahead: gold that has been paid for them already. Returns the items
-- and the gold of the first trade, how many trades there are, and whether that one is only gold for what comes later.
local function Split(order, rest, ahead)
  local pieces, at, trades, first = {}, 1, 0, nil

  for _, good in ipairs(TP.Goods()) do
    for _ = 1, rest[good.page] or 0 do
      pieces[#pieces + 1] = good
    end
  end

  while at <= #pieces do
    local items, sum, some = {}, -ahead, false

    while pieces[at] do
      local page, cost = pieces[at].page, pieces[at].dp * order.price

      items[page] = (items[page] or 0) + 1

      if sum + cost > (some and TRADE or MOST) or TP.Places(items) > PLACES then
        items[page] = items[page] > 1 and items[page] - 1 or nil
        break
      end

      sum, at, some = sum + cost, at + 1, true
    end

    -- this one alone is too much: the odd part of its gold goes first, then full trades, and the item comes with the last one
    if not some then
      local odd = (pieces[at].dp * order.price - ahead) % TRADE

      sum = odd > 0 and odd or TRADE
      ahead = ahead + sum
    else
      sum, ahead = max(0, sum), max(0, -sum)
    end

    trades = trades + 1
    first = first or { items, sum, not some }
  end

  return first[1], first[2], trades, first[3]
end

-- One trade only moves so much gold, and six things. A bigger order goes through in several trades, and each of them is fair by itself: some of the
-- items, and exactly the gold that these cost. there: what the seller has put into the window so far, when that may be a part (page -> how many).
-- Returns the items and the gold of the next trade, how many trades are still to come, and whether this one is only gold for what comes later.
function TP.OrderPart(order, there)
  local rest, gold, some = TP.OrderRest(order)
  local ahead = max(0, Worth(order, rest) - gold)       -- paid already for something that hasn't been handed over yet

  if there then
    local left, more = {}, false

    for page, count in pairs(rest) do
      if count > (there[page] or 0) then
        left[page], more = count - (there[page] or 0), true
      end
    end

    local sum = more and max(0, Worth(order, there) - ahead) or gold

    if sum <= MOST then
      return there, sum, more and 1 + select(3, Split(order, left, max(0, ahead - Worth(order, there)))) or 1, false
    end
  end

  if not some then
    return rest, min(gold, MOST), max(1, ceil(gold / MOST)), false
  end

  local items, sum, trades, alone = Split(order, rest, ahead)

  -- the last one settles whatever is still open
  return items, trades == 1 and min(gold, MOST) or sum, trades, alone
end

-- Can this be traded without anybody giving something first? Not when a single item costs more than one trade can move. Returns true, or false and
-- why not.
function TP.CanTrade(items, price)
  for _, good in ipairs(not TP.UP_FRONT and TP.Goods() or {}) do
    if (items[good.page] or 0) > 0 and good.dp * price > MOST then
      return false, format("%s costs %s gold, and one trade can't move more than %s. So nobody can pay it safely.", good.name,
        TP.Number(good.dp * price), TP.Number(MOST))
    end
  end

  return true
end

-- your orders as a seller that aren't done yet, the oldest first
local function Selling()
  local list = {}

  for id, order in pairs(Orders()) do
    if order.role == "sell" and order.deal and not order.over then
      order.id = id
      list[#list + 1] = order
    end
  end

  table.sort(list, function(a, b)
    if a.deal ~= b.deal then
      return a.deal < b.deal
    end

    return a.id < b.id
  end)

  return list
end

-- the things that you need for those orders: page -> how many
function TP.OrderedGoods()
  local sum = {}

  for _, order in ipairs(Selling()) do
    for page, count in pairs((TP.OrderRest(order))) do
      sum[page] = (sum[page] or 0) + count
    end
  end

  return sum
end

-- What you have to buy, and what is in your bags already: { { order, all, lines = { { good, need, there }, ... } }, ... }. When there
-- isn't enough of something for everybody, the oldest order gets it.
function TP.Shelf()
  local shelf, bags = {}, {}

  for _, order in ipairs(Selling()) do
    local one, rest = { order = order, lines = {}, all = true }, TP.OrderRest(order)

    for _, good in ipairs(TP.Goods()) do
      local need = rest[good.page]

      if need then
        bags[good.page] = bags[good.page] or TP.InBags(good)

        local there = min(need, bags[good.page])

        bags[good.page] = bags[good.page] - there
        one.lines[#one.lines + 1] = { good = good, need = need, there = there, order = order }
        one.all = one.all and there == need
      end
    end

    shelf[#shelf + 1] = one
  end

  return shelf
end

-- Messages

local function Digit(value)
  return value == nil and 0 or value and 1 or 2
end

local function Text(order)
  if (order.first or order.deal) and not order.known and not order.over then
    return format("1;ask;%s;%d;%s;%d;%d;%d;%s;%d;%d", order.id, order.n, order.role == "buy" and "b" or "s", order.price, order.dp, order.gold,
      TP.WriteGoods(order.items), order.cash and 1 or 0, order.deal and 1 or 0)
  end

  local mine = order.mine

  return format("1;say;%s;%d;%d%d%d%d%d%d;%d;%s;%s", order.id, order.n, Digit(mine.yes), mine.sees and 1 or 0, mine.have and 1 or 0,
    mine.stop and 1 or 0, mine.fine and 1 or 0, order.deal and 1 or 0, order.paid, TP.WriteGoods(order.got), order.why or "")
end

local function Post(name, text)
  if #queue < 60 then
    queue[#queue + 1] = { name, text }
  end
end

-- the other panel has to hear about this
local function Tell(order)
  order.n, order.try, order.due = max(order.n + 1, time()), 0, GetTime()
  TP.Changed()
end

local function Pump()
  local now = GetTime()

  if queue[1] and now - sentAt >= GAP then
    local one = table.remove(queue, 1)

    sentAt, told[one[1]] = now, now
    SendAddonMessage(PREFIX, one[2], "WHISPER", one[1])
  end
end

local function Work()
  TP.After(0.5, Work)
  Pump()

  local now = GetTime()

  for id, order in pairs(Orders()) do
    if order.acked < order.n and now >= (order.due or 0) and (not order.over or time() - (order.last or 0) < GIVE_UP) then
      order.id = id
      order.try = (order.try or 0) + 1

      -- somebody who isn't there gets it when they show up in the channel, or after a while
      order.due = now + (away[order.with] and now - away[order.with] < 60 and RETRY[#RETRY] or RETRY[min(order.try, #RETRY)])
        * (0.9 + 0.2 * random())
      Post(order.with, Text(order))
    end
  end
end

-- somebody is back: what they've missed goes out now
Channel.OnHere(function(name)
  away[name] = nil

  for _, order in pairs(TP.me and Orders() or {}) do
    if order.with == name then
      order.seen = time()

      if order.acked < order.n then
        order.due = min(order.due or 0, GetTime() + 2 + 3 * random())
      end
    end
  end
end)

-- What happens with an order

local function Over(order, why)
  if order.over then
    return
  end

  order.over = why

  -- called off before the seller has bought anything: the DP are free again, and the buyer still needs the things
  if order.deal and why == "both" and not (order.role == "sell" and order.mine or order.theirs).have and next(order.got) == nil then
    TP.Reserve(order.role, order.items, order.dp, true)
  end

  TP.Changed()
end

-- When you've found somebody for what you asked for, the others who have offered the same don't have to wait for an answer, and you can't say yes
-- to the same thing twice.
local function LetGo(done)
  if done.role ~= "buy" then
    return
  end

  local want = TP.MyTrade("want")
  local need = want and (TP.ReadGoods(want.items)) or {}

  for _, order in pairs(Orders()) do
    if order ~= done and order.role == "buy" and TP.OrderState(order) == "offered" then
      local gone = not want

      for page, count in pairs(order.items) do
        gone = gone or done.items[page] and count > (need[page] or 0) or false
      end

      if gone then
        TP.AnswerOrder(order, false, "taken")
      end
    end
  end
end

-- both have said yes, and both panels know it
local function Close(order)
  order.deal = time()
  Note(order, "Both panels have confirmed the order.")
  TP.Reserve(order.role, order.items, order.dp)
  LetGo(order)
  TP.Say(order.role == "sell" and "Agreed with %s. Buy the items on the website now, the shopping list helps you."
    or "Agreed with %s. They buy your items on the website now, so keep %s gold ready.", order.with, TP.Number(order.gold))
  PlaySound("TellMessage")

  if order.role == "sell" and TP.ShowShopping then
    TP.ShowShopping()
  end
end

local function Finish(order)
  if order.mine.fine and order.theirs.fine and not order.over then
    Note(order, "Both say that everything went through.")
    Over(order, "done")
    TP.Say("Your order with %s is done. You can review them on the page DP market.", order.with)
  elseif order.mine.stop and order.theirs.stop and not order.over then
    Note(order, "Both have called it off.")
    Over(order, "both")
  end
end

-- a real whisper about an order, with as many of the names as fit into one
local function Whisper(order, start, stop)
  local text

  for most = 20, 1, -1 do
    text = start .. TP.NameGoods(order.items, most) .. stop

    if #text <= LETTERS then
      break
    end
  end

  lastAt = GetTime()
  SendChatMessage(sub(text, 1, LETTERS), "WHISPER", nil, order.with)
end

local function Sum(order)
  return format(". That's %d DP for %s gold.", order.dp, TP.Number(order.gold))
end

-- Is the gold for it there, as far as this panel knows? A yes is binding, and so is what you've asked for, so what your other orders still cost is
-- promised already. but: the order that this is about. Returns that, how much gold is free, and how much of it all is promised.
function TP.GoldFor(gold, but)
  local _, sum = TP.Everybody()
  local promised = 0

  for _, order in pairs(Orders()) do
    if order ~= but and order.role == "buy" and not order.over and order.mine.yes then
      promised = promised + max(0, order.gold - order.paid)
    end
  end

  local free = max(0, floor(sum / 10000) - promised)

  return free >= gold, free, promised
end

-- The same for your DP, as far as your offer says how many you have. What you've offered to others counts as gone, as long as they can say yes.
-- Returns nil when there's no offer of yours.
function TP.DPFor(dp, but)
  local mine = TP.MyTrade("dp")

  if not mine then
    return nil
  end

  local free = mine.amount

  -- all of your characters sell the same DP
  for _, person in pairs(TP.realm.people) do
    for _, order in pairs(type(person.orders) == "table" and person.orders or {}) do
      if order ~= but and order.role == "sell" and not order.over and not order.deal and order.mine.yes then
        free = free - order.dp
      end
    end
  end

  return free >= dp, max(0, free)
end

-- Asks somebody. role: what you do, "buy" or "sell". Returns the order, or false and why not.
function TP.NewOrder(with, role, items, price)
  local text = TP.WriteGoods(items)
  local list, dp, pieces = TP.ReadGoods(text)
  local open, things = 0, 0

  for _ in pairs(list) do
    things = things + 1
  end

  if pieces == 0 then
    return false, "Pick something first."
  elseif things > TP.DP_THINGS then
    return false, format("%d different items is the most for one order.", TP.DP_THINGS)
  elseif not price or price < 1 then
    return false, "How much gold for one DP?"
  elseif dp * price > RICH then
    return false, "Nobody has that much gold."
  elseif not TP.CanTrade(list, price) then
    return false, select(2, TP.CanTrade(list, price))
  elseif lower(with) == lower(TP.name) then
    return false, "That's you."
  end

  local public, secret = TP.PublicPrice(with, role, price, list)

  if not public then
    return false, secret
  elseif GetTime() - lastAt < PAUSE then
    return false, "One moment, not so fast."
  end

  for _, order in pairs(Orders()) do
    if TP.OrderState(order) == "asked" then
      open = open + 1

      if order.with == with and TP.WriteGoods(order.items) == text then
        return false, format("You have asked %s about that already. Give them a moment to answer.", with)
      end
    end
  end

  if open >= 10 then
    return false, "You have asked ten players already. Wait for their answers, or take some of it back."
  end

  local id = ""

  repeat
    id = ""

    for _ = 1, 6 do
      local at = random(#SIGNS)

      id = id .. sub(SIGNS, at, at)
    end
  until not Orders()[id]

  local order = { id = id, with = with, role = role, first = true, items = list, dp = dp, price = price, gold = dp * price, at = time(),
    mine = { yes = true }, theirs = {}, n = 0, acked = 0, heard = 0, paid = 0, got = {}, log = {}, last = time(), public = public }

  Note(order, TP.PublicWords(public))
  order.cash = role == "buy" and TP.GoldFor(order.gold) or false
  Orders()[id] = order
  Note(order, format("%s has accepted the terms and asked %s: %s%s", TP.name, with, TP.NameGoods(list), Sum(order)))
  Whisper(order, role == "buy" and "Hi! I'd like to order from your DP: " or "Hi! I can get you this from the DP shop: ",
    format("%s (Moophisto's Tradesman Panel, order %s)", Sum(order), id))
  Tell(order)

  return order
end

-- Your answer. why: "taken" when somebody else was faster. Returns true, or false and why not.
function TP.AnswerOrder(order, yes, why)
  if TP.OrderState(order) ~= "offered" then
    return false, "This order doesn't wait for your answer any more."
  elseif yes and order.strange then
    return false, "Your panels have different shop prices. The older one needs an update first."
  elseif yes and not TP.CanTrade(order.items, order.price) then
    return false, select(2, TP.CanTrade(order.items, order.price))
  elseif yes and not TP.MayAgree(order) then
    return false, select(2, TP.MayAgree(order))
  elseif yes and GetTime() - lastAt < PAUSE then
    return false, "One moment, not so fast."
  end

  order.mine.yes = yes and true or false
  order.mine.sees = true

  if yes then
    order.why = nil

    -- it wasn't when they asked, but it is now
    if not order.public and TP.OrderPublic(order) then
      order.public = TP.OrderPublic(order)
      Note(order, TP.PublicWords(order.public))
    end

    Note(order, format("%s has accepted the terms and said yes to %s: %s%s", TP.name, order.with, TP.NameGoods(order.items), Sum(order)))
    Whisper(order, "Agreed: ", format("%s (Moophisto's Tradesman Panel, order %s)", Sum(order), order.id))
  else
    order.why = why
    Note(order, format("%s has said no.", TP.name))
    Over(order, why or "declined")
  end

  Tell(order)

  return true
end

-- You've asked and nobody has said yes yet, or you've said yes and their panel hasn't confirmed it, and you don't want it any more.
function TP.Withdraw(order, why)
  local state = TP.OrderState(order)

  if state == "asked" or state == "wait" then
    order.mine.yes = false
    order.why = why
    Note(order, state == "wait" and (why == "late" and format("The panel of %s hasn't confirmed it for a day.", order.with)
      or format("%s has taken the yes back before it was confirmed.", TP.name)) or why == "late" and "Nobody has answered for a day."
      or format("%s has taken it back before there was an answer.", TP.name))
    Over(order, why or "withdrawn")
    Tell(order)
  end
end

-- has the other player been heard in the last day? Returns that, and when it was
function TP.HeardLately(order)
  local at = max(order.seen or 0, order.at)

  return Channel.Here(order.with) or time() - at < ANSWER, at
end

local function Counts(order)
  return order.deal and not order.over
end

-- the seller has the things and can hand them over. alone: the panel has seen them in the bags
function TP.HaveItems(order, alone)
  if Counts(order) and order.role == "sell" and not order.mine.have then
    order.mine.have = true
    Note(order, format(alone and "The items are in the bags of %s." or "%s has the items.", TP.name))
    Tell(order)
  end
end

-- An order that counts is only off when both want that. on: you do, or you don't any more.
function TP.CallOff(order, on)
  if Counts(order) and (order.mine.stop or false) ~= on then
    order.mine.stop = on or nil
    Note(order, format(on and "%s wants to call it off." or "%s wants to go on with it after all.", TP.name))

    -- their panel says that it's off already, so nobody has to say yes to that any more
    if on and order.theirs.yes == false then
      order.theirs.stop = true
    end

    Tell(order)
    Finish(order)
  end
end

-- you've got what's yours
function TP.AllGood(order)
  if Counts(order) and not order.mine.fine then
    order.mine.fine = true
    Note(order, format("%s says that everything went through.", TP.name))
    Tell(order)
    Finish(order)
  end
end

-- Off your list. One that counts can only be put away when nothing has happened for a week.
function TP.MayPutAway(order)
  return order.over and true or time() - (order.last or 0) > WEEK
end

function TP.PutAway(order)
  if TP.MayPutAway(order) then
    if not order.over then
      Note(order, "Put away unfinished.")
      Over(order, "gone")
    end

    order.away = true
    TP.Changed()

    return true
  end

  return false, "You can put it away when nothing has happened for a week."
end

-- it was for this order
local function Count(order, gold, items)
  for page, count in pairs(items) do
    order.got[page] = min(order.items[page] or 0, (order.got[page] or 0) + count)
  end

  order.paid = order.paid + gold

  local _, left, some = TP.OrderRest(order)

  -- all of it has gone through the window, so nobody has to say so any more
  if left == 0 and not some then
    order.mine.fine = true
    Note(order, "Everything has changed hands.")
    Over(order, "done")
    TP.Say("Your order with %s is done. You can review them on the page DP market.", order.with)
  end

  Tell(order)
end

-- The trade window has closed, and this much gold and these things have changed hands. That's always written down. It counts for the order when
-- it's what the order says (fits), or when you say so, because people also trade other things with each other.
function TP.Traded(order, gold, items, fits)
  if gold <= 0 and next(items) == nil then
    return
  end

  local buyer, seller = order.role == "buy" and TP.name or order.with, order.role == "sell" and TP.name or order.with
  local goods = next(items) and TP.NameGoods(items) or "nothing"

  Note(order, format("Trade window: %s gave %s, %s gave %s gold.", seller, goods, buyer, TP.Number(gold)))

  if fits then
    return Count(order, gold, items)
  end

  TP.UI.Ask({ false, "Was that for your order?" }, format("You've just traded with %s, but it isn't what your order says: %s for %s gold.", order.with, goods,
    TP.Number(gold)), "Yes, for the order", function()
      Note(order, format("%s says that this was for the order.", TP.name))
      Count(order, gold, items)
    end, "No, something else")
end

-- the open orders with somebody: those that are ready first, then the oldest
function TP.OrdersWith(name)
  local list = {}

  for id, order in pairs(Orders()) do
    if Counts(order) and name and lower(order.with) == lower(name) then
      order.id = id
      list[#list + 1] = order
    end
  end

  table.sort(list, function(a, b)
    local first, second = TP.OrderState(a) == "ready", TP.OrderState(b) == "ready"

    if first ~= second then
      return first
    elseif a.deal ~= b.deal then
      return a.deal < b.deal
    end

    return a.id < b.id
  end)

  return list
end

-- What other panels say

local got = {}

local function Ack(sender, id, number)
  Post(sender, format("1;ack;%s;%d", id, number))
end

function got.ask(sender, id, rest)
  local number, role, price, dp, gold, goods, cash, again = match(rest, "^(%d+);([bs]);(%d+);(%d+);(%d+);([%dx,]+);([01]);([01])$")
  local known = Orders()[id]

  number, price, dp, gold = tonumber(number), tonumber(price), tonumber(dp), tonumber(gold)

  if known or not number then
    -- they haven't heard that we have it
    if known and number and known.with == sender then
      Ack(sender, id, number)
    end

    return
  elseif TP.IsHidden(sender) then
    return
  end

  local open, theirs = 0, 0

  for _, order in pairs(Orders()) do
    if TP.OrderState(order) == "offered" then
      open = open + 1
      theirs = theirs + (order.with == sender and 1 or 0)
    end
  end

  local items, ours, pieces, strange = TP.ReadGoods(goods)

  if open >= OPEN or theirs >= EACH or pieces == 0 and not strange or price < 1 or gold < 1 or gold > RICH then
    return
  end

  local order = { id = id, with = sender, role = role == "b" and "sell" or "buy", first = false, items = items, dp = dp, price = price,
    gold = gold, at = time(), mine = {}, theirs = { yes = true }, n = 0, acked = 0, heard = number, paid = 0, got = {}, log = {},
    last = time(), known = true, cash = cash == "1", strange = strange or ours ~= dp or dp * price ~= gold, again = again == "1" }

  Orders()[id] = order
  order.public = TP.PublicPrice(sender, order.role, price, items)

  if order.public then
    Note(order, TP.PublicWords(order.public))
  end

  -- the one who asks has to hear about it, too, or they wait for nothing
  if order.strange then
    order.why = "old"
    Tell(order)
  end

  Note(order, order.again and format("The panel of %s says that this is agreed already: %s%s", sender, TP.NameGoods(items), Sum(order))
    or format("%s has accepted the terms and asked %s: %s%s", sender, TP.name, TP.NameGoods(items), Sum(order)))
  Ack(sender, id, number)
  PlaySound("TellMessage")
  TP.Say(order.role == "sell" and "%s wants to order %s for %s gold. It's on the page DP market, under My orders."
    or "%s can get you %s for %s gold. It's on the page DP market, under My orders.", sender, TP.NameGoods(items, 3),
    TP.Number(gold))
  TP.Changed()
end

function got.say(sender, id, rest)
  local number, yes, sees, have, stop, fine, agreed, paid, goods, why = match(rest,
    "^(%d+);([012])([01])([01])([01])([01])([01]);(%d+);([%dx,]*);(%a*)$")
  local order = Orders()[id]

  number, paid = tonumber(number), tonumber(paid)

  if not number or order and order.with ~= sender then
    return
  elseif not order then
    return Post(sender, format("1;lost;%s", id))
  end

  Ack(sender, id, number)
  order.known = true

  if number <= order.heard then
    return
  end

  order.heard = number

  local mine, theirs = order.mine, order.theirs


  if why == "old" and not order.deal then
    order.strange = true
  end

  if not order.deal then
    -- before the order counts, both can still say no
    if yes == "2" and not order.over then
      theirs.yes = false
      order.why = why ~= "" and why or nil

      if why == "late" then
        Note(order, "Nobody has answered for a day.")
        Over(order, "late")
      else
        Note(order, format(order.first and "%s has said no." or "%s has taken it back.", sender))
        Over(order, order.first and (why == "taken" and "taken" or "declined") or "withdrawn")
        TP.Say(order.first and "%s has said no to your order." or "%s has taken the order back.", sender)
      end
    elseif yes == "1" and order.first and mine.yes and not theirs.yes and not order.over then
      theirs.yes, mine.sees = true, true
      Note(order, format("%s has accepted the terms and said yes.", sender))
      Close(order)
      Tell(order)
    elseif yes == "1" and sees == "1" and mine.yes and not order.over then
      theirs.sees = true
      Close(order)
      Tell(order)
    end
  elseif not order.over and agreed == "0" then
    if yes == "2" and theirs.yes then
      -- their panel has forgotten that it was agreed on, and now they've said no
      theirs.yes = false
      Note(order, format("The panel of %s says that this order is off.", sender))
      TP.Say("The panel of %s says that your order is off, but you had agreed on it. Better whisper them.", sender)
    elseif yes == "1" then
      Tell(order)                       -- they don't know yet that it's agreed
    end
  end

  if order.deal then
    if have == "1" and not theirs.have and order.role == "buy" then
      theirs.have = true
      Note(order, format("%s has the items.", sender))

      if not order.over then
        PlaySound("TellMessage")
        TP.Say("%s has your items: %s. Meet up and pay %s gold.", sender, TP.NameGoods(order.items, 4),
          TP.Number(max(0, order.gold - order.paid)))
      end
    end

    if (stop == "1") ~= (theirs.stop or false) and not order.over then
      theirs.stop = stop == "1" or nil
      Note(order, format(theirs.stop and "%s wants to call it off." or "%s wants to go on with it after all.", sender))
      PlaySound("TellMessage")
      TP.Say(theirs.stop and "%s wants to call your order off. It's only off when you say yes to that." or "%s wants to go on with your order.",
        sender)
    end

    if fine == "1" and not theirs.fine then
      theirs.fine = true

      if not order.over then
        Note(order, format("%s says that everything went through.", sender))
      end
    end

    -- Both have seen the same trade window. What the other panel says only counts when it's to their own disadvantage: the seller has got more gold,
    -- or the buyer has more of the items. The rest is only a claim.
    local handed = TP.ReadGoods(goods)

    if order.role == "buy" then
      order.paid = max(order.paid, min(paid, order.gold))
    else
      for page, count in pairs(handed) do
        if order.items[page] then
          order.got[page] = min(order.items[page], max(order.got[page] or 0, count))
        end
      end
    end

    order.claim = { paid = paid, items = handed }

    Finish(order)
  end

  TP.Changed()
end

function got.ack(sender, id, rest)
  local order, number = Orders()[id], tonumber(match(rest, "^(%d+)$"))

  if order and number and order.with == sender then
    order.known = true
    order.acked = max(order.acked, min(number, order.n))
    TP.Changed()
  end
end

-- their panel doesn't know this order. If it's still open, it gets all of it once more.
function got.lost(sender, id)
  local order = Orders()[id]

  if not order or order.with ~= sender then
    return
  elseif order.over or not (order.first or order.deal) then
    order.acked = order.n
  elseif order.known then
    order.known = false
    Note(order, format("The panel of %s didn't know this order any more and gets it once more.", sender))
    Tell(order)
  end
end

TP.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "WHISPER" or type(text) ~= "string" or not sender or sender == "" or not TP.me then
    return
  end

  local word, id, rest = match(text, "^1;(%a+);(%w%w%w%w%w%w);?(.*)$")

  if word and got[word] then
    local order = Orders()[id]

    away[sender] = nil

    if order and order.with == sender then
      order.seen = time()
    end

    got[word](sender, id, rest)
  end
end)

-- A message to a player who isn't there gets an answer from the game that nobody has asked for.
local function NotThere(text)
  local name = Channel.NotThere(text)

  if name then
    for known, at in pairs(told) do
      if lower(known) == lower(name) and GetTime() - at < 5 then
        away[known] = GetTime()

        return GetTime() - (spoken[lower(known)] or -5) >= 5    -- when you've whispered yourself, you want to know
      end
    end
  end

  return false
end

-- once in a while: what is late, and what lies in the bags
local bagsAt

local function Look()
  TP.After(2, Look)

  for id, order in pairs(Orders()) do
    local state = TP.OrderState(order)

    order.id = id

    if time() - order.at > ANSWER and state == "asked" or state == "wait" and time() - (order.last or order.at) > ANSWER then
      TP.Withdraw(order, "late")
    elseif time() - order.at > ANSWER and state == "offered" then
      Note(order, "Nobody has answered for a day.")
      Over(order, "late")
    end
  end

  if bagsAt ~= TP.turn then
    bagsAt = TP.turn

    for _, one in ipairs(TP.Shelf()) do
      if one.all and #one.lines > 0 then
        TP.HaveItems(one.order, true)
      end
    end
  end
end

-- What was saved could be anything, so everything that isn't an order goes.
local function Check(order)
  if type(order) ~= "table" or type(order.with) ~= "string" or order.role ~= "buy" and order.role ~= "sell" then
    return false
  end

  for _, name in ipairs({ "dp", "price", "gold", "at", "n", "acked", "heard", "paid" }) do
    if type(order[name]) ~= "number" then
      return false
    end
  end

  for _, name in ipairs({ "items", "mine", "theirs", "got", "log" }) do
    if type(order[name]) ~= "table" then
      return false
    end
  end

  for _, list in ipairs({ order.items, order.got }) do
    for page, count in pairs(list) do
      if not TP.Good(page) or type(count) ~= "number" then
        return false
      end
    end
  end

  for _, line in ipairs(order.log) do
    if type(line) ~= "table" or type(line[1]) ~= "number" or type(line[2]) ~= "string" then
      return false
    end
  end

  return true
end

TP.OnStart(function()
  local old = {}

  for id, order in pairs(Orders()) do
    if type(id) ~= "string" or not match(id, "^%w%w%w%w%w%w$") or not Check(order) then
      Orders()[id] = nil
    else
      order.id, order.due, order.try = id, nil, nil

      if order.over then
        old[#old + 1] = order
      elseif order.deal or order.mine.yes then
        Channel.Want()                  -- so that the other one sees when you're there
        Tell(order)
      end
    end
  end

  table.sort(old, function(a, b) return (a.last or 0) > (b.last or 0) end)

  for index = KEEP + 1, #old do
    Orders()[old[index].id] = nil
  end

  hooksecurefunc("SendChatMessage", function(_, kind, _, name)
    if kind == "WHISPER" and type(name) == "string" then
      spoken[lower(name)] = GetTime()
    end
  end)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text) return NotThere(text) end)
  TP.After(6, Work)
  TP.After(4, Look)
end)

-- What it's called when an order is over, and in what color
TP.OVER = { done = { "Done", "GREEN" }, declined = { "Said no", "GREY" }, withdrawn = { "Taken back", "GREY" },
  both = { "Called off by both", "GREY" }, late = { "No answer for a day", "GREY" }, taken = { "Somebody was faster", "GREY" },
  gone = { "Unfinished", "ORANGE" } }

-- the times in a ticket are the server's kind: UTC
function TP.UTC(when)
  return date("!%Y-%m-%d %H:%M UTC", when)
end

-- the text of an order for a ticket or to be kept: who, what, for how much, and everything that has happened
function TP.OrderText(order)
  local lines = { format("Order %s. Seller: %s. Buyer: %s.", order.id, order.role == "sell" and TP.name or order.with,
    order.role == "buy" and TP.name or order.with), TP.NameGoods(order.items) .. Sum(order) }

  for _, line in ipairs(order.log) do
    lines[#lines + 1] = format("%s: %s", TP.UTC(line[1]), line[2])
  end

  return table.concat(lines, "\n")
end
