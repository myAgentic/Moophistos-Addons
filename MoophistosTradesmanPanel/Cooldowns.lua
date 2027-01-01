-- What can only be made once a day or even less often, like transmutes, Icy Prisms and Titansteel, for all of your characters on this realm. And what can be
-- taken apart: ore to prospect, herbs to mill, and things in your bags that can be opened.
--
-- The ideas in here come from Alandessa, the author of TransmuteHelper and IcyPrismHelper.

local _, TP = ...

local ceil, floor, max = math.ceil, math.floor, math.max
local format, match = string.format, string.match

-- Crafts with a cooldown in the original game. What it's like on Ebonhold is what the game says: one that has none after it was made goes off the list, and
-- any other one with a cooldown comes onto it.
local SLOW = {
  [62242] = true, [47280] = true,       -- Icy Prism, Brilliant Glass
  [55208] = true,                       -- Titansteel Bar
  [56001] = true, [56002] = true, [56003] = true, [56005] = true, -- Moonshroud, Ebonweave, Spellweave, Glacial Bag
  [61288] = true, [61177] = true, [60893] = true, -- research: Minor Inscription, Northrend Inscription, Northrend Alchemy
  [28027] = true, [28028] = true,       -- Prismatic Sphere, Void Sphere
  [18560] = true, [17187] = true, [29688] = true, [32765] = true, [32766] = true, -- Mooncloth, Arcanite, Primal Might, Earthstorm and Skyfire Diamond
  [54020] = true, [57425] = true, [57427] = true, [60350] = true, -- Eternal Might, Skyflare Diamond, Earthsiege Diamond, Titanium
  [66658] = true, [66659] = true, [66660] = true, [66662] = true, [66663] = true, [66664] = true, -- Ametrine, Cardinal Ruby, King's Amber, Dreadstone, Majestic Zircon, Eye of Zul
}

-- Five at a time: item -> the skill that it takes. From AzerothCore's item database, and Ebonhold's Tormented Ore.
local ORES = { [2770] = 1, [2771] = 50, [2772] = 125, [3858] = 175, [10620] = 250, [23424] = 275, [23425] = 325, [36909] = 350, [36912] = 400, [36910] = 450, [195000] = 1 }
local HERBS = {}

for skill, items in pairs({ [1] = "765 785 2447 2449", [25] = "2450 2452 2453 3820", [75] = "3355 3356 3357 3369", [125] = "3358 3818 3819 3821", [175] = "4625 8831 8836 8838 8839 8845 8846",
  [225] = "13463 13464 13465 13466 13467", [275] = "22785 22786 22787 22789 22790 22791 22792 22793", [325] = "36901 36903 36904 36905 36906 36907 37921 39969 39970" }) do
  for item in string.gmatch(items, "%d+") do
    HERBS[tonumber(item)] = skill
  end
end

local PROSPECT, MILL = 31252, 51005     -- the spells for it
local RESEARCH = 60893                  -- the only thing of an alchemist's with a cooldown that isn't a transmute
local FIVE = 5
local LOOT = 5                          -- seconds after a click in which a loot window belongs to it

local made = {}                         -- spell -> true: made since the last look, so the game has to say a cooldown now

-- What this realm has shown so far: spell -> true, or false for one that has no cooldown here
local function Slow()
  if type(TP.realm.slow) ~= "table" then
    TP.realm.slow = {}
  end

  return TP.realm.slow
end

-- those of a character: spell -> { until when, name, profession }
local function Mine(person)
  if type(person.cool) ~= "table" then
    person.cool = {}
  end

  return person.cool
end

-- while a profession is read: what the game says about one of its recipes. seconds: until it can be made again, or nil
function TP.SawCooldown(spell, name, trade, seconds)
  local slow, mine = Slow(), Mine(TP.me)

  seconds = tonumber(seconds) or 0

  if seconds > 0 then
    slow[spell] = true
  elseif made[spell] and slow[spell] ~= false then
    slow[spell] = false
  end

  made[spell] = nil

  if slow[spell] or slow[spell] == nil and SLOW[spell] then
    mine[spell] = { seconds > 0 and time() + seconds or 0, name, trade }
  else
    mine[spell] = nil
  end
end

-- one of them has just been made
function TP.MadeSlow(spell)
  if TP.IsSlow(spell) then
    made[spell] = true
  end
end

-- has something just been made, and nobody knows yet until when it can't be made again?
function TP.WaitsForCooldown()
  return next(made) ~= nil
end

function TP.IsSlow(spell)
  return TP.me ~= nil and Mine(TP.me)[spell] ~= nil
end

-- Which of them has this name in the game? Its spell and its profession, or nil. This is asked at every spell of yours, in a fight, too, so it only goes through those few.
function TP.SlowOne(name)
  for spell, one in pairs(name and Mine(TP.me) or {}) do
    if (one[2] == name or GetSpellInfo(spell) == name) and TP.Recipe(spell) then
      return spell, one[3]
    end
  end
end

-- how many seconds until this character can make it again, or nil
function TP.Cooldown(spell)
  local one = TP.me and Mine(TP.me)[spell]
  local left = one and one[1] - time() or 0

  return left > 0 and left or nil
end

-- All of them: { spell, name, trade, who, class, own, left = seconds or nil, recipe, state, ready = it can be made right now, short = its materials are missing }. Your own that are ready come
-- first, then those of your other characters, and then what has to wait, the shortest time first.
function TP.Cooldowns()
  local list = {}

  for who, person in pairs(TP.realm.people) do
    for spell, one in pairs(type(person) == "table" and Mine(person) or {}) do
      if type(one) == "table" and type(one[1]) == "number" and type(one[2]) == "string" and Slow()[spell] ~= false then
        local own = person == TP.me
        local recipe = own and TP.Recipe(spell) or nil
        local left = one[1] - time()

        if not own or recipe then
          local state = recipe and TP.RecipeState(recipe)

          left = left > 0 and left or nil
          list[#list + 1] = { spell = spell, name = one[2], trade = one[3], who = who, class = person.class, own = own, left = left, recipe = recipe, state = state, ready = own and not left and state.with > 0,
            short = own and not left and state.with < 1 }
        end
      end
    end
  end

  local function Rank(one)
    return one.left and 4 or one.ready and 1 or one.own and 2 or 3
  end

  table.sort(list, function(a, b)
    if Rank(a) ~= Rank(b) then
      return Rank(a) < Rank(b)
    elseif a.left and a.left ~= b.left then
      return a.left < b.left
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.who < b.who
  end)

  return list
end

-- What this character can make right now. All transmutes share one cooldown, so only the one that brings the most is in here.
function TP.ReadyCrafts()
  local list, transmute = {}, nil

  for _, one in ipairs(TP.Cooldowns()) do
    if not one.ready then
      -- not now
    elseif one.trade ~= "alchemy" or one.spell == RESEARCH then
      list[#list + 1] = one
    elseif not transmute then
      transmute = #list + 1
      list[transmute] = one
    elseif (one.state.profit or 0) > (list[transmute].state.profit or 0) then
      list[transmute] = one
    end
  end

  return list
end

-- Puts one into the queue, or everything that's ready. What's in there already isn't added again.
function TP.QueueSlow(one)
  local there, count = {}, 0

  for _, job in ipairs(TP.Queue()) do
    there[job.recipe.spell] = true
  end

  for _, craft in ipairs(one and { one } or TP.ReadyCrafts()) do
    if craft.recipe and not there[craft.spell] then
      TP.QueueAdd(craft.recipe, 1)
    end

    count = count + 1
  end

  return count
end

-- Taking things apart. { item, name, count, kind = "ore", "herb" or "open", macro = what a click does, or nil and why, and the same in two words }
function TP.TakeApart()
  local ranks, all, byItem = {}, {}, {}

  for _, trade in ipairs(TP.Trades()) do
    ranks[trade.name] = trade.rank or 1
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local link = GetContainerItemLink(bag, slot)
      local item = link and tonumber(match(link, "item:(%d+)"))
      local _, count, locked, _, _, opens = GetContainerItemInfo(bag, slot)
      local kind = item and (ORES[item] and ranks.jewelcrafting and "ore" or HERBS[item] and ranks.inscription and "herb" or opens and "open") or nil

      if kind then
        local one = byItem[item]
        local least = kind == "open" and 1 or FIVE

        if not one then
          one = { item = item, link = link, name = match(link, "%[(.-)%]") or "?", count = 0, kind = kind }
          byItem[item], all[#all + 1] = one, one
        end

        one.count = one.count + (count or 1)

        if not one.bag and not locked and (count or 1) >= least then
          one.bag, one.slot = bag, slot
        end
      end
    end
  end

  for _, one in ipairs(all) do
    local spell = one.kind == "ore" and PROSPECT or one.kind == "herb" and MILL or nil
    local skill = (one.kind == "ore" and ORES or one.kind == "herb" and HERBS or {})[one.item] or 0
    local rank = one.kind == "ore" and ranks.jewelcrafting or one.kind == "herb" and ranks.inscription or 0
    local name = spell and GetSpellInfo(spell)

    if one.kind ~= "open" and rank < skill then
      one.why, one.brief = format("needs %d %s", skill, one.kind == "ore" and "Jewelcrafting" or "Inscription"), format("skill %d", skill)
    elseif not one.bag then
      one.why = one.count >= FIVE and "stack them first" or "five are needed"
      one.brief = one.count >= FIVE and "stack them" or "5 needed"
    elseif spell and not name then
      one.why, one.brief = "you don't have the spell", "no spell"
    else
      one.macro = format("%s/use %d %d", spell and "/cast " .. name .. "\n" or "", one.bag, one.slot)
    end
  end

  table.sort(all, function(a, b)
    if (a.macro ~= nil) ~= (b.macro ~= nil) then
      return a.macro ~= nil
    elseif a.count ~= b.count then
      return a.count > b.count
    end

    return a.name < b.name
  end)

  return all
end

-- what comes out of it goes into your bags by itself
local lootUntil = 0

function TP.LootThis()
  lootUntil = GetTime() + LOOT
end

TP.On("LOOT_OPENED", function()
  if GetTime() < lootUntil then
    for index = GetNumLootItems(), 1, -1 do
      LootSlot(index)
    end
  end
end)

-- One thing out of another, like Eternal Life into Eternal Fire: the shortest way from something that you have to what you need, four steps at most. Returns { { recipe, count }, ... } in the order
-- in which they're made and the number of what it begins with, or nil.
function TP.WayTo(item, count)
  local line, seen, at = { { item = item, count = count, steps = {} } }, { [item] = true }, 1

  while line[at] do
    local one = line[at]

    at = at + 1

    for _, recipe in ipairs(TP.Turns(one.item)) do
      local from, need = recipe.parts[1][1], recipe.parts[1][2]
      local times = ceil(one.count / recipe.low)

      if not seen[from] and not TP.Cooldown(recipe.spell) and (times == 1 or not TP.IsSlow(recipe.spell)) then
        local have, stored = TP.Have(from)
        local steps = { { recipe = recipe, count = times } }

        for _, step in ipairs(one.steps) do
          steps[#steps + 1] = step
        end

        if have + stored >= times * need then
          return steps, from, times * need
        elseif #steps < 4 then
          seen[from], line[#line + 1] = true, { item = from, count = times * need, steps = steps }
        end
      end
    end
  end
end

-- "5 h 12 min"
function TP.Until(seconds)
  if seconds >= 86400 then
    return format("%d d %d h", floor(seconds / 86400), floor(seconds % 86400 / 3600))
  elseif seconds >= 3600 then
    return format("%d h %d min", floor(seconds / 3600), floor(seconds % 3600 / 60))
  end

  return format("%d min", max(1, ceil(seconds / 60)))
end
