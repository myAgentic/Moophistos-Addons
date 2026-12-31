-- What sells for next to nothing. An auction for a few silver costs more clicks than it brings, so whatever goes for less than a limit of your own, 1 to 50 gold, can go to the vendor by itself. The switch is on
-- the page Sell, and it's off until you click it.
--
-- All pieces of a thing in your bags count together: 20 cloth for 80 silver each are 16 gold, and nobody wants to vendor those. It only goes by a price from the last days. What nobody has looked up stays, and so does
-- whatever is kept for a reason: your own right-click, a contract, a recipe, your build, the wishlist, what's better than your own gear, and what came by mail or from a vendor.

local _, TP = ...

local format = string.format

local FRESH = 7 * 86400                 -- a price from longer ago isn't good enough to sell something without a question
local ANSWERS = 1                       -- seconds that a list is good for

-- These only stay because they might bring more at the auction house. Here their price is known, and it's small. "new" is what the game didn't know yet, right after it was picked up.
local PAST = { auction = true, boe = true, new = true }

function TP.CheapLimit()
  return (tonumber(TP.opt and TP.opt.cheap) or 0) * 10000
end

-- What all pieces of it bring at the auction house when that's below your limit, or nil when it stays. Looks only at the kind of thing, not at the single one, see TP.CheapFind.
function TP.Cheap(key, count, link)
  local limit = TP.CheapLimit()
  local id = TP.Id(key)
  local name, _, quality = GetItemInfo(link or TP.Link(key))

  -- gray things have a switch of their own, and nobody sells them at the auction house
  if limit <= 0 or not name or quality == 0 or TP.Vendor(link or TP.Link(key)) <= 0 then
    return nil
  end

  local price, when = TP.Fair(key)
  local real = TP.Really(key)

  -- what it really sells for says more than what somebody asks
  if real and real.sure then
    price, when = real.price, time()
  end

  if not price or not when or time() - when > FRESH or price * count >= limit then
    return nil
  end

  local choice = TP.Choice(key)
  local guard = choice ~= "free" and TP.Guard(id) or nil

  -- what somebody has paid DP for is never rubbish
  if choice == "keep" or guard and not PAST[guard] or TP.InSet(id) or TP.IsNeeded(id) or TP.GoodFor(link or TP.Link(key)) then
    return nil
  elseif choice ~= "free" and (TP.IsWished(id) or TP.BuildWants(key) == "new" or TP.Learner(id) or not TP.opt.raw and TP.IsRaw(id)) then
    return nil
  end

  return price * count
end

-- The things in your bags that go: a list like that of TP.AutoFind, with worth = what all of its kind would bring at the auction house. The second one has the numbers of items of which something else stays: the
-- Toolbelt's vendor sells by the number, so he doesn't get those.
local found, others, foundAt, foundFor

function TP.CheapFind()
  local sign = format("%d/%d/%s", TP.turn, TP.CheapLimit(), tostring(TP.opt.raw))

  if found and foundFor == sign and GetTime() - foundAt < ANSWERS then
    return found, others
  end

  local counts, worths, yours = {}, {}, {}

  found, others, foundAt, foundFor = {}, {}, GetTime(), sign

  if TP.CheapLimit() <= 0 then
    return found, others
  end

  TP.EachItem(function(_, _, link, count)
    local key = TP.Key(link)

    counts[key] = (counts[key] or 0) + count
  end)

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)
    local id = TP.Id(key)

    -- what has a line on the auto-sell list goes by that one
    if worths[key] == nil then
      worths[key] = not TP.Auto(id) and TP.Cheap(key, counts[key], link) or false
    end

    local look = worths[key] and not locked and TP.Look(bag, slot)
    local free = TP.Choice(key) == "free"
    local goes = look and not look.bound and not look.quest and not look.conjured and (free or not TP.IsBetterAt(bag, slot, link))

    -- so many of them came by mail or from a vendor
    if goes and TP.opt.yours and not free then
      yours[id] = yours[id] or select(2, MooYours.Of(id)) or 0

      if yours[id] > 0 then
        goes, yours[id] = false, yours[id] - count
      end
    end

    if goes then
      local name, _, quality, level, _, _, _, _, _, texture = GetItemInfo(link)

      found[#found + 1] = { bag = bag, slot = slot, link = link, key = key, id = id, base = TP.AutoBase(id), name = name, count = count, quality = quality, level = level or 0, texture = texture,
        value = TP.Vendor(link) * count, worth = worths[key], what = "sell", cheap = true }
    else
      others[id] = true
    end
  end)

  return found, others
end

-- does the thing at this place of your bags go? Then what all of its kind bring at the auction house.
function TP.CheapAt(bag, slot)
  for _, one in ipairs((TP.CheapFind())) do
    if one.bag == bag and one.slot == slot then
      return one.worth
    end
  end
end

-- the same for a kind of thing, wherever it is in the bags
function TP.CheapKey(key)
  for _, one in ipairs((TP.CheapFind())) do
    if one.key == key then
      return one.worth
    end
  end
end

-- how many things go right now, what a vendor pays for them, and their names
function TP.CheapNews()
  local count, sum, names, seen = 0, 0, {}, {}

  for _, one in ipairs((TP.CheapFind())) do
    sum = sum + one.value

    if not seen[one.key] then
      seen[one.key] = true
      count, names[#names + 1] = count + 1, one.link
    end
  end

  return count, sum, names
end

-- why something goes, in words
function TP.CheapWords(worth)
  return format("It only sells for %s at the auction house, and you vendor everything below %d gold.", TP.Coins(worth), TP.CheapLimit() / 10000)
end
