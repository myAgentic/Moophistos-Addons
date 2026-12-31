-- The page "MooMoney", and its bar on the screen. The page says for each kind of thing what happens to it, and which of the books from Ebonhold's shop somebody has. The bar is small, stays where you put it, and asks. What all
-- of that does is in MooMoney.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI, Money = TP.UI, TP.MooMoney
local format = string.format

local HIGH, ROWS = 18, 9
local WIDE, SMALL, LARGE = 300, 56, 138 -- the bar without a question, and with one
local ART = "Interface\\AddOns\\MoophistosTradesmanPanel\\"
local GOOD, STAY, OFF = "|cff60e070", "|cffffd200", "|cff9a948c"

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

local function Build(page)
  view.head = UI.Label(page, "GameFontHighlight", 2, -5, 540)
  view.head:SetText("What you pick up goes where it brings the most, also during a fight.")
  view.go = UI.Golden(UI.Push(page, "", 556, 0, 120, function() Money.Switch(not Money.On()) end))
  UI.Tip(view.go, function() return Money.On() and "Stop" or "Begin" end, function()
    return Money.On() and "The bar goes away, and nothing happens by itself any more." or "A small bar comes up. Then go and farm: for each new thing that's worth it the bar asks once what to do with it."
  end)

  local box = UI.Box(page, 0, -28, TP.WIDE, 22 + ROWS * HIGH + 2)

  view.box = box

  for _, one in ipairs({ { "Item", 26, 190 }, { "Auction house", 216, 96, "RIGHT" }, { "A vendor pays", 318, 84, "RIGHT" } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -6, one[3], one[4]):SetText(one[1])
  end

  view.heads = {}

  for index, way in ipairs(WAYS) do
    local head = CreateFrame("Frame", nil, box)

    head:SetPoint("TOPLEFT", 416 + (index - 1) * 50, -2)
    head:SetWidth(50)
    head:SetHeight(18)
    UI.Label(head, "GameFontNormalSmall", 0, -4, 50, "CENTER"):SetText(way[2])
    head:EnableMouse(true)
    UI.Tip(head, way[2], way[3])
    view.heads[index] = head
  end

  view.list = UI.List(box, 1, -22, TP.WIDE - 2, ROWS, HIGH, { { 25, 190 }, { 215, 96, "RIGHT" }, { 317, 84, "RIGHT" } }, function(row, item)
    if not row.ways then
      row.ways = {}

      for index, way in ipairs(WAYS) do
        local spot = CreateFrame("Button", nil, row)

        spot:SetPoint("TOPLEFT", 415 + (index - 1) * 50, 0)
        spot:SetWidth(50)
        spot:SetHeight(HIGH)
        UI.Mark(spot, 17, -1)
        spot:SetScript("OnClick", function()
          Money.SetRule(row.item.base, way[1] or nil)
          TP.Changed()
        end)
        row.ways[index] = spot
      end
    end

    row.icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.text[1]:SetText(TP.Colored(item.name, item.quality) .. (item.count > 0 and format("  %sx%d|r", item.farmed > 0 and GOOD or OFF, item.count) or ""))
    row.text[2]:SetText(item.net and (item.net > item.vendor and GOOD or OFF) .. TP.Coins(item.net) .. "|r" or OFF .. "no price yet|r")
    row.text[3]:SetText(item.vendor > 0 and (item.net and item.net <= item.vendor and GOOD or OFF) .. TP.Coins(item.vendor) .. "|r" or OFF .. "nothing|r")

    for index, way in ipairs(WAYS) do
      UI.Show(row.ways[index].tick, (item.rule or false) == way[1] and not (item.other == "dust" or item.other == "trash"))
    end
  end, function() end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 100, -84, TP.WIDE - 200, "CENTER")
  view.none:SetText("Nothing in your bags that somebody would buy.")

  -- how it goes about it
  view.from = UI.Cell(page, 58, -220, 44, 5, function(gold)
    TP.opt.moneyfrom = gold
    TP.Turn()
  end, function() end)
  UI.Label(page, "GameFontHighlightSmall", 2, -223, 54):SetText("Ask from")
  UI.Label(page, "GameFontHighlightSmall", 106, -223, 230):SetText("gold. What brings less stays.")
  view.fight = UI.Tick(page, 0, -238, 300, "Also during a fight", function(on) TP.opt.moneyfight = on end)
  UI.Tip(view.fight, "Also during a fight", "The bar asks and sells while you fight, too. Without the tick it waits until each fight is over.")
  view.mine = UI.Tick(page, 0, -258, 300, "What was in my bags before stays", function(on)
    TP.opt.moneymine = on
    TP.Turn()
  end)
  UI.Tip(view.mine, "What was in my bags before stays", "Only what you've picked up since you've begun goes away. Without the tick everything goes that has a mark at Auction, Bank or Vendor, also what you've had all along.")
  view.mail = UI.Tick(page, 0, -278, 150, "Fetch new mail", function(on) TP.opt.moneymail = on end)
  UI.Tip(view.mail, "Fetch new mail", "When something has sold, its gold comes in by itself, at most every two minutes. That takes the book for the mailbox.")
  view.gold = UI.Tick(page, 154, -278, 150, "only the gold", function(on) TP.opt.moneygold = on end)
  UI.Tip(view.gold, "Only the gold", "Things in your mail stay there, so your bags don't fill up while you farm.")
  view.where = UI.Label(page, "GameFontHighlightSmall", 2, -305, 90)
  view.where:SetText("Things to keep:")
  view.stores = UI.Choice(page, 88, -300, { { "warband", "Moo's Piggy Bank", 108 }, { "bank", "My bank", 58 }, { "guild", "Guild bank", 70 } }, function() return TP.opt.moneyto end, function(value)
    TP.opt.moneyto = value
    TP.Changed()
  end)
  UI.Label(page, "GameFontHighlightSmall", 2, -327, 160):SetText("They go there when fewer than")
  view.room = UI.Cell(page, 164, -324, 30, 2, function(count) TP.opt.moneyroom = count end, function() end)
  UI.Label(page, "GameFontHighlightSmall", 198, -327, 140):SetText("places in your bags are free")

  -- the books
  local books = UI.Box(page, 344, -218, TP.WIDE - 344, 146)

  view.shelf = books
  UI.Label(books, "GameFontNormalSmall", 8, -7, 310):SetText("The books from Ebonhold's shop that it works with")
  view.books = {}

  for index, one in ipairs(Money.BOOKS) do
    local line = CreateFrame("Frame", nil, books)

    line:SetPoint("TOPLEFT", 6, -2 - index * 23)
    line:SetWidth(TP.WIDE - 356)
    line:SetHeight(23)
    line:EnableMouse(true)
    line.icon = UI.Icon(line, 2, -2, 18)
    UI.Picture(line.icon, one[3])
    line.name = UI.Label(line, "GameFontHighlightSmall", 26, -6, 84)
    line.name:SetText(one[2])
    line.state = UI.Label(line, "GameFontHighlightSmall", 112, -6, 206)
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
      item.note = item.other == "dust" and "It's on your auto-sell list to be disenchanted. A mark here changes that." or item.other == "trash" and "It's on the list of Moo Delete. A mark here changes that."
        or item.why and format("It doesn't ask about this one: %s. A mark at Auction, Bank or Vendor counts more than that.", WHY[item.why] or "you may still need it") or nil
    end

    view.list:Set(view.items)
  else
    view.list:Redraw()
  end

  UI.Show(view.none, #view.items == 0)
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
    line.state:SetText(has and GOOD .. "yours|r" or has == nil and OFF .. "the server hasn't said yet|r" or STAY .. "not yours|r" .. (one[1] == "guildBank" and OFF .. ", only for the guild bank|r" or OFF .. ", so it waits until you're there|r"))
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
    return { list = view.box, go = view.go, ways = view.heads, books = view.shelf, ticks = { view.fight, view.mine }, from = view.from, mail = view.mail, stores = view.stores.buttons, bar = bar and bar:IsShown() and bar or nil }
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
  UI.Edge(spot, 0.6)
  spot.count = UI.Label(spot, "NumberFontNormalSmall", 0, -12, 23, "RIGHT")

  local lit = spot:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.82, 0.3, 0.25)
  lit:SetAllPoints()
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
  bar = CreateFrame("Frame", "TradesmanPanelMoney", UIParent)
  bar:Hide()
  bar:SetWidth(WIDE)
  bar:SetHeight(SMALL)
  bar:SetFrameStrata("MEDIUM")
  bar:SetToplevel(true)
  UI.Drag(bar, "money")
  UI.Edge(bar, 0.8)

  local back = bar:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.045, 0.04, 0.05, 0.94)
  back:SetAllPoints()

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
  bar.hour.text = UI.Label(bar.hour, "GameFontHighlightSmall", 0, -4, 168, "RIGHT")
  UI.Tip(bar.hour, "Since you've begun", function()
    local now = Money.State()

    return now and format("%s\nFrom loot and vendors: %s\nUp for sale: %s for %s, after the fee, when all of it sells\nFrom your mailbox: %s, that's not in the sum\nPut away: %s", TP.Plural(now.minutes, "minute"), TP.Coins(now.pocket),
      TP.Plural(now.auctions, "auction"), TP.Coins(now.up), TP.Coins(now.mail), TP.Plural(now.stored, "thing"))
  end)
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
  bar.click = UI.Golden(UI.Push(bar, "Put the next one up", 124, -27, 168, function()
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

  local line = ask:CreateTexture(nil, "ARTWORK")

  line:SetTexture(1, 0.82, 0.3, 0.25)
  line:SetPoint("TOPLEFT", 8, 0)
  line:SetWidth(WIDE - 16)
  line:SetHeight(1)
  ask.item = UI.Square(ask, 8, -7, 28)
  ask.name = UI.Label(ask, "GameFontHighlight", 42, -7, 200)
  ask.name:SetHeight(14)
  ask.more = UI.Label(ask, "GameFontDisableSmall", 236, -8, 56, "RIGHT")
  ask.words = UI.Label(ask, "GameFontHighlightSmall", 42, -23, 250)
  ask.buttons = {}

  for index, one in ipairs({ { "house", "Auction", 74, "It goes up for sale, just below the cheapest one." }, { "store", "Bank", 56, "It goes to where you keep things." }, { "sell", "Vendor", 62, "A vendor gets it." },
    { "leave", "Not now", 72, "It stays. It asks again when you have twice as many of them." } }) do
    local x = 8 + (index > 1 and 78 or 0) + (index > 2 and 60 or 0) + (index > 3 and 66 or 0)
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

  ask.always = UI.Tick(ask, 6, -61, 200, "Always do that with this one", function(on) always = on end)
  UI.Tip(ask.always, "Always", "It does the same with it from now on, without a question. The page MooMoney shows and changes all of these rules.")

  -- nearly all of it takes clicks or has a tooltip, so all of that has to pass on the drag (Moophisto, December 31, 2026: "unable to move this")
  for _, part in ipairs({ bar.title, bar.hour, bar.over, bar.click, bar.places[1], bar.places[2], bar.places[3], bar.places[4], ask.item, ask.always, unpack(ask.buttons) }) do
    UI.DragBy(part, bar)
  end
end

function Money.Draw()
  local now = Money.State()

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

  bar.hour.text:SetText(now.all > 0 and format("%s an hour", TP.Coins(now.hour)) or "")

  for index, list in ipairs({ now.house, now.store, {}, now.sell }) do
    local spot = bar.places[index]
    local has = Owned(({ "auction", TP.opt.moneyto == "guild" and "guildBank" or "bank", "mail", "vendor" })[index])

    spot.count:SetText(#list > 0 and #list or index == 3 and now.news and GOOD .. "!|r" or "")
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
    bar.ask.words:SetText(format("Auction house %s%s|r, vendor %s", GOOD, TP.Coins(row.net * row.goes), row.vendor > 0 and TP.Coins(row.vendor * row.goes) or "nothing"))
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
