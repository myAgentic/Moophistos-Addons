-- The ticks on the page Sell. Everything that has one goes up for sale in one go, each kind of thing just below the cheapest one. Some things never go: what doesn't bring so much more than a
-- vendor pays, 10% unless you want something else, what you keep or still need yourself, and what contracts in your quest log are waiting for.

local _, TP = ...

local max = math.max
local format = string.format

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

-- How it stands with something in the bags: { on = it has a tick, can = it may have one, count = how many of them go, itself = it gets a tick from the box at the top, note = words for its
-- tooltip }. item: one of the list on the page Sell. needed: see TP.Needed.
function TP.Marked(item, needed)
  local id, price, vendor = TP.Id(item.key), TP.Fair(item.key), TP.Vendor(item.link)
  local stays = max(0, needed[id] or 0)
  local mark = { on = false, can = false, itself = false, count = max(0, item.count - stays) }

  if item.kept == "wish" or item.kept == "build" then
    mark.note = "You still need this one yourself, so it never goes with the others."
  elseif item.kept then
    mark.note = "You keep this one, so it never goes with the others."
  elseif item.quality == 0 and not TP.Affix(item.key) then
    mark.note = "Nobody buys gray things. A vendor does."
  elseif mark.count == 0 then
    mark.note = "Your contracts and your crafting queue want all of them, so they stay."
  elseif price and not TP.Pays(price, vendor) then
    mark.note = TP.PaysWords(price, vendor)
  else
    local learner, choice = TP.Learner(id), TP.realm.ticks[item.key]

    mark.can, mark.itself = true, not learner
    mark.on = choice == nil and TP.opt.sellall and not learner or choice == true

    if not mark.on then
      mark.note = learner and format("%s this tome yet, so it only goes with the others when you tick it.", learner == TP.name and "You don't know" or learner .. " doesn't know")
        or "A tick at the left, and it goes up for sale with the others."
    elseif price then
      local deposit = TP.DepositFor(vendor, TP.opt.hours)

      mark.note = format("Goes up for sale with the others, for about %s each. That leaves you %s after the fee.%s", TP.Coins(price), TP.Coins(TP.Net(price)), TP.Net(price) - vendor < deposit
        and format(" When nobody buys it, the deposit of about %s is gone.", TP.Coins(deposit)) or "")
    else
      mark.note = "Goes up for sale with the others. I look up its price right before that."
    end

    if stays > 0 then
      mark.note = format("%s %s for your contracts and your crafting queue.", mark.note, stays == 1 and "One stays" or stays .. " stay")
    end
  end

  return mark
end

-- a tick for one thing, or none. It's remembered for the next time that you have some of it.
function TP.TickSale(item, on)
  if not item.mark.can then
    return
  end

  -- what the box at the top does anyway needs no line of its own
  if on == (TP.opt.sellall and item.mark.itself) then
    TP.realm.ticks[item.key] = nil
  else
    TP.realm.ticks[item.key] = on
  end

  TP.Turn()
end

-- the box at the top: everything that may go, now and from now on, or nothing
function TP.TickSales(on)
  TP.opt.sellall, TP.realm.ticks = on, {}
  TP.Turn()
end

-- What has a tick: the list for TP.PostItems, what all of it brings after the fee, the deposit, how many have no price yet, and whether everything that may go has one
function TP.TickedSales(items)
  local list, sum, deposit, unknown, full = {}, 0, 0, 0, true

  for _, item in ipairs(items) do
    local mark = item.mark

    if mark.on then
      local price = TP.Fair(item.key)

      list[#list + 1] = { key = item.key, link = item.link, name = item.name, count = mark.count, stack = item.stack, mixed = item.mixed }
      sum = sum + (price and TP.Net(price) or 0) * mark.count
      deposit = deposit + TP.DepositFor(TP.Vendor(item.link), TP.opt.hours, mark.count)
      unknown = unknown + (price and 0 or 1)
    elseif mark.itself then
      full = false
    end
  end

  return list, sum, deposit, unknown, full and #list > 0
end
