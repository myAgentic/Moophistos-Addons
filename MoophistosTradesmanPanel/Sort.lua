-- Sort: brings order into all banks at once, whichever bag something lies in. Ore goes into a mining bag, herbs into a herb bag and so on, also when that bag is in another bank than the ore: from the
-- game's bank into the Extended bank or into Moo's Piggy Bank, and the other way round. Half-full stacks become full ones, and what's of one kind lies next to each other.
--
-- The server moves things inside of one of Ebonhold's banks, and between a bank and your bags. So what changes the bank goes through your bags, as many at a time as there's room. It's done in rounds: look
-- at everything, work out what has to move, move it, wait until all of it has arrived, and look again, until nothing is left to do. That way nothing gets lost when the server says no to something.

local _, TP = ...

local UI = TP.UI
local band = bit.band
local format, max, min = string.format, math.max, math.min

local FIRST, AWAY, INTO, SHOW = 20, 254, 255, 240       -- what the numbers mean for the server, see Storage.lua
local GOOD = 8 + 16 + 32 + 64 + 128 + 512 + 1024        -- bags for leather, inscription, herbs, enchanting, engineering, gems, mining. Not those for arrows, soul shards and keys.
local MINE = { 0, 1, 2, 3, 4 }
local BANK = { -1, 5, 6, 7, 8, 9, 10, 11 }
local STORE = { extended = 0, warband = 1 }
local STEP, CALM, PATIENCE = 0.12, 0.7, 4               -- seconds between two moves, without any news until all has arrived, and until something counts as stuck
local SPARE = 1                                         -- so many places in your bags stay free
local ROUNDS, TRIES = 80, 2                             -- it's over after so many rounds, and something that didn't move so often is left alone
local BLIND = 20                                        -- so often it waits for the names of things that the game doesn't know yet
local WIDE, HIGH, ROWS, LINE = 470, 392, 8, 18          -- the window

local job                                               -- what's going on: see Start
local card                                              -- the window
local bindings = {}                                     -- item -> does it bind when it's picked up?
local goods, gems                                       -- what trade goods and gems are called in this language

-- What lies where

-- Things that never leave a bank or your bags for Moo's Piggy Bank, because the server wouldn't take them
local function Bound(stack)
  if stack.shelf.place.native then
    local look = TP.Look(stack.shelf.bag, stack.slot)

    return look.bound or look.quest or look.conjured
  end

  if bindings[stack.id] == nil then
    bindings[stack.id] = false

    for _, line in ipairs(TP.ReadTip("item:" .. stack.id)) do
      if line == ITEM_BIND_ON_PICKUP or line == ITEM_SOULBOUND or line == ITEM_BIND_QUEST then
        bindings[stack.id] = true
      end
    end
  end

  return bindings[stack.id]
end

-- What a thing is: its kind of bag, how many fit on a stack, and whether it's a bag itself. nil when the game doesn't know it yet, then the server is asked.
local function About(id)
  local name, _, quality, _, _, class, kind, stack, place = GetItemInfo(id)

  if not name then
    TP.AskFor(id)

    return nil
  end

  return { name = name, quality = quality or 1, class = class or "", kind = kind or "", stack = stack or 1, bag = place == "INVTYPE_BAG" or place == "INVTYPE_QUIVER", family = GetItemFamily(id) or 0 }
end

-- What's on its way somewhere and lies in your bags for a moment: the largest stacks of it, so that what you had before stays
local function MarkAway(model)
  for id, had in pairs(job and job.had or {}) do
    local left = (model.own[id] or 0) - had
    local stacks = {}

    for _, shelf in ipairs(left > 0 and model[1].bags or {}) do
      for _, stack in pairs(shelf.stacks) do
        stacks[#stacks + 1] = stack.id == id and stack or nil
      end
    end

    table.sort(stacks, function(a, b) return a.count > b.count end)

    for _, stack in ipairs(stacks) do
      if stack.count <= left then
        stack.away, left = true, left - stack.count
      end
    end

    -- the rest of it has filled up a stack of yours, so it has to be taken apart again
    for at = #stacks, 1, -1 do
      if left > 0 and not stacks[at].away and stacks[at].count > left then
        model.split, left = { stack = stacks[at], count = left }, 0
      end
    end
  end
end

-- All of it: { { place, native, store, bags = { { bag, first, last, family, name, stacks = { [slot] = stack }, place }, ... } }, ... }. A stack: { id, key, count, slot, shelf, about, locked, sign = what tells it
-- from all others, away = it's on its way }. own: how many of each item are in your own bags. blind: the game still has to learn what some things are.
local function Model()
  local model = { own = {} }

  local function Shelf(place, bag, first, last, family, name)
    local shelf = { place = place, bag = bag, first = first, last = last, family = family or 0, name = name, stacks = {} }

    place.bags[#place.bags + 1] = shelf

    return shelf
  end

  local function Put(shelf, slot, id, key, count, locked)
    local about = About(id)

    model.blind = model.blind or not about
    shelf.stacks[slot] = { id = id, key = key, count = count or 1, slot = slot, shelf = shelf, about = about, locked = locked, sign = format("%s/%d/%d/%s/%d", shelf.place.name, shelf.bag, slot, key, count or 1) }

    if shelf.place.name == "bags" then
      model.own[id] = (model.own[id] or 0) + (count or 1)
    end
  end

  for _, one in ipairs({ { "bags", MINE }, { "bank", BANK } }) do
    local place = { name = one[1], native = true, bags = {} }

    model[#model + 1] = place

    for _, bag in ipairs(one[2]) do
      local size = GetContainerNumSlots(bag) or 0
      local family = size > 0 and select(2, GetContainerNumFreeSlots(bag)) or 0
      local shelf = size > 0 and Shelf(place, bag, 1, size, family, bag > 0 and GetInventoryItemLink("player", ContainerIDToInventoryID(bag)) or nil)

      for slot = 1, size do
        local link = GetContainerItemLink(bag, slot)
        local key = link and TP.Key(link)

        if key then
          local _, count, locked = GetContainerItemInfo(bag, slot)

          Put(shelf, slot, TP.Id(key), key, count, locked)
        end
      end
    end
  end

  for _, name in ipairs({ "extended", "warband" }) do
    local bags, cells = TP.Shelves(STORE[name])

    if bags and (name ~= "warband" or TP.realm.warband.open ~= false) then
      local place, by = { name = name, store = STORE[name], bags = {} }, {}

      model[#model + 1] = place

      for bag, one in pairs(bags) do
        local about = About(one.id)

        model.blind = model.blind or not about
        by[bag] = { bag, one, about }
      end

      for bag = 0, 255 do
        if by[bag] then
          by[bag] = Shelf(place, bag, 0, by[bag][2].size - 1, by[bag][3] and by[bag][3].family, by[bag][3] and by[bag][3].name)
        end
      end

      for _, cell in pairs(cells) do
        if cell.key and by[cell.bag] then
          Put(by[cell.bag], cell.slot, cell.id, cell.key, cell.count)
        end
      end
    end
  end

  MarkAway(model)

  return model
end

local function Special(shelf)
  return band(shelf.family, GOOD) ~= 0
end

-- run(stack) for everything that lies somewhere
local function Each(model, run)
  for _, place in ipairs(model) do
    for _, shelf in ipairs(place.bags) do
      for slot = shelf.first, shelf.last do
        if shelf.stacks[slot] then
          run(shelf.stacks[slot])
        end
      end
    end
  end
end

-- didn't it go although it was told to?
local function Stuck(stack)
  return job ~= nil and (job.tries[stack.sign] or 0) >= TRIES
end

-- may something be taken out of your own bags? Only materials, and nothing that your quests or your queue want.
local function Material(stack, needed)
  goods = goods or type(GetAuctionItemClasses) == "function" and select(6, GetAuctionItemClasses()) or "Trade Goods"
  gems = gems or type(GetAuctionItemClasses) == "function" and select(10, GetAuctionItemClasses()) or "Gem"

  return (stack.about.class == goods or stack.about.class == gems) and not needed[stack.id] and not TP.me.stays[stack.id] and not Bound(stack)
end

-- How it goes from one place to another. "way": it has to go through your bags.
local function Way(from, to)
  if from.native and to.native or from.store and from.store == to.store or from.name == "bags" then
    return "straight"
  end

  return "way"
end

-- The bags made for something

-- the best bag for a stack: one in the same bank, then Moo's Piggy Bank, where all of your characters get it, then the others. Never your own bags for something from a bank.
local ORDER = { "warband", "extended", "bank" }

local function BestShelf(model, stack)
  local here, best, slot = stack.shelf.place, nil, nil
  local bound

  local function Look(place)
    for _, shelf in ipairs(place.bags) do
      if Special(shelf) and band(shelf.family, stack.about.family) ~= 0 then
        local free

        for at = shelf.first, shelf.last do
          local other = shelf.stacks[at]

          -- a stack of it with room is even better than a free place
          if other and other.key == stack.key and other.count < stack.about.stack then
            best, slot = shelf, at

            return true
          elseif not other and not free then
            free = at
          end
        end

        if free and not best then
          best, slot = shelf, free
        end
      end
    end

    return best ~= nil
  end

  -- what's only passing through your bags doesn't stay there
  if not stack.away and Look(here) then
    return best, slot
  end

  for _, name in ipairs(ORDER) do
    for _, place in ipairs(model) do
      if place.name == name and place ~= here then
        if name == "warband" and bound == nil then
          bound = Bound(stack) and true or false
        end

        if (name ~= "warband" or not bound) and Look(place) then
          return best, slot
        end
      end
    end
  end
end

-- in the model it's there already, so that the next one doesn't get the same place
local function Pretend(stack, shelf, slot)
  local other = shelf.stacks[slot]
  local moved = other and min(stack.count, stack.about.stack - other.count) or stack.count

  if other then
    other.count = other.count + moved
  else
    shelf.stacks[slot] = { id = stack.id, key = stack.key, count = moved, slot = slot, shelf = shelf, about = stack.about, made = true }
  end

  return moved
end

-- What isn't in a bag made for it although there's one with room: { { stack, shelf, slot }, ... }
local function Homeless(model)
  local list = {}
  local options, needed = TP.opt, nil

  if not options.sorthome then
    return list
  end

  needed = TP.Needed()

  Each(model, function(stack)
    if stack.made or Special(stack.shelf) and not stack.away or not stack.about or stack.about.bag or band(stack.about.family, GOOD) == 0 or Stuck(stack) then
      return
    end

    -- your own bags: what's on its way, and materials when you want that
    if stack.shelf.place.name == "bags" and not stack.away and not (options.sortmine and Material(stack, needed)) then
      return
    end

    local shelf, slot = BestShelf(model, stack)

    if shelf then
      list[#list + 1] = { stack = stack, shelf = shelf, slot = slot, count = stack.count }
      Pretend(stack, shelf, slot)
    end
  end)

  return list
end

-- How one stack gets to a place, as the next step that can be done now: straight there, or first into your bags. free: the free places in your bags, or nil when there's none left
local function Move(model, stack, shelf, slot, free)
  local from, to = stack.shelf.place, shelf.place

  if Way(from, to) == "straight" then
    if from.native and to.native then
      return { from = { stack.shelf.bag, stack.slot }, to = { shelf.bag, slot }, id = stack.id, sign = stack.sign }
    end

    return { store = to.store, move = { (from.native and 0 or FIRST) + stack.shelf.bag, stack.slot, FIRST + shelf.bag, slot }, id = stack.id, sign = stack.sign, mine = from.native and { stack.shelf.bag, stack.slot } or nil }
  elseif not free[SPARE + 1] then
    return nil
  end

  local spot = table.remove(free, 1)

  job.had[stack.id] = job.had[stack.id] or model.own[stack.id] or 0
  job.home[stack.id] = job.home[stack.id] or {}
  table.insert(job.home[stack.id], { place = from, count = stack.count })

  if from.native then
    return { from = { stack.shelf.bag, stack.slot }, to = spot, id = stack.id, sign = stack.sign }
  end

  return { store = from.store, move = { FIRST + stack.shelf.bag, stack.slot, AWAY, 0 }, id = stack.id, sign = stack.sign }
end

-- A stack of yours that something on its way has been added to: apart first, everything else comes after that
local function Apart(model, free)
  local split = model.split

  if split and free[1] then
    return { { from = { split.stack.shelf.bag, split.stack.slot }, to = free[1], count = split.count, id = split.stack.id, sign = "split " .. split.stack.sign } }
  end
end

local function Free(model)
  local free = {}

  for _, shelf in ipairs(model[1].bags) do
    if shelf.family == 0 then
      for slot = shelf.first, shelf.last do
        if not shelf.stacks[slot] then
          free[#free + 1] = { shelf.bag, slot }
        end
      end
    end
  end

  return free
end

-- What has to go into its bag, as moves. What lies in your bags already comes first, so that there's room for the next ones.
local function Home(model)
  local free, moves = Free(model), {}
  local apart = Apart(model, free)

  if apart then
    return apart
  end

  local list = Homeless(model)

  for _, own in ipairs({ true, false }) do
    for _, one in ipairs(list) do
      if (one.stack.shelf.place.name == "bags") == own then
        moves[#moves + 1] = Move(model, one.stack, one.shelf, one.slot, free)
      end
    end
  end

  return moves
end

-- Half-full stacks

-- { { from = stack, to = stack }, ... }: which stack goes onto which
local function Halves(model)
  local by, order, list = {}, {}, {}

  if not TP.opt.sortfull then
    return list
  end

  local needed = TP.Needed()

  Each(model, function(stack)
    local own = stack.shelf.place.name == "bags"

    if not stack.about or stack.about.stack < 2 or stack.count >= stack.about.stack or Stuck(stack) or own and not stack.away and not (TP.opt.sortmine and Material(stack, needed)) then
      return
    end

    if not by[stack.key] then
      by[stack.key] = {}
      order[#order + 1] = stack.key
    end

    table.insert(by[stack.key], stack)
  end)

  -- the one that the others go onto: in a bag made for it, then in Moo's Piggy Bank, then the fullest
  local rank = { warband = 1, extended = 2, bank = 3, bags = 4 }

  for _, key in ipairs(order) do
    local stacks = by[key]

    table.sort(stacks, function(a, b)
      local one, two = Special(a.shelf), Special(b.shelf)

      if one ~= two then
        return one
      elseif a.shelf.place ~= b.shelf.place then
        return rank[a.shelf.place.name] < rank[b.shelf.place.name]
      elseif a.count ~= b.count then
        return a.count > b.count
      elseif a.shelf.bag ~= b.shelf.bag then
        return a.shelf.bag < b.shelf.bag
      end

      return a.slot < b.slot
    end)

    -- what can't go into the Warband bank isn't in there either, so it only matters for the ones that would have to
    local at, last = 1, #stacks

    while at < last do
      local to, from = stacks[at], stacks[last]
      local room = to.about.stack - to.count
      local straight = Way(from.shelf.place, to.shelf.place) == "straight"

      if to.shelf.place.name == "warband" and from.shelf.place.name ~= "warband" and Bound(from) then
        last = last - 1
      elseif room <= 0 then
        at = at + 1
      elseif from.count <= room then
        list[#list + 1] = { from = from, to = to }
        to.count, last = to.count + from.count, last - 1
      elseif straight then
        list[#list + 1] = { from = from, to = to }
        from.count, to.count, at = from.count - room, to.count + room, at + 1
      else
        at = at + 1
      end
    end
  end

  return list
end

local function Together(model)
  local free, moves = Free(model), {}
  local apart = Apart(model, free)

  if apart then
    return apart
  end

  for _, one in ipairs(Halves(model)) do
    moves[#moves + 1] = Move(model, one.from, one.to.shelf, one.to.slot, free)
  end

  return moves
end

-- One kind next to each other

local function Before(a, b)
  local one, two = a.about, b.about

  if one.class ~= two.class then
    return one.class < two.class
  elseif one.kind ~= two.kind then
    return one.kind < two.kind
  elseif one.quality ~= two.quality then
    return one.quality > two.quality
  elseif one.name ~= two.name then
    return one.name < two.name
  elseif a.key ~= b.key then
    return a.key < b.key
  end

  return a.count > b.count
end

-- The places that are sorted together: all ordinary bags of a bank as one, and every special bag on its own
local function Rows(place)
  local rows, plain = {}, {}

  for _, shelf in ipairs(place.bags) do
    local row = shelf.family == 0 and plain or {}

    for slot = shelf.first, shelf.last do
      row[#row + 1] = { shelf = shelf, slot = slot }
    end

    if row ~= plain then
      rows[#rows + 1] = row
    end
  end

  table.insert(rows, 1, plain)

  return rows
end

local function InOrder(model)
  local moves = {}

  for _, place in ipairs(TP.opt.sortkind and model or {}) do
    for _, row in ipairs((place.name ~= "bags" or TP.opt.sortmine) and Rows(place) or {}) do
      local there, want = {}, {}

      for index, spot in ipairs(row) do
        there[index] = spot.shelf.stacks[spot.slot]
        want[#want + 1] = there[index] and there[index].about and there[index] or nil
      end

      table.sort(want, Before)

      local where = {}

      for index, stack in pairs(there) do
        where[stack] = index
      end

      for index, stack in ipairs(want) do
        local now = there[index]

        -- one just like it lies there already, so the two change their roles
        if now and now ~= stack and now.key == stack.key and now.count == stack.count then
          for later = index + 1, #want do
            if want[later] == now then
              want[later], stack = stack, now
              break
            end
          end
        end

        if there[index] ~= stack then
          local from = where[stack]

          if place.native then
            moves[#moves + 1] = { from = { row[from].shelf.bag, row[from].slot }, to = { row[index].shelf.bag, row[index].slot }, swap = true, sign = "order" }
          else
            moves[#moves + 1] = { store = place.store, move = { FIRST + row[from].shelf.bag, row[from].slot, FIRST + row[index].shelf.bag, row[index].slot }, sign = "order" }
          end

          there[from], there[index] = there[index], stack

          if there[from] then
            where[there[from]] = from
          end

          where[stack] = index
        end
      end
    end
  end

  return moves
end

-- What's still in your bags at the end, because its place didn't take it: back to where it's from
local function Back(model)
  local moves = {}
  local apart = Apart(model, Free(model))

  if apart then
    return apart
  end

  local used = {}

  -- where one with that many of it was taken from, or else the last place
  local function Home(stack)
    local best

    for _, one in ipairs(job.home[stack.id] or {}) do
      if not used[one] and (not best or one.count == stack.count or best.count ~= stack.count) then
        best = one
      end
    end

    used[best or 0] = true

    return best and best.place
  end

  Each(model, function(stack)
    local sign = "back " .. stack.sign
    local place = stack.away and (job.tries[sign] or 0) < TRIES and Home(stack)

    if place then
      moves[#moves + 1] = place.native and { use = { stack.shelf.bag, stack.slot }, id = stack.id, sign = sign } or { store = place.store, move = { stack.shelf.bag, stack.slot, INTO, 0 }, id = stack.id, sign = sign }
    end
  end)

  return moves
end

-- The work itself

local PHASES = { Home, Together, InOrder, Back }
local WORDS = { "Things go into the bags made for them...", "Half-full stacks go together...", "One kind next to each other...", "Almost done..." }

local Round

local function Finish(ok, why)
  local one = job

  if not one then
    return
  end

  -- did the bank close in the middle of it?
  if not ok then
    local some

    Each(Model(), function(stack) some = some or stack.away end)
    why = why .. (some and " What was on its way lies in your bags." or "")
  end

  job = nil

  if CursorHasItem() then
    ClearCursor()
  end

  if TP.AtBank() and one.before and TP.ShownStore() ~= one.before and TP.HasWarband() then
    _G.ExtBankMove(SHOW, one.before, 0, 0, 0)
  end

  TP.Turn()
  one.back(ok, why, one.home1, one.halves)

  if card and card:IsShown() then
    card:Refresh()
  end
end

local function Locked(spot)
  return select(3, GetContainerItemInfo(spot[1], spot[2]))
end

local function Do(one)
  if one.use then
    UseContainerItem(one.use[1], one.use[2])
  elseif one.from then
    ClearCursor()

    if one.count then
      SplitContainerItem(one.from[1], one.from[2], one.count)
    else
      PickupContainerItem(one.from[1], one.from[2])
    end

    if CursorHasItem() then
      PickupContainerItem(one.to[1], one.to[2])
    end

    -- the place didn't take it
    if CursorHasItem() then
      ClearCursor()
    end
  else
    _G.ExtBankMove(one.move[1], one.move[2], one.move[3], one.move[4], 0)
  end
end

local function Send()
  if not job then
    return
  elseif not TP.AtBank() then
    return Finish(false, "The bank has closed.")
  elseif job.stop and not job.stopped then
    -- what's on its way goes back first
    job.stopped, job.queue, job.phase = true, {}, 4
  end

  local one = job.queue[1]

  if not one then
    -- all of it is on its way: the next look comes when nothing changes any more
    if GetTime() - max(job.sent, job.saw) > CALM then
      return Round()
    end

    TP.After(0.15, Send)

    return
  end

  -- the server only moves things in the store that it shows
  if one.store and TP.ShownStore() ~= one.store then
    if not job.asked then
      job.asked = GetTime()
      _G.ExtBankMove(SHOW, one.store, 0, 0, 0)
    elseif GetTime() - job.asked > PATIENCE then
      return Finish(false, "The bank hasn't answered.")
    end

    TP.After(0.1, Send)

    return
  end

  job.asked = nil

  if one.from and (Locked(one.from) or Locked(one.to)) and (one.waits or 0) < 25 then
    one.waits = (one.waits or 0) + 1
    TP.After(0.1, Send)

    return
  end

  table.remove(job.queue, 1)

  job.told[#job.told + 1] = one.sign
  Do(one)
  job.sent, job.moved = GetTime(), job.moved + 1

  if card and card:IsShown() then
    card:Refresh()
  end

  TP.After(STEP, Send)
end

function Round()
  job.rounds = job.rounds + 1

  if job.rounds > ROUNDS then
    return Finish(true)
  end

  local model = Model()

  -- when all that was told hasn't changed anything, it's these things that don't want to go
  local state = {}

  Each(model, function(stack) state[#state + 1] = stack.sign end)
  state = table.concat(state, " ")

  for _, sign in ipairs(state == job.state and job.told or {}) do
    job.tries[sign] = (job.tries[sign] or 0) + 1
  end

  job.state, job.told = state, {}

  if model.blind and job.blind < BLIND and not job.stopped then
    job.blind = job.blind + 1
    TP.After(0.4, function()
      if job then
        Round()
      end
    end)

    return
  end

  while PHASES[job.phase] do
    local moves = PHASES[job.phase](model)

    -- the order takes three rounds at most: something that the server doesn't want to swap would go on forever
    if job.phase == 3 then
      job.orders = job.orders + 1
      moves = job.orders <= 3 and moves or {}
    end

    if moves[1] then
      job.queue, job.all, job.sent, job.saw = moves, #moves, GetTime(), GetTime()

      return Send()
    end

    job.phase, model = job.phase + 1, Model()
  end

  Finish(true, job.stopped and "stopped" or nil)
end

-- something has changed in one of the banks or in your bags
function TP.SortSaw()
  if job then
    job.saw = GetTime()
  end
end

for _, event in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "ITEM_LOCK_CHANGED" }) do
  TP.On(event, TP.SortSaw)
end

function TP.Sorting()
  return job ~= nil
end

function TP.StopSort()
  if job then
    job.stop = true
  end
end

local function Start(back)
  local model = Model()

  job = { queue = {}, phase = 1, rounds = 0, tries = {}, told = {}, had = {}, home = {}, moved = 0, all = 0, blind = 0, orders = 0, sent = GetTime(), saw = GetTime(), began = GetTime(), before = TP.ShownStore(), back = back,
    home1 = #Homeless(model), halves = #Halves(Model()) }

  -- both of Ebonhold's banks have to say what's in them first
  local function Wait()
    if not job then
      return
    elseif TP.HasWarband() and GetTime() - job.began < 3 and not (TP.Shelves(0) and (TP.Shelves(1) or TP.realm.warband.open == false)) then
      TP.After(0.2, Wait)

      return
    end

    local now = Model()

    job.home1, job.halves = #Homeless(now), #Halves(Model())
    Round()
  end

  Wait()

  if card and card:IsShown() then
    card:Refresh()
  end
end

-- Sorts all banks, at a bank or with the Toolbelt's one. done(ok, why, how many went into a bag made for them, how many half-full ones there were). Returns false and why not.
function TP.SortAll(done)
  if job or TP.Fetching() or TP.Storing() or TP.GoldMoves() then
    return false, "One moment, something is already on its way."
  elseif not TP.opt.sorthome and not TP.opt.sortfull and not TP.opt.sortkind then
    return false, "Tick at least one of the three things that it does."
  elseif UnitIsDeadOrGhost("player") or InCombatLockdown() then
    return false, "Not while you're dead, and not during a fight."
  end

  -- a bank that you've opened yourself stays open
  if TP.AtBank() and not TP.Visiting() then
    Start(done)

    return true
  end

  return TP.AtTheBank(Start, done)
end

-- The window: what it does, what would move, and how far it is

local function Told(ok, why, home, halves)
  if why == "stopped" then
    TP.Tell("Stopped. What has moved already stays where it is now.")
  elseif not ok then
    TP.Tell(why, true)
  else
    local parts = {}

    parts[1] = home > 0 and format("%s in the bags made for them", TP.Plural(home, "stack")) or nil
    parts[#parts + 1] = halves > 0 and format("%s put together", TP.Plural(halves, "half-full stack")) or nil
    TP.Tell(parts[1] and "Sorted: " .. table.concat(parts, ", ") .. "." or "Everything is in its place.")
  end
end

local TICKS = {
  { "sorthome", "Into the bags made for them", "Ore into a mining bag, herbs into a herb bag, and so on. It doesn't matter in which bank that bag is: what's in the wrong one goes through your bags into the right one." },
  { "sortfull", "Half-full stacks go together", "Also when they lie in different banks. They end up in the bag made for them, or else in Moo's Piggy Bank." },
  { "sortkind", "One kind next to each other", "Inside of each bank: cloth with cloth, gems with gems, the best ones first." },
  { "sortmine", "My own bags, too", "Materials go from there into a bag made for them, and your bags get sorted. What your quests or your queue want stays with you." },
}

local function Refresh(self)
  local running, open = job ~= nil, TP.AtBank()
  local model = running and {} or Model()
  local list = running and {} or Homeless(model)
  local rows, seen = {}, {}

  for _, one in ipairs(list) do
    local from, to = one.stack.shelf.place.name, one.shelf
    local key = one.stack.key .. from .. to.place.name .. to.bag

    if not seen[key] then
      seen[key] = { key = one.stack.key, id = one.stack.id, name = one.stack.about.name, quality = one.stack.about.quality, count = 0, from = from, to = to, link = TP.Link(one.stack.key) }
      rows[#rows + 1] = seen[key]
    end

    seen[key].count = seen[key].count + one.count
  end

  local halves, special = running and 0 or #Halves(Model()), false

  for _, place in ipairs(model) do
    for _, shelf in ipairs(place.bags) do
      special = special or place.name ~= "bags" and Special(shelf)
    end
  end

  for option, tick in pairs(self.ticks) do
    tick:SetChecked(TP.opt[option])
    UI.Enable(tick, not running)
  end

  -- while it works one still sees what goes where
  if not running then
    self.list:Set(rows)
  end

  self.none:SetText(running and "" or not open and "Open a bank, then I see what's in the wrong bag." or rows[1] and "" or not TP.opt.sorthome and "" or not special
    and "None of your banks has a bag for ore, herbs, gems or the like.\n\nPut one into any of them. In Moo's Piggy Bank it holds what all of your characters find." or "Everything that has a bag of its own is in it.")
  self.halves:SetText(running and (WORDS[job.phase] or "") or open and halves > 0 and format("%s would go together.", TP.Plural(halves, "half-full stack")) or "")
  UI.Show(self.bar, running and job.all > 0)
  self.bar:SetWidth(max(1, (WIDE - 42) * (running and job.all > 0 and (job.all - #job.queue) / job.all or 0)))
  self.go:SetText(running and "Stop" or "Sort it")
  UI.Enable(self.go, running or open or TP.Owns("bank") and true or false)
end

function TP.ShowSort()
  if not card then
    card = UI.Popup("TradesmanPanelSort", WIDE, HIGH, "Sort all banks", nil, true)
    card.ticks = {}

    for index, one in ipairs(TICKS) do
      local tick = UI.Tick(card, index % 2 == 1 and 16 or 236, index < 3 and -38 or -60, 210, one[2], function(on)
        TP.opt[one[1]] = on and true or false
        card:Refresh()
      end)

      UI.Tip(tick, one[2], one[3])
      card.ticks[one[1]] = tick
    end

    local box = UI.Box(card, 16, -88, WIDE - 32, ROWS * LINE + 24)

    UI.Label(box, "GameFontNormalSmall", 8, -5, 200):SetText("What goes into its own bag")
    card.list = UI.List(box, 1, -21, WIDE - 34, ROWS, LINE, { { 24, 182 }, { 208, 36, "RIGHT" }, { 252, 182 } }, function(row, item)
      row.icon:SetTexture(GetItemIcon(item.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.text[1]:SetText(format("%s%s|r", ITEM_QUALITY_COLORS[item.quality] and ITEM_QUALITY_COLORS[item.quality].hex or "", item.name))
      row.text[2]:SetText(item.count)
      row.text[3]:SetText(UI.GREY .. TP.PlaceName(item.from) .. "|r > " .. (item.from ~= item.to.place.name and TP.PlaceName(item.to.place.name) or "its own bag"))
      item.note = item.to.name and "Goes into: " .. (GetItemInfo(item.to.name) or item.to.name) or nil
    end)
    card.none = UI.Label(box, "GameFontHighlight", 40, -56, WIDE - 112, "CENTER")
    card.halves = UI.Label(card, "GameFontHighlightSmall", 20, -88 - ROWS * LINE - 32, WIDE - 40)

    local back = card:CreateTexture(nil, "BORDER")

    back:SetTexture(0.2, 0.17, 0.22, 1)
    back:SetPoint("TOPLEFT", 20, -290)
    back:SetWidth(WIDE - 40)
    back:SetHeight(10)
    card.bar = card:CreateTexture(nil, "ARTWORK")
    card.bar:SetTexture(0.93, 0.68, 0.24, 1)
    card.bar:SetPoint("TOPLEFT", 21, -291)
    card.bar:SetHeight(8)
    UI.Label(card, "GameFontHighlightSmall", 20, -308, WIDE - 40):SetText(UI.GREY .. "What changes the bank goes through your bags, so a few free places there make it faster. Stay at the bank meanwhile.|r")
    card.go = UI.Big(UI.Push(card, "Sort it", WIDE / 2 - 90, -346, 180, function()
      if job then
        return TP.StopSort()
      end

      local ok, why = TP.SortAll(Told)

      if not ok then
        TP.Tell(why, true)
      end

      card:Refresh()
    end))
    card.Refresh = Refresh
  end

  card:Refresh()
  card:Show()
end

-- it follows what happens in the banks
local soon = false

for _, event in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }) do
  TP.On(event, function()
    if card and card:IsShown() and not soon then
      soon = true
      TP.After(0.6, function()
        soon = false

        if card:IsShown() then
          card:Refresh()
        end
      end)
    end
  end)
end
