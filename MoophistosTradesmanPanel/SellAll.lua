-- The ticks on the page Sell. Everything that has one goes up for sale in one go, each kind of thing just below the cheapest one. What doesn't bring so much more than a vendor pays never goes, 15%
-- unless you want something else. The box at the top ticks all of it. What could be worth keeping gets a tick, too: what you keep or still need, and what contracts in your quest log are waiting for. But
-- before any of that goes up there's a question, with all of it by name. What you've ticked yourself needs none, and such a tick counts once.

local _, TP = ...

local max = math.max
local format, match = string.format, string.match

-- Raw materials: what somebody first has to make something of. These kinds of trade goods, by their names and by their places in the game's own list for other languages. Bolts, bars and the like belong to the
-- same kinds, but somebody has already worked on them, so they aren't raw any more.
local RAW, PLACES = { Elemental = true, Cloth = true, Leather = true, ["Metal & Stone"] = true, Meat = true, Herb = true, Enchanting = true }, 7
local REFINED, UNCUT = {}, {}

for id in string.gmatch("2996 2997 4305 4339 14048 14342 21840 21842 21844 21845 24271 24272 41510 41511 41593 41594 41595 195007 2840 2841 3576 2842 3575 3577 3859 3860 6037 12359 12655 12360 11371 17771 23445 23446 23447 23448 "
  .. "23449 23573 35128 36916 36913 37663 41163 195001 195002 195003 195005 195009 195010 3470 3478 3486 7966 12644 15407 15409 12810 23571 23793 38425 4231 4233 4236 8172", "%d+") do
  REFINED[tonumber(id)] = true
end

for id in string.gmatch("774 818 1210 1206 1705 1529 3864 7909 7910 12361 12799 12800 12364 12363 23077 21929 23079 23107 23112 23117 23436 23437 23438 23439 23440 23441 32227 32228 32229 32230 32231 32249 25867 25868 36917 36918 "
  .. "36919 36920 36921 36922 36923 36924 36925 36926 36927 36928 36929 36930 36931 36932 36933 36934 41266 41334", "%d+") do
  UNCUT[tonumber(id)] = true
end

local goods, kinds                      -- what trade goods and their kinds are called in this language

local hands = {}                        -- what could be worth keeping and has a tick of your own: key -> true, until it's up for sale or not in your bags any more

-- Why something could be worth keeping, for a list of such things. The keys are those of TP.Kept, and two more.
TP.DOUBTS = { kept = "you keep it", protected = "on the Never list", own = "Ebonhold's own", better = "better than yours", affix = "an affix that you don't know yet", dust = "to disenchant",
  wish = "on your wishlist", build = "your build wants it", contract = "your contracts want it", learner = "a tome that isn't known yet" }

-- the same as a sentence, for its tooltip
local REASONS = { kept = "You keep this one.", protected = "You've protected it with an alt-click, for Ebonhold's own scrap button.", own = "It's one of Ebonhold's own things.", better = "It's better than what you wear.",
  affix = "You don't know its affix yet.", dust = "It waits for the disenchanter.", wish = "You still need this one yourself, it's on your wishlist.", build = "You still need this one yourself, your build wants it.",
  contract = "Your contracts and your crafting queue want all of them." }

-- Cloth, ore, herbs, hides, dust, uncut gems: nobody can turn those in, they want what's made of them. What a contract has ever asked for by name isn't raw.
function TP.IsRaw(id)
  local name, _, _, _, _, kind, sort = GetItemInfo(id)

  if UNCUT[id] then
    return true
  elseif not name or REFINED[id] or TP.IsDaily(id) or TP.realm.wants[name] or TP.MadeBy(id) then
    return false
  end

  if not goods then
    goods, kinds = type(GetAuctionItemClasses) == "function" and select(6, GetAuctionItemClasses()) or "Trade Goods", {}

    for index, one in ipairs(type(GetAuctionItemSubClasses) == "function" and { GetAuctionItemSubClasses(6) } or {}) do
      kinds[one] = index <= PLACES or nil
    end
  end

  return kind == goods and (RAW[sort] or goods ~= "Trade Goods" and kinds[sort]) and not match(name, "^Bolt of ") and not match(name, " Bar$") and true or false
end

-- Is a price good enough? What's left of it after the house's share, against what a vendor pays for the same piece.
function TP.Pays(unit, vendor)
  return vendor <= 0 or TP.Net(unit) >= vendor * (1 + TP.opt.least / 100)
end

-- the words for a price that isn't
function TP.PaysWords(unit, vendor)
  local net = TP.Net(unit)

  return format("The auction house would leave you %s for one after its fee, and a vendor pays %s. %s", TP.Coins(net), TP.Coins(vendor), net <= vendor and "So it stays." or format("That isn't %d%% more, "
    .. "so it stays.", TP.opt.least))
end

-- How it stands with something in the bags: { on = it has a tick, can = it may have one, count = how many of them go, doubt = why it could be worth keeping, a key of TP.DOUBTS, ask = the tick is from the
-- box at the top, so there's a question before it goes, note = words for its tooltip }. item: one of the list on the page Sell. needed: see TP.Needed.
function TP.Marked(item, needed)
  local id, price, vendor = TP.Id(item.key), TP.Fair(item.key), TP.Vendor(item.link)
  local free = TP.Choice(item.key) == "free"
  local stays = free and 0 or max(0, needed[id] or 0)
  local mark = { on = false, can = false, count = item.count > stays and item.count - stays or item.count }
  local learner = not free and TP.Learner(id) or nil

  if item.cheap then
    mark.note = TP.CheapWords(item.cheap) .. " So the vendor gets it."
    return mark
  elseif item.quality == 0 and not TP.Affix(item.key) then
    mark.note = "Nobody buys gray things. A vendor does."
    return mark
  elseif price and not TP.Pays(price, vendor) then
    mark.note = TP.PaysWords(price, vendor)
    return mark
  end

  local choice = TP.lists.ticks[item.key]

  -- what's better than your own gear is no doubt when you sell by hand (Moophisto's order, December 30, 2026)
  mark.can, mark.doubt = true, item.kept ~= "better" and item.kept or item.count <= stays and "contract" or learner and "learner" or nil

  -- raw materials only go when you want that, or when this one has a tick of its own
  if not mark.doubt and not free and not TP.opt.raw and TP.IsRaw(id) then
    mark.raw = true

    if choice ~= true and not hands[item.key] then
      mark.note = "Raw material, so it stays. With \"Raw materials, too\" under \"To the vendor\" below the list all of them go along, or tick only this one."
      return mark
    end
  end

  -- a no only counts for as long as there's a doubt: more than the contracts want may go again
  if choice == "doubt" then
    choice = nil

    if mark.doubt then
      choice = false
    end
  end

  if hands[item.key] then
    mark.on = true
  elseif choice ~= nil then
    mark.on = choice
  else
    mark.on = TP.opt.sellall and true or false
    mark.ask = mark.on and mark.doubt ~= nil or nil
  end

  if mark.doubt then
    local why = REASONS[mark.doubt] or format("%s this tome yet.", learner == TP.name and "You don't know" or learner .. " doesn't know")

    mark.note = why .. " " .. (mark.ask and "It has a tick like everything else, but before it goes up I ask you." or mark.on and "You've ticked it yourself, so it goes up for sale with the others, this once."
      or "You can still tick it, or let go of it with a right-click.")
  elseif not mark.on then
    mark.note = "A tick at the left, and it goes up for sale with the others."
  elseif price then
    local deposit = TP.DepositFor(vendor, TP.opt.hours)

    mark.note = format("Goes up for sale with the others, for about %s each. That leaves you %s after the fee.%s", TP.Coins(price), TP.Coins(TP.Net(price)), TP.Net(price) - vendor < deposit
      and format(" When nobody buys it, the deposit of about %s is gone.", TP.Coins(deposit)) or "")
  else
    mark.note = "Goes up for sale with the others. I look up its price right before that."
  end

  local amount = mark.on and TP.opt.byamount and TP.Amount(item.name, id)

  if amount then
    mark.note = format("%s It goes up by the %d, because that's what a call board contract asks for.", mark.note, amount)
  end

  if stays > 0 and item.count > stays then
    mark.note = format("%s %s for your contracts and your crafting queue.", mark.note, stays == 1 and "One stays" or stays .. " stay")
  end

  return mark
end

-- A tick for one thing, or none. It's remembered for the next time that you have some of it. For what could be worth keeping only "none" is.
function TP.TickSale(item, on)
  if not item.mark.can then
    return
  end

  hands[item.key] = on and item.mark.doubt and true or nil

  if item.mark.raw then
    TP.lists.ticks[item.key] = on and true or nil
  elseif item.mark.doubt and on or on == (TP.opt.sellall and true or false) then
    -- what the box at the top does anyway needs no line of its own
    TP.lists.ticks[item.key] = nil
  else
    TP.lists.ticks[item.key] = item.mark.doubt and "doubt" or on
  end

  TP.Turn()
end

-- the box at the top: everything that may go, now and from now on, or nothing
function TP.TickSales(on)
  TP.opt.sellall, hands = on, on and hands or {}
  wipe(TP.lists.ticks)
  TP.Turn()
end

-- the answer to the question before a sale. items: those that it was about. on: they go this once, or their ticks are out for good
function TP.TickDoubts(items, on)
  for _, item in ipairs(items) do
    TP.TickSale(item, on)
  end
end

-- it's up for sale, so the next one of these is a new thing
function TP.TickDone(key)
  hands[key] = nil
end

-- found: key -> what's in the bags
function TP.TicksFor(found)
  for key in pairs(hands) do
    if not found[key] then
      hands[key] = nil
    end
  end
end

-- What has a tick: the list for TP.PostItems, what all of it brings after the fee, the deposit, how many have no price yet, whether everything that may go has one, and those that there's a question about
function TP.TickedSales(items)
  local list, sum, deposit, unknown, full, doubts = {}, 0, 0, 0, true, {}

  for _, item in ipairs(items) do
    local mark = item.mark

    if mark.on then
      local price = TP.Fair(item.key)

      list[#list + 1] = { key = item.key, link = item.link, name = item.name, count = mark.count, stack = item.stack, mixed = item.mixed }
      sum = sum + (price and TP.Net(price) or 0) * mark.count
      deposit = deposit + TP.DepositFor(TP.Vendor(item.link), TP.opt.hours, mark.count)
      unknown = unknown + (price and 0 or 1)
      doubts[#doubts + 1] = mark.ask and item or nil
    elseif mark.can and not mark.raw then
      full = false
    end
  end

  return list, sum, deposit, unknown, full and #list > 0, doubts
end
