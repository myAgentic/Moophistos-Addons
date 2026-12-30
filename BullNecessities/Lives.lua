-- Lives: what a character has done from level 1 until it died for good or went through a prestige. Every Echo that was picked, with the ones that
-- lay next to it, what was forgotten for another one, the skill tree, the ashes, and how it ended. PageWeb.lua draws it.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local concat, insert, remove = table.concat, table.insert, table.remove
local find, format, gmatch, match = string.find, string.format, string.gmatch, string.match

local MOST = 100                        -- lives that are kept of each character. One takes about 5 KB.
local LEAST = 5                         -- a life that ended before this level and without an Echo isn't worth a line
local AWAY = 255                        -- "forgotten at" for an Echo that has gone with another loadout, so it can come back
local MANY = 3                          -- when more than this many Echoes vanish at once it's no orb
local CALM = 6                          -- seconds until such a change is believed
local CARDS = 90                        -- so many cards that were rolled away are written down for one pick
local YOUNG, FULL = 3, 12               -- nobody has more Echoes than that at such a low level, so they're still those of the old life

local Lives = {}

BN.Lives = Lives
Lives.AWAY = AWAY

-- The life that goes on is BN.me.life, the past ones are in BN.me.lives, the last one first:
-- { at, from = the level when the count began, level = the highest one, played = seconds, ash, shard = what was earned, bonus = the highest bonus of the
--   contracts, contracts = how many were done, torment, deaths, by = who killed you last, place, build = its name, tree = "node.rank node ...",
--   perm = the numbers of permanent Echoes from before, picks = one text for each pick, ended, how = "death", "prestige" or "gone" }
local life
local book                              -- its picks, read: see Read
local owed = {}                         -- picks that were forgotten with an orb, and the Echo for them hasn't been chosen yet
local ending                            -- you've accepted the end, and the server hasn't sent you back to level 1 yet: { how, at }
local quiet = 0                         -- a new life has just begun: what the server said before may still be about the old one

-- A pick: { id, level, others = what lay next to it, rolled = what was rolled away before, banished, who, parent = the pick that was forgotten for
-- it, lost = the level when it was forgotten }. As a text it takes a fraction of the room.
-- who: a this addon, y you, e Ebonhold's own auto accept, o another addon, u made better with an orb, x nobody saw it

local function Write(pick)
  return format("%d;%d;%s;%s;%s;%s;%d;%d", pick.id, pick.level, concat(pick.others or {}, "."), concat(pick.rolled or {}, "."), concat(pick.banished or {}, "."),
    pick.who or "x", pick.parent or 0, pick.lost or 0)
end

local function Numbers(text)
  local list = {}

  for number in gmatch(text or "", "%d+") do
    list[#list + 1] = tonumber(number)
  end

  return list
end

local function Read(text)
  local id, level, others, rolled, banished, who, parent, lost = match(tostring(text), "^(%d+);(%d+);([%d%.]*);([%d%.]*);([%d%.]*);(%a);(%d+);(%d+)$")

  if id then
    return { id = tonumber(id), level = tonumber(level), others = Numbers(others), rolled = Numbers(rolled), banished = Numbers(banished), who = who,
      parent = tonumber(parent), lost = tonumber(lost) }
  end
end

local function ReadAll(list)
  local picks = {}

  for _, text in ipairs(type(list) == "table" and list or {}) do
    picks[#picks + 1] = Read(text)
  end

  return picks
end

local function Save(index)
  life.picks[index] = Write(book[index])
  Lives.version = (Lives.version or 0) + 1
end

local function Add(pick)
  pick.others, pick.rolled, pick.banished = pick.others or {}, pick.rolled or {}, pick.banished or {}
  book[#book + 1] = pick
  Save(#book)
  BN.Changed()

  return #book
end

local function Lose(index, level)
  book[index].lost = level
  Save(index)
end

local function Begin(level)
  life = { at = time(), from = level, level = level, played = 0, ash = 0, shard = 0, bonus = 0, contracts = 0, deaths = 0, perm = {}, picks = {} }
  book, owed, ending = {}, {}, nil
  BN.me.life = life
  Lives.version = (Lives.version or 0) + 1
end

local function Finish(how)
  life.ended, life.how, life.last, life.lastShard = time(), how, nil, nil

  if how ~= "death" then
    life.by, life.place = nil, nil
  end

  if #book > 0 or life.level >= LEAST then
    insert(BN.me.lives, 1, life)

    while #BN.me.lives > MOST do
      remove(BN.me.lives)
    end
  end
end

-- The cards on the table

local round                             -- { cards = Ebonhold's list, ids, rolled, banished, orb = it's the choice after an orb }
local taking                            -- a pick that the server hasn't answered yet
local orphan                            -- the last pick after an orb whose forgotten Echo isn't known yet: { index, at }

local function Pending()
  return BN.Part("Perks", "pendingSelectSpellId")
end

local function OrbOffer()
  return BN.Call(BN.Part("OrbService", "IsOfferPending")) and true or false
end

local function Ids(cards)
  local ids = {}

  for index, card in ipairs(cards) do
    ids[index] = card.spellId
  end

  return ids
end

-- what's in the first list and not in the second one
local function Without(list, other)
  local left, gone = {}, {}

  for _, id in ipairs(other) do
    left[id] = (left[id] or 0) + 1
  end

  for _, id in ipairs(list) do
    if (left[id] or 0) > 0 then
      left[id] = left[id] - 1
    else
      gone[#gone + 1] = id
    end
  end

  return gone
end

-- After a new start in between nobody knows any more which one was forgotten for the choice that's still open: it's the last one without a child
local function Loose(level)
  local has = {}

  for _, pick in ipairs(book) do
    has[pick.parent] = true
  end

  for index = #book, 1, -1 do
    local lost = book[index].lost

    if lost > 0 and lost ~= AWAY and lost >= level - 1 and not has[index] then
      return index
    end
  end
end

local function Took()
  local pick = taking

  taking, round = nil, nil
  life.level = max(life.level, pick.level)

  if pick.orb then
    pick.parent = remove(owed, 1) or Loose(pick.level) or 0
  end

  local index = Add(pick)

  if pick.orb and pick.parent == 0 then
    orphan = { index, GetTime() }
  end
end

-- has the server answered the last pick? When it says no, the same cards are still there.
local function Answer()
  if taking and Pending() ~= taking.id then
    if BN.Echoes.Choice() ~= taking.cards then
      Took()
    else
      taking = nil
    end
  end
end

local function Table()
  local cards = BN.Echoes.Choice()

  if not cards then
    -- between two rolls there may be nothing for a moment
    if round and not taking and GetTime() - round.at > 3 then
      round = nil
    end

    return
  elseif not round then
    round = { cards = cards, ids = Ids(cards), rolled = {}, banished = {}, orb = OrbOffer() }
  elseif round.cards ~= cards then
    local ids = Ids(cards)

    for _, id in ipairs(Without(round.ids, ids)) do
      -- a long draw for a better one, see Swap.Hunt, would fill the file with cards
      if #round.rolled < CARDS then
        insert(round.rolled, id)
      end
    end

    round.cards, round.ids = cards, ids
  else
    for index, card in ipairs(cards) do
      if round.ids[index] ~= card.spellId then
        insert(round.banished, round.ids[index])
        round.ids[index] = card.spellId
      end
    end
  end

  round.at = GetTime()
end

-- somebody has picked one: this addon, you, or another one
local function Picked(id, own)
  if not life or Pending() ~= id then
    return
  end

  Answer()
  Table()

  if not round then
    return
  end

  local rival = BN.Rival and BN.Rival("echoes")

  taking = { id = id, cards = round.cards, others = Without(round.ids, { id }), rolled = round.rolled, banished = round.banished, orb = round.orb, level = UnitLevel("player"),
    who = Lives.mine and "a" or own and "e" or rival and "o" or "y", parent = 0, lost = 0 }
end

local hooked = false

local function Hook()
  local service, perks, run, prestige = BN.Part("PerkService"), BN.Part("Perks"), BN.Part("PlayerRunService"), BN.Part("PrestigeService")

  if hooked or type(service) ~= "table" or type(service.SelectPerk) ~= "function" then
    return
  end

  hooked = true
  hooksecurefunc(service, "SelectPerk", function(id) BN.Safe(Picked, id) end)

  if type(perks) == "table" and type(perks.SelectPerk) == "function" then
    hooksecurefunc(perks, "SelectPerk", function(id) BN.Safe(Picked, id, true) end)
  end

  if type(run) == "table" and type(run.AcceptDeath) == "function" then
    hooksecurefunc(run, "AcceptDeath", function()
      BN.Safe(Lives.ReadTree)
      ending = { "death", GetTime() }
    end)
  end

  if type(prestige) == "table" and type(prestige.DoPrestige) == "function" then
    -- the last moment at which the skill tree is still there
    hooksecurefunc(prestige, "DoPrestige", function()
      BN.Safe(Lives.ReadTree)
      ending = { "prestige", GetTime() }
    end)
  end
end

-- What you really have. It tells what an orb took away, and what came without anybody seeing it.

local lastGranted, lastLocked, strange

local function Count(list, into)
  local count = 0

  for _, one in pairs(type(list) == "table" and list or {}) do
    -- the granted ones are lists by name, the locked ones are one list
    for _, echo in ipairs(one.spellId and { one } or one) do
      into[echo.spellId], count = (into[echo.spellId] or 0) + (echo.stack or 1), count + (echo.stack or 1)
    end
  end

  return count
end

-- the last pick of an Echo that's still there, or that has gone with another loadout
local function Last(id, lost)
  for index = #book, 1, -1 do
    if book[index].id == id and book[index].lost == lost then
      return index
    end
  end
end

local function Owned()
  local service = BN.Part("PerkService")
  local granted, locked = BN.Call(service and service.GetGrantedPerks), BN.Call(service and service.GetLockedPerks)

  if granted == lastGranted and locked == lastLocked or taking or ending or GetTime() < quiet then
    return
  end

  local have, fixed, known = {}, {}, {}
  local free = Count(granted, have)

  if life.level <= YOUNG and free > FULL then
    return
  elseif free + Count(locked, have) == 0 then
    -- not here yet, or it's a new life
    lastGranted, lastLocked = granted, locked
    return
  end

  Count(locked, fixed)

  for _, pick in ipairs(book) do
    if pick.lost == 0 then
      known[pick.id] = (known[pick.id] or 0) + 1
    end
  end

  for _, id in ipairs(life.perm) do
    known[id] = (known[id] or 0) + 1
  end

  local gone, new = {}, {}

  for id, count in pairs(known) do
    for _ = 1, count - (have[id] or 0) do
      gone[#gone + 1] = id
    end
  end

  for id, count in pairs(have) do
    for _ = 1, count - (known[id] or 0) do
      new[#new + 1] = id
    end
  end

  table.sort(gone)
  table.sort(new)

  -- Many at once: either a new life, and the level says so in a moment, or another loadout
  local orb = OrbOffer() or #owed > 0

  if #gone > MANY and not orb then
    strange = strange or GetTime()

    if GetTime() - strange < CALM then
      return
    end
  end

  local many, level = strange ~= nil and #gone > MANY, UnitLevel("player")

  strange, lastGranted, lastLocked = nil, granted, locked

  for _, id in ipairs(gone) do
    local index = Last(id, 0)
    local better

    if index and not many then
      -- the same Echo in a better quality: an orb has made it better
      for at, other in ipairs(new) do
        if other ~= id and BN.Echoes.Group(other) == BN.Echoes.Group(id) then
          better = remove(new, at)
          break
        end
      end
    end

    if not index then
      for at, other in ipairs(life.perm) do
        if other == id then
          remove(life.perm, at)
          break
        end
      end
    elseif better then
      Lose(index, level)
      Add({ id = better, level = level, who = "u", parent = index, lost = 0 })
    else
      Lose(index, many and AWAY or level)

      if not many then
        if orphan and GetTime() - orphan[2] < 15 then
          book[orphan[1]].parent = index
          Save(orphan[1])
          orphan = nil
        else
          insert(owed, index)
        end
      end
    end
  end

  -- they were there before the count began
  local since = #book == 0 and life.from > 1 and 0 or level

  for _, id in ipairs(new) do
    local back = Last(id, AWAY)
    local kept = 0

    for _, other in ipairs(life.perm) do
      kept = kept + (other == id and 1 or 0)
    end

    if back then
      Lose(back, 0)
    elseif (fixed[id] or 0) > kept then
      insert(life.perm, id)
    else
      Add({ id = id, level = since, who = "x", parent = 0, lost = 0 })
    end
  end

  Lives.version = (Lives.version or 0) + 1
end

-- How the life goes: level, ashes, contracts, the tree

-- what was earned, whatever was paid or offered in between
local function Earned(now, last, sum)
  now = tonumber(now) or 0

  return now, sum + (last and max(0, now - last) or now)
end

local function KeepTree()
  local ranks, sum, list = BN.Tree.Applied(), 0, {}

  if not ranks or not BN.Tree.Ready() then
    return
  end

  for id, rank in pairs(ranks) do
    if rank > 0 then
      list[#list + 1], sum = id, sum + rank
    end
  end

  -- it's there, and nothing has been bought yet
  if sum == 0 and life.tree == nil then
    life.tree, life.ranks = "", 0
    Lives.version = (Lives.version or 0) + 1
  end

  -- it only grows as long as a life goes on, so a smaller one belongs to the next
  if sum == 0 or sum <= (life.ranks or 0) then
    return
  end

  table.sort(list)

  for index, id in ipairs(list) do
    list[index] = ranks[id] > 1 and format("%d.%d", id, ranks[id]) or tostring(id)
  end

  life.tree, life.ranks = concat(list, " "), sum
  Lives.version = (Lives.version or 0) + 1
end

local LOOK = 2                          -- seconds between two looks
local beat = 0

local function Look()
  local level = UnitLevel("player") or 0
  local book_ = BN.Part("Contracts")
  local run, build = BN.Run(), BN.Build()

  if level < 1 or level > 255 then
    return
  elseif level < life.level then
    Finish(ending and ending[1] or "gone")
    Begin(level)
    lastGranted, lastLocked, strange, quiet = nil, nil, nil, GetTime() + CALM
  elseif ending and GetTime() - ending[2] > 120 then
    ending = nil
  end

  local done = 0

  for _, one in ipairs(type(book_) == "table" and type(book_.list) == "table" and book_.list or {}) do
    done = done + (one.state == 2 and 1 or 0)
  end

  life.level, life.played = level, life.played + LOOK
  life.contracts, life.bonus = max(life.contracts, done), max(life.bonus, BN.Healer.Bonus())
  life.build = build and build.name or life.build

  -- after the end the server may count from 0 again before the level says so
  if not ending and GetTime() >= quiet and run.soulPoints then
    life.last, life.ash = Earned(run.soulPoints, life.last, life.ash)
    life.lastShard, life.shard = Earned(run.soulShards, life.lastShard, life.shard)
  end

  if level >= 80 then
    life.torment = max(life.torment or 0, BN.Healer.Torment() or 0)
  end

  beat = beat + 1

  if beat % 15 == 0 then
    KeepTree()
  end
end

-- who dealt the last blow, out of the game's own combat log
local function Killer()
  if type(CombatLogSetCurrentEntry) ~= "function" or type(CombatLogGetCurrentEntry) ~= "function" or type(CombatLogAdvanceEntry) ~= "function" then
    return nil
  end

  local me = UnitGUID("player")

  CombatLogSetCurrentEntry(0, true)

  for _ = 1, 80 do
    local at, event, _, source, _, dest, _, _, kind = CombatLogGetCurrentEntry()

    if not at then
      return nil
    elseif dest == me and event == "ENVIRONMENTAL_DAMAGE" then
      return ({ FALLING = "a long fall", DROWNING = "drowning", FATIGUE = "exhaustion", LAVA = "lava", FIRE = "fire", SLIME = "slime" })[kind] or "the world"
    elseif dest == me and find(tostring(event), "_DAMAGE$") then
      return source
    elseif not CombatLogAdvanceEntry(-1, true) then
      return nil
    end
  end
end

BN.On("PLAYER_DEAD", function()
  if not life then
    return
  end

  local ok, who = pcall(Killer)

  life.deaths = life.deaths + 1
  life.by, life.place = ok and who or nil, GetRealZoneText()
  -- Nobody minds now, and in a moment it may be gone: Ebonhold has to build its tree once after a login before anybody can read it
  BN.Tree.Wake()
  BN.After(3, KeepTree)
  BN.After(8, KeepTree)
end)

-- For the page

-- the lives of a character, the one that goes on first. who: its name in BN.db.characters, or nil for this one
function Lives.Of(who)
  local one = who and BN.db.characters[who] or BN.me
  local list = {}

  if type(one.life) == "table" then
    list[1] = one.life
  end

  for _, past in ipairs(type(one.lives) == "table" and one.lives or {}) do
    list[#list + 1] = past
  end

  return list
end

-- the characters that have a life to look at: { who, name, class, count, mine }, this one first
function Lives.Who()
  local list = {}

  for who, one in pairs(BN.db.characters) do
    local count = type(one) == "table" and #Lives.Of(who) or 0

    if count > 0 then
      list[#list + 1] = { who = who, name = match(who, "^(.-)%-") or who, class = one.class, count = count, mine = one == BN.me }
    end
  end

  table.sort(list, function(a, b)
    if a.mine ~= b.mine then
      return a.mine
    end

    return a.who < b.who
  end)

  return list
end

local read = setmetatable({}, { __mode = "k" })

function Lives.Picks(one)
  if one == life then
    return book
  end

  read[one] = read[one] or ReadAll(one.picks)

  return read[one]
end

-- What was banished in this life and can't come again before the next one: { { id, level = nil when nobody knows it }, ... }. Ebonhold has the list for the loadout that you're on. An older version of it
-- hasn't, and then it's what has been seen here.
function Lives.Banished()
  local list, levels, seen = {}, {}, {}

  for _, pick in ipairs(book) do
    for _, id in ipairs(pick.banished) do
      seen[#seen + 1] = not levels[id] and id or nil
      levels[id] = levels[id] or pick.level
    end
  end

  local theirs = BN.Call(BN.Part("PerkService", "GetBanishedPerks"))

  for _, id in ipairs(type(theirs) == "table" and theirs or seen) do
    list[#list + 1] = { id = id, level = levels[id] }
  end

  return list
end

-- What orbs have taken away in this life, the last one first: { { id, count, level = of the last time, by = what has come for it then }, ... }
function Lives.Forgotten()
  local list, by, known = {}, {}, {}

  for _, pick in ipairs(book) do
    by[pick.parent] = pick.id
  end

  for index = #book, 1, -1 do
    local pick = book[index]

    if pick.lost > 0 and pick.lost ~= AWAY then
      local one = known[pick.id]

      if not one then
        one = { id = pick.id, count = 0, level = pick.lost, by = by[index] }
        known[pick.id] = one
        list[#list + 1] = one
      end

      one.count = one.count + 1
    end
  end

  return list
end

-- the skill tree of a life: node -> rank, and how many ranks. nil when nobody knows it.
function Lives.Tree(one)
  if type(one.tree) ~= "string" then
    return nil
  end

  local ranks, sum = {}, 0

  for id, rank in gmatch(one.tree, "(%d+)%.?(%d*)") do
    ranks[tonumber(id)], sum = tonumber(rank) or 1, sum + (tonumber(rank) or 1)
  end

  return ranks, sum
end

-- reads the tree of this life right now, for the page
function Lives.ReadTree()
  BN.Tree.Wake()
  KeepTree()
end

function Lives.IsNow(one)
  return one == life
end

-- how it ended, in words
function Lives.End(one)
  if not one.ended then
    return "goes on"
  elseif one.how == "prestige" then
    return "prestige"
  elseif one.how == "death" then
    return one.by and "killed by " .. one.by or "died"
  end

  return "ended"
end

-- Puts a life away, for good
function Lives.Drop(one)
  for _, character in pairs(BN.db.characters) do
    for index, past in ipairs(type(character) == "table" and type(character.lives) == "table" and character.lives or {}) do
      if past == one then
        remove(character.lives, index)
        Lives.version = (Lives.version or 0) + 1
        BN.Changed()
        return true
      end
    end
  end

  return false
end

-- Looks at the table and at what you have. While orbs are at work Echoes.lua calls it many times a second, so that no choice is over before it was seen.
function Lives.Watch()
  if not life then
    return
  end

  Hook()
  Answer()
  Table()
  Owned()
end

BN.Start(function()
  BN.Under(BN.me, "lives")

  if type(BN.me.life) ~= "table" or type(BN.me.life.picks) ~= "table" or type(BN.me.life.level) ~= "number" then
    Begin(UnitLevel("player"))
  else
    life = BN.me.life
    BN.Under(life, "perm")
    book = ReadAll(life.picks)

    -- a line that nobody can read doesn't stay in the way
    if #book ~= #life.picks then
      life.picks = {}

      for index in ipairs(book) do
        Save(index)
      end
    end
  end

  BN.Every(0.2, Lives.Watch)
  BN.Every(LOOK, Look)
end)
