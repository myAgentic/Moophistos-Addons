-- The page "MooMoney", and its bar on the screen. The page says for each kind of thing what happens to it, and which of the books from Ebonhold's shop somebody has. The bar is small, stays where you put it, and asks. What all
-- of that does is in MooMoney.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI, Money = TP.UI, TP.MooMoney
local format, max = string.format, math.max

local HIGH, ROWS = 22, 7
local WIDE, SMALL, LARGE = 300, 58, 148 -- the bar without a question, and with one
local ART = "Interface\\AddOns\\MoophistosTradesmanPanel\\"
local OFF = UI.GREY
local EARLY = 5                         -- what an hour brings is a wild guess before that, in minutes

-- the ways that a thing can go: { rule, words, what the tooltip says }
local WAYS = {
  { false, "Ask", "It asks you, as soon as it brings enough at the auction house." },
  { "house", "Auction", "It goes up for sale by itself, just below the cheapest one." },
  { "store", "Bank", "It goes to where you keep things, see below." },
  { "sell", "Vendor", "A vendor gets it. That's also a line on your auto-sell list." },
  { "leave", "Leave", "It stays in your bags, and nobody asks." },
}

-- why something stays, unless you say otherwise
local WHY = { never = "for a quest", shop = "from the shop", set = "in an equipment set", kept = "you keep it", protected = "on the Never list", wish = "on your wishlist", build = "your build wants it", learner = "a tome to learn",
  own = "Ebonhold's own", better = "better than yours", affix = "a new affix", dust = "to disenchant" }

local view, bar = {}, nil
local always = false                    -- the tick next to a question
local asked                             -- the key of the thing that the question is about right now

local function Told(ok, why)
  if not ok and why then
    TP.Tell(why, true)
  end
end

local function Owned(what)
  return TP.Owns(what)
end

-- the lines of the list: what's in the bags, and after that everything else that has a rule
local function Rows()
  local list, seen = {}, {}

  for _, row in ipairs(Money.Rows()) do
    if row.quality > 0 and not row.never and not seen[row.base] and (row.loose > 0 or row.rule) then
      seen[row.base] = true
      list[#list + 1] = { base = row.base, key = row.key, link = row.link, name = row.name, quality = row.quality, texture = row.texture, count = row.count, farmed = row.farmed, net = row.price and row.net or nil,
        vendor = row.vendor, rule = row.rule, why = not row.rule and row.why or nil, other = TP.Auto(row.base) }
    end
  end

  for _, base in ipairs(Money.Ruled()) do
    if not seen[base] then
      local name, link, quality, _, _, _, _, _, _, texture = GetItemInfo(base)
      local price = TP.Fair(tostring(base))

      if not name then
        TP.AskFor(base)
      end

      list[#list + 1] = { base = base, key = tostring(base), link = link, name = name or format("Item %d", base), quality = quality or 1, texture = texture or TP.Icon(base), count = 0, farmed = 0, net = price and TP.Net(price) or nil,
        vendor = link and TP.Vendor(link) or 0, rule = Money.Rule(base) }
    end
  end

  table.sort(list, function(a, b)
    local one, two = (a.net or 0) * a.count, (b.net or 0) * b.count

    if (a.farmed > 0) ~= (b.farmed > 0) then
      return a.farmed > 0
    elseif one ~= two then
      return one > two
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.base < b.base
  end)

  return list
end

-- what has come in since it's on. all: also how it came, for a tooltip
local function Account(all)
  local now = Money.State()

  return now and format("%s\nFrom loot and vendors: %s\nUp for sale: %s for %s, after the fee, when all of it sells\nFrom your mailbox: %s, that's not in the sum\nPut away: %s%s", TP.Plural(now.minutes, "minute"), TP.Coins(now.pocket),
    TP.Plural(now.auctions, "auction"), TP.Coins(now.up), TP.Coins(now.mail), TP.Plural(now.stored, "thing"), all and now.lines[1] and "\n\n" .. table.concat(now.lines, "\n") or "")
end

local function Head()
  local now = Money.State()

  view.head:SetText(not now and "What you pick up goes where it brings the most" or now.all > 0 and (now.minutes < EARLY and format("%s so far", TP.Coins(now.all)) or format("%s an hour", TP.Coins(now.hour))) or "Nothing has come in yet")
  view.sub:SetText(not now and "A small bar asks once for each kind of thing, also during a fight." or now.all > 0 and format("%s in %s: %s from loot and vendors, %s up for sale", TP.Coins(now.all), TP.Plural(max(1, now.minutes), "minute"),
    TP.Coins(now.pocket), TP.Coins(now.up)) or "Go and farm. The bar on your screen asks what to do with each new kind of thing.")
end

-- the lines of the drop-down, with what each of them does
local function Options()
  local list = {}

  for index, way in ipairs(WAYS) do
    list[index] = { way[1], way[2], tip = way[3] }
  end

  return list
end

-- what's chosen for a thing: a rule, false for Ask, or nil when something else says what happens to it
local function Way(item)
  if item.other == "dust" or item.other == "trash" or not item.rule and item.why then
    return nil
  end

  return item.rule or false
end

local function Build(page)
  -- what farming brings, or what this page is good for as long as it's off
  view.head = UI.Label(page, "GameFontNormalLarge", 2, 2, 540)
  view.head:SetHeight(18)
  view.sub = MooSkin.Ink(UI.Label(page, "GameFontHighlightSmall", 2, -18, 540), "soft")
  view.sub:SetHeight(13)
  view.sum = CreateFrame("Frame", nil, page)
  view.sum:SetPoint("TOPLEFT", 0, 2)
  view.sum:SetWidth(540)
  view.sum:SetHeight(33)
  view.sum:EnableMouse(true)
  UI.Tip(view.sum, function() return Money.On() and "Since you've begun" or nil end, function() return Account(true) end)
  view.go = UI.Push(page, "", 556, -3, 120, function() Money.Switch(not Money.On()) end)
  UI.Tip(view.go, function() return Money.On() and "Stop" or "Begin" end, function()
    return Money.On() and "The bar goes away, and nothing happens by itself any more." or "A small bar comes up. Then go and farm: for each new thing that's worth it the bar asks once what to do with it."
  end)

  local box = UI.Box(page, 0, -36, TP.WIDE, 22 + ROWS * HIGH + 2)

  view.box = box

  for _, one in ipairs({ { "Item", 26, 230 }, { "Auction house", 262, 96, "RIGHT" }, { "A vendor pays", 372, 90, "RIGHT" } }) do
    UI.Head(box, one[2], -6, one[3], one[4]):SetText(one[1])
  end

  UI.Head(box, 494, -6, 160):SetText("What happens to it")

  view.list = UI.List(box, 1, -22, TP.WIDE - 2, ROWS, HIGH, { { 25, 230 }, { 261, 96, "RIGHT" }, { 371, 90, "RIGHT" } }, function(row, item)
    if not row.way then
      row.way = UI.Drop(row, 484, -1, 184, Options, function() return Way(row.item) end, function(way)
        Money.SetRule(row.item.base, way or nil)
        TP.Changed()
      end)
      row.way:SetHeight(20)
    end

    row.icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.text[1]:SetText(TP.Colored(item.name, item.quality) .. (item.count > 0 and format(item.farmed > 0 and "  x%d" or "  " .. OFF .. "x%d|r", item.count) or ""))
    row.text[2]:SetText(item.net and (item.net > item.vendor and "" or OFF) .. TP.Coins(item.net) .. (item.net > item.vendor and "" or "|r") or OFF .. "no price yet|r")
    row.text[3]:SetText(item.vendor > 0 and (item.net and item.net <= item.vendor and "" or OFF) .. TP.Coins(item.vendor) .. (item.net and item.net <= item.vendor and "" or "|r") or OFF .. "nothing|r")

    row.way:Refresh()

    -- what happens to it without a rule
    if Way(item) == nil then
      row.way:SetText(item.other == "dust" and "Disenchant" or item.other == "trash" and "Moo Delete" or "Stays, " .. (WHY[item.why] or "you may need it"))
    end
  end, function() end)
  view.none = MooSkin.Ink(UI.Label(box, "GameFontHighlightSmall", 100, -92, TP.WIDE - 200, "CENTER"), "soft")
  view.none:SetText("Nothing in your bags that somebody would buy.")

  -- how it goes about it
  view.from = UI.Cell(page, 48, -230, 44, 5, function(gold)
    TP.opt.moneyfrom = gold
    TP.Turn()
  end, function() end)
  UI.Label(page, "GameFontHighlightSmall", 2, -232, 46):SetText("Ask from")
  UI.Label(page, "GameFontHighlightSmall", 98, -232, 230):SetText("gold. What brings less stays.")
  view.fight = UI.Tick(page, -4, -248, 300, "Also during a fight", function(on) TP.opt.moneyfight = on end)
  UI.Tip(view.fight, "Also during a fight", "The bar asks and sells while you fight, too. Without the tick it waits until each fight is over.")
  view.mine = UI.Tick(page, -4, -268, 300, "What was in my bags before stays", function(on)
    TP.opt.moneymine = on
    TP.Turn()
  end)
  UI.Tip(view.mine, "What was in my bags before stays", "Only what you've picked up since you've begun goes away. Without the tick everything goes that's set to Auction, Bank or Vendor, also what you've had all along.")
  view.mail = UI.Tick(page, -4, -288, 130, "Fetch new mail", function(on) TP.opt.moneymail = on end)
  UI.Tip(view.mail, "Fetch new mail", "When something has sold, its gold comes in by itself, at most every two minutes. That takes the book for the mailbox.")
  view.gold = UI.Tick(page, 130, -288, 150, "Only the gold", function(on) TP.opt.moneygold = on end)
  UI.Tip(view.gold, "Only the gold", "Things in your mail stay there, so your bags don't fill up while you farm.")
  view.where = UI.Label(page, "GameFontHighlightSmall", 2, -317, 84)
  view.where:SetText("Things to keep")
  view.stores = UI.Choice(page, 84, -312, { { "warband", "Piggy Bank", 108 }, { "bank", "Your bank", 58 }, { "guild", "Guild bank", 70 } }, function() return TP.opt.moneyto end, function(value)
    TP.opt.moneyto = value
    TP.Changed()
  end)
  UI.Label(page, "GameFontHighlightSmall", 2, -340, 130):SetText("They go there when fewer than")
  view.room = UI.Cell(page, 132, -338, 30, 2, function(count) TP.opt.moneyroom = count end, function() end)
  UI.Label(page, "GameFontHighlightSmall", 168, -340, 150):SetText("places in your bags are free")

  -- the books
  local books = UI.Box(page, 344, -228, TP.WIDE - 344, 138)

  view.shelf = books
  UI.Head(books, 10, -7, 310):SetText("It works with these books from Ebonhold's shop")
  view.books = {}

  for index, one in ipairs(Money.BOOKS) do
    local line = CreateFrame("Frame", nil, books)

    line:SetPoint("TOPLEFT", 8, 0 - index * 22)
    line:SetWidth(TP.WIDE - 356)
    line:SetHeight(22)
    line:EnableMouse(true)
    line.icon = UI.Icon(line, 2, -2, 18)
    UI.Picture(line.icon, one[3])
    line.name = UI.Label(line, "GameFontHighlightSmall", 26, -6, 84)
    line.name:SetText(one[2])
    line.tick = UI.Art(line, "Tick", 104, -6, 11, 11, "ARTWORK", "good")
    line.state = UI.Label(line, "GameFontHighlightSmall", 120, -6, 198)
    UI.Tip(line, function() return "Book: " .. one[2] end, function() return Owned(one[1]) and one[4] or one[5] .. " It's sold for donation points in Ebonhold's shop." end)
    view.books[index] = line
  end
end

local function Refresh()
  if view.turn ~= TP.turn or view.on ~= Money.On() or view.again then
    view.turn, view.on, view.again = TP.turn, Money.On(), nil
    view.items = Rows()

    for _, item in ipairs(view.items) do
      view.again = view.again or not item.link or nil
      item.note = item.other == "dust" and "It's on your auto-sell list to be disenchanted. Another choice here changes that." or item.other == "trash" and "It's on the list of Moo Delete. Another choice here changes that."
        or item.why and format("It doesn't ask about this one: %s. Auction, Bank or Vendor counts more than that.", WHY[item.why] or "you may still need it") or nil
    end

    view.list:Set(view.items)
  else
    view.list:Redraw()
  end

  UI.Show(view.none, #view.items == 0)
  Head()
  UI.Look(view.go, Money.On() and "quiet" or "main")
  view.go:SetText(Money.On() and "Stop" or "Begin")
  view.from:Write(TP.opt.moneyfrom)
  view.room:Write(TP.opt.moneyroom)
  view.fight:SetChecked(TP.opt.moneyfight)
  view.mine:SetChecked(TP.opt.moneymine)
  view.mail:SetChecked(TP.opt.moneymail)
  view.gold:SetChecked(TP.opt.moneygold)
  UI.Show(view.gold, TP.opt.moneymail)
  view.stores:Refresh()

  for index, one in ipairs(Money.BOOKS) do
    local line, has = view.books[index], Owned(one[1])

    line.icon:SetDesaturated(has == false)
    line.icon:SetAlpha(has == false and 0.6 or 1)
    UI.Show(line.tick, has)
    line.state:SetText(has and "yours" or has == nil and OFF .. "the server hasn't said yet|r" or "not yours" .. (one[1] == "guildBank" and OFF .. ", only for the guild bank|r" or OFF .. ", so it waits until you're there|r"))
  end
end

TP.Page({
  name = "money", title = "MooMoney",
  about = "For farming, also during a fight: what you pick up goes up for sale, into a bank or to a vendor, wherever it brings the most. A small bar asks once for each kind of thing.",
  icon = "INV_Misc_Coin_16", place = 9.3,
  build = Build,
  refresh = Refresh,
  show = function() view.turn = nil end,
  hide = function()
    view.from:ClearFocus()
    view.room:ClearFocus()
  end,
  parts = function()
    return { list = view.box, go = view.go, ways = { view.box, 484, -2, 186, 20 + ROWS * HIGH }, books = view.shelf, ticks = { view.fight, view.mine }, from = view.from, mail = view.mail, stores = view.stores.buttons, bar = bar and bar:IsShown() and bar or nil }
  end,
})

-- The bar

-- one of the small pictures: what waits for this place, and a click goes there
local function Place(index, what, picture, title, words)
  local spot = CreateFrame("Button", nil, bar)

  spot:SetPoint("TOPLEFT", 8 + (index - 1) * 28, -26)
  spot:SetWidth(24)
  spot:SetHeight(24)
  spot.icon = UI.Icon(spot, 0, 0, 24)
  UI.Picture(spot.icon, picture)
  spot.count = UI.Label(spot, "NumberFontNormalSmall", 0, -12, 23, "RIGHT")
  MooSkin.Fill(spot:CreateTexture(nil, "HIGHLIGHT"), "gold", 0.25):SetAllPoints()
  spot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  spot:SetScript("OnClick", function(_, which)
    if which == "RightButton" then
      TP.Go("money")
    else
      Told(Money.Go(what))
    end

    Money.Draw()
  end)
  UI.Tip(spot, title, function() return words(Money.State() or {}) .. "\n\nRight-click: the page MooMoney." end)

  return spot
end

-- the names of a few things
local function Names(list)
  local names = {}

  for index = 1, math.min(#list, 6) do
    names[index] = format("%s x%d", TP.Colored(list[index].name, list[index].quality), list[index].goes)
  end

  return table.concat(names, "\n") .. (#list > 6 and format("\nand %d more", #list - 6) or "")
end

local function BuildBar()
  bar = MooSkin.Night(CreateFrame("Frame", "TradesmanPanelMoney", UIParent))
  bar:Hide()
  bar:SetWidth(WIDE)
  bar:SetHeight(SMALL)
  bar:SetFrameStrata("MEDIUM")
  bar:SetToplevel(true)
  UI.Drag(bar, "money")
  UI.Ground(bar)

  local icon = UI.Icon(bar, 8, -5, 16)

  UI.Picture(icon, "INV_Misc_Coin_16")
  bar.title = CreateFrame("Button", nil, bar)
  bar.title:SetPoint("TOPLEFT", 28, -4)
  bar.title:SetWidth(76)
  bar.title:SetHeight(18)
  UI.Label(bar.title, "GameFontNormalSmall", 0, -4, 76):SetText("MooMoney")
  bar.title:SetScript("OnClick", function() TP.Go("money") end)
  UI.Tip(bar.title, "MooMoney", "Click: the page with all the rules. Drag the bar to where you want it.")
  bar.hour = CreateFrame("Frame", nil, bar)
  bar.hour:SetPoint("TOPLEFT", 104, -4)
  bar.hour:SetWidth(168)
  bar.hour:SetHeight(18)
  bar.hour:EnableMouse(true)
  bar.hour.text = UI.Label(bar.hour, "GameFontHighlight", 0, -3, 168, "RIGHT")
  UI.Tip(bar.hour, "Since you've begun", function() return Account() end)
  bar.close = CreateFrame("Button", nil, bar, "UIPanelCloseButton")
  bar.close:SetWidth(24)
  bar.close:SetHeight(24)
  bar.close:SetPoint("TOPRIGHT", 0, 0)
  bar.close:SetScript("OnClick", function()
    Money.Switch(false)
    TP.Say("MooMoney has stopped. /mtp money brings it back.")
  end)
  UI.Tip(bar.close, "Stop", "The bar goes away, and nothing happens by itself any more. /mtp money brings it back.")
  bar.places = {
    Place(1, "auction", "INV_Misc_Coin_02", "Auction house", function(now)
      return now.house and now.house[1] and "Click: this goes up for sale now.\n" .. Names(now.house) or (now.unknown or 0) > 0 and format("Click: looks up the price of %s.", TP.Plural(now.unknown, "new thing")) or "Nothing waits for it right now."
    end),
    Place(2, "bank", "INV_Misc_Bag_10_Blue", "Bank", function(now)
      return now.store and now.store[1] and "Click: this goes to where you keep things.\n" .. Names(now.store) or "Nothing waits for it right now."
    end),
    Place(3, "mail", "INV_Letter_15", "Mailbox", function(now) return (now.news and "There's new mail. " or "") .. "Click: fetches " .. (TP.opt.moneygold and "the gold of your sales." or "all of your mail.") end),
    Place(4, "vendor", "INV_Misc_Bag_07_Green", "Vendor", function(now)
      return now.sell and now.sell[1] and "Click: a vendor gets this now.\n" .. Names(now.sell) or "Nothing waits for one right now."
    end),
  }
  bar.line = UI.Label(bar, "GameFontHighlightSmall", 124, -27, 168)
  bar.line:SetHeight(24)
  bar.line:SetJustifyV("MIDDLE")
  bar.over = CreateFrame("Frame", nil, bar)
  bar.over:SetPoint("TOPLEFT", 122, -26)
  bar.over:SetWidth(170)
  bar.over:SetHeight(24)
  bar.over:EnableMouse(true)
  UI.Tip(bar.over, function() return ((Money.State() or {}).lines or {})[1] and "What has happened" or nil end, function() return table.concat((Money.State() or {}).lines or {}, "\n") end)
  bar.click = UI.Golden(UI.Push(bar, "Put the next one up", 124, -28, 168, function()
    local now = Money.State()

    if now and now.wait then
      now.wait()
    end
  end))
  UI.Tip(bar.click, "Put the next one up", "The game wants a click of yours for each auction.")

  -- the question
  local ask = CreateFrame("Frame", nil, bar)

  bar.ask = ask
  ask:SetPoint("TOPLEFT", 0, -SMALL)
  ask:SetWidth(WIDE)
  ask:SetHeight(LARGE - SMALL)

  UI.Line(ask, 8, 0, WIDE - 16)
  ask.item = UI.Square(ask, 8, -7, 28)
  ask.name = UI.Label(ask, "GameFontHighlight", 42, -7, 200)
  ask.name:SetHeight(14)
  ask.more = UI.Label(ask, "GameFontDisableSmall", 236, -8, 56, "RIGHT")
  ask.words = UI.Label(ask, "GameFontHighlightSmall", 42, -23, 250)
  ask.buttons = {}

  for index, one in ipairs({ { "house", "Auction", 78, "It goes up for sale, just below the cheapest one." }, { "store", "Bank", 62, "It goes to where you keep things." }, { "sell", "Vendor", 66, "A vendor gets it." },
    { "leave", "Not now", 66, "It stays. It asks again when you have twice as many of them." } }) do
    local x = 8 + (index > 1 and 82 or 0) + (index > 2 and 66 or 0) + (index > 3 and 70 or 0)
    local button = UI.Push(ask, one[2], x, -41, one[3], function()
      local row = Money.Questions()[1]

      -- the question can have changed a moment ago, and this click was for the one before
      if row and row.key == asked then
        Money.Answer(row, one[1], always)
        always = false
      end

      Money.Draw()
    end)

    ask.buttons[index] = index > 1 and UI.Quiet(button) or UI.Golden(button)
    UI.Tip(button, one[2], function() return one[4] .. (always and " From now on that happens by itself." or "") end)
  end

  ask.always = UI.Tick(ask, 4, -65, 200, "Always do that with this one", function(on) always = on end)
  UI.Tip(ask.always, "Always", "It does the same with it from now on, without a question. The page MooMoney shows and changes all of these rules.")

  -- nearly all of it takes clicks or has a tooltip, so all of that has to pass on the drag (Moophisto, December 31, 2026: "unable to move this")
  for _, part in ipairs({ bar.title, bar.hour, bar.over, bar.click, bar.places[1], bar.places[2], bar.places[3], bar.places[4], ask.item, ask.always, unpack(ask.buttons) }) do
    UI.DragBy(part, bar)
  end
end

function Money.Draw()
  local now = Money.State()

  if view.head and view.head:IsVisible() then
    Head()
  end

  if not now then
    if bar then
      bar:Hide()
    end

    return
  elseif not bar then
    BuildBar()
    UI.Place(bar, "money", 0, -210)
  end

  local row = now.questions[1]
  local new = row and row.key or nil

  if new ~= asked then
    asked, always = new, false
  end

  -- what the first minutes bring says nothing about an hour
  bar.hour.text:SetText(now.all == 0 and "" or now.minutes < EARLY and format("after %d minutes", EARLY) or format("%s an hour", TP.Coins(now.hour)))
  MooSkin.Ink(bar.hour.text, now.minutes < EARLY and "faint" or "ink")

  for index, list in ipairs({ now.house, now.store, {}, now.sell }) do
    local spot = bar.places[index]
    local has = Owned(({ "auction", TP.opt.moneyto == "guild" and "guildBank" or "bank", "mail", "vendor" })[index])

    spot.count:SetText(#list > 0 and #list or index == 3 and now.news and "!" or "")
    spot.icon:SetDesaturated(has == false)
    spot.icon:SetAlpha(has == false and 0.55 or 1)
  end

  UI.Show(bar.click, now.wait ~= nil)
  UI.Show(bar.line, now.wait == nil)
  bar.line:SetText(now.trip == "auction" and "At the auction house..." or now.trip == "mail" and "At your mailbox..." or now.trip and "At the bank..." or now.lines[1] or row and "" or OFF .. "Nothing to ask. Go and farm!|r")
  UI.Show(bar.ask, row ~= nil)
  bar:SetHeight(row and LARGE or SMALL)

  if row then
    bar.ask.item.icon:SetTexture(row.texture)
    bar.ask.item.link = row.link
    bar.ask.name:SetText(format("%s x%d", TP.Colored(row.name, row.quality), row.goes))
    bar.ask.more:SetText(#now.questions > 1 and format("1 of %d", #now.questions) or "")
    bar.ask.words:SetText(format("Auction house %s, vendor %s", TP.Coins(row.net * row.goes), row.vendor > 0 and TP.Coins(row.vendor * row.goes) or "nothing"))
    bar.ask.always:SetChecked(always)
  end

  UI.Show(bar, true)
end

-- /mtp money: begins, or shows the page when it's on already
function Money.Command()
  if Money.On() then
    TP.Go("money")
  else
    Money.Switch(true)
  end
end
