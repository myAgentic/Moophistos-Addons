-- Moo's Routes: as many call board contracts as possible in the zone where you are. It knows which contracts the board has for a zone and how
-- often each one can still be done. The hand goes to the nearest place that helps, and on to the next one. What is done gets turned in, and
-- taken again until its tally is full.

local _, BN = ...

local max, min = math.max, math.min
local find, format, gmatch, gsub, lower, match = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match

local AREA, SLOW = 60, 1.5               -- where only the area is known: so far around its middle you're there, and it stays so many times as long
local TOGETHER = 20                     -- yards: what stands this close to a place has been looked at with it
local BACK = 240                        -- seconds until a place counts again
local SWITCH = 0.6                      -- another place must be this much closer before the hand changes its mind
local SPOTS = 14                        -- places that are remembered for a contract
local SHORTCUT = 500                    -- yards that a waystone has to save before the pointer offers it
local DALARAN = 310                     -- its waystone. Players say that a call board stands there, outside next to the bank.
local BY = 600                          -- that near to it you're in Dalaran already

local Routes = {}

BN.Routes = Routes

local run                               -- the route that's on: { zone, visited, skipped, target, state, since }
local spokeOf                           -- what the last message was about

function Routes.On()
  return run ~= nil
end

function Routes.Run()
  return run
end

-- Which contracts

local INSIDE = { [1] = true, [2] = true, [7] = true }  -- dungeons, raids and Torment aren't out in the world

-- can this character do it? Returns false and why not
local function Fits(one)
  local level = UnitLevel("player")

  if INSIDE[one.category] then
    return false, "in a dungeon"
  elseif BN.OnlyOnce(one) then
    return false, "once per account"
  elseif (one.minLevel or 0) > level then
    return false, format("from level %d", one.minLevel)
  elseif (one.cost or 0) > 0 then
    return false, "costs gold"
  end

  return true
end

-- ticked, or not? What you've chosen counts. Before that everything is on that isn't about a profession and still pays enough.
function Routes.Wanted(one)
  local choice = BN.lists.off[one.questId]

  if choice ~= nil then
    return not choice
  end

  return one.category ~= 4 and (one.payPct or 100) >= BN.opt.outgrown
end

function Routes.Want(one, on)
  BN.lists.off[one.questId] = not on

  if on and run then
    run.dropped[one.questId] = nil
  end

  BN.Changed()
end

-- the zone of a contract. The board says so with a number, an older server only in words.
function Routes.ZoneOf(one)
  local zone = BN.ZONES[one.poiArea or 0]

  if not zone and one.category == 3 then
    zone = BN.ZoneNamed(match(one.objectives or "", " in (.-)%.?%s*$"))
  end

  return zone
end

-- The contracts of a zone, the ones that pay most first: { one, state, left, wanted, fits, why, ashes }
function Routes.List(zone)
  local board, list = BN.Board(), {}

  for _, one in ipairs(board and zone and board.quests or {}) do
    if Routes.ZoneOf(one) == zone and not INSIDE[one.category] then
      local fits, why = Fits(one)

      list[#list + 1] = { one = one, state = BN.State(one), left = BN.Left(one), wanted = Routes.Wanted(one), fits = fits, why = why,
        ashes = one.ashes or 0 }
    end
  end

  table.sort(list, function(a, b)
    local overA, overB = a.state == BN.OVER or not a.fits, b.state == BN.OVER or not b.fits

    if overA ~= overB then
      return overB
    elseif a.ashes ~= b.ashes then
      return a.ashes > b.ashes
    end

    return a.one.title < b.one.title
  end)

  return list
end

-- the ones that a route does
local function Mine(zone)
  local list = {}

  for _, item in ipairs(Routes.List(zone)) do
    local refused, yours = BN.Refused(item.one.questId)

    if item.wanted and item.fits and item.state ~= BN.OVER and item.left > 0 and not (run and run.dropped[item.one.questId]) and not (item.state == BN.FREE and refused and not yours) then
      list[#list + 1] = item
    end
  end

  return list
end

-- Which zone brings the most: { zone, count = contracts, times = how often they can be done, ashes, shards }, best first. by: "ashes", "shards" or
-- "times", because every so many turn-ins bring a cache.
function Routes.Zones(by)
  local board, byZone, list = BN.Board(), {}, {}

  for _, one in ipairs(board and board.quests or {}) do
    local zone = not INSIDE[one.category] and Routes.ZoneOf(one)

    if zone and Routes.Wanted(one) and Fits(one) and one.state ~= BN.OVER and BN.Left(one) > 0 then
      local item = byZone[zone]

      if not item then
        item = { zone = zone, count = 0, times = 0, ashes = 0, shards = 0 }
        byZone[zone] = item
        list[#list + 1] = item
      end

      item.count = item.count + 1
      item.times = item.times + BN.Left(one)
      item.ashes = item.ashes + BN.Left(one) * (one.ashes or 0)
      item.shards = item.shards + BN.Left(one) * (one.shards or 0)
    end
  end

  by = by or "ashes"
  table.sort(list, function(a, b)
    if a[by] ~= b[by] then
      return a[by] > b[by]
    end

    return a.zone.name < b.zone.name
  end)

  return list
end

-- Everything on the board that has all these words in its title, its text or the name of its zone
function Routes.Search(text)
  local words, list = {}, {}

  for word in gmatch(lower(text), "%S+") do
    words[#words + 1] = word
  end

  local board = BN.Board()

  for _, one in ipairs(board and #words > 0 and board.quests or {}) do
    local zone = Routes.ZoneOf(one)
    local all = lower(format("%s %s %s %s", one.title or "", one.objectives or "", zone and zone.name or "", BN.KINDS[one.category] or ""))
    local fits = true

    for _, word in ipairs(words) do
      fits = fits and find(all, word, 1, true) ~= nil
    end

    if fits then
      local able, why = Fits(one)

      list[#list + 1] = { one = one, state = BN.State(one), left = BN.Left(one), wanted = Routes.Wanted(one), fits = able, why = why, ashes =
        one.ashes or 0, zone = zone }
    end
  end

  table.sort(list, function(a, b)
    if a.ashes ~= b.ashes then
      return a.ashes > b.ashes
    end

    return a.one.title < b.one.title
  end)

  return list
end

-- Where to go for one

-- names of creatures in a sentence: every row of up to five words that begins with a capital letter and is one
local function NamesIn(text, map)
  local words, found = {}, nil

  for word in gmatch(gsub(text or "", "[%.,;:!%?%(%)]", " "), "%S+") do
    words[#words + 1] = word
  end

  for first = 1, #words do
    if match(words[first], "^%u") then
      for long = min(5, #words - first + 1), 1, -1 do
        local list = BN.SpawnsLike(map, table.concat(words, " ", first, first + long - 1))

        if list then
          found = found or {}

          for _, spot in ipairs(list) do
            found[#found + 1] = spot
          end

          break
        end
      end
    end
  end

  return found
end

local function InZone(list, zone)
  local near = {}

  for _, spot in ipairs(list or {}) do
    if spot.x <= zone.top and spot.x >= zone.bottom and spot.y <= zone.left and spot.y >= zone.right then
      near[#near + 1] = spot
    end
  end

  return near[1] and near or nil
end

-- "any creatures": the camps of the zone, each with all of its groups
local function Farms(zone)
  local list, there = {}, {}

  for _, spot in ipairs(BN.SPOTS[zone.id] or {}) do
    local groups = BN.Rounds.Groups(zone.map, spot[1], spot[2], spot[7])

    for _, one in ipairs(groups[2] and groups or { { map = zone.map, x = spot[1], y = spot[2], count = spot[3] } }) do
      local key = format("%d:%d", one.x, one.y)

      -- two camps can share a group
      if not there[key] then
        there[key] = true
        list[#list + 1] = one
      end
    end
  end

  return list[1] and list or nil
end

local places = {}                       -- "620123:1:Snowblind Follower" -> { spots, how, learned = how many places were known then }

-- The places for one part of a contract, and how sure they are: "seen" are the creatures' own places, "learned" is where it went on before,
-- "area" is only the middle of the area that the board names. The board's own marks are often wrong, so they come last.
local function Places(one, part, line, zone)
  local name = part and part.name or ""
  local key = format("%d:%d:%s", one.questId, line, name)
  local known, count = places[key], #(BN.db.learned[one.questId] or {})

  if known and known.zone == zone and (known.how == "seen" or known.learned == count) then
    return known.spots, known.how
  end
  local spots = name ~= "" and InZone(BN.SpawnsLike(zone.map, name), zone)
  local how = "seen"

  if not spots then
    local type = BN.TypeNamed(match(name, "^(%a+)")) or BN.TypeNamed(match(one.objectives or "", "^Kill %d+ (%a+)"))
    local any = find(lower(name), "^creatures? ") or find(lower(name), "^any ") or find(lower(name), "^enem")

    spots = type and InZone(BN.SpawnsOfType(zone, type), zone) or any and Farms(zone)
  end

  if not spots then
    local list = {}

    for _, spot in ipairs(BN.db.learned[one.questId] or {}) do
      if spot.map == zone.map then
        list[#list + 1] = { map = spot.map, x = spot.x, y = spot.y, count = 1 }
      end
    end

    spots, how = InZone(list, zone), "learned"
  end

  if not spots then
    spots, how = InZone(NamesIn(one.objectives, zone.map) or NamesIn(one.description, zone.map), zone), "seen"
  end

  if not spots and (one.poiX or 0) ~= 0 then
    spots, how = { { map = zone.map, x = one.poiX, y = one.poiY, count = 1 } }, "area"
  end

  places[key] = { spots = spots or {}, how = spots and how or "none", zone = zone, learned = count }

  return places[key].spots, places[key].how
end

Routes.Places = Places

-- where something was counted, for contracts whose places nobody knows
BN.OnProgress(function(quest)
  local one = quest.id and BN.Contract(quest.id)
  local x, y, _, map = BN.Here()

  if not one or not x then
    return
  end

  local list = BN.Under(BN.db.learned, quest.id)

  for _, spot in ipairs(list) do
    if spot.map == map and BN.Yards(spot.x, spot.y, x, y) < 45 then
      return
    end
  end

  if #list >= SPOTS then
    table.remove(list, 1)
  end

  list[#list + 1] = { map = map, x = BN.Round(x), y = BN.Round(y) }
end)

-- The route

local function SpotKey(spot)
  return format("%d:%d", spot.x, spot.y)
end

local function Resting(spot)
  local til = run.visited[SpotKey(spot)]

  return til and til > GetTime()
end

local aimed, aimedFor                   -- the places, and what they were made for

-- everything that can be done right now, as places: { map, x, y, count, how, helps = the parts of contracts that go on there }
local function Aims(list, zone)
  local signs = { zone.id, BN.logged or 0 }

  for _, item in ipairs(list) do
    signs[#signs + 1] = item.one.questId
    signs[#signs + 1] = item.state
  end

  local sign = table.concat(signs, ":")

  if sign == aimedFor then
    return aimed
  end

  local aims, byKey = {}, {}

  for _, item in ipairs(list) do
    local quest = BN.Quest(item.one.questId)

    if item.state == BN.TAKEN then
      local parts = quest and quest.parts or {}

      if #parts == 0 then
        parts = { { name = "", text = item.one.objectives } }
      end

      for line, part in ipairs(parts) do
        if not part.done then
          local spots, how = Places(item.one, part, line, zone)

          for _, spot in ipairs(spots) do
            local key = SpotKey(spot)
            local aim = byKey[key]

            if not aim then
              aim = { map = spot.map, x = spot.x, y = spot.y, count = spot.count, how = how, helps = {}, ids = {}, zone = zone, part = part, item = item }
              byKey[key], aims[#aims + 1] = aim, aim
            end

            aim.helps[#aim.helps + 1] = part
            aim.ids[item.one.questId] = true
          end
        end
      end
    end
  end

  aimed, aimedFor = aims, sign

  return aims
end

local MORE, MOST = 0.35, 3              -- what every other contract at the same place counts, and how many count

-- How far a place is, and less when more than one contract goes on there. Around a place looks at all the others, so its answer is kept.
local function Around(aim, aims)
  if aim.others then
    return aim.others
  end

  local others, seen = 0, {}

  for _, other in ipairs(aims) do
    if other ~= aim and BN.Yards(aim.x, aim.y, other.x, other.y) < 55 then
      for id in pairs(other.ids) do
        if not aim.ids[id] and not seen[id] then
          seen[id] = true
          others = others + 1
        end
      end
    end
  end

  aim.others = min(MOST, others + #aim.helps - 1)

  return aim.others
end

-- Where the route goes first in a zone, as long as something is left there for a contract: x, y, how many yards around it, and the creatures. These are places where many of them stand together, named by
-- players who farm them. Everything else comes after that, by the way to it.
local BEST = {
  [490] = { { 3952, -2507, 200, "Tallhorn Stag", "Graymist Hunter", "Entropic Ooze" } },    -- Grizzly Hills, 26.6, 44.7 (Moophisto, December 31, 2026)
}

local bestOf = {}                       -- the zone's number -> the keys of the places there

local function Best(zone)
  if bestOf[zone.id] == nil then
    local keys = nil

    for _, best in ipairs(BEST[zone.id] or {}) do
      for index = 4, #best do
        for _, spot in ipairs(BN.Spawns(zone.map, best[index]) or {}) do
          if BN.Yards(spot.x, spot.y, best[1], best[2]) <= best[3] then
            keys = keys or {}
            keys[SpotKey(spot)] = true
          end
        end
      end
    end

    bestOf[zone.id] = keys or false
  end

  return bestOf[zone.id] or nil
end

-- The nearest one. The hand stays with the one that it has, unless another one is a good deal closer. first: the contract that somebody has clicked on, then only its places count.
-- only: nothing but these places. When you've just been at all of them it's nil, and the second one is where that's longest ago.
local function Pick(aims, x, y, first, only)
  local best, cost, now, nowCost, oldest
  local mine = run.target and SpotKey(run.target)
  local _, _, z, map = BN.Here()

  -- by road, because the nearest one on the map can lie behind a mountain
  local function Far(aim, straight)
    return map == aim.map and BN.Ways.Ride(map, x, y, z, aim, straight * 6 + 1500) or straight * 6 + 1500
  end

  for _, aim in ipairs(aims) do
    local far = BN.Yards(x, y, aim.x, aim.y) + 25
    local same = mine and aim.x == run.target.x and aim.y == run.target.y

    if (not first or aim.ids[first]) and (not only or only[SpotKey(aim)]) then
      local was = run.visited[SpotKey(aim)] or 0

      oldest = (not oldest or was < (run.visited[SpotKey(oldest)] or 0)) and aim or oldest
    end

    -- the ones that are too far away to win don't need a closer look
    if (not first or aim.ids[first]) and (not only or only[SpotKey(aim)]) and (same or not best or far / (1 + MORE * MOST) < cost) and not Resting(aim) then
      local this = max(far, Far(aim, far) + 25) / (1 + MORE * Around(aim, aims))

      if not best or this < cost then
        best, cost = aim, this
      end

      if same then
        now, nowCost = aim, this
      end
    end
  end

  if now and cost > nowCost * SWITCH then
    return now, oldest
  end

  return best, oldest
end

-- you've been at a place, with everything that stands right next to it
local function Visit(target)
  local til = GetTime() + BACK

  run.visited[SpotKey(target)] = til

  for _, aim in ipairs(aimed or {}) do
    if BN.Yards(aim.x, aim.y, target.x, target.y) <= TOGETHER then
      run.visited[SpotKey(aim)] = til
    end
  end
end

-- the hand has been where it points to for long enough, see Rounds.lua
local function Watch(target, x, y)
  local area = target.how == "area"

  if BN.Rounds.Over(run.stay, target, x, y, area and AREA or nil, nil, area and SLOW or nil) then
    Visit(target)
  end
end

-- what is said once when it changes
local function Tell(about, text, ...)
  if spokeOf ~= about then
    spokeOf = about
    BN.Say(text, ...)
  end
end

-- Turns in what is done and takes what is free. Returns true while there's something to do for it here.
local function AtBoard(list)
  if not BN.Does("boardway") or not BN.CanBoard() then
    return false
  end

  local taken, busy = 0, false

  for _, item in ipairs(list) do
    taken = taken + (item.state == BN.TAKEN and 1 or 0)
  end

  local room = BN.Room(taken)

  -- everything that's done, from other zones and from dungeons, too
  for _, one in ipairs(BN.Finished()) do
    busy = BN.Queue("claim", one.questId) or busy
  end

  for _, item in ipairs(list) do
    if item.state == BN.FREE and room > 0 and (BN.opt.again or not run.turned[item.one.questId]) and BN.Queue("accept", item.one.questId) then
      room, busy = room - 1, true
    end
  end

  return busy or BN.BoardBusy()
end

function BN.OnBoardAnswer(one, result)
  if run and one and result.ok and result.op == "claim" then
    for _, id in ipairs(one.all or { one.id }) do
      run.turned[id] = true
      run.claimed = run.claimed + 1
    end

    run.ashes = run.ashes + (result.ashes or 0)

    -- at once again, without waiting for the next look
    AtBoard(Mine(run.zone))
  end
end

-- One that you've given up in your quest log stays out of the route that's on. Returns whether it was part of it.
function Routes.Drop(id)
  local one = run and BN.Contract(id)

  if not one or Routes.ZoneOf(one) ~= run.zone or not Routes.Wanted(one) then
    return false
  end

  run.dropped[id] = true

  return true
end

-- How far a route is: contracts that are open, done, free or over, how many of them are left, how often they can still be turned in, and what
-- they pay together
function Routes.Count(zone)
  local count = { open = 0, done = 0, free = 0, over = 0, left = 0, times = 0, ashes = 0 }

  for _, item in ipairs(Routes.List(zone)) do
    if item.wanted and item.fits then
      if item.state == BN.TAKEN then
        count.open = count.open + 1
      elseif item.state == BN.DONE then
        count.done = count.done + 1
      elseif item.state == BN.FREE and item.left > 0 then
        count.free = count.free + 1
      else
        count.over = count.over + 1
      end

      if item.state ~= BN.OVER and item.left > 0 then
        count.left = count.left + 1
        count.times = count.times + item.left
        count.ashes = count.ashes + item.left * item.ashes
      end
    end
  end

  return count
end

-- Decides what to do next. run.state is one of: "go" to a place, "hand" at a board, but it's up to you, "board" back to a board, "busy" at the
-- board, "find" no board known, "lost" no places known, "over" nothing left, "away" in another zone, "dead".
local function Think()
  if not run then
    return
  end

  BN.KeepBoard()

  local x, y, _, map = BN.Here()

  -- nobody can say where you are right now, for example while the world map shows another zone
  if not x and run.state and not IsInInstance() and not UnitIsDeadOrGhost("player") then
    return
  end

  local list = Mine(run.zone)
  local state, target, oldest = nil, nil, nil
  local busy = AtBoard(list)
  local open, done, free = 0, #BN.Finished(), 0

  for _, item in ipairs(list) do
    open = open + (item.state == BN.TAKEN and 1 or 0)
    free = free + (item.state == BN.FREE and (BN.opt.again or not run.turned[item.one.questId]) and 1 or 0)

    if item.state == BN.TAKEN and not BN.Quest(item.one.questId) then
      BN.OpenLog()
    end
  end

  if UnitIsDeadOrGhost("player") then
    state = "dead"
  elseif not BN.Board() then
    state = "load"
  elseif busy then
    state = "busy"
  elseif open > 0 and x and map == run.zone.map then
    local aims = Aims(list, run.zone)

    local first, best = run.first and BN.Quest(run.first), Best(run.zone)

    run.first = first and not first.done and run.first or nil
    target = run.first and (best and Pick(aims, x, y, run.first, best) or Pick(aims, x, y, run.first)) or best and Pick(aims, x, y, nil, best) or nil

    if not target then
      target, oldest = Pick(aims, x, y)
      -- you've been everywhere: to the board when there's something to do, and otherwise it begins again with the place where that's longest ago
      target = target or done + free == 0 and oldest or nil
    end

    state = target and "go" or not aims[1] and "lost" or nil
  elseif open > 0 then
    state = "away"
  end

  -- with nothing to do out here, back to a board
  if (state == nil or state == "lost") and done + free > 0 then
    if done == 0 and BN.Room(open) <= 0 then
      target, state = oldest, oldest and "go" or "full"
    elseif BN.CanBoard() then
      state = "hand"
    else
      local board, stone = BN.NextBoard()

      target, state = board and BN.ToBoard(board, stone) or nil, board and "board" or "find"

      if not board then
        BN.AskForBoards()
      end
    end
  end

  state = state or "over"

  if state == "go" then
    Watch(target, x, y)
  end

  if run.target and target and SpotKey(run.target) ~= SpotKey(target) and BN.opt.sound and not target.board then
    PlaySound("igMiniMapOpen")
  end

  -- the place may stay the same while its words change
  if state ~= run.state or (target and target.part) ~= (run.target and run.target.part) or (target and SpotKey(target)) ~= (run.target and SpotKey(run.target)) then
    BN.Changed()
  end

  run.state, run.target, run.open, run.done, run.free = state, target, open, done, free

  if state == "over" and run.claimed + run.all > 0 then
    Tell("over", "%s is done: nothing left that you've ticked. The page Moo's Routes shows the next zones.", run.zone.name)
  end
end

function Routes.Begin(zone)
  if BN.Switch.Blocks("routes", function() Routes.Begin(zone) end) then
    return false
  end

  zone = zone or BN.zone

  if not zone then
    BN.Say("I don't know this place. Moo's Routes works in the open world.")
    return false
  end

  run = nil
  run = { zone = zone, visited = {}, stay = {}, turned = {}, dropped = {}, claimed = 0, ashes = 0, all = #Mine(zone), began = GetTime() }
  spokeOf = nil
  BN.SetMode("routes")
  BN.AskBoard()
  Think()

  return true
end

function Routes.End()
  if run then
    run = nil
    BN.StopBoard()
    BN.Changed()
  end
end

-- One contract before all others: somebody has clicked on it. Without a route in its zone one begins. Returns whether the hand goes there.
function Routes.First(id)
  local one = BN.Contract(id)
  local zone = one and Routes.ZoneOf(one)

  if not zone or not (run and run.zone == zone) and not Routes.Begin(zone) then
    return false
  end

  if not Routes.Wanted(one) then
    BN.lists.off[id] = false
  end

  run.first, run.dropped[id] = id, nil

  -- places of this one that have been empty a moment ago count again
  for _, aim in ipairs(aimed or {}) do
    if aim.ids[id] then
      run.visited[SpotKey(aim)] = nil
    end
  end

  Think()

  return true
end

-- on to the next place, this one comes again later
function Routes.Next()
  if run and run.target and not run.target.board then
    Visit(run.target)
    Think()
  end
end

-- Turning in and taking with your own click
function Routes.Work()
  if not run or not BN.CanBoard() then
    return
  end

  BN.AllowBoard()

  local room = BN.Room(0)
  local list = Mine(run.zone)

  for _, one in ipairs(BN.Finished()) do
    BN.Queue("claim", one.questId, true)
  end

  for _, item in ipairs(list) do
    if item.state == BN.FREE and room > 0 and BN.Queue("accept", item.one.questId, true) then
      room = room - 1
    end
  end

  Think()
end

-- another zone: when there's nothing left in the first one the route goes on there
BN.On("ZONE_CHANGED_NEW_AREA", function()
  BN.After(1.5, function()
    if run and BN.zone and BN.zone ~= run.zone and run.state == "over" and #Mine(BN.zone) > 0 then
      local claimed, ashes = run.claimed, run.ashes

      Routes.Begin(BN.zone)
      run.claimed, run.ashes = claimed, ashes
      BN.Say("The route goes on in %s.", BN.zone.name)
    end
  end)
end)

BN.Start(function() BN.Every(0.5, Think) end)

-- The words for the pointer: { title, line, target, button = { text, run }, more }

local function Helps(target)
  local part = target.part
  local text = part.name ~= "" and part.name or target.item.one.title

  if part.need then
    text = format("%s %d/%d", text, part.have or 0, part.need)
  end

  return text
end

-- what a contract without a known place wants: "Waterlogged Crate 0/6"
local function Lost()
  for _, item in ipairs(Mine(run.zone)) do
    local quest = item.state == BN.TAKEN and BN.Quest(item.one.questId)

    for _, part in ipairs(quest and quest.parts or {}) do
      if not part.done then
        return Helps({ part = part, item = item })
      end
    end
  end
end

function Routes.Show()
  if not run then
    return nil
  elseif run.state == "dead" then
    return BN.DeadView()
  end

  local state, target = run.state, run.target
  local view = { head = run.zone.name, target = target }

  if state == "go" then
    local more = #target.helps - 1

    view.title, view.own = Helps(target), true
    view.line = (target.how == "area" and "look around here" or format("%s%s", BN.Tally(target.item.one), more > 0 and format(", and %d more here", more)
      or ""))
    view.other = { "Another place", Routes.Next, "Moophisto goes to another place. This one comes again in a few minutes." }

    -- a long way that a waystone makes short
    local stone, far = BN.Trip(target)

    if stone and BN.Far(target) and (BN.Ride(target, (far + SHORTCUT) * 4) or 99999) > far + SHORTCUT then
      view.button = { "Teleport", function() BN.Go(stone) end, format("To %s, only %d yards from there.", stone.name, far) }
    end
  elseif state == "busy" then
    view.title, view.line = "At the call board", "Turning in and taking contracts"
  elseif state == "hand" then
    view.title = run.done > 0 and format("%s to turn in", BN.Plural(run.done, "contract")) or format("%s to take", BN.Plural(run.free, "contract"))
    view.line = "You can do it right here"
    view.button = { run.done > 0 and "Turn in" or "Take", Routes.Work, "Turns in what's done, and takes what's free." }
  elseif state == "board" then
    view.title = run.done > 0 and format("Turn in %s", BN.Plural(run.done, "contract")) or format("Take %s", BN.Plural(run.free, "contract"))
    view.line = target.reach and "go right up to the board, or click it" or "at the call board"

    if target.stone then
      view.button = { "Teleport", function() BN.Go(target.stone) end, format("To %s. The board is close to it.", target.stone.name) }
      view.line = "at the call board near " .. target.stone.short
    end
  elseif state == "find" then
    local count = run.done > 0 and run.done or run.free
    local stone = BN.StoneById(DALARAN)

    view.title = "Find a call board"
    view.line = format(run.done > 0 and (count == 1 and "%d contract is done, open any board once" or "%d contracts are done, open any board once") or
      count == 1 and "%d contract waits, open any board once" or "%d contracts wait, open any board once", count)
    view.note = "Players say there's one in Dalaran, by the bank."
    view.other = { "Stop", function() BN.SetMode(nil) end, "Stops the route. As soon as you've opened a call board once I remember where it is." }

    if stone and (BN.Far(stone) or 9999) < BY then
      view.note = "Players say it's here in Dalaran, by the bank."
    elseif stone and stone.open then
      view.button = { "Teleport", function() BN.Go(stone) end, "To Dalaran. As soon as you've opened the board there I know where it is." }
    else
      view.note = "Players say there's one in Dalaran. Can't go there yet? Ask in the world chat."
    end
  elseif state == "lost" then
    view.title, view.line = Lost() or "I don't know where this is", "I don't know where yet, look around"
    view.note = "As soon as something counts I remember the place."
  elseif state == "full" then
    view.title, view.line = "Your quest log is full", format("%s more fit in when there's room", BN.Plural(run.free, "contract"))
  elseif state == "away" then
    local stone = BN.StoneNear({ map = run.zone.map, x = (run.zone.top + run.zone.bottom) / 2, y = (run.zone.left + run.zone.right) / 2 })

    view.title, view.line = "Back to " .. run.zone.name, format("%s open there", BN.Plural(run.open, "contract"))

    if stone then
      view.button = { "Teleport", function() BN.Go(stone) end, "To " .. stone.name .. "." }
    end
  elseif state == "load" then
    view.title, view.line = "Asking the call board", "One moment"
  else
    local zones = { "Best zones", function() BN.OpenPage("routes", "zones") end, "Shows which zones still bring ashes." }

    local count, all = Routes.Count(run.zone), 0
    local daily = BN.Resets()

    for _, item in ipairs(Routes.List(run.zone)) do
      all = all + (item.fits and item.state ~= BN.OVER and not item.wanted and 1 or 0)
    end

    if run.claimed > 0 then
      view.title = "Grazed bare"
      view.line = format("%s turned in, %s ashes", BN.Plural(run.claimed, "contract"), BN.Number(run.ashes))
      view.button = zones
    elseif count.over > 0 and count.left == 0 then
      view.title, view.line = "All done here", daily > 0 and format("the daily ones are back in %s", BN.Long(daily)) or "every tally is full"
      view.button = zones
    elseif all > 0 then
      view.title = "Nothing is ticked here"
      view.line = format("%s without a tick", BN.Plural(all, "contract"))
      view.button = { "Show them", function() BN.OpenPage("routes") end, "Opens the page Moo's Routes. A click on a contract gives it a tick." }
    else
      -- nothing here for this level, and maybe nowhere
      local other = Routes.Zones()[1]

      view.title = format("No contracts for level %d here", UnitLevel("player"))
      view.line = other and "other zones have some" or "and in no other zone right now"
      view.button = (other or UnitLevel("player") >= 80) and zones or { BN.Level.StartWord(), function() BN.Level.Begin() end, "Moovelong: one step after the other." }
    end
  end

  return BN.WayOut(view)
end

-- "done 2 of 7 this week"
function BN.Tally(one)
  local cadence = one.cadence == 1 and " this week" or one.cadence == 0 and " today" or ""

  return format("done %d of %d%s", one.done or 0, max(1, one.max or 1), cadence)
end
