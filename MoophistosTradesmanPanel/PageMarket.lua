-- The page DP market: who sells DP for gold, who needs something from the shop, and your orders

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor = math.floor
local format = string.format

local LINK = "github.com/myAgentic/Moophistos-Addons"
local view = { show = "sellers", words = "", chosen = {} }
local form, pick = {}, { items = {}, kind = "all", words = "" }
local reviews, rate                     -- small windows of their own

-- how a player is seen by others, short
local function Score(name)
  local good, bad, denied = TP.Reviews(name)
  local parts = {}

  if good > 0 then
    parts[#parts + 1] = format("%s%d good|r", UI.GREEN, good)
  end

  if bad > 0 then
    parts[#parts + 1] = format("%s%d bad|r", UI.RED, bad)
  end

  if denied > 0 then
    parts[#parts + 1] = format("%s%d denied|r", UI.ORANGE, denied)
  end

  return #parts > 0 and table.concat(parts, ", ") or UI.GREY .. "none yet|r"
end

local function Gold(gold)
  return TP.DPGold(gold)
end

local Whisper = TP.Whisper

-- The reviews of one player

-- the names of the other characters: "Moo, Milkshake and 2 more"
local function Others(list, sure)
  local names = {}

  for _, one in ipairs(list) do
    names[#names + 1] = one.sure == sure and one.name or nil
  end

  return #names > 0 and table.concat(names, ", ", 1, math.min(#names, 4)) .. (#names > 4 and format(" and %d more", #names - 4) or "") or nil
end

local function RefreshReviews()
  local name = reviews.name
  local good, bad, denied, list, others = TP.Reviews(name)
  local mine, chosen = TP.realm.people[name] ~= nil, nil
  local sure, unsure = Others(others, true), Others(others, false)

  for _, one in ipairs(list) do
    one.tip = one.no and format("%s says that this isn't true.", mine and TP.name or name) or one.older and format("%s has written a newer one, and that "
      .. "one counts.", one.author) or one.good and not one.sure and format("%s says that %s is another character of theirs, but %s hasn't said so. Good "
      .. "ones only count when both do.", name, one.about, one.about) or not one.counts and "Only one player tells this so far, so it doesn't count yet."
      or nil

    if reviews.chosen and one.author == reviews.chosen.author and one.about == reviews.chosen.about then
      chosen = one
    end
  end

  reviews.also:SetText(sure and format("%s for all characters: %s, %s", mine and "They count" or "Counts", name, sure) or unsure
    and format("%s says that these are theirs, too: %s", name, unsure) or "")

  reviews.chosen = chosen
  reviews.list.selected = chosen
  reviews.list:Set(list)
  reviews.title:SetText(mine and "Your reviews" or format("Reviews of %s", name))
  reviews.sum:SetText(#list == 0 and (mine and "Nobody has reviewed you yet." or format("Nobody has reviewed %s yet.", name))
    or good + bad + denied == 0 and "No reviews that count yet." or format("%d good, %d bad%s", good, bad, denied > 0
    and format(", %d denied by %s", denied, mine and "you" or name) or ""))
  UI.Show(reviews.deny, mine)
  UI.Enable(reviews.deny, chosen and not chosen.good and not chosen.no)
end

local function ShowReviews(name)
  if not reviews then
    reviews = UI.Popup("TradesmanPanelReviews", 560, 332, "")
    UI.Rim(reviews)
    reviews.sum = UI.Label(reviews, "GameFontHighlightSmall", 20, -42, 520)
    reviews.also = UI.Label(reviews, "GameFontHighlightSmall", 20, -56, 520)
    reviews.also:SetHeight(12)

    for _, one in ipairs({ { 24, 100, "Review" }, { 214, 90, "From" }, { 308, 90, "About" }, { 402, 76, "When" } }) do
      UI.Label(reviews, "GameFontNormalSmall", one[1], -73, one[2]):SetText(one[3])
    end

    reviews.list = UI.List(reviews, 14, -88, 532, 9, 18, { { 10, 186 }, { 200, 90 }, { 294, 90 }, { 388, 76 }, { 464, 50 } }, function(row, one)
      row.icon:Hide()
      row.text[1]:SetText((one.good and UI.GREEN or UI.RED) .. one.text .. "|r")
      row.text[2]:SetText(one.author)
      row.text[3]:SetText(one.about)
      row.text[4]:SetText(TP.Ago(one.day * 86400 + 43200))
      row.text[5]:SetText(one.no and UI.ORANGE .. "denied|r" or one.older and UI.GREY .. "older|r" or not one.counts and UI.GREY .. "not sure|r" or "")
    end, function(one)
      reviews.chosen = one
      RefreshReviews()
    end)
    UI.Label(reviews, "GameFontDisableSmall", 20, -260, 520):SetText("Other players write these after an order, and nobody checks them. A friend can "
      .. "write a good one, too, so look at who it is.")
    reviews.deny = UI.Push(reviews, "That isn't true", 18, -296, 140, function()
      TP.Deny(reviews.chosen.author, reviews.chosen.about)
      RefreshReviews()
    end)
    UI.Quiet(reviews.deny)
    UI.Tip(reviews.deny, "That isn't true", "Click a review first. Everybody then sees that you say it isn't true.")
    UI.Quiet(UI.Push(reviews, "Close", 432, -296, 110, function() reviews:Hide() end))
  end

  reviews.name, reviews.chosen = name, nil
  TP.AskReviews({ name })
  RefreshReviews()
  reviews:Show()
end

-- Your review of an order

local function ShowRate(order)
  if not rate then
    rate = UI.Popup("TradesmanPanelRate", 420, 264, "")
    UI.Rim(rate)
    rate.what = UI.Label(rate, "GameFontHighlightSmall", 20, -40, 380)
    rate.ticks = {}

    for index = 1, 6 do
      rate.ticks[index] = UI.Tick(rate, 22, -62 - (index - 1) * 20, 340, "", function()
        rate.chosen = rate.list[index]
        rate.Refresh()
      end, true)
    end

    UI.Label(rate, "GameFontDisableSmall", 20, -186, 380):SetText("Everybody with this panel can see it, with your name. A later one replaces it.")
    rate.send = UI.Push(rate, "Send the review", 18, -226, 180, function()
      local ok, why = TP.Rate(rate.order, rate.chosen)

      rate:Hide()
      TP.Tell(ok and format("Your review of %s is out.", rate.order.with) or why, not ok)
    end)
    UI.Golden(rate.send)
    UI.Quiet(UI.Push(rate, "Cancel", 208, -226, 110, function() rate:Hide() end))

    rate.Refresh = function()
      for index, tick in ipairs(rate.ticks) do
        local what = rate.list[index]

        UI.Show(tick, what)
        tick:SetChecked(what ~= nil and rate.chosen == what)
        tick.label:SetText(what and TP.VERDICTS[what][1] or "")
      end

      UI.Enable(rate.send, rate.chosen)
    end
  end

  rate.order, rate.list, rate.chosen = order, TP.VerdictsFor(order), order.review
  rate.title:SetText(format("How was it with %s?", order.with))
  rate.what:SetText(format("%s for %s.", TP.NameGoods(order.items, 3, true), Gold(order.gold)))
  rate.Refresh()
  rate:Show()
end

-- Picking things from the shop: for your request, for an order from a seller, or for an offer to somebody who asks

-- With all of your characters or with one? An offer that's there already keeps what it has, and a new one is like the last one.
local function Whose(mine)
  if mine then
    return mine.only
  end

  return not TP.opt.all and TP.name or nil
end

local function OpenPick(mode, who, items, price)
  pick.open, pick.mode, pick.who = true, mode, who
  pick.items, pick.most = {}, mode == "offer" and items or nil
  pick.kind, pick.fresh = "all", true
  pick.only = mode == "want" and Whose(TP.MyTrade("want")) or nil

  for page, count in pairs(items or {}) do
    pick.items[page] = count
  end

  -- An order always goes by the price that one of you has said in public. Only for your own request you say what you pay, and what sellers want is a good start.
  local _, middle = TP.DPPrice()

  pick.fixed = mode ~= "want" and price or nil
  price = price and price > 0 and price or middle
  pick.price:SetText(price and tostring(price) or "")
  pick.input:SetText("")
  form.open = false
end

-- your request: a new one, or the one that's on the list
local function OpenWant()
  local mine = TP.MyTrade("want")

  OpenPick("want", nil, mine and (TP.ReadGoods(mine.items)) or nil, mine and mine.price)
end

local function ClosePick()
  pick.open = false
  pick.price:ClearFocus()
  pick.input:ClearFocus()
end

-- one more or one less
local function Step(good, by)
  local most = pick.most and (pick.most[good.page] or 0) or TP.GOODS_MOST
  local count = math.max(0, math.min((pick.items[good.page] or 0) + by, most))

  pick.items[good.page] = count > 0 and count or nil
end

local function PickSum()
  local _, dp, pieces = TP.ReadGoods(TP.WriteGoods(pick.items))
  local price = pick.fixed or tonumber(pick.price:GetText()) or 0

  return dp, pieces, price
end

local function Refuse(why)
  TP.Tell(why, true)
end

-- What goes along with an offer or a request that isn't public yet: the text for the golden button, what to know before, and the line for the world chat. one: the way it's going to be
local function Going(kind, one)
  if TP.IsPublic(one) then
    return "Put it on the list", {}
  end

  local ok, why = TP.CanShout(kind, one)

  return "Say it in /world and list it", ok and {} or { why }, (TP.ShoutLine(kind, one))
end

-- What to know about an order, the worst first: the other one has bad reviews, there isn't enough, the price isn't the one you've asked for, or it takes more than one
-- trade. A yes is binding, so all of this comes before it. order: one, or what's in the form so far. who: the other one, when the order doesn't say it.
local function Worries(order, who)
  local list, selling = {}, order.role == "sell"
  local mine = TP.MyTrade(selling and "dp" or "want")
  local _, middle = TP.DPPrice()
  local _, gold, trades, ahead = TP.OrderPart(order)

  local function Add(text, ...)
    list[#list + 1] = format(text, ...)
  end

  who = who or order.with

  local _, bad, _, all = TP.Reviews(who or "?")

  for _, one in ipairs(who and bad > 0 and all or {}) do
    if not one.good and one.counts then
      Add("%s%s has %s:|r %s, %s, %s.", UI.RED, who, TP.Plural(bad, "bad review"), one.text, one.author, TP.Ago(one.day * 86400 + 43200))
      break
    end
  end

  if selling and not order.deal then
    local enough, free = TP.DPFor(order.dp, order)

    if enough == false then
      Add("Your offer only has %s DP left, and this takes %s.", TP.Number(free), TP.Number(order.dp))
    end
  elseif not selling then
    local enough, free, promised = TP.GoldFor(math.max(0, order.gold - order.paid), order)

    if not enough and promised > 0 then
      Add("Only %s of your gold is free, %s is promised already.", TP.Number(free), TP.Number(promised))
    elseif not enough then
      Add("You only have %s gold in all.", TP.Number(free))
    end
  end

  if order.deal then
    -- the price has been agreed on
  elseif selling and mine and order.price < mine.price then
    Add("That's only %s for one DP. You ask for %s.", Gold(order.price), Gold(mine.price))
  elseif not selling and mine and mine.price > 0 and order.price > mine.price then
    Add("That's %s for one DP. You've asked for %s.", Gold(order.price), Gold(mine.price))
  elseif not selling and middle and order.price > middle * 1.2 then
    Add("That's %s for one DP. Others sell for %s.", Gold(order.price), Gold(middle))
  end

  if ahead then
    Add("That takes %d trades, because one can't move that much gold. The first one is only gold: %s.", trades, Gold(gold))
  elseif trades > 1 then
    Add(selling and "That takes %d trades. In each one you get exactly the gold for the items in it." or "That takes %d trades. In each one you get "
      .. "items for exactly their price.", trades)
  end

  return list
end

local function GoOnPick()
  local dp, pieces, price = PickSum()
  local names, items = TP.NameGoods(pick.items, 4, true), pick.items
  local who, mode = pick.who, pick.mode

  if pieces == 0 then
    return Refuse("Pick something first.")
  elseif price < 1 then
    return Refuse("How much gold do you pay for one DP? The rules want an exact price.")
  end

  local sum = format("%s. %s DP for %s gold, %s for one.", names, TP.Number(dp), TP.Number(dp * price), TP.Number(price))

  if mode == "want" then
    local mine = TP.MyTrade("want")
    local yes, worries, line = Going("want", { mine = true, items = items, dp = dp, price = price, said = mine and mine.said })

    TP.Terms("Your request: " .. sum, yes, function()
      local ok, why = TP.PutWant(items, price, pick.only)

      if not ok then
        return Refuse(why)
      end

      ClosePick()
      view.show, view.fresh = "seekers", true

      if TP.GoPublic("want") then
        TP.Tell(TP.Channel.Trouble() and "Saved, but nobody else sees it yet." or format("Your request is %s.", TP.OfferedFrom(TP.MyTrade("want"))))
      end
    end, worries, line)
  else
    TP.Terms(format(mode == "order" and "Your order from %s: %s" or "Your offer to %s: %s", who, sum), mode == "order" and "Send the order"
      or "Send the offer", function()
        local order, why = TP.NewOrder(who, mode == "order" and "buy" or "sell", items, price)

        if not order then
          return Refuse(why)
        end

        ClosePick()
        view.show, view.fresh, view.chosen.orders = "orders", true, order
        TP.Tell(format("Sent to %s. You see the answer here.", who))
      end, Worries({ role = mode == "order" and "buy" or "sell", items = items, got = {}, dp = dp, price = price, gold = dp * price, paid = 0 }, who))
  end
end

local function BuildPick(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, TP.HIGH, 0.92)
  local kinds, widths = { { "all", "All", 34 } }, { belt = 60, mount = 50, job = 76, bag = 98, travel = 50, other = 46 }

  UI.Gild(box.back, "dark")
  UI.Rim(box)
  pick.box = box

  for _, kind in ipairs(TP.GOODS_KINDS) do
    kinds[#kinds + 1] = { kind[1], kind[2], widths[kind[1]] }
  end

  pick.title = UI.Label(box, "GameFontNormalLarge", 14, -10, 420)
  pick.input = UI.Input(box, 508, -8, 158, 30, "Search", function(text) pick.words, pick.fresh = text, true end)
  pick.everybody = UI.Everybody(box, 252, -6, 226, pick)
  pick.choice = UI.Choice(box, 12, -34, kinds, function() return pick.kind end, function(kind) pick.kind, pick.fresh = kind, true end)

  for _, one in ipairs({ { "Item", 26, 200 }, { "Who gets it", 262, 160 }, { "DP", 432, 40, "RIGHT" }, { "How many", 492, 80, "CENTER" },
    { "Gold", 580, 62, "RIGHT" } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -61, one[3], one[4]):SetText(one[1])
  end

  pick.list = UI.List(box, 1, -76, TP.WIDE - 2, 10, 20, { { 25, 230 }, { 261, 168 }, { 431, 40, "RIGHT" }, { 517, 30, "CENTER" },
    { 579, 62, "RIGHT" } }, function(row, good)
      if not row.less then
        row.less = UI.Flat(row, 492, -2, 22, function() Step(row.item, -1) end)
        row.less:Paint("-")
        row.more = UI.Flat(row, 550, -2, 22, function() Step(row.item, 1) end)
        row.more:Paint("+", true)
      end

      local count = pick.items[good.page] or 0

      row.icon:SetTexture(TP.GoodIcon(good))
      row.text[1]:SetText((count > 0 and UI.GOLD or "") .. good.name)
      row.text[2]:SetText(UI.GREY .. (pick.ready[good.page] and format("%s%s has it already|r", UI.GREEN, pick.who) or good.whose))
      row.text[3]:SetText(tostring(good.dp))
      row.text[4]:SetText(count > 0 and tostring(count) or UI.GREY .. "0|r")

      local each = select(3, PickSum())

      row.text[5]:SetText(each > 0 and (count > 0 and "" or UI.GREY) .. TP.Number(math.max(1, count) * good.dp * each) .. (count > 0 and "" or "|r") or "")
      UI.Show(row.less, count > 0)
      UI.Show(row.more, count < (pick.most and (pick.most[good.page] or 0) or TP.GOODS_MOST))
    end, function(good) Step(good, 1) end)
  pick.none = UI.Label(box, "GameFontHighlightSmall", 80, -140, TP.WIDE - 160, "CENTER")
  pick.what = UI.Label(box, "GameFontHighlightSmall", 14, -282, 648)
  pick.what:SetHeight(24)
  pick.what:SetJustifyV("TOP")
  pick.lead = UI.Label(box, "GameFontHighlightSmall", 14, -315, 130)
  pick.lead:SetText("Gold for one DP")
  pick.price = UI.Count(box, 112, -310, 56, 5, function() end)
  pick.sum = UI.Label(box, "GameFontHighlight", 180, -314, 486)
  pick.go = UI.Golden(UI.Push(box, "Go on", 12, -340, 180, GoOnPick))
  UI.Quiet(UI.Push(box, "Cancel", 200, -340, 110, ClosePick))

  -- where the prices are from, or a warning
  pick.note = UI.Label(box, "GameFontDisableSmall", 324, -340, 342)
  pick.note:SetHeight(24)
end

local function RefreshPick()
  local seller = pick.mode == "order" and TP.Seller(pick.who)
  local dp, pieces, price = PickSum()
  local goods = {}

  pick.ready = seller and seller.items or {}

  for _, good in ipairs(TP.Goods(pick.kind ~= "all" and pick.kind or nil, pick.words)) do
    if not pick.most or pick.most[good.page] then
      goods[#goods + 1] = good
    end
  end

  pick.title:SetText(pick.mode == "want" and "What do you need?" or pick.mode == "order" and format("Order from %s", pick.who)
    or format("What can you get for %s?", pick.who))
  -- an order is between two characters, only a request can be one of all of yours
  UI.Show(pick.everybody, pick.mode == "want")
  pick.everybody:Read()
  pick.choice:Refresh()
  pick.list:Set(goods, pick.fresh)
  pick.fresh = false
  pick.none:SetText(#goods > 0 and "" or "Nothing like that in the shop.")
  pick.what:SetText(pieces > 0 and TP.NameGoods(pick.items, nil, true) or UI.GREY .. "Click an item, or its plus, to add one of it.|r")
  UI.Show(pick.price, not pick.fixed)
  UI.Show(pick.lead, not pick.fixed)
  pick.sum:ClearAllPoints()
  pick.sum:SetPoint("TOPLEFT", pick.fixed and 14 or 180, -314)

  local each = pick.fixed and format("%s for one DP. ", Gold(price)) or ""
  local text = each .. (dp > 0 and price > 0 and format("%s DP, that's %s.", TP.Number(dp), Gold(dp * price))
    or dp > 0 and format("%s DP.", TP.Number(dp)) or "") .. (price == 0 and " What do you pay? The rules want an exact price." or "")

  local fine, why = TP.CanTrade(pick.items, price)
  local worries = dp > 0 and price > 0 and fine and Worries({ role = pick.mode == "offer" and "sell" or "buy", items = pick.items, got = {}, dp = dp,
    price = price, gold = dp * price, paid = 0 }, pick.who) or {}

  if seller and dp > seller.amount then
    text, fine = format("%sThat's %s DP, and %s only sells %s.|r", UI.ORANGE, TP.Number(dp), pick.who, TP.Number(seller.amount)), false
  elseif not fine then
    text = UI.ORANGE .. why .. "|r"
  end

  pick.note:SetText(worries[1] and UI.ORANGE .. worries[1] .. "|r" or format("DP prices from the shop for Fresh I on %s.%s", TP.SHOP_DATE, pick.mode == "want"
    and " Your request goes into the world chat, too." or ""))
  pick.sum:SetText(text)
  UI.Look(pick.go, pick.who and TP.Shady(pick.who) and "quiet" or "golden")
  UI.Enable(pick.go, pieces > 0 and price > 0 and fine)
  pick.go:SetText(pick.mode == "want" and "Put it on the list" or (pick.mode == "order" and "Order it" or "Offer it") .. (dp * price > 0
    and format(" for %s", TP.Coins(dp * price * 10000)) or ""))
end

-- Selling DP

local function OpenForm()
  local mine = TP.MyTrade("dp")
  local _, middle = TP.DPPrice()

  form.open, pick.open = true, false
  form.amount:SetText(mine and mine.amount > 0 and tostring(mine.amount) or "")
  form.price:SetText(mine and tostring(mine.price) or middle and tostring(middle) or "")
  form.show, form.only = not mine or mine.show, Whose(mine)
  form.amount:SetFocus()
end

local function CloseForm()
  form.open = false
  form.amount:ClearFocus()
  form.price:ClearFocus()
end

local function GoOnForm()
  local amount, price, show = tonumber(form.amount:GetText()) or 0, tonumber(form.price:GetText()) or 0, form.show

  if amount < 1 or price < 1 then
    return Refuse(amount < 1 and "How many DP do you sell?" or "How much gold do you want for one DP?")
  end

  local mine = TP.MyTrade("dp")
  local yes, worries, line = Going("dp", { mine = true, amount = amount, price = price, said = mine and mine.said })

  TP.Terms(format("Your offer: %s DP for %s gold each. That's %s gold for all of them.", TP.Number(amount), TP.Number(price),
    TP.Number(amount * price)), yes, function()
      local ok, why = TP.PutDP(amount, price, show, form.only)

      if not ok then
        return Refuse(why)
      end

      CloseForm()
      view.show, view.fresh = "sellers", true

      if TP.GoPublic("dp") then
        TP.Tell(TP.Channel.Trouble() and "Saved, but nobody else sees it yet." or format("Your DP are %s.", TP.OfferedFrom(TP.MyTrade("dp"))))
      end
    end, worries, line)
end

local function BuildForm(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, 262, 0.92)

  UI.Gild(box.back, "dark")
  UI.Rim(box)

  form.box = box
  UI.Label(box, "GameFontNormalLarge", 16, -14, 640):SetText("Sell DP")
  UI.Label(box, "GameFontHighlightSmall", 16, -38, 640):SetText("Players tell you which items from Ebonhold's shop they need. You buy them "
    .. "there with your DP, hand them over in the game, and get the gold.")
  UI.Label(box, "GameFontNormalSmall", 16, -78, 180):SetText("How many DP do you sell?")
  form.amount = UI.Count(box, 22, -94, 70, 5, function() end)
  UI.Label(box, "GameFontNormalSmall", 216, -78, 180):SetText("Gold for one DP")
  form.price = UI.Count(box, 222, -94, 70, 5, function() end)
  form.hint = UI.Label(box, "GameFontHighlightSmall", 306, -98, 356)
  form.sum = UI.Label(box, "GameFontNormal", 16, -130, 640)
  form.tick = UI.Tick(box, 14, -154, 640, "", function(on) form.show = on end)
  form.everybody = UI.Everybody(box, 14, -178, 400, form)
  UI.Golden(UI.Push(box, "Put it on the list", 14, -218, 180, GoOnForm))
  UI.Quiet(UI.Push(box, "Cancel", 200, -218, 110, CloseForm))
  form.about = UI.Label(box, "GameFontHighlightSmall", 324, -216, 340)
  form.about:SetHeight(26)
  form.about:SetText("It goes into the world chat, too: the rules want an exact public price. It stays for three days after you log off.")
end

local function RefreshForm()
  local amount, price = tonumber(form.amount:GetText()) or 0, tonumber(form.price:GetText()) or 0
  local low, middle, high = TP.DPPrice()
  local spare, some = TP.SpareGoods()

  form.sum:SetText(amount > 0 and price > 0 and format("That's %s for all %s DP.", Gold(amount * price), TP.Number(amount)) or "")
  form.hint:SetText(not low and "Nobody else sells DP right now." or low == high and format("Others want %s.", Gold(low))
    or format("Others want %s to %s, the one in the middle %s.", Gold(low), Gold(high), Gold(middle)))
  form.everybody:Read()
  form.tick:SetChecked(form.show)
  form.tick.label:SetText(some and format("Also show what I've bought already: %s", TP.NameGoods(spare, 3))
    or "Also show items from the shop that are in my bags")
end

-- Orders

local function Agree(order)
  TP.Terms(format("%s %s. %s DP for %s gold, %s for one.", order.role == "sell" and format("You get this for %s:", order.with) or format("You buy "
    .. "this from %s:", order.with), TP.NameGoods(order.items, 4, true), TP.Number(order.dp), TP.Number(order.gold), TP.Number(order.price)),
    "Say yes", function()
      local ok, why = TP.AnswerOrder(order, true)

      TP.Tell(ok and format("Said yes. The panel of %s confirms it in a moment.", order.with) or why, not ok)
    end, Worries(order))
end

-- what has changed hands already, or nil when nothing has
local function SoFar(order)
  local pieces, all = 0, 0

  for page, count in pairs(order.items) do
    pieces, all = pieces + (order.got[page] or 0), all + count
  end

  return (order.paid > 0 or pieces > 0) and format("So far: %s of %s gold paid, %d of %d items handed over.", TP.Number(order.paid),
    TP.Number(order.gold), pieces, all) or nil, pieces, all
end

local function CallOff(order)
  local before = SoFar(order)

  UI.Ask("Call it off?", format("You've agreed on this order with %s, so it's only off when they say yes to that, too.%s", order.with, before and " " .. before .. "\n\nGive back what you've got "
    .. "from them first. Keeping it would be a scam." or "\n\nNothing has changed hands yet, so backing out isn't against any rule. A friendly whisper with the reason helps."),
    "Ask to call it off", function()
      TP.CallOff(order, true)
      TP.Tell(format("%s sees now that you want to call it off.", order.with))
    end, "Keep the order")
end

local function AllGood(order)
  UI.Ask("Did everything go through?", format(order.role == "buy" and "Only say so when you have all of the items: %s."
    or "Only say so when you have all of the gold. For %s that's " .. TP.Number(order.gold) .. " gold.", TP.NameGoods(order.items, 6, true)),
    "Yes, I have it all", function() TP.AllGood(order) end)
end

-- what an order is waiting for, in words
local function Story(order)
  local state, with, selling = TP.OrderState(order), order.with, order.role == "sell"
  local worries, lines = not order.over and Worries(order) or {}, {}
  local lately, at = TP.HeardLately(order)

  local function Add(text, color)
    lines[#lines + 1] = color and color .. text .. "|r" or text
  end

  if state == "asked" and order.strange then
    Add(format("The panel of %s has other shop prices, so they can't say yes. One of you needs the newest version.", with), UI.ORANGE)
  elseif state == "asked" then
    Add(format("Waiting for the answer of %s. %s", with, order.known and "Their panel has it." or "Their panel hasn't got it yet, maybe they "
      .. "aren't online."))
  elseif state == "offered" then
    Add(order.again and format("The panel of %s says that you've agreed on this before.", with)
      or selling and format("%s wants to order this from you.", with) or format("%s offers to get you this.", with), UI.GOLD)

    if order.strange then
      Add("Your panels have different shop prices. The older one needs an update first.", UI.ORANGE)
    elseif not TP.CanTrade(order.items, order.price) then
      Add(select(2, TP.CanTrade(order.items, order.price)), UI.ORANGE)
    elseif not TP.MayAgree(order) then
      Add(select(2, TP.MayAgree(order)), UI.ORANGE)
    else
      for _, worry in ipairs(worries) do
        Add(worry, UI.ORANGE)
      end

      if selling and not order.cash then
        Add("Their panel doesn't see enough gold yet, so ask before you say yes.", UI.ORANGE)
      elseif #worries == 0 then
        Add(selling and "Their panel says that the gold is there." or "You have enough gold for it.")
      end
    end
  elseif state == "wait" then
    Add(format("You've said yes. Now the panel of %s has to confirm it.%s", with, selling and " Don't buy anything before that." or ""),
      UI.ORANGE)
  elseif state == "agreed" and not lately then
    Add(format("Agreed, but %s was last here %s. %s", with, TP.Ago(at), selling and "Don't buy anything before you've heard from them."
      or "Whisper them, or ask to call it off."), UI.ORANGE)
  elseif state == "agreed" then
    Add(selling and format("Agreed. Buy the items on the website now, then meet %s.", with)
      or format("Agreed. %s buys your items on the website now. Keep the gold ready.", with), UI.GREEN)
  elseif state == "ready" then
    Add((selling and format("You have the items. Meet %s, then trade items for gold.", with) or format("%s has your items. Meet up, then trade "
      .. "gold for items.", with)) .. (lately and "" or format(" They were last here %s.", TP.Ago(at))), UI.GREEN)
  else
    local over = TP.OVER[order.over] or TP.OVER.gone

    Add(over[1] .. (order.reported and format(". You've sent a ticket %s", TP.Ago(order.reported)) or "") .. ".", UI[over[2]])
  end

  if order.deal and not order.over then
    local before, pieces, all = SoFar(order)

    if before then
      Add(before)
    end

    for _, worry in ipairs(worries) do
      Add(worry, UI.ORANGE)
    end

    -- they say something that this panel hasn't seen in the trade window
    if selling and order.claim and order.claim.paid > order.paid then
      Add(format("The panel of %s says that %s gold are paid. Yours hasn't seen that.", with, TP.Number(order.claim.paid)), UI.ORANGE)
    elseif not selling and order.claim then
      local claimed = 0

      for _, count in pairs(order.claim.items) do
        claimed = claimed + count
      end

      if claimed > pieces then
        Add(format("The panel of %s says that you have %d of %d items. Yours hasn't seen that.", with, claimed, all), UI.ORANGE)
      end
    end

    if order.theirs.yes == false then
      Add(format("The panel of %s says that this order is off. Better whisper them.", with), UI.ORANGE)
    elseif order.theirs.stop then
      Add(format("%s wants to call it off. It's off when you say yes to that.", with), UI.ORANGE)
    elseif order.mine.stop then
      Add(format("You want to call it off. It's off when %s says yes to that.", with), UI.ORANGE)
    elseif order.mine.fine then
      Add(format("You've said that everything went through. Now %s has to say so, too.", with))
    end
  end

  if order.review then
    Add(format("Your review: %s.", TP.VERDICTS[order.review] and TP.VERDICTS[order.review][1] or "?"), UI.GREY)
  end

  -- left with things that nobody pays for? Somebody else may need them.
  if selling and order.mine.have and (order.over and order.over ~= "done" or order.reported or order.theirs.stop) then
    local others = TP.WhoNeeds((TP.OrderRest(order)))

    if #others > 0 then
      Add(format("Also asking for one of these right now: %s.", table.concat(others, ", ", 1, math.min(#others, 3))), UI.GREEN)
    end
  end

  return table.concat(lines, "\n")
end

-- the buttons for an order: { text, what it does, gray, golden: that's what comes next }
local function OrderButtons(order)
  local state, list = TP.OrderState(order), {}
  local selling = order.role == "sell"

  local function Add(text, run, off, main)
    list[#list + 1] = { text, run, off, main }
  end

  if state == "offered" then
    Add("Say yes", function() Agree(order) end, order.strange or not TP.CanTrade(order.items, order.price) or not TP.MayAgree(order), true)
    Add("Say no", function() TP.AnswerOrder(order, false) end)
  elseif state == "asked" or state == "wait" then
    Add(state == "asked" and "Take it back" or "Take my yes back", function() TP.Withdraw(order) end)
  elseif not order.over and order.deal then
    if order.theirs.yes == false then
      Add("Take it off the list", function() TP.CallOff(order, true) end, false, true)
    elseif order.theirs.stop and not order.mine.stop then
      Add("Yes, call it off", function() TP.CallOff(order, true) end, false, true)
    end

    if selling then
      Add("Shopping list", TP.ShowShopping, false, state == "agreed" and not order.theirs.stop)
    end

    if selling and state == "agreed" then
      Add("I have the items", function() TP.HaveItems(order) end)
    else
      local text, run = TP.Meet(order.with)

      Add(text, run, false, state == "ready" and not order.theirs.stop)
    end

    if order.theirs.yes ~= false and (order.mine.stop or not order.theirs.stop) then
      Add(order.mine.stop and "Go on with it" or "Call it off", function()
        if order.mine.stop then
          TP.CallOff(order, false)
        else
          CallOff(order)
        end
      end)
    end

    Add("It's all done", function() AllGood(order) end, order.mine.fine)
  end

  if TP.MayRate(order) then
    Add(order.review and "Change review" or format("Review %s", order.with), function() ShowRate(order) end, false, not order.review)
  end

  if TP.MayPutAway(order) and (order.over or order.theirs.yes ~= false) then
    Add("Take it off the list", function() TP.PutAway(order) end)
  end

  if order.deal then
    Add("Report", function() TP.Report(order) end)
  end

  Add("Whisper", function() Whisper(order.with) end)

  if state == "offered" then
    Add("Reviews", function() ShowReviews(order.with) end)
  end

  return list
end

-- The page

local STATE = { asked = { "Waiting for an answer" }, offered = { "Your answer?", "GOLD" }, wait = { "Not confirmed yet", "ORANGE" },
  agreed = { "Agreed", "GREEN" }, ready = { "Time to meet", "GREEN" } }

local function StateWord(order)
  if order.over then
    local over = TP.OVER[order.over] or TP.OVER.gone

    return UI[over[2]] .. over[1] .. "|r"
  elseif order.deal and (order.theirs.stop or order.mine.stop) then
    return UI.ORANGE .. (order.theirs.stop and "Call it off?" or "You want it off") .. "|r"
  end

  local word = STATE[TP.OrderState(order)]

  return (word[2] and UI[word[2]] or "") .. word[1] .. (word[2] and "|r" or "")
end

-- the picture of what somebody wants, or a note where it's not about one item
local NOTE = "Interface\\Icons\\INV_Misc_Note_01"

local function Look(items, other)
  local good = TP.FirstGood(items)

  return good and TP.GoodIcon(good) or other, good and "item:" .. good.item or nil
end

-- when it was posted. For yours: that it's off, or the one character that it's only offered with when that's another one.
local function Posted(one)
  if one.away then
    return UI.GREY .. "offline|r"
  elseif one.mine and not one.on then
    return UI.GREY .. "Off|r"
  elseif one.mine and one.only and one.only ~= TP.name then
    return format("%sWith %s|r", UI.GREY, one.only)
  elseif not TP.IsPublic(one) then
    return UI.ORANGE .. "not public|r"
  end

  return TP.Ago(one.since)
end

local TABS = {
  sellers = {
    heads = { { "Seller", 26, 110 }, { "Reviews", 144, 120 }, { "DP", 270, 60, "RIGHT" }, { "Gold for one DP", 336, 96, "RIGHT" },
      { "Has already", 452, 142 }, { "Posted", 602, 70 } },
    paint = function(row, one)
      UI.Picture(row.icon, "*Coin")
      row.text[1]:SetText(one.mine and UI.GREEN .. "You|r" or one.away and UI.GREY .. one.who .. "|r" or one.who)
      row.text[2]:SetText(Score(one.who))
      row.text[3]:SetText(TP.Number(one.amount))
      row.text[4]:SetText(Gold(one.price))
      row.text[5]:SetText(TP.ShortGoods(one.items, 24))
      row.text[6]:SetText(Posted(one))
    end,
  },
  seekers = {
    heads = { { "Buyer", 26, 100 }, { "Reviews", 130, 104 }, { "Needs", 238, 206 }, { "DP", 446, 44, "RIGHT" }, { "Pays", 494, 86, "RIGHT" },
      { "Posted", 594, 76 } },
    paint = function(row, one)
      row.icon:SetTexture((Look(one.items, NOTE)))
      row.text[1]:SetText(one.mine and UI.GREEN .. "You|r" or one.away and UI.GREY .. one.who .. "|r" or one.who)
      row.text[2]:SetText(Score(one.who))
      row.text[3]:SetText(TP.ShortGoods(one.items, 38))
      row.text[4]:SetText(TP.Number(one.dp))
      row.text[5]:SetText(one.price > 0 and Gold(one.dp * one.price) or UI.ORANGE .. "no price|r")
      row.text[6]:SetText(Posted(one))
    end,
  },
  orders = {
    rows = 9,                           -- below them is how far the order is
    heads = { { "With", 26, 98 }, { "You", 128, 36 }, { "Items", 168, 206 }, { "DP", 376, 44, "RIGHT" }, { "Gold", 424, 84, "RIGHT" },
      { "How it stands", 522, 148 } },
    paint = function(row, order)
      row.icon:SetTexture((Look(order.items, NOTE)))
      row.text[1]:SetText(order.with)
      row.text[2]:SetText((order.of and UI.GREY or "") .. (order.role == "sell" and "Sell" or "Buy") .. (order.of and "|r" or ""))
      row.text[3]:SetText(TP.ShortGoods(order.items, 38))
      row.text[4]:SetText(TP.Number(order.dp))
      row.text[5]:SetText(Gold(order.gold))
      row.text[6]:SetText(order.of and format("%sYour %s has it|r", UI.GREY, order.of) or StateWord(order))
    end,
  },
}

-- How far an order is, as five steps below the list. What has happened is golden, and what comes next has a bright edge.
local STEPS = { "Asked", "Both said yes", "Items bought", "Traded", "Reviewed" }

-- the last step that has happened, or nil when the order has come to nothing
local function Reached(order)
  if order.over then
    return order.over == "done" and (order.review and 5 or 4) or nil
  end

  local state = TP.OrderState(order)

  return state == "ready" and 3 or state == "agreed" and 2 or 1
end

local function BuildSteps(box)
  local steps = CreateFrame("Frame", nil, box)

  steps:SetPoint("TOPLEFT", 6, -204)
  steps:SetWidth(TP.WIDE - 12)
  steps:SetHeight(16)

  for index, text in ipairs(STEPS) do
    local step = CreateFrame("Frame", nil, steps)

    step:SetPoint("TOPLEFT", (index - 1) * 133, 0)
    step:SetWidth(131)
    step:SetHeight(16)
    step.back = step:CreateTexture(nil, "BACKGROUND")
    step.back:SetAllPoints()
    step.edge = CreateFrame("Frame", nil, step)
    step.edge:SetAllPoints()
    UI.Edge(step.edge, 1, 1, 0.84, 0.4)
    step.label = UI.Label(step, "GameFontHighlightSmall", 2, -3, 127, "CENTER")
    step.label:SetText(format("%d. %s", index, text))
    steps[index] = step
  end

  return steps
end

local function PaintSteps(steps, order)
  local reached = order and Reached(order)

  UI.Show(steps, reached)

  for index, step in ipairs(steps) do
    local past, now = reached and index <= reached, reached and index == reached + 1

    if past then
      UI.Gild(step.back, "gold")
    else
      step.back:SetTexture(0.045, 0.04, 0.05, 0.75)
      step.back:SetVertexColor(1, 1, 1)
    end

    UI.Show(step.edge, now)
    step.label:SetTextColor(past and 0.16 or now and 1 or 0.64, past and 0.07 or now and 1 or 0.61, past and 0.02 or now and 1 or 0.56)
    step.label:SetShadowColor(0, 0, 0, past and 0 or 0.6)
  end
end

-- An empty list: what this is, and the two things that can be done. In the first weeks that's what most people see.
local EMPTY = {
  sellers = { "Nobody sells DP right now", "Put up a request, and players with DP come to you.\nNew offers show up here by themselves." },
  seekers = { "Nobody asks for something from the shop right now", "Do you have DP? Put them up for sale, and buyers come to you.\nNew "
    .. "requests show up here by themselves." },
}

local function BuildEmpty(box, name)
  local empty = CreateFrame("Frame", nil, box)

  empty:SetAllPoints()
  UI.Picture(UI.Icon(empty, TP.WIDE / 2 - 36, -60, 72), "*Coin")
  empty.title = UI.Label(empty, "GameFontNormalLarge", 40, -146, TP.WIDE - 80, "CENTER")
  empty.text = UI.Label(empty, "GameFontHighlight", 118, -172, TP.WIDE - 236, "CENTER")
  empty.sell = UI.Push(empty, "", TP.WIDE / 2 - (name == "sellers" and -4 or 154), -222, 150, OpenForm)
  empty.want = UI.Push(empty, "", TP.WIDE / 2 - (name == "sellers" and 154 or -4), -222, 150, OpenWant)
  UI.Look(empty.sell, name == "sellers" and "quiet" or "golden")
  UI.Look(empty.want, name == "sellers" and "golden" or "quiet")

  return empty
end

-- an order that waits for your answer is the one that you want to see first
local function FirstWaiting()
  if TP.OrdersWaiting() > 0 then
    view.chosen.orders = nil
  end
end

local function Build(page)
  local top = CreateFrame("Frame", nil, page)

  top:SetPoint("TOPLEFT")
  top:SetWidth(TP.WIDE)
  top:SetHeight(24)
  view.top = top
  view.input = UI.Input(top, 8, -2, 112, 30, "Player or item", function(text) view.words = text end)
  view.choice = UI.Choice(top, 128, -2, { { "sellers", "DP sellers", 74 }, { "seekers", "Requests", 68 }, { "orders", "My orders", 86 } },
    function() return view.show end, function(show)
      view.show, view.fresh = show, true
      FirstWaiting()
    end)
  view.lift = UI.Push(top, "TP to Dalaran", 367, -1, 93, TP.Travel)
  UI.Quiet(view.lift)
  UI.Tip(view.lift, "TP to Dalaran", "Uses its waystone, to meet somebody for a trade. Stand still until the cast is done.")
  view.sell = UI.Push(top, "Sell DP", 463, -1, 88, OpenForm)
  UI.Quiet(view.sell)
  UI.Tip(view.sell, "Sell DP", "Say how many of your Donation Points you'd spend for others, and how much gold you want for one. Everybody with "
    .. "this panel sees it, and for three days after you've logged off, too.")
  view.want = UI.Push(top, "Request items", 554, -1, 122, OpenWant)
  UI.Quiet(view.want)
  UI.Tip(view.want, "Request items", "Pick what you need from Ebonhold's shop. Players with DP see your request and can offer to get it for you, "
    .. "for gold.")
  view.boxes = {}

  for name, tab in pairs(TABS) do
    local box, columns = UI.Box(page, 0, -30, TP.WIDE, 224), {}
    local band = box:CreateTexture(nil, "BORDER")

    UI.Gild(box.back, "dark")
    UI.Gild(band, "bronze")
    band:SetPoint("TOPLEFT")
    band:SetPoint("TOPRIGHT")
    band:SetHeight(22)
    UI.Rim(box)

    for index, one in ipairs(tab.heads) do
      UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
      columns[index] = { one[2] - 1, one[3], one[4] }
    end

    box.list = UI.List(box, 1, -23, TP.WIDE - 2, tab.rows or 10, 20, columns, tab.paint, function(one) view.chosen[name] = one end)
    box.none = UI.Label(box, "GameFontHighlight", 80, -88, TP.WIDE - 160, "CENTER")
    box.empty = EMPTY[name] and BuildEmpty(box, name)
    box.steps = name == "orders" and BuildSteps(box)
    view.boxes[name] = box
  end

  local foot = UI.Box(page, 0, -260, TP.WIDE, 112)

  UI.Gild(foot.back, "dark")
  view.foot = foot
  view.square = UI.Square(foot, 10, -10, 36)
  view.title = UI.Label(foot, "GameFontNormal", 56, -8, 334)
  view.title:SetHeight(14)
  view.text = UI.Label(foot, "GameFontHighlightSmall", 56, -26, 334)
  view.text:SetHeight(84)
  view.text:SetJustifyV("TOP")
  view.buttons = {}

  for index = 1, 8 do
    view.buttons[index] = UI.Push(foot, "", index % 2 == 1 and 398 or 534, -8 - floor((index - 1) / 2) * 25, 132, function(self) self.run() end)
  end

  BuildForm(page)
  BuildPick(page)
end

local function SetButtons(list)
  for index, button in ipairs(view.buttons) do
    local one = list[index]

    UI.Show(button, one)
    TP.DressShout(button, nil)

    if one then
      button.run = one[2]
      UI.Look(button, one[4] and "golden" or "quiet")
      button:SetText(one[1])
      UI.Enable(button, not one[3])

      -- it has its own words, because it counts down
      if one[5] then
        TP.DressShout(button, one[5], one[6])
      end
    end
  end
end

-- the reviews of the others on the page, and the latest one in words
local function LatestReview(name)
  local list = (select(4, TP.Reviews(name)))
  local one = list[1]

  return one and format("%sLatest review%s:|r %s%s|r, %s, %s.", UI.GREY, one.about ~= name and " of " .. one.about or "", one.good and UI.GREEN or UI.RED,
    one.text, one.author, TP.Ago(one.day * 86400 + 43200)) or format("%sNobody has reviewed %s yet.|r", UI.GREY, name)
end

-- The picture at the bottom. The mouse on it shows what the item is. Without items it's the coin.
local function Show(items)
  local icon, link = Look(items or {}, NOTE)

  view.square.icon:SetTexture(icon)
  view.square.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  view.square.link = link

  if not items then
    UI.Picture(view.square.icon, "*Coin")
  end
end

-- what's said about your own offer and your own request
local function Standing(one)
  local trouble = TP.Channel.Trouble()

  return not one.on and "It isn't on the list right now." or not TP.IsPublic(one) and UI.ORANGE .. "Not on the list yet: the rules want it in the world chat with its exact price first.|r" or trouble and TP.Offered(one) and UI.ORANGE .. "Nobody else sees it yet. " .. trouble .. "|r"
    or string.gsub(TP.OfferedFrom(one), "^%l", string.upper) .. "."
end

-- Somebody with an older version, and this panel hasn't heard his price in public. An order isn't possible before that, but one can ask him for it.
local QUIET = "The price wasn't in the world chat yet, as far as this panel knows. The rules want that first."

local function AskPublic(one)
  return { "Ask for it in /world", function()
    TP.Reach(one, "Hi! Ebonhold's rules want DP trades in /world with the exact price before we can agree on anything. Could you click \"Send to /world\" under yours? Then I can answer it.")
  end, nil, not one.shady }
end

-- The button for writing to somebody. When he's offline it's a message that goes out as soon as he's back, see Later.lua.
local function Contact(one, text)
  if one.away then
    return { TP.ReachWords(one), function() TP.Reach(one, text) end }
  end

  return { "Whisper", function() Whisper(one.who) end }
end

local function FootSeller(one)
  local spare = TP.NameGoods(one.items, 4, true)

  Show()
  view.title:SetText(one.mine and "Your DP" or format("DP from %s", one.who))
  view.text:SetText(format("%s DP for %s each.%s\n%s", TP.Number(one.amount), Gold(one.price), spare ~= "" and format("\nAlready bought: %s.",
    spare) or "", one.mine and Standing(one) or not TP.IsPublic(one) and UI.ORANGE .. QUIET .. "|r" or (one.away and UI.ORANGE .. TP.AwayWords(one) .. "|r\n" or "") .. LatestReview(one.who)))

  if one.mine then
    return SetButtons({ { "Send to /world", function() TP.Shout("dp", one) end, nil, true, "dp", one }, { "Change it", OpenForm }, { one.on and "Pause it" or "Put it on the list", function()
      if one.amount < 1 then
        OpenForm()
      else
        TP.SwitchTrade("dp", not one.on)

        if not one.on then
          TP.GoPublic("dp")
        end
      end
    end }, { "Delete it", function() TP.DropTrade("dp") end }, { "My reviews", function() ShowReviews(TP.name) end }, { "Copy for Discord",
      function()
        TP.Copy(format("Selling %s DP: %s gold for one. Whisper %s in the game. (Moophisto's Tradesman Panel, %s)", TP.Number(one.amount),
          TP.Number(one.price), TP.name, LINK), "Your offer for Discord")
      end } })
  end

  SetButtons({ TP.IsPublic(one) and { "Order items", function() OpenPick("order", one.who, nil, one.price) end, nil, not one.shady } or AskPublic(one), Contact(one, format("Hi! I'd like to buy some of your DP%s. When are you around?", one.price > 0 and format(" for %s gold each", TP.Number(one.price)) or "")),
    { "Reviews", function() ShowReviews(one.who) end }, { "Hide this player", function() TP.HidePlayer(one.who) end } })
end

local function FootSeeker(one)
  Show(one.items)
  view.title:SetText(one.mine and "Your request" or format("%s needs", one.who))
  view.text:SetText(format("%s.\n%s DP%s.\n%s", TP.NameGoods(one.items, 6, true), TP.Number(one.dp), one.price > 0 and format(", %s for one DP. That's "
    .. "%s", Gold(one.price), Gold(one.dp * one.price)) or ", without a price", one.mine and (one.price > 0 and Standing(one) or UI.ORANGE .. "The rules want an exact price for things "
    .. "from the shop. Click Change it, and put one in.|r") or not TP.IsPublic(one) and UI.ORANGE .. QUIET .. "|r" or (one.away and UI.ORANGE .. TP.AwayWords(one) .. "|r\n" or "")
    .. LatestReview(one.who)))

  if one.mine then
    return SetButtons({ { "Send to /world", function() TP.Shout("want", one) end, nil, true, "want", one }, { "Change it", function() OpenPick("want", nil, one.items, one.price) end }, { one.on and "Pause it"
      or "Put it on the list", function()
        TP.SwitchTrade("want", not one.on)

        if not one.on then
          TP.GoPublic("want")
        end
      end }, { "Delete it", function() TP.DropTrade("want") end },
      { "My reviews", function() ShowReviews(TP.name) end }, { "Copy for Discord", function()
        TP.Copy(format("Looking for %s (%s DP)%s. Whisper %s in the game. (Moophisto's Tradesman Panel, %s)", TP.NameGoods(one.items, 8),
          TP.Number(one.dp), one.price > 0 and format(" for %s gold", TP.Number(one.dp * one.price)) or "", TP.name, LINK), "Your request for Discord")
      end } })
  end

  SetButtons({ TP.IsPublic(one) and { "I can get this", function() OpenPick("offer", one.who, one.items, one.price) end, nil, true } or AskPublic(one), Contact(one, format("Hi! I can get you %s from the shop. When are you around?", TP.NameGoods(one.items, 2))), { "Reviews", function() ShowReviews(one.who) end },
    { "Hide this player", function() TP.HidePlayer(one.who) end } })
end

local function FootOrder(order)
  Show(order.items)

  -- it's between two characters, so only that one can go on with it
  if order.of then
    view.title:SetText(format("An order of your character %s", order.of))
    view.text:SetText(format("%s.\n%s DP for %s, %s %s.\nLog in with %s to go on with it.", TP.NameGoods(order.items, 4, true), TP.Number(order.dp), Gold(order.gold), order.role == "sell" and
      "sold to" or "bought from", order.with, order.of))

    return SetButtons({})
  end

  view.title:SetText(format(order.role == "sell" and "You sell to %s" or "You buy from %s", order.with))
  view.text:SetText(format("%s.\n%s DP for %s.\n%s", TP.NameGoods(order.items, 4, true), TP.Number(order.dp), Gold(order.gold), Story(order)))
  SetButtons(OrderButtons(order))
end

local NONE = {
  orders = "No orders yet. Click a seller and press Order items, or answer a request.",
}

local function Same(a, b)
  return a and b and (a.id and a.id == b.id or not a.id and a.who == b.who)
end

local function Refresh()
  TP.Channel.Want()

  local state, show = TP.Channel.State(), view.show
  local items = show == "sellers" and TP.Sellers(view.words) or show == "seekers" and TP.Seekers(view.words) or TP.Orders(true)
  local chosen, names, closed = nil, {}, not form.open and not pick.open
  local waiting = TP.OrdersWaiting()

  for _, one in ipairs(items) do
    chosen = chosen or Same(view.chosen[show], one) and one or nil
    names[#names + 1] = one.who or one.with
  end

  -- nobody with bad reviews is ever picked by itself
  for _, one in ipairs(chosen and {} or items) do
    chosen = chosen or not one.shady and one or nil
  end

  view.chosen[show] = chosen
  UI.Show(view.top, closed)
  UI.Show(view.foot, closed and chosen)
  UI.Show(form.box, form.open)
  UI.Show(pick.box, pick.open)

  for name, box in pairs(view.boxes) do
    UI.Show(box, closed and name == show)
  end

  if form.open then
    return RefreshForm()
  elseif pick.open then
    return RefreshPick()
  end

  local list = view.boxes[show].list

  list.selected = chosen
  list:Set(items, view.fresh)
  view.fresh = false
  view.choice:Refresh()
  view.choice.buttons[3].label:SetText(waiting > 0 and format("My orders %s(%d)|r", UI.GREEN, waiting) or "My orders")
  view.sell:SetText(TP.MyTrade("dp") and "Change my DP" or "Sell DP")
  view.want:SetText(TP.MyTrade("want") and "Change my request" or "Request items")
  -- an empty list has the whole page for itself
  local box = view.boxes[show]
  local empty = box.empty

  box:SetHeight(#items > 0 and 224 or TP.HIGH - 30)
  box.none:SetText(#items > 0 and "" or NONE[show] or "")

  if empty then
    local trouble, busy = TP.Channel.Trouble(), state == "wait" or state == "asked"

    UI.Show(empty, #items == 0)
    empty.title:SetText(state == "full" and "The list needs a chat channel" or trouble and "I can't get the list" or busy and "Getting the list"
      or view.words ~= "" and "Nothing like that on the list" or EMPTY[show][1])
    empty.text:SetText(trouble or state == "wait" and "Right after you log in this can take half a minute." or state == "asked"
      and "Asking everybody who has this panel. That takes a few seconds." or EMPTY[show][2])
    empty.sell:SetText(view.sell:GetText())
    empty.want:SetText(view.want:GetText())
  end

  if box.steps then
    PaintSteps(box.steps, chosen)
  end

  TP.AskReviews(names)

  if chosen and show == "sellers" then
    FootSeller(chosen)
  elseif chosen and show == "seekers" then
    FootSeeker(chosen)
  elseif chosen then
    FootOrder(chosen)
  end
end

-- What's going on here, for the menu and the first page: how many orders wait for an answer, how many players sell DP, the lowest price for
-- one, and how many want something from the shop. Your own posts don't count.
function TP.TradeNews()
  local sellers, buyers, low = 0, 0, nil

  for _, one in ipairs(TP.Sellers("")) do
    if not one.mine then
      sellers, low = sellers + 1, math.min(low or one.price, one.price)
    end
  end

  for _, one in ipairs(TP.Seekers("")) do
    buyers = buyers + (one.mine and 0 or 1)
  end

  return TP.OrdersWaiting(), sellers, low, buyers
end

-- from the first page: right to the form for selling DP
function TP.SellDP()
  TP.Go("market")
  OpenForm()
  TP.Changed()
end

-- from the first page: the form for a request, with one thing from the shop in it already
function TP.RequestGood(page)
  local mine = TP.MyTrade("want")
  local items = mine and (TP.ReadGoods(mine.items)) or {}

  items[page] = math.max(items[page] or 0, 1)
  TP.Go("market")
  OpenPick("want", nil, items, mine and mine.price)
  TP.Changed()
end

-- one of the lists: "sellers", "seekers" or "orders"
function TP.ShowTrades(name)
  view.show, view.fresh, form.open, pick.open = name, true, false, false
  TP.Changed()
end

-- from the shopping list, and with /mtp orders
function TP.GoOrders()
  view.show, view.fresh, form.open, pick.open = "orders", true, false, false
  FirstWaiting()
  TP.Go("market")
end

TP.Page({
  name = "market", title = "DP market",
  about = "Donation Points for gold. The panel writes down what both of you agree on, in case something goes wrong.",
  icon = "*Coin", place = 1.5,
  build = Build,
  refresh = Refresh,
  show = FirstWaiting,
  parts = function()
    local tabs = view.choice.buttons

    return { tabs = { tabs[1], tabs[3] }, orders = tabs[3], list = view.boxes[view.show], foot = view.foot, sell = view.sell, want = view.want,
      lift = view.lift, form = form.box, pick = pick.box, show = view.show, forming = form.open and true or false,
      picking = pick.open and true or false }
  end,
  hide = function()
    TP.CloseTerms()

    for _, one in pairs({ reviews or false, rate or false }) do
      if one then
        one:Hide()
      end
    end
  end,
  gold = function()
    local waiting, sellers, _, buyers = TP.TradeNews()

    if waiting > 0 then
      return waiting == 1 and "1 order waits" or format("%d orders wait", waiting), true
    end

    return sellers > 0 and buyers > 0 and format("%d sell, %d buy", sellers, buyers) or sellers > 0 and TP.Plural(sellers, "seller")
      or buyers > 0 and TP.Plural(buyers, "buyer") or "DP for gold"
  end,
})
