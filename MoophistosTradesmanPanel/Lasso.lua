-- The lasso: lies in wait at the auction house for tomes that you want, and for things that your quests need. Each one has the most gold
-- that you'd pay for it. As long as the panel is open at the auction house, this looks for them again and again. When something costs that
-- much or less, it rings and shows its catch in the window of Purchase.lua, ready to be bought with one click. The click has to be yours,
-- because the game takes no purchase from an addon alone. A tome is bought once, then its lasso is off. Quest items come one after the
-- other until nothing is missing.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local REST = 12                         -- seconds between two rounds
local STEP = 0.4                        -- and between two searches
local MANY = 25                         -- purchases of one thing in one round
local GOLD = 10000

local round                             -- the one that's going on. Another table: another round, and the old one stops.
local lookedAt                          -- when the last one ended
local told = {}                         -- item -> the price that there wasn't enough gold for

function TP.Lasso(item)
  return TP.me.lasso[item]
end

-- the one for a quest item: { most: copper for one, want: how many to buy, got: how many it has bought }
function TP.WareLasso(name)
  return TP.me.wares[name]
end

-- is it looking right now, and when was the last time?
function TP.Lassos()
  return round ~= nil, lookedAt
end

-- a price that's easy to remember, in whole gold
local function Round(copper)
  local gold = copper / GOLD
  local step = gold >= 1000 and 50 or gold >= 100 and 10 or gold >= 50 and 5 or 1

  return max(1, floor(gold / step) * step) * GOLD
end

-- What tomes like this one cost, for one that was never for sale: the middle price of those that have the same quality and are just as
-- easy to get
local likes, likeTurn = {}, nil         -- item -> that price, or false

local function Similar(item, kind)
  if likeTurn ~= TP.turn then
    likes, likeTurn = {}, TP.turn
  elseif likes[item] ~= nil then
    return likes[item] or nil
  end

  local tome, prices = TP.Tome(item), {}

  for _, other in ipairs(tome and TP.Tomes() or {}) do
    local known = TP.Price(tostring(other.item))

    if known and known.usual and other.quality == tome.quality and TP.Worth(other.item) == kind then
      prices[#prices + 1] = known.usual
    end
  end

  table.sort(prices)
  likes[item] = #prices > 2 and prices[floor(#prices / 2) + 1] or false

  return likes[item] or nil
end

-- the words that explain a lasso, wherever there is one
TP.LASSO = "A lasso lies in wait for you. You say what you'd pay at the most, and as long as this panel is open at the auction house, it looks "
  .. "again and again. When something costs your Max price or less, it rings and holds it ready: one click, and it's yours. That click has to "
  .. "come from you, the game doesn't let an addon buy alone.\n\nThe gray numbers are my suggestions. Click one and type your own.\n\n"

-- A good price to wait for: a fifth below what the tome usually costs. Even if you'd sell it again, the auction house's fee wouldn't make you
-- lose gold. When it's worth far more to those who want it for a build, somebody gives it away now and then, but not when you need it, so then
-- it's half of what it's worth. When its boss drops it nearly every time, it's never worth more than going there. Returns the price and why, or
-- nil when nobody knows one.
function TP.LassoPrice(item)
  local known = TP.Price(tostring(item))
  local usual = known and known.usual or TP.Value(tostring(item))
  local worth, wanted = TP.TomeWorth(item)
  local kind, drop = TP.Worth(item)
  local most = (kind == "easy" or kind == "soon") and select(2, TP.Effort(drop)) or nil
  local copper, why

  if worth and worth > (usual or 0) * 2 then
    copper, why = worth * 0.5, TP.WantedWords(wanted)
  elseif usual then
    copper, why = usual * 0.8, format(known and known.sure and "it's usually %s" or "the last price was %s", TP.Coins(usual))
  elseif worth then
    copper, why = 10 * GOLD, TP.WantedWords(wanted)
  else
    copper, why = (Similar(item, kind) or 0) * 0.8, "like similar tomes"
  end

  if copper == 0 then
    return nil
  elseif most and copper > most then
    return Round(most), kind == "soon" and "soon a boss drops it" or format("%s gets it, too", TP.Runs(drop))
  end

  return Round(copper), why
end

-- can it look right now? In the game's own window it would take away the list that somebody is reading.
local function Ready()
  return TP.AtAuction() and TP.Visible() and (next(TP.me.lasso) ~= nil or next(TP.me.wares) ~= nil)
end

-- what a round looks for: { name: to search for, key: which item, item: a tome, ware: a quest item }
local function Jobs()
  local jobs = {}

  for item in pairs(TP.me.lasso) do
    local tome = TP.Tome(item)

    jobs[#jobs + 1] = { name = GetItemInfo(item) or tome and tome.name or "?", key = tostring(item), item = item }
  end

  for name in pairs(TP.me.wares) do
    jobs[#jobs + 1] = { name = name, ware = name }
  end

  table.sort(jobs, function(a, b)
    if (a.item == nil) ~= (b.item == nil) then
      return a.item ~= nil
    end

    return a.name < b.name
  end)

  return jobs
end

-- how many pieces of a quest item it may still buy: no more than you've said, and no more than the quests want. For a material: as long as something in
-- the queue on the page Professions needs it.
local function Left(name)
  local ware = TP.me.wares[name]
  local own

  if ware.refine then
    return ware.want - ware.got         -- see Refine.lua
  elseif ware.craft then
    return TP.QueueWants(name) and ware.want - ware.got or 0
  end

  local items, folded = TP.QuestItems(true)
  local missing = folded and ware.want or 0

  for _, item in ipairs(items) do
    if item.name == name then
      missing, own = item.missing, item
    end
  end

  return min(ware.want - ware.got, missing), own
end

-- A no counts for everything that isn't cheaper. Otherwise the next seller would ring right away, and then the one after that.
local function Refused(job, row)
  for _, no in ipairs(TP.me.noes[job.item or job.ware] or {}) do
    if row.unit >= no.unit and row.buyout >= no.buyout then
      return true
    end
  end

  return false
end

-- the lowest price for one that you've said no to, or nil. id: the item of a tome, or the name of a quest item
function TP.LassoNo(id)
  local low

  for _, no in ipairs(TP.me.noes[id] or {}) do
    low = min(low or no.unit, no.unit)
  end

  return low
end

-- the cheapest auction that fits, or nil
local function Pick(job, rows)
  local most, left, item
  local ware = job.ware and TP.me.wares[job.ware]

  if job.item then
    most, left = TP.me.lasso[job.item], 1
  elseif ware then
    most = ware.most
    left, item = Left(job.ware)
  end

  local function Fits(row)
    return not row.mine and not Refused(job, row) and (job.item or row.name == job.ware)
  end

  -- A bigger stack is fine, as long as all of it costs no more than the missing pieces may. For the last ones what was saved with the others counts, too, or they would never come.
  local function Pays(row)
    return row.buyout <= most * min(row.count, left) or ware and row.unit <= most and (ware.paid or 0) + row.buyout <= most * ware.want
  end

  -- For a contract only whole turn-ins count: with 8 of 10 it waits until the other two are there, too. All that fits is added up before anything gets bought.
  if ware and item and item.contract and TP.opt.wholeonly and left > 0 then
    local there, after = 0, nil

    for _, row in ipairs(rows) do
      if Fits(row) and Pays(row) then
        there = there + row.count
      end
    end

    local whole

    whole, after = TP.WholeTurns(item, there)
    ware.short = whole == 0 and there > 0 and after and { there = there, need = after } or nil
    left = min(left, whole)
  end

  for _, row in ipairs(most and left > 0 and rows or {}) do
    if Fits(row) and Pays(row) then
      return row
    end
  end
end

-- one more word about a quest item, after all that was bought of it in this round
local function Report(job)
  local ware = TP.me.wares[job.ware]

  if job.bought then
    TP.Say("Lasso: caught %d %s for %s. %s", job.bought, job.link, TP.Money(job.paid), ware and ware.got < ware.want
      and format("%d to go.", ware.want - ware.got) or "That's all, they come by mail.")
    TP.Tell(format("Caught %d %s for %s.", job.bought, job.link, TP.Money(job.paid)))
  end

  if ware and ware.got >= ware.want then
    TP.me.wares[job.ware] = nil
    TP.Turn()
  end
end

-- What happens after your answer, see TP.Purchase. A catch that got away is told in chat, because perhaps nobody was looking.
local function After(job, row, ok, why, late)
  if ok then
    PlaySound("LOOTWINDOWCOINSOUND")
    TP.Cheer(format("Caught %s for %s!", row.name, TP.Coins(row.buyout)))
  end

  if late then
    -- Perhaps it's yours, perhaps not. A second one would be worse than none.
    TP.Say("Lasso: you've bought %s for %s, but the server didn't say whether it worked. Look into your mailbox. This lasso is off now.",
      row.link, TP.Money(row.buyout))
  elseif ok and job.item then
    TP.Say("Lasso: caught %s for %s! It comes by mail.", row.link, TP.Money(row.buyout))
    TP.Tell(format("Caught %s for %s! It comes by mail.", row.link, TP.Money(row.buyout)))
  elseif not ok and not why then
    local id, noes = job.item or job.ware, TP.me.noes

    noes[id] = noes[id] or {}
    table.insert(noes[id], { unit = row.unit, buyout = row.buyout })
    TP.Tell("OK, not this one. The lasso stays out, but it only rings again for a better price.")
  elseif not ok and why ~= "" then
    TP.Say("Lasso: %s for %s got away. %s", row.link, TP.Money(row.buyout), why)
  end

  if job.item and (ok or late) then
    TP.me.lasso[job.item] = nil
    TP.LassoPeer(job.item)
  elseif job.ware and late then
    TP.me.wares[job.ware] = nil
  elseif job.ware and ok then
    local ware = TP.me.wares[job.ware]

    job.link, job.bought, job.paid = row.link, (job.bought or 0) + row.count, (job.paid or 0) + row.buyout

    if ware then
      ware.got, ware.paid = ware.got + row.count, (ware.paid or 0) + row.buyout
    end
  end

  TP.Turn()
end

-- how many there are, for tomes and quest items together
function TP.CountLassos()
  local count = 0

  for _, list in ipairs({ TP.me.lasso, TP.me.wares }) do
    for _ in pairs(list) do
      count = count + 1
    end
  end

  return count
end

-- the way out for somebody who has had enough of a lasso, or of all of them
local function Cancel(job, all)
  if not all then
    if job.item then
      TP.SetLasso(job.item, nil, true)
    else
      TP.SetWare(job.ware, nil)
    end

    return TP.Tell(format("The lasso for %s is off.", job.name))
  end

  local names, count = {}, TP.CountLassos()

  for _, one in ipairs(Jobs()) do
    names[#names + 1] = #names < 6 and one.name or nil
  end

  TP.UI.Ask({ "lassos", format("Cancel all %d lassos?", count) }, format("%s%s.\n\nTheir prices are gone then, too.", table.concat(names, ", "),
    count > #names and format(" and %d more", count - #names) or ""), "Cancel them", TP.CancelLassos, "Keep them")
end

-- Rings, and shows one auction. done(another): another: look for more of it right away
local function Catch(job, row, done)
  local id = job.item or job.ware

  if not TP.CanPay(row.buyout) then
    if told[id] ~= row.buyout then
      told[id] = row.buyout
      TP.Say("Lasso: %s is up for %s. %s", row.link, TP.Money(row.buyout), TP.Short(row.buyout))
    end

    return done(false)
  elseif TP.Bidding() or TP.Posting() then
    return done(false)                  -- in the next round it's still there, or somebody else has it
  end

  local ware = job.ware and TP.me.wares[job.ware]

  if not TP.Purchase({
    row = row, loud = true, stay = job.ware ~= nil, most = ware and max(row.buyout, ware.most * Left(job.ware)) or nil,
    title = "The lasso has caught something!", no = "Not this one",
    note = ware and format("For your quests. %d still missing, and your price goes up to %s for one.", Left(job.ware), TP.Coins(ware.most))
      or job.item and format("Your price for this tome goes up to %s.", TP.Coins(TP.me.lasso[job.item])),
    cancel = function(all) Cancel(job, all) end,
    done = function(ok, why, late)
      After(job, row, ok, why, late)
      done(not late and (ok and job.ware ~= nil or not ok and not why))
    end,
  }) then
    done(false)
  end
end

local function Look(this)
  local jobs, at, times = Jobs(), 1, 0
  local One

  local function Next()
    if jobs[at].ware then
      Report(jobs[at])
      TP.PurchaseEnds()
    end

    at, times = at + 1, 0
    TP.After(STEP, One)
  end

  function One()
    local job = jobs[at]

    if this ~= round then
      return
    elseif not Ready() then
      round = nil
      return TP.Changed()
    elseif not job then
      lookedAt = GetTime()
      TP.After(REST, function()
        if this == round then
          Look(this)
        end
      end)

      return TP.Changed()
    elseif job.item and not TP.me.lasso[job.item] or job.ware and not TP.me.wares[job.ware] then
      return Next()                     -- taken off in the meantime
    elseif job.ware and TP.Basket.Busy() then
      return Next()                     -- all of them are about to be bought with one click
    elseif job.ware and Left(job.ware) <= 0 then
      TP.me.wares[job.ware] = nil       -- the quest has everything, or it's gone
      TP.Turn()
      return Next()
    end

    TP.FindAuctions(job.name, job.key, function(rows, why)
      local row = not why and this == round and Pick(job, rows)

      if not row then
        return Next()
      end

      Catch(job, row, function(another)
        times = times + 1

        if another and times < MANY and (job.item and TP.me.lasso[job.item] or TP.me.wares[job.ware] and Left(job.ware) > 0) then
          return TP.After(0.1, One)
        end

        Next()
      end)
    end, nil, true)
  end

  One()
end

-- starts looking, unless it's at it already or can't
function TP.LassoGo()
  if not round and TP.me and Ready() then
    round = {}

    local this = round

    TP.After(1, function()
      if this == round then
        Look(this)
      end
    end)
  end
end

local function Again()
  round = nil                           -- a new round starts with it right away
  TP.DropCatch()
  TP.Turn()
  TP.LassoGo()
end

-- copper: the most to pay for it, nil takes the lasso off. A tome with a lasso is on the wishlist, too.
function TP.SetLasso(item, copper, wish)
  if copper and not wish then
    TP.Wish(item, true)
  end

  TP.me.lasso[item], told[item], TP.me.noes[item] = copper, nil, nil

  TP.LassoPeer(item, copper)
  Again()
end

-- copper: the most to pay for one piece, nil takes it off. want: how many. craft: it's a material for the queue on the page Professions, not for a quest
function TP.SetWare(name, copper, want, craft, refine)
  TP.me.wares[name], told[name], TP.me.noes[name] = copper and { most = copper, want = want, got = 0, craft = craft, refine = refine } or nil, nil, nil
  Again()
end

-- all of them off, those for tomes and those for quest items
function TP.CancelLassos()
  for _, list in ipairs({ TP.me.lasso, TP.me.wares }) do
    for id in pairs(list) do
      list[id], told[id], TP.me.noes[id] = nil, nil, nil

      if type(id) == "number" then
        TP.LassoPeer(id)
      end
    end
  end

  Again()
  TP.Tell("All lassos are off.")
end

TP.On("AUCTION_HOUSE_CLOSED", function()
  round = nil
end)
