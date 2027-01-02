-- Vendor or auction house? And what in your bags is only in the way: gray things, tomes that you know and that bring little, everything
-- else that a vendor pays more for, and items of old quests. It only ever suggests. What happens is up to you, item by item.

local _, TP = ...

local max = math.max
local format = string.format

local OLD = 7 * 86400                   -- a price from longer ago isn't good enough to tick something right away
local PAUSE = 0.18                      -- seconds between two items at the vendor

local atVendor = false
local selling, posting
local clicks = false                    -- does the game want a click for each auction?
local PATIENT = 45                      -- seconds until nobody seems to click any more

-- is a vendor's window open? Without one, using an item would really use it.
function TP.AtVendor()
  return atVendor and MerchantFrame and MerchantFrame:IsShown() and true or false
end

-- Where does one piece of it bring more? Returns "auction", "vendor" or nil if that can't be told, what you'd have more there, a line
-- that says why, and when the price was seen. The auction house has to bring more than the vendor even after its fee, and enough that
-- it's worth the deposit, which is lost when nobody buys. price: another one than the lowest that was seen. pieces: how many of them
-- the line talks about.
function TP.Where(key, bound, price, hours, pieces)
  local link = TP.Link(key)
  local vendor, _, _, quality = TP.Vendor(link), GetItemInfo(link)
  local when

  pieces = pieces or 1

  if bound then
    return vendor > 0 and "vendor" or nil, vendor, vendor > 0 and "It's soulbound, so only a vendor takes it."
      or "It's soulbound, and no vendor wants it."
  elseif quality == 0 and not TP.Affix(key) then
    return vendor > 0 and "vendor" or nil, vendor, vendor > 0 and "Nobody buys gray things, but a vendor does."
      or "Gray, and not even a vendor wants it."
  elseif not price then
    price, when = TP.Fair(key)
  end

  if not price then
    return nil, 0, TP.CheckedAt(key) > 0 and "Nobody sells one right now, so I can't say what it's worth."
      or "I don't know its price yet. Look it up at the auction house."
  end

  local net = TP.Net(price)
  local more, risk = net - vendor, TP.DepositFor(vendor, hours)
  local id = TP.Id(key)

  if vendor == 0 then
    return "auction", net, "No vendor pays for it.", when
  elseif more <= 0 then
    return "vendor", -more, format("The auction house only leaves you %s after its fee, a vendor pays %s.", TP.Money(net * pieces),
      TP.Money(vendor * pieces)), when
  elseif more < risk then
    return "vendor", 0, format("The auction house brings just %s more. If nobody buys it, the deposit of %s is gone.",
      TP.Money(more * pieces), TP.Money(risk * pieces)), when
  elseif TP.Tome(id) and net < TP.opt.tomes * 10000 and TP.Has(id) and not TP.Learner(id) then
    return "vendor", 0, format("You know this tome, and it only brings %s. Your limit for an auction is %s gold.", TP.Money(net * pieces),
      TP.Number(TP.opt.tomes)), when
  end

  return "auction", more, format("That's %s more than from a vendor, after the fee of %d%%.", TP.Money(more * pieces),
    TP.Cut() * 100 + 0.5), when
end

-- Is a quest in the log that asks for it? Below a headline that's folded up the game lists nothing, so then nobody knows, and nothing is thrown away.
local function Wanted(name)
  for quest = 1, (GetNumQuestLogEntries()) do
    local _, _, _, _, header, closed = GetQuestLogTitle(quest)

    if header and closed then
      return true
    end

    for index = 1, GetNumQuestLeaderBoards(quest) or 0 do
      local text = GetQuestLogLeaderBoard(index, quest)

      if text and string.find(text, name, 1, true) then
        return true
      end
    end
  end

  return false
end

-- how old a price is, if that matters
local function Age(when)
  return not when and ", says another addon" or time() - when >= OLD and ", " .. TP.Ago(when) or ""
end

-- What to do with an item: "vendor", "post" or "delete", why, whether that's clear enough to be ticked right away, and whether it goes because it's worth next to nothing (Cheap.lua). nil: keep it.
local function Verdict(bag, slot, link, key, count)
  local id = TP.Id(key)
  local name, _, quality = GetItemInfo(link)
  local vendor = TP.Vendor(link)
  local worth = name and TP.CheapAt(bag, slot)

  if worth then
    return "vendor", TP.CheapWords(worth), true, true
  elseif not name or TP.Protected(id) or TP.GoodFor(link) then  -- what somebody has paid DP for is never rubbish
    return nil
  elseif quality == 0 and not TP.Affix(key) then       -- a V can be worth a lot, even on something gray
    if vendor > 0 then
      return "vendor", "Gray, nobody needs it.", true
    end

    return nil
  end

  local tome = TP.Tome(id)

  if tome then
    if not TP.Knows(id) then
      return nil
    end

    local _, others = TP.WhoKnows(id)

    if TP.opt.spare and others[1] then
      return nil
    end

    local price, when, _, wanted = TP.Fair(key)
    local net = price and TP.Net(price)
    local fresh = when and time() - when < OLD or false

    if price and wanted and (net >= TP.opt.tomes * 10000 or vendor == 0) then
      return "post", format("You know this tome. %d of %d builds want it, so ask for %s.", wanted.count, wanted.of, TP.Money(price)), true
    elseif not price then
      return "post", "You know this tome. I don't know its price yet.", false
    elseif net >= TP.opt.tomes * 10000 or vendor == 0 then
      return "post", format("You know this tome. It brings %s%s.", TP.Money(net), Age(when)), fresh
    end

    return "vendor", format("You know this tome, and it only brings %s%s.", TP.Money(net), Age(when)), fresh
  end

  if TP.IsOldQuestItem(id) then
    if UnitLevel("player") >= 80 and not Wanted(name) then
      return "delete", "For a quest below level 80 that you don't have.", false
    end

    return nil
  end

  -- Everything else that the page Sell would give to a vendor. It could be something that you still need, so it isn't ticked.
  local look = TP.Look(bag, slot)

  if not look.bound and not look.quest and not look.conjured and TP.Where(key) == "vendor" then
    local price, when = TP.Fair(key)
    local more = TP.Net(price) - vendor

    return "vendor", format(more > 0 and "Just %s more at the auction house, if it sells%s." or "Only %s at the auction house after the fee%s.",
      TP.Money((more > 0 and more or TP.Net(price)) * count), Age(when)), false
  end
end

-- The list: { bag, slot, link, key, name, count, texture, quality, what, why, value, tick }. What you have decided before counts.
function TP.Suggest()
  local list = {}

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)
    local choice = TP.Choice(key)

    if locked or choice == "keep" then
      return
    end

    local what, why, tick, cheap = Verdict(bag, slot, link, key, count)

    if what then
      local name, _, quality, _, _, _, _, _, _, texture = GetItemInfo(link)
      local value = what == "vendor" and TP.Vendor(link) * count or what == "post" and TP.Net(TP.Fair(key) or 0) * count or 0

      list[#list + 1] = { bag = bag, slot = slot, link = link, key = key, name = name, count = count, texture = texture, quality = quality,
        what = what, why = why, value = value, tick = tick, cheap = cheap }
    end
  end)

  local order = { post = 1, vendor = 2, delete = 3 }

  table.sort(list, function(a, b)
    if a.what ~= b.what then
      return order[a.what] < order[b.what]
    elseif a.value ~= b.value then
      return a.value > b.value
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.bag * 100 + a.slot < b.bag * 100 + b.slot
  end)

  return list
end

-- Why something is on Ebonhold's list of what's never sold: the reason that Bull Necessities by Moophisto has put it there for, "yours" when it's there because it came by mail or from a vendor (Why.lua),
-- "protected" when you've done that yourself with an alt-click, or nil
function TP.Guard(id)
  if not TP.Protected(id) then
    return nil
  elseif type(TP.me.marks) == "table" and TP.me.marks[id] then
    return "yours"
  end

  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.Saves) == "function" and suite.Saves(id) or "protected"
end

-- These reasons only speak against a vendor. For the auction house they're just the right things: it brings more there, somebody else can still wear it, or contracts are known to ask for it.
local GOES = { auction = true, boe = true, board = true, new = true, yours = true }

-- What you've decided about a thing: "keep", "free" (you've let go of something that would be kept by itself), or nil. One with a V is a thing of its own.
function TP.Choice(key)
  return TP.lists.choice[key] or TP.lists.choice[TP.Id(key)]
end

-- Something that you want to keep: "kept" (a right-click on the pages My bags or Clean up), "protected" (an alt-click for Ebonhold's own scrap button), "own", "better", "affix" or "dust" (Bull Necessities
-- by Moophisto saves it from the vendor for that), "wish" (a tome from your wishlist), "build" (it has a V that your build is missing), or nil
function TP.Kept(key)
  local id, choice = TP.Id(key), TP.Choice(key)

  if choice then
    return choice == "keep" and "kept" or nil
  end

  local guard = TP.Guard(id)

  return guard and not GOES[guard] and guard or TP.IsWished(id) and "wish" or TP.BuildWants(key) == "new" and "build" or nil
end

-- never suggest this one again, or do so again
function TP.KeepItem(id, on)
  TP.lists.choice[id] = on and "keep" or nil

  -- what one wants to keep from now on doesn't go anyway
  if on then
    TP.lists.anyway[TP.AutoBase(id)] = nil
  end

  TP.Turn()
end

-- Lets go of something, whatever it's kept for: it counts like everything else from now on. A vendor still doesn't get it by itself when it brings more at the auction house.
function TP.LetGo(key)
  local id = TP.Id(key)

  TP.lists.choice[id], TP.lists.choice[key] = nil, nil
  MooYours.LetGo(id)

  if TP.Kept(key) or TP.Learner(id) then
    TP.lists.choice[tonumber(key) or key] = "free"
  end

  TP.Turn()
end

-- how many you keep yourself, and how many you've let go of
function TP.Choices()
  local kept, free = 0, 0

  for _, choice in pairs(TP.lists.choice) do
    kept, free = kept + (choice == "keep" and 1 or 0), free + (choice == "free" and 1 or 0)
  end

  return kept, free
end

-- Does it bring so much more at the auction house that no vendor should ever get it by itself? Twice as much of nearly nothing is still nothing, so for a small difference it has to be a lot more, and for a big
-- one a bit is enough. count: how many of them there are. instead: what else it would bring, when that's more than the vendor pays.
local SOME, MUCH, TIMES = 200000, 500000, 3

function TP.Dear(link, count, instead)
  local price = TP.Fair(TP.Key(link))
  local vendor = math.max(TP.Vendor(link), instead or 0)
  local net = price and TP.Net(price) or 0
  local more = (net - vendor) * (count or 1)

  return price ~= nil and (more >= SOME and net > TIMES * vendor or more >= MUCH and TP.Pays(price, vendor))
end

-- is it still there?
local function There(item)
  local link = GetContainerItemLink(item.bag, item.slot)
  local _, count, locked = GetContainerItemInfo(item.bag, item.slot)

  return link == item.link and count == item.count and not locked
end

-- Sells items to the vendor, one after the other. done(number, copper)
function TP.SellItems(list, done)
  if not TP.AtVendor() then
    return false, "Open a vendor first."
  elseif selling then
    return false, "I'm already at it."
  end

  local at, sold, before = 0, 0, GetMoney()

  selling = { all = #list, sold = 0 }

  local function Stop()
    selling = nil
    -- the money comes a moment after the last item
    TP.After(0.6, function()
      if done then
        done(sold, max(0, GetMoney() - before))
      end

      TP.Changed()
    end)
  end

  local function One()
    at = at + 1

    local item = list[at]

    if not item or not TP.AtVendor() then
      return Stop()
    end

    -- using an item at a vendor sells it. Without a price it would really be used, so those are left alone.
    if There(item) and TP.Vendor(item.link) > 0 then
      UseContainerItem(item.bag, item.slot)
      sold = sold + 1
      selling.sold = sold
    end

    TP.Changed()
    TP.After(PAUSE, One)
  end

  One()

  return true
end

function TP.Selling()
  return selling
end

-- in what sizes something goes up for sale: { { pieces in each, how many of those }, ... }, see Asks.lua
local function Sizes(item, count)
  -- The game can't tell apart several of the same thing with different endings, so those go up one at a time
  if item.mixed or TP.Id(item.key) ~= tonumber(item.key) then
    local sizes = {}

    for index = 1, count do
      sizes[index] = { 1, 1 }
    end

    return sizes
  end

  return TP.SizesOf(item, count)
end

-- Is it a bad moment to take something out of the bags? Then a line that says why, or nil. Whatever is held at the mouse would fall down, and a spell that waits for its target would hit the thing itself.
function TP.HandsFull()
  if UnitIsDeadOrGhost("player") then
    return "Goes on when you're alive again"
  elseif SpellIsTargeting and SpellIsTargeting() then
    return "Waits for your spell"
  elseif TP.InBackground() and GetCursorInfo() then
    return "Waits for your mouse"
  elseif TradeFrame and TradeFrame:IsShown() then
    return "Waits for your trade"
  end
end

-- Posts items at the auction house, one after the other: looks up the price of each, and leaves out what a vendor pays more for.
-- done(number of auctions, copper that they bring when all of them sell, lines about those that stay, why it has stopped before the end)
-- ticked: these are the ones with a tick on the page Sell. They go up in stacks, each has the count that may go, and what has to be in it for you is the number on that page. All others are tomes
-- that you know, and nobody needs two of the same one, so they go up one by one.
-- When the game only lets an auction through right after a click, TP.PostingAll().wait is the function that goes on with the next one, and the button of the page has to call it.
function TP.PostItems(list, done, ticked)
  if not TP.AtAuction() then
    return false, "Open the auction house first."
  elseif posting then
    return false, "I'm already at it."
  end

  local keys, all, at, up, sum, stay = {}, {}, 0, 0, 0, {}

  -- each kind once, with all of its pieces
  for _, item in ipairs(list) do
    if not all[item.key] then
      all[item.key] = item
      keys[#keys + 1] = item.key
    end
  end

  posting = { all = #keys, at = 0 }

  local function Next(why)
    at = at + 1
    posting.at = at

    local item = all[keys[at]]

    why = why or posting.stop and "Stopped." or item and not TP.AtAuction() and "The auction house is closed, so the rest is still in your bags." or nil

    if not item or why then
      posting = nil
      TP.Turn()

      return done(up, sum, stay, why)
    end

    posting.name = item.name
    TP.Changed()

    TP.Market(item.key, function(rows, why, basis)
      local unit = not why and TP.Advice(rows, basis)
      local count = TP.CountItem(item.key)
      local where, _, reason

      count = ticked and math.min(count, item.count) or count

      if unit then
        local usual = TP.TooCheap(basis or item.key, unit, #rows)

        if not ticked then
          where, _, reason = TP.Where(item.key, false, unit)
        elseif not TP.Pays(unit, TP.Vendor(item.link)) then
          where, reason = "vendor", TP.PaysWords(unit, TP.Vendor(item.link))
        end

        if usual then
          why = format("It usually costs %s, and right now only %s. Post it on the page Sell if you still want to.", TP.Money(usual), TP.Money(unit))
        end
      end

      if why or not unit or where == "vendor" or count < 1 then
        stay[#stay + 1] = format("%s: %s", item.link, why or not unit and (TP.Affix(item.key) and "Nobody sells this V right now, so it needs a price of your own."
          or "Nobody sells one, so I don't know a good price.") or count < 1 and "It isn't in your bags any more." or reason)

        return TP.After(0.1, Next)
      end

      local sizes, turn = ticked and Sizes(item, count) or { { 1, count } }, 0

      local function One(clicked)
        local size = sizes[turn + 1]

        if not size or posting.stop or not TP.AtAuction() then
          return TP.After(0.3, Next)
        elseif TP.HandsFull() then
          return TP.After(0.4, function() One(clicked) end)
        elseif clicks and not clicked then
          local mine = posting

          local function Go()
            mine.wait = nil
            One(true)
          end

          mine.wait = Go
          TP.Changed()

          return TP.After(PATIENT, function()
            if posting == mine and mine.wait == Go then
              mine.stop = true
              Go()
            end
          end)
        end

        turn = turn + 1

        TP.Post({ key = item.key, stack = size[1], stacks = size[2], unit = unit, hours = TP.opt.hours }, function(number, problem)
          up, sum = up + number, sum + TP.Net(unit) * number * size[1]

          if number > 0 then
            TP.TickDone(item.key)
          end

          if not problem then
            return TP.After(0.2, One)
          elseif problem == TP.WANTS_CLICK and not clicked then
            clicks, turn = true, turn - 1

            return One()
          end

          stay[#stay + 1] = format("%s: %s", item.link, problem)
          -- without gold for the deposit the others don't go up either
          TP.After(0.3, function() Next(ticked and problem == ERR_NOT_ENOUGH_MONEY and "You don't have enough gold for the deposit." or nil) end)
        end)
      end

      One()
    end, true)
  end

  Next()

  return true
end

function TP.PostingAll()
  return posting
end

-- the one that's just going up still does, and no other one after it
function TP.StopPosting()
  if posting then
    posting.stop = true

    if posting.wait then
      posting.wait()
    end

    TP.Changed()
  end
end

TP.On("AUCTION_HOUSE_CLOSED", function()
  if posting and posting.wait then
    TP.After(0, posting.wait)
  end
end)

-- Throws items away for good. The window asks first, with their names. Returns how many are gone.
function TP.DeleteItems(list)
  local gone = 0

  if CursorHasItem() then
    ClearCursor()
  end

  for _, item in ipairs(list) do
    if item.what == "delete" and There(item) and TP.IsOldQuestItem(TP.Id(item.key)) then
      PickupContainerItem(item.bag, item.slot)

      local kind, _, link = GetCursorInfo()

      if kind == "item" and TP.Key(link) == item.key then
        DeleteCursorItem()
        gone = gone + 1
      else
        ClearCursor()
      end
    end
  end

  TP.Changed()

  return gone
end

-- At a vendor, without a click: what's on the auto-sell list, gray items, known tomes that aren't worth an auction, and what sells for next to nothing, if you want that
local function SellJunk()
  local list, seen = TP.opt.autosell and TP.AutoFind() or {}, {}

  for _, item in ipairs(list) do
    seen[item.bag * 100 + item.slot] = true
  end

  for _, item in ipairs(TP.Suggest()) do
    if item.what == "vendor" and item.tick and not seen[item.bag * 100 + item.slot] and (item.cheap or item.quality == 0 and TP.opt.grey or item.quality > 0 and TP.opt.junk) then
      list[#list + 1] = item
    end
  end

  if #list > 0 then
    TP.SellItems(list, function(count, copper)
      if count > 0 then
        TP.Say("Sold %s for %s.", TP.Plural(count, next(seen) and "thing" or "piece of junk", next(seen) and "things" or "pieces of junk"), TP.Money(copper))
      end
    end)
  end
end

-- With the Toolbelt's vendor: opens it and sells these items. Returns false and why not.
local wanted

TP.SellJunk = SellJunk

function TP.SellFromHere(list, done)
  if TP.AtVendor() then
    return TP.SellItems(list, done)
  end

  local ok, why = TP.OpenPart("vendor")

  wanted = ok and { at = GetTime(), list = list, done = done } or nil

  return ok, why
end

TP.On("MERCHANT_SHOW", function()
  local job = wanted

  atVendor, wanted = true, nil

  TP.After(0.3, function()
    if not TP.AtVendor() then
      return
    elseif job and GetTime() - job.at < 12 then
      TP.SellItems(job.list, job.done)
    elseif not TP.opt.ready then
      local list, worth = TP.Junk()

      -- the only question that has to be asked, and only once: may gray things be sold without a click?
      if #list > 0 then
        TP.opt.ready, TP.opt.grey = true, false
        TP.UI.Ask({ "gray", "Sell your gray things?", offer = true }, format("%s for %s. Nobody else buys them. I can do that whenever you open a vendor. Settings has a tick "
          .. "for it.", TP.Plural(#list, "thing"), TP.Money(worth)), "Yes, always", function()
            TP.opt.grey = true
            SellJunk()
          end, "No")
      elseif TP.opt.autosell or TP.CheapLimit() > 0 then
        SellJunk()
      end
    elseif TP.opt.grey or TP.opt.junk or TP.opt.autosell or TP.CheapLimit() > 0 then
      SellJunk()
    end
  end)

  TP.Changed()
end)

TP.On("MERCHANT_CLOSED", function()
  atVendor = false
  TP.Changed()
end)
