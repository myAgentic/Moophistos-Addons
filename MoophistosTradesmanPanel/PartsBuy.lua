-- "Buy materials": a small window with what's still missing for a recipe or for the queue, after your bags, your banks and your mail. It says where each thing is sold and what it costs, and the button does the
-- next step: it looks around at the auction house, buys there, or buys from the vendor whose window is open. Nothing is paid without a click on a button that says the sum. Moophisto's own wish.
--
-- The auction house is the work of Basket.lua, this one only tells it what's wanted. The window stays open while you walk from one to the other.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local ceil, max, min = math.ceil, math.max, math.min
local format = string.format

local WIDE, ROW = 400, 21
local FEW, MANY = 3, 8                  -- lines that it has room for, and how many it grows to
local TOP, FOOT = 58, 92                -- above the lines, and below them
local SAFE = 0.5                        -- seconds that a button with a new sum on it rests, so that nobody buys by accident
local CALLS = 40                        -- purchases from a vendor with one click
local WAIT = 4                          -- seconds until a vendor should have handed it over
local DEARER = 1.5                      -- a vendor may take so many times what it costs elsewhere

local window
local job                               -- { title, missing = function, wants, names, finished = see Basket.Craft, done = everything was there once }
local looked = {}                       -- name -> true: the auction house had nothing for a fair price just now
local looking = false                   -- it wants to look around as soon as the auction house has time for it
local paying                            -- { till, list = { { id, name, count, goal } }, copper }: the vendor is just handing it over
local sum, since = nil, 0               -- what stood on the button, and since when

-- What's missing: { { id, name, left, price, vendor, stored, coming }, ... }. price: about, for one.

local function ForParts(parts, count)
  local list = {}

  for _, one in ipairs((TP.PartsFor(parts, count))) do
    local coming = min(one.short - one.get, TP.Coming(one.name))
    local price, vendor = TP.MaterialCost(one.id)

    list[#list + 1] = { id = one.id, name = one.name, left = one.short - one.get - coming, price = price, vendor = vendor, stored = one.get, coming = coming }
  end

  return list
end

local function ForQueue()
  local list, plan = {}, TP.QueuePlan()

  for _, step in ipairs(plan.buy) do
    list[#list + 1] = { id = step.id, name = step.name, left = step.count, price = step.price, vendor = step.vendor, stored = 0, coming = 0 }
  end

  for id, count in pairs(plan.fetch) do
    list[#list + 1] = { id = id, name = TP.Thing(tostring(id)) or "Item " .. id, left = 0, stored = count, coming = 0 }
  end

  for id, count in pairs(plan.mail) do
    list[#list + 1] = { id = id, name = TP.Thing(tostring(id)) or "Item " .. id, left = 0, stored = 0, coming = count }
  end

  return list
end

-- what the auction house should have, for Basket.lua
local function Wants(missing)
  local list = {}

  for _, one in ipairs(missing) do
    if one.left > 0 and not one.vendor then
      list[#list + 1] = { name = one.name, left = one.left, most = TP.FairMost(one.id, one.price) }
    end
  end

  return list
end

-- how many of these materials nobody has yet, neither your bags nor your banks nor your mail
function TP.ToBuy(parts, count)
  local all = 0

  for _, one in ipairs(ForParts(parts, count)) do
    all = all + max(0, one.left)
  end

  return all
end

-- What the vendor whose window is open has of it: id -> { at, price, pieces, times, copper, count }. pieces: so many for the price. Nothing that costs more than gold, and nothing that costs far less elsewhere.
local function Offers(missing)
  local list = {}

  if not TP.AtVendor() then
    return list
  end

  for at = 1, GetMerchantNumItems() do
    local id = TP.Id(TP.Key(GetMerchantItemLink(at) or "") or "")
    local _, _, price, pieces, there, _, extra = GetMerchantItemInfo(at)

    for _, one in ipairs(id and price and price > 0 and not extra and there ~= 0 and missing or {}) do
      pieces = max(1, pieces or 1)

      if one.id == id and one.left > 0 and not list[id] and (one.vendor or not one.price or price / pieces <= one.price * DEARER) then
        local times = ceil(one.left / pieces)

        -- some things run out
        times = there and there > 0 and min(times, there) or times
        list[id] = { at = at, price = price, pieces = pieces, times = times, copper = times * price, count = times * pieces }
      end
    end
  end

  return list
end

-- your click at the vendor
local function BuyHere(missing)
  local offers, calls, copper, list = Offers(missing), 0, 0, {}

  for _, one in ipairs(missing) do
    copper = copper + (offers[one.id] and offers[one.id].copper or 0)
  end

  if copper > GetMoney() then
    return TP.Tell(TP.Short(copper), true)
  end

  copper = 0

  for _, one in ipairs(missing) do
    local offer = offers[one.id]

    if offer then
      local most = max(1, GetMerchantItemMaxStack(offer.at) or 1)
      local left, got = offer.times, 0

      while left > 0 and calls < CALLS do
        -- What comes in packs is bought pack by pack: whether the number means packs or pieces there isn't the same everywhere
        local now = offer.pieces == 1 and min(left, most) or 1

        if offer.pieces == 1 then
          BuyMerchantItem(offer.at, now)
        else
          BuyMerchantItem(offer.at)
        end

        left, got, calls = left - now, got + now, calls + 1
      end

      if got > 0 then
        copper = copper + got * offer.price
        list[#list + 1] = { id = one.id, name = one.name, count = got * offer.pieces, goal = (GetItemCount(one.id) or 0) + got * offer.pieces }
      end
    end
  end

  if list[1] then
    paying = { till = GetTime() + WAIT, list = list, copper = copper }
  end
end

-- has the vendor handed it over?
local function Paid()
  local there = true

  for _, one in ipairs(paying.list) do
    there = there and (GetItemCount(one.id) or 0) >= one.goal
  end

  if there then
    local words = {}

    for index, one in ipairs(paying.list) do
      words[index] = format("%d %s", one.count, one.name)
    end

    TP.Tell(format("Bought %s for %s.", table.concat(words, ", "), TP.Money(paying.copper)))
  elseif GetTime() > paying.till then
    TP.Tell("The vendor didn't hand over all of it. Is there room in your bags?", true)
  else
    return
  end

  paying = nil
  TP.Turn()
end

-- What comes next: { kind, words, can, note, copper }
local function Step(missing, offers)
  local now = TP.Basket.Now(true, job)
  local here, things, copper = nil, 0, 0
  local wants, goods, tried = 0, nil, 0

  for _, one in ipairs(missing) do
    if offers[one.id] then
      here, things, copper = here or one.name, things + 1, copper + offers[one.id].copper
    elseif one.left > 0 and one.vendor then
      goods = goods or one.name
    elseif one.left > 0 and looked[one.name] then
      tried = tried + 1
    elseif one.left > 0 then
      wants = wants + 1
    end
  end

  if paying then
    return { words = "Buying..." }
  elseif now then
    local words = now.words

    -- what's on the list, and not how many auctions that is
    if now.can and now.steps == 1 then
      words = format("Buy %s for %s", now.lines[2] and TP.Plural(#now.lines, "thing") or now.lines[1].name, TP.Coins(now.sum))
    end

    return { kind = now.can and "house" or nil, words = words, can = now.can, note = now.note, copper = now.can and now.sum or nil }
  elseif here then
    return { kind = "vendor", words = format("Buy %s for %s", things == 1 and here or TP.Plural(things, "thing"), TP.Coins(copper)), can = true, copper = copper,
      note = GetMoney() < copper and TP.Short(copper) or "From this vendor, with one click." }
  elseif looking and TP.AtAuction() then
    return { words = "One moment..." }
  elseif wants > 0 and TP.AtAuction() then
    return { kind = "look", words = "Look up the prices", can = true, note = "It only looks. You see the sum before anything is bought." }
  elseif wants > 0 and TP.Owns("auction") then
    return { kind = "open", words = "Open the auction house", can = true, note = "You see the sum there before anything is bought." }
  elseif wants > 0 then
    return { words = "Go to an auctioneer", note = "This window stays open and goes on there." .. (goods and format(" %s comes from a vendor for trade goods.", goods) or "") }
  elseif goods then
    return { words = "Go to a vendor", note = format("%s %s. Open the window of a vendor for trade goods, and the button buys it.", TP.AtVendor() and "This vendor doesn't have" or "Vendors for trade goods have", goods) }
  elseif tried > 0 then
    return { kind = TP.AtAuction() and "look" or nil, words = "Look again", can = TP.AtAuction(), note = "Nobody sells the rest for a fair price right now." }
  end

  return { kind = "close", words = "Close", can = true, note = "There's nothing left to buy." }
end

local function Look()
  looking, looked = true, {}
end

-- it looks as soon as nothing else is going on there
local function Try()
  if not TP.AtAuction() then
    return
  elseif TP.Basket.Now(true, job) then
    looking = false
  elseif not TP.Basket.Busy() and TP.Basket.Craft(job) then
    looking = false
  end
end

local function Click()
  local missing = job.missing()
  local offers = Offers(missing)
  local step = Step(missing, offers)

  -- the sum has to be the one that you've seen
  if not step.can or step.copper and (step.copper ~= sum or GetTime() < since + SAFE) then
    return
  elseif step.kind == "vendor" then
    BuyHere(missing)
  elseif step.kind == "house" then
    TP.Basket.Craft(job)
  elseif step.kind == "look" then
    Look()
    Try()
  elseif step.kind == "open" then
    Look()
    TP.OpenAuction()
  elseif step.kind == "close" then
    window:Hide()
  end
end

-- one line of the list: how many, where, and what that costs
local function Line(one, offer, lot)
  local quality = select(2, TP.Thing(tostring(one.id)))
  local high = not lot and not offer and looked[one.name] and one.left > 0
  local low, most = high and TP.Value(tostring(one.id)) or nil, TP.FairMost(one.id, one.price)
  local line = { id = one.id, link = "item:" .. one.id, name = TP.Colored(one.name, quality) }

  if lot then
    line.count, line.where, line.copper = lot.count, "auction house", TP.Money(lot.copper)
    line.note = lot.count > one.left and format("You need %d. The cheapest auctions have some more in them.", one.left) or nil
  elseif offer then
    line.count, line.where, line.copper = offer.count, "this vendor", TP.Money(offer.copper)
    line.note = offer.count > one.left and format("You need %d. It comes in packs of %d.", one.left, offer.pieces) or nil
  elseif one.left > 0 then
    line.count, line.where = one.left, one.vendor and "a vendor" or "auction house"
    line.copper = high and UI.ORANGE .. (low and most and low > most and "too dear" or "none there") .. "|r" or one.price and UI.GREY .. "about|r " .. TP.Money(one.price * one.left) or UI.GREY .. "no price yet|r"
    line.note = high and low and most and low > most and format("The cheapest one costs %s. I don't go above %s for one.", TP.Coins(low), TP.Coins(most)) or nil
  elseif one.stored > 0 then
    line.count, line.where, line.copper = one.stored, "your banks", UI.GREY .. "-|r"
    line.note = "\"Grab materials\" takes it out."
  elseif one.coming > 0 then
    line.count, line.where, line.copper = one.coming, "your mailbox", UI.GREY .. "-|r"
    line.note = "You've bought it already."
  else
    return nil
  end

  return line
end

local function Refresh()
  if paying then
    Paid()
  end

  if looking then
    Try()
  end

  local missing = job.missing()
  local offers = Offers(missing)
  local step = Step(missing, offers)
  local now, lots, list, copper, unknown, left = TP.Basket.Now(true, job), {}, {}, 0, false, 0

  for _, lot in ipairs(now and now.state ~= "look" and now.lines or {}) do
    lots[lot.name] = lot
  end

  for _, one in ipairs(missing) do
    local line = Line(one, offers[one.id], lots[one.name])

    list[#list + 1] = line
    left = left + max(0, one.left)

    if one.left > 0 then
      local cost = lots[one.name] and lots[one.name].copper or offers[one.id] and offers[one.id].copper or not looked[one.name] and one.price and one.price * one.left

      copper, unknown = copper + (cost or 0), unknown or not cost
    end
  end

  -- what was there once and is used up now isn't missing again
  if left == 0 and not now and not paying then
    job.done = true
  end

  if job.done then
    step = { kind = "close", words = "Close", can = true, note = list[1] and "There's nothing left to buy." or "You have everything." }
  end

  if step.copper ~= sum then
    sum, since = step.copper, GetTime()
  end

  list = job.done and left > 0 and {} or list

  local rows = max(FEW, min(MANY, #list))

  window.head:SetText(job.title .. (TP.BanksSeen() and "" or UI.ORANGE .. "  I haven't looked into your banks yet.|r"))
  window.list:More(rows - FEW)
  window.list:Set(list)
  window:SetHeight(TOP + rows * ROW + FOOT)
  window.sum:SetText(job.done and "" or copper > 0 and format("%s %s%s", UI.GREY .. "In all about|r", TP.Money(copper), unknown and UI.GREY .. " and more|r" or "") or "")
  window.have:SetText(UI.GREY .. "You have|r " .. TP.Money(GetMoney()))
  window.note:SetText(step.note or "")
  window.yes:SetText(step.words)
  UI.Enable(window.yes, step.can and not (step.copper and GetTime() < since + SAFE))
end

local function Build()
  window = UI.Popup("TradesmanPanelParts", WIDE, TOP + FEW * ROW + FOOT, "Buy materials", nil, true)
  window.head = UI.Label(window, "GameFontHighlightSmall", 20, -38, WIDE - 40)
  window.head:SetHeight(13)
  window.list = UI.List(window, 12, -TOP, WIDE - 24, FEW, ROW, { { 24, 148 }, { 174, 34, "RIGHT" }, { 216, 74 }, { 288, 72, "RIGHT" } }, function(row, line)
    row.icon:SetTexture(TP.Icon(line.id))
    row.text[1]:SetText(line.name)
    row.text[2]:SetText("x" .. line.count)
    row.text[3]:SetText(UI.GREY .. line.where .. "|r")
    row.text[4]:SetText(line.copper)
  end)

  -- what's below the lines goes along with the lower edge
  local low = CreateFrame("Frame", nil, window)

  low:SetPoint("BOTTOMLEFT")
  low:SetWidth(WIDE)
  low:SetHeight(FOOT)
  window.sum = UI.Label(low, "GameFontHighlightSmall", 20, -8, 200)
  window.have = UI.Label(low, "GameFontHighlightSmall", WIDE - 180, -8, 160, "RIGHT")
  window.note = UI.Label(low, "GameFontHighlightSmall", 20, -26, WIDE - 40)
  window.yes = UI.Golden(UI.Push(low, "", 20, -60, WIDE - 150, Click))
  window.no = UI.Quiet(UI.Push(low, "Not now", WIDE - 122, -60, 102, function() window:Hide() end))

  local clock = 0

  window:SetScript("OnUpdate", function(_, elapsed)
    clock = clock + elapsed

    if clock > 0.15 then
      clock = 0
      Refresh()
    end
  end)
  window:SetScript("OnHide", function()
    looking = false

    if TP.Basket.Now(true, job) then
      TP.Basket.Stop()
    end

    TP.Changed()
  end)
end

local function Show(new)
  if paying or job and TP.Basket.Now(true, job) and TP.Basket.Now(true, job).state == "buying" then
    return TP.Tell("One moment, something is just being bought.", true)
  elseif window and window:IsShown() then
    window:Hide()
  end

  job, looked, looking, sum = new, {}, false, nil
  new.wants = function() return Wants(new.missing()) end
  -- what's still missing then has no fair price
  new.finished = function()
    for _, want in ipairs(new.wants()) do
      looked[want.name] = true
    end
  end

  if not window then
    Build()
  end

  -- at an auctioneer the prices are the next thing anyway, and looking costs nothing
  if TP.AtAuction() and #job.wants() > 0 then
    Look()
  end

  Refresh()
  window:Show()
end

-- for so many of one recipe. parts: see TP.PartsFor
function TP.BuyParts(name, parts, count)
  Show({ title = "For " .. (count > 1 and format("%d %s", count, name) or name), missing = function() return ForParts(parts, count) end })
end

-- for everything in the queue
function TP.BuyForQueue()
  Show({ title = "For your queue", missing = ForQueue, names = TP.PlanNames })
end

TP.On("AUCTION_HOUSE_SHOW", function()
  if window and window:IsShown() and not job.done and not TP.Basket.Busy() and #job.wants() > 0 then
    Look()
  end
end)
