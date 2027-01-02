-- The pages Clean up and Deals

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local min = math.min
local format = string.format

-- Clean up

local clean = { ticks = {} }

local WHAT = {
  post = "|cff60e070Post it|r",
  vendor = "|cffff9040Vendor it|r",
  delete = "|cffff6050Throw away|r",
}

local function Ticked(what)
  local list, worth = {}, 0

  for _, item in ipairs(clean.items or {}) do
    if item.what == what and item.on then
      list[#list + 1] = item
      worth = worth + item.value
    end
  end

  return list, worth
end

local function SellTicked()
  local list, names = Ticked("vendor"), {}

  local function Sell()
    local ok, why = TP.SellFromHere(list, function(count, copper)
      TP.Tell(format("Sold %s for %s.", TP.Plural(count, "thing"), TP.Money(copper)))
    end)

    if not ok then
      TP.Tell(why, true)
    end
  end

  -- blue and purple ones could be there by mistake
  for _, item in ipairs(list) do
    if item.quality > 2 then
      names[#names + 1] = TP.Picture(item.key) .. item.link
    end
  end

  if #names == 0 then
    return Sell()
  end

  UI.Ask("Sell these to the vendor, too?", format("%s%s\n\nThey are blue or purple. A vendor gives back the last 12 things that you've sold, "
    .. "for the same price.", table.concat(names, ", ", 1, min(#names, 12)), #names > 12 and format(" and %d more", #names - 12) or ""),
    format("Sell all %d", #list), Sell)
end

-- The box above all others ticks everything, or nothing. What would be gone for good has to be ticked one by one.
local function TickAll()
  local on = not clean.full

  for _, item in ipairs(clean.items or {}) do
    if item.what ~= "delete" then
      item.on = on
      clean.ticks[item.key .. item.what] = on
    end
  end
end

local function PostTicked()
  if TP.PostingAll() and TP.PostingAll().wait then
    return TP.PostingAll().wait()       -- the game wants a click for each one
  elseif not TP.AtAuction() then
    return TP.OpenAuction()
  end

  local ok, why = TP.PostItems((Ticked("post")), function(up, sum, stay, stopped)
    TP.Tell(format("%s up. When all of them sell, you get %s after the fee.%s", TP.Plural(up, "auction"), TP.Money(sum), stopped and " " .. stopped or ""), stopped)

    for _, line in ipairs(stay) do
      TP.Say("Not posted, %s", line)
    end
  end)

  if not ok then
    TP.Tell(why, true)
  end
end

local function DeleteTicked()
  local list, names = Ticked("delete"), {}

  for index = 1, min(#list, 12) do
    names[index] = TP.Picture(list[index].key) .. list[index].link .. (list[index].count > 1 and " x" .. list[index].count or "")
  end

  UI.Ask("Throw these away for good?", format("%s%s\n\nThey are for quests below level 80 that aren't in your quest log. This can't be "
    .. "undone.", table.concat(names, ", "), #list > 12 and format(" and %d more", #list - 12) or ""), "Throw them away", function()
      TP.Tell(format("%s thrown away.", TP.Plural(TP.DeleteItems(list), "item")))
    end)
end

local function BuildClean(page)
  UI.Label(page, "GameFontHighlightSmall", 4, -4, 326):SetText("A click ticks something or leaves it out. A right-click keeps it for good.")
  clean.note = UI.Label(page, "GameFontHighlightSmall", 470, -4, 202, "RIGHT")
  clean.much = UI.Quiet(UI.Push(page, "Worthless or too much", 332, 0, 132, function() TP.Excess.Open() end))
  UI.Tip(clean.much, "Worthless or too much", "What no vendor pays for, and what you have far too much of in your bags and banks: a click sells or deletes it.")

  local box = UI.Box(page, 0, -24, TP.WIDE, 312)

  clean.box = box

  clean.all = CreateFrame("Button", nil, box)
  clean.all:SetPoint("TOPLEFT", 2, -2)
  clean.all:SetWidth(24)
  clean.all:SetHeight(20)
  UI.Mark(clean.all, 4, -2)
  clean.all:SetScript("OnClick", function()
    TickAll()
    TP.Changed()
  end)
  UI.Tip(clean.all, "Tick all", "Everything for the vendor and the auction house, or nothing. What would be thrown away you tick yourself.")

  for _, one in ipairs({ { "Item", 34, 180 }, { "What to do", 226, 80 }, { "Why", 312, 250 }, { "You get", 572, 80, "RIGHT" } }) do
    UI.Head(box, one[2], -7, one[3], one[4]):SetText(one[1])
  end

  local columns = { { 48, 172 }, { 225, 80 }, { 311, 262 }, { 571, 82, "RIGHT" } }

  clean.list = UI.List(box, 1, -23, TP.WIDE - 2, 16, 18, columns, function(row, item)
    if not row.tick then
      UI.Mark(row, 4, -1)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("TOPLEFT", 26, -1)
    end

    UI.Show(row.tick, item.on)
    row.icon:SetTexture(item.texture)
    row.text[1]:SetText(TP.ListName(item.key, item.name, item.quality) .. (item.count > 1 and " x" .. item.count or ""))
    row.text[2]:SetText(WHAT[item.what])
    row.text[3]:SetText(item.why)
    row.text[4]:SetText(item.value > 0 and TP.Money(item.value) or "")
  end, function(item, which)
    if which == "RightButton" then
      TP.KeepItem(TP.Id(item.key), true)
      TP.Tell(format("I'll leave %s alone from now on. The page Settings brings it back.", item.link))
    else
      item.on = not item.on
      clean.ticks[item.key .. item.what] = item.on
    end
  end)
  clean.none = UI.Label(box, "GameFontHighlightSmall", 100, -110, TP.WIDE - 200, "CENTER")
  clean.sell = UI.Push(page, "", 0, -346, 214, SellTicked)
  clean.post = UI.Push(page, "", 222, -346, 214, PostTicked)
  UI.Tip(clean.post, "Post them", function()
    local list, sum = Ticked("post")
    local deposit = 0

    for _, item in ipairs(list) do
      deposit = deposit + TP.DepositFor(TP.Vendor(item.link), TP.opt.hours, item.count)
    end

    return format("Looks up the price of each one and goes just below the cheapest. What a vendor pays more for stays in your bags.\n\n"
      .. "After the auction house's %d%% you get about %s. The deposit is about %s, and it's gone when nobody buys.", TP.Cut() * 100 + 0.5,
      TP.Coins(sum), TP.Coins(deposit))
  end)
  clean.delete = UI.Danger(UI.Push(page, "", 444, -346, 232, DeleteTicked))
end

local function RefreshClean()
  -- at the auction house this goes on looking up what things are worth, like the page Sell
  local checking, unknown = TP.CheckBags()

  if clean.turn ~= TP.turn then
    clean.turn = TP.turn
    clean.items = TP.Suggest()

    for _, item in ipairs(clean.items) do
      item.on = clean.ticks[item.key .. item.what]

      if item.on == nil then
        item.on = item.tick
      end
    end

    clean.list:Set(clean.items)
  else
    clean.list:Redraw()
  end

  local some, all = false, true

  for _, item in ipairs(clean.items) do
    if item.what ~= "delete" then
      some, all = true, all and item.on
    end
  end

  clean.full = some and all
  UI.Show(clean.all, some)
  UI.Show(clean.all.tick, clean.full)
  clean.note:SetText(checking and format("Looking up %s", TP.Plural(checking, "price")) or unknown > 0
    and format("%s%s no price yet, see Sell|r", UI.GREY, TP.Plural(unknown, "thing has", "things have")) or "")
  UI.Show(clean.none, #clean.items == 0)
  clean.none:SetText("Your bags are tidy. There is nothing to sell or to throw away." .. (unknown > 0 and not checking
    and format("\n\nBut %s no price yet. Open the auction house, then I can tell whether a vendor is the better place for them.",
    TP.Plural(unknown, "thing has", "things have")) or ""))

  local vendor, worth = Ticked("vendor")
  local post, sum = Ticked("post")
  local delete = Ticked("delete")
  local selling, posting = TP.Selling(), TP.PostingAll()
  local shop, house = TP.AtVendor() or TP.Owns("vendor"), TP.AtAuction() or TP.Owns("auction")

  -- nothing has a tick: is there nothing of that kind at all?
  local function None(what, nothing, tick)
    for _, item in ipairs(clean.items) do
      if item.what == what then
        return tick
      end
    end

    return nothing
  end

  clean.sell:SetText(selling and format("Selling %d of %d", selling.sold, selling.all)
    or #vendor == 0 and None("vendor", "Nothing for the vendor", "Tick what to sell")
    or not shop and format("%d for the next vendor", #vendor) or format("Sell %d for %s", #vendor, TP.Money(worth)))
  UI.Enable(clean.sell, shop and #vendor > 0 and not selling)
  clean.post:SetText(posting and format(posting.wait and "Post the next one, %d of %d" or "Posting %d of %d", min(posting.at, posting.all), posting.all)
    or #post == 0 and None("post", "Nothing to post", "Tick what to post")
    or not house and format("%d for the auction house", #post) or not TP.AtAuction() and "Open the auction house"
    or format("Post %d for %s", #post, TP.Money(sum)))
  UI.Enable(clean.post, posting and posting.wait or house and #post > 0 and not posting and not TP.Posting())
  clean.delete:SetText(#delete == 0 and None("delete", "Nothing to throw away", "Tick what to throw away")
    or format("Throw away %s", TP.Plural(#delete, "quest item")))
  UI.Enable(clean.delete, #delete > 0)
end

TP.Page({
  name = "clean", title = "Clean up",
  about = "Says for everything in your bags whether to sell it, post it or throw it away, and why. You decide.",
  icon = "INV_Misc_Bag_08", place = 9,
  build = BuildClean,
  refresh = RefreshClean,
  show = function() clean.turn = nil end,
  parts = function() return { list = clean.box, sell = clean.sell, post = clean.post, delete = clean.delete, much = clean.much } end,
})

-- Deals

local deals = {}

local function PayDeal()
  local deal = deals.chosen
  local letter = TP.MailFor(deal)

  if not letter then
    return
  end

  UI.Ask("Pay for this mail?", format("%s sends you %s%s%s for %s, as agreed.", letter.sender, TP.Picture(deal.key), letter.link,
    letter.count > 1 and " x" .. letter.count or "", TP.Exact(letter.cod)), "Pay it", function()
      TP.PayMail(letter, function(ok, why)
        TP.Tell(ok and format("That's a deal! You've saved %s.", TP.Money(deal.buyout - letter.cod)) or why, not ok)

        if ok then
          TP.DealDone(deal)
        end
      end)
    end)
end

local function BuildDeals(page)
  deals.sum = UI.Label(page, "GameFontHighlightSmall", 4, -4, 668)

  local box = UI.Box(page, 0, -24, TP.WIDE, 204)

  deals.box = box

  for _, one in ipairs({ { "Item", 10, 200 }, { "Seller", 246, 110 }, { "Your offer", 360, 90, "RIGHT" }, { "You save", 456, 80, "RIGHT" },
    { "What they say", 556, 110 } }) do
    UI.Head(box, one[2], -7, one[3], one[4]):SetText(one[1])
  end

  deals.list = UI.List(box, 1, -23, TP.WIDE - 2, 10, 18, { { 24, 216 }, { 245, 110 }, { 359, 90, "RIGHT" }, { 455, 80, "RIGHT" },
    { 555, 102 } }, function(row, deal)
      row.icon:SetTexture(deal.texture)
      row.text[1]:SetText(TP.Colored(deal.name, deal.quality) .. (deal.count > 1 and " x" .. deal.count or ""))
      row.text[2]:SetText(deal.owner)
      row.text[3]:SetText(TP.Exact(deal.offer))
      row.text[4]:SetText(TP.Money(deal.buyout - deal.offer))
      row.text[5]:SetText(TP.STATES[deal.state] or "")
    end, function(deal)
      deals.chosen = deal
    end)
  deals.none = UI.Label(box, "GameFontHighlightSmall", 80, -84, TP.WIDE - 160, "CENTER")
  deals.none:SetText("No deals yet. Find something to buy, click on an auction and then on Whisper seller. You both have more "
    .. "when the auction house doesn't get its share.")

  local foot = UI.Box(page, 0, -236, TP.WIDE, 104)

  deals.foot = foot
  deals.title = UI.Label(foot, "GameFontNormalSmall", 12, -9, 650)
  deals.words = UI.Label(foot, "GameFontHighlightSmall", 12, -26, 650)
  deals.write = UI.Quiet(UI.Push(page, "Write back", 0, -346, 104, function() ChatFrame_SendTell(deals.chosen.owner) end))
  deals.invite = UI.Quiet(UI.Push(page, "Invite", 110, -346, 84, function() select(2, TP.Meet(deals.chosen.owner))() end))
  deals.pay = UI.Push(page, "", 200, -346, 200, PayDeal)
  deals.done = UI.Push(page, "I have it", 406, -346, 100, function()
    TP.DealDone(deals.chosen)
  end)
  UI.Quiet(deals.done)
  UI.Tip(deals.done, "I have it", "For a trade in person. What you've saved goes into the sum at the top.")
  deals.drop = UI.Quiet(UI.Push(page, "Take it off the list", 512, -346, 164, function() TP.DropDeal(deals.chosen) end))
end

local function RefreshDeals()
  local list, chosen = TP.Deals(), nil

  for _, deal in ipairs(list) do
    if deals.chosen and deal.id == deals.chosen.id then
      chosen = deal
    end
  end

  deals.chosen = chosen or list[1]
  deals.list.selected = deals.chosen
  deals.list:Set(list)
  UI.Show(deals.none, #list == 0)
  deals.sum:SetText((TP.realm.dealt or 0) > 0 and format("%s so far, and you've saved %s.", TP.Plural(TP.realm.dealt, "deal"),
    TP.Money(TP.realm.saved)) or "Buy directly from the seller: you pay less, and they get more.")

  local deal = deals.chosen

  for _, one in ipairs({ deals.foot, deals.write, deals.invite, deals.pay, deals.done, deals.drop }) do
    UI.Show(one, deal)
  end

  if not deal then
    return
  end

  local letter, problem = TP.MailFor(deal)
  local words = {}

  for index, text in ipairs(deal.replies) do
    words[index] = format("%s: %s", deal.owner, text)
  end

  deal.new = nil
  deals.title:SetText(format("Asked %s, %s", TP.Ago(deal.when), deal.way == "cod" and "for a mail with cash on delivery" or "to meet"))
  deals.words:SetText(problem and UI.ORANGE .. "Their mail is here, but careful. |r" .. problem or letter
    and UI.GREEN .. "Their mail is here, and the price is right.|r" or #words > 0 and table.concat(words, "\n")
    or deal.state == "offline" and "They weren't online. In five minutes you can ask again."
    or "Nothing yet. Most people need a moment, or are busy with a fight.")
  deals.invite:SetText((TP.Meet(deal.owner)))
  deals.pay:SetText(letter and format("Pay %s and take it", TP.Money(letter.cod)) or "Their mail isn't here yet")
  UI.Enable(deals.pay, letter and not problem)
end

TP.Page({
  name = "deals", title = "Deals", line = "Direct deals",
  about = "Your trades without the auction house. When you've whispered a seller, the answer shows up here.",
  icon = "INV_Misc_Note_01", place = 10,
  build = BuildDeals,
  refresh = RefreshDeals,
  parts = function() return { list = deals.box, foot = deals.foot, pay = deals.pay } end,
  news = function()
    local count = 0

    for _, deal in pairs(TP.realm.asked) do
      if deal.new then
        count = count + 1
      end
    end

    return count > 0 and UI.GREEN .. count .. "|r" or ""
  end,
})
