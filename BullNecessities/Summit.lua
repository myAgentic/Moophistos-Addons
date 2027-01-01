-- After level 80: Redox's guide to farming, with your own numbers in it. First the Endless steps of the skill tree, then the 16th prestige, and all the time ten dungeons an hour with Demonic Portals in
-- between. Raids wait until Torment XXX works, then it's the same with more characters. Everything is for one thing: Endless Harvest. This file has the numbers, ViewSummit.lua shows them.

local _, BN = ...

local Tree, Mint = BN.Tree, BN.Mint
local floor, max, min = math.floor, math.max, math.min

local TOP = 80
local HARVEST, STEP = 30112, 10         -- Endless Harvest, and every tenth rank doubles what it gives
local LOCH = 35                         -- the map of Loch Modan
local FRESH = 60                        -- seconds that the list of achievements is good for
local OTHERS = 24                       -- so many others besides the slayers

local Summit = { AUTHOR = "Redox", CALCULATOR = "https://project-ebonhold.com/tools/skill-tree-builder-v2" }

BN.Summit = Summit

-- The slayer achievements: their number, and where many of that kind stand close together. redox: his own tip. The others are counted out of the open world's data, like the places of Moo's Farm.
Summit.SLAYERS = {
  { id = 30640, kind = 3, zone = 477, x = -2765, y = 8276, redox = true, where = "Around Oshu'gun in Nagrand" },
  { id = 30642, kind = 5, zone = 467, x = 604, y = 5345, redox = true, where = "The Dead Mire in Zangarmarsh" },
  { id = 30638, kind = 1, zone = 491, x = 155, y = -6148, where = "Seals on the coast of Howling Fjord" },
  { id = 30639, kind = 2, zone = 141, x = -4379, y = -3315, where = "The Wyrmbog in Dustwallow Marsh" },
  { id = 30641, kind = 4, zone = 491, x = 2000, y = -4530, where = "Living plants in Howling Fjord" },
  { id = 30643, kind = 6, zone = 492, x = 7542, y = 1415, where = "Ghouls in Icecrown" },
  { id = 30644 },
}

local going                             -- on the way to the portals of Loch Modan
local bonuses, bonusesAt = nil, -FRESH

-- { map, x, y, zone } for the pointer
function Summit.Spot(one)
  local zone = one.zone and BN.ZONES[one.zone]

  -- they stand all over the place there, so he doesn't point at its middle any more when you're in it
  return zone and one.x and { map = zone.map, x = one.x, y = one.y, zone = zone, reach = 80, around = true, how = "crowd", kind = one.kind } or nil
end

-- 1. The Endless steps open when your account has earned so many Soul Ashes in all: earned, needed. nil when nobody knows yet.
function Summit.Ashes()
  local earned, needed = tonumber((BN.Part("SkillTree", "InfiniteTiers", "lifetimeAshes"))), tonumber((BN.Call(BN.Part("SkillTree", "InfiniteTiers", "LastMilestone"))))

  -- it's 0 until the skill tree has been read
  if not earned or not needed or needed <= 0 or earned == 0 and not Tree.Ready() then
    return nil, needed
  end

  return earned, needed
end

-- how far an achievement is: have, need. nil when that can't be counted.
local function Progress(id)
  local count = GetAchievementNumCriteria and tonumber((BN.Call(GetAchievementNumCriteria, id))) or 0

  if count == 1 then
    local ok, _, _, _, have, need = pcall(GetAchievementCriteriaInfo, id, 1)

    if ok and tonumber(need) and need > 1 then
      return tonumber(have) or 0, need
    end
  elseif count > 1 then
    local done = 0

    for index = 1, count do
      local ok, _, _, finished = pcall(GetAchievementCriteriaInfo, id, index)

      done = done + (ok and finished and 1 or 0)
    end

    return done, count
  end
end

-- Achievements that make every ash worth more, by Ebonhold's own list: the slayers, and those of the others that you're closest to. The closest one comes first.
-- { id, name, gain = in percent, done, have, need, slayer = one of SLAYERS }
function Summit.Bonuses()
  if bonuses and GetTime() - bonusesAt < FRESH then
    return bonuses
  end

  local service = _G.AchievementBonusService
  local data = type(service) == "table" and type(service.data) == "table" and service.data or {}
  local list, others, taken = {}, {}, {}

  local function One(id, slayer)
    local ok, _, name, _, done = pcall(GetAchievementInfo, id)

    if not ok or not name then
      return nil
    end

    local have, need = nil, nil

    if not done then
      have, need = Progress(id)
    end

    return { id = id, name = name, gain = floor(((tonumber(data[id]) or 1) - 1) * 100 + 0.5), done = done and true or false, have = have, need = need, slayer = slayer }
  end

  for index, slayer in ipairs(Summit.SLAYERS) do
    local one = One(slayer.id, slayer)

    taken[slayer.id] = true

    if one then
      one.order = index
      list[#list + 1] = one
    end
  end

  for id in pairs(data) do
    local one = type(id) == "number" and not taken[id] and One(id) or nil

    if one and not one.done and one.have and one.need and one.have > 0 and one.gain > 0 then
      others[#others + 1] = one
    end
  end

  table.sort(others, function(a, b)
    local first, second = a.have / a.need, b.have / b.need

    return first > second or first == second and a.id < b.id
  end)

  for index = 1, min(OTHERS, #others) do
    others[index].order = #Summit.SLAYERS + index
    list[#list + 1] = others[index]
  end

  -- the one that's closest to done comes first, the slayers in Redox's order before the others where that's the same, and what's done comes last
  local function Share(one)
    return one.done and -1 or one.have and one.need and one.need > 0 and one.have / one.need or 0
  end

  table.sort(list, function(a, b)
    local first, second = Share(a), Share(b)

    return first > second or first == second and a.order < b.order
  end)

  bonuses, bonusesAt = list, GetTime()

  return list
end

-- they're counted again the next time
function Summit.Fresh()
  bonuses = nil
end

-- What so many ranks of it give, in percent: ashes, shards. It's the server's own formula: so much for each rank, and all of it twice as much with every tenth one.
local function Gains(node, rank)
  local list = {}

  for index, gain in ipairs(type(node.gainsPerRank) == "table" and node.gainsPerRank or {}) do
    if type(gain) == "table" and tonumber(gain.lin) then
      list[index] = ((1 + gain.lin * rank) * (tonumber(gain.bump) or 1) ^ floor(rank / STEP) - 1) * 100
    end
  end

  return list[1], list[2]
end

-- the same for any rank of it, or nothing as long as nobody knows that
function Summit.Gains(rank)
  local bridge = Tree.Bridge()
  local node = bridge and Tree.Ready() and select(4, Tree.Node(HARVEST))

  if node then
    return Gains(node, rank)
  end
end

Summit.HARVEST = HARVEST

-- 7. Endless Harvest: { rank, cap, to = the next tenth rank, cost = Soul Essence until there, have, ashes, shards = what it gives now in percent, ashes2, shards2 = and there, missing = essence, pending = what the
-- next prestige would make, need = shards for that, prestiges = how many it takes }. nil as long as the skill tree hasn't been read.
function Summit.Harvest()
  local bridge = Tree.Bridge()

  if not bridge or not Tree.Ready() then
    return nil
  end

  local node = select(4, Tree.Node(HARVEST))
  local button = BN.Call(bridge.NodeButton, HARVEST)

  if not node or not button then
    return nil
  end

  local rank, cap = (Tree.Applied() or {})[HARVEST] or 0, tonumber((BN.Call(bridge.MaxRank, HARVEST)))
  local to = (floor(rank / STEP) + 1) * STEP

  if cap and to > cap then
    to = cap
  end

  local cost = 0

  for step = rank + 1, to do
    cost = cost + (tonumber((BN.Call(bridge.Cost, button, step))) or 0)
  end

  local one = { rank = rank, cap = cap, to = to, cost = cost, locked = Tree.Locked(button, HARVEST, rank + 1, Tree.Applied() or {}) and true or false, have = tonumber((BN.Call(bridge.Pool, "essence"))) or 0, full = cap ~= nil and rank >= cap }

  one.ashes, one.shards = Gains(node, rank)
  one.ashes2, one.shards2 = Gains(node, to)
  one.missing = max(0, cost - one.have)

  local next = Mint.Next()

  one.pending = next.essence
  one.need = max(0, one.missing * next.rate - select(2, Mint.Have()))
  one.prestiges = Mint.For(one.missing)

  return one
end

-- 5. and 6. The bosses that this character has looted this week, and how many of your characters are at level 80
function Summit.Raids()
  local looted, high = 0, 0

  for _, who in ipairs(BN.Week.People()) do
    high = high + ((who.level or 0) >= TOP and 1 or 0)

    for _, raid in ipairs(who.me and BN.Week.Raids() or {}) do
      looted = looted + (BN.Week.Count(who, raid))
    end
  end

  return looted, max(high, UnitLevel("player") >= TOP and 1 or 0)
end

-- To the portals of Loch Modan. When you're there it goes on to the nearest one by itself.
function Summit.ToPortals()
  local zone = BN.ZONES[LOCH]

  if BN.zone and BN.zone.id == LOCH then
    BN.Portals.Choose(LOCH)
    BN.Portals.Begin()
    return
  end

  going = { map = zone.map, x = (zone.top + zone.bottom) / 2, y = (zone.left + zone.right) / 2, zone = zone }
  BN.Lead.Begin(going, BN.Tongue("Portals in Loch Modan"))
end

-- What to do right now: { title, words, button = { words, run } }
function Summit.Now()
  local level = UnitLevel("player")

  if level < TOP then
    return { title = "This begins at level 80", words = BN.Speak("You're level %d. Until then Moovelong takes you there.", level), button = { "The way to 80", function() BN.OpenPage("level", "way") end } }
  end

  local harvest = Summit.Harvest()

  if harvest and (harvest.full or harvest.locked) then
    harvest = nil
  end

  if harvest and harvest.missing == 0 then
    return { title = BN.Speak("Endless Harvest: you can pay rank %d", harvest.to), words = "Buy all of the ranks at once, the tenth one doubles everything.", button = { "To the tree", function()
      BN.OpenPage("ash", "endless") end } }
  elseif harvest and harvest.pending >= harvest.missing and BN.Call(BN.Part("PrestigeService", "CanPrestige")) then
    return { title = "Time for a prestige", words = BN.Speak("Your shards make enough Soul Essence for rank %d of Endless Harvest.", harvest.to), button = { "To the prestige", function()
      BN.Prestige.Turn(false)
      BN.OpenPage("prestige")
    end } }
  end

  local count, most, wait = BN.Hour.Clock()

  if not wait then
    return { title = BN.Speak("Dungeons: %d of %d are left this hour", max(0, (most or 10) - (count or 0)), most or 10), words = "On the highest Torment that you can clear.", button = { "To the dungeons", BN.Hour.Go } }
  end

  return { title = "Portals, until the next dungeon is free", words = BN.Speak("That's in %s. Loch Modan is the best place for them.", BN.Clock(wait)), button = { "To the portals", Summit.ToPortals } }
end

BN.Start(function()
  BN.Every(1, function()
    -- somebody who has gone to Loch Modan for the portals gets the nearest one now
    if going and BN.Target() ~= going then
      going = nil
    elseif going and BN.zone and BN.zone.id == LOCH then
      going = nil
      BN.Portals.Choose(LOCH)
      BN.Portals.Begin()
    end
  end)
end)

BN.On("ACHIEVEMENT_EARNED", Summit.Fresh)
