-- The page My auctions: what's up right now, everything that you've sold and bought before, and the sums for each item.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local min = math.min
local format, gsub = string.format, string.gsub

local mine = {}
local shown = "now"                     -- "now", "past" or "items"
local what, days, text = "all", 30, ""  -- of the past: which kind, how far back, and what's in the search
local order, down = "net", true         -- how the sums are sorted
local KIND = { all = nil, sold = "s", bought = "b", back = "back" }
local checked = {}                      -- key -> { when, unit of the cheapest one of somebody else }
local checking
local taking                            -- { gone, all, stop() } while several are cancelled

-- each of your auctions, together with the same ones: { key, link, name, texture, quality, count, buyout, unit, same, left, sold }
local function MyList()
  local list, seen = {}, {}

  for _, row in ipairs((TP.Own())) do
    local id = format("%s/%d/%d/%s", row.key, row.buyout, row.count, tostring(row.sold))
    local one = seen[id]

    if one then
      one.same, one.left = one.same + 1, min(one.left or 4, row.left or 4)
    else
      one = { key = row.key, link = row.link, name = row.name, texture = row.texture, quality = row.quality, count = row.count,
        buyout = row.buyout, unit = row.unit, same = 1, left = row.left, sold = row.sold }
      seen[id] = one
      list[#list + 1] = one
    end
  end

  for _, one in ipairs(list) do
    local other = checked[one.key]

    one.state = one.sold and "sold" or not other and "?" or not other.unit and "only" or other.unit < one.unit and "under" or "first"
    one.other = other and other.unit
  end

  local order = { sold = 1, under = 2, ["?"] = 3, first = 4, only = 5 }

  table.sort(list, function(a, b)
    if order[a.state] ~= order[b.state] then
      return order[a.state] < order[b.state]
    elseif a.name ~= b.name then
      return a.name < b.name
    elseif a.key ~= b.key then
      return a.key < b.key
    elseif a.unit ~= b.unit then
      return a.unit < b.unit
    end

    return a.count < b.count
  end)

  return list
end

-- looks up what others want for the same things, one after the other
local function CheckMine()
  local keys, seen = {}, {}

  for _, row in ipairs((TP.Own())) do
    if not row.sold and not seen[row.key] then
      seen[row.key] = true
      keys[#keys + 1] = row
    end
  end

  checking = { all = #keys, at = 0 }

  local function Next()
    checking.at = checking.at + 1

    local row = keys[checking.at]

    if not row or not TP.AtAuction() then
      checking = nil
      TP.Changed()
      return
    end

    TP.Market(row.key, function(rows, why)
      if not why then
        local other

        for _, one in ipairs(rows) do
          if not one.mine then
            other = one.unit
            break
          end
        end

        checked[row.key] = { unit = other }
      end

      TP.After(0.1, Next)
    end, true)
  end

  Next()
end

-- how one of them looks in a question: "Runecloth x20"
local function Stack(one)
  return format("%s%s%s", TP.Picture(one.key, 18), one.link, one.count > 1 and " x" .. one.count or "")
end

local function CancelOne()
  local one = mine.chosen

  UI.Ask({ "cancelone", "Cancel this auction?" }, format("%s comes back by mail. The deposit that you've paid for it is lost.", Stack(one)), "Cancel it", function()
    TP.TakeBack(one, function(ok, why)
      TP.Tell(ok and format("%s is on its way back to your mailbox.", one.link) or why, not ok)
    end)
  end, "Keep it")
end

local function CancelThese(fits, link)
  taking = { gone = 0, all = 0 }
  taking.stop = TP.TakeAllBack(fits, function(gone, all)
    if taking then
      taking.gone, taking.all = gone, all
    end

    TP.Changed()
  end, function(gone, _, why)
    taking = nil
    TP.Tell(gone > 0 and format("%s of %s cancelled, they're on their way back to your mailbox.%s", TP.Plural(gone, "auction"), link, why and " " .. why or "") or why or "They aren't there any more.",
      gone == 0 or why ~= nil)
    TP.Changed()
  end)
  TP.Changed()
end

-- the ones that are the same: this many at this price. While it works, a second click stops it.
local function CancelSame()
  local one = mine.chosen

  if taking then
    return taking.stop()
  end

  UI.Ask({ "cancelsame", format("Cancel all %d?", one.same) }, format("All %d auctions of %s%s come back by mail. The deposits that you've paid for them are lost.", one.same, Stack(one),
    one.buyout > 0 and format(" for %s", TP.Exact(one.buyout)) or ""), format("Cancel all %d", one.same), function()
      CancelThese(function(row) return row.key == one.key and row.count == one.count and row.buyout == one.buyout end, one.link)
    end, "Keep them")
end

-- the lines with the same thing in the list, whatever they cost, and how many auctions that is
local function Lines(one)
  local list, count = {}, 0

  for _, other in ipairs(one and mine.list.items or {}) do
    if other.key == one.key and not other.sold then
      list[#list + 1], count = other, count + other.same
    end
  end

  return list, count
end

local function CancelItem()
  local one = mine.chosen
  local lines, count = Lines(one)
  local words = {}

  for index, line in ipairs(lines) do
    if index <= 6 then
      words[index] = format("%d times x%d for %s", line.same, line.count, line.buyout > 0 and TP.Exact(line.buyout) or "bids only")
    end
  end

  UI.Ask({ "cancelitem", format("Cancel all %d of this item?", count) }, format("All your auctions of %s%s come back by mail, whatever they cost: %s%s. The deposits that you've paid for them are lost.",
    TP.Picture(one.key, 18), one.link, table.concat(words, ", "), #lines > 6 and format(" and %d more prices", #lines - 6) or ""), format("Cancel all %d", count), function()
      CancelThese(function(row) return row.key == one.key end, one.link)
    end, "Keep them")
end

local STATES = {
  sold = "|cffffd100Sold, gold comes by mail|r",
  first = "|cff60e070The cheapest|r",
  only = "|cff60e070The only one|r",
  ["?"] = "|cffb5ada2Not checked yet|r",
}

-- The past

local WORDS = { s = "|cff60e070Sold|r", b = "|cff4fa3ffBought|r", x = "|cffff9040Expired|r", c = "|cffff9040Taken back|r" }

local function Icon(row, one)
  row.icon:SetTexture(one.key and TP.Icon(one.key) or "Interface\\Icons\\INV_Misc_Bag_08")
end

local function Name(one)
  local quality = one.key and select(2, TP.Thing(one.key))

  return quality and TP.Colored(one.name, quality) or one.name
end

local function BuildPast(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  mine.past = frame
  mine.kinds = UI.Choice(frame, 276, 0, { { "all", "All", 34 }, { "sold", "Sold", 42 }, { "bought", "Bought", 52 }, { "back", "Came back", 74, "Auctions that nobody wanted, and those that you've taken back." } },
    function() return what end, function(value) what = value end)
  mine.spans = UI.Choice(frame, 502, 0, { { 7, "7 days", 50 }, { 30, "30 days", 56 }, { 0, "All time", 60 } }, function() return days end, function(value) days = value end)

  local box = UI.Box(frame, 0, -30, TP.WIDE, 298)
  local lines, items = CreateFrame("Frame", nil, box), CreateFrame("Frame", nil, box)

  lines:SetAllPoints()
  items:SetAllPoints()
  mine.lines, mine.items, mine.heads, mine.pastBox = lines, items, {}, box

  for _, one in ipairs({ { "Item", 26, 220 }, { "What", 262, 180 }, { "For one", 424, 80, "RIGHT" }, { "All of it", 510, 84, "RIGHT" }, { "When", 600, 52, "RIGHT" } }) do
    UI.Label(lines, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  mine.log = UI.List(lines, 1, -23, TP.WIDE - 2, 15, 18, { { 25, 226 }, { 261, 170 }, { 423, 80, "RIGHT" }, { 509, 84, "RIGHT" }, { 597, 55, "RIGHT" } }, function(row, one)
    Icon(row, one)
    row.text[1]:SetText(Name(one) .. (one.count > 1 and " x" .. one.count or ""))
    row.text[2]:SetText(WORDS[one.kind] .. (one.fresh and UI.GREY .. ", gold comes by mail|r" or one.other ~= "" and format(" %s %s", one.kind == "s" and "to" or "from", one.other) or ""))
    row.text[3]:SetText(one.copper > 0 and one.count > 0 and (one.fresh and UI.GREY .. "about|r " or "") .. TP.Money(one.copper / one.count) or "")
    row.text[4]:SetText(one.copper > 0 and (one.kind == "s" and UI.GREEN .. "+|r" or UI.RED .. "-|r") .. TP.Money(one.net) or "")
    row.text[5]:SetText(UI.GREY .. gsub(TP.Ago(one.when), " ago$", "") .. "|r")
  end, function(one) TP.BuyThis(one.name) end)

  for _, one in ipairs({ { "small", "Item", 26, 170 }, { "sold", "Sold", 200, 42, "RIGHT" }, { "average", "For one", 246, 76, "RIGHT" }, { "rate", "Sells", 326, 44, "RIGHT" }, { "bought", "Bought", 374, 50, "RIGHT" },
    { "cost", "For one", 428, 76, "RIGHT" }, { "net", "You got", 508, 72, "RIGHT" }, { "result", "Result", 582, 70, "RIGHT" } }) do
    mine.heads[one[1]] = UI.Sorter(items, one[3], -5, one[4], one[2], one[5], function()
      down = order == one[1] and not down or order ~= one[1] and one[1] ~= "small"
      order = one[1]
    end)
  end

  UI.Tip(mine.heads.rate, "Sells", "How many of a hundred of your auctions have sold. The others came back.")
  UI.Tip(mine.heads.result, "Result", "What you got for it, without what you've paid for it at the auction house. For things that you buy and sell again.")
  mine.sums = UI.List(items, 1, -23, TP.WIDE - 2, 15, 18, { { 25, 174 }, { 199, 42, "RIGHT" }, { 245, 76, "RIGHT" }, { 325, 44, "RIGHT" }, { 373, 50, "RIGHT" }, { 427, 76, "RIGHT" }, { 507, 72, "RIGHT" },
    { 581, 70, "RIGHT" } }, function(row, one)
      Icon(row, one)
      row.text[1]:SetText(Name(one))
      row.text[2]:SetText(one.sold > 0 and one.sold or UI.GREY .. "-|r")
      row.text[3]:SetText(one.average and TP.Money(one.average) or UI.GREY .. (one.sold > 0 and "?" or "-") .. "|r")
      row.text[4]:SetText(one.rate and one.rate .. "%" or UI.GREY .. "-|r")
      row.text[5]:SetText(one.bought > 0 and one.bought or UI.GREY .. "-|r")
      row.text[6]:SetText(one.cost and TP.Money(one.cost) or UI.GREY .. "-|r")
      row.text[7]:SetText(one.net > 0 and TP.Money(one.net) or UI.GREY .. "-|r")
      row.text[8]:SetText((one.result >= 0 and UI.GREEN or UI.RED) .. TP.Coins(one.result) .. "|r")
    end, function(one) TP.BuyThis(one.name) end)
  mine.nothing = UI.Label(box, "GameFontHighlight", 80, -100, TP.WIDE - 160, "CENTER")

  local foot = UI.Box(frame, 0, -336, TP.WIDE, 36)

  mine.input = UI.Input(foot, 12, -8, 170, 40, "Search an item or a player", function(words)
    text = words
    TP.Changed()
  end)
  mine.total = UI.Label(foot, "GameFontHighlightSmall", 198, -12, 470)
end

local function RefreshPast()
  local span = days > 0 and days or nil
  local list, all = TP.Totals(span, text)
  local lines = shown == "past" and TP.History(KIND[what], span, text) or {}

  UI.Show(mine.kinds.buttons[1], shown == "past")

  for _, button in ipairs(mine.kinds.buttons) do
    UI.Show(button, shown == "past")
  end

  mine.kinds:Refresh()
  mine.spans:Refresh()
  UI.Show(mine.lines, shown == "past")
  UI.Show(mine.items, shown == "items")

  if shown == "past" then
    mine.log:Set(lines)
  else
    table.sort(list, function(a, b)
      local one, two = a[order] or -1e15, b[order] or -1e15

      if one ~= two then
        if down then
          return one > two
        end

        return one < two
      end

      return a.small < b.small
    end)
    mine.sums:Set(list)

    for name, head in pairs(mine.heads) do
      head:Paint(order == name)
    end
  end

  mine.nothing:SetText((shown == "past" and lines[1] or shown == "items" and list[1]) and "" or text ~= "" and "Nothing with these words." or "Nothing yet. From now on I write down what you sell and buy, as "
    .. "soon as you take it out of your mailbox.")
  mine.total:SetText(format("%s: %s sold for %s, %s bought for %s, %s came back. %s", days > 0 and days .. " days" or "All time", TP.Number(all.sold), TP.Money(all.net), TP.Number(all.bought),
    TP.Money(all.paid), TP.Number(all.back), (all.result >= 0 and UI.GREEN .. "+" or UI.RED) .. TP.Coins(all.result) .. "|r"))
end

local function BuildMine(page)
  mine.tabs = UI.Choice(page, 0, 0, { { "now", "Up now", 80 }, { "past", "History", 80, "Everything that you've sold and bought, and what came back." }, { "items", "By item", 80,
    "How often each item has sold, for how much, and what's left of it." } }, function() return shown end, function(value) shown = value end)
  BuildPast(page)

  local now = CreateFrame("Frame", nil, page)

  now:SetAllPoints()
  mine.now, page = now, now
  mine.check = UI.Push(page, "Am I the cheapest?", TP.WIDE - 150, 0, 150, CheckMine)
  mine.sum = UI.Label(page, "GameFontHighlightSmall", 262, -6, 258)
  mine.sum:SetHeight(12)

  local box = UI.Box(page, 0, -30, TP.WIDE, 298)

  mine.box = box

  for _, one in ipairs({ { "Item", 10, 200 }, { "For one", 232, 86, "RIGHT" }, { "All of it", 324, 86, "RIGHT" }, { "State", 424, 130 },
    { "Still up", 566, 100 } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  mine.list = UI.List(box, 1, -23, TP.WIDE - 2, 15, 18, { { 24, 208 }, { 231, 86, "RIGHT" }, { 323, 86, "RIGHT" }, { 423, 140 },
    { 565, 92 } }, function(row, one)
      row.icon:SetTexture(one.texture)
      row.text[1]:SetText(format("%s%s%s", TP.ListName(one.key, one.name, one.quality), one.count > 1 and " x" .. one.count or "", one.same > 1
        and format("  %s%d times|r", UI.GREY, one.same) or ""))
      row.text[2]:SetText(one.buyout > 0 and TP.Exact(one.unit) or "-")
      row.text[3]:SetText(one.buyout > 0 and TP.Exact(one.buyout) or "only bids")
      row.text[4]:SetText(STATES[one.state] or format("%sOthers from %s|r", UI.ORANGE, TP.Coins(one.other)))
      row.text[5]:SetText(one.sold and "" or UI.GREY .. (TP.LEFT[one.left] or "") .. "|r")
    end, function(one)
      mine.chosen = one
    end)
  mine.word = UI.Label(box, "GameFontHighlightSmall", 100, -110, TP.WIDE - 200, "CENTER")

  local foot = UI.Box(page, 0, -336, TP.WIDE, 36)

  mine.back = UI.Quiet(UI.Push(foot, "Cancel it", 7, -7, 104, CancelOne))
  mine.all = UI.Quiet(UI.Push(foot, "", 115, -7, 112, CancelSame))
  mine.item = UI.Quiet(UI.Push(foot, "", 231, -7, 138, CancelItem))
  UI.Tip(mine.all, "Cancel all of these", "All of your auctions with the same thing, the same number of them and the same price, with one click. It asks first.")
  UI.Tip(mine.item, "Cancel all of this item", "All of your auctions of this thing, whatever they cost and however many are in each. It asks first.")
  mine.open = UI.Push(foot, "Open the auction house", 7, -7, 170, TP.OpenAuction)
  mine.hint = UI.Label(foot, "GameFontHighlightSmall", 148, -6, 350)
  mine.vend = UI.Quiet(UI.Push(foot, "", TP.WIDE - 160, -7, 152, TP.Returns.Click))
  UI.Tip(mine.vend, "Expired auctions to a vendor", "What nobody wanted comes out of your mailbox and goes to a vendor. You see everything before it's sold, and you can say that this happens by itself from now on.")
end

local function RefreshMine()
  mine.tabs:Refresh()
  UI.Show(mine.now, shown == "now")
  UI.Show(mine.past, shown ~= "now")

  if shown ~= "now" then
    return RefreshPast()
  end

  local there, list, all, worth = TP.AtAuction(), MyList(), 0, 0
  local chosen

  for _, one in ipairs(list) do
    all, worth = all + one.same, worth + one.buyout * one.same

    if mine.chosen and one.key == mine.chosen.key and one.buyout == mine.chosen.buyout and one.count == mine.chosen.count
      and one.sold == mine.chosen.sold then
      chosen = one
    end
  end

  mine.chosen = chosen
  mine.list.selected = chosen
  mine.list:Set(list)
  mine.word:SetText(#list > 0 and "" or there and "You have nothing for sale." or TP.Owns("auction") and "Open the auction house to see your auctions." or "Talk to any auctioneer to see your "
    .. "auctions.")
  mine.sum:SetText(#list > 0 and format("%s, %s after the fee", TP.Plural(all, "auction"), TP.Money(TP.Net(worth))) or "")
  mine.check:SetText(checking and format("Checking %d of %d", min(checking.at, checking.all), checking.all) or "Am I the cheapest?")
  UI.Enable(mine.check, there and #list > 0 and not checking)
  local can_ = chosen and not chosen.sold and not taking
  local lines, count = Lines(can_ and chosen or nil)
  local several, more = can_ and chosen.same > 1 or taking ~= nil, #lines > 1

  mine.back:SetText(can_ and chosen.same > 1 and "Cancel one" or "Cancel it")
  mine.all:SetText(taking and "Stop" or several and format("Cancel all %d", chosen.same) or "")
  mine.item:SetText(more and format("All %d of this item", count) or "")
  mine.item:ClearAllPoints()
  mine.item:SetPoint("TOPLEFT", several and 231 or 115, -7)
  UI.Show(mine.back, there)
  UI.Show(mine.all, there and several)
  UI.Show(mine.item, there and more)
  UI.Show(mine.open, not there and TP.Owns("auction"))
  UI.Enable(mine.back, can_)

  local words, can = TP.Returns.Words()

  mine.vend:SetText(words)
  UI.Enable(mine.vend, can)

  local left = there and (several and more and 375 or several and 235 or more and 259) or 148
  local wide = TP.WIDE - 168 - left

  mine.hint:ClearAllPoints()
  mine.hint:SetPoint("TOPLEFT", left, -6)
  mine.hint:SetWidth(wide)
  mine.hint:SetText(taking and (taking.gone > 0 and format("%d of %d are cancelled.", taking.gone, taking.all) or "They're being cancelled.") or chosen and chosen.state == "under" and (wide > 300
    and "Somebody is cheaper. Cancelling it costs you the deposit, so it's often better to wait: the cheaper ones may be gone soon." or wide > 200
    and "Somebody is cheaper. Cancelling costs the deposit, so waiting is often better." or "Somebody is cheaper.") or there and #list > 0 and not chosen and "Pick one to cancel it." or "")
end

-- which of the three shows, for whoever opens the page with a wish: "now", "past" or "items". kind: of the past only this, "sold", "bought" or "back"
function TP.ShowPast(which, kind)
  shown, what = which, kind or what

  if kind then
    text = ""

    if mine.input then
      mine.input:SetText("")
    end
  end

  TP.Changed()
end

TP.Lines.mine = function()
  local count, copper = TP.SoldToday()

  return count > 0 and format("%d sold today, %s", count, TP.Coins(copper)) or "What's up, and what has sold"
end

TP.Page({
  name = "mine", title = "My auctions",
  about = "What you have up right now, and everything that you've sold and bought.",
  icon = "INV_Scroll_03", place = 4,
  build = BuildMine,
  refresh = RefreshMine,
  show = TP.AskOwn,
  hide = function()
    if taking then
      taking.stop()
    end

    if mine.input then
      mine.input:ClearFocus()
    end
  end,
  parts = function() return { check = mine.check, list = mine.box, back = mine.back, past = mine.tabs.buttons[2], items = mine.tabs.buttons[3], now = mine.tabs.buttons[1], shown = shown } end,
})
