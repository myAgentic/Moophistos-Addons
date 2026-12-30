-- The Warband bank as the store for everything that your characters share: tomes that this one doesn't need any more and another one does, Ebonhold's
-- own items, and materials for the call board's profession contracts. What would go there is shown first, and it can go by itself when a bank opens.

local _, TP = ...

local max = math.max
local format, match = string.format, string.match

local THEIRS = 56807                    -- the numbers of the game's own items end before this one, everything above is Ebonhold's
-- the kinds of trade goods that are materials. The others are bombs, parts and the like.
local MATERIAL = { Cloth = true, Leather = true, ["Metal & Stone"] = true, Meat = true, Herb = true, Elemental = true, Enchanting = true, Jewelcrafting = true, Materials = true, Other = true }
local INTO = 255                        -- stands for the first free place in the store that's shown
local WARBAND = 1
local PATIENCE = 4                      -- seconds until something that should have gone counts as stuck
local STUCK = 3                         -- so many things in a row that didn't go: then it isn't tried any longer
local FULL = "Moo's Piggy Bank didn't take all of it. It's full, or some of these things can't go there."

local goods                             -- what trade goods are called in this language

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

  for _, one in ipairs(TP.QueueNeeds()) do
    needed[one.id] = (needed[one.id] or 0) + one.need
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

local list, going, listAt = nil, 0, nil

-- What would go: { { key, id, name, quality, count, why, words, stays = you've taken it off, places = { { bag, slot, count }, ... } }, ... }, the tomes
-- first, and how many of them would really go
function TP.Bulk()
  if list and listAt == TP.turn .. GetTime() then
    return list, going
  end

  local needed, folded = Needed()
  local byKey = {}

  list, listAt = {}, TP.turn .. GetTime()

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = link and tonumber(match(link, "item:(%d+)"))
      local why, words = nil, nil

      if id then
        why, words = Why(id)
      end

      if why and not (why == "board" and folded) then
        local look, key = TP.Look(bag, slot), TP.Key(link)
        local count = select(2, GetContainerItemInfo(bag, slot)) or 1

        if key and not look.bound and not look.quest and not look.conjured then
          -- as much as a quest or the queue wants stays here, in whole stacks
          if (needed[id] or 0) > 0 then
            needed[id] = needed[id] - count
          else
            local one = byKey[key]

            if not one then
              local name, _, quality = GetItemInfo(link)

              one = { key = key, id = id, name = name or "?", quality = quality or 1, count = 0, why = why, words = words, stays = TP.me.stays[id] and true or false, places = {} }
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

  return list, going
end

function TP.BulkStays(id, on)
  TP.me.stays[id] = on and true or nil
  TP.Turn()
  TP.Changed()
end

-- Putting it there

local job                               -- { left = { { bag, slot, id, count }, ... }, at, now, put, stuck, back }

function TP.Storing()
  return job and { put = job.put, all = job.all } or nil
end

local function Finish(ok, why)
  local one = job

  job = nil

  if one then
    -- the window of Ebonhold's bank shows the store that it showed before
    if one.before and one.before ~= WARBAND and TP.AtBank() then
      _G.ExtBankMove(240, one.before, 0, 0, 0)
    end

    one.back(ok, why, one.put)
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

local function Go()
  if not job then
    return
  elseif not TP.AtBank() then
    return Finish(false, "The bank has closed.")
  elseif TP.ShownStore() ~= WARBAND then
    -- the server hasn't shown it yet
    if GetTime() - job.began > PATIENCE then
      return Finish(false, "The bank didn't open.")
    end

    TP.After(0.2, Go)
    return
  end

  local now = job.now

  if now then
    local count = Here(now)

    if count < now.count then
      job.put, job.stuck = job.put + now.count - count, 0
      now.count = count
      job.now = nil

      -- a part of the stack has filled up another one. The rest goes, too.
      if count > 0 then
        table.insert(job.left, 1, now)
      end
    elseif GetTime() - job.at > PATIENCE then
      job.now, job.stuck, job.failed = nil, job.stuck + 1, job.failed + 1

      if job.stuck >= STUCK then
        return Finish(false, FULL)
      end
    end
  end

  if not job.now then
    local one = table.remove(job.left, 1)

    -- what isn't there any more is skipped
    while one and Here(one) == 0 do
      one = table.remove(job.left, 1)
    end

    if not one then
      return Finish(job.failed == 0, job.failed > 0 and FULL or nil)
    end

    one.count = Here(one)
    job.now, job.at = one, GetTime()
    _G.ExtBankMove(one.bag, one.slot, INTO, 0, 0)
  end

  TP.After(0.2, Go)
end

local function Start(back)
  local left, all = {}, 0

  for _, one in ipairs((TP.Bulk())) do
    for _, place in ipairs(one.stays and {} or one.places) do
      left[#left + 1], all = { bag = place[1], slot = place[2], id = one.id, count = place[3] }, all + place[3]
    end
  end

  if not left[1] then
    return back(true, nil, 0)
  end

  local before = TP.ShownStore()

  job = { left = left, all = all, put = 0, stuck = 0, failed = 0, began = GetTime(), before = before, back = back }

  if before ~= WARBAND then
    _G.ExtBankMove(240, WARBAND, 0, 0, 0)
  end

  Go()
  TP.Changed()
end

-- Puts everything on the list into the Warband bank, at a bank or with the Toolbelt's one. done(ok, why, how many). Returns false and why not.
function TP.StoreBulk(done)
  local _, count = TP.Bulk()

  if job or TP.Fetching() or TP.Sorting() then
    return false, "One moment, something is already on its way."
  elseif count == 0 then
    return false, "There's nothing to put there."
  elseif not TP.HasWarband() or TP.realm.warband.open == false then
    return false, "Your Warband bank isn't unlocked yet. Any bank has a tab for it."
  end

  return TP.AtTheBank(Start, done)
end

-- by itself, as soon as you open a bank, and after the gold has moved
local function ByItself(tries)
  if not TP.AtBank() or job or TP.Fetching() or not TP.opt.bulk or TP.realm.warband.open == false or not TP.HasWarband() then
    return
  elseif (TP.GoldMoves() or TP.ShownStore() == nil) and tries < 12 then
    return TP.After(0.5, function() ByItself(tries + 1) end)
  end

  local _, count = TP.Bulk()

  if count > 0 then
    Start(function(ok, why, put)
      if (put or 0) > 0 then
        TP.Tell(format("%s went into Moo's Piggy Bank.", TP.Plural(put, "thing")))
      elseif not ok then
        TP.Tell(why, true)
      end
    end)
  end
end

-- what goes there by itself, right now
function TP.BulkNow()
  if TP.opt.bulk and TP.AtBank() then
    ByItself(0)
  end
end

TP.On("BANKFRAME_OPENED", function()
  if TP.opt.bulk then
    TP.After(1.4, function() ByItself(0) end)
  end
end)

TP.OnStart(function()
  -- the board tells what its contracts have ever asked for
  TP.After(12, TP.Board)
end)
