-- Quest items: what the contracts from Ebonhold's call board still need. The board says which quests are contracts, and whether they are
-- daily or weekly ones. What is missing stands in the quest log, with the item's name and both numbers, so a contract has to be taken first.

local _, TP = ...

local max = math.max
local format, gsub, match = string.format, string.gsub, string.match

local FRESH = 600                       -- seconds that a price stays good enough
local KEEP = 3 * 86400                  -- and that something can be in the mailbox without anybody looking after it

local CADENCE = { [0] = "Daily", "Weekly", "Once" }

local searching
local nobody = {}                       -- name -> when nobody was selling one
local skip = {}                         -- name -> when a search went wrong

-- how many of each item there are in the bags, by name, and what its key is
local function Bags()
  local counts, keys = {}, {}

  TP.EachItem(function(_, _, link, count)
    local name = GetItemInfo(link)

    if name then
      counts[name], keys[name] = (counts[name] or 0) + count, TP.Key(link)
    end
  end)

  return counts, keys
end

-- What you've bought lies in the mailbox until somebody empties it. Without a note of that, the same things would be bought again:
-- name -> { count, from: how many there were in the bags when somebody last looked, when }.

local function Coming(name, have)
  local one = TP.me.coming[name]

  if not one then
    return 0
  end

  -- what comes to the bags isn't in the mailbox any more
  one.count, one.from = one.count - max(0, have - one.from), have

  if one.count < 1 or time() - one.when > KEEP then
    TP.me.coming[name] = nil
    return 0
  end

  return one.count
end

-- how many of something are still in the mailbox, as far as anybody knows
function TP.Coming(name)
  return Coming(name, Bags()[name] or 0)
end

-- so many pieces of this were just bought
function TP.Expect(name, count)
  local have = Bags()[name] or 0

  TP.me.coming[name] = { count = Coming(name, have) + count, from = have, when = time() }
end

-- at the mailbox it's plain to see what is really there
TP.On("MAIL_INBOX_UPDATE", function()
  local shown, all = GetInboxNumItems()

  if not TP.me or not next(TP.me.coming) or shown == 0 or (all or 0) > shown then
    return
  end

  local there, bags = {}, Bags()

  for index = 1, shown do
    local _, _, _, _, _, cod, _, items = GetInboxHeaderInfo(index)

    for at = 1, items and (cod or 0) == 0 and ATTACHMENTS_MAX_RECEIVE or 0 do
      local name, _, count = GetInboxItem(index, at)

      if name then
        there[name] = (there[name] or 0) + (count or 1)
      end
    end
  end

  for name, one in pairs(TP.me.coming) do
    -- the mail with something that was bought a moment ago may not be in the list yet
    if time() - one.when > 120 then
      TP.me.coming[name] = there[name] and { count = there[name], from = bags[name] or 0, when = one.when } or nil
    end
  end
end)

-- What the quests in the log want, and the profession contracts on the board, for all turn-ins that are left today, contracts first: { name, key, need, have, coming, stored, missing, steps = { how many for each
-- turn-in }, quests = { { title, when, profession, copper, turns, open } }, contract, price }. Several quests can want the same thing. coming: bought, but still in the mailbox. stored: in your bank or
-- Moo's Piggy Bank. all: also what isn't worth a line. mine: only what you've taken. Also returns whether a part of the log is folded up, because the game doesn't tell what is in there.
function TP.QuestItems(all, mine)
  local board = TP.Board() or {}
  local list, byName, folded = {}, {}, false
  local bags, keys = Bags()
  local inLog = {}

  local function Item(name, have)
    local item = byName[name]

    if not item then
      item = { name = name, key = keys[name] or TP.FindKey(name) or TP.DailyKey(name), need = 0, have = bags[name] or 0, steps = {}, quests = {} }
      byName[name] = item
      list[#list + 1] = item
    end

    item.have = max(item.have, have or 0)

    return item
  end

  -- one contract can be turned in several times a day
  local function Add(item, need, turns)
    item.need = item.need + need * turns

    for _ = 1, turns do
      item.steps[#item.steps + 1] = need
    end
  end

  local function Turns(contract)
    return TP.opt.allturns and contract and contract.profession and max(1, contract.left) or 1
  end

  for index = 1, (GetNumQuestLogEntries()) do
    local title, _, _, _, header, closed, _, _, id = GetQuestLogTitle(index)

    if header then
      folded = folded or closed and true or false
    else
      local contract = board[id or 0]
      local cadence = contract and contract.cadence or TP.realm.contracts[id or 0]

      inLog[id or 0] = true

      for at = 1, GetNumQuestLeaderBoards(index) or 0 do
        local text, kind = GetQuestLogLeaderBoard(at, index)
        local name, have, need

        if kind == "item" then
          -- some languages have a space before the colon that isn't an ordinary one
          name, have, need = match((gsub(text or "", "\194\160", " ")), "^%s*(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
        end

        -- without a name the game doesn't know the item yet, a moment later it does
        if name and name ~= "" then
          local item, turns = Item(name, tonumber(have)), Turns(contract)

          Add(item, tonumber(need), turns)
          item.contract = item.contract or cadence ~= nil

          if cadence then
            TP.LearnAmount(name, need)
          end

          item.quests[#item.quests + 1] = { title = title, when = CADENCE[cadence or ""] or "Quest", profession = contract
            and contract.profession or not contract and TP.realm.jobs[id or 0] or nil, copper = (contract and contract.copper or 0) * turns, turns = turns }
        end
      end
    end
  end

  -- those that are still on the board
  -- and those that you've taken, when they're in a part of the log that is folded up
  for id, contract in pairs(board) do
    local open = TP.opt.allturns and not mine and not contract.taken

    if contract.profession and contract.asks and contract.left > 0 and not inLog[id] and not contract.done and (open or contract.taken and folded) then
      local item = Item(contract.asks)

      local turns = open and contract.left or Turns(contract)

      Add(item, contract.amount, turns)
      item.contract = true
      item.quests[#item.quests + 1] = { title = contract.title, when = CADENCE[contract.cadence] or "Quest", profession = true, copper = contract.copper * turns, turns = turns, open = open or nil }
    end
  end

  for index = #list, 1, -1 do
    local item = list[index]

    local _, stored = TP.Have(item.key and TP.Id(item.key) or 0)

    item.coming, item.stored = Coming(item.name, bags[item.name] or 0), item.contract and stored or 0
    item.missing = max(0, item.need - item.have - item.coming - item.stored)
    table.sort(item.steps)
    item.price = item.key and TP.Price(item.key)

    -- Other quests often want things that nobody can sell. Those only show up when somebody does.
    if not all and (item.need <= item.have or not item.contract and item.coming == 0 and not (item.price and item.price.low)) then
      table.remove(list, index)
    end
  end

  table.sort(list, function(a, b)
    if (a.contract or false) ~= (b.contract or false) then
      return a.contract or false
    end

    return a.name < b.name
  end)

  return list, folded
end

local wanted, wantedAt, wantedFor = {}, 0, nil -- name of a thing -> true: a quest or a contract in the log asks for it, or for something that's made of it

-- Does something in your quest log need this thing? Either by its name, or because what it asks for, and what you don't have enough of yet, is made of it: by a recipe of yours, over several steps, or
-- by what's known of the call board's daily contracts. It's asked for every stack in the bags, so the answer is good for a second.
function TP.QuestWants(id, name)
  if GetTime() - wantedAt >= 1 or wantedFor ~= TP.turn then
    wanted, wantedAt, wantedFor = {}, GetTime(), TP.turn

    local function Into(item, depth)
      local recipe = depth < 4 and TP.MadeBy(item)

      for _, part in ipairs(recipe and recipe.parts or {}) do
        if not wanted[part[1]] then
          wanted[part[1]] = true
          Into(part[1], depth + 1)
        end
      end
    end

    for _, item in ipairs((TP.QuestItems(true, true))) do
      local made = item.key and TP.Id(item.key)

      wanted[item.name] = item.need > 0 or nil

      if made and item.have < item.need then
        wanted[-made] = true
        Into(made, 0)
      end
    end
  end

  if name and wanted[name] or wanted[id or 0] then
    return true
  end

  for _, item in ipairs(id and TP.BoardUses(id) or {}) do
    if wanted[-item] then
      return true
    end
  end

  return false
end

-- How many pieces it makes sense to buy when so many are for sale: as many as fill whole turn-ins, because 8 of 10 are good for nothing. Returns that, and how many are missing for the next turn-in.
function TP.WholeTurns(item, there)
  local own = item.have + item.coming + item.stored
  local sum, reach, after = 0, 0, nil

  for _, step in ipairs(item.steps) do
    sum = sum + step

    if sum <= own + there then
      reach = sum
    elseif not after then
      after = sum
    end
  end

  return max(0, reach - own), after and after - own or nil
end

-- profession contracts that are on the board, but not taken yet
function TP.OpenContracts()
  local count = 0

  for _, one in pairs(TP.Board() or {}) do
    if one.profession and not one.taken and not one.done then
      count = count + 1
    end
  end

  return count
end

function TP.NobodySells(name)
  return nobody[name] ~= nil
end

-- a scan of everything has looked for it, too. there: somebody sells it
function TP.NoteSeller(name, there)
  nobody[name] = not there and GetTime() or nil
end

-- Looks up what is on the list, one after the other, as long as somebody looks at the page. again: also what was looked up just now.
function TP.CheckQuestItems(again)
  if again then
    nobody, skip = {}, {}
  end

  if searching or not TP.AtAuction() or not TP.Shows("quests") then
    return searching
  end

  local now, names = GetTime(), {}

  for _, item in ipairs((TP.QuestItems(true))) do
    local name = item.missing > 0 and item.name
    local price = name and TP.realm.wares[name] and TP.Price(TP.realm.wares[name])

    if name and now - (nobody[name] or skip[name] or -FRESH) >= FRESH and (again or not price or time() - price.when > FRESH) then
      names[#names + 1] = name
    end
  end

  if not names[1] then
    return nil
  end

  local at = 0

  searching = { all = #names, at = 1 }

  local function Next()
    at = at + 1

    local name = names[at]

    if not name or not TP.AtAuction() or not TP.Shows("quests") then
      searching = nil
      return TP.Turn()
    end

    searching.at = at
    TP.FindAuctions(name, nil, function(rows, why)
      local key

      for _, row in ipairs(rows) do
        key = key or row.name == name and row.key or nil
      end

      nobody[name] = nil

      if why then
        skip[name] = GetTime()
      elseif key then
        TP.realm.wares[name] = key
      else
        nobody[name] = GetTime()

        if TP.realm.wares[name] then
          TP.SavePrice(TP.realm.wares[name], nil, 0)
        end
      end

      TP.After(0.1, Next)
    end, nil, true)
  end

  Next()

  return searching
end

-- The most that you'd pay for one piece: what you've typed for it, what its lasso has, or what's recommended. nil when nobody knows a price.
function TP.WareMost(item)
  local ware = TP.WareLasso(item.name)

  return tonumber(TP.realm.mosts[item.name]) or ware and ware.most or (TP.WarePrice(item))
end

-- copper: your own Max price for one piece of it, from now on. nil: the recommended one again.
function TP.SetMost(name, copper)
  TP.realm.mosts[name] = copper and copper > 0 and copper or nil
end

-- What to pay for one at the most: a fifth above the usual price. It's for today, so waiting for a bargain doesn't help. Returns it and why,
-- or nil when nobody knows a price.
function TP.WarePrice(item)
  local usual = item.price and (item.price.usual or item.price.low)

  if not usual then
    return nil
  end

  -- in whole silver, because that's what the boxes for it have
  return max(1, math.ceil(TP.Round(usual * 1.2) / 100)) * 100, format(item.price.sure and "it's usually %s" or "the last price was %s", TP.Coins(usual))
end
