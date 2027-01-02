-- The auto-sell list: things that you never want to keep. Each one of them is sold or disenchanted, by itself. With the Toolbelt's vendor that happens from anywhere, right after you've picked one up, also
-- during a fight, and without it at the next vendor. The game wants a click of yours for each thing that's disenchanted, so for those a button comes up, see PageAuto.lua. What could be worth more than that stays, and it says why.
-- Loot.lua has lists that are ready, like the one of the Violet Hold.

local _, TP = ...

local floor, max = math.floor, math.max
local concat, sort = table.concat, table.sort
local format, gmatch, match = string.format, string.gmatch, string.match

local SPELL = 13262                     -- Disenchant
local COPY, THEIRS = 1000000, 56807     -- Gear of a Torment is a copy of the game's own, with its number and this on top. The game's own numbers end before the second one.
local SETTLED, AGAIN = 0.4, 1.5         -- seconds until the rest of the same loot is in the bags, too, and from one sale to the next one at least
local REFUSALS = 2                      -- so often in a row it may not take anything during a fight. Then it waits for the end of each one.
local APART = 3                         -- the same when Bull Necessities has just sold something
local ANSWER = 2.5                      -- and until one can see what the server has taken
local BEGINS = 1                        -- seconds until one can see that the server has begun to disenchant
local TRIES = 2                         -- so often it may refuse a thing, then that one waits for a vendor

-- What disenchanting gear of Northrend gives: quality, item level from, and { number of the material, how many of it on average }. The first line that fits counts.
local DUST = {
  { 4, 186, { { 34057, 1 } } },
  { 3, 167, { { 34052, 1 } } },
  { 3, 130, { { 34053, 1 } } },
  { 2, 152, { { 34054, 4.1 }, { 34055, 0.33 }, { 34052, 0.03 } } },
  { 2, 130, { { 34054, 2.6 }, { 34056, 0.33 }, { 34053, 0.03 } } },
}

-- the places of the body for each kind of gear
local SLOTS = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
  INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 },
  INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
  INVTYPE_RELIC = { 18 } }

TP.STAYS = { kept = "you keep it", protected = "on the Never list", wish = "on your wishlist", build = "your build wants it", affix = "it has a V affix",
  better = "better than yours", set = "in an equipment set", skill = "for a disenchanter", auction = "worth an auction", yours = "from your mail, or bought" }

local loot                              -- number of an item -> its line in Loot.lua
local refused = {}                      -- number of an item -> how often the server hasn't taken it
local undusted = {}                     -- numbers of items that can't be disenchanted

-- the number that an item has in the game itself
local function Base(item)
  local id = tonumber(item) or TP.Id(item)

  return id and id >= COPY and id % COPY < THEIRS and id % COPY or id
end

TP.AutoBase = Base

local function List()
  return TP.lists.auto
end

-- its line in one of the lists that are ready, or nil
function TP.LootOf(item)
  if not loot then
    loot = {}

    for _, list in ipairs(TP.LOOT) do
      for _, one in ipairs(list[3]) do
        loot[one[1]] = one
      end
    end
  end

  return loot[Base(item)]
end

-- "sell", "dust", "trash" (see Trash.lua) or nil. A copy of a Torment counts like the item itself.
function TP.Auto(item)
  local id = TP.lists.auto and Base(item)

  return id and List()[id] or nil
end

function TP.SetAuto(item, what)
  local id = Base(item)

  List()[id], refused[id], undusted[id] = what, nil, nil
  -- whoever puts it on the list again later starts afresh
  TP.lists.anyway[id] = nil
  TP.Turn()
end

-- everything on the list: { number, ... }
function TP.AutoIds()
  local list = {}

  for id in pairs(List()) do
    list[#list + 1] = id
  end

  return list
end

-- can this character disenchant?
function TP.CanDust()
  local name = GetSpellInfo(SPELL)

  return name ~= nil and GetSpellInfo(name) ~= nil
end

-- is it a thing that can become dust at all?
function TP.Dusts(quality, place)
  return quality ~= nil and quality >= 2 and quality <= 4 and SLOTS[place or ""] ~= nil
end

-- what the dust of a thing brings at the auction house after the fee, in copper, or nil when nobody knows
function TP.DustWorth(quality, level)
  for _, line in ipairs(DUST) do
    if quality == line[1] and (level or 0) >= line[2] then
      local sum = 0

      for _, one in ipairs(line[3]) do
        local price = TP.Fair(tostring(one[1]))

        if not price then
          return nil
        end

        sum = sum + TP.Net(price) * one[2]
      end

      return floor(sum)
    end
  end
end

-- Has it a higher item level than what this character wears there? What it can't wear at all isn't better, the game says that in red.
local function Better(bag, slot, link)
  local _, _, _, level, _, _, _, _, place = GetItemInfo(link)

  if not level or not SLOTS[place or ""] or TP.Look(bag, slot).red then
    return false
  end

  for _, spot in ipairs(SLOTS[place]) do
    local worn = GetInventoryItemLink("player", spot)

    if level > (worn and select(4, GetItemInfo(worn)) or 0) then
      return true
    end
  end

  return false
end

-- Is the thing with this link in your bags, and better than what you wear? nil when it isn't there.
function TP.IsBetter(link)
  local better

  TP.EachItem(function(bag, slot, other)
    if better == nil and other == link then
      better = Better(bag, slot, link)
    end
  end)

  return better
end

-- the same for the thing at one place of your bags
function TP.IsBetterAt(bag, slot, link)
  return TP.opt.autobetter and Better(bag, slot, link)
end

-- in one of the game's own equipment sets?
function TP.InSet(id)
  for index = 1, GetNumEquipmentSets and GetNumEquipmentSets() or 0 do
    for _, item in pairs(GetEquipmentSetItemIDs(GetEquipmentSetInfo(index)) or {}) do
      if item == id then
        return true
      end
    end
  end

  return false
end

-- a question for Bull Necessities by Moophisto, when it's there
local function Suite(what, ...)
  local suite = _G.BullNecessities

  if type(suite) == "table" and type(suite[what]) == "function" then
    return suite[what](...)
  end
end

-- "Sell anyway": the reasons to stay that somebody has overruled for a thing, { [a key of TP.STAYS] = true }. Saved as words in TP.lists.anyway. Only those that were there at the click are in it, so a new reason,
-- like an equipment set later on, counts again.
local function Overruled(base)
  local over = {}

  for why in gmatch(TP.lists.anyway[base] or "", "%a+") do
    over[why] = true
  end

  return over
end

-- Why a thing on the list stays all the same, a key of TP.STAYS, or nil. Bull Necessities by Moophisto puts a lot on Ebonhold's list of what's never sold, and says what for: what binds when it's equipped, what
-- waits for the disenchanter. A line on this list here is a wish for just that one thing, so it goes first: also before what Bull Necessities saves of all kinds, like Ebonhold's own items and materials
-- for contracts (a player's Tormented recipes stayed for that). marked: Ebonhold's own list says it, there's no line for it here. A reason that you've overruled doesn't count, and all: a table that gets
-- every one of them, overruled or not.
local function Stays(bag, slot, link, key, what, marked, all)
  local id, choice = TP.Id(key), TP.Choice(key)
  local over = Overruled(Base(id))

  local function Counts(why)
    if all then
      all[why] = true
      return false
    end

    return not over[why]
  end

  local look, guard = TP.Look(bag, slot), TP.Guard(id)
  local _, _, quality, level = GetItemInfo(link)

  if choice == "keep" and Counts("kept") then
    return "kept"
  elseif TP.InSet(id) and Counts("set") then
    return "set"
  elseif TP.QuestWants(id, (GetItemInfo(link))) and Counts("quest") then
    return "quest"
  elseif choice ~= "free" then
    if guard == "protected" and Counts("protected") then
      return "protected"
    elseif TP.IsWished(id) and Counts("wish") then
      return "wish"
    elseif TP.BuildWants(key) == "new" and Counts("build") then
      return "build"
    elseif TP.opt.autoaffix and (guard == "affix" or TP.Affix(key)) and Counts("affix") then
      return "affix"
    elseif TP.opt.autobetter and (guard == "better" or Better(bag, slot, link)) and Counts("better") then
      return "better"
    end
  end

  -- a click on "Vendor" in MooMoney has seen both prices
  if TP.opt.autodear and not marked and not look.bound and not (what == "sell" and TP.MooMoney.Rule(id) == "sell" and TP.realm.money[Base(id)]) and TP.Dear(link, GetItemCount(id), what == "dust" and TP.CanDust() and TP.DustWorth(quality, level) or nil)
    and Counts("auction") then
    return "auction"
  elseif what == "dust" and not TP.CanDust() and not look.bound and Counts("skill") then
    return "skill"
  end
end

-- The same for a link, for tooltips: why the one in your bags stays, although it's on the list. nil: it goes, or there's none.
function TP.AutoStays(link)
  local what, why = TP.Auto(TP.Id(TP.Key(link)))

  if (what == "sell" or what == "dust") and GetItemInfo(link) then
    TP.EachItem(function(bag, slot, other)
      if not why and other == link then
        why = Stays(bag, slot, link, TP.Key(link), what)
      end
    end)
  end

  return why
end

-- what's done with a thing with this number, and is that only because of Ebonhold's own list?
local function Fate(id)
  local mine, marked = List()[Base(id)], TP.SoldWithJunk(id)

  -- what you've marked with an alt-click in a bag gets sold as well as what's on the list here
  return mine or marked and "sell" or nil, marked and not mine
end

-- did some of them come by mail or from a vendor?
local function Yours(id, key)
  return TP.opt.yours and TP.Choice(key) ~= "free" and select(2, MooYours.Of(id)) or 0
end

-- Everything that speaks for keeping what's in the bags of a thing, the overruled reasons, too: { keys of TP.STAYS, in order }, how many there are, what a vendor pays for all, and what they'd bring at the
-- auction house, or nil when nobody knows
function TP.AutoReasons(item)
  local base = Base(item)
  local all, list = {}, {}
  local count, value, house = 0, 0, 0

  TP.EachItem(function(bag, slot, link, much)
    local key = TP.Key(link)
    local id = TP.Id(key)
    local what, marked = Fate(id)

    if Base(id) == base and (what == "sell" or what == "dust") and GetItemInfo(link) then
      local price = TP.Fair(key)

      Stays(bag, slot, link, key, what, marked, all)
      all.yours = all.yours or what == "sell" and Yours(id, key) > 0 or nil
      count, value = count + much, value + TP.Vendor(link) * much
      house = house and price and house + TP.Net(price) * much or nil
    end
  end)

  for why in pairs(all) do
    list[#list + 1] = why
  end

  sort(list)

  return list, count, value, house
end

-- Overrules every reason that there is right now, or takes that back.
function TP.Overrule(item, on)
  local base = Base(item)
  local list = on and TP.AutoReasons(base) or {}

  TP.lists.anyway[base] = list[1] and concat(list, " ") or nil
  refused[base] = nil
  TP.Turn()

  if on then
    TP.AutoSoon()
  end
end

function TP.IsOverruled(item)
  return TP.lists.anyway[Base(item)] ~= nil
end

-- What of the list is in the bags: three lists of { bag, slot, link, key, id, base, name, count, quality, level, texture, value, what }: to sell, to disenchant, and what stays, with why
function TP.AutoFind()
  local sell, dust, stays = {}, {}, {}
  local can, yours = TP.CanDust(), {}

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)
    local id = TP.Id(key)
    local what, marked = Fate(id)
    local name, _, quality, level, _, _, _, _, place, texture = GetItemInfo(link)

    if not what or what == "trash" or not name or locked then
      return
    end

    local one = { bag = bag, slot = slot, link = link, key = key, id = id, base = Base(id), name = name, count = count, quality = quality, level = level or 0, texture = texture,
      value = TP.Vendor(link) * count }

    one.why = Stays(bag, slot, link, key, what, marked)

    -- so many of them came by mail or from a vendor, and those aren't meant by the list
    if not one.why and what == "sell" and not Overruled(one.base).yours then
      yours[id] = yours[id] or Yours(id, key)

      if yours[id] > 0 then
        one.why, yours[id] = "yours", yours[id] - count
      end
    end

    if one.why then
      stays[#stays + 1] = one
    elseif what == "dust" and can and TP.Dusts(quality, place) and not undusted[Base(id)] then
      one.what = "dust"
      dust[#dust + 1] = one
    elseif one.value > 0 then
      -- what's bound to somebody who can't disenchant is only good for a vendor
      one.what = "sell"
      sell[#sell + 1] = one
    end
  end)

  return sell, dust, stays
end

-- the macro for your click: the next one, or nil while the last one is still going on
local tried                             -- what the last click was for: { base, name, at = when you've clicked }
local clickedAt = -99

function TP.DustMacro()
  if UnitCastingInfo("player") or (GetNumLootItems() or 0) > 0 or UnitAffectingCombat("player") or GetTime() - clickedAt < BEGINS then
    return nil
  end

  local _, dust = TP.AutoFind()
  local one = dust[1]

  if one then
    tried = { base = one.base, name = one.name }

    return format("/cast %s\n/use %d %d", GetSpellInfo(SPELL), one.bag, one.slot)
  end
end

function TP.DustClicked()
  clickedAt = GetTime()

  if tried then
    tried.at = GetTime()
  end
end

TP.On("UI_ERROR_MESSAGE", function(text)
  if tried and tried.at and GetTime() - tried.at < 4 and (text == SPELL_FAILED_CANT_BE_DISENCHANTED or text == SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL) then
    undusted[tried.base] = true
    TP.Say(text == SPELL_FAILED_CANT_BE_DISENCHANTED and "%s can't be disenchanted, so it gets sold." or "Your Enchanting isn't high enough for %s, so it gets sold.", tried.name)
    tried = nil
    TP.Turn()
  end
end)

-- Selling

local soldAt = -99
local fights = { no = 0 }               -- does the server buy during a fight? no = how often it hasn't, yes = it has, off = it doesn't, so nobody asks any more
local going = {}                        -- what it has just been asked to take
local told = {}                         -- what's gone and not in the chat yet: during a fight it comes together in one line
local open = {}                         -- what's open right now. What has just come out of the mail or a bank isn't loot.
local waits = false

for _, pair in ipairs({ { "MAIL_SHOW", "MAIL_CLOSED" }, { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
  { "TRADE_SHOW", "TRADE_CLOSED" }, { "MERCHANT_SHOW", "MERCHANT_CLOSED" } }) do
  TP.On(pair[1], function() open[pair[1]] = true end)
  TP.On(pair[2], function()
    open[pair[1]] = nil
    TP.AutoSoon()
  end)
end

-- Is something open that this has to wait for? The auction house in the background isn't in the way, as long as nothing goes up for sale there.
local function Blocked()
  for what in pairs(open) do
    if what ~= "AUCTION_HOUSE_SHOW" or not TP.HouseAway() then
      return true
    end
  end

  return false
end

local function Names(list)
  local names, seen = {}, {}

  for _, one in ipairs(list) do
    if not seen[one.link] then
      seen[one.link] = true
      names[#names + 1] = one.link
    end
  end

  return concat(names, ", ", 1, math.min(#names, 6)) .. (#names > 6 and format(" and %d more", #names - 6) or "")
end

-- One of those that are on their way has left its place. Something else can lie there a moment later, so it looks with every change in the bags.
local function Look()
  for _, one in ipairs(going) do
    one.gone = one.gone or GetContainerItemLink(one.bag, one.slot) ~= one.link
  end
end

-- what's from the list and what was only worth next to nothing (Cheap.lua), each in a line of its own
local function Tell(list)
  for _, cheap in ipairs({ false, true }) do
    local some, copper = {}, 0

    for _, one in ipairs(list) do
      if (one.cheap or false) == cheap then
        some[#some + 1], copper = one, copper + one.value
      end
    end

    if some[1] then
      TP.Say(cheap and "Vendored, because it sells for less than " .. (TP.opt.cheap or 0) .. " gold: %s%s." or "Sold from your auto-sell list: %s%s.", Names(some), copper > 0 and ", for " .. TP.Money(copper) or "")
    end
  end
end

TP.TellSold = Tell

local function TellAll()
  if told[1] and not UnitAffectingCombat("player") then
    Tell(told)
    told = {}
  end
end

-- does it wait for the end of a fight?
local function Fighting()
  return fights.off and UnitAffectingCombat("player") and true or false
end

-- Sells what's on the list and in the bags, with the Toolbelt's vendor. Returns false and why not. byHand: it was a click
function TP.AutoSell(byHand)
  if TP.AtVendor() then
    local list = TP.AutoFind()

    return #list > 0 and TP.SellItems(list, function(count, copper)
      if count > 0 then
        TP.Say("Sold from your auto-sell list: %s, for %s.", Names(list), TP.Money(copper))
      end
    end)
  elseif not TP.Owns("vendor") then
    return false, "You don't have the Toolbelt's vendor, so this waits for the next one that you talk to."
  elseif UnitIsDeadOrGhost("player") then
    return false, "Not while you're dead."
  elseif Fighting() then
    return false, "Not while you fight."
  elseif not byHand and Blocked() then
    return false, "One moment."
  end

  local wait = byHand and 0 or max(soldAt + AGAIN, (Suite("SoldAt") or -99) + APART) - GetTime()

  if wait > 0 then
    TP.AutoSoon(wait)
    return false, "One moment."
  end

  local list, dust, stays = {}, {}, {}
  local ids, known, go, twins = {}, {}, {}, {}

  if byHand or TP.opt.autosell then
    list, dust, stays = TP.AutoFind()
  end

  -- This vendor sells by the number of an item. So when one of them stays, the others like it wait for a vendor with a window, who takes single ones.
  for _, others in ipairs({ dust, stays }) do
    for _, one in ipairs(others) do
      twins[one.id] = true
    end
  end

  local function Add(one)
    if not twins[one.id] and (byHand or (refused[one.base] or 0) < TRIES) then
      go[#go + 1] = one

      if not known[one.id] then
        known[one.id] = true
        ids[#ids + 1] = one.id
      end
    end
  end

  for _, one in ipairs(list) do
    Add(one)
  end

  -- and what only sells for next to nothing. A click on the page Auto-sell list doesn't mean those.
  local cheap, others = TP.CheapFind()

  for _, one in ipairs(byHand and {} or cheap) do
    if not others[one.id] then
      Add(one)
    end
  end

  sort(ids)

  if #go == 0 and #list > 0 and next(twins) then
    return false, "One like it stays with you, and this vendor would take both. The next one with a window takes only the right one."
  elseif #go == 0 or not TP.SellIds(ids) then
    return false, "Nothing to sell."
  end

  local fought = UnitAffectingCombat("player") and true or false

  soldAt = GetTime()

  for _, one in ipairs(go) do
    going[#going + 1] = one
  end

  TP.After(ANSWER, function()
    local gone = 0

    Look()

    for _, one in ipairs(go) do
      if one.gone then
        gone = gone + 1
        refused[one.base] = nil
        told[#told + 1] = one
      elseif not fought or fights.yes then
        refused[one.base] = (refused[one.base] or 0) + 1
      end

      one.done = true
    end

    for index = #going, 1, -1 do
      if going[index].done then
        table.remove(going, index)
      end
    end

    if fought and gone > 0 then
      fights.yes, fights.no = true, 0
    elseif fought and not fights.yes then
      fights.no = fights.no + 1

      if fights.no == REFUSALS then
        fights.off = true
        TP.Say("The server doesn't buy anything during a fight, so your auto-sell list waits until it's over.")
      end
    end

    TellAll()
    TP.Turn()
  end)

  return true
end

-- a moment later, when the rest of the loot is there, too. seconds: not before that
function TP.AutoSoon(seconds)
  if waits or not TP.opt or not TP.realm or (not TP.opt.autosell or next(List()) == nil) and TP.CheapLimit() <= 0 then
    return
  end

  waits = true
  TP.After(max(SETTLED, seconds or 0), function()
    waits = false

    if not Blocked() and TP.Owns("vendor") and not Fighting() then
      TP.AutoSell()
    end
  end)
end

TP.On("PLAYER_REGEN_ENABLED", function()
  TP.AutoSoon()
  TP.After(0.5, TellAll)
end)
TP.On("BAG_UPDATE", function()
  if going[1] then
    Look()
  end

  TP.AutoSoon()
end)
-- a trip closes all windows
TP.On("PLAYER_ENTERING_WORLD", function()
  for name in pairs(open) do
    open[name] = nil
  end
end)
