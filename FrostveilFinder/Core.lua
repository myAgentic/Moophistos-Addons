-- Frostveil Finder: leads you to Frostveil Presents and Gifts on Project Ebonhold and shares every find live.
--
-- The server tells the client nothing about where these are, and an addon can't see objects around you. So this
-- works from a list of exact spots: the known tree piles, and every one that you or anyone else running the addon
-- opens. Each one opens once per account, so what you opened is never shown again, and neither is a place where nothing opened for you.

local ADDON, FF = ...
local CreateFrame = MooSize.Frame

FF.VERSION = GetAddOnMetadata("FrostveilFinder", "Version")
-- which files belong to this version, the .toc has the same code, see Size.lua
FF.LIST = "e4bd0bc5"
MooSize.Files("FrostveilFinder", "Frostveil Finder", FF.LIST)

local abs, max, min, sqrt, huge = math.abs, math.max, math.min, math.sqrt, math.huge
local format, gmatch, gsub, lower, match, sub = string.format, string.gmatch, string.gsub, string.lower, string.match,
  string.sub

FF.NAMES = { p = "Frostveil Present", g = "Frostveil Gift" }
FF.WORDS = { p = "Present", g = "Gift" }
FF.COLORS = { p = "|cff45e065", g = "|cffff5545" }  -- the same green and red as the icons
FF.ICONS = { p = "Interface\\AddOns\\FrostveilFinder\\Present", g = "Interface\\AddOns\\FrostveilFinder\\Gift" }

local BUFF = "Frostveil Fortune"        -- every opening refreshes it, so it confirms one
local ACHIEVEMENT = 30984               -- opening 100 Gifts; it counts along
local OPENING = { [GetSpellInfo(3365) or "Opening"] = true, [GetSpellInfo(22810) or "Opening - No Text"] = true }
local CONTINENTS = { Azeroth = 0, Kalimdor = 1, Expansion01 = 530, Northrend = 571 }

local SAME = { p = 8, g = 14 }          -- yards within which two exact spots are the same object
local LEVEL = 15                        -- yards of height that still count as the same floor
local THERE, PILE, WAIT = 8, 12, 30     -- standing at a spot; what is left behind; seconds without an opening
local UPSTAIRS = 5                      -- yards above or below you: you're still looking for the way there
local SIGHT, PLACE = 100, 30            -- yards from which one was seen, and that count as having looked there
local NEAR = 40                         -- yards from which you can tell that nothing is there
local LIKELY = 15                       -- yards around a predicted place in which the Gift should be
local APART = 335                       -- yards that two Gifts are always apart, see Likely.lua
local MOMENT, SAME_GIFT = 0.8, 3        -- seconds that an unsure sign of an opening waits for a sure one, and within which
                                        -- two sure ones mean the same Gift
local TREE = 45                         -- yards around a tree that belong to its pile
local ASIDE = 12 * 3600                 -- seconds a skipped spot stays hidden
local ENDS = 1798934400                 -- January 3, 2027: the event is over then, unless somebody still opens one
local FEED = 40                         -- finds the window remembers
local UNDO = 30                         -- so many things can be taken back
local HELLO = 6                         -- counts up when there is something new to say at the first login
local POSSIBLE, WRONG, CONFIRMED = FF.POSSIBLE, FF.WRONG, FF.CONFIRMED

local db
local spots, byKey = {}, {}
local target, chosen, thereSince
local undo = {}                         -- what has gone off your list, the last one at the end: { "mark" or "hide", keys } or { "report", spot }
local stood                             -- the spot where you've been standing, and nothing has opened so far
local lastOpened, lastSignal = -100, -100
local told = { p = -100, g = -100 }     -- when the game itself last named what was opened
local guess                             -- an opening that only unsure signs speak of so far: { kind, at, place }
local gifts, recountAt                  -- how many the achievement says you opened, and when to look again
local casting, hovered, hoveredAt
local buffCount, buffEnds, buffWorks, settled
local cleaned                           -- how many made up spots were taken out at login
local empty                             -- how many places where nothing had opened an older version would have shown again
local zoneFile                          -- the map of the zone you are in
local wasOff                            -- sharing had been switched off, which earlier versions allowed

FF.spots, FF.zones = spots, {}          -- spots by map, zones by number
FF.changed = 0                          -- counts up when there is something to redraw
FF.sums, FF.counts = {}, {}             -- by zone number: a checksum over the finds there, and how many there are

function FF.Say(text, ...)
  DEFAULT_CHAT_FRAME:AddMessage("|cff7fd5ffFrostveil:|r " .. (select("#", ...) > 0 and format(text, ...) or text))
end

-- zones: { number, name, map, left, right, top, bottom }; x runs north, y runs west

function FF.Inside(zone, m, x, y)
  return zone[3] == m and y <= zone[4] and y >= zone[5] and x <= zone[6] and x >= zone[7]
end

function FF.Percent(zone, x, y)
  return (zone[4] - y) / (zone[4] - zone[5]) * 100, (zone[6] - x) / (zone[6] - zone[7]) * 100
end

function FF.World(zone, px, py)
  return zone[6] - py / 100 * (zone[6] - zone[7]), zone[4] - px / 100 * (zone[4] - zone[5])
end

-- for a position without a known zone. Zone maps overlap: the one you are in wins, else the one where the
-- position is furthest from an edge
function FF.ZoneOf(m, x, y)
  if FF.zone and FF.Inside(FF.zone, m, x, y) then
    return FF.zone
  end

  local best, bestEdge

  for _, zone in pairs(FF.ZONES) do
    if FF.Inside(zone, m, x, y) then
      local px, py = FF.Percent(zone, x, y)
      local edge = min(px, 100 - px, py, 100 - py)

      if not best or edge > bestEdge then
        best, bestEdge = zone, edge
      end
    end
  end

  return best
end

function FF.Where(spot)
  return format("%s %.1f, %.1f", spot.zone[2], FF.Percent(spot.zone, spot.x, spot.y))
end

function FF.UpdateZone()
  if WorldMapFrame:IsShown() then
    return
  end

  SetMapToCurrentZone()

  local file = GetMapInfo()
  local zone = file and FF.ZONES[file]

  zoneFile = file

  FF.zone = zone
  FF.map = zone and zone[3] or CONTINENTS[file or ""] or FF.map
  FF.BossZone()
end

-- north, west, height, map
function FF.Here()
  if IsInInstance() or not FF.map then
    return nil
  end

  if EbonholdGetPlayerPosition then
    local x, y, z = EbonholdGetPlayerPosition()

    if type(x) == "number" and type(y) == "number" and (x ~= 0 or y ~= 0) then
      return x, y, z, FF.map
    end
  end

  local px, py = GetPlayerMapPosition("player")

  if FF.zone and not WorldMapFrame:IsShown() and (px > 0 or py > 0) then
    local x, y = FF.World(FF.zone, px * 100, py * 100)

    return x, y, nil, FF.map
  end

  return nil
end

function FF.Yards(spot, x, y)
  return sqrt((spot.x - x) ^ 2 + (spot.y - y) ^ 2)
end

local function Insert(spot)
  spots[spot.m] = spots[spot.m] or {}
  table.insert(spots[spot.m], spot)
  byKey[spot.key] = spot
  FF.changed = FF.changed + 1

  return spot
end

local function Drop(spot)
  for index, other in ipairs(spots[spot.m]) do
    if other == spot then
      table.remove(spots[spot.m], index)
      break
    end
  end

  byKey[spot.key] = nil
  FF.changed = FF.changed + 1
end

-- a Present under a tree, or (with a radius) the place from where one was seen
local function Add(zone, x, y, z, kind, source, radius)
  local key = format("%s%d:%.1f:%.1f", radius and source .. ":" or "", zone[3], x, y)

  return byKey[key] or Insert({ key = key, zone = zone, m = zone[3], x = x, y = y, z = z, kind = kind, source = source,
    radius = radius })
end

function FF.Nearest(m, x, y, limit, test)
  local best, bestYards = nil, limit

  for _, spot in ipairs(spots[m] or {}) do
    local yards = FF.Yards(spot, x, y)

    if yards <= bestYards and test(spot) then
      best, bestYards = spot, yards
    end
  end

  return best, bestYards
end

-- Every find has a state, see Code.lua. Presents under the trees come with the addon and have none.

function FF.Sure(spot)
  return spot.source ~= "likely" and (not spot.code or spot.source ~= "shared" or spot.state == CONFIRMED)
end

-- enough players found nothing there, or the only one who says otherwise is somebody you ignore
function FF.Wrong(spot)
  return spot.code and (spot.state == WRONG or not FF.Sure(spot) and db.ignored[lower(spot.finder or "")] ~= nil)
end

-- still something to do here for this account; what you picked yourself counts even if you hide its kind
function FF.Left(spot)
  if spot.covered or FF.Done(spot.key) or FF.Wrong(spot) or db.been[spot.key]
    or spot ~= chosen and not (FF.Sure(spot) or db[spot.source == "likely" and "likely" or "possible"]) then
    return false
  end

  return (db.aside[spot.key] or 0) <= time()
end

-- once one is opened, what was only seen from around there is answered, and what was predicted anywhere near
local function Cover(find)
  for _, spot in ipairs(spots[find.m]) do
    if spot.radius and spot.kind == find.kind
      and FF.Yards(spot, find.x, find.y) <= (spot.source == "likely" and APART or spot.radius) then
      spot.covered = true
      db.seen[spot.key] = nil
    end
  end
end

function FF.Known(m, x, y, z, kind)
  return FF.Nearest(m, x, y, SAME[kind], function(spot)
    return not spot.radius and spot.kind == kind and (not z or not spot.z or abs(spot.z - z) < LEVEL)
  end)
end

-- exact finds are saved per zone under their share code: db.spots[zone][code] = { height, source, finder, time, state }
-- source: "mine", "shared" (somebody else's) or "noted" (mine, but not sure enough to tell others)

-- Two players whose checksums of a zone are the same have the same list there. Notes are your own business.
local function Account(id, code, saved, sign)
  if saved and saved[2] ~= "noted" then
    FF.sums[id] = ((FF.sums[id] or 0) + sign * FF.Hash(code .. ";" .. saved[5])) % FF.PRIME
    FF.counts[id] = (FF.counts[id] or 0) + sign
  end
end

local function Save(spot)
  local id, code = spot.zone[1], spot.code
  local list = db.spots[id] or {}

  db.spots[id] = list
  Account(id, code, list[code], -1)
  list[code] = { spot.z or false, spot.source, spot.finder or false, spot.at or 0, spot.state }
  Account(id, code, list[code], 1)
end

local function Unsave(spot)
  local id, code = spot.zone[1], spot.code

  Account(id, code, db.spots[id][code], -1)
  db.spots[id][code] = nil
end

local function Exact(zone, code, z, source, finder, at, state)
  local kind, px, py = FF.Unfields(code)
  local x, y = FF.World(zone, px, py)

  return { key = zone[1] .. ";" .. code, code = code, zone = zone, m = zone[3], x = x, y = y, z = z, kind = kind,
    source = source, finder = finder, at = at, state = state or POSSIBLE }
end

-- what somebody else knows about a spot that is already on the list
local function Merge(known, z, state)
  local oldZ, oldState = known.z, known.state

  known.z, known.state = oldZ or z, max(oldState, state or POSSIBLE)

  if known.z ~= oldZ or known.state ~= oldState then
    known.near = nil  -- with a height it may be somebody else, see Nearby.lua
    Save(known)
    FF.changed = FF.changed + 1
  end
end

-- the listed spots that are the same object as this one
local function Same(spot)
  local same = {}

  for _, other in ipairs(spots[spot.m] or {}) do
    if not other.radius and other.kind == spot.kind and FF.Yards(other, spot.x, spot.y) <= SAME[spot.kind]
      and (not other.z or not spot.z or abs(other.z - spot.z) < LEVEL) then
      same[#same + 1] = other
    end
  end

  return same
end

-- everything that pointed at the old spot now means the new one
local function Replace(old, new)
  db.done[new.key], db.done[old.key] = db.done[old.key] or db.done[new.key], nil
  FF.Rekey(old.key, new.key)
  db.aside[new.key], db.aside[old.key] = db.aside[old.key] or db.aside[new.key], nil
  db.been[new.key], db.been[old.key] = db.been[old.key] or db.been[new.key], nil

  for _, find in ipairs(db.feed) do
    if find[1] == old.zone[1] and find[2] == old.code then
      find[1], find[2] = new.zone[1], new.code
    end
  end

  if target == old then
    FF.SetTarget(new)
  end

  if chosen == old then
    chosen = new
  end

  Unsave(old)
  Drop(old)
end

-- Adds an exact spot, or returns the one already listed there. Two players never stand on the same inch, so their
-- reports of one object differ a little. Everybody keeps the one whose zone and code sort first and drops the others
-- around it, so all lists end up alike no matter in which order the reports came in.
-- Also returns whether this is news, which it still is where you only had a note of your own.
function FF.Put(zone, kind, px, py, z, source, finder, at, state)
  local code = FF.Fields(kind, px, py)
  local known = FF.Find(zone[1], code)

  -- most of what others send is on the list already
  if known and known.source ~= "noted" and source ~= "noted" then
    Merge(known, z, state)

    return known, false
  end

  local spot = Exact(zone, code, z, source, finder, at, state)
  local same, news = Same(spot), true

  for _, known in ipairs(same) do
    if not known.code or source == "noted" then
      return known, false
    elseif known.source ~= "noted" then
      if known.zone[2] .. known.code <= zone[2] .. spot.code then
        Merge(known, nil, state)

        return known, false
      end

      news = false
    end
  end

  for _, known in ipairs(same) do
    if known.source ~= "noted" then
      spot.source, spot.finder, spot.at = known.source, known.finder, known.at
      spot.state = max(spot.state, known.state)
    end

    spot.came = spot.came or known.came
    Replace(known, spot)
  end

  Insert(spot)
  Save(spot)

  if #same == 0 then
    Cover(spot)
  end

  return spot, news
end

-- a spot other players have too stays saved but hidden, or the next sync would bring it back
function FF.Forget(spot)
  if spot.source == "noted" then
    Unsave(spot)
    Drop(spot)
  else
    db.done[spot.key] = 0
    db.seen[spot.key] = nil
    FF.changed = FF.changed + 1
  end
end

local function SetState(spot, state)
  if spot.code and spot.source ~= "noted" and spot.state ~= state then
    spot.state = state
    Save(spot)
    FF.changed = FF.changed + 1

    return true
  end

  return false
end

-- somebody opened it who isn't the one that found it
function FF.Confirm(spot, name)
  return name ~= spot.finder and SetState(spot, CONFIRMED)
end

-- somebody says that nothing is there
function FF.Doubt(spot, name)
  spot.doubters = spot.doubters or {}     -- since login

  if not spot.code or spot.state >= WRONG or spot.doubters[name] then
    return false
  end

  spot.doubters[name] = true

  return SetState(spot, name == spot.finder and WRONG or spot.state + 1)
end

local function Undo(kind, what)
  undo[#undo + 1] = { kind, what }

  if #undo > UNDO then
    table.remove(undo, 1)
  end
end

local function Close(spot)
  local x, y, _, m = FF.Here()

  return x and m == spot.m and FF.Yards(spot, x, y) <= NEAR
end

-- "there is nothing here". Only counts for others if you stand there.
function FF.Flag(spot)
  if (db.done[spot.key] or 0) > 0 then
    FF.Say("you opened that one yourself: %s.", FF.Where(spot))
    return
  end

  if db.flagged[spot.key] then
    FF.Say("you already reported that one: %s.", FF.Where(spot))
    return
  end

  if spot.source == "noted" then
    FF.Say("removed from your list: %s.", FF.Where(spot))
    FF.Forget(spot)
  elseif spot.code and spot.state ~= CONFIRMED and not Close(spot) then
    db.done[spot.key] = 0
    FF.Say("off your list: %s. To report it for everyone, go there and type /fv bad.", FF.Where(spot))
  elseif spot.code and spot.state ~= CONFIRMED then
    db.flagged[spot.key] = true
    db.done[spot.key] = 0
    Undo("report", spot)
    -- counts for everybody at the same moment, when the line with it goes out
    FF.Spread("wrong", spot)
    FF.Say((spot.state >= WRONG - 1 or spot.finder == UnitName("player"))
      and "reported %s. That's enough reports, it goes off everyone's list."
      or "reported %s. It's off your list, and off everyone's once another player reports it, too. /fv undo takes that back.", FF.Where(spot))
  else
    db.done[spot.key] = 0
    FF.Say(spot.code and "off your list: %s. This counts only for you, because two players have opened it."
      or spot.source == "likely" and "off your list: %s. It was only a prediction."
      or "off your list: %s. It came with the addon, so this counts only for you.", FF.Where(spot))
  end

  FF.changed = FF.changed + 1
  FF.Tick()
end

-- the find around you, or else the one the arrow points at
function FF.FlagHere()
  local x, y, _, m = FF.Here()
  local spot = x and FF.Nearest(m, x, y, NEAR, function(s)
    return s.code and (db.done[s.key] or 0) == 0 and not db.flagged[s.key]
  end) or target

  if spot and (not spot.radius or spot.source == "likely") then
    FF.Flag(spot)
  else
    FF.Say("there is no find around you to report, and the arrow has no target.")
  end
end

function FF.SetPossible(on)
  db.possible = on
  FF.changed = FF.changed + 1
  FF.Tick()
end

function FF.SetLikely(on)
  db.likely = on
  FF.changed = FF.changed + 1
  FF.Tick()
end

-- hides everything a player found and takes nothing from him any more, or takes that back
function FF.Ignore(name)
  local key, count = lower(name), 0

  FF.changed = FF.changed + 1

  if db.ignored[key] then
    db.ignored[key] = nil
    FF.Say("%s is no longer ignored.", name)
    FF.Tick()
    return
  end

  -- what others have confirmed is real, whoever found it first
  for _, list in pairs(spots) do
    for _, spot in ipairs(list) do
      count = count + (lower(spot.finder or "") == key and not FF.Sure(spot) and FF.Left(spot) and 1 or 0)
    end
  end

  db.ignored[key] = name

  for index = #db.feed, 1, -1 do
    if lower(db.feed[index][3] or "") == key then
      table.remove(db.feed, index)
    end
  end

  FF.Say("ignoring %s: %d of the finds nobody else has confirmed are hidden, and new ones will be, too. The same command "
    .. "takes it back.", name, count)
  FF.Tick()
end

-- "I opened that one before I had this addon". A pile under a tree goes as a whole.
function FF.Mark(spot)
  local marked = {}

  for _, other in ipairs(spots[spot.m]) do
    local included = other == spot
      or (spot.source == "tree" and other.source == "tree" and FF.Yards(other, spot.x, spot.y) < TREE)

    if included and not FF.Done(other.key) then
      FF.Note(other)
      db.done[other.key] = time()
      marked[#marked + 1] = other.key
    end
  end

  Undo("mark", marked)
  FF.changed = FF.changed + 1
  FF.Say("marked as opened: %s. /fv undo takes that back.", FF.Where(spot))
  FF.Tick()
end

-- "/fv undo": the last thing that went off your list, and then the one before
function FF.Unmark()
  local last = table.remove(undo)

  if not last then
    FF.Say("nothing to undo.")
    return
  end

  local kind, what = last[1], last[2]

  if kind == "report" then
    -- the others only hear of it when it hasn't gone out yet
    FF.Unspread("wrong", what)
    db.flagged[what.key], db.done[what.key] = nil, nil
  else
    for _, key in ipairs(what) do
      if kind == "mark" then
        FF.Unnote(key)
        db.done[key] = FF.OpenedBy(key) and db.done[key] or nil
      else
        db.aside[key], db.been[key] = nil, nil
      end
    end
  end

  -- otherwise the same half a minute there would count again at once
  thereSince, stood = nil, nil
  FF.changed = FF.changed + 1
  FF.Say(kind == "report" and "back on your list." or "back on the list.")
  FF.Tick()
end

-- a live find, yours or somebody else's: into the window's list and on screen
function FF.Announce(spot, finder, mine)
  table.insert(db.feed, 1, { spot.zone[1], spot.code, finder, time() })
  db.feed[FEED + 1] = nil
  FF.ShowFind(spot, finder, mine)
end

-- kind is nil when only the buff says so. That is enough to tick off a known spot, or to note one for yourself,
-- but not to tell others about it. place is where you were then, if you may have moved on since.
local function Opened(kind, place)
  local x, y, z, m = FF.Here()

  if place and place[1] then
    x, y, z, m = place[1], place[2], place[3], place[4]
  end

  if not x then
    return
  end

  lastOpened = GetTime()

  local function Fits(spot)
    return not spot.radius and (not kind or spot.kind == kind) and (not z or not spot.z or abs(spot.z - z) < LEVEL)
      and not (kind and spot.source == "noted")
  end

  local reach = SAME[kind or "p"]
  local spot = FF.Nearest(m, x, y, reach, function(s) return Fits(s) and not FF.Done(s.key) end)
    or FF.Nearest(m, x, y, reach, Fits)

  if not spot then
    local zone = FF.ZoneOf(m, x, y)

    if not zone then
      return
    end

    local px, py = FF.Percent(zone, x, y)

    spot = FF.Put(zone, kind or "g", px, py, z, kind and "mine" or "noted", UnitName("player"), time())

    if kind then
      FF.Share(spot)
      FF.Announce(spot, UnitName("player"), true)
    else
      FF.Say("you opened something at %s, but I couldn't tell what. To share it, type /fv add for a Gift or "
        .. "/fv add present.", FF.Where(spot))
    end
  else
    if spot.source == "shared" and FF.Confirm(spot, UnitName("player")) then
      FF.Spread("opened", spot)
    end

    -- not every player's game tells the height
    if z and spot.code and not spot.z and spot.source ~= "noted" then
      Merge(spot, z)
      FF.Spread("found", spot)
    end
  end

  if kind then
    FF.Alive()
  end

  FF.Note(spot, kind)
  db.done[spot.key] = time()
  db.aside[spot.key], db.been[spot.key], db.flagged[spot.key] = nil, nil, nil
  FF.changed = FF.changed + 1
  FF.Tick()
end

-- kinds: what the mouse, a cast or a loot window says is being opened

local function KindOf(name)
  name = type(name) == "string" and lower(name)

  for kind, full in pairs(FF.NAMES) do
    if name == lower(full) then
      return kind
    end
  end

  return nil
end

local function Look()
  local kind = GameTooltip:IsShown() and GetMouseFocus() == WorldFrame and KindOf(GameTooltipTextLeft1:GetText())

  if kind then
    hovered, hoveredAt = kind, GetTime()
  end

  return kind
end

local function Seen(zone, x, y, z, kind)
  local spot = Add(zone, x, y, z, kind, "seen", SIGHT)

  db.seen[spot.key] = { zone[1], x, y, z or false, kind }

  return spot
end

local function LookForNew()
  local kind = Look()
  local x, y, z, m

  if kind then
    x, y, z, m = FF.Here()
  end

  if not x or FF.Nearest(m, x, y, SIGHT, function(s) return s.kind == kind and (not s.radius or s.source == "seen") end) then
    return
  end

  local zone = FF.ZoneOf(m, x, y)

  if zone then
    FF.Say("%s in sight near %s. Open it to save and share the exact spot.", FF.NAMES[kind],
      FF.Where(Seen(zone, x, y, z, kind)))
  end
end

local function RecentKind()
  local now = GetTime()

  if casting and now - casting.at < 8 then
    return casting.kind
  end

  return hovered and now - hoveredAt < 5 and hovered or nil
end

-- One opening can show in many ways. The surest are a line in chat, "Frostveil Present opened: 1 Frostflake.", and one more
-- Gift on the achievement. The buff comes with it but doesn't say what it was, and casts and loot windows may mean
-- something else. So those wait a moment for a sure sign, and count only if there is none.

local function Guess(kind)
  local now = GetTime()

  if guess then
    guess.kind = guess.kind or kind
  elseif now - max(told.p, told.g) > 2 then
    guess = { kind = kind, at = now, place = { FF.Here() } }
  end
end

local function Told(kind)
  local now = GetTime()

  -- a Gift may show in chat and in the achievement
  if kind == "g" and now - told.g < SAME_GIFT then
    return
  end

  local place = guess and guess.place

  told[kind], guess = now, nil
  Opened(kind, place)
end

local function Signal(kind)
  if not buffWorks and GetTime() - lastSignal > 1 then
    lastSignal = GetTime()
    Guess(kind)
  end
end

-- opened and needed for the achievement, or nothing where the game doesn't have it
function FF.Gifts()
  local known, _, _, _, count, needed = pcall(GetAchievementCriteriaInfo, ACHIEVEMENT, 1)

  if known and type(count) == "number" then
    return count, needed
  end

  return nil
end

local function Recount()
  local count = FF.Gifts()

  if settled and gifts and count == gifts + 1 then
    Told("g")
  end

  gifts, recountAt = count, nil
end

local events = {}

function events.UNIT_SPELLCAST_SENT(unit, spell, _, name)
  if unit ~= "player" then
    return
  end

  local kind = KindOf(name)

  -- some objects are opened without their name in the cast; what is under the mouse has it
  if not kind and (name or "") == "" and OPENING[spell] then
    kind = Look()
  end

  if kind and (not name or name == "" or UnitName("target") ~= name) then
    casting = { spell = spell, kind = kind, at = GetTime() }
  end
end

function events.UNIT_SPELLCAST_SUCCEEDED(unit, spell)
  if unit == "player" and casting and casting.spell == spell then
    Signal(casting.kind)
  end
end

function events.LOOT_OPENED()
  Look()

  if hovered and GetTime() - hoveredAt < 1.5 then
    Signal(hovered)
  end
end

function events.CHAT_MSG_SYSTEM(text)
  text = lower(gsub(gsub(text or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))

  local word = match(text, "frostveil (%a+) opened")

  if word == "present" or word == "gift" then
    Told(word == "gift" and "g" or "p")
  elseif match(text, "frostveil gift") then
    hovered, hoveredAt = "g", GetTime()
  end
end

-- any progress in any achievement; the number may follow a little later
function events.CRITERIA_UPDATE()
  Recount()
  recountAt = GetTime() + 0.35
end

local function ReadBuff()
  local name, _, _, count, _, _, ends = UnitBuff("player", BUFF)

  if name then
    return count or 0, ends or 0
  end

  return nil
end

function events.UNIT_AURA(unit)
  if unit ~= "player" or not settled then
    return
  end

  local count, ends = ReadBuff()

  if not count then
    return
  end

  local kind, later = RecentKind(), ends - buffEnds

  -- the server may also just set it again, after a death for example: then neither number really moves
  if count > buffCount or later > (kind and 0.9 or 60) then
    buffWorks = true

    if GetTime() - lastSignal > 2 then
      Guess(kind)
    end
  end

  buffCount, buffEnds = count, ends
end

-- seconds until your bonus runs out, or nil
function FF.Bonus()
  local _, ends = ReadBuff()

  return ends and ends > GetTime() and ends - GetTime() or nil
end

-- the arrow's target

function FF.SetAside(spot)
  db.aside[spot.key] = time() + ASIDE
  FF.changed = FF.changed + 1
end

-- You've been there, and nothing opened for you. Then your account has most likely opened it before, when nobody wrote that down. It doesn't come again by itself, but it isn't gone, either: "/fv reset"
-- and the page My finds bring all of them back.
local function Hide(list, been)
  local keys = {}

  for _, spot in ipairs(list) do
    if been then
      db.been[spot.key] = time()
      FF.changed = FF.changed + 1
    else
      FF.SetAside(spot)
    end

    keys[#keys + 1] = spot.key
  end

  if keys[1] then
    Undo("hide", keys)
  end

  return #keys
end

local function LeavePile(m, x, y, been)
  local list = {}

  for _, spot in ipairs(spots[m] or {}) do
    if not spot.radius and FF.Left(spot) and FF.Yards(spot, x, y) <= PILE then
      list[#list + 1] = spot
    end
  end

  return Hide(list, been)
end

-- how many places there are where nothing opened for you: Gifts, Presents
function FF.Empty()
  local count = { g = 0, p = 0 }

  for key in pairs(db.been) do
    local spot = byKey[key]

    if spot and not FF.Done(key) and not FF.Wrong(spot) and not spot.covered then
      count[spot.kind] = count[spot.kind] + 1
    end
  end

  return count.g, count.p
end

function FF.Skip()
  if not target then
    FF.Say("there's nothing to skip.")
    return
  end

  local skipped = target
  -- you've had a look there, so this doesn't mean "later"
  local been = stood == skipped and not InCombatLockdown()

  if skipped.name then
    FF.Unchoose()
  elseif skipped.radius then
    Hide({ skipped }, been)
  else
    LeavePile(skipped.m, skipped.x, skipped.y, been)
  end

  FF.Say(skipped.name and "skipped %s." or been and "off your list: %s, because nothing opened while you were there. /fv undo takes that back."
    or "skipped %s, it comes again tomorrow. /fv undo takes that back.", skipped.name or FF.Where(skipped))
  FF.Tick()
end

-- true once you have been at the target and there is nothing more to wait for
local function DoneHere(m, x, y)
  local yards, now = FF.Yards(target, x, y), GetTime()

  -- the merchant or a boss, see Event.lua
  if target.name then
    local done = FF.BeenThere(target, yards)

    chosen = not done and chosen or nil

    return done
  elseif target.radius then
    if yards <= PLACE then
      target.visited, stood = true, target
    elseif target.visited and yards > target.radius + 40 then
      target.visited = nil
      Hide({ target }, true)
      return true
    end

    return false
  end

  local _, _, z = FF.Here()
  local height = z and target.z

  if yards > THERE or IsFlying() or height and abs(height - z) >= UPSTAIRS then
    thereSince = nil
    return false
  end

  thereSince, stood = thereSince or now, target

  if now - max(thereSince, lastOpened) < WAIT or InCombatLockdown() then
    return false
  end

  thereSince = nil

  if LeavePile(m, x, y, true) > 0 then
    FF.Say(not FF.Sure(target) and "nothing opened here, so it's off your list, and /fv undo takes that back. If there is no %s here at all, |cffffd200/fv bad|r reports it for everyone."
      or now - lastOpened < WAIT * 3 and "nothing left to open here, moving on."
      or "nothing left to open here, so your account has most likely opened it before. It's off your list now. /fv undo takes that back.", FF.WORDS[target.kind])
  end

  return true
end

function FF.SetTarget(spot)
  if spot ~= target then
    target, thereSince, stood = spot, nil, nil
    FF.target = spot
  end
end

-- picked in the window, on the map or in chat: stays the target until it is done or skipped. Returns whether it can be.
function FF.Choose(spot, quiet)
  local _, _, _, m = FF.Here()

  if FF.Done(spot.key) or FF.Wrong(spot) then
    local who = FF.OpenedBy(spot.key)

    FF.Say((db.done[spot.key] or 0) > 0 and (who and who ~= UnitName("player") and who .. " already opened that one: %s." or "you already opened that one: %s.") or "that one is off your list: %s.",
      FF.Where(spot))
    return false
  end

  db.aside[spot.key], db.been[spot.key] = nil, nil
  chosen = spot
  FF.ShowArrow(true)

  if not quiet then
    FF.Say(m and m ~= spot.m and "%s is on another continent. The arrow points there once you arrive."
      or "arrow set to %s.", (spot.name and spot.name .. ", " or "") .. FF.Where(spot))
  end

  return true
end

function FF.IsChosen(spot)
  return spot == chosen
end

function FF.Unchoose()
  chosen = nil
  FF.SetTarget(nil)
  FF.Tick()
end

-- The other side's capitals have guards, and nobody there likes you.
local CAPITALS = { Alliance = { ["Stormwind City"] = true, Ironforge = true, Darnassus = true, ["The Exodar"] = true }, Horde = { Orgrimmar = true, Undercity = true, ["Thunder Bluff"] = true, ["Silvermoon City"] = true } }

local theirs

-- why somebody should think twice before going there, or nil
function FF.Careful(spot)
  theirs = theirs or CAPITALS[UnitFactionGroup("player") == "Horde" and "Alliance" or "Horde"]

  if spot.zone and theirs[spot.zone[2]] then
    return "the other side's city"
  end
end

-- Is the event over? A Gift or Present that anybody opens after its last day says that it isn't.
function FF.Over()
  return time() >= ENDS and (db.lastLive or 0) < ENDS
end

function FF.Alive()
  db.lastLive = time()
end

function FF.Tick()
  if not (db.arrow or FF.led) then
    return
  end

  local x, y, _, m = FF.Here()

  if not x then
    FF.SetTarget(nil)
    return
  end

  if target and (target.m ~= m or not FF.Left(target) or DoneHere(m, x, y)) then
    FF.SetTarget(nil)
  end

  if chosen and not FF.Left(chosen) then
    chosen = nil
  end

  if chosen and chosen.m == m then
    FF.SetTarget(chosen)
    return
  end

  local best, yards = FF.Nearest(m, x, y, huge, function(s) return FF.Left(s) and FF.Sure(s) and not FF.Careful(s) end)
  -- an unconfirmed one has to be clearly closer
  local maybe, maybeYards = FF.Nearest(m, x, y, best and yards * 0.6 or huge, function(s) return FF.Left(s) and not FF.Sure(s) and not FF.Careful(s) end)

  best, yards = maybe or best, maybe and maybeYards or yards

  -- what's dangerous only when nothing else is left
  if not best then
    best, yards = FF.Nearest(m, x, y, huge, FF.Left)
  end

  if not target or not best then
    FF.SetTarget(best)
  elseif best ~= target then
    -- stay with the current one unless the other is clearly closer
    if yards < FF.Yards(target, x, y) * 0.6 - 10 or (target.radius and not best.radius and yards < 60) then
      FF.SetTarget(best)
    end
  end
end

-- what is left, nearest first, with each pile under a tree as one entry: { spot, yards, count }
function FF.List(m, x, y, zone)
  local all, list = {}, {}

  for _, spot in ipairs(spots[m] or {}) do
    if FF.Left(spot) and (not zone or spot.zone == zone) then
      all[#all + 1] = { spot = spot, yards = FF.Yards(spot, x, y), count = 1 }
    end
  end

  table.sort(all, function(a, b) return a.yards < b.yards end)

  for _, entry in ipairs(all) do
    local pile

    if entry.spot.source == "tree" then
      for _, other in ipairs(list) do
        if other.spot.source == "tree" and FF.Yards(entry.spot, other.spot.x, other.spot.y) < TREE then
          pile = other
          break
        end
      end
    end

    if pile then
      pile.count = pile.count + 1
    else
      list[#list + 1] = entry
    end
  end

  return list
end

function FF.CountOpened()
  local opened, known, sure = { p = 0, g = 0 }, 0, 0

  for _, list in pairs(spots) do
    for _, spot in ipairs(list) do
      if not spot.radius and not FF.Wrong(spot) then
        known, sure = known + 1, sure + (FF.Sure(spot) and 1 or 0)

        if (db.done[spot.key] or 0) > 0 then
          opened[spot.kind] = opened[spot.kind] + 1
        end
      end
    end
  end

  return opened, known, sure
end

function FF.Reset()
  db.aside, db.been = {}, {}
  FF.changed = FF.changed + 1

  -- what was only hidden is back already, the rest can still be taken back
  for index = #undo, 1, -1 do
    if undo[index][1] == "hide" then
      table.remove(undo, index)
    end
  end
end

function FF.Find(zone, code)
  return byKey[zone .. ";" .. code]
end

function FF.SpotOf(key)
  return byKey[key]
end

-- startup

local function Upgrade()
  -- version 1.0 kept its finds by world position
  for _, old in pairs(db.found or {}) do
    local zone = FF.zones[old[1]]
    local source = old[6] == "found" and "mine" or old[6]
    local px, py = FF.Percent(zone, old[2], old[3])
    local spot = FF.Put(zone, old[5], px, py, old[4] or nil, source, source ~= "shared" and UnitName("player") or nil, time())
    local key = format("%d:%.1f:%.1f", zone[3], old[2], old[3])

    db.done[spot.key] = db.done[spot.key] or db.done[key]
    db.done[key] = nil
  end

  db.found = nil

  -- and 1.1 guessed: towns, places named on Discord, quest NPCs
  for _, list in ipairs({ db.done, db.aside, db.been }) do
    for key in pairs(list) do
      if match(key, "^told:") or match(key, "^town:") or match(key, "^hunch:") then
        list[key] = nil
      end
    end
  end

  db.hunches = nil

  -- whether the channel showed in chat: up to 1.2, and up to 1.3.1
  db.chat, db.visible = nil, nil
end

-- takes out the spots that versions up to 1.3.1 made up, see FF.Bogus, and adds the state those didn't have: somebody else
-- found it and you opened it, that makes two
local function CleanUp()
  local removed = 0

  for id, list in pairs(db.spots) do
    for code, saved in pairs(list) do
      local key, _, px, py = id .. ";" .. code, FF.Unfields(code)

      saved[5] = saved[5] or saved[2] == "shared" and (db.done[key] or 0) > 0 and CONFIRMED or POSSIBLE

      if saved[2] == "shared" and FF.Bogus(px, py) then
        list[code], db.done[key], db.aside[key], db.been[key], db.flagged[key] = nil, nil, nil, nil, nil
        removed = removed + 1
      else
        Account(id, code, saved, 1)
      end
    end
  end

  for index = #db.feed, 1, -1 do
    local find = db.feed[index]

    if not (db.spots[find[1]] and db.spots[find[1]][find[2]]) then
      table.remove(db.feed, index)
    end
  end

  cleaned = removed > 0 and removed or nil
end

local function Load()
  local defaults = { done = {}, aside = {}, spots = {}, seen = {}, feed = {}, member = {},
    ignored = {}, flagged = {}, pins = {}, moved = {}, names = {}, looted = {}, bosses = {}, tiers = {}, roles = {}, group = {}, places = {}, herd = {},
    possible = true, likely = false, tab = true, popup = true, sound = true, map = true, minimap = true, button = true,
    bossnews = true }

  FrostveilFinderDB = FrostveilFinderDB or {}
  db = FrostveilFinderDB
  FF.db = db
  wasOff, db.share = db.share == false, nil

  for key, value in pairs(defaults) do
    if db[key] == nil then
      db[key] = value
    end
  end

  -- up to 2.3 a place where nothing had opened came back after half a day, and all of them together were a long way for nothing
  if type(db.been) ~= "table" then
    db.been, db.aside, empty = db.aside, {}, 0

    for _ in pairs(db.been) do
      empty = empty + 1
    end
  end

  FF.StartCharacters()

  for _, zone in pairs(FF.ZONES) do
    FF.zones[zone[1]] = zone
  end

  for file, lines in pairs(FF.PRESENTS) do
    for _, line in ipairs(lines) do
      for x, y, z in gmatch(line, "([^,;]+),([^,;]+),([^,;]+)") do
        Add(FF.ZONES[file], tonumber(x), tonumber(y), tonumber(z), "p", "tree")
      end
    end
  end

  local likely = gsub(FF.LIKELY, "%s", "")

  for at = 1, #likely, FF.FIND do
    local zone, kind, px, py, z = FF.UnpackFind(sub(likely, at, at + FF.FIND - 1))
    local x, y = FF.World(zone, px, py)

    Add(zone, x, y, z, kind, "likely", LIKELY)
  end

  for _, spot in pairs(db.seen) do
    Add(FF.zones[spot[1]], spot[2], spot[3], spot[4] or nil, spot[5], "seen", SIGHT)
  end

  CleanUp()

  for id, list in pairs(db.spots) do
    for code, saved in pairs(list) do
      Cover(Insert(Exact(FF.zones[id], code, saved[1] or nil, saved[2], saved[3] or nil, saved[4], saved[5])))
    end
  end

  Upgrade()

  -- what players had found when this version was made. Everyone has these, so an export code can leave them out.
  FF.Unpack(FF.FOUND, function(zone, kind, px, py, z, state)
    FF.Put(zone, kind, px, py, z, "shared", nil, nil, state).came = true
  end)

  FF.PRESENTS, FF.FOUND, FF.LIKELY = nil, nil, nil
end

local frame = CreateFrame("Frame")
local sinceLook, sinceTick, sinceSecond, wait = 0, 0, 0, nil

function events.PLAYER_LOGIN()
  Load()
  MooHerd:Join("F", "Frostveil Finder", FF.VERSION, db.herd, GetAddOnMetadata(ADDON, "X-Public"))
  db.ring = type(db.ring) == "table" and db.ring or {}
  MooRing:Join(db.ring)
  FF.StartArrow()
  FF.StartScan()
  FF.StartEvent()
  FF.StartMap()
  FF.StartMinimap()
  FF.StartPanel()
  FF.StartButton()
  FF.StartChannel()
  FF.StartGroups()
end

function events.PLAYER_ENTERING_WORLD()
  settled, wait = nil, 5
  FF.UpdateZone()
end

function events.ZONE_CHANGED_NEW_AREA()
  FF.UpdateZone()
end

for event in pairs(events) do
  frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
  events[event](...)
end)

frame:SetScript("OnUpdate", function(_, elapsed)
  if not db then
    return
  end

  sinceLook, sinceTick, sinceSecond = sinceLook + elapsed, sinceTick + elapsed, sinceSecond + elapsed

  if recountAt and GetTime() >= recountAt then
    Recount()
  end

  if guess and GetTime() - guess.at >= MOMENT then
    local last = guess

    guess = nil
    Opened(last.kind, last.place)
  end

  if sinceLook >= 0.2 then
    sinceLook = 0
    LookForNew()
  end

  if sinceTick >= 0.5 then
    sinceTick = 0
    FF.Tick()
  end

  if sinceSecond >= 1 then
    sinceSecond = 0
    FF.TormentTick()
    FF.BossTick()
    FF.GroupTick()
  end

  if wait then
    wait = wait - elapsed

    if wait <= 0 then
      wait, settled = nil, true
      FF.UpdateZone()
      buffCount, buffEnds = ReadBuff()
      buffCount, buffEnds = buffCount or 0, buffEnds or 0
      gifts = FF.Gifts()

      if cleaned then
        FF.Say("removed %d wrong %s that an older version had put on your list by mistake.", cleaned,
          cleaned == 1 and "spot" or "spots")
        cleaned = nil
      end

      if (empty or 0) > 0 then
        FF.Say("%d %s where nothing had opened for you, or that you had skipped, won't come back every day any more. |cffffd200/fv reset|r shows all of them again.", empty,
          empty == 1 and "place" or "places")
        empty = nil
      end

      if db.hello ~= HELLO and _G.BullNecessities then
        -- As a part of another window it stays quiet: no window of its own, and no question on top of the other one's. The page there has the same as ticks.
        db.hello = HELLO
        FF.Say("Frostveil Finder is in the window of Bull Necessities by Moophisto. What you open goes to everybody with this addon, with your character's name.")
      elseif db.hello ~= HELLO then
        local last = tonumber(db.hello) or 0

        if not db.hello then
          FF.Say("ready. |cffffd200/fv|r opens this window, |cffffd200/frostveil|r turns the arrow on or off.")
          FrostveilFinderPanel:Show()
        end

        if last < 4 then
          FF.Say("%syou get what everyone finds, and everyone gets what you find, with your character's name. That is always on. "
            .. "If you don't want to share, please don't use this addon.", wasOff and "sharing is back on: " or "")
          FF.Say("what only one player has opened so far is marked as possible. If nothing is there, Shift+right-click its "
            .. "icon or type |cffffd200/fv bad|r.")
        end

        FF.Say("the world bosses: put one on target, alive or dead, and everybody with the addon knows. |cffffd200/fv event|r says when "
          .. "they come back, |cffffd200/fv groups|r finds a group for them, and |cffffd200/fv tp|r travels to the waystone nearest to "
          .. "the arrow's target.")
        db.hello = HELLO

        -- 1.5 has asked already
        if last < 5 then
          FF.AskLikely()
        end
      end
    end
  end
end)

-- Setting the map makes other addons redraw theirs, so only when you had looked at another one
WorldMapFrame:HookScript("OnHide", function()
  if GetMapInfo() ~= zoneFile then
    FF.UpdateZone()
  end
end)
