-- Moo Delete: things that you never want to have again and that no vendor pays for, like the dust and the shards from disenchanting. What's on the list is deleted as soon as you've looted it. It's the same list as
-- the one of AutoList.lua, with "trash" for what happens to a thing, so nothing can be on both. Only you put something on it, and a question comes before that.
--
-- What you take out of your mail, a bank, a trade, or buy yourself is there because you want it, so that many of it stay. So does what a quest in your log asks for, what's protected with an alt-click, what's in one
-- of your equipment sets, and everything from Ebonhold's shop.

local _, TP = ...

local max, min = math.max, math.min
local concat = table.concat
local find, format = string.find, string.format

local SETTLED, STEP = 0.8, 0.2          -- seconds until the rest of the loot is there, too, and from one stack to the next one
local QUIET = 15                        -- seconds until the chat says what's gone, so that a whole run of loot is one line
local LEGEND = 5                        -- from this quality on nothing is ever deleted
local STONE = 6948                      -- the Hearthstone

-- What disenchanting gives: { number, name, quality, where it's from, a crystal? }. The crystals are worth something, so they aren't in the button for all of them.
TP.TRASH = {
  { 34054, "Infinite Dust", 1, "Northrend" }, { 34052, "Dream Shard", 3, "Northrend" }, { 34053, "Small Dream Shard", 3, "Northrend" }, { 34055, "Greater Cosmic Essence", 2, "Northrend" },
  { 34056, "Lesser Cosmic Essence", 2, "Northrend" }, { 34057, "Abyss Crystal", 4, "Northrend", true },
  { 22445, "Arcane Dust", 1, "Outland" }, { 22449, "Large Prismatic Shard", 3, "Outland" }, { 22448, "Small Prismatic Shard", 3, "Outland" }, { 22446, "Greater Planar Essence", 2, "Outland" },
  { 22447, "Lesser Planar Essence", 2, "Outland" }, { 22450, "Void Crystal", 4, "Outland", true },
  { 16204, "Illusion Dust", 1, "Azeroth" }, { 11176, "Dream Dust", 1, "Azeroth" }, { 11137, "Vision Dust", 1, "Azeroth" }, { 11083, "Soul Dust", 1, "Azeroth" }, { 10940, "Strange Dust", 1, "Azeroth" },
  { 14344, "Large Brilliant Shard", 3, "Azeroth" }, { 14343, "Small Brilliant Shard", 3, "Azeroth" }, { 11178, "Large Radiant Shard", 3, "Azeroth" }, { 11177, "Small Radiant Shard", 3, "Azeroth" },
  { 11139, "Large Glowing Shard", 3, "Azeroth" }, { 11138, "Small Glowing Shard", 3, "Azeroth" }, { 11084, "Large Glimmering Shard", 3, "Azeroth" }, { 10978, "Small Glimmering Shard", 3, "Azeroth" },
  { 16203, "Greater Eternal Essence", 2, "Azeroth" }, { 16202, "Lesser Eternal Essence", 2, "Azeroth" }, { 11175, "Greater Nether Essence", 2, "Azeroth" }, { 11174, "Lesser Nether Essence", 2, "Azeroth" },
  { 11135, "Greater Mystic Essence", 2, "Azeroth" }, { 11134, "Lesser Mystic Essence", 2, "Azeroth" }, { 11082, "Greater Astral Essence", 2, "Azeroth" }, { 10998, "Lesser Astral Essence", 2, "Azeroth" },
  { 10939, "Greater Magic Essence", 2, "Azeroth" }, { 10938, "Lesser Magic Essence", 2, "Azeroth" }, { 20725, "Nexus Crystal", 4, "Azeroth", true },
}

TP.STAYS.quest = "a quest wants it"
TP.STAYS.own = "you've taken it out"
TP.STAYS.shop = "from Ebonhold's shop"
TP.STAYS.legend = "too good for that"

-- TP.me.trash = { [number] = how many of it stay, because they didn't come as loot }
local function Mine()
  TP.me.trash = TP.me.trash or {}

  return TP.me.trash
end

-- everything on the list: { number, ... }
function TP.TrashIds()
  local list = {}

  for _, id in ipairs(TP.AutoIds()) do
    if TP.Auto(id) == "trash" then
      list[#list + 1] = id
    end
  end

  return list
end

-- does a quest in the log ask for something with this name?
local function Quest(name)
  for quest = 1, (GetNumQuestLogEntries()) do
    for index = 1, GetNumQuestLeaderBoards(quest) or 0 do
      local text, kind = GetQuestLogLeaderBoard(index, quest)

      if text and kind == "item" and find(text, name, 1, true) then
        return true
      end
    end
  end

  return false
end

-- Why a thing can't be on the list, as the end of a sentence, or nil
function TP.NoTrash(id, link)
  local name, _, quality = GetItemInfo(link or id)

  if TP.GoodFor(link or select(2, GetItemInfo(id)) or "") then
    return "it's from Ebonhold's shop"
  elseif TP.AutoBase(id) == STONE then
    return "you'd miss it"
  elseif (quality or 0) >= LEGEND then
    return "it's legendary or an heirloom"
  elseif name and (Quest(name) or TP.QuestWants(tonumber(id) or TP.Id(TP.Key(link)), name)) then
    return "a quest of yours wants it"
  end
end

local function Stays(one)
  local look = TP.Look(one.bag, one.slot)

  if look.quest or Quest(one.name) or TP.QuestWants(one.id, one.name) then
    return "quest"
  elseif TP.GoodFor(one.link) then
    return "shop"
  elseif one.quality >= LEGEND then
    return "legend"
  elseif TP.Choice(one.key) == "keep" then
    return "kept"
  elseif TP.Guard(one.id) == "protected" then
    return "protected"
  elseif TP.InSet(one.id) then
    return "set"
  end
end

-- What of the list is in the bags, and so goes: { bag, slot, link, key, id, base, name, count = how many of this stack, all = is that all of it?, quality }, and what stays, with why
function TP.TrashFind()
  local go, stays, sums = {}, {}, {}

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)
    local id = TP.Id(key)
    local base = TP.AutoBase(id)
    local name, _, quality = GetItemInfo(link)

    if TP.Auto(id) ~= "trash" or not name then
      return
    end

    local one = { bag = bag, slot = slot, link = link, key = key, id = id, base = base, name = name, count = count, whole = count, quality = quality or 1, texture = TP.Icon(key) }

    sums[base] = (sums[base] or 0) + count
    one.why = Stays(one)

    if one.why then
      stays[#stays + 1] = one
    elseif not locked then
      go[#go + 1] = one
    end
  end)

  -- so many of each stay because you've got them yourself. When there are fewer than that left, it's only those.
  for base, much in pairs(Mine()) do
    Mine()[base] = sums[base] and min(much, sums[base]) or nil
  end

  local left = {}

  for index = #go, 1, -1 do
    local one = go[index]
    local keep = min(left[one.base] or Mine()[one.base] or 0, one.count)

    left[one.base] = (left[one.base] or Mine()[one.base] or 0) - keep
    one.count = one.count - keep

    if one.count <= 0 then
      one.why, one.count = "own", one.whole
      stays[#stays + 1] = one
      table.remove(go, index)
    end
  end

  return go, stays
end

-- Deleting

local open = {}                         -- what's open right now -> how many of each thing were in the bags when it opened
local told, toldAt = {}, nil            -- what's gone and not in the chat yet: { [link] = how many, link, ... }
local waits, busy = false, false

local function Counts()
  local sums = {}

  TP.EachItem(function(_, _, link, count)
    local base = TP.AutoBase(TP.Id(TP.Key(link)))

    sums[base] = (sums[base] or 0) + count
  end)

  return sums
end

for _, pair in ipairs({ { "MAIL_SHOW", "MAIL_CLOSED" }, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" }, { "TRADE_SHOW", "TRADE_CLOSED" },
  { "MERCHANT_SHOW", "MERCHANT_CLOSED" } }) do
  TP.On(pair[1], function()
    if TP.me and not open[pair[1]] then
      open[pair[1]] = Counts()
    end
  end)
  -- what has just come out of there is still on its way for a moment
  TP.On(pair[2], function()
    TP.After(1, function()
      local before = open[pair[1]]

      open[pair[1]] = nil

      if before and TP.me then
        for base, count in pairs(Counts()) do
          if TP.Auto(base) == "trash" and count > (before[base] or 0) then
            Mine()[base] = (Mine()[base] or 0) + count - (before[base] or 0)
          end
        end
      end

      TP.TrashSoon()
    end)
  end)
end

local function Tell()
  if told[1] and not UnitAffectingCombat("player") and GetTime() >= toldAt + QUIET then
    local words = {}

    for index, link in ipairs(told) do
      words[index] = told[link] > 1 and link .. " x" .. told[link] or link
    end

    TP.Say("Moo Delete: %s.", concat(words, ", ", 1, min(#words, 8)) .. (#words > 8 and format(" and %d more", #words - 8) or ""))
    told, toldAt = {}, nil
  end
end

-- One stack, or a part of it: { bag, slot, key, count, whole }. Only when the very same thing has come up onto the cursor. Returns whether it's gone. Excess.lua uses it, too, after a click.
function TP.DeleteStack(one)
  if TP.Key(GetContainerItemLink(one.bag, one.slot)) ~= one.key or select(2, GetContainerItemInfo(one.bag, one.slot)) ~= one.whole then
    return false
  end

  if one.count < one.whole then
    SplitContainerItem(one.bag, one.slot, one.count)
  else
    PickupContainerItem(one.bag, one.slot)
  end

  local kind, _, link = GetCursorInfo()

  if kind ~= "item" or TP.Key(link) ~= one.key then
    ClearCursor()
    return false
  end

  DeleteCursorItem()

  return true
end

local function Delete(one)
  if not TP.DeleteStack(one) then
    return false
  end

  if not told[one.link] then
    told[#told + 1] = one.link
  end

  told[one.link], toldAt = (told[one.link] or 0) + one.count, toldAt or GetTime()

  return true
end

local function Next(byHand)
  busy = false

  -- somebody is dragging something, or a window is open
  if CursorHasItem() or SpellIsTargeting() or not byHand and (next(open) or not TP.opt.autotrash) then
    return
  end

  local one = TP.TrashFind()[1]

  if one and Delete(one) then
    busy = true
    TP.After(STEP, function() Next(byHand) end)
  end

  TP.Changed()
end

-- everything that's there right now, with a click. Returns false and why not
function TP.TrashNow()
  if CursorHasItem() then
    return false, "Put down what's on your cursor first."
  elseif not TP.TrashFind()[1] then
    return false, "Nothing to delete."
  elseif not busy then
    Next(true)
  end

  return true
end

function TP.TrashSoon()
  if waits or busy or not TP.opt or not TP.opt.autotrash or not TP.realm or not TP.me or not TP.TrashIds()[1] then
    return
  end

  waits = true
  TP.After(SETTLED, function()
    waits = false

    if not busy then
      TP.Safe(Next)
    end
  end)
end

-- What's in the bags of these numbers right now, without what stays for a reason: { stacks like those of TP.TrashFind }, and how many of each
local function Present(bases)
  local list, sums, all = {}, {}, 0

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)
    local id = TP.Id(key)
    local base = TP.AutoBase(id)
    local name, _, quality = GetItemInfo(link)

    if not bases[base] or not name then
      return
    end

    local one = { bag = bag, slot = slot, link = link, key = key, id = id, base = base, name = name, count = count, whole = count, quality = quality or 1, locked = locked }

    if not Stays(one) then
      list[#list + 1] = one
      sums[base], all = (sums[base] or 0) + count, all + count
    end
  end)

  return list, sums, all
end

-- Deletes so many of each that are in the bags, once. Nothing gets on the list, and what's looted meanwhile stays. left: number -> how many
local function DeleteThese(left)
  local tries = 0

  local function One()
    local more

    if CursorHasItem() or SpellIsTargeting() then
      return TP.Tell("Put down what's on your cursor first.", true)
    end

    for _, one in ipairs((Present(left))) do
      if left[one.base] > 0 then
        more = true

        if not one.locked then
          one.count = min(one.count, left[one.base])

          if Delete(one) then
            left[one.base], tries = left[one.base] - one.count, 0
            break
          end
        end
      end
    end

    tries = tries + 1
    TP.Changed()

    -- a stack that the server is still busy with gets some more time
    if more and tries < 20 then
      TP.After(STEP, One)
    end
  end

  One()
end

-- "Delete these": what's in the bags now. "Delete always": that, and it gets on the list. ids: several at once are all dust, shards and essences. row: it was a click on a line, so an answer "Delete these" that
-- counts for good is enough. Everywhere else somebody wants it on the list, and there only "Delete always" is.
function TP.AskTrash(ids, name, done, row)
  local bases = {}

  for _, id in ipairs(ids) do
    bases[TP.AutoBase(id)] = true
  end

  local _, sums, have = Present(bases)

  local function Always()
    for _, id in ipairs(ids) do
      TP.SetAuto(id, "trash")
      Mine()[TP.AutoBase(id)] = nil
    end

    TP.TrashSoon()

    if done then
      done()
    end
  end

  local function These()
    DeleteThese(sums)

    if done then
      done()
    end
  end

  local some = have > 0
  local what = name or "dust, shards and essences"
  local back = "Deleted by mistake? Ebonhold's Item Recovery, in the menu with the question mark, has the last 100 things."

  if some then
    TP.UI.Ask({ "trash", format("Delete %s?", what), once = true, always = not row }, format("Delete these: only the %d in your bags, right now. What you loot later stays.\n\nDelete always: those, and from now on each one as soon as "
      .. "you've looted it, without a question. What you take out of your mail or a bank yourself stays then.\n\nWhat a quest of yours wants stays either way. %s", have, back), "Delete these", These, "Keep them", nil, nil,
      { "Delete always", Always })
  else
    TP.UI.Ask({ "trash", format("Delete %s from now on?", name and "every " .. name or "all " .. what) }, "As soon as you've looted one it's gone, without a question.\n\nWhat you take out of your mail or a bank yourself stays, and "
      .. "so does what a quest of yours wants. " .. back, "Delete always", Always, "Keep them")
  end
end

TP.On("BAG_UPDATE", function() TP.TrashSoon() end)
TP.On("PLAYER_REGEN_ENABLED", function() TP.After(1, Tell) end)
TP.On("PLAYER_ENTERING_WORLD", function()
  for name in pairs(open) do
    open[name] = nil
  end
end)
TP.OnStart(function()
  local function Look()
    Tell()
    TP.After(3, Look)
  end

  TP.After(6, TP.TrashSoon)
  Look()
end)
