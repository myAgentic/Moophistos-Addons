-- The page Sell

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local FRESH = 3600                      -- seconds that a price in the bag list is good enough
local DEAR = 2                          -- so many times the usual price is far too much
local REST = 1.5                        -- seconds that the button rests when the next thing has come up by itself
local LEARN = "|cff4fa3ffLearn it|r"

-- a button that opens the auction house with the Toolbelt, or says where to go
function TP.OpenAuction()
  local ok, why = TP.OpenPart("auction")

  if not ok then
    TP.Tell(TP.Owns("auction") and why or "Go to an auctioneer. Without the Toolbelt's auction house it doesn't open from here.", true)
  end
end

-- Sell

local sell = { items = {}, rows = {}, skip = {} }

-- Everything in the bags that others or a vendor would buy, what brings most first: { key, link, name, texture, quality, count, stack,
-- where, worth, kept }. A V without a price is at the very top, because it can be worth a lot. What you want to keep is at the end. stay: things keep their place, so that nothing jumps away under the mouse.
local function Sellable(stay)
  local found, list, place, endings, mixed, needed = {}, {}, {}, {}, {}, TP.Needed()

  TP.EachItem(function(bag, slot, link, count)
    local look, key = TP.Look(bag, slot), TP.Key(link)
    local name, _, quality, _, _, _, _, stack, _, texture = GetItemInfo(link)
    local id, ending = TP.Id(key), string.match(link, "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)") or "0"

    if not name or look.bound or look.quest or look.conjured or quality == 0 and TP.Vendor(link) == 0 then
      return
    end

    mixed[id] = mixed[id] or endings[id] and endings[id] ~= ending
    endings[id] = ending

    local item = found[key]

    if item then
      item.count = item.count + count
    else
      -- an ending that isn't a V says nothing about the price, so it's left out of the name, too
      local plain = key == tostring(id)

      item = { key = key, link = link, name = plain and GetItemInfo(id) or name, texture = texture, quality = quality, count = count,
        stack = stack or 1, low = plain and ending ~= "0" }
      found[key] = item
      list[#list + 1] = item
    end
  end)

  TP.TicksFor(found)

  for _, item in ipairs(list) do
    local vendor = TP.Vendor(item.link)
    local price = TP.Fair(item.key)

    item.mixed = mixed[TP.Id(item.key)]

    -- what sells for next to nothing goes to the vendor, when you've said so (Cheap.lua)
    item.cheap = TP.CheapKey(item.key)
    item.where = item.cheap and "vendor" or TP.Where(item.key)
    item.learner = item.where == "vendor" and TP.Choice(item.key) ~= "free" and TP.Learner(TP.Id(item.key)) or nil
    item.worth = (item.where == "auction" and TP.Net(price) or vendor) * item.count
    item.kept = not item.cheap and TP.Kept(item.key) or nil
    item.mark = TP.Marked(item, needed)
    item.note = item.mark.note
    item.order = item.kept and 4 or item.where == nil and TP.Affix(item.key) and 0 or item.where == "auction" and 1 or item.where == nil and 2 or 3
  end

  for index, item in ipairs(stay and sell.items or {}) do
    place[item.key] = index
  end

  table.sort(list, function(a, b)
    if stay and place[a.key] ~= place[b.key] then
      return (place[a.key] or 999) < (place[b.key] or 999)
    elseif a.order ~= b.order then
      return a.order < b.order
    elseif a.worth ~= b.worth then
      return a.worth > b.worth
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return list
end

-- has nobody looked it up yet?
local function Unknown(item)
  return item.quality > 0 and not item.where and not item.kept and TP.CheckedAt(item.key) == 0
end

-- how many things in the bags are worth an auction, what all of them bring, the best one with what that brings, and how many have no price yet
local news = {}

function TP.SellNews()
  if news.turn ~= TP.turn then
    news = { turn = TP.turn, count = 0, worth = 0, top = 0, unknown = 0 }

    for _, item in ipairs(Sellable()) do
      if Unknown(item) then
        news.unknown = news.unknown + 1
      elseif item.where == "auction" and not item.kept and (not item.mark.raw or item.mark.on) then
        news.count, news.worth = news.count + 1, news.worth + item.worth

        if item.worth > news.top then
          news.best, news.top = TP.Affix(item.key) and TP.Affix(item.key).name or item.name, item.worth
        end
      end
    end
  end

  return news.count, news.worth, news.best, news.top, news.unknown
end

TP.Lines.sell = function()
  local count, worth = TP.SellNews()

  return count > 0 and format("%d for %s", count, TP.Money(worth)) or "Your bags"
end

local function Find(key)
  for index, item in ipairs(sell.items) do
    if item.key == key then
      return item, index
    end
  end
end

-- how many stacks of this size there can be
local function Most(item)
  -- The game can't tell apart several of the same thing with different endings, so those go up one at a time. Or it would sell the one with
  -- the V for the price of the others.
  if item.mixed or TP.Id(item.key) ~= tonumber(item.key) then
    return 1
  end

  return max(1, floor(item.count / max(1, sell.stack)))
end

local function SetPrice(unit, reason)
  sell.unit, sell.reason, sell.typed = unit, reason, false
  sell.price:Set(unit or 0)
end

-- makes the list again when something in the bags or a price has changed
local function Renew()
  if sell.turn == TP.turn then
    return false
  end

  sell.turn = TP.turn
  sell.items = Sellable(true)

  if sell.key and not Find(sell.key) and not TP.Posting() then
    sell.key = nil
  end

  return true
end

-- Looks up a price for everything in the list that has none yet, one after the other, as long as somebody looks at it, here, on the page
-- Clean up or on the first one. That's how all of them know what is better sold where.
local function CheckBags()
  if sell.checking or not TP.AtAuction() or not (TP.Shows("sell") or TP.Shows("clean") or TP.Shows("home")) or TP.Posting() or TP.PostingAll() then
    return
  end

  local todo, all = nil, 0

  for _, item in ipairs(sell.items) do
    if item.quality > 0 and not sell.skip[item.key] and not (sell.busy and item.key == sell.key)
      and time() - TP.CheckedAt(item.key) > FRESH then
      todo, all = todo or item, all + 1
    end
  end

  -- one quick scan of everything is faster than looking up many things one after the other
  if TP.ScanSoon() or all > 3 and TP.AutoScan() then
    return
  end

  if not todo then
    -- now that all are known, the best ones go to the top
    if sell.checked then
      sell.checked = nil
      sell.items = Sellable()
    end

    return
  end

  sell.checking, sell.checked = all, true
  TP.Market(todo.key, function(_, why)
    sell.checking = nil
    sell.skip[todo.key] = why and true or nil
    TP.After(0.05, CheckBags)
  end, true)
end

-- For the other two pages: goes on looking up prices. Returns how many are left to do, and how many things have no price yet.
function TP.CheckBags()
  local unknown = 0

  Renew()
  CheckBags()

  for _, item in ipairs(sell.items) do
    if Unknown(item) then
      unknown = unknown + 1
    end
  end

  return sell.checking, unknown
end

-- Somebody has picked an item. itself: nobody has, it's the next one after a post.
local function Choose(key, itself)
  local item, turn = Find(key), {}

  sell.key, sell.rows, sell.why, sell.busy, sell.typed, sell.looked = key, {}, nil, false, false, false
  sell.job = turn

  -- The next thing has come up by itself: the button rests for a moment, or an impatient click would post that one, too.
  sell.from = itself and GetTime() + REST or 0

  if itself then
    TP.After(REST + 0.1, TP.Changed)
  end

  if not item then
    return
  end

  sell.stack = min(TP.SizeOf(item), item.count)
  sell.stacks = Most(item)
  sell.size:SetText(tostring(sell.stack))
  sell.number:SetText(tostring(sell.stacks))

  local price, when, basis, wanted = TP.Fair(key)

  sell.basis = basis or key
  SetPrice(price, price and (wanted and "wanted" or price ~= TP.Value(key) and "usual" or when and "seen" or "other") or nil)

  if not TP.AtAuction() then
    return
  end

  local ok, why = TP.FillSlot(key)

  if not ok then
    TP.Tell(why, true)
    return
  end

  sell.busy = true
  TP.Market(key, function(rows, problem, from)
    -- somebody has picked another one in the meantime
    if sell.job ~= turn then
      return
    end

    sell.busy, sell.rows, sell.why, sell.looked = false, rows, problem, not problem

    if not problem then
      sell.basis = from
    end

    if not problem and not sell.typed then
      SetPrice(TP.Advice(rows, from))
    end

    TP.After(0.05, CheckBags)
  end)
end

local REASONS = {
  first = "Nobody else sells it. That's what it usually costs.",
  once = "Nobody else sells it. That's the last price I've seen.",
  sold = "Nobody else sells it. That's what it has really sold for.",
  usual = "That's what it usually costs.",
  mine = "Yours are the cheapest already.",
  gap = "Very few are cheaper, and they'll be gone soon.",
  under = "Just below the cheapest one.",
  other = "From one of your other addons.",
}

-- the same for the affix on it
local AFFIX_REASONS = {
  first = "Nobody else sells %s. That's what it usually costs.",
  once = "Nobody else sells %s. That's the last price I've seen.",
  sold = "Nobody else sells %s. That's what it has really sold for.",
  usual = "That's what %s usually costs.",
  mine = "Yours is the cheapest %s already.",
  gap = "Very few %s are cheaper, and they'll be gone soon.",
  under = "Just below the cheapest %s, whatever it's on.",
  seen = "The cheapest %s, seen %s.",
}

-- the V that makes the price of what's chosen, or nil
local function Affix()
  return sell.key and TP.AffixKey(sell.basis) == sell.basis and TP.Affix(sell.basis) or nil
end

-- what most V affixes cost, for one that nobody sells right now
local function Range()
  local list = {}

  for _, affix in ipairs(TP.Affixes()) do
    local price = TP.Price(affix.key)

    if price and price.low then
      list[#list + 1] = price.low
    end
  end

  table.sort(list)

  return #list > 7 and format(" Most V affixes cost %s to %s.", TP.Coins(TP.Round(list[floor(#list / 4) + 1])),
    TP.Coins(TP.Round(list[floor(#list * 3 / 4)]))) or ""
end

-- why a tome that others give away is worth more
local function Demand()
  local wanted, cheap = TP.Wanted(TP.Id(sell.key)), 0

  for _, row in ipairs(sell.rows) do
    cheap = cheap + (not row.mine and sell.unit and row.unit < sell.unit * 0.5 and 1 or 0)
  end

  local words = format("%d of %d builds want it.", wanted.count, wanted.of)

  return cheap > 0 and format("%s %s far cheaper, and yours sells after %s.", words, cheap == 1 and "One is" or cheap .. " are", cheap == 1 and "that one" or "those") or words
    .. " Nobody else sells one for less."
end

local function Reason()
  local affix, known = Affix(), TP.Price(sell.basis)

  if sell.busy then
    return "Looking for the cheapest ones..."
  elseif sell.why then
    return UI.ORANGE .. sell.why .. "|r"
  elseif sell.typed then
    return "Your own price."
  elseif sell.reason == "wanted" then
    return sell.looked and Demand() or format("%d of %d builds want it.", TP.Wanted(TP.Id(sell.key)).count, TP.Wanted(TP.Id(sell.key)).of)
  elseif sell.reason == "under" and known and known.sure and sell.unit > known.usual * DEAR then
    return format("Just below the others. They want far more than the usual %s.", TP.Coins(known.usual))
  elseif sell.reason == "seen" then
    local _, when = TP.Value(sell.key)

    return affix and format(AFFIX_REASONS.seen, affix.name, TP.Ago(when)) or format("The cheapest one, seen %s.", TP.Ago(when))
  elseif sell.reason and affix and AFFIX_REASONS[sell.reason] then
    return format(AFFIX_REASONS[sell.reason], affix.name)
  elseif sell.reason then
    return REASONS[sell.reason]
  elseif sell.looked and TP.Affix(sell.key) then
    return format("Nobody sells %s right now.%s", TP.Affix(sell.key).name, Range())
  end

  return sell.looked and "Nobody sells one, and I don't know an older price." or "I don't know its price yet."
end

local Post

function Post(sure)
  local item = Find(sell.key)
  local usual, wanted = nil, nil

  if sell.unit then
    usual, wanted = TP.TooCheap(sell.basis or sell.key, sell.unit, sell.looked and #sell.rows or nil)
  end

  if not item or TP.Posting() or TP.PostingAll() then
    return
  elseif not sell.unit or sell.unit < 1 then
    return TP.Tell("Type a price first.", true)
  elseif sure ~= true and TP.IsWished(TP.Id(sell.key)) then
    return UI.Ask("It's on your wishlist", format("%s is on the wishlist of this character. Learn it instead of selling it.", item.link), "Post it anyway",
      function() Post(true) end, "Keep it")
  elseif sure ~= true and usual then
    return UI.Ask("That's cheap", format(wanted and TP.WantedWords(wanted) .. ", so it's worth about %s. Post it for %s all the same?"
      or "It usually costs %s for one. Post it for %s all the same?", TP.Money(usual), TP.Money(sell.unit)),
      "Post it", function() Post(true) end)
  end

  -- On the first evenings nobody knows yet what it usually costs. But the others are right there: less than half of the cheapest is a slip of the finger.
  local others = nil

  for _, row in ipairs(sure ~= true and sell.looked and sell.rows or {}) do
    others = not row.mine and row.unit and (not others or row.unit < others) and row.unit or others
  end

  if others and sell.unit < others * 0.5 then
    return UI.Ask("That's cheap", format("The cheapest other one costs %s. Post yours for %s all the same?", TP.Money(others), TP.Money(sell.unit)), "Post it", function() Post(true) end)
  end

  local key, unit, hours = sell.key, sell.unit, TP.opt.hours
  local stack, stacks = sell.stack, min(sell.stacks, Most(item))
  local _, index = Find(key)
  local deposit = TP.DepositFor(TP.Vendor(item.link), hours, stack)

  -- a size of your own counts from now on, unless it's the one that it has anyway
  TP.lists.stacks[TP.Id(key)] = nil
  TP.lists.stacks[TP.Id(key)] = stack ~= TP.SizeOf(item) and stack ~= item.count and stack or nil
  TP.Post({ key = key, stack = stack, stacks = stacks, unit = unit, hours = hours }, function(up, why)
    if up > 0 then
      TP.Tell(format("%s: %s up for %s each, the deposit was %s.%s", item.link, TP.Plural(up, "auction"), TP.Money(unit * stack),
        TP.Money(deposit * up), why and " " .. why or ""), why)
    else
      TP.Tell(why, true)
    end

    if up < 1 or sell.key ~= key or not TP.Shows("sell") then
      return
    end

    -- The rest of the same thing, or on to the next one. What a vendor pays more for isn't one, and neither is what you want to keep.
    sell.items = Sellable(true)

    if Find(key) then
      return Choose(key, true)
    end

    for at = index, #sell.items do
      if sell.items[at].where ~= "vendor" and not sell.items[at].kept then
        return Choose(sell.items[at].key, true)
      end
    end

    Choose(nil)
  end)
end

local function ToVendor()
  local item, list = Find(sell.key), {}

  TP.EachItem(function(bag, slot, link, count, locked)
    if TP.Key(link) == sell.key and not locked then
      list[#list + 1] = { bag = bag, slot = slot, link = link, count = count, key = sell.key }
    end
  end)

  local function Go()
    local ok, why = TP.SellFromHere(list, function(count, copper)
      TP.Tell(format("Sold %s for %s.", TP.Plural(count, "stack"), TP.Money(copper)))
    end)

    if not ok then
      TP.Tell(why, true)
    end
  end

  if not item or item.kept == "better" or item.where ~= "auction" and item.quality < 3 and not item.kept then
    return Go()
  end

  UI.Ask("Sell this to the vendor?", format("%s%s%s for %s.%s A vendor gives back the last 12 things that you've sold, for the same price.",
    TP.Picture(item.key), item.link, item.count > 1 and " x" .. item.count or "", TP.Money(TP.Vendor(item.link) * item.count), item.where == "auction"
    and format(" At the auction house you'd get about %s.", TP.Coins(item.worth)) or ""), "Sell it", Go)
end

-- What a thing in the bags brings: green is the auction house, after its fee. A vendor is the exception, so that's said in words, too. What has a tick goes to the auction house in any case.
local function Brings(item)
  if item.mark.on and (item.where == "vendor" or item.kept or item.mark.ask) then
    local price = TP.Fair(item.key)

    -- orange: there's a question before that one goes
    return price and (item.mark.ask and UI.ORANGE or "") .. TP.Coins(TP.Net(price) * item.mark.count) .. (item.mark.ask and "|r" or "") or (item.mark.ask and UI.ORANGE or UI.GREY) .. "-|r"
  elseif item.learner or item.kept == "wish" or item.kept == "build" then
    return LEARN
  elseif item.kept then
    return UI.GREY .. "Kept|r"
  elseif not item.where and TP.Affix(item.key) then
    return "V, your price"
  elseif not item.where then
    return UI.GREY .. "-|r"
  end

  return item.where == "auction" and TP.Coins(item.worth) or UI.ORANGE .. "Vendor " .. TP.Coins(item.worth) .. "|r"
end

local Keep                              -- the right-click, see below
local NAMED = 8                         -- so many things stand in the question by name

-- One question for everything that has a tick from the box at the top and could be worth keeping. go() sells what has a tick after that.
local function AskFirst(items, count, go)
  local lines = {}

  for index, item in ipairs(items) do
    if index <= NAMED then
      local why = item.mark.doubt == "learner" and format("%s this tome yet", TP.Learner(TP.Id(item.key)) == TP.name and "you don't know" or (TP.Learner(TP.Id(item.key)) or "?") .. " doesn't know")

      lines[index] = format("%s%s%s: %s", TP.Picture(item.key), item.link, item.mark.count > 1 and " x" .. item.mark.count or "", why or TP.DOUBTS[item.mark.doubt])
    end
  end

  if #items > NAMED then
    lines[#lines + 1] = format("And %d more.", #items - NAMED)
  end

  UI.Ask("Do you want to sell these?", "They may be worth keeping.\n\n" .. table.concat(lines, "\n"), count > #items and format("Yes, sell all %d", count) or "Yes, sell them", function()
    TP.TickDoubts(items, true)
    go()
  end, count > #items and format("No, only the other %d", count - #items) or "No, keep them", "sell", function()
    TP.TickDoubts(items, false)

    if count > #items then
      go()
    end
  end)
end

-- everything that has a tick goes up for sale, one thing after the other
local SellTicked

function SellTicked()
  local run = TP.PostingAll()

  if run and run.wait then
    return run.wait()                   -- the game wants a click for each one
  elseif run then
    return TP.StopPosting()
  elseif not TP.AtAuction() then
    return TP.OpenAuction()
  end

  local list, _, _, _, _, doubts = TP.TickedSales(sell.items)

  if doubts[1] then
    return AskFirst(doubts, #list, function()
      -- the marks are new now
      sell.turn = nil
      Renew()

      if not select(6, TP.TickedSales(sell.items))[1] then
        SellTicked()
      end
    end)
  end

  local ok, why = TP.PostItems(list, function(up, sum, stay, stopped)
    TP.Tell(format("%s%s%s", up > 0 and format("%s up. When all of them sell, you get %s after the fee.", TP.Plural(up, "auction"), TP.Money(sum)) or "Nothing has gone up.",
      stay[1] and format(" %s in your bags, the chat says why.", TP.Plural(#stay, "thing stays", "things stay")) or "", stopped and " " .. stopped or ""), stopped or up == 0)

    for index, line in ipairs(stay) do
      if index <= 8 then
        TP.Say("Not for sale, %s", line)
      end
    end

    if #stay > 8 then
      TP.Say("And %d more.", #stay - 8)
    end
  end, true)

  if not ok then
    TP.Tell(why, true)
  end
end

-- the tick at the left of a line is a button of its own, so that a click on it doesn't pick the thing
local function TickOf(row)
  local box = CreateFrame("Button", nil, row)

  box:SetPoint("TOPLEFT", 1, 0)
  box:SetWidth(21)
  box:SetHeight(20)
  UI.Mark(box, 3, -2)
  box:SetScript("OnClick", function()
    local item = row.item

    if TP.PostingAll() then
      return
    elseif item.mark.can then
      local on = not item.mark.on

      if item.mark.doubt and on then
        TP.Tell(format("%s could be worth keeping, and you've ticked it yourself. So it goes up for sale with the others, this once.", item.link))
      end

      TP.TickSale(item, on)
    else
      TP.Tell(format("%s: %s", item.link, item.note), true)
    end
  end)
  box:SetScript("OnEnter", function() row:GetScript("OnEnter")(row) end)
  box:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row.icon:ClearAllPoints()
  row.icon:SetPoint("TOPLEFT", 24, -2)

  return box
end

-- keeps something, or lets go of it, whatever it was kept for
function Keep(item)
  if item.kept or item.mark.doubt == "learner" then
    TP.LetGo(item.key)
    TP.Tell(format("%s isn't kept any more, it can go up for sale like everything else. No vendor gets it by itself as long as it brings a lot more at the auction house.", item.link))
  else
    TP.KeepItem(TP.Id(item.key), true)
    TP.Tell(format("I'll leave %s alone from now on. Another right-click lets go of it.", item.link))
  end
end

-- Another limit for what the vendor gets by itself. It asks first, with what goes right now.
local function SetCheap(limit)
  local before = TP.opt.cheap or 0

  if limit == before then
    return
  elseif limit == 0 then
    TP.opt.cheap = 0
    TP.Turn()
    TP.Tell("Nothing goes to the vendor any more just because it sells for little.")
    return
  end

  -- what would go with it
  TP.opt.cheap = limit
  TP.Turn()

  local count, sum, names = TP.CheapNews()

  TP.opt.cheap = before
  TP.Turn()

  UI.Ask({ "cheap", format("Vendor what sells for less than %d gold?", limit) }, (count > 0 and format("In your bags that's %s right now, a vendor pays %s: %s%s.\n\n", TP.Plural(count, "thing"), TP.Coins(sum),
    table.concat(names, ", ", 1, min(count, 6)), count > 6 and format(" and %d more", count - 6) or "") or "Right now that's nothing in your bags, or its price isn't known yet.\n\n")
    .. (TP.Owns("vendor") and "From now on it goes by itself, right after you've picked something up." or "From now on it goes by itself at every vendor that you talk to.")
    .. " All pieces of a thing count together. What you keep, what's protected, what a contract or a recipe needs and what has no price from the last 7 days stays.", "Yes, by itself", function()
      TP.opt.cheap = limit
      TP.Turn()
      TP.Changed()

      if TP.AtVendor() then
        TP.SellJunk()
      else
        TP.AutoSoon()
      end
    end, "Back")
end

-- the list is longer while what goes to the vendor is folded
local LINES, FEWER = 11, 8

-- what's set there, in a few words
local function VendorWords()
  local list = {}

  if TP.opt.grey then
    list[1] = "gray"
  end

  if (TP.opt.cheap or 0) > 0 then
    list[#list + 1] = format("under %dg", TP.opt.cheap)
  end

  return (list[1] and table.concat(list, ", ") or "nothing by itself") .. (list[1] and not TP.opt.raw and ", not raw materials" or "")
end

-- opens what goes to the vendor, or folds it
function TP.FoldVendor(on)
  if not sell.fold or sell.unfolded == (on and true or false) then
    return
  end

  sell.unfolded = on and true or false
  sell.list.base = on and FEWER or LINES
  sell.list:More(0)
  sell.fold:ClearAllPoints()
  sell.fold:SetPoint("TOPLEFT", 4, -25 - sell.list.base * 20)
  sell.fold.sign:SetTexture("Interface\\AddOns\\MoophistosTradesmanPanel\\" .. (on and "Down" or "Chevron"))

  for _, one in ipairs(sell.lines) do
    UI.Show(one, on)
  end

  TP.Relaid("sell")
  TP.Changed()
end

local function BuildSell(page)
  -- left: what's in the bags, what it brings, and what goes up for sale in one go
  local box = UI.Box(page, 0, 0, 292, 314)

  sell.bags = box
  sell.every = CreateFrame("Button", nil, box)
  sell.every:SetPoint("TOPLEFT", 3, -3)
  sell.every:SetWidth(21)
  sell.every:SetHeight(20)
  UI.Mark(sell.every, 3, -2)
  sell.every:SetScript("OnClick", function()
    if not TP.PostingAll() then
      TP.TickSales(not sell.full)
    end
  end)
  UI.Tip(sell.every, "Tick everything", function()
    return format("Everything that may be sold gets a tick, now and whenever something new lies in your bags. A tick that you take out again stays out.\n\nWhat may be worth keeping gets one, too, and its "
      .. "price is orange: what you keep or still need, and what your contracts are waiting for. Before any of that goes up I ask you once, with all of it by name.\n\nWhat brings less than %d%% more than a "
      .. "vendor pays stays in any case.", TP.opt.least)
  end)
  sell.title = UI.Label(box, "GameFontNormalSmall", 26, -8, 140)
  UI.Label(box, "GameFontNormalSmall", 142, -8, 130, "RIGHT"):SetText("Brings, after the fee")
  sell.list = UI.List(box, 1, -24, 290, LINES, 20, { { 44, 134, nil, "GameFontHighlight" }, { 180, 90, "RIGHT", "GameFontHighlight" } },
    function(row, item)
      local name = string.gsub(TP.ListName(item.key, item.name, item.quality), "Tome of Echo: ", "Tome: ")

      row.box = row.box or TickOf(row)
      row.box.square:SetAlpha(not item.mark.can and 0.3 or item.mark.doubt and not item.mark.on and 0.65 or 1)
      UI.Show(row.box.tick, item.mark.on)
      row.icon:SetTexture(item.texture)
      row.text[1]:SetText(name .. (item.count > 1 and " x" .. item.count or ""))
      row.text[2]:SetText(Brings(item))
    end, function(item, which)
      sell.clicks = (sell.clicks or 0) + 1

      if which == "RightButton" then
        Keep(item)
      elseif not TP.Posting() and not TP.PostingAll() and (item.key ~= sell.key or not sell.busy) then
        Choose(item.key)
      end
    end)
  -- what isn't worth an auction, folded at first
  sell.fold = CreateFrame("Button", nil, box)
  sell.fold:SetPoint("TOPLEFT", 4, -25 - LINES * 20)
  sell.fold:SetWidth(284)
  sell.fold:SetHeight(20)
  UI.Row(sell.fold, "HIGHLIGHT", 20, "veil")
  sell.fold.sign = UI.Art(sell.fold, "Chevron", 6, -5, 10, 10, "ARTWORK", "soft")
  sell.fold.name = UI.Label(sell.fold, "GameFontHighlightSmall", 22, -4, 78)
  sell.fold.name:SetText("To the vendor")
  sell.fold.words = MooSkin.Ink(UI.Label(sell.fold, "GameFontHighlightSmall", 92, -4, 188), "soft")
  sell.fold.words:SetHeight(13)
  sell.fold:SetScript("OnClick", function() TP.FoldVendor(not sell.unfolded) end)
  UI.Tip(sell.fold, "What goes to the vendor", function()
    return format("Right now: %s. An auction has to bring at least %d%% more than a vendor pays, or the thing stays in your bags.\n\nA click shows the switches.", VendorWords(), TP.opt.least)
  end)
  sell.under = UI.Label(box, "GameFontHighlightSmall", 10, -212, 84)
  sell.under:SetText("Vendor it under")
  sell.cheap = UI.Choice(box, 95, -207, { { 0, "Off", 30 }, { 1, "1g", 26 }, { 5, "5g", 26 }, { 10, "10g", 30 }, { 25, "25g", 30 }, { 50, "50g", 30 } }, function() return TP.opt.cheap or 0 end, SetCheap)

  for _, button in ipairs(sell.cheap.buttons) do
    UI.Tip(button, function() return button.value == 0 and "Off" or format("Vendor what sells for less than %d gold", button.value) end, function()
      return button.value == 0 and "Nothing goes to the vendor just because it sells for little." or "An auction for a few silver costs more clicks than it brings. What all pieces of a thing in your bags bring together at "
        .. "the auction house counts, by a price from the last 7 days. What you keep, what's protected, what a contract or a recipe needs and what has no price yet stays. " .. (TP.Owns("vendor")
        and "It goes by itself, right after you've picked something up." or "It goes by itself at every vendor that you talk to.")
    end)
  end

  sell.raw = UI.Tick(box, 6, -226, 200, "Raw materials, too", function(on)
    TP.opt.raw = on
    TP.Turn()
  end)
  UI.Tip(sell.raw, "Raw materials, too", "Cloth, ore, herbs, leather, meat, dust, uncut gems and the like. Without this they stay in your bags, because contracts and most buyers want what's made of them: bolts, bars, kits, "
    .. "potions. You can still tick a single one.")
  sell.lines = { sell.under, sell.raw, UI.Label(box, "GameFontHighlightSmall", 10, -253, 50), UI.Label(box, "GameFontHighlightSmall", 94, -253, 190) }
  sell.lines[3]:SetText("At least")
  sell.lines[4]:SetText("% more than a vendor pays, or it stays")
  sell.all = UI.Push(box, "", 8, -270, 276, SellTicked)
  UI.Tip(sell.all, "Sell everything that has a tick", function()
    local list, sum, deposit, unknown = TP.TickedSales(sell.items)
    local folded = select(2, TP.Needed())

    if TP.PostingAll() and TP.PostingAll().wait then
      return "The game wants a click from you for each auction. Don't click for a while, and it stops by itself."
    end

    if #list == 0 then
      return "Nothing has a tick yet. Tick what you want to sell in the list, or the box at the top for all of it."
    end

    return format("One thing after the other: I look up its price, go just below the cheapest one, and put all of it up for %s. What turns out to bring too little stays in your bags.\n\n%s together, %s after "
      .. "the fee%s. The deposit is about %s, and it's gone for what nobody buys.%s", ({ "12 hours", "24 hours", "48 hours" })[TP.opt.hours] or "24 hours", TP.Plural(#list, "thing"), TP.Coins(sum), unknown > 0
      and format(", without %s that %s no price yet", unknown, unknown == 1 and "has" or "have") or "", TP.Coins(deposit), folded
      and "\n\nA headline in your quest log is folded up, so I can't see what those contracts are waiting for." or "")
  end)
  UI.Label(box, "GameFontHighlightSmall", 10, -299, 210):SetText(UI.GREY .. "Right-click: keep it, or let go of it.|r")
  sell.log = UI.Quiet(UI.Push(box, "Sold", 224, -294, 60, function() TP.ShowPast("past", "sold") TP.Go("mine") end))
  sell.log:SetHeight(18)
  UI.Tip(sell.log, "What you've sold", "The log of your auctions: what has sold, when, for how much, and to whom. /mtp sold opens it, too.")
  sell.none = UI.Label(box, "GameFontHighlight", 20, -90, 250, "CENTER")
  sell.none:SetText("There is nothing in your bags that others could buy.")

  -- right: the thing, and where it goes
  local head = UI.Box(page, 300, 0, 376, 72)

  sell.square = UI.Square(head, 11, -15, 42)
  sell.name = UI.Label(head, "GameFontNormal", 64, -10, 304)
  sell.name:SetHeight(14)
  sell.verdict = UI.Label(head, "GameFontHighlight", 64, -27, 304)
  sell.reasonWhere = UI.Label(head, "GameFontHighlightSmall", 64, -44, 304)
  sell.keep = UI.Quiet(UI.Push(head, "", 278, -22, 90, function()
    local item = Find(sell.key)

    if item then
      Keep(item)
    end
  end))
  sell.keep:SetHeight(18)
  UI.Tip(sell.keep, function() return sell.keep.kept and "Don't keep it" or "Keep it" end, function()
    return sell.keep.kept and "It counts like everything else from then on: it gets a tick with the others and can go up for sale. No vendor gets it by itself as long as it brings a lot more at the auction house."
      or "It stays in your bags. The box at the top still ticks it, but I ask you before it goes up."
  end)

  -- the price, how many, how long
  local form = UI.Box(page, 300, -80, 376, 106)

  sell.form = form
  UI.Label(form, "GameFontNormalSmall", 11, -9, 180):SetText("Price for one")
  sell.price = UI.MoneyBox(form, 9, -22, function(copper)
    sell.unit, sell.typed = copper, true
  end)
  sell.hint = UI.Label(form, "GameFontHighlightSmall", 11, -46, 200)
  -- what others have really sold it for, see Sold.lua
  sell.real = UI.Label(form, "GameFontHighlightSmall", 11, -60, 204)
  sell.number = UI.Count(form, 15, -76, 30, 3, function(text)
    sell.stacks = max(1, tonumber(text) or 1)
  end)
  UI.Label(form, "GameFontHighlightSmall", 48, -81, 66, "CENTER"):SetText("auctions of")
  UI.Label(form, "GameFontHighlightSmall", 160, -81, 40):SetText("each")
  sell.size = UI.Count(form, 120, -76, 34, 4, function(text)
    local item = Find(sell.key)
    local stack = item and max(1, min(tonumber(text) or 1, item.stack, item.count)) or 1

    -- another size: as many of those as there are
    if item and stack ~= sell.stack then
      sell.stack = stack
      sell.stacks = Most(item)
      sell.number:SetText(tostring(sell.stacks))
    end
  end)
  UI.Label(form, "GameFontNormalSmall", 222, -9, 140):SetText("How long")
  sell.hours = UI.Choice(form, 221, -23, { { 1, "12 h", 45 }, { 2, "24 h", 45 }, { 3, "48 h", 45 } }, function() return TP.opt.hours end,
    function(hours) TP.opt.hours = hours end)
  sell.sums = {}

  for index, text in ipairs({ "All of it", "", "", "A vendor pays" }) do
    local y = -47 - (index - 1) * 13

    sell.sums[index] = { UI.Label(form, "GameFontHighlightSmall", 222, y, 90), UI.Label(form, "GameFontHighlightSmall", 270, y, 96, "RIGHT") }
    sell.sums[index][1]:SetText(UI.GREY .. text .. "|r")
  end

  -- the others that are for sale
  local more = UI.Box(page, 300, -194, 376, 120)

  sell.others = more
  sell.head = {}

  for index, one in ipairs({ { "", 10, 160 }, { "Pieces", 116, 50, "RIGHT" }, { "All of it", 172, 84, "RIGHT" }, { "Seller", 268, 90 } }) do
    sell.head[index] = UI.Head(more, one[2], -7, one[3], one[4])
    sell.head[index]:SetText(one[1])
  end

  sell.nobody = UI.Label(more, "GameFontHighlightSmall", 10, -8, 356)
  sell.table = UI.List(more, 1, -22, 374, 5, 19, { { 25, 100 }, { 115, 50, "RIGHT" }, { 171, 84, "RIGHT" }, { 267, 84 } },
    function(row, one)
      row.icon:SetTexture(TP.Icon(one.key))
      row.text[1]:SetText(TP.Exact(one.unit))
      row.text[2]:SetText(one.same > 1 and format("%d x %d", one.same, one.count) or one.count)
      row.text[3]:SetText(TP.Money(one.buyout))
      row.text[4]:SetText(one.mine and "You" or one.owner or UI.GREY .. "-|r")
    end, function(one)
      sell.unit, sell.typed = one.mine and floor(one.unit) or max(1, floor(one.unit) - 1), true
      sell.price:Set(sell.unit)
    end)

  -- the bar at the bottom: what you're about to do, what you get for it, and the button. It's in the same place on every page.
  local bar = UI.Bar(page)

  sell.bar = bar
  sell.post = UI.Big(UI.Push(bar, "", 496, -8, 172, Post))
  sell.open = UI.Big(UI.Push(bar, "Open the auction house", 496, -8, 172, TP.OpenAuction))
  sell.sellOne = UI.Big(UI.Push(bar, "", 496, -8, 172, ToVendor))
  sell.far = UI.Label(bar, "GameFontHighlightSmall", 496, -19, 172, "CENTER")

  -- how much more than a vendor pays it has to be for what has a tick
  sell.least = UI.Count(box, 60, -248, 28, 3, function(text)
    local least = tonumber(text)

    if least and least ~= TP.opt.least then
      TP.opt.least = least
      TP.Turn()
    end
  end)
  sell.lines[#sell.lines + 1] = sell.least

  for _, button in ipairs(sell.cheap.buttons) do
    sell.lines[#sell.lines + 1] = button
  end

  for _, one in ipairs(sell.lines) do
    one:Hide()
  end
end

-- auctions with the same price, size and seller in one line
local function Together(rows)
  local list, seen = {}, {}

  for _, row in ipairs(rows) do
    local id = format("%s/%d/%d/%s", row.key, row.buyout, row.count, row.owner or "?")

    if seen[id] then
      seen[id].same = seen[id].same + 1
    else
      seen[id] = { unit = row.unit, count = row.count, buyout = row.buyout, owner = row.owner, mine = row.mine, link = row.link, key = row.key,
        same = 1 }
      list[#list + 1] = seen[id]
    end
  end

  return list
end

-- Only one button, and only one that works here: "post", "open" (the Toolbelt's auction house) or "vendor". Otherwise words that say where to go.
local function Offer(what, far)
  UI.Show(sell.post, what == "post")
  UI.Show(sell.open, what == "open")
  UI.Show(sell.sellOne, what == "vendor")
  sell.far:SetText(far and UI.GREY .. far .. "|r" or "")
end

-- the ticks, and the button that sells all of them. Returns how many there are.
local function RefreshTicks()
  local list, sum, _, unknown, full = TP.TickedSales(sell.items)
  local run, there = TP.PostingAll(), TP.AtAuction()

  sell.raw:SetChecked(TP.opt.raw)

  -- with nothing left that may go it still shows whether new things get a tick
  sell.full = full or #list == 0 and TP.opt.sellall
  UI.Show(sell.every, #sell.items > 0)
  UI.Show(sell.every.tick, sell.full)
  sell.all:SetText(run and (run.stop and "Stopping..." or run.wait and format("Post the next one, %d of %d", min(run.at, run.all), run.all) or format("Stop, %d of %d", min(run.at, run.all), run.all)) or #list == 0 and "Sell what's ticked" or not there and (TP.Owns("auction")
    and "Open the auction house" or format("%s, at any auctioneer", TP.Plural(#list, "thing"))) or format("Sell %s for %s%s", TP.Plural(#list, "thing"), TP.Coins(sum), unknown > 0 and " or more" or ""))
  UI.Enable(sell.all, run and not run.stop or not run and #list > 0 and (there or TP.Owns("auction")) and not TP.Posting())
  UI.Look(sell.all, (run and not run.wait or #list == 0) and "quiet" or "main")
  sell.fold.words:SetText(sell.unfolded and "" or VendorWords())

  return #list
end

-- the line for something that's kept
local KEPT = { kept = "Your own right-click. Another one lets go of it.", protected = "You've protected it with an alt-click, for Ebonhold's own scrap button.", own = "It's one of Ebonhold's own things.",
  better = "It's better than what you wear.", affix = "You don't know its affix yet, the anvil can take it out.", dust = "It waits for the disenchanter." }

local function RefreshSell()
  if Renew() then
    CheckBags()
  end

  local run = TP.PostingAll()

  sell.title:SetText(run and run.name or sell.checking and format("Looking up %s", TP.Plural(sell.checking, "price")) or "In your bags")

  local item, busy = Find(sell.key), TP.Posting() or run ~= nil
  local ticked = RefreshTicks()
  local there, shop = TP.AtAuction(), TP.AtVendor()

  sell.list.selected = item
  sell.list:Set(sell.items)
  UI.Show(sell.none, #sell.items == 0)
  UI.Show(sell.square, item)
  UI.Show(sell.form, item)
  UI.Show(sell.keep, item)
  sell.keep.kept = item and (item.kept or item.mark.doubt == "learner") and true or false
  sell.keep:SetText(sell.keep.kept and "Don't keep it" or "Keep it")
  sell.square.link = item and item.link
  sell.square.icon:SetTexture(item and item.texture or nil)
  sell.name:SetText(item and TP.Colored(item.name, item.quality) .. (item.count > 1 and format("  |cffffffffx%d|r", item.count) or "")
    or "Pick something at the left")

  if not item then
    sell.cheap:Refresh()
    sell.verdict:SetText("")
    sell.reasonWhere:SetText("I'll tell you whether it's better at the auction house or at a vendor, and what's a good price.")
    sell.head[1]:SetText("")
    sell.nobody:SetText("")
    sell.table:Set({})
    Offer(nil)
    sell.bar:Write("Nothing picked", "", "")

    return
  end

  local unit = sell.unit and sell.unit > 0 and sell.unit or nil
  local stacks = min(sell.stacks, Most(item))
  local pieces = sell.stack * stacks
  local where, _, why = TP.Where(item.key, false, unit, TP.opt.hours, pieces)

  if item.cheap then
    where, why = "vendor", TP.CheapWords(item.cheap)
  end

  local vendor = TP.Vendor(item.link)
  local tome = TP.Tome(TP.Id(item.key))
  local kind, drop = nil, nil

  if tome then
    kind, drop = TP.Worth(tome.item)
  end

  local learner = where == "vendor" and TP.Choice(item.key) ~= "free" and TP.Learner(TP.Id(item.key))
  local top = TP.Affix(item.key)

  sell.verdict:SetText(item.kept == "wish" and "On your wishlist: |cff4fa3fflearn it!|r" or item.kept == "build" and "Your build needs it: |cff4fa3fflearn it!|r" or item.kept and "You want to keep this" or learner
    and "Better |cff4fa3fflearn it|r" or not where and top and "Nobody else sells this V" or where == "auction" and "Better at the " .. UI.GREEN .. "auction house|r"
    or where == "vendor" and "Better at a " .. UI.ORANGE .. "vendor|r" or "")
  sell.reasonWhere:SetText(item.kept == "wish" and "One of your builds needs this tome." or item.kept == "build" and format("You don't know %s yet. The anvil takes it out%s and destroys the item.", TP.AffixName(top),
    top.out and format(" for %s", TP.Coins(top.out)) or "") or item.kept and KEPT[item.kept] or not where and top
    and "It can be worth a lot. Type your own price below." or (learner and format("%s this tome yet, and it brings next to nothing.", learner == TP.name and "You don't know"
    or learner .. " doesn't know") or why) .. (kind == "soon" and format(" %sSell it soon: once %s opens, %s drops it %s.|r", UI.ORANGE, drop.place,
    drop.boss, TP.Often(drop)) or item.low and UI.GREY .. " Its affix isn't a V, so it doesn't count.|r"
    or top and format(" %s", sell.basis == top.key and top.name .. " makes the price." or "At this item level the thing itself is "
    .. "worth more than its " .. top.name .. ".") or ""))
  sell.hint:SetText(Reason())
  sell.real:SetText(TP.Really(item.key) and UI.GREEN .. "Sold: " .. TP.ReallyWords(item.key) .. "|r" or "")
  sell.hours:Refresh()
  sell.cheap:Refresh()

  local price = floor((unit or 0) * sell.stack + 0.5) * stacks
  local net = TP.Net(price)
  local deposit = TP.DepositFor(vendor, TP.opt.hours, pieces)

  -- what can be done with it here
  local what, far

  if busy or there then
    what = "post"
  elseif where == "vendor" then
    what, far = (shop or TP.Owns("vendor")) and "vendor" or nil, "at any vendor"
  elseif shop and vendor > 0 then
    what = "vendor"                     -- the auction house pays more, so this one asks first
  else
    what, far = TP.Owns("auction") and not shop and "open" or nil, "at any auctioneer"
  end

  local sale = what == "vendor" or not what and where == "vendor"

  sell.sums[2][1]:SetText(format("%sFee, %d%%|r", UI.GREY, TP.Cut() * 100 + 0.5))
  sell.sums[3][1]:SetText(UI.GREY .. (TP.realm.deposit and "Deposit" or "Deposit, about") .. "|r")
  sell.sums[1][2]:SetText(unit and TP.Exact(price) or "-")
  sell.sums[2][2]:SetText(unit and "-" .. TP.Exact(price - net) or "-")
  sell.sums[3][2]:SetText(deposit > 0 and TP.Exact(deposit) or "hardly any")
  sell.sums[4][2]:SetText(vendor > 0 and TP.Exact(vendor * pieces) or "nothing")

  Offer(what, not what and far)
  sell.post:SetText(busy and "Posting..." or format("%s %s", where == "vendor" and "Still post" or "Post", TP.Plural(stacks, "auction")))
  UI.Enable(sell.post, unit and not busy and not sell.busy and GetTime() >= (sell.from or 0))
  UI.Look(sell.post, (where == "vendor" or item.kept or ticked > 0) and "quiet" or "main")
  UI.Big(sell.post)
  sell.sellOne:SetText("Sell it to the vendor")
  UI.Enable(sell.sellOne, vendor > 0 and not TP.Selling())
  UI.Look(sell.sellOne, (where ~= "vendor" or item.kept) and "quiet" or "main")
  UI.Big(sell.sellOne)
  sell.bar:Write(sale and format("%d %s", item.count, item.name) or format("%s of %d %s", TP.Plural(stacks, "auction"), sell.stack, item.name),
    sale and "A vendor gives back the last 12 things that you've sold." or TP.Amount(item.name, TP.Id(item.key)) == sell.stack and format("%d each, that's what a call board contract asks for.", sell.stack)
    or "You only get the deposit back when it sells.",
    sale and TP.Exact(vendor * item.count) or unit and TP.Exact(net) or "", item.texture)

  local rows = sell.rows

  sell.head[1]:SetText(sell.busy and "Looking..." or #rows > 0 and (Affix() and Affix().name or "Others want") or sell.looked
    and "Nobody else sells it" or "")
  sell.nobody:SetText(not TP.AtAuction() and #rows == 0 and UI.GREY .. "At an auctioneer you see here what others want for it.|r" or "")

  for index = 2, 4 do
    UI.Show(sell.head[index], #rows > 0)
  end

  if sell.shown ~= rows then
    sell.shown = rows
    sell.table:Set(Together(rows), true)
  end
end

TP.Page({
  name = "sell", title = "Sell", line = "My bags",
  about = "Click a thing in your bags. You see whether the auction house or a vendor pays more, and one click posts it.",
  icon = "INV_Misc_Coin_02", place = 2, anew = true,
  build = BuildSell,
  refresh = RefreshSell,
  show = function()
    sell.items, sell.turn, sell.skip = Sellable(), TP.turn, {}
    sell.least:SetText(tostring(TP.opt.least))

    local item = Find(sell.key) or sell.items[1] and not sell.items[1].kept and sell.items[1] or nil

    if item and (item.key ~= sell.key or TP.AtAuction()) then
      Choose(item.key)
    end
  end,
  hide = function()
    if TP.AtAuction() and not TP.Posting() then
      TP.EmptySlot()
    end
  end,
  parts = function()
    local form = sell.form

    return { open = sell.open, list = sell.bags, all = sell.all, every = sell.every, raw = sell.raw, log = sell.log, cheap = { sell.bags, 6, -205, 280, 22 }, ticks = { sell.bags, 0, 0, 26, 246 }, least = { sell.bags, 6, -246, 280, 22 }, price = { form, 4, -4, 206, 66 }, stacks = { form, 4, -72, 206, 27 },
      hours = { form, 216, -4, 154, 42 }, sums = sell.bar, others = sell.others, post = sell.post, picked = sell.key, clicks = sell.clicks or 0,
      posting = TP.Posting() and true or false }
  end,
})
