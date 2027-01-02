-- The Warband bank as the store for everything that your characters share: tomes that this one doesn't need any more and another one does, Ebonhold's
-- own items, and materials for the call board's profession contracts. What would go there is shown first, and it can go by itself when a bank opens.
-- And whatever of your things lies in one of the three banks already: one click sends the rest of it there (a player's wish).

local _, TP = ...

local min = math.min
local format, match = string.format, string.match

local THEIRS = 56807                    -- the numbers of the game's own items end before this one, everything above is Ebonhold's
-- the kinds of trade goods that are materials. The others are bombs, parts and the like.
local MATERIAL = { Cloth = true, Leather = true, ["Metal & Stone"] = true, Meat = true, Herb = true, Elemental = true, Enchanting = true, Jewelcrafting = true, Materials = true, Other = true }
local INTO = 255                        -- stands for the first free place in the store that's shown
local PATIENCE = 4                      -- seconds until something that should have gone counts as stuck
local STUCK = 3                         -- so many things in a row that didn't go: then that bank isn't tried any longer
local STORE = { extended = 0, warband = 1 } -- the two that are Ebonhold's, by the server's numbers. The third one is the game's own.
local PLACES = { "bank", "extended", "warband" }
local HEARTH = 6948                     -- nobody wants that one to go
local WAITS = 10                        -- so often it looks again whether something that's gray is free
local NAMES = { bank = "Your bank", extended = "Your Extra bank", warband = "The Piggy Bank" }

local goods                             -- what trade goods are called in this language

-- Something that a bank has refused without an answer stays gray until you log in again. Sending it once more doesn't help.
local function Gray(bag, slot)
  return select(3, GetContainerItemInfo(bag, slot)) and true or false
end

-- a material that a profession contract can ask for, or one that has already asked
local function Material(id)
  local name, _, _, _, _, kind, sort = GetItemInfo(id)

  if TP.IsDaily(id) or name and TP.realm.wants[name] then
    return true
  end

  goods = goods or type(GetAuctionItemClasses) == "function" and select(6, GetAuctionItemClasses()) or "Trade Goods"

  -- in another language the sorts have other names, then all trade goods count
  return kind ~= nil and kind == goods and (MATERIAL[sort] or goods ~= "Trade Goods") and true or false
end

-- what quests in the log and the queue of the page Professions want: item -> how many stay here
local function Needed()
  local needed = {}
  local items, folded = TP.QuestItems(true, true)

  for _, item in ipairs(items) do
    local id = item.key and TP.Id(item.key)

    if id and item.need > 0 then
      needed[id] = (needed[id] or 0) + item.need
    end
  end

  for id, count in pairs(TP.QueueUses()) do
    needed[id] = (needed[id] or 0) + count
  end

  return needed, folded
end

TP.Needed = Needed

-- Is a headline of your quest log folded up? Then nobody knows which materials your contracts still want, and those stay here.
function TP.BulkBlind()
  return (select(2, Needed())) and TP.opt.bulkgoods or false
end

-- Why something belongs into the Warband bank: "tome", "own" or "board", and the words for it. nil: it stays.
local function Why(id)
  if TP.Tome(id) then
    local yes, no = TP.WhoKnows(id)
    local others = {}
    local mine = false

    for _, name in ipairs(no) do
      if name == TP.name then
        mine = true
      else
        others[#others + 1] = name
      end
    end

    -- this one could still learn it itself
    if mine or not others[1] or not TP.opt.bulktomes then
      return nil
    end

    return "tome", format("%s still %s it%s", #others > 2 and format("%s and %d more", others[1], #others - 1) or table.concat(others, " and "), #others == 1 and "needs" or "need",
      yes[1] == TP.name and ", you know it" or "")
  elseif id >= THEIRS then
    if TP.opt.bulkown then
      return "own", "Ebonhold's own item"
    end
  elseif TP.opt.bulkgoods and Material(id) then
    return "board", "For profession contracts"
  end
end

-- How many of each material are in the Warband bank already. Without an open bank it goes by what was in there the last time.
local function InThere()
  local there = {}
  local _, told = TP.BankStacks()

  for _, stack in ipairs(told.warband and (TP.BankStacks()) or TP.LastSeen()) do
    if stack.place == "warband" and stack.id then
      there[stack.id] = (there[stack.id] or 0) + (stack.count or 1)
    end
  end

  return there
end

-- Is there enough of this material in there? Stacks stay whole, so the last one can go a little above it.
local function Enough(id, there)
  return TP.opt.bulkmost > 0 and (there[id] or 0) >= TP.opt.bulkmost and Material(id)
end

local list, going, listAt, full = nil, 0, nil, false

-- What would go: { { key, id, name, quality, count, why, words, stays = you've taken it off, places = { { bag, slot, count }, ... } }, ... }, the tomes
-- first, how many of them would really go, and whether something stays because there's enough of it in there
function TP.Bulk()
  if list and listAt == TP.turn .. GetTime() then
    return list, going, full
  end

  local needed, folded = Needed()
  local there = InThere()
  local byKey = {}

  list, listAt, full = {}, TP.turn .. GetTime(), false

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = link and tonumber(match(link, "item:(%d+)"))
      local why, words = nil, nil

      if id then
        why, words = Why(id)
      end

      if why and not (why == "board" and folded) and not Gray(bag, slot) then
        local look, key = TP.Look(bag, slot), TP.Key(link)
        local count = select(2, GetContainerItemInfo(bag, slot)) or 1

        if key and not look.bound and not look.conjured and not TP.ForQuest(bag, slot, link) then
          -- as much as a quest or the queue wants stays here, in whole stacks
          if (needed[id] or 0) > 0 then
            needed[id] = needed[id] - count
          elseif why == "board" and Enough(id, there) then
            full = true
          else
            local one = byKey[key]

            there[id] = (there[id] or 0) + count

            if not one then
              local name, _, quality = GetItemInfo(link)

              one = { key = key, id = id, name = name or "?", quality = quality or 1, count = 0, why = why, words = words, stays = TP.lists.stays[id] and true or false, places = {} }
              byKey[key] = one
              list[#list + 1] = one
            end

            one.count = one.count + count
            one.places[#one.places + 1] = { bag, slot, count }
          end
        end
      end
    end
  end

  local order = { tome = 1, own = 2, board = 3 }

  table.sort(list, function(a, b)
    if a.why ~= b.why then
      return order[a.why] < order[b.why]
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  going = 0

  for _, one in ipairs(list) do
    going = going + (one.stays and 0 or one.count)
  end

  return list, going, full
end

local matches, matching, matchAt = nil, 0, nil

-- What's in a bank already: the same kind of list, with to = where most of it lies, there = how many lie there, and the words for it. What a quest or the queue wants stays here, and so does what you've
-- taken the tick off for. Without an open bank it goes by what was in them the last time.
function TP.Matches()
  if matches and matchAt == TP.turn .. GetTime() then
    return matches, matching
  end

  local needed, folded = Needed()
  local there, byKey = {}, {}
  local inside = InThere()

  matches, matching, matchAt = {}, 0, TP.turn .. GetTime()

  for _, stack in ipairs(TP.AtBank() and (TP.BankStacks()) or TP.LastSeen()) do
    local lies = there[stack.key] or {}

    there[stack.key] = lies
    lies[stack.place] = (lies[stack.place] or 0) + (stack.count or 1)
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local key = link and TP.Key(link)
      local lies = key and there[key]

      if lies and not Gray(bag, slot) then
        local id, look = TP.Id(key), TP.Look(bag, slot)
        local count = select(2, GetContainerItemInfo(bag, slot)) or 1
        local to

        for _, place in ipairs(PLACES) do
          if lies[place] and (place ~= "warband" or not look.bound and TP.realm.warband.open ~= false) and (not to or lies[place] > lies[to]) then
            to = place
          end
        end

        -- A thing for a quest only goes to the others of its kind in this character's own bank, and only as long as no quest in the log asks for
        -- it (needed, below). The other banks don't take quest items.
        if to and TP.ForQuest(bag, slot, link) then
          to = lies.bank and not folded and "bank" or nil
        end

        if not to or id == HEARTH or look.conjured or folded and Material(id) then
          to = nil
        elseif (needed[id] or 0) > 0 then
          needed[id] = needed[id] - count
        elseif to ~= "warband" or not Enough(id, inside) then
          local one = byKey[key .. to]

          inside[id] = (inside[id] or 0) + (to == "warband" and count or 0)

          if not one then
            local name, _, quality = GetItemInfo(link)

            one = { key = key, id = id, name = name or "?", quality = quality or 1, count = 0, to = to, there = lies[to], stays = TP.lists.stays[id] and true or false, places = {},
              words = format("%s there already", TP.Number(lies[to])) }
            byKey[key .. to] = one
            matches[#matches + 1] = one
          end

          one.count = one.count + count
          one.places[#one.places + 1] = { bag, slot, count }
          matching = matching + (one.stays and 0 or count)
        end
      end
    end
  end

  table.sort(matches, function(a, b)
    if a.to ~= b.to then
      return a.to < b.to
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return matches, matching
end

function TP.BulkStays(id, on)
  TP.lists.stays[id] = on and true or nil
  TP.Turn()
  TP.Changed()
end

-- Putting it there

local job                               -- { left = { { bag, slot, id, count, to }, ... }, at, now, put, into = { [place] = how many }, stuck, failed, names = what didn't go, hung = the name of one that hangs, refused, back }

function TP.Storing()
  return job and { put = job.put, all = job.all, kind = job.kind } or nil
end

-- what's on its way still arrives, nothing else goes
function TP.StopStoring()
  if job then
    job.stop = true
  end
end

local function Finish(ok, why)
  local one = job

  job = nil

  if one then
    -- the window of Ebonhold's bank shows the store that it showed before
    if one.before and one.before ~= TP.ShownStore() and TP.AtBank() then
      _G.ExtBankMove(240, one.before, 0, 0, 0)
    end

    one.back(ok, why, one.put, one.into, one.hung)
    TP.Turn()
    TP.Changed()
  end
end

local function Here(one)
  local link = GetContainerItemLink(one.bag, one.slot)

  if not link or tonumber(match(link, "item:(%d+)")) ~= one.id then
    return 0
  end

  return select(2, GetContainerItemInfo(one.bag, one.slot)) or 1
end

-- looks what has become of the one that's on its way
local function Check(now)
  local count = Here(now)

  if count < now.count then
    job.put, job.stuck = job.put + now.count - count, 0
    job.into[now.to] = (job.into[now.to] or 0) + now.count - count
    now.count, job.now = count, nil

    -- a part of the stack has filled up another one. The rest goes, too.
    if count > 0 then
      table.insert(job.left, 1, now)
    end
  elseif GetTime() - job.at > PATIENCE then
    local name = GetItemInfo(now.id) or "?"

    job.now, job.stuck, job.failed, job.refused = nil, job.stuck + 1, job.failed + 1, now.to

    if not job.names[name] then
      job.names[name], job.names[#job.names + 1] = true, name
    end

    -- It hangs: the server hasn't said no, and the game keeps it gray until the next login. So nothing more goes there this time, or the next ones would hang, too. Had the bank room
    -- for it, then it's the thing itself, and that stays here from now on, like one that you've taken the tick off for.
    if Gray(now.bag, now.slot) then
      local used, all = TP.BankRoom(now.to)

      job.hung = name

      if used and all and used < all then
        TP.lists.stays[now.id] = true
      end
    end

    -- that one doesn't take any more, but another one may
    for index = (job.hung or job.stuck >= STUCK) and #job.left or 0, 1, -1 do
      if job.left[index].to == now.to then
        table.remove(job.left, index)
      end
    end
  end
end

local function Go()
  if not job then
    return
  elseif not TP.AtBank() then
    return Finish(false, "The bank has closed.")
  end

  if job.now then
    Check(job.now)
  end

  if not job.now and job.stop then
    return Finish(false, "Stopped. What has moved already stays where it is now.")
  elseif not job.now then
    -- what isn't there any more is skipped
    while job.left[1] and Here(job.left[1]) == 0 do
      table.remove(job.left, 1)
    end

    local one = job.left[1]

    if not one and job.hung then
      return Finish(false, format("%s didn't take %s, so nothing more went in. If it stays gray, log out and in again: that frees it.", NAMES[job.refused], job.hung))
    elseif not one then
      return Finish(job.failed == 0, job.failed > 0 and format("%s didn't take all of it: %s. It's full, or that can't go there.", NAMES[job.refused], table.concat(job.names, ", ", 1, min(#job.names, 3)) .. (#job.names > 3 and " ..." or "")) or nil)
    end

    local store = STORE[one.to]

    -- what's gray is on its way somewhere, or it hangs
    if Gray(one.bag, one.slot) then
      one.waits = (one.waits or 0) + 1

      if one.waits > WAITS then
        table.remove(job.left, 1)
      end
    elseif store and TP.ShownStore() ~= store then
      -- the server only takes things into the store that it shows, and it hasn't shown this one yet
      if job.asked ~= store then
        job.asked, job.began = store, GetTime()
        _G.ExtBankMove(240, store, 0, 0, 0)
      elseif GetTime() - job.began > PATIENCE then
        return Finish(false, "The bank didn't open.")
      end
    else
      job.stuck = job.last == one.to and job.stuck or 0
      job.last, job.asked = one.to, nil
      table.remove(job.left, 1)
      one.count = Here(one)
      job.now, job.at = one, GetTime()

      if store then
        _G.ExtBankMove(one.bag, one.slot, INTO, 0, 0)
      else
        UseContainerItem(one.bag, one.slot)
      end
    end
  end

  TP.After(0.2, Go)
end

-- kind: which button has begun it, see PageStorage.lua
local function Start(lists, back, kind)
  local left, all, taken = {}, 0, {}

  for _, rows in ipairs(lists) do
    for _, one in ipairs(rows) do
      for _, place in ipairs(one.stays and {} or one.places) do
        local spot = place[1] .. ":" .. place[2]

        if not taken[spot] then
          taken[spot] = true
          left[#left + 1], all = { bag = place[1], slot = place[2], id = one.id, count = place[3], to = one.to or "warband" }, all + place[3]
        end
      end
    end
  end

  if not left[1] then
    return back(true, nil, 0, {})
  end

  job = { left = left, all = all, put = 0, into = {}, stuck = 0, failed = 0, names = {}, before = TP.ShownStore(), back = back, kind = kind }
  Go()
  TP.Changed()
end

local BUSY = "One moment, something is already on its way."
local LOCKED = "The Piggy Bank isn't unlocked yet. Any bank has a tab for it."

-- Puts everything on the list into the Warband bank, at a bank or with the Toolbelt's one. done(ok, why, how many). Returns false and why not.
function TP.StoreBulk(done)
  local _, count = TP.Bulk()

  if job or TP.Fetching() or TP.Sorting() then
    return false, BUSY
  elseif count == 0 then
    return false, "There's nothing to put there."
  elseif not TP.HasWarband() or TP.realm.warband.open == false then
    return false, LOCKED
  end

  -- a bank that you've opened yourself stays open
  if TP.AtBank() and not TP.Visiting() then
    Start({ (TP.Bulk()) }, done, "share")
    return true
  end

  return TP.AtTheBank(function(back) Start({ (TP.Bulk()) }, back, "share") end, done)
end

-- The same for other things, like those of MooMoney: rows like the ones of TP.Bulk, each with to = the bank. done(ok, why, how many, where to). Returns false and why not, and in how many seconds it can.
function TP.StoreRows(rows, done)
  if job or TP.Fetching() or TP.Sorting() then
    return false, BUSY
  end

  return TP.AtTheBank(function(back) Start({ rows }, back) end, done)
end

-- what went where, in words
local function Told(into)
  local words = {}

  for _, place in ipairs(PLACES) do
    if (into[place] or 0) > 0 then
      words[#words + 1] = format("%s into %s", TP.Number(into[place]), place == "warband" and "the Piggy Bank" or place == "bank" and "your bank" or "your Extra bank")
    end
  end

  return table.concat(words, ", ")
end

-- have all of the banks told what's in them?
local function Known()
  local _, told = TP.BankStacks()

  return not TP.HasWarband() or told.extended and told.warband
end

-- run() as soon as they have and no gold is moving, or closed() when the bank closes before that
local function WhenKnown(run, closed, tries)
  if not TP.AtBank() then
    return closed and closed()
  elseif (TP.GoldMoves() or not Known()) and (tries or 0) < 12 then
    return TP.After(0.4, function() WhenKnown(run, closed, (tries or 0) + 1) end)
  end

  run()
end

-- Sends everything that's in a bank already to the rest of it, at a bank that stays open, or with the Toolbelt's one. Returns false and why not.
function TP.StoreMatches()
  local _, count = TP.Matches()

  local function Say(ok, why, put, into)
    if (put or 0) > 0 then
      TP.Tell(format("Put away: %s.%s", Told(into), ok and "" or " " .. (why or "")), not ok)
    else
      TP.Tell(why or "There's nothing to put away.", not ok)
    end
  end

  if job or TP.Fetching() or TP.Sorting() then
    return false, BUSY
  elseif count == 0 then
    return false, "Nothing in your bags has more of it in a bank."
  elseif TP.AtBank() then
    Start({ (TP.Matches()) }, Say, "put")
    return true
  end

  return TP.AtTheBank(function(back)
    WhenKnown(function() Start({ (TP.Matches()) }, back, "put") end, function() back(false, "The bank has closed.") end)
  end, Say)
end

-- by itself, as soon as you open a bank, and after the gold has moved
local function ByItself()
  WhenKnown(function()
    local lists = {}

    if job or TP.Fetching() then
      return
    end

    if TP.opt.bulk and TP.HasWarband() and TP.realm.warband.open ~= false then
      lists[1] = TP.Bulk()
    end

    if TP.opt.match then
      lists[#lists + 1] = TP.Matches()
    end

    Start(lists, function(ok, why, put, into, hung)
      if (put or 0) > 0 then
        TP.Tell(format("Put away: %s.%s", Told(into), hung and " " .. why or ""), hung ~= nil)
      elseif not ok then
        TP.Tell(why, true)
      end
    end)
  end)
end

-- what goes there by itself, right now
function TP.BulkNow()
  if (TP.opt.bulk or TP.opt.match) and TP.AtBank() then
    ByItself()
  end
end

TP.On("BANKFRAME_OPENED", function()
  if TP.opt.bulk or TP.opt.match then
    TP.After(1.4, ByItself)
  end
end)

TP.OnStart(function()
  -- the board tells what its contracts have ever asked for
  TP.After(12, TP.Board)
end)
