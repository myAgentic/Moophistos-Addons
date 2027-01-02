-- Professions: every recipe of this character, what's missing for it, what it costs and brings, and one queue for all professions together. The game
-- only tells about a profession while it's open. So the panel opens it for a moment without the game's window, reads it, and remembers.

local ADDON, TP = ...

local ceil, floor, huge, max, min = math.ceil, math.floor, math.huge, math.max, math.min
local format, gmatch, gsub, lower, match = string.format, string.gmatch, string.gsub, string.lower, string.match

local OPENS = 3                         -- seconds for a profession to open. Then the game wants a click for it.
local BEGINS = 2.5                      -- seconds for a first sign that the game is making something. Then it wants another click.
local SENT = 8                          -- and so many when the server has been asked for it, because it can be slow
local RESTS = 30                        -- seconds that a profession stays open in secret while the queue is in sight
local DAY = 86400

-- { its name here, the spell that opens it, icon, the spell whose name the game writes over it }
TP.TRADES = {
  { "alchemy", 2259, "Trade_Alchemy" }, { "blacksmithing", 2018, "Trade_BlackSmithing" }, { "enchanting", 7411, "Trade_Engraving" }, { "engineering", 4036, "Trade_Engineering" },
  { "inscription", 45357, "INV_Inscription_Tradeskill01" }, { "jewelcrafting", 25229, "INV_Misc_Gem_01" }, { "leatherworking", 2108, "Trade_LeatherWorking" },
  { "mining", 2656, "Trade_Mining", 2575 }, { "tailoring", 3908, "Trade_Tailoring" }, { "cooking", 2550, "INV_Misc_Food_15" }, { "firstaid", 3273, "Spell_Holy_SealOfSacrifice" },
}

local byName, byLine = {}, {}

-- the names of the professions in the game's own language
local function Learn()
  for _, trade in ipairs(TP.TRADES) do
    if not trade.spell then
      trade.spell = (GetSpellInfo(trade[2]))
      trade.title = trade[4] and (GetSpellInfo(trade[4])) or trade.spell or trade[1]
      byName[trade[1]] = trade

      if trade.spell then
        byLine[trade.spell], byLine[trade.title] = trade, trade
      end
    end
  end
end

function TP.Trade(name)
  Learn()

  return byName[name]
end

local function Store()
  if type(TP.me.crafts) ~= "table" then
    TP.me.crafts = {}
  end

  return TP.me.crafts
end

-- The professions of this character: { name, title, icon, rank, top, seen = when its recipes were read, count = how many it has }
function TP.Trades()
  local list, ranks = {}, {}

  Learn()

  for index = 1, GetNumSkillLines and GetNumSkillLines() or 0 do
    local name, header, _, rank, _, _, top = GetSkillLineInfo(index)

    if name and not header then
      ranks[name] = { rank, top }
    end
  end

  for _, trade in ipairs(TP.TRADES) do
    -- a spell can only be asked for by its name when it's in your spellbook
    if trade.spell and GetSpellInfo(trade.spell) then
      local known, skill = Store()[trade[1]], ranks[trade.title]

      list[#list + 1] = { name = trade[1], title = trade.title, icon = trade[3], rank = skill and skill[1] or known and known.rank, top = skill and skill[2] or known and known.top, seen = known
        and known.seen, count = known and known.count or 0 }
    end
  end

  return list
end

-- Reading

local own = false                       -- this panel has opened the profession, so it's without the game's window and without filters
local readAt = 0
local version = 0                       -- goes up when there are other recipes than before

-- A profession can have hundreds of recipes, and the game wants a dozen questions for each of them. So it's read a few at a time, a part with each picture, and nobody feels it.
local ASKS = 400                        -- so many questions for one picture
local WHOLE, SHORT = 13, 3              -- a recipe takes about that many, and one that has been read since the login only a few
local TURNS = 4                         -- so often it begins once more when the game has changed something meanwhile

local reading                           -- { trade, line, rank, top, own, index, list, count, whole, dones = who waits for it, stale = begin once more, turns }
local seen = {}                         -- spell -> what's in front of its color in its text, and what's behind it. Only since the login: a patch can change the materials.

-- what the texts of two recipes have in common when only the color is another one, and the color
local function Apart(text)
  local front, kind, rest = match(text, "^(%d+|%d+|%d+|)([^|]*)(|.*)$")

  return front and front .. rest or text, kind
end

-- the recipe at this place of the list. Returns how many questions that took
local function ReadOne(one, index)
  local name, kind = GetTradeSkillInfo(index)

  if not name or kind == "header" or kind == "subheader" then
    return 1
  end

  local recipe = GetTradeSkillRecipeLink(index)
  local spell = tonumber(match(recipe or "", "enchant:(%d+)"))
  local known = spell and seen[spell]

  if known and known[3] == name then
    one.list[spell], one.count = known[1] .. (kind or "?") .. known[2], one.count + 1
    TP.SawCooldown(spell, name, one.trade, GetTradeSkillCooldown(index))

    return SHORT
  end

  local made = GetTradeSkillItemLink(index)
  local low, high = GetTradeSkillNumMade(index)
  local parts, fine = {}, true

  spell = spell or tonumber(match(made or "", "enchant:(%d+)"))

  for at = 1, GetTradeSkillNumReagents(index) do
    local _, _, need = GetTradeSkillReagentInfo(index, at)
    local id = match(GetTradeSkillReagentItemLink(index, at) or "", "item:(%d+)")

    parts[at] = format("%s*%d", id or "0", need or 0)
    fine = fine and id ~= nil and need ~= nil
  end

  if spell and fine then
    local front = format("%s|%d|%d|", match(made or "", "item:(%d+)") or "0", max(1, low or 1), max(1, high or low or 1))
    local rest = format("|%s|%s", table.concat(parts, ","), name)

    -- without the link to what it makes the game isn't done with it yet
    seen[spell] = made and { front, rest, name } or nil
    one.list[spell], one.count = front .. (kind or "?") .. rest, one.count + 1
    TP.SawCooldown(spell, name, one.trade, GetTradeSkillCooldown(index))
  else
    one.whole = false                   -- the game doesn't know all of the materials yet, a moment later it does
  end

  return WHOLE
end

-- all of it has been read: what's other than before? Returns false when there was nothing in it
local function Keep(one)
  local old, list, count = Store()[one.trade], one.list, one.count
  local news, hues = not old, {}

  if count == 0 then
    return false
  elseif old and (not one.own or not one.whole) then
    -- somebody has it open, perhaps with a filter: what's missing here isn't gone. The same when the game didn't know all of it.
    for spell, text in pairs(old.list) do
      if not list[spell] then
        list[spell], count = text, count + 1
      end
    end
  end

  for spell, text in pairs(old and list or {}) do
    local before = old.list[spell]

    if not before then
      news = true
    elseif before ~= text then
      local is, kind = Apart(text)
      local was, color = Apart(before)

      news = news or is ~= was or kind == "trivial" or color == "trivial"
      hues[spell] = kind
    end
  end

  news = news or old.count ~= count
  Store()[one.trade] = { rank = one.rank, top = one.top, seen = time(), count = count, list = list }
  readAt = GetTime()

  if news then
    version = version + 1
    TP.Turn()
    TP.NewRecipes()
  elseif next(hues) then
    -- Only easier than before, like after every few points of skill. For that nothing has to be put together anew.
    TP.Recolor(hues)
    TP.Turn()
  end

  return true
end

local function Ended(one, trade, whole)
  if reading == one then
    reading = nil
  end

  for _, done in ipairs(one.dones) do
    done(trade, whole)
  end
end

local function Begun(one)
  one.index, one.list, one.count, one.whole, one.stale, one.all = 1, {}, 0, true, nil, GetNumTradeSkills() or 0
end

local function ReadOn(one)
  if reading ~= one then
    return
  end

  local line, rank, top = GetTradeSkillLine()

  -- somebody has shut it, or has opened another one
  if line ~= one.line or IsTradeSkillLinked and IsTradeSkillLinked() then
    return Ended(one)
  elseif one.stale or GetNumTradeSkills() ~= one.all then
    one.turns = one.turns + 1

    if one.turns <= TURNS then
      Begun(one)
    else
      -- it doesn't come to rest. What has been read counts, and nothing that's missing is taken away.
      one.stale, one.all, one.whole = nil, GetNumTradeSkills(), false
    end
  end

  local asks = 0

  while one.index <= one.all and asks < ASKS do
    asks = asks + ReadOne(one, one.index)
    one.index = one.index + 1
  end

  if one.index <= one.all then
    return TP.After(0, function() ReadOn(one) end)
  end

  one.rank, one.top = rank, top

  if Keep(one) then
    Ended(one, one.trade, one.whole)
  else
    Ended(one)
  end
end

-- Reads the profession that's open. done(trade, whole), without anything when that wasn't possible. whole: the game knew all of the materials.
local function Read(done)
  local line = GetTradeSkillLine()
  local trade = byLine[line or ""]
  local before = reading

  done = done or function() end

  if IsTradeSkillLinked and IsTradeSkillLinked() or not trade then
    return done()
  elseif before and before.line == line then
    before.dones[#before.dones + 1], before.stale = done, true
    return
  end

  reading = { trade = trade[1], line = line, own = own, turns = 0, dones = { done } }
  Begun(reading)

  if before then
    Ended(before)
  end

  ReadOn(reading)
end

-- Recipes, ready to be used: { spell, trade, name, item, key, low, high, kind, parts = { { id, need }, ... } }
local recipes, bySpell, byItem, turns, makers, recipesFrom = {}, {}, {}, {}, {}, nil

function TP.Recipes()
  if recipesFrom == version then
    return recipes
  end

  recipes, bySpell, byItem, turns, makers, recipesFrom = {}, {}, {}, {}, {}, version

  for trade, known in pairs(Store()) do
    if type(known) == "table" and type(known.list) == "table" and byName[trade] then
      for spell, text in pairs(known.list) do
        local item, low, high, kind, parts, name = match(text, "^(%d+)|(%d+)|(%d+)|([^|]*)|([^|]*)|(.*)$")

        if name then
          local one = { spell = spell, trade = trade, name = name, item = tonumber(item), low = tonumber(low), high = tonumber(high), kind = kind, parts = {} }

          one.key = one.item > 0 and item or nil
          one.item = one.item > 0 and one.item or nil

          for id, need in gmatch(parts, "(%d+)%*(%d+)") do
            one.parts[#one.parts + 1] = { tonumber(id), tonumber(need) }
          end

          recipes[#recipes + 1], bySpell[spell] = one, one

          if one.item then
            byItem[one.item] = byItem[one.item] or one
            makers[one.item] = makers[one.item] or {}
            tinsert(makers[one.item], one)
          end

          if one.item and #one.parts == 1 then
            turns[one.item] = turns[one.item] or {}
            tinsert(turns[one.item], one)
          end
        end
      end
    end
  end

  table.sort(recipes, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.spell < b.spell
  end)

  return recipes
end

-- the same recipes, only their colors are other ones: spell -> color
function TP.Recolor(hues)
  if recipesFrom == version then
    for spell, kind in pairs(hues) do
      if bySpell[spell] then
        bySpell[spell].kind = kind
      end
    end
  end
end

function TP.Recipe(spell)
  TP.Recipes()

  return bySpell[spell]
end

-- the recipe that makes an item, if you know one
function TP.MadeBy(item)
  TP.Recipes()

  return byItem[item]
end

-- all recipes of yours that make an item, always in the same order
function TP.MakersOf(item)
  TP.Recipes()

  local list = makers[item] or {}

  if not list.sorted then
    table.sort(list, function(a, b) return a.spell < b.spell end)
    list.sorted = true
  end

  return list
end

-- the recipes that make this item out of only one other thing, like a transmute
function TP.Turns(item)
  TP.Recipes()

  return turns[item] or {}
end

function TP.IsTormented(recipe)
  return match(lower(recipe.name), "tormented") ~= nil
end

function TP.Average(recipe)
  return (recipe.low + recipe.high) / 2
end

-- What one piece of a material costs: at a vendor when one has it, or at the auction house. Returns the price and whether that's a vendor.
function TP.MaterialCost(id)
  local vendor, house = TP.AtVendors(id), TP.Costs(tostring(id))

  if vendor and (not house or vendor <= house) then
    return vendor, true
  end

  return house, false
end

local states, statesAt = {}, nil

-- About a recipe right now: { can = how often with what's in your bags, with = how often with your banks as well, cost, value = what all of it brings after the
-- fee, profit }. A sum that nobody knows is nil.
function TP.RecipeState(recipe)
  if statesAt ~= TP.turn then
    states, statesAt = {}, TP.turn
  end

  local state = states[recipe.spell]

  if state then
    return state
  end

  local can, with, cost = huge, huge, 0

  for _, part in ipairs(recipe.parts) do
    local have, stored = TP.Have(part[1])
    local price = TP.MaterialCost(part[1])

    can, with = min(can, floor(have / part[2])), min(with, floor((have + stored) / part[2]))
    cost = cost and price and cost + price * part[2] or nil
  end

  local value = recipe.key and TP.Fair(recipe.key)

  value = value and TP.Net(value * TP.Average(recipe)) or nil
  state = { can = can == huge and 0 or can, with = with == huge and 0 or with, cost = cost, value = value, profit = cost and value and value - cost or nil }
  states[recipe.spell] = state

  return state
end

-- The queue: { { spell, count = how often it's still to be made, from = the contract that wants it }, ... }

local function Queue()
  if type(TP.me.queue) ~= "table" then
    TP.me.queue = {}
  end

  return TP.me.queue
end

-- with the recipe of each, and without those that you've unlearned
function TP.Queue()
  local list = {}

  for _, one in ipairs(Queue()) do
    local recipe = TP.Recipe(one.spell)

    if recipe then
      list[#list + 1] = { recipe = recipe, count = one.count, from = one.from, state = TP.RecipeState(recipe), one = one }
    end
  end

  return list
end

function TP.QueueAdd(recipe, count, from)
  count = max(1, floor(count or 1))

  for _, one in ipairs(Queue()) do
    if one.spell == recipe.spell then
      one.count, one.from = one.count + count, from or one.from
      return TP.Turn()
    end
  end

  Queue()[#Queue() + 1] = { spell = recipe.spell, count = count, from = from }
  TP.Turn()
end

-- count = 0 takes it off
function TP.QueueSet(spell, count)
  for index, one in ipairs(Queue()) do
    if one.spell == spell then
      if count > 0 then
        one.count = floor(count)
      else
        table.remove(Queue(), index)
      end

      return TP.Turn()
    end
  end
end

function TP.QueueClear()
  TP.me.queue = {}
  TP.Turn()
end

-- Everything that the queue needs: { { id, need, have, stored, missing, make = the recipe of yours that makes it, price, vendor }, ... }, what's missing comes
-- first. What the queue makes itself doesn't have to be bought.
function TP.QueueNeeds()
  local need, made, list = {}, {}, {}

  for _, one in ipairs(TP.Queue()) do
    if one.recipe.item then
      made[one.recipe.item] = (made[one.recipe.item] or 0) + one.count * TP.Average(one.recipe)
    end

    for _, part in ipairs(one.recipe.parts) do
      need[part[1]] = (need[part[1]] or 0) + part[2] * one.count
    end
  end

  for id, count in pairs(need) do
    local have, stored = TP.Have(id)
    local price, vendor = TP.MaterialCost(id)
    local open = max(0, count - floor(made[id] or 0))
    local name = TP.Thing(tostring(id))
    local coming = name and TP.Coming(name) or 0

    list[#list + 1] = { id = id, name = name or "Item " .. id, need = count, have = have, stored = stored, coming = coming, made = made[id], get = min(stored, max(0, open - have)), missing =
      max(0, open - have - stored - coming), make = TP.MadeBy(id), price = price, vendor = vendor }
  end

  table.sort(list, function(a, b)
    if (a.missing > 0) ~= (b.missing > 0) then
      return a.missing > 0
    elseif (a.get > 0) ~= (b.get > 0) then
      return a.get > 0
    end

    return a.name < b.name
  end)

  return list
end

-- does something in the queue need a material with this name, for itself or for one of its parts?
function TP.QueueWants(name)
  for id in pairs(TP.QueueUses()) do
    if TP.Thing(tostring(id)) == name then
      return true
    end
  end

  return false
end

-- the first of the steps that can be made with what's in your bags, and how often. Something with a cooldown only once, and not before that's over.
local function Ready()
  for _, step in ipairs(TP.QueuePlan().make) do
    local spell, state = step.recipe.spell, TP.RecipeState(step.recipe)

    if state.can > 0 and not TP.Cooldown(spell) then
      return { recipe = step.recipe, count = step.count, state = state }, min(step.count, state.can, TP.IsSlow(spell) and 1 or huge)
    end
  end
end

TP.QueueReady = Ready

-- Opening a profession without its window

local hushed = false

local function Hush(on)
  if on and not hushed and UIParent:IsEventRegistered("TRADE_SKILL_SHOW") then
    hushed = true
    UIParent:UnregisterEvent("TRADE_SKILL_SHOW")
  elseif not on and hushed then
    hushed = false
    UIParent:RegisterEvent("TRADE_SKILL_SHOW")
  end
end

local function Watched()
  return TradeSkillFrame ~= nil and TradeSkillFrame:IsVisible() and true or false
end

-- the profession that's open right now, whoever has opened it
local function Line()
  local line = GetTradeSkillLine()

  return byLine[line or ""] and byLine[line][1] or nil
end

local function Unfilter()
  SetTradeSkillSubClassFilter(0, 1, 1)
  SetTradeSkillInvSlotFilter(0, 1, 1)
  SetTradeSkillItemLevelFilter(0, 0)
  SetTradeSkillItemNameFilter("")
  TradeSkillOnlyShowMakeable(false)
  ExpandTradeSkillSubClass(0)
end

local opening                           -- { trade, at, done(ok) }

-- Does the game want a click for every profession that's opened? Once it has said so that's remembered, because each time that somebody asks without one it writes an error.
local function Strict(on)
  if on then
    TP.opt.clicks = true
  end

  return TP.opt.clicks == true
end

local function Opened(ok)
  local one = opening

  opening = nil
  Hush(false)

  if one then
    TP.Safe(one.done, ok)
  end
end

-- Without a click the game says no the first time, and that's how we find out. The list for bug reports would take that for an error, so it doesn't listen meanwhile.
local function Try(spell)
  local report = MooHerd and MooHerd.reportFrame
  local off = {}

  for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
    if report and report:IsEventRegistered(event) then
      report:UnregisterEvent(event)
      off[#off + 1] = event
    end
  end

  local ok, why = pcall(CastSpellByName, spell)

  for _, event in ipairs(off) do
    report:RegisterEvent(event)
  end

  if not ok then
    error(why, 0)
  end
end

-- alone: nobody has clicked for it
local function Open(trade, done, alone)
  if Line() == trade then
    return done(true)
  elseif opening and opening.trade == trade then
    -- it's on its way already, and asking a second time would only close it again
    opening.done = done
    return
  end

  opening = { trade = trade, at = GetTime(), done = done }
  Hush(not Watched())
  own = not Watched()

  if alone then
    Try(TP.Trade(trade).spell)
  else
    CastSpellByName(TP.Trade(trade).spell)
  end
end

local function Shut()
  if own and not Watched() and Line() then
    CloseTradeSkill()
  end

  own = false
end

-- Reads all professions, one after the other: job = { list, at, more = true: it needs another click for the next one }
local job

function TP.ReadingTrades()
  return job
end

local ReadNext                          -- ReadNext(true) right after a click

local function ReadTrade(tries)
  Read(function(_, whole)
    -- names of materials that the game has never seen come from the server
    if not whole and tries < 6 then
      return TP.After(0.5, function() ReadTrade(tries + 1) end)
    end

    if job then
      job.at = job.at + 1
      TP.After(0.2, function() ReadNext() end)
    end

    TP.Changed()
  end)
end

function ReadNext(click)
  local trade = job and job.list[job.at]

  if not job then
    return
  elseif not trade then
    Shut()

    local count = #TP.Recipes()

    job = nil
    TP.Tell(format("I know %s now.", TP.Plural(count, "recipe")))
    return TP.Changed()
  end

  if Strict() and not click and Line() ~= trade.name then
    job.more = true

    return TP.Changed()
  end

  job.more = false
  Open(trade.name, function(ok)
    if ok then
      Unfilter()
      ReadTrade(1)
    else
      job.more = true                   -- the game wants a click for this one
      TP.Changed()
    end
  end, not click)
end

-- Only after a click. Returns false and why not.
function TP.ReadTrades()
  if job and job.more then
    ReadNext(true)
    return true
  elseif job then
    return false, "One moment, I'm already reading."
  elseif UnitAffectingCombat("player") then
    return false, "Not during a fight."
  end

  local list = TP.Trades()

  if not list[1] then
    return false, "This character has no profession yet."
  end

  job = { list = list, at = 1 }
  ReadNext(true)
  TP.Changed()

  return true
end

-- Making things

-- what's being made: { spell, name, left, all, made, at = the last sign of life, cast = its name in the game's events, sent = the server has been asked, picks = it
-- waits for a click on the item that it goes onto, started, words = what the game has said against it }
local run
local lost                              -- the last one that was given up without a sign. When it begins after all, it goes on.
local again                             -- until when the profession stays open for one more click, because the game wants one
local trail                             -- the last steps, for a report
local ONCE = "Click once more."

function TP.Making()
  return run
end

local function Note(text)
  trail = trail and #trail < 400 and trail .. ", " .. text or text
end

-- how the last one went, in a few words
function TP.CraftTrail()
  return trail and "craft: " .. trail or nil
end

-- what the game has against it, in its own words: "Requires Anvil"
local function Reason(one)
  return one.words and format("The game says: %s.", (gsub(one.words, "[%.!%s]+$", ""))) or nil
end

-- has the game asked for one more click?
function TP.CraftAgain()
  return again ~= nil and not run
end

local Ahead, resting

-- Afterwards. The hidden profession closes when nothing else comes, or the next click on it in your spellbook would only close it. While you look at the queue it
-- stays open for a while, and the one for the next thing opens already, so that this only takes one click.
local function Rest()
  local mine, till = {}, GetTime() + RESTS

  local function Look()
    if resting ~= mine or run or job then
      return
    elseif opening or reading or GetTime() < till and (again or TP.QueueInSight() and Ready()) then
      return TP.After(1, Look)
    end

    again, resting = nil, nil
    Shut()
    TP.Changed()
  end

  resting = mine
  -- the game only tells a cooldown while that profession is open, so the next one waits for that
  local function Next()
    if resting == mine and reading then
      TP.After(0.1, Next)
    elseif resting == mine then
      Ahead()
    end
  end

  TP.After(TP.WaitsForCooldown() and 1.3 or 0.5, Next)
  TP.After(3, Look)
end

local function Done(why)
  local one = run

  run = nil

  if one then
    Note(why or "done")

    if one.made > 0 then
      TP.Tell(format("Made %s%s.%s", one.name, one.made > 1 and " " .. one.made .. " times" or "", why and " " .. why or ""))
    elseif why then
      TP.Tell(why == ONCE and "The game wants one more click for this." or why, true)
    end

    lost = not one.started and one or nil
    again = why == ONCE and GetTime() + RESTS or nil
    TP.Turn()
    Rest()
  end
end

local function Find(spell)
  for index = 1, GetNumTradeSkills() do
    local _, kind = GetTradeSkillInfo(index)

    if kind ~= "header" and tonumber(match(GetTradeSkillRecipeLink(index) or "", "enchant:(%d+)")) == spell then
      return index
    end
  end
end

-- Is the game making it? It says so itself, or what's in the way. An enchant first waits for a click on the item that it goes onto, for as long as that takes.
local function Listen(mine)
  if run ~= mine then
    return
  end

  local now = GetTime()

  if mine.started then
    -- a row that has ended without a word, because somebody has closed the profession
    if UnitCastingInfo("player") then
      mine.at = now
    elseif now - mine.at > SENT then
      return Done(Reason(mine) or "It stopped.")
    end
  elseif SpellIsTargeting() or StaticPopup_Visible("REPLACE_ENCHANT") then
    if not mine.picks then
      mine.picks = true
      Note("asks for an item")
      TP.Changed()
    end

    mine.at, mine.words = now, nil
  elseif mine.words and now - mine.at > 0.6 then
    return Done(Reason(mine))
  elseif now - mine.at > (mine.sent and SENT or BEGINS) then
    return Done(mine.picks and "You haven't picked an item for it." or ONCE)
  end

  TP.After(0.2, function() Listen(mine) end)
end

local function Make()
  if not run then
    return
  end

  local index = Find(run.spell)

  if not index then
    Unfilter()
    index = Find(run.spell)
  end

  if not index then
    return Done("This recipe isn't there. Press \"Read my professions\".")
  end

  local mine = run

  mine.at, mine.words = GetTime(), nil
  Note("asked")
  SelectTradeSkill(index)
  DoTradeSkill(index, mine.left)
  Listen(mine)
end

-- the game says right away when it wants a click for something
for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
  TP.On(event, function(addon)
    if addon == ADDON and opening then
      Strict(true)
      Opened(false)
    elseif addon == ADDON and run and not run.started then
      Done(ONCE)
    end
  end)
end

-- opens the profession of the next thing in the queue
function Ahead()
  local one = not Strict() and not run and not job and not opening and TP.QueueInSight() and not UnitAffectingCombat("player") and Ready()

  if one and Line() ~= one.recipe.trade and not Watched() then
    Open(one.recipe.trade, function(ok)
      if not ok then
        Strict(true)
      end

      TP.Changed()
    end, true)
  end
end

-- you've just clicked your way to the queue
function TP.QueueOpened()
  if not run and not job and not opening then
    Rest()
  end
end

-- and away from the page
function TP.QueueClosed()
  if not run and not job and not opening then
    again = nil
    Shut()
  end
end

-- what's in the way of making something right now
local function Busy()
  -- reading that waits for a click doesn't have to be finished first
  if job and job.more then
    job = nil
  end

  if run then
    return "One moment, I'm still making " .. run.name .. "."
  elseif job then
    return "One moment, I'm reading your professions."
  elseif UnitAffectingCombat("player") then
    return "Not during a fight."
  end
end

local function Begin(recipe, count)
  again, lost, trail = nil, nil, nil
  run = { spell = recipe.spell, name = recipe.name, left = count, all = count, made = 0, at = GetTime(), cast = GetSpellInfo(recipe.spell) or recipe.name }
  Note(format("%s x%d, %s %s", recipe.name, count, recipe.trade, Line() == recipe.trade and "is open" or "opens"))

  Open(recipe.trade, function(ok)
    if ok then
      Make()
    else
      Done(ONCE)
    end
  end)
  TP.Changed()

  return true
end

-- Makes the next thing in the queue, as often as your materials allow. Only after a click. Returns false and why not.
function TP.CraftNext()
  local why = Busy()
  local one, count = Ready()

  if why then
    return false, why
  elseif not one then
    return false, TP.Queue()[1] and "Your bags don't have the materials for anything in the queue." or "The queue is empty."
  end

  return Begin(one.recipe, count)
end

-- The same for one recipe, without the queue: so often, or as often as your bags allow
function TP.CraftThis(recipe, count)
  local why = Busy()
  local can, wait = TP.RecipeState(recipe).can, TP.Cooldown(recipe.spell)

  if why then
    return false, why
  elseif wait then
    return false, format("%s is ready again in %s.", recipe.name, TP.Until(wait))
  elseif can < 1 then
    return false, "Your bags don't have the materials for this."
  end

  return Begin(recipe, min(max(1, count or 1), can, TP.IsSlow(recipe.spell) and 1 or huge))
end

function TP.StopCrafting()
  if run then
    StopTradeSkillRepeat()
    Done("Stopped.")
  end
end

TP.On("TRADE_SKILL_SHOW", function()
  Learn()

  if reading then
    reading.stale = true
  end

  if opening then
    if Line() == opening.trade then
      Opened(true)
    end
  elseif not own then
    TP.After(0.3, function() Read() end)
  end
end)

TP.On("TRADE_SKILL_UPDATE", function()
  -- it may have another order now
  if reading then
    reading.stale = true
  end

  -- somebody has the game's own window open
  if TP.me and not opening and not job and not run and GetTime() - readAt > 2 then
    readAt = GetTime()
    TP.After(0.5, function()
      if Line() then
        Read()
      end
    end)
  end
end)

TP.On("UNIT_SPELLCAST_SENT", function(unit, spell)
  if unit == "player" and run and spell == run.cast and not run.started then
    run.sent, run.at = true, GetTime()
    Note("sent")
  end
end)

TP.On("UNIT_SPELLCAST_START", function(unit, spell)
  if unit ~= "player" then
    return
  end

  -- slower than I've waited for it, but it goes on
  if not run and lost and spell == lost.cast and GetTime() - lost.at < 20 then
    run, lost, again = lost, nil, nil
    run.at = GetTime()
    Listen(run)
  end

  if run and spell == run.cast then
    if not run.started then
      Note("begun")
    end

    run.started, run.at, run.words = true, GetTime(), nil
    TP.Changed()
  end
end)

-- what the game writes in red at the top of the screen, like "Requires Anvil"
TP.On("UI_ERROR_MESSAGE", function(text)
  if run and type(text) == "string" and text ~= "" then
    run.words = text
    Note("the game: " .. text)
  end
end)

TP.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
  if unit ~= "player" or not TP.me then
    return
  end

  -- something with a cooldown: a moment later the game knows until when
  local slow, trade = TP.SlowOne(spell)

  if slow then
    -- what's being read right now would find it without a cooldown, because the server hasn't told it yet
    if reading then
      Ended(reading)
    end

    TP.MadeSlow(slow)
    TP.After(1, function()
      if Line() == trade then
        Read()
      end
    end)
  end

  -- what you make by hand counts for the queue, too
  for _, one in ipairs(Queue()) do
    if GetSpellInfo(one.spell) == spell or (TP.Recipe(one.spell) or {}).name == spell then
      TP.QueueSet(one.spell, one.count - 1)
      break
    end
  end

  if run and spell == run.cast then
    run.started, run.at, run.made, run.left = true, GetTime(), run.made + 1, run.left - 1

    if run.left <= 0 then
      Done()
    end

    TP.Changed()
  end
end)

for _, event in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do
  TP.On(event, function(unit, spell)
    if unit == "player" and run and spell == run.cast then
      -- the next cast of a row can fail for a moment and then go on
      local mine, made = run, run.made

      TP.After(1, function()
        if run == mine and run.made == made and (mine.started or mine.words) then
          Done(Reason(mine) or "It was interrupted.")
        end
      end)
    end
  end)
end

-- Materials for the queue out of the banks, also those that parts of it are made of. Returns false and why not.
function TP.FetchForQueue()
  local want, some = {}, false

  for id, count in pairs(TP.QueuePlan().fetch) do
    want[id], some = count, true
  end

  if not some then
    return false, "Your banks have nothing for this queue."
  end

  return TP.Fetch(want, function(ok, why, got)
    TP.Tell(ok and format("Got %s out of your banks.", TP.Plural(got or 0, "thing")) or format("%s%s", (got or 0) > 0 and format("Got %s. ", TP.Plural(got, "thing")) or "", why or ""), not ok)
  end)
end

-- a lasso for everything that's still missing and that somebody may sell. Returns how many there are now.
function TP.LassoForQueue()
  local count = 0

  for _, one in ipairs(TP.QueuePlan().buy) do
    if not one.vendor and one.price then
      TP.SetWare(one.name, max(100, ceil(TP.Round(one.price * 1.2) / 100) * 100), one.count, true)
      count = count + 1
    end
  end

  return count
end

-- Contracts from the call board that want something made: as soon as you've taken one, it goes into the queue, if you like. Each of them only once, so that
-- what you take off the queue stays off. The same contract can come back after the daily reset, and then it counts as a new one.
local logged = false                    -- the quest log has come from the server

-- contracted: title/item -> when it went into the queue, below zero as soon as that quest has left the log
local function Forget()
  local reset = time() + (GetQuestResetTime and GetQuestResetTime() or 0) - DAY
  local there, folded = {}, false

  for index = 1, (GetNumQuestLogEntries()) do
    local title, _, _, _, header, closed = GetQuestLogTitle(index)

    if header then
      folded = folded or closed and true or false
    elseif title then
      there[title], logged = true, true
    end
  end

  for key, when in pairs(TP.me.contracted) do
    local here = there[match(key, "^(.*)/") or key]

    -- the game doesn't tell what's in a part of the log that is folded up
    if when > 0 and logged and not folded and not here then
      when = -when
    end

    if when < 0 and -when < reset then
      when = nil
    elseif when < 0 and here then
      when = -when                      -- taken once more on the same day
    end

    TP.me.contracted[key] = when
  end
end

-- Returns how many came into the queue, and why the others didn't: { words, ... }
local function Contracts()
  local added, why = 0, {}

  if type(TP.me.contracted) ~= "table" then
    TP.me.contracted = {}
  end

  if not TP.opt.trade then
    return added, why
  end

  Forget()

  for _, item in ipairs((TP.QuestItems(true, true))) do
    local quest

    for _, one in ipairs(item.quests) do
      quest = quest or one.profession and one or nil
    end

    if quest and item.missing <= 0 then
      why[#why + 1] = format("You have all %d %s already, in your bags or in a bank.", item.need, item.name)
    elseif quest then
      local key, recipe = quest.title .. "/" .. item.name, nil

      for _, one in ipairs(TP.Recipes()) do
        if one.item and (one.item == TP.Id(item.key) or (TP.Thing(one.key)) == item.name or lower(one.name) == lower(item.name)) then
          recipe = one
          break
        end
      end

      if not recipe then
        why[#why + 1] = format("I don't know a recipe of yours for %s. If you have one, press \"Read my professions\" on the tab Recipes.", item.name)
      elseif not TP.me.contracted[key] then
        TP.me.contracted[key] = time()
        TP.QueueAdd(recipe, ceil(item.missing / TP.Average(recipe)), quest.title)
        TP.Say("%s wants %d %s, so it's in your queue on the page Professions.", quest.title, item.missing, item.name)
        added = added + 1
      end
    end
  end

  return added, why
end

local waiting = false

-- the quest log, the board or your recipes have changed
local function Again()
  if TP.me and TP.opt.trade and not waiting then
    waiting = true
    TP.After(2, function()
      waiting = false

      -- it says which quests are contracts, and after a login it isn't there yet
      if TP.opt.trade and not TP.Board() then
        TP.AskBoard()
      end

      Contracts()
    end)
  end
end

TP.On("QUEST_LOG_UPDATE", Again)
TP.NewRecipes = Again

function TP.QueueContracts(on)
  TP.opt.trade = on

  if on then
    TP.me.contracted = {}

    local added, why = Contracts()

    if not TP.Board() then
      TP.AskBoard()
    end

    if added == 0 then
      TP.Tell(why[1] or not TP.Board() and "Open the call board once, then I know which of your quests are its contracts." or "You haven't taken a profession contract yet. Take one from the call board, then it comes in here.")
    end
  end

  TP.Turn()
end

-- a profession that has opened too late, or not at all
local function Watch()
  if opening and GetTime() - opening.at > OPENS then
    Opened(false)
  end

  TP.After(0.3, Watch)
end

TP.OnStart(function()
  Learn()
  Watch()
  TP.OnBoard(Again)
end)
