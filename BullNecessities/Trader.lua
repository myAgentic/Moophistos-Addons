-- What a vendor has, what he pays for the things in your bags, and what you can buy back from him. The window with all of it is PageVendor.lua.

local _, BN = ...

local Belt = BN.Belt
local match, lower, find = string.match, string.lower, string.find
local floor, max, min = math.floor, math.max, math.min

local UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"
local AT_ONCE, REST = 10, 0.5           -- so many purchases in one go, then so many seconds of quiet: who asks the server too fast gets kicked

local Trader = {}

BN.Trader = Trader

local reads = {}                        -- link -> what its tooltip says about you: "known", "red" or ""

local function Frame()
  return type(_G.MerchantFrame) == "table" and _G.MerchantFrame or nil
end

function Trader.Open()
  local frame = Frame()

  return frame ~= nil and frame:IsShown() and true or false
end

-- His name, or nil for the Toolbelt's one: there you stand in for him yourself.
function Trader.Name()
  local service = _G.ToolbeltService
  local mine = Belt.Owns("vendor") and type(service) == "table" and type(service.IsPortableMerchant) == "function" and BN.Call(service.IsPortableMerchant)

  return not mine and UnitName("npc") or nil
end

-- how many of an item you have, also of emblems and the like, which lie in a place of their own
local function Have(link)
  local count = GetItemCount(link, true) or 0
  local id = tonumber(match(link, "item:(%d+)"))

  for index = 1, count == 0 and type(GetCurrencyListSize) == "function" and GetCurrencyListSize() or 0 do
    local _, _, _, _, _, many, _, _, item = GetCurrencyListInfo(index)

    if item == id then
      return many or 0
    end
  end

  return count
end

-- What one costs besides gold: { { icon, name, link, need, have }, ... }. And true when the game doesn't know yet what some of that is.
local function Extra(at)
  local list, lacks = {}, false
  local honor, arena, count = GetMerchantItemCostInfo(at)

  if (honor or 0) > 0 then
    list[#list + 1] = { icon = "Interface\\PVPFrame\\PVP-Currency-" .. (UnitFactionGroup("player") or "Horde"), name = HONOR_POINTS or "Honor", need = honor, have = (GetHonorCurrency()) or 0 }
  end

  if (arena or 0) > 0 then
    list[#list + 1] = { icon = "Interface\\PVPFrame\\PVP-ArenaPoints-Icon", name = ARENA_POINTS or "Arena Points", need = arena, have = (GetArenaCurrency()) or 0 }
  end

  for index = 1, (count or 0) > 0 and (MAX_ITEM_COST or 3) or 0 do
    local icon, need, link = GetMerchantItemCostItem(at, index)

    if (need or 0) > 0 then
      lacks = lacks or not icon or not link
      list[#list + 1] = { icon = icon or UNKNOWN, name = link and (GetItemInfo(link) or match(link, "%[(.-)%]")) or "?", link = link, need = need, have = link and Have(link) or 0 }
    end
  end

  return list, lacks or (count or 0) > 0 and not list[1]
end

-- a recipe, a tome or a mount that you know already, or something that your class or your level can't use
local function Reads(at, link)
  if reads[link] == nil then
    local lines, red = BN.TipLines(function(tip) tip:SetMerchantItem(at) end)
    local says = red and "red" or ""

    for _, line in ipairs(lines) do
      if line == ITEM_SPELL_KNOWN then
        says = "known"
      end
    end

    -- the game may not know the thing yet, then it's asked again. It says that in red, too.
    if not lines[1] or lines[1] == RETRIEVING_ITEM_INFO then
      return ""
    end

    reads[link] = says
  end

  return reads[link]
end

-- What he sells: { at = its place with him, link, name, icon, quality, price in copper, each = how many come at once, left = how many he has, or nil when there's no end to them, usable, known = you've
-- learned it already, extra = what else it costs, able = you have all of that, unknown = the game doesn't know its name or its price yet }. The game only knows what it has seen before, and asks the server
-- for the rest. With a new game, or one in another language, that's everything. So those are on the list, too, and it's looked at again until they have their names.
function Trader.Goods()
  local list = {}

  for at = 1, Trader.Open() and GetMerchantNumItems() or 0 do
    local name, icon, price, each, left, usable, extended = GetMerchantItemInfo(at)
    local link = GetMerchantItemLink(at)
    local real, _, quality, level, _, class, kind = GetItemInfo(link or "")
    local extra, lacks = {}, false

    if extended then
      extra, lacks = Extra(at)
    end

    name = name ~= "" and name or real or link and match(link, "%[(.+)%]") or nil

    local one = { at = at, link = link, id = tonumber(match(link or "", "item:(%d+)")), name = name or "", icon = icon or UNKNOWN, quality = quality or 1, level = level or 0, class = class or "~",
      kind = kind or "~", price = price or 0, each = max(1, each or 1), left = (left or -1) >= 0 and left or nil, extra = extra, unknown = not name or not link or lacks or nil }
    local says = link and Reads(at, link) or ""

    one.known, one.usable = says == "known", (usable or one.unknown) and says ~= "red" and true or false
    one.able = GetMoney() >= one.price

    for _, other in ipairs(extra) do
      one.able = one.able and other.have >= other.need
    end

    list[#list + 1] = one
  end

  return list
end

-- the most that can be had of something in one go: by the gold, by what else it costs, and by what he has. steps: so many come at once.
function Trader.Most(one)
  local most = one.price > 0 and floor(GetMoney() / one.price) or 9999

  for _, extra in ipairs(one.extra) do
    most = min(most, floor(extra.have / extra.need))
  end

  if one.left then
    most = min(most, floor(one.left / one.each))
  end

  return min(most, 9999)
end

-- Purchases on their way. The things that come by the stack, like arrows, are counted in stacks, all others by the piece, as many at once as one stack holds.
local queue, working = {}, false

local function Work()
  for _ = 1, AT_ONCE do
    local one = table.remove(queue, 1)

    if not one then
      working = false
      return BN.Changed()
    end

    -- another vendor by now
    if Trader.Open() and GetMerchantItemLink(one.at) == one.link then
      if one.count then
        BuyMerchantItem(one.at, one.count)
      else
        BuyMerchantItem(one.at)
      end
    end
  end

  BN.After(REST, Work)
end

function Trader.Buy(one, many)
  local most = one.each == 1 and max(1, GetMerchantItemMaxStack(one.at) or 1) or 1

  while many > 0 do
    local count = min(many, most)

    queue[#queue + 1] = { at = one.at, link = one.link, count = one.each == 1 and count or nil }
    many = many - count
  end

  reads[one.link or ""] = nil

  if not working then
    working = true
    Work()
  end
end

-- What's in your bags, as he sees it: { bag, slot, link, id, name, icon, count, quality, value in copper, sells = your rules sell it, never = it's on that list, why = and why, if that has happened by
-- itself, back = what you get back for it if you return it now }
function Trader.Bags()
  local list, sells = {}, {}
  local scrap = _G.ScrapService
  local never = {}

  for _, item in ipairs(type(scrap) == "table" and BN.Call(scrap.GetSellableItems) or {}) do
    sells[item.bag * 100 + item.slot] = true
  end

  for _, item in ipairs(Belt.Listed("never")) do
    never[item.id] = true
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link then
        local icon, count, locked = GetContainerItemInfo(bag, slot)
        local name, _, quality, level, _, class, kind, _, _, _, price = GetItemInfo(link)
        local id = tonumber(match(link, "item:(%d+)"))
        local back = type(GetContainerItemPurchaseInfo) == "function" and select(5, GetContainerItemPurchaseInfo(bag, slot)) or nil

        count = max(1, count or 1)
        list[#list + 1] = { bag = bag, slot = slot, link = link, id = id, name = name or "?", icon = icon, count = count, quality = quality or 1, level = level or 0, class = class or "~", kind = kind or "~",
          value = (price or 0) * count, sells = sells[bag * 100 + slot], never = never[id], why = Belt.WhySaved(id), locked = locked, back = back }
      end
    end
  end

  return list
end

-- One stack goes to him. link: only if it's still that one. Something that you've bought for emblems a moment ago goes back for what it has cost.
function Trader.Sell(bag, slot, link, back)
  if Trader.Open() and GetContainerItemLink(bag, slot) == link then
    if back and type(ContainerRefundItemPurchase) == "function" then
      ContainerRefundItemPurchase(bag, slot)
    else
      UseContainerItem(bag, slot)
    end
  end
end

-- the last twelve things that he has from you, the newest first
function Trader.Sold()
  local list = {}

  for at = Trader.Open() and GetNumBuybackItems() or 0, 1, -1 do
    local name, icon, price, count = GetBuybackItemInfo(at)
    local link = GetBuybackItemLink(at)

    if name then
      list[#list + 1] = { at = at, name = name, icon = icon, link = link, quality = link and select(3, GetItemInfo(link)) or 1, count = max(1, count or 1), value = price or 0 }
    end
  end

  return list
end

function Trader.BuyBack(one)
  if Trader.Open() and GetBuybackItemLink(one.at) == one.link then
    BuybackItem(one.at)
  end
end

-- What a repair costs here in copper, nil when he doesn't do that, and what your guild's bank would pay for you, or nil when it doesn't do that
function Trader.Repair()
  if not Trader.Open() or not CanMerchantRepair or not CanMerchantRepair() then
    return nil
  end

  local cost, can = GetRepairAllCost()
  local guild

  if can and CanGuildBankRepair and CanGuildBankRepair() then
    local allowed, there = GetGuildBankWithdrawMoney() or 0, GetGuildBankMoney() or 0

    -- -1: as much as you like
    guild = allowed == -1 and there or min(allowed, there)
  end

  return can and cost or 0, guild
end

function Trader.RepairAll(guild)
  if guild then
    RepairAllItems(1)
  else
    Belt.Repair()
  end

  BN.After(1, BN.Changed)
end

function Trader.Leave()
  if Trader.Open() then
    CloseMerchant()
  end
end

-- does a thing have all of these words in its name or its kind?
function Trader.Fits(one, words)
  return words == "" or find(lower(one.name .. " " .. one.class .. " " .. one.kind), words, 1, true) ~= nil
end

BN.On("MERCHANT_SHOW", function() reads, queue = {}, {} end)
