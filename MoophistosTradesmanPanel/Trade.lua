-- The trade window. When you trade with somebody you have an order with, a small window next to it shows what belongs in there. It puts
-- your side in with a click, says whether theirs is right, and writes down what has changed hands. It never accepts a trade for you.

local _, TP = ...
local CreateFrame = MooSize.Frame

local floor, max, min = math.floor, math.max, math.min
local format, gsub = string.format, string.gsub

local UI
local PLACES = 6                        -- the seventh one is only shown, not given away
local STEP = 0.35                       -- seconds between two items

local helper                            -- the window
local partner                           -- who the trade window is open with
local last                              -- what was in it when it was looked at last: { yours, theirs, gold, theirGold }
local accepted, loose                   -- what was in it when you've accepted, and when that was no longer so
local again = false                     -- the panel was open and has made room for the trade window
local whole                             -- the order of which their side was complete a moment ago
local click = 0                         -- goes up with every click on the button for items, so that only the newest one goes on
local sent                              -- the item that is on its way into the trade window: { place, name, when, where it was, what the game said }
local refused = {}                      -- where the things are that the game didn't take, since the last click
local trouble                           -- what went wrong with the last click: { text, when }
local chosen                            -- the id of the order that you've picked yourself, when there are several with them

-- The light at the top: is it right? true, false, or "wait" as long as nobody has put anything in. { color, picture, words }
local LIGHT = {
  [true] = { { 0.06, 0.36, 0.13 }, "ReadyCheck-Ready", "This is right" },
  [false] = { { 0.62, 0.07, 0.04 }, "ReadyCheck-NotReady", "Don't accept yet" },
  wait = { { 0.2, 0.17, 0.19 }, "ReadyCheck-Waiting", "Not ready yet" },
}

-- one half of the window: the items from the shop in it, as page -> how many, how many other things, and whether all places are taken
local function Half(link, info)
  local items, others, used = {}, 0, 0

  for place = 1, PLACES do
    local name, _, count = info(place)

    if name and name ~= "" then
      local good = TP.GoodFor(link(place))

      used = used + 1

      if good then
        items[good.page] = (items[good.page] or 0) + floor(max(1, count or 1) / good.pieces)
      else
        others = others + 1
      end
    end
  end

  return items, others, used == PLACES
end

local function Look()
  if partner then
    local yours, others, full = Half(GetTradePlayerItemLink, GetTradePlayerItemInfo)
    local theirs, _, theirFull = Half(GetTradeTargetItemLink, GetTradeTargetItemInfo)

    last = { yours = yours, theirs = theirs, others = others, full = full, theirFull = theirFull,
      gold = floor((GetPlayerTradeMoney() or 0) / 10000), theirGold = floor((GetTargetTradeMoney() or 0) / 10000) }
  end
end

-- what of the first is missing in the second: page -> how many
local function Missing(want, there)
  local list, some = {}, false

  for page, count in pairs(want) do
    if (there[page] or 0) < count then
      list[page], some = count - (there[page] or 0), true
    end
  end

  return list, some
end

-- What belongs into this trade, see TP.OrderPart. Usually all that's left. When that's too much gold for one trade, or when the seller's places are
-- full, it's what the seller has put in so far, and both panels see the same in there. seen: what was in the window
local function Part(order, seen)
  local rest = TP.OrderRest(order)
  local half, full = order.role == "buy" and seen.theirs or seen.yours, order.role == "buy" and seen.theirFull or order.role == "sell" and seen.full
  local there, some = {}, false

  for page, count in pairs(half) do
    if rest[page] then
      there[page], some = min(count, rest[page]), true
    end
  end

  return TP.OrderPart(order, some and (full or select(3, TP.OrderPart(order)) > 1) and there or nil)
end

-- Is this what was agreed on? Returns true, false or nil when nobody has put anything in, and why.
function TP.TradeIsRight(order)
  local part, gold, trades, ahead = Part(order, last)
  local buying = order.role == "buy"
  local items = buying and last.theirs or last.yours
  local paid = buying and last.gold or last.theirGold
  local missing, some = Missing(part, items)

  if next(items) == nil and paid == 0 then
    return nil, ahead and buying and "This trade is only gold, because the item costs more than one trade can carry. It comes with the last one."
      or format(buying and "%s hasn't put anything in yet." or "%s hasn't put any gold in yet.", order.with)
  elseif buying and some then
    return false, format("This is missing: %s.", TP.NameGoods(missing, 3))
  elseif not buying and paid * 10000 + GetMoney() > TP.CAP then
    return false, "With what you have that's more gold than you can carry. Put some into Moo's Piggy Bank first."
  elseif not buying and paid < gold then
    return false, format("Only %s of %s gold is in there. Don't accept before all of it is.", TP.Number(paid), TP.Number(gold))
  elseif buying and paid > gold then
    return false, format("You're about to pay %s gold too much.", TP.Number(paid - gold))
  elseif buying and paid < gold then
    return false, format("%s gold is still missing on your side.", TP.Number(gold - paid))
  elseif not buying and some then
    return false, format("On your side is still missing: %s.", TP.NameGoods(missing, 3))
  end

  local extra, more = Missing(items, part)

  if not buying and (more or last.others > 0) then
    return false, format("You're about to give more than %s: %s%s.", trades > 1 and "belongs in this trade" or "agreed", TP.NameGoods(extra, 3),
      last.others > 0 and (more and " and " or "") .. TP.Plural(last.others, "other thing") or "")
  elseif trades > 1 then
    return true, format("This is what you've agreed on, for this trade. %s.", TP.Plural(trades - 1, "more trade follows", "more trades follow"))
  end

  return true, "This is what you've agreed on."
end

-- With several orders between you two: the one that this trade is about. That's the one you've picked, then the one that what's in the window belongs
-- to, then the first one that the seller has everything for. The others follow.
local function Ours()
  local list = TP.OrdersWith(partner)

  if #list < 2 then
    return list
  end

  local best, points = nil, 0

  for index, order in ipairs(list) do
    local half, fits = last and (order.role == "buy" and last.theirs or last.yours) or {}, 0

    for page, count in pairs((TP.OrderRest(order))) do
      fits = fits + min(count, half[page] or 0)
    end

    if order.id == chosen then
      fits = 10000
    elseif fits > 0 then
      fits = fits * 10
    elseif order.role == "sell" then
      local all = true

      for page, count in pairs((TP.OrderRest(order))) do
        all = all and TP.InBags(TP.Good(page)) >= count
      end

      fits = all and 1 or 0
    end

    if fits > points then
      best, points = index, fits
    end
  end

  if best then
    table.insert(list, 1, table.remove(list, best))
  end

  return list
end

-- is there something in this place of your half?
local function Taken(place)
  local name = GetTradePlayerItemInfo(place)

  return name ~= nil and name ~= ""
end

-- the first free place in your half
local function FreePlace()
  for place = 1, PLACES do
    if not Taken(place) then
      return place
    end
  end
end

-- Something went wrong: it's said in the window, where you're looking, and in the chat.
local Refresh

local function Trouble(text)
  trouble = { text, GetTime() }
  TP.Tell(text, true)
  Refresh()
  TP.After(12, Refresh)
end

-- an empty place in your bags
local function EmptySlot()
  for bag = 0, 4 do
    local free, family = GetContainerNumFreeSlots(bag)

    if (free or 0) > 0 and (family or 0) == 0 then
      for slot = 1, GetContainerNumSlots(bag) do
        if not GetContainerItemInfo(bag, slot) then
          return bag, slot
        end
      end
    end
  end
end

-- Puts what's missing on your side in, one thing after the other. The game only trades whole stacks, so from a bigger one the right
-- number gets split off first, into an empty place in the bags. Whether something can be traded only the game knows for sure: a tooltip that says
-- "bound" is no reason not to try, those just come last.
local function PutItems(order, mine, steps)
  if not partner or mine ~= click then
    return
  elseif steps < 1 then
    return Trouble("That took too long. Drag the rest into the trade window yourself.")
  end

  -- the server tells when an item is in, and before that the next one would be too early
  if sent and not Taken(sent[1]) then
    if GetTime() - sent[3] < (sent[5] and 1.5 or 4) then
      return TP.After(0.1, function() PutItems(order, mine, steps) end)
    end

    refused[sent[4]] = { sent[2], sent[5] }
  end

  local missing, some = Missing((TP.OrderPart(order)), (Half(GetTradePlayerItemLink, GetTradePlayerItemInfo)))
  local place = FreePlace()

  sent = nil

  if not some then
    return
  elseif not place then
    return TP.Tell("The trade window is full. These go first, for what they cost, and the rest goes into another trade.")
  end

  local whole, bigger, busy, no = {}, {}, false, nil

  TP.EachItem(function(bag, slot, link, count, locked)
    local good = TP.GoodFor(link)
    local need = good and missing[good.page] and missing[good.page] * good.pieces or 0

    if need > 0 and refused[bag * 100 + slot] then
      no = no or refused[bag * 100 + slot]
    elseif need > 0 and locked then
      busy = true
    elseif need > 0 then
      local kind, rank = count <= need and whole or bigger, TP.Look(bag, slot).bound and 2 or 1

      kind[rank] = kind[rank] or { bag, slot, link, need }
    end
  end)

  local one, part = whole[1] or not bigger[1] and whole[2], bigger[1] or bigger[2]

  ClearCursor()

  if one then
    PickupContainerItem(one[1], one[2])

    if CursorHasItem() then
      sent = { place, one[3], GetTime(), one[1] * 100 + one[2] }
      ClickTradeButton(place)
    else
      refused[one[1] * 100 + one[2]] = { one[3] }
    end
  elseif part then
    local bag, slot = EmptySlot()

    if not bag then
      return Trouble("You need an empty place in your bags to split the stack.")
    end

    SplitContainerItem(part[1], part[2], part[4])
    PickupContainerItem(bag, slot)
  elseif no then
    return Trouble(format("The game doesn't let %s into this trade%s. Try to drag it in yourself.", no[1], no[2] and ": " .. gsub(no[2], "%.$", "") or ""))
  elseif not busy then
    return Trouble(format("Not in your bags: %s.", TP.NameGoods(missing, 3)))
  end

  TP.After(STEP, function() PutItems(order, mine, steps - 1) end)
end

-- why something doesn't go in, in the game's own words
TP.On("UI_ERROR_MESSAGE", function(text)
  if sent and not sent[5] and type(text) == "string" and text ~= "" then
    sent[5] = text
  end
end)

-- Writes the sum into the game's own box for gold in the trade window, as if you had typed it. The game does the rest.
local function PutGold(order)
  local _, gold = Part(order, last)
  local copper = min(gold * 10000, GetMoney())

  MoneyInputFrame_SetCopper(TradePlayerInputMoneyFrame, copper)

  if copper < gold * 10000 then
    Trouble(format("You only have %s with you. The rest is %s.", TP.Money(copper), TP.Money(gold * 10000 - copper)))
  end
end

function Refresh()
  if partner then
    Look()
  end

  local list = partner and Ours() or {}
  local order = list[1]

  if not order or not helper then
    if helper then
      helper:Hide()
    end

    return
  end

  local part, gold, trades, ahead = Part(order, last)
  local buying = order.role == "buy"
  local right, why = TP.TradeIsRight(order)
  local _, yours = Missing(part, last.yours)
  local coins = format("%s gold", TP.Number(gold))
  local names = ahead and "Nothing yet, it comes with the last trade" or TP.NameGoods(part, nil, true)

  helper.order = order
  helper.give:SetText(format("%sYou give|r\n%s", UI.GOLD, buying and coins or names))
  helper.get:SetText(format("%sYou get|r\n%s", UI.GOLD, buying and names or coins))
  helper.put:SetText(buying and "Put the gold in" or "Put the items in")
  UI.Enable(helper.put, buying and last.gold < gold or not buying and yours)

  -- Their side was complete, and now something is gone: that's how people get cheated
  local short = buying and select(2, Missing(part, last.theirs)) or not buying and last.theirGold < gold

  if whole == order.id and short then
    PlaySound("RaidWarning")
    helper.changed = true
  elseif not short then
    helper.changed = nil
  end

  whole = not short and order.id or nil

  local light = LIGHT[not helper.changed and right == nil and "wait" or right or false]

  helper.light:SetTexture(unpack(light[1]))
  helper.sign:SetTexture("Interface\\RaidFrame\\" .. light[2])
  helper.title:SetText(helper.changed and "They've changed it!" or light[3])
  helper.with:SetText(format("Order with %s%s", order.with, trades > 1 and format(", %d trades", trades) or ""))

  if trouble and right ~= true and GetTime() - trouble[2] < 11.5 then
    helper.word:SetText(UI.ORANGE .. trouble[1] .. "|r")
  else
    helper.word:SetText((right and UI.GREEN or right == false and "|cffffffff" or UI.GREY) .. why .. "|r")
  end

  UI.Show(helper.other, #list > 1)
  helper:Show()
end

local function Build()
  UI = TP.UI
  helper = CreateFrame("Frame", "TradesmanPanelTrade", TradeFrame)
  helper:SetWidth(232)
  helper:SetHeight(268)
  helper:SetPoint("TOPLEFT", TradeFrame, "TOPRIGHT", -30, -12)
  helper:EnableMouse(true)

  local back = helper:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 1)
  back:SetAllPoints()
  UI.Rim(helper)
  helper.with = UI.Label(helper, "GameFontNormal", 12, -100, 208)
  helper.other = UI.Flat(helper, 160, -97, 62, function()
    local list, at = TP.OrdersWith(partner), 0

    for index, order in ipairs(list) do
      at = order.id == helper.order.id and index or at
    end

    chosen, trouble = list[1] and list[at % #list + 1].id, nil
    click = click + 1
    Refresh()
  end)
  helper.other:Paint("Other")
  UI.Tip(helper.other, "Another order", "You have more than one order with them. Look at the next one.")
  helper.give = UI.Label(helper, "GameFontHighlight", 12, -120, 208)
  helper.give:SetHeight(50)
  helper.give:SetJustifyV("TOP")
  helper.get = UI.Label(helper, "GameFontHighlight", 12, -176, 208)
  helper.get:SetHeight(50)
  helper.get:SetJustifyV("TOP")
  helper.put = UI.Push(helper, "", 11, -234, 210, function()
    if helper.order.role == "buy" then
      PutGold(helper.order)
    else
      click, trouble, refused = click + 1, nil, {}      -- what is on its way still is, so "sent" stays
      PutItems(helper.order, click, 30)
    end
  end)

  -- the light at the top
  helper.light = helper:CreateTexture(nil, "ARTWORK")
  helper.light:SetPoint("TOPLEFT", 1, -1)
  helper.light:SetPoint("TOPRIGHT", -1, -1)
  helper.light:SetHeight(38)
  helper.sign = helper:CreateTexture(nil, "OVERLAY")
  helper.sign:SetPoint("TOPLEFT", 9, -8)
  helper.sign:SetWidth(24)
  helper.sign:SetHeight(24)
  helper.title = UI.Label(helper, "GameFontNormalLarge", 40, -11, 186)
  helper.title:SetTextColor(1, 1, 1)
  helper.word = UI.Label(helper, "GameFontHighlightSmall", 12, -46, 208)
  helper.word:SetHeight(48)
  helper.word:SetJustifyV("TOP")
  UI.Golden(helper.put)
end

-- Trading only works with somebody who's close, so an invite comes first. Returns what the button for that says, and what it does.
function TP.Meet(name)
  for kind, count in pairs({ party = GetNumPartyMembers(), raid = GetNumRaidMembers() }) do
    for index = 1, count do
      local unit = kind .. index

      if UnitName(unit) == name then
        return "Trade", function() InitiateTrade(unit) end
      end
    end
  end

  return "Invite", function() InviteUnit(name) end
end

TP.On("PARTY_MEMBERS_CHANGED", function()
  if TP.Shows("market") or TP.Shows("deals") then
    TP.Changed()
  end
end)

TP.On("TRADE_SHOW", function()
  partner, last, accepted, loose, whole, sent, trouble, chosen = UnitName("NPC"), nil, nil, nil, nil, nil, nil, nil
  click = click + 1

  if helper then
    helper.changed = nil
  end

  if partner and TP.OrdersWith(partner)[1] and TradeFrame then
    if not helper then
      Build()
    end

    -- the panel would lie on top of it
    if TP.Visible() and not TP.Docked() then
      again = true
      TP.Close()
    end

    Refresh()
  end
end)

for _, event in ipairs({ "TRADE_UPDATE", "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED",
  "PLAYER_TRADE_MONEY" }) do
  TP.On(event, function()
    if partner and helper and TP.OrdersWith(partner)[1] then
      Refresh()
    end
  end)
end

-- As soon as somebody changes something, nobody has accepted any more. So what's in there now is what gets traded.
TP.On("TRADE_ACCEPT_UPDATE", function(yours)
  if yours == 1 then
    Look()
    accepted, loose = last, nil
  elseif accepted and not loose then
    loose = GetTime()
  end
end)

-- It went through. The window may be empty by now, so what counts is what was in it when you've accepted.
local function Done(text)
  if text ~= ERR_TRADE_COMPLETE or not partner or not last then
    return
  end

  local seen = accepted and (not loose or GetTime() - loose < 1) and accepted or last

  last, accepted, loose = seen, nil, nil

  local list = Ours()

  last = nil

  for _, order in ipairs(list) do
    local rest, gold = TP.OrderRest(order)
    local part, sum = Part(order, seen)
    local buying = order.role == "buy"
    local items, key = buying and seen.theirs or seen.yours, buying and "gold" or "theirGold"
    local moved, paid = {}, min(gold, seen[key])

    for page, count in pairs(rest) do
      local got = min(count, items[page] or 0)

      if got > 0 then
        moved[page], items[page] = got, items[page] - got
      end
    end

    seen[key] = seen[key] - paid
    TP.Traded(order, paid, moved, paid >= sum and not select(2, Missing(part, moved)))
  end
end

TP.On("UI_INFO_MESSAGE", Done)
TP.On("CHAT_MSG_SYSTEM", Done)

TP.On("TRADE_CLOSED", function()
  -- nothing else goes in, or it would stay at the cursor
  click = click + 1

  -- "Trade complete" can come right after this
  TP.After(1, function()
    if not (TradeFrame and TradeFrame:IsShown()) then
      partner, last = nil, nil
    end
  end)

  if helper then
    helper:Hide()
  end

  if again then
    again = false
    TP.GoOrders()
  end
end)
