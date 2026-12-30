-- The page Quest items: what the contracts from the call board still need, what it costs at the auction house, and the button Lasso Quest
-- Items, which buys all of it as soon as it's cheap enough.

local _, TP = ...

local UI = TP.UI
local format = string.format

local view = {}
local typed = {}                        -- name of an item -> the most copper for one, when somebody has typed it

-- the most to pay for one piece: what somebody has typed, what the lasso has, or what's recommended
local function Most(item)
  local ware = TP.WareLasso(item.name)

  return typed[item.name] or ware and ware.most or TP.WarePrice(item) or 0
end

local function Told(item)
  local on, at = TP.Lassos()
  local ware = TP.WareLasso(item.name)

  if ware and item.key and TP.Caught() == item.key then
    return UI.GREEN .. "Caught some! It's waiting for your click.|r"
  elseif ware and ware.short and TP.opt.wholeonly then
    return UI.ORANGE .. format("%d more are needed for a whole turn-in, and only %d are for sale up to %s each. It buys nothing until all of them are there.|r", ware.short.need, ware.short.there,
      TP.Coins(ware.most))
  elseif ware then
    local no = TP.LassoNo(item.name)

    return UI.GREEN .. format(no and "%d to go, below the %s that you've said no to. " or "%d to go, up to %s each. ", ware.want - ware.got,
      TP.Coins(no or ware.most)) .. (on
      and (at and format("Looking, last time %s ago.|r", UI.Time(GetTime() - at)) or "Looking...|r")
      or TP.AtAuction() and "Looks again in a moment.|r" or "Waits for the auction house.|r")
  elseif item.missing == 0 then
    return UI.GREEN .. "Everything is bought. It's in your mailbox.|r"
  end

  local copper, why = TP.WarePrice(item)

  return copper and format("%sRecommended: %s each, %s. That's %s for all %d.|r", UI.GREY, TP.Coins(copper), why, TP.Coins(copper
    * item.missing), item.missing) or UI.GREY .. (TP.NobodySells(item.name) and "Nobody sells it right now, so you say how much for one.|r"
    or "I don't know its price yet, so you say how much for one.|r")
end

-- one item: its own lasso, on or off
local function Throw(item)
  local copper = Most(item)

  if TP.WareLasso(item.name) then
    TP.SetWare(item.name, nil)
    return TP.Tell(format("The lasso for %s is off.", item.name))
  elseif copper < 1 then
    return TP.Tell("Type the most that you want to pay for one into Max price.", true)
  end

  UI.Ask("Lasso this item?", format("%s%d %s\n\nWhen something costs %s or less for one, it rings and holds it ready. One click buys it, and then "
    .. "the next one comes, until nothing is missing. All together that's at most %s.\n\nIt looks as long as this panel is open at the auction "
    .. "house.", item.key and TP.Picture(item.key, 18) or "", item.missing, item.name, TP.Exact(copper), TP.Money(copper * item.missing)), "Lasso it", function()
      TP.SetWare(item.name, copper, item.missing)
      typed[item.name] = nil
      TP.Tell(format("Lasso is out for %d %s.", item.missing, item.name))
    end)
end

-- all contracts at once, each thing for the price in its row
local function ThrowAll()
  local list, lines, sum, without = {}, {}, 0, 0

  for _, item in ipairs(view.items) do
    if item.contract and item.missing > 0 and not TP.WareLasso(item.name) then
      local copper = Most(item)

      if copper > 0 then
        list[#list + 1] = { item.name, copper, item.missing }
        sum = sum + copper * item.missing
        lines[#lines + 1] = #lines < 10 and format("%s%d %s, up to %s each", item.key and TP.Picture(item.key) or "", item.missing, item.name,
          TP.Exact(copper)) or nil
      else
        without = without + 1
      end
    end
  end

  if #list == 0 then
    return TP.Tell(without > 0 and "I don't know prices for these yet. Scan them at the auction house, or type your own." or "There is nothing to "
      .. "lasso.", true)
  end

  UI.Ask("Lasso Quest Items?", format("%s%s\n\nWhen something costs that much or less, it rings and holds it ready. You click once for each "
    .. "auction, and the next one comes up by itself. Together that's at most %s.%s\n\nIt looks as long as this panel is open at the auction "
    .. "house.", table.concat(lines, "\n"), #list > #lines
    and format("\nand %d more", #list - #lines) or "", TP.Money(sum), without > 0 and format(" %s no price yet and stay out.",
    TP.Plural(without, "thing has", "things have")) or ""), "Lasso them", function()
      for _, one in ipairs(list) do
        TP.SetWare(one[1], one[2], one[3])
        typed[one[1]] = nil
      end

      TP.Tell(format("Lasso is out for %s.", TP.Plural(#list, "quest item")))
    end)
end

local function StopAll()
  for _, item in ipairs(view.items) do
    if TP.WareLasso(item.name) then
      TP.SetWare(item.name, nil)
    end
  end

  TP.Tell("All lassos for quest items are off.")
end

-- The boxes in a row. While somebody writes, they belong to the item that was there at the start, whatever happens to the list.

local function Typed(row)
  typed[row.whose] = (tonumber(row.gold:GetText()) or 0) * 10000 + (tonumber(row.silver:GetText()) or 0) * 100
end

local function Done(row)
  local name, copper = row.whose, typed[row.whose]
  local ware = name and TP.WareLasso(name)

  if copper == 0 then
    typed[name] = nil                   -- empty: the recommended price comes back
  elseif copper and ware then
    -- a lasso that's out gets the new price right away
    typed[name] = nil

    if copper ~= ware.most then
      ware.most = copper
      TP.Turn()
      TP.Tell(format("The lasso for %s now goes up to %s each.", name, TP.Money(copper)))
    end
  end
end

local function AddBoxes(row)
  row.parts = {}

  for _, one in ipairs({ { "gold", 490, 46, 6, "g" }, { "silver", 550, 25, 2, "s" } }) do
    local box = UI.Cell(row, one[2], -2, one[3], one[4], function() Typed(row) end, function() Done(row) end)

    box:SetScript("OnEditFocusGained", function(self)
      self:HighlightText()
      view.chosen = row.item            -- who writes into a line means that line
      TP.Changed()
    end)
    box:SetScript("OnTabPressed", function() (one[1] == "gold" and row.silver or row.gold):SetFocus() end)
    local unit = UI.Label(row, "GameFontNormalSmall", one[2] + one[3] + 3, -4, 10)

    unit:SetText(one[5])
    UI.Tip(box, "Max price", "The most that you'd pay for one. A lasso never goes above it.")
    row[one[1]] = box
    row.parts[#row.parts + 1] = box
    row.parts[#row.parts + 1] = unit
  end

  row.lasso = UI.Flat(row, 594, -2, 50, function()
    view.chosen = row.item
    Throw(row.item)
  end)
  UI.Tip(row.lasso, function() return TP.WareLasso(row.item.name) and "Cancel this lasso" or "Lasso this item" end, function()
    return TP.LASSO .. "This one is for a quest item: it goes on until nothing is missing."
  end)
  row.parts[#row.parts + 1] = row.lasso
end

local function Fill(row, item)
  if not row.gold then
    AddBoxes(row)
  end

  if row.whose ~= item.name then
    row.gold:ClearFocus()
    row.silver:ClearFocus()
    row.whose = item.name
  end

  local ware, copper = TP.WareLasso(item.name), Most(item)
  local shade = (ware or typed[item.name]) and 1 or 0.55

  row.gold:Write(math.floor(copper / 10000))
  row.silver:Write(math.floor(copper / 100) % 100)
  row.gold:SetTextColor(shade, shade, shade)
  row.silver:SetTextColor(shade, shade, shade)
  row.lasso:Paint(ware and "On" or "Lasso", ware)

  -- all of it is there or on its way: nothing to buy, so no boxes
  for _, part in ipairs(row.parts) do
    UI.Show(part, ware or item.missing > 0)
  end
end

local function Build(page)
  view.head = UI.Label(page, "GameFontHighlightSmall", 4, -7, 520)
  view.scan = UI.Push(page, "", 546, -1, 130, function()
    if TP.AtAuction() then
      TP.CheckQuestItems(true)
    else
      TP.OpenAuction()
    end
  end)
  UI.Quiet(view.scan)
  UI.Tip(view.scan, "Scan", "Looks up what these things cost at the auction house right now.")

  local box = UI.Box(page, 0, -30, TP.WIDE, 184)

  view.box = box
  view.turns = UI.Tick(page, 0, -214, 300, "For all turn-ins of the day", function(on)
    TP.opt.allturns = on
    TP.Turn()
  end)
  UI.Tip(view.turns, "For all turn-ins of the day", "A profession contract can be turned in several times a day. With this the list has what you need for all turn-ins that are left, and also for the contracts that "
    .. "you haven't taken from the board yet. Without it, it's only one turn-in for each contract in your quest log.")
  view.whole = UI.Tick(page, 330, -214, 340, "The lasso only buys whole turn-ins", function(on)
    TP.opt.wholeonly = on
    TP.Turn()
  end)
  UI.Tip(view.whole, "Only whole turn-ins", "First it adds up how many are for sale within your price. When a contract wants 10 and there are only 8, it buys none of them and waits, so that you don't sit on 8 that are "
    .. "good for nothing.")

  for _, one in ipairs({ { "Item", 10, 170 }, { "Missing", 186, 62, "RIGHT" }, { "For", 262, 140 }, { "Lowest", 402, 82, "RIGHT" },
    { "Max price", 492, 86 }, { "Lasso", 595, 36 } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  UI.Hint(box, 548, -6, "Max price", "The most that you'd pay for one piece. The gray numbers are my suggestions: a bit more than it usually costs. "
    .. "Click one and type your own.")
  UI.Hint(box, 631, -6, "What does a lasso do?", TP.LASSO .. "For quest items it goes on until nothing is missing, and what lies in your mailbox "
    .. "counts. Then it's off.")
  view.list = UI.List(box, 1, -23, TP.WIDE - 2, 8, 20, { { 24, 160 }, { 185, 62, "RIGHT" }, { 261, 142 }, { 401, 82, "RIGHT" } },
    function(row, item)
      local quest = item.quests[1]

      row.icon:SetTexture(item.key and TP.Icon(item.key) or "Interface\\Icons\\INV_Misc_Bag_08")
      row.text[1]:SetText(item.name)
      row.text[2]:SetText(item.missing > 0 and format("%d of %d", item.missing, item.need) or UI.GREEN .. "in the mail|r")
      row.text[3]:SetText(format("%s%s%s|r %s", quest.when == "Quest" and UI.GREY or UI.GOLD, quest.when, #item.quests == 1 and quest.turns > 1 and format(" x%d", quest.turns) or "", #item.quests > 1
        and TP.Plural(#item.quests, "quest") or quest.title))
      row.text[4]:SetText(item.price and item.price.low and (item.price.count > 0 and TP.Exact(item.price.low) or UI.GREY .. "none for sale|r")
        or TP.NobodySells(item.name) and UI.GREY .. "none for sale|r" or UI.GREY .. "?|r")
      Fill(row, item)
    end, function(item)
      view.chosen = item
    end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 80, -80, TP.WIDE - 160, "CENTER")

  local foot = UI.Box(page, 0, -242, TP.WIDE, 94)

  view.foot = foot
  view.square = UI.Square(foot, 10, -10, 40)
  view.name = UI.Label(foot, "GameFontNormal", 62, -8, 440)
  view.name:SetHeight(14)
  view.what = UI.Label(foot, "GameFontHighlightSmall", 62, -25, 600)
  view.what:SetHeight(12)
  view.words = UI.Label(foot, "GameFontHighlightSmall", 62, -40, 600)
  view.words:SetHeight(12)
  view.throw = UI.Quiet(UI.Push(foot, "", 60, -64, 150, function() Throw(view.chosen) end))
  UI.Tip(view.throw, "Lasso this item", function() return TP.LASSO .. "This one is for a quest item: it goes on until nothing is missing." end)
  view.all = UI.Quiet(UI.Push(foot, "Show all auctions", 520, -64, 146, function() TP.BuyThis(view.chosen.name) end))

  view.lasso = UI.Push(page, "Lasso Quest Items", 0, -346, 200, ThrowAll)
  UI.Tip(view.lasso, "Lasso Quest Items", "Snipes everything that your daily and weekly contracts still need. As soon as something costs its Max "
    .. "price or less, it's held ready for you: one click buys it, and the next one comes up, until nothing is missing.\n\nYou see all prices and "
    .. "the sum before it starts. It looks as long as this panel is open at the auction house.")
  view.stop = UI.Quiet(UI.Push(page, "Cancel these lassos", 206, -346, 160, StopAll))
  view.bank = UI.Box(page, 372, -345, TP.WIDE - 372, 23)
  view.draw = UI.Tick(view.bank, 6, -1, 280, "Get missing gold out of Moo's Piggy Bank", function(on) TP.opt.draw = on end)
  UI.Tip(view.draw, "Gold from Moo's Piggy Bank", "When there isn't enough gold on this character, it's taken out of there by itself, as "
    .. "much as is missing, right before you buy something.\n\nAt the auction house this needs the Toolbelt's bank.")
end

local function Refresh()
  local items, folded = TP.QuestItems()
  local open, there = TP.OpenContracts(), TP.AtAuction()
  local checking = TP.CheckQuestItems()
  local chosen, wanted, out = nil, 0, 0

  view.items = items

  for _, item in ipairs(items) do
    if view.chosen and item.name == view.chosen.name then
      chosen = item
    end

    if TP.WareLasso(item.name) then
      out = out + 1
    elseif item.contract and item.missing > 0 then
      wanted = wanted + 1
    end
  end

  view.chosen = chosen or items[1]
  view.list.selected = view.chosen
  view.list:Set(items)
  view.head:SetText(folded and UI.ORANGE .. "Parts of your quest log are folded up, and I can't look in there.|r" or not TP.Board()
    and next(TP.realm.contracts) == nil and "Open the call board once, then I know which of your quests are its contracts."
    or open > 0 and TP.opt.allturns and format("What today's profession contracts still want. %s not taken yet.", TP.Plural(open, "of them is", "of them are"))
    or open > 0 and format("%s still on the call board. Take %s, then the items show up here.", TP.Plural(open, "profession contract is",
      "profession contracts are"), open == 1 and "it" or "them") or "What your call board contracts still need." .. (#items > 0 and not there
    and not TP.Owns("auction") and " You see the prices at any auctioneer." or ""))
  view.scan:SetText(checking and format("Scanning %d of %d", checking.at, checking.all) or not there and TP.Owns("auction") and "Auction house" or "Scan")
  UI.Enable(view.scan, not checking and (there or TP.Owns("auction")))
  view.none:SetText(#items > 0 and "" or "None of your contracts needs an item right now.\n\nTake the daily and weekly profession contracts from the "
    .. "call board. What they want then shows up here, and Lasso Quest Items gets it from the auction house.")
  UI.Enable(view.lasso, wanted > 0)
  UI.Enable(view.stop, out > 0)
  UI.Show(view.bank, TP.HasWarband())
  view.draw:SetChecked(TP.opt.draw)
  view.turns:SetChecked(TP.opt.allturns)
  view.whole:SetChecked(TP.opt.wholeonly)

  local item = view.chosen

  UI.Show(view.foot, item)

  if not item then
    return
  end

  local titles, copper = {}, 0

  for index, quest in ipairs(item.quests) do
    local more = (quest.turns or 1) > 1 and format("%s left", TP.Plural(quest.turns, "turn-in")) or nil

    titles[index] = quest.title .. (more and quest.open and format(" (%s, not taken yet)", more) or more and format(" (%s)", more) or quest.open and " (not taken yet)" or "")
    copper = copper + quest.copper
  end

  view.square.link = item.key and TP.Link(item.key)
  view.square.icon:SetTexture(item.key and TP.Icon(item.key) or "Interface\\Icons\\INV_Misc_Bag_08")
  view.name:SetText(format("%s  %s%d missing%s%s|r", item.name, UI.GREY, item.missing, item.coming > 0 and format(", %d in the mail",
    item.coming) or "", item.stored > 0 and format(", %d in your bank", item.stored) or ""))
  view.what:SetText(format("For %s.%s", table.concat(titles, ", "), copper > 0 and format(" That pays %s.", TP.Money(copper)) or ""))
  view.words:SetText(Told(item))

  local ware = TP.WareLasso(item.name)

  view.throw:SetText(ware and "Cancel this lasso" or "Lasso this one")
  UI.Enable(view.throw, ware or item.missing > 0)
  UI.Enable(view.all, there)
end

TP.Page({
  name = "quests", title = "Quest items",
  about = "What your contracts from the call board still want, and one lasso for all of it.",
  icon = "INV_Misc_Note_02", place = 6.5,
  build = Build,
  refresh = Refresh,
  show = TP.AskBoard,
  parts = function()
    local top, low

    for _, row in ipairs(view.list.rows) do
      if row.gold and row.gold:IsVisible() then
        top, low = top or row.gold, row.silver
      end
    end

    return { head = view.head, scan = view.scan, list = view.box, most = top and { top, low } or nil, lasso = view.lasso, stop = view.stop,
      foot = view.foot, bank = view.bank, turns = view.turns, whole = view.whole, lassos = TP.CountLassos() }
  end,
  news = function()
    local count = 0

    for _ in pairs(TP.me.wares) do
      count = count + 1
    end

    return count > 0 and UI.GREEN .. count .. "|r" or ""
  end,
})
