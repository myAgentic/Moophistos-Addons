-- The window for vendors, in the place of the game's own one: everything that he sells in one list with a search, what's in your bags with its worth, what your rules would sell, what you can buy back,
-- and repairs. See Trader.lua for how it's done and Instead.lua for how it takes the game's place.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Belt, Trader = BN.UI, BN.Belt, BN.Trader
local lower, gsub, format = string.lower, string.gsub, string.format
local max, min, floor, ceil = math.max, math.min, math.floor, math.ceil

local Skin = MooSkin

local WIDE, HIGH = 900, 560
local INNER, LEFT, GAP = WIDE - 28, 520, 10
local RIGHT = INNER - LEFT - GAP
local ROWS, LINE = 15, 24
local TALL, FOOT = ROWS * LINE + 2, 98
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }
local DEAR = 10000000                   -- what costs more copper than this is only bought after a question
local EPIC = 4

local page = { name = "vendor", label = "Vendor", moo = 7, big = { WIDE, HIGH } }
local part = {}
local LOW = -26 - TALL - 8                -- where the part below the lists begins
local view, shelf, words, mine = "goods", "all", "", false
local chosen, many                      -- the link of what you look at, and how many of it

local function Colored(item)
  return item.name ~= "" and (COLORS[item.quality or 1] or COLORS[1]) .. item.name .. "|r" or UI.GREY .. BN.Tongue("Asking for its name...") .. "|r"
end

-- colored letters can't be read on a golden button
local function Plain(text)
  return (gsub(gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))
end

-- "40 of a picture", for everything that something costs besides gold
local function Extra(item, times)
  local parts = {}

  for _, one in ipairs(item.extra) do
    local text = format("%s |T%s:13:13:0:0|t", BN.Number(one.need * times), one.icon)

    parts[#parts + 1] = one.have < one.need * times and UI.EMBER .. text .. "|r" or text
  end

  return table.concat(parts, " ")
end

local function Cost(item, times)
  local gold = item.price * times
  local money = gold > 0 and (gold > GetMoney() and UI.EMBER .. Plain(BN.Money(gold)) .. "|r" or BN.Money(gold)) or ""
  local extra = Extra(item, times)

  return money .. (money ~= "" and extra ~= "" and " + " or "") .. extra
end

-- the same with names
local function InWords(item, times)
  local parts = { item.price > 0 and BN.Money(item.price * times) or nil }

  for _, one in ipairs(item.extra) do
    parts[#parts + 1] = BN.Number(one.need * times) .. " " .. one.name
  end

  return table.concat(parts, " + ")
end

local function Icon(row)
  row.icon = UI.Icon(row, 5, -3, 18)
  row.name = UI.Line(row, "GameFontHighlightSmall", 30, -6, 100)
end

-- Buying

local function Buy(item, count)
  if count < 1 then
    return
  end

  local function Go()
    Trader.Buy(item, count)
  end

  if item.extra[1] or item.price * count >= DEAR then
    UI.Ask("Buy this?", BN.Speak("%s for %s.", (count * item.each > 1 and count * item.each .. " x " or "") .. Colored(item), InWords(item, count)), "Buy it", Go, "Not now")
  else
    Go()
  end
end

-- The bank opens for a moment, and then no vendor is open any more. The Toolbelt's one comes back by itself, a real one doesn't.
local function Fetch(copper)
  local real = Trader.Name()

  BN.Pay(copper, copper, function(ok)
    if not ok then
      BN.Say("The gold didn't come out of the bank.")
    elseif real or not Belt.Owns("vendor") then
      BN.Say("The gold is here. Talk to the vendor again.")
    else
      Belt.Use("vendor")
    end
  end)
end

-- Selling

local function Sell(item)
  local function Go(back)
    Trader.Sell(item.bag, item.slot, item.link, back)
  end

  if item.locked then
    return
  elseif item.back then
    UI.Ask("Give it back?", BN.Speak("You've bought %s a short time ago. The vendor takes it back for what it has cost.", Colored(item)), "Give it back", function() Go(true) end, "Keep it")
  elseif item.value == 0 then
    BN.Say("No vendor wants %s.", item.link)
  -- better than what you wear: by hand that goes without a question (Moophisto's order, December 30, 2026)
  elseif (item.never or item.quality >= EPIC) and not (item.never and Belt.ReasonOf(item.id) == "better") then
    UI.Ask("Sell it anyway?", BN.Speak(item.never and "%s is on your list \"Never\"." or "%s is an epic item.", Colored(item)) .. "\n\n" ..
      BN.Tongue("You can buy it back for the same price, as long as it's among the last twelve things that you've sold."), "Sell it", Go, "Keep it", true)
  else
    Go()
  end
end

local function Sorted(list)
  table.sort(list, function(a, b)
    if (a.value > 0) ~= (b.value > 0) then
      return a.value > 0
    elseif a.value ~= b.value then
      return a.value > b.value
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.bag * 100 + a.slot < b.bag * 100 + b.slot
  end)

  return list
end

-- below each list: no box, only room
local function Part(frame, x, width)
  local one = CreateFrame("Frame", nil, frame)

  one:SetPoint("TOPLEFT", x, LOW)
  one:SetWidth(width)
  one:SetHeight(FOOT)

  return one
end

function page.build(frame)
  part.view = UI.Choice(frame, 0, 0, { { "goods", "For sale", 118, "Everything that this vendor has." }, { "back", "Buy back", 118, "The last twelve things that you've sold to vendors." } }, function() return view end,
    function(value) view = value end, 22, true)
  part.search = UI.Input(frame, 246, -1, 124, 40, "Search", function(value)
    words = lower(strtrim(value))
  end)
  part.mine = UI.Tick(frame, "Only what I can use", 380, -3, LEFT - 380, function(on) mine = on end)
  UI.Tip(part.mine, "Only what I can use", "Leaves out what your class or your level can't use, and what you've learned already.")

  local left = UI.Box(frame, 0, -26, LEFT, TALL)

  part.goods = left
  part.list = UI.List(left, 1, -1, LEFT - 2, ROWS, LINE, function(row)
    Icon(row)
    row.name:SetWidth(224)
    row.state = UI.Line(row, "GameFontHighlightSmall", 258, -6, 98)
    row.price = UI.Line(row, "GameFontHighlightSmall", 356, -6, 148, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.icon:SetVertexColor(item.usable == false and 1 or 1, item.usable == false and 0.4 or 1, item.usable == false and 0.4 or 1)
    BN.Verbatim(row.name, Colored(item) .. ((item.each or item.count) > 1 and " x" .. (item.each or item.count) or ""))
    row.state:SetText(item.state or "")
    row.price:SetText(view == "back" and BN.Money(item.value) or Cost(item, 1))
  end, function(item, which)
    if view == "back" then
      Trader.BuyBack(item)
    elseif item.unknown then
      BN.Say("The game doesn't know this one yet and has asked the server for it. One moment.")
    elseif which == "RightButton" then
      Buy(item, 1)
    else
      if item.link ~= chosen then
        many = 1
      end

      chosen = item.link
    end
  end)

  -- nobody's there: the bull with the coins stands above the words
  part.moo = UI.Moo(left, page.moo, (LEFT - 72) / 2, -108, 72)
  part.call = UI.Button(left, "Open my vendor", (LEFT - 200) / 2, -240, 200, function() Belt.Use("vendor") end, "main", 28)

  -- what you've clicked: how many, and what that costs
  local card = Part(frame, 0, LEFT)

  part.card = card
  part.pick = CreateFrame("Button", nil, card)
  part.pick:SetPoint("TOPLEFT", 0, -2)
  part.pick:SetWidth(36)
  part.pick:SetHeight(36)
  part.pick.icon = UI.Icon(part.pick, 0, 0, 36)
  UI.Edge(part.pick, 0.6)
  part.pick:SetScript("OnEnter", function(self)
    if part.item then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      part.item.hover(GameTooltip)
      GameTooltip:Show()
    end
  end)
  part.pick:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- what it is at the left, what one costs large at the right
  part.name = UI.Line(card, "GameFontNormalLarge", 48, -2, LEFT - 48 - 168)
  part.about = UI.Line(card, "GameFontHighlightSmall", 48, -24, LEFT - 48 - 168)
  Skin.Ink(part.about, "soft")
  part.one = UI.Line(card, "GameFontNormalLarge", LEFT - 162, -2, 160, "RIGHT")
  part.each = UI.Line(card, "GameFontHighlightSmall", LEFT - 162, -24, 160, "RIGHT")
  Skin.Ink(part.each, "soft")
  part.hint = UI.Label(card, "GameFontHighlightSmall", 0, -4, LEFT)
  Skin.Ink(part.hint, "soft")
  part.how = UI.Line(card, "GameFontHighlightSmall", 0, -78, 68)
  Skin.Ink(part.how, "soft")
  part.how:SetText("How many")
  part.less = UI.Button(card, "-", 72, -73, 22, function() many = max(1, many - 1) end, "quiet", 22)
  -- it counts single things, and what comes five at a time goes up in steps of five
  part.many = UI.Input(card, 98, -74, 48, 4, "1", function(value) many = max(1, ceil((tonumber(value) or 1) / (part.item and part.item.each or 1))) end)
  part.many:SetNumeric(true)
  part.more = UI.Button(card, "+", 150, -73, 22, function() many = min(max(1, part.most), many + 1) end, "quiet", 22)
  part.stack = UI.Button(card, "A stack", 180, -73, 72, function() many = max(1, min(part.most, part.pile)) end, "quiet", 22)
  part.buy = UI.Button(card, "", LEFT - 256, -70, 256, function()
    if part.short then
      Fetch(part.short)
    elseif part.item then
      Buy(part.item, many)
    end
  end, "main", 28)
  -- when it's off, its tooltip says why
  UI.Tip(part.buy, function() return part.buy.why end)

  -- your bags
  local at = LEFT + GAP

  part.shelf = UI.Choice(frame, at, 0, { { "all", "In my bags", 118, "Everything that you carry, with what he pays for it." }, { "sells", "To sell", 134,
    "What your rules sell right now. You set them in the Toolbelt's window for the vendor." } }, function() return shelf end, function(value) shelf = value end, 22)

  local right = UI.Box(frame, at, -26, RIGHT, TALL)

  part.bags = right
  part.own = UI.List(right, 1, -1, RIGHT - 2, ROWS, LINE, function(row)
    Icon(row)
    row.name:SetWidth(154)
    row.state = UI.Line(row, "GameFontHighlightSmall", 188, -6, 74)
    row.price = UI.Line(row, "GameFontHighlightSmall", 262, -6, 66, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    BN.Verbatim(row.name, Colored(item) .. (item.count > 1 and " x" .. item.count or ""))
    row.state:SetText(item.never and UI.WHITE .. BN.Tongue(item.why or "never") .. "|r" or item.sells and UI.GREY .. BN.Tongue("by my rules") .. "|r" or "")
    row.price:SetText(item.value > 0 and BN.Money(item.value) or UI.GREY .. "-|r")
    row:SetAlpha(item.locked and 0.4 or 1)
  end, function(item, which)
    if which == "RightButton" then
      Belt.Put(item.id, not item.never and "never" or nil)
    else
      Sell(item)
    end
  end)

  local foot = Part(frame, at, RIGHT)

  part.foot = foot
  part.sell = UI.Button(foot, "", 0, 0, RIGHT - 124, function() Belt.Sell() end, "main", 28)
  UI.Tip(part.sell, function() return part.sell.why or "Sell all of that" end, "Everything that your rules sell, with one click. What's on your list \"Never\" stays, and what's saved.")
  part.repair = UI.Button(foot, "", RIGHT - 116, 0, 116, function() Trader.RepairAll() end, "plain", 28)
  UI.Tip(part.repair, function() return part.repair.why or "Repair" end, "Everything that you wear and carry.")
  part.guild = UI.Button(foot, "Guild pays", 0, -76, 116, function() Trader.RepairAll(true) end, "quiet", 22)
  UI.Tip(part.guild, "Your guild pays", function() return BN.Speak("Repairs with gold from the guild's bank. It gives you up to %s today.", BN.Money(part.purse or 0)) end)
  part.saveboe = UI.Tick(foot, "Never sell BoEs, blue or better", 0, -34, RIGHT - 126, function(on) Belt.SetSave("saveboe", on) end)
  UI.Tip(part.saveboe, "Never sell BoEs, blue or better", "Gear that binds when it's equipped, and that nobody has equipped yet, is never sold by your rules. Which item levels that goes for stands on the page with all rules.")
  part.savegood = UI.Tick(foot, "Never sell good gear", 0, -53, RIGHT - 126, function(on) Belt.SetSave("savegood", on) end)
  UI.Tip(part.savegood, "Never sell good gear", "Upgrades, affixes V that you don't know yet, and what the auction house pays a lot more for.")
  part.rules = UI.Button(foot, "Edit rules", RIGHT - 116, -42, 116, function() BN.OpenPage("belt", "vendor") end, "quiet", 22)
  UI.Tip(part.rules, "Edit rules", "What gets sold, what stays, item levels, disenchanting, and selling by itself.")
  part.theirs = UI.Button(foot, "The game's window", RIGHT - 116, -76, 116, function() BN.Switch.Theirs("vendor") end, "quiet", 22)
end

-- The game asks the server for the things that it doesn't know yet, and doesn't always say when they're there. So it's looked at again after a moment.
local asking, asked = false, 0
local OFTEN, SOON, LATER = 25, 0.4, 3

local function Again()
  if not asking then
    asking = true
    BN.After(asked < OFTEN and SOON or LATER, function()
      asking, asked = false, asked + 1

      if BN.PageOpen("vendor") then
        BN.Changed()
      end
    end)
  end
end

-- another vendor: what was typed at the last one would only hide things here
BN.On("MERCHANT_SHOW", function()
  asked, words = 0, ""

  if part.search then
    part.search:Write("")
  end
end)

local function Goods()
  local list = {}

  for _, item in ipairs(Trader.Goods()) do
    if item.unknown then
      Again()
    end

    if Trader.Fits(item, words) and (not mine or item.usable and not item.known) then
      item.state = item.known and UI.GREY .. BN.Tongue("you know it") .. "|r" or not item.usable and UI.EMBER .. BN.Tongue("not for you") .. "|r" or item.left and (item.left == 0 and UI.EMBER ..
        BN.Tongue("sold out") .. "|r" or BN.Speak("%d left", item.left)) or ""
      item.hover = function(tip) tip:SetMerchantItem(item.at) end
      item.tip = "Click: choose how many.\nRight-click: buy one right away."
      list[#list + 1] = item
    end
  end

  return list
end

local function Back()
  local list = {}

  for _, item in ipairs(Trader.Sold()) do
    if words == "" or string.find(lower(item.name), words, 1, true) then
      item.hover = function(tip) tip:SetBuybackItem(item.at) end
      item.tip = "Click: get it back for the same price."
      list[#list + 1] = item
    end
  end

  return list
end

local function Card(item)
  local there = view == "goods" and item ~= nil

  for _, one in ipairs({ part.pick, part.name, part.about, part.one, part.each, part.how, part.less, part.many, part.more, part.stack, part.buy }) do
    UI.Show(one, there)
  end

  part.item, part.short, part.buy.why = item, nil, nil
  part.hint:SetText(there and "" or not Trader.Open() and "" or view == "back" and "Click something to get it back for the same price. Vendors keep the last twelve things that you've sold." or
    "Click something to choose how many. Right-click buys one right away.")

  if not there then
    return
  end

  local pile = max(1, floor((select(8, GetItemInfo(item.link or "")) or 1) / item.each))
  local have = item.link and GetItemCount(item.link, true) or 0

  part.most, part.pile = Trader.Most(item), pile
  many = max(1, min(many or 1, max(1, item.left and floor(item.left / item.each) or 9999)))
  part.pick.icon:SetTexture(item.icon)
  BN.Verbatim(part.name, Colored(item) .. (item.each > 1 and " x" .. item.each or ""))
  part.about:SetText((have > 0 and BN.Speak("You have %s.", BN.Number(have)) or BN.Tongue("You have none.")) .. (item.known and "  " .. BN.Tongue("you know it") or not item.usable and "  " .. UI.EMBER .. BN.Tongue("not for you") .. "|r" or ""))
  part.one:SetText(Cost(item, 1))
  part.each:SetText(item.each > 1 and BN.Speak("for %d", item.each) or "for one")

  if part.many:GetText() ~= tostring(many * item.each) and not part.many:HasFocus() then
    part.many:Write(tostring(many * item.each))
  end

  UI.Show(part.stack, pile > 1)
  part.less:Usable(many > 1)
  part.more:Usable(many < part.most)

  local gold = item.price * many
  local amount = many * item.each

  -- the rest of the gold may lie in the bank
  part.short = item.left ~= 0 and gold > GetMoney() and BN.CanPay(gold) and gold or nil
  part.buy.why = item.left == 0 and "Sold out" or gold > GetMoney() and not part.short and "Not enough gold" or not part.short and part.most < many and "You're short of something" or nil
  part.buy:Words(part.short and "Get the gold from the bank" or BN.Speak(item.extra[1] and "Buy %d" or "Buy %d for %s", amount, Plain(BN.Money(gold))))
  part.buy:Usable(not part.buy.why)
end

function page.show()
  view = "goods"
end

function page.refresh()
  local open = Trader.Open()
  local goods, sold = Goods(), Back()
  local list = view == "back" and sold or goods
  local item

  part.list.selected = nil

  for _, one in ipairs(view == "goods" and goods or {}) do
    if chosen and one.link == chosen then
      item, part.list.selected = one, one
    end
  end

  part.view:Refresh()
  part.view.buttons[1]:Words(open and BN.Speak("For sale (%d)", open and GetMerchantNumItems() or 0) or "For sale")
  part.view.buttons[2]:Words(open and BN.Speak("Buy back (%d)", GetNumBuybackItems() or 0) or "Buy back")
  part.mine:Set(mine)
  UI.Show(part.mine, view == "goods")
  part.list:Set(list, not open and (Belt.Owns("vendor") and "Talk to a vendor, and everything for sale shows up here.\nOr open your own from the Toolbelt with the button below." or
    "Talk to a vendor, and everything for sale shows up here.") or words ~= "" and "Nothing found. Try other words." or view == "back" and "You haven't sold anything yet." or mine and
    "Nothing here that you can use and don't know yet." or "This vendor doesn't sell anything.")
  UI.Show(part.moo, not open)
  part.list.empty:ClearAllPoints()
  part.list.empty:SetPoint("TOPLEFT", 14, open and -14 or -192)
  Card(open and item or nil)
  -- right below the words that speak of it
  UI.Show(part.call, not open and Belt.Owns("vendor"))
  part.call:SetPoint("TOPLEFT", (LEFT - 200) / 2, -206 - ceil(part.list.empty:GetHeight()))
  -- one golden button at a time: what you've picked comes first, then what your rules sell
  part.sell:Look((open and item or not open and Belt.Owns("vendor")) and "plain" or "main")

  local all, sells, bags = {}, {}, Trader.Bags()

  for _, one in ipairs(bags) do
    if Trader.Fits(one, words) then
      one.hover = function(tip) tip:SetBagItem(one.bag, one.slot) end
      one.tip = (open and (one.back and "Click: give it back for what it has cost." or one.value > 0 and "Click: sell it.") or nil)
      one.tip = (one.tip and BN.Tongue(one.tip) .. "\n" or "") .. BN.Tongue(one.never and "Right-click: take it off your list \"Never\"." or "Right-click: never sell it.")
      all[#all + 1] = one
      sells[#sells + 1] = one.sells and one or nil
    end
  end

  part.shelf:Refresh()
  part.own:Set(Sorted(shelf == "sells" and sells or all), words ~= "" and "Nothing found. Try other words." or shelf == "sells" and "Nothing in your bags fits your rules." or "Your bags are empty.")

  local _, places, sum = Belt.Selling()
  local taken = places > 0 and Belt.CanSell() and Belt.Taken() or 0

  part.shelf.buttons[1]:Words(BN.Speak("In my bags (%d)", #bags))
  part.shelf.buttons[2]:Words(BN.Speak("To sell (%d)", places))
  part.sell:Words(places > 0 and BN.Speak("Sell %s for %s", BN.Tongue(BN.Plural(places, "thing")), Plain(BN.Money(sum))) or "Sell my junk")
  part.sell.why = places == 0 and "Nothing in your bags fits your rules." or not Belt.CanSell() and "Open a vendor first." or nil
  part.sell:Usable(taken > 0)

  local cost, guild = Trader.Repair()

  part.purse = guild
  UI.Show(part.repair, cost)
  part.repair:Words(cost and cost > 0 and BN.Speak("Repair: %s", Plain(BN.Money(cost))) or "Repair")
  part.repair.why = cost and (cost == 0 and "All repaired" or GetMoney() < cost and "Not enough gold") or nil
  part.repair:Usable(cost and cost > 0 and GetMoney() >= cost)
  UI.Show(part.guild, cost and cost > 0 and guild and guild >= cost)
  part.saveboe:Set(BN.opt.saveboe)
  part.savegood:Set(BN.opt.savegood)
  UI.Show(part.theirs, open)
  BN.HeadLine((open and Trader.Name() and Trader.Name() .. ". " or "") .. BN.Speak("You have %s", BN.Money(GetMoney())))
end

page.parts = function() return setmetatable({ amount = part.card and { part.less, part.many, part.more, part.stack }, saves = part.foot and { part.saveboe, part.savegood, part.rules } }, { __index = part }) end

BN.Page(page)

-- everything that changes something here, once for a whole bunch of them
local soon = false

for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "BAG_UPDATE", "ITEM_LOCK_CHANGED", "PLAYER_MONEY", "UPDATE_INVENTORY_DURABILITY", "GUILDBANK_UPDATE_MONEY",
  "GUILDBANK_UPDATE_WITHDRAWMONEY" }) do
  BN.On(event, function()
    if not soon and BN.PageOpen("vendor") then
      soon = true
      BN.After(0.1, function()
        soon = false
        BN.Changed()
      end)
    end
  end)
end
