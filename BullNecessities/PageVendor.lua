-- The window for vendors, in the place of the game's own one: everything that he sells in one list with a search, what's in your bags with its worth, what your rules would sell, what you can buy back,
-- and repairs. See Trader.lua for how it's done and Instead.lua for how it takes the game's place.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Belt, Trader = BN.UI, BN.Belt, BN.Trader
local lower, gsub, format = string.lower, string.gsub, string.format
local max, min, floor, ceil = math.max, math.min, math.floor, math.ceil

local WIDE, HIGH = 900, 560
local INNER, LEFT, GAP = WIDE - 28, 520, 10
local RIGHT = INNER - LEFT - GAP
local ROWS, LINE = 15, 24
local TALL, FOOT = ROWS * LINE + 2, 100
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }
local DEAR = 10000000                   -- what costs more copper than this is only bought after a question
local EPIC = 4

local page = { name = "vendor", label = "Vendor", moo = 7, big = { WIDE, HIGH } }
local part = {}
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
  row.name = UI.Line(row, "GameFontHighlightSmall", 28, -6, 100)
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
    row.name:SetWidth(226)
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

  -- what you've clicked: how many, and what that costs
  local card = UI.Box(frame, 0, -26 - TALL - 6, LEFT, FOOT, 0.85, 0.55)

  part.card = card
  part.pick = CreateFrame("Button", nil, card)
  part.pick:SetPoint("TOPLEFT", 10, -10)
  part.pick:SetWidth(34)
  part.pick:SetHeight(34)
  part.pick.icon = UI.Icon(part.pick, 0, 0, 34)
  UI.Edge(part.pick, 0.6)
  part.pick:SetScript("OnEnter", function(self)
    if part.item then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      part.item.hover(GameTooltip)
      GameTooltip:Show()
    end
  end)
  part.pick:SetScript("OnLeave", function() GameTooltip:Hide() end)
  part.name = UI.Line(card, "GameFontNormal", 54, -11, LEFT - 64)
  part.about = UI.Line(card, "GameFontHighlightSmall", 54, -30, LEFT - 64)
  part.about:SetTextColor(0.72, 0.66, 0.75)
  part.hint = UI.Label(card, "GameFontHighlightSmall", 20, -40, LEFT - 40, "CENTER")
  part.hint:SetTextColor(0.72, 0.66, 0.75)
  part.how = UI.Line(card, "GameFontHighlightSmall", 12, -66, 62)
  part.how:SetText("How many")
  part.less = UI.Button(card, "-", 76, -61, 22, function() many = max(1, many - 1) end, "quiet", 22)
  -- it counts single things, and what comes five at a time goes up in steps of five
  part.many = UI.Input(card, 101, -62, 44, 4, "1", function(value) many = max(1, ceil((tonumber(value) or 1) / (part.item and part.item.each or 1))) end)
  part.many:SetNumeric(true)
  part.more = UI.Button(card, "+", 148, -61, 22, function() many = min(max(1, part.most), many + 1) end, "quiet", 22)
  part.stack = UI.Button(card, "A stack", 176, -61, 64, function() many = max(1, min(part.most, part.pile)) end, "quiet", 22)
  part.buy = UI.Button(card, "", LEFT - 266, -58, 256, function()
    if not Trader.Open() then
      Belt.Use("vendor")
    elseif part.short then
      Fetch(part.short)
    elseif part.item then
      Buy(part.item, many)
    end
  end, "main", 28)

  -- your bags
  local at = LEFT + GAP

  part.shelf = UI.Choice(frame, at, 0, { { "all", "In my bags", 118, "Everything that you carry, with what he pays for it." }, { "sells", "My rules sell", 134,
    "What your rules sell right now. You set them in the Toolbelt's window for the vendor." } }, function() return shelf end, function(value) shelf = value end, 22, true)

  local right = UI.Box(frame, at, -26, RIGHT, TALL)

  part.bags = right
  part.own = UI.List(right, 1, -1, RIGHT - 2, ROWS, LINE, function(row)
    Icon(row)
    row.name:SetWidth(156)
    row.state = UI.Line(row, "GameFontHighlightSmall", 188, -6, 74)
    row.price = UI.Line(row, "GameFontHighlightSmall", 262, -6, 66, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    BN.Verbatim(row.name, Colored(item) .. (item.count > 1 and " x" .. item.count or ""))
    row.state:SetText(item.never and UI.GOLD .. BN.Tongue(item.why or "never") .. "|r" or item.sells and UI.GREY .. BN.Tongue("by my rules") .. "|r" or "")
    row.price:SetText(item.value > 0 and BN.Money(item.value) or UI.GREY .. "-|r")
    row:SetAlpha(item.locked and 0.4 or 1)
  end, function(item, which)
    if which == "RightButton" then
      Belt.Put(item.id, not item.never and "never" or nil)
    else
      Sell(item)
    end
  end)

  local foot = UI.Box(frame, at, -26 - TALL - 6, RIGHT, FOOT)

  part.foot = foot
  part.sell = UI.Button(foot, "", 10, -10, RIGHT - 142, function() Belt.Sell() end, "main", 26)
  UI.Tip(part.sell, "Sell all of that", "Everything that your rules sell, with one click. What's on your list \"Never\" stays, and what's saved.")
  part.repair = UI.Button(foot, "", RIGHT - 126, -10, 116, function() Trader.RepairAll() end, "plain", 26)
  UI.Tip(part.repair, "Repair", "Everything that you wear and carry.")
  part.guild = UI.Button(foot, "Guild pays", RIGHT - 126, -40, 116, function() Trader.RepairAll(true) end, "quiet", 20)
  UI.Tip(part.guild, "Your guild pays", function() return BN.Speak("Repairs with gold from the guild's bank. It gives you up to %s today.", BN.Money(part.purse or 0)) end)
  part.saveboe = UI.Tick(foot, "Save BoEs, blue or better", 10, -42, RIGHT - 142, function(on) Belt.SetSave("saveboe", on) end)
  UI.Tip(part.saveboe, "Save BoEs, blue or better", "Gear that binds when it's equipped, and that nobody has equipped yet, is never sold by your rules. Which item levels that goes for stands on the page with all rules.")
  part.savegood = UI.Tick(foot, "Save good gear", 10, -58, RIGHT - 142, function(on) Belt.SetSave("savegood", on) end)
  UI.Tip(part.savegood, "Save good gear", "Upgrades, affixes V that you don't know yet, and what the auction house pays a lot more for.")
  part.rules = UI.Button(foot, "All rules", 10, -76, 96, function() BN.OpenPage("belt", "vendor") end, "quiet", 18)
  UI.Tip(part.rules, "All rules", "What gets sold, what stays, item levels, disenchanting, and selling by itself.")
  part.theirs = UI.Button(foot, "The game's window", RIGHT - 126, -76, 116, function() BN.Switch.Theirs("vendor") end, "quiet", 18)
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

  for _, one in ipairs({ part.pick, part.name, part.about, part.how, part.less, part.many, part.more, part.stack, part.buy }) do
    UI.Show(one, there)
  end

  part.item, part.short = item, nil
  part.hint:SetText(there and "" or not Trader.Open() and "" or view == "back" and "Click something to get it back for the same price. A vendor keeps the last twelve things." or
    "Click something to choose how many. A right-click buys one right away.")

  if not there then
    return
  end

  local pile = max(1, floor((select(8, GetItemInfo(item.link or "")) or 1) / item.each))
  local have = item.link and GetItemCount(item.link, true) or 0

  part.most, part.pile = Trader.Most(item), pile
  many = max(1, min(many or 1, max(1, item.left and floor(item.left / item.each) or 9999)))
  part.pick.icon:SetTexture(item.icon)
  BN.Verbatim(part.name, Colored(item) .. (item.each > 1 and " x" .. item.each or ""))
  part.about:SetText((have > 0 and BN.Speak("You have %s.", BN.Number(have)) or BN.Tongue("You have none.")) .. "  " .. BN.Tongue("One costs") .. " " .. Cost(item, 1) .. "|r")

  if part.many:GetText() ~= tostring(many * item.each) and not part.many:HasFocus() then
    part.many:Write(tostring(many * item.each))
  end

  UI.Show(part.stack, pile > 1)
  part.less:Usable(many > 1)
  part.more:Usable(many < part.most)

  local gold = item.price * many
  local amount = many * item.each

  if item.left == 0 then
    part.buy:Words("Sold out")
    part.buy:Usable(false)
  elseif gold > GetMoney() then
    local can = BN.CanPay(gold)

    -- the rest lies in the bank
    part.short = can and gold or nil
    part.buy:Words(can and "Get the gold from the bank" or "Not enough gold")
    part.buy:Usable(can)
  else
    local able = part.most >= many

    part.buy:Words(able and BN.Speak(item.extra[1] and "Buy %d" or "Buy %d for %s", amount, Plain(BN.Money(gold))) or "You're short of something")
    part.buy:Usable(able)
  end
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
  part.list:Set(list, not open and (Belt.Owns("vendor") and "Talk to a vendor, or open your Toolbelt's one with the button below. Then everything that he has stands here." or
    "Talk to a vendor, then everything that he has stands here.") or words ~= "" and "Nothing has these words." or view == "back" and "You haven't sold anything yet." or mine and
    "Nothing here that you could use and don't know yet." or "This one doesn't sell anything.")
  Card(open and item or nil)

  -- without a vendor the card has the button for the Toolbelt's one
  if not open and Belt.Owns("vendor") then
    UI.Show(part.buy, true)
    part.buy:Words("Open my vendor")
    part.buy:Usable(true)
    part.item, part.short = nil, nil
  end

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
  part.own:Set(Sorted(shelf == "sells" and sells or all), words ~= "" and "Nothing has these words." or shelf == "sells" and "Nothing in your bags fits your rules." or "Your bags are empty.")

  local _, places, sum = Belt.Selling()
  local taken = places > 0 and Belt.CanSell() and Belt.Taken() or 0

  part.shelf.buttons[1]:Words(BN.Speak("In my bags (%d)", #bags))
  part.shelf.buttons[2]:Words(BN.Speak("My rules sell (%d)", places))
  part.sell:Words(places > 0 and BN.Speak("Sell %s for %s", BN.Tongue(BN.Plural(places, "thing")), Plain(BN.Money(sum))) or "Nothing to sell")
  part.sell:Usable(taken > 0)

  local cost, guild = Trader.Repair()

  part.purse = guild
  UI.Show(part.repair, cost)
  part.repair:Words(cost and cost > 0 and BN.Speak("Repair: %s", Plain(BN.Money(cost))) or "All repaired")
  part.repair:Usable(cost and cost > 0 and GetMoney() >= cost)
  UI.Show(part.guild, cost and cost > 0 and guild and guild >= cost)
  part.saveboe:Set(BN.opt.saveboe)
  part.savegood:Set(BN.opt.savegood)
  UI.Show(part.theirs, open)
  BN.HeadLine((open and Trader.Name() and Trader.Name() .. ",  " or "") .. BN.Speak("you have %s", BN.Money(GetMoney())))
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
