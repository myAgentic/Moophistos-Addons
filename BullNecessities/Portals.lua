-- Moo's Portals: the Demonic Portals that are open right now. Ebonhold's own addon has all places where one can stand, and the server says which of them
-- are open on the continent that you're on. The game's map only shows those that you've been close to. Here Moophisto leads you to the nearest one, and
-- from there on to the next.

local _, BN = ...

local Portals = {}

BN.Portals = Portals

local ceil, huge, max = math.ceil, math.huge, math.max
local format, gmatch, lower, match = string.format, string.gmatch, string.lower, string.match

local DRAINED = 902052                  -- what's on you after one: no other portal until it's gone
local ASK = 30                          -- seconds between two questions to the server
local CLOSE = 15                        -- yards from which you can talk to it
local HORDE, AWAY = 75, 100             -- about so many seconds you have to survive (Moophisto, December 26), and so many yards away from it you get nothing
local CACHE, TAKEN = 45, 3              -- seconds for the cache after that, and so long it still says so once you've opened it
local SOONEST, LATEST = 40, 300         -- no horde is over before that, and nothing that comes later says how long it was
local PAID = 10                         -- so many soul shards at once, with ashes, are what the survivors get
local CALM = 45                         -- after the time is up: so long without a fight, and it's over, whatever happened to the cache
local KEEP = 5                          -- so many of the last portals say how long the next one takes
local CHEST = "Champion's Cache"        -- what stands there when you've survived
local OPENING = { 3365, 6247, 6477, 6478, 21651, 22810 }        -- what you cast when you open something
local HIGHER = 5                        -- levels that a zone may be above yours
local CAST = 150                        -- yards that one rather walks than teleports
local NEARER = 60                       -- yards that another one has to be nearer, so that he doesn't point here and there
local REST = 600                        -- seconds that one stays away after "Skip it"
local FRESH = 0.9                       -- seconds that a list is good for
local STAY = 15                         -- who flies over a border for less than that is still in "the zone I'm in"

local places, placesFrom                -- number -> { id, map, x, y, zone }: all places where one can stand
local homes = {}                        -- zone -> true: those that have some
local mine, leftAt                      -- the zone that "the zone I'm in" means, and since when you're out of it
local goal, least                       -- the portal of that zone that you're on the way to from outside, and the fewest yards it has been so far
local land                              -- the continent that the server has spoken about
local open                              -- number -> true: those that are open there
local shut                              -- or, as it was before: number -> when that one is open again, and all the others are open
local askedAt = -99
local list, listAt = {}, -99
local on, target = false, nil
local first                             -- the number of the one that you've picked yourself
local skipped = {}                      -- number -> until when
local fight                             -- { spot, at, hot, over, taken, calm, ash, shard }: the one that you're fighting at
local opening                           -- when you've begun to open the cache

local function Places()
  local data = BN.Part("PortalData")

  if type(data) ~= "table" then
    return nil
  elseif placesFrom == data then
    return places
  end

  places, placesFrom, homes = {}, data, {}

  for key, area in pairs(data) do
    -- Ebonhold counts the maps of the game from one, the game itself from zero
    local zone = BN.ZONES[(tonumber(key) or 0) - 1]

    for _, one in ipairs(type(area) == "table" and type(area.portals) == "table" and area.portals or {}) do
      local id, x, y = tonumber(one.id), tonumber(one.x), tonumber(one.y)

      if id and x and y then
        places[id] = { id = id, map = tonumber(area.map), x = x, y = y, zone = zone }
        homes[zone or 0] = true
      end
    end
  end

  return places
end

-- "none" = Ebonhold's own addon doesn't know any, "asking" = the server hasn't said yet which ones are open on this continent, "inside", or "known"
function Portals.State()
  if not Places() then
    return "none"
  elseif IsInInstance() then
    return "inside"
  end

  return (not land or BN.map and BN.map ~= land) and "asking" or "known"
end

-- The server says it by itself on every continent that you come to, and after a login. This is for when it hasn't.
function Portals.Ask()
  local send, number = BN.Part("sendToServer"), BN.Part("CS", "REQUEST_TORMENT_PORTALS")

  if type(send) == "function" and number and GetTime() - askedAt >= ASK then
    askedAt = GetTime()
    BN.Call(send, number, "")
  end
end

-- What the server says: "571|open|9849083,9849084" is the whole list of a continent. An older one was "571|9849083:120", those that are closed with the
-- seconds until they're open again. Then it only says what changes: "571|9849083:0" is open now, "571|9849084:300" is closed.

local function Fresh()
  listAt = -99
  BN.Changed()
end

BN.Hear("1294", function(text)
  local map, rest = match(text, "^(%d+)|(.*)$")

  if not map then
    return
  end

  local ids = match(rest, "^open|(.*)$")

  land, open, shut = tonumber(map), ids and {} or nil, {}

  for id in gmatch(ids or "", "%d+") do
    open[tonumber(id)] = true
  end

  for id, seconds in gmatch(ids and "" or rest, "(%d+):(%d+)") do
    shut[tonumber(id)] = tonumber(seconds) > 0 and GetTime() + tonumber(seconds) or nil
  end

  Fresh()
end)

BN.Hear("1295", function(text)
  local map, rest = match(text, "^(%d+)|(.*)$")

  if not map or tonumber(map) ~= land then
    return
  end

  for id, seconds in gmatch(rest, "(%d+):(%d+)") do
    id, seconds = tonumber(id), tonumber(seconds)
    shut[id] = seconds > 0 and GetTime() + seconds or nil

    if open then
      open[id] = seconds == 0 and true or nil
    end
  end

  Fresh()
end)

-- you're standing in front of an open one
BN.Hear("1296", function(text)
  local id = tonumber(match(text, "^%d+|(%d+)$"))

  if id and land then
    shut[id] = nil

    if open then
      open[id] = true
    end

    Fresh()
  end
end)

-- you've fought at this one
BN.Hear("1297", function(text)
  local id = tonumber(match(text, "^%d+|(%d+)$"))

  if not id then
    return
  elseif land then
    shut[id] = huge

    if open then
      open[id] = nil
    end
  end

  fight = { spot = (Places() or {})[id], at = GetTime() }
  Fresh()
end)

local function IsOpen(id)
  if open then
    return open[id] or false
  end

  return (shut[id] or 0) <= GetTime()
end

-- how far one is for you, on foot or with a waystone, and whether its zone is too hard for you
local function Measure(one)
  local far, stones = BN.Far(one), BN.Stones()
  local level = one.zone and BN.ZoneLevel(one.zone)

  if one.stones ~= stones then
    one.stones, one.stone, one.from = stones, BN.StoneNear(one)
  end

  one.yards = far
  one.trip = one.stone and (not far or one.from + CAST < far) and one.stone or nil
  one.cost = one.trip and one.from + CAST or far or huge
  one.careful = level and level > UnitLevel("player") + HIGHER and level or nil
end

local function Nearer(a, b)
  if (a.careful == nil) ~= (b.careful == nil) then
    return a.careful == nil
  elseif a.cost ~= b.cost then
    return a.cost < b.cost
  end

  return a.id < b.id
end

-- All that are open on your continent: { id, map, x, y, zone, yards = on foot, trip = the waystone that brings you closer, from = yards from there,
-- careful = the level of a zone that's too hard for you }. The one that you reach first comes first, and those in hard zones come last.
function Portals.List()
  if Portals.State() ~= "known" then
    return {}
  elseif GetTime() - listAt < FRESH then
    return list
  end

  list, listAt = {}, GetTime()

  for id, one in pairs(Places()) do
    if one.map == land and IsOpen(id) then
      Measure(one)
      list[#list + 1] = one
    end
  end

  table.sort(list, Nearer)

  return list
end

-- those of one zone, for the maps
function Portals.InZone(zone)
  local some = {}

  for _, one in ipairs(zone and zone.map == land and Portals.List() or {}) do
    if one.zone == zone then
      some[#some + 1] = one
    end
  end

  return some
end

function Portals.Land()
  return BN.LANDS[land or 0]
end

-- whether a zone is on your continent and has places for them, also before the server has said anything
local function Near(zone)
  return zone and Places() and homes[zone] and zone.map == (BN.map or land) or false
end

-- Which ones he leads you to (a player's wish): "all", "here" for those of the zone that you're in, or the number of a zone as a text. A zone of another continent waits until you're back there.
function Portals.Pick()
  local pick = BN.opt.portalzone
  local zone = BN.ZONES[tonumber(pick) or 0]

  return (pick == "here" or Near(zone)) and pick or "all"
end

-- Whether you're out of "the zone I'm in", but on the way to a portal in it: from a waystone behind the border, or around a mountain. A fight on the way counts, too.
local function Coming()
  local far = on and target and target.zone == mine and BN.Far(target)

  if not far then
    return false
  elseif goal ~= target or far < least - 5 then
    goal, least = target, far
    return true
  end

  return UnitAffectingCombat("player") and true or false
end

-- the zone that it's about, or nil for all of them
function Portals.Only()
  local pick, now = Portals.Pick(), BN.zone

  if pick == "all" then
    return nil
  elseif pick ~= "here" then
    return BN.ZONES[tonumber(pick)]
  elseif not now or now == mine or mine and not homes[now] then
    -- in Dalaran, for example, there are never any, so it's still about the zone where you've been before
    leftAt, goal = nil, nil
  elseif mine and mine.map == now.map and Coming() then
    leftAt = GetTime()
  elseif not mine or not on or mine.map ~= now.map or leftAt and GetTime() - leftAt >= STAY then
    mine, leftAt, goal = now, nil, nil
  else
    leftAt = leftAt or GetTime()
  end

  return mine
end

-- those that it's about
function Portals.Some()
  local zone = Portals.Only()

  return zone and Portals.InZone(zone) or not zone and Portals.List() or {}
end

-- What one can pick: { pick, words }. Every zone of this continent that has places for them, with how many are open there.
function Portals.Zones()
  local count, names, all = {}, {}, Portals.List()
  local list = { { "all", BN.Speak("All in %s", BN.Tongue(Portals.Land() or "")) }, { "here", BN.zone and BN.Speak("The zone I'm in: %s", (Portals.Pick() == "here" and mine or BN.zone).name) or "The zone I'm in" } }

  for _, one in ipairs(all) do
    count[one.zone or 0] = (count[one.zone or 0] or 0) + 1
  end

  for zone in pairs(Places() and homes or {}) do
    if zone ~= 0 and Near(zone) then
      names[#names + 1] = zone
    end
  end

  table.sort(names, function(a, b) return a.name < b.name end)

  for _, zone in ipairs(names) do
    list[#list + 1] = { tostring(zone.id), format("%s  (%d)", zone.name, count[zone] or 0) }
  end

  return list
end

-- How long it took at the last portals until the reward came, the newest one last
local function Took()
  local list = BN.Under(BN.db, "portaltook")

  for index = #list, 1, -1 do
    if type(list[index]) ~= "number" then
      table.remove(list, index)
    end
  end

  return list
end

-- About how long the horde has to be survived. The server never says it. The portal's own words name a time, but the cache comes later than that (a player, January 1, 2027), so they only count when they're
-- longer. What your own last portals have shown is better than both. It's a guess all the same: that you've survived is only said when the game has shown it, see Watch.
function Portals.Seconds()
  local said, least = tonumber(BN.db.portalseconds) or 0, nil

  for _, seconds in ipairs(Took()) do
    least = math.min(least or seconds, seconds)
  end

  return max(said, least or HORDE)
end

-- the seconds until the last reward, or nil
function Portals.Last()
  local list = Took()

  return list[#list]
end

BN.On("GOSSIP_SHOW", function()
  local x, y, _, map = BN.Here()
  -- "75 seconds", "75 secondes", "75 Sekunden" or "75 segundos"
  local seconds = x and Places() and tonumber(match(GetGossipText() or "", "(%d+) [sS]e[ckg]"))

  for _, one in pairs(seconds and seconds >= 10 and seconds <= 600 and Places() or {}) do
    if one.map == map and BN.Yards(x, y, one.x, one.y) <= CLOSE then
      BN.db.portalseconds = seconds
      return BN.Changed()
    end
  end
end)

-- how many seconds it is until you can open another one, or nil
function Portals.Drained()
  for index = 1, 40 do
    local name, _, _, _, _, _, ends, _, _, _, spell = UnitDebuff("player", index)

    if not name then
      return nil
    elseif spell == DRAINED and ends and ends > GetTime() then
      return ends - GetTime()
    end
  end
end

-- "for 12 more minutes"
function Portals.Wait()
  local left = Portals.Drained()

  return left and (left > 60 and format("%d min", ceil(left / 60)) or "a minute") or nil
end

function Portals.On()
  return on
end

-- the fight at one that you're in: { spot, at, hot, over }, or nil. "over" is only there when it's certain.
function Portals.Fight()
  return fight
end

-- the place with this number, or nil
function Portals.Place(id)
  return (Places() or {})[id]
end

function Portals.Target()
  return on and target or nil
end

-- Teleports to the next one when you've survived one. Only with the tick for it, and with a bar and a No like everything else.
local function Trip()
  local one = target

  if on and BN.Does("portaltrip") and one and one.trip and not BN.HasSoon("trip") then
    BN.Soon({ key = "trip", keep = true, text = "Teleporting to " .. one.trip.short, why = "the next portal is near it", seconds = BN.opt.pause, can = BN.CanGo, run = function()
      if on and one.trip then
        BN.Go(one.trip)
      end
    end })
  end
end

-- It's certain now that you've survived: the reward has come, or the cache is open.
local function Survived()
  local took = GetTime() - fight.at

  fight.over = GetTime()
  BN.me.portals = (BN.me.portals or 0) + 1

  if took >= SOONEST and took <= LATEST then
    local list = Took()

    list[#list + 1] = math.floor(took + 0.5)

    while #list > KEEP do
      table.remove(list, 1)
    end
  end

  if on then
    BN.Cheer()
  end

  BN.Changed()
end

-- On a Torment every survivor gets ashes and a lot of shards at once. A creature never gives that.
local function Paid()
  local run = BN.Run()
  local ash, shard = tonumber(run.soulPoints), tonumber(run.soulShards)
  local paid = ash and shard and fight.ash and fight.shard and ash > fight.ash and shard - fight.shard >= PAID

  fight.ash, fight.shard = ash, shard

  return paid and GetTime() - fight.at >= SOONEST
end

local function Opened()
  opening = nil

  if fight and not fight.taken then
    if not fight.over then
      Survived()
    end

    fight.taken = GetTime()
  end
end

BN.On("UNIT_SPELLCAST_SENT", function(unit, spell, _, name)
  if unit ~= "player" or not fight then
    return
  end

  opening = name == CHEST and spell or nil

  -- the cache may have another name in another language
  for _, id in ipairs(not opening and GetTime() - fight.at >= SOONEST and OPENING or {}) do
    if spell and spell == GetSpellInfo(id) then
      opening = spell
    end
  end
end)

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
  if unit == "player" and opening and spell == opening then
    Opened()
  end
end)

-- some chests open without a cast that has their name, then it's the one under the mouse
BN.On("LOOT_OPENED", function()
  if fight and (opening or GameTooltip:IsShown() and GameTooltipTextLeft1 and GameTooltipTextLeft1:GetText() == CHEST) then
    Opened()
  end
end)

for _, event in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do
  BN.On(event, function(unit, spell)
    if unit == "player" and spell == opening then
      opening = nil
    end
  end)
end

-- The server says at which one you're fighting. From then on it's about staying alive and staying close, and after that about the cache. Nothing says when the horde is over, and the fight can pause between two
-- waves, so neither the time nor a pause is enough to say that you've survived.
local function Watch()
  if not fight then
    return
  end

  local now, far = GetTime(), fight.spot and BN.Far(fight.spot)

  fight.hot = fight.hot or UnitAffectingCombat("player") and true or false

  if UnitIsDeadOrGhost("player") or IsInInstance() or far and far > AWAY then
    fight, opening = nil, nil
  elseif fight.over then
    if now - fight.over >= CACHE or fight.taken and now - fight.taken >= TAKEN then
      fight, opening = nil, nil
      Trip()
    end
  elseif Paid() then
    Survived()
  elseif now - fight.at < Portals.Seconds() or UnitAffectingCombat("player") then
    fight.calm = nil
  else
    fight.calm = fight.calm or now

    if now - fight.calm >= CALM then
      BN.me.portals = (BN.me.portals or 0) + 1
      fight, opening = nil, nil
      Trip()
    end
  end
end

-- pick: "all", "here" or the number of a zone
function Portals.Choose(pick)
  BN.opt.portalzone = tostring(pick)
  mine, leftAt, goal, first = nil, nil, nil, nil
  Portals.Think()
  BN.Changed()
end

-- what somebody writes after /bull portal: a zone, or nil when there's none like that here
function Portals.Named(text)
  local word = lower(text or "")
  local zone = word ~= "" and BN.ZoneNamed(word)

  if word == "all" or word == "here" then
    return word
  end

  return Near(zone) and tostring(zone.id) or nil
end

function Portals.Think()
  Watch()

  if not on then
    return
  elseif Portals.State() == "asking" then
    Portals.Ask()
  end

  local best, same, own
  local zone = Portals.Only()

  for _, one in ipairs(Portals.List()) do
    if (skipped[one.id] or 0) <= GetTime() then
      if one.id == first then
        own = one
      end

      -- a zone that you've picked yourself may be above your level
      if (zone and one.zone == zone or not zone and not (one.careful and BN.opt.portalfit)) and (not BN.opt.portalrich or Portals.Rich(one)) then
        best = best or one
        same = one == target and one or same
      end
    end
  end

  if not own then
    first = nil
  end

  target = own or same and best.cost + NEARER >= same.cost and same or best
end

-- one: the one that he leads you to first
function Portals.Begin(one)
  if BN.Switch.Blocks("portal", function() Portals.Begin(one) end) then
    return
  end

  on, first, target = true, one and one.id or nil, one

  if one then
    skipped[one.id] = nil
  end

  BN.SetMode("portal")
  Portals.Think()
  BN.Changed()
end

function Portals.End()
  if on then
    on, first, target = false, nil, nil
    BN.StopSoon("trip")
  end
end

function Portals.Next()
  local old = target

  if old then
    skipped[old.id] = GetTime() + REST
    first = nil
  end

  Portals.Think()

  -- you've skipped all of them, which is quickly done in one zone: then it's the first one's turn again
  if old and not target then
    skipped = { [old.id] = skipped[old.id] }
    Portals.Think()
  end

  BN.Changed()
end

-- those that you've skipped count again
function Portals.Again()
  skipped = {}
  Portals.Think()
  BN.Changed()
end

-- there are some, but none of them has many humanoids
local function NoneRich()
  local some = Portals.Some()

  for _, one in ipairs(some) do
    if Portals.Rich(one) then
      return false
    end
  end

  return some[1] ~= nil
end

-- the words for the pointer
function Portals.Show()
  if not on then
    return nil
  end

  local state = Portals.State()
  local view = { title = "Demonic Portals", sign = "Head" }

  if fight and fight.over then
    view.title, view.line = "Survived!", "Open your cache, then it goes on"
    return view
  elseif fight then
    local left = ceil(Portals.Seconds() - (GetTime() - fight.at))

    view.title, view.line = "Survive the horde", left > 0 and format("%d s, stay within 100 yards", left) or "any moment now, stay within 100 yards"
    view.target = fight.spot
    return view
  elseif state == "none" then
    view.line = "Ebonhold's own addon doesn't know any"
    return view
  elseif state == "inside" then
    view.line = "outside, not in here"
    return view
  elseif state == "asking" then
    view.line = "asking the server which ones are open"
    return view
  elseif not target and BN.opt.portalrich and NoneRich() then
    view.line = "none with many humanoids right now"
    view.button = { "Show the others", function()
      BN.opt.portalrich = false
      Portals.Think()
      BN.Changed()
    end, "Moophisto leads you to the others, too. They bring less gold, but the cache, ashes and shards are the same." }

    return view
  elseif not target and Portals.Only() then
    local zone, all = Portals.Only(), Portals.List()

    if Portals.InZone(zone)[1] then
      view.line = "you've skipped the only one"
      view.button = { "Show it again", Portals.Again, "Moophisto leads you to it after all." }
    else
      view.line = BN.Speak("none open in %s right now", zone.name)
      view.note = all[1] and BN.Speak("%d in other zones", #all) or nil
      view.button = all[1] and { "All zones", function() Portals.Choose("all") end, "Moophisto leads you to the nearest one, whatever zone it's in." } or nil
    end

    return view
  elseif not target then
    view.line = "none open for you right now"
    view.note = BN.opt.portalfit and Portals.List()[1] and "there are some in harder zones" or nil
    view.button = view.note and { "Show them", function()
      BN.opt.portalfit = false
      Portals.Think()
      BN.Changed()
    end, "Moophisto leads you into zones above your level, too." } or nil

    return view
  end

  local wait = Portals.Wait()

  view.title, view.line, view.target = "Demonic Portal", BN.Where(target), target
  view.other = { "Skip it", Portals.Next, "On to the next one. This one comes again in ten minutes." }

  if wait then
    view.note = BN.UI.EMBER .. BN.Speak("Drained for %s, no other portal until then", BN.Tongue(wait)) .. "|r"
  elseif (target.yards or 999) <= CLOSE then
    view.line, view.note = "Talk to it: half of your life opens it", format("then survive about %d seconds next to it", Portals.Seconds())
  elseif target.careful then
    view.note = BN.UI.EMBER .. BN.Tongue(format("Careful: level %d and up", target.careful)) .. "|r"
  elseif Portals.Rich(target) then
    view.note = BN.UI.GOLD .. BN.Speak("%d%% humanoids: a lot more gold", Portals.Horde(target).share) .. "|r"
  end

  if target.trip then
    view.button = { "Teleport", function() BN.Go(target.trip) end, format("To %s, only %d yards from there.", target.trip.name, target.from) }
  end

  return view
end

function Portals.Resume()
  Portals.Begin()
end

BN.Start(function()
  local shown

  BN.Every(0.5, function()
    Portals.Think()

    if on then
      -- the words change with the place, with what's on you, and every second of a fight
      local now = format("%s:%s:%s:%s:%s", target and target.id or "", target and (target.yards or 999) <= CLOSE and "near" or "far", target and target.trip and target.trip.id or "",
        Portals.Wait() or "", fight and (fight.over and "over" or ceil(GetTime() - fight.at)) or Portals.State())

      if now ~= shown then
        shown = now
        BN.Changed()
      end
    end
  end)
end)
