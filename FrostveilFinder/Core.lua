-- Frostveil Finder: leads you to Frostveil Presents and Gifts on Project Ebonhold and shares every find live.
--
-- The server tells the client nothing about where these are, and an addon can't see objects around you. So this
-- works from a list of exact spots: the known tree piles, and every one that you or anyone else running the addon
-- opens. Each one opens once per account, so what you opened is never shown again.

local _, FF = ...

local abs, max, min, sqrt, huge = math.abs, math.max, math.min, math.sqrt, math.huge
local format, gmatch, gsub, lower, match = string.format, string.gmatch, string.gsub, string.lower, string.match

FF.NAMES = { p = "Frostveil Present", g = "Frostveil Gift" }
FF.WORDS = { p = "Present", g = "Gift" }
FF.COLORS = { p = "|cff45e065", g = "|cffff5545" }  -- the same green and red as the icons
FF.ICONS = { p = "Interface\\AddOns\\FrostveilFinder\\Present", g = "Interface\\AddOns\\FrostveilFinder\\Gift" }

local BUFF = "Frostveil Fortune"        -- every opening refreshes it, so it confirms one
local OPENING = { [GetSpellInfo(3365) or "Opening"] = true, [GetSpellInfo(22810) or "Opening - No Text"] = true }
local CONTINENTS = { Azeroth = 0, Kalimdor = 1, Expansion01 = 530, Northrend = 571 }

local SAME = { p = 8, g = 14 }          -- yards within which two exact spots are the same object
local LEVEL = 15                        -- yards of height that still count as the same floor
local THERE, PILE, WAIT = 8, 12, 12     -- standing at a spot; what is left behind; seconds without an opening
local SIGHT, PLACE = 100, 30            -- yards from which one was seen, and that count as having looked there
local TREE = 45                         -- yards around a tree that belong to its pile
local OPENED, MISSING = 3, -1           -- what a vote counts: an opening is proof, "not there" may be a poor look
local REJECTED = -3                     -- total at which a spot disappears for everyone
local ASIDE = 12 * 3600                 -- seconds a skipped spot stays hidden
local FEED = 40                         -- finds the window remembers

local db
local spots, byKey = {}, {}
local target, chosen, thereSince
local marked                            -- keys of what was last marked as opened by hand
local lastOpened, lastSignal = -100, -100
local casting, hovered, hoveredAt
local buffCount, buffEnds, buffWorks, settled

FF.spots, FF.zones = spots, {}          -- spots by map, zones by number
FF.changed = 0                          -- counts up when there is something to redraw
FF.dirty = {}                           -- zones whose list changed since the channel last looked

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

  FF.zone = zone
  FF.map = zone and zone[3] or CONTINENTS[file or ""] or FF.map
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

-- votes on reported spots: db.votes[key][player] = OPENED or MISSING. db.voted[key] is which of your characters voted,
-- since each spot opens once per account.
function FF.Vote(spot, name, opened)
  local votes = db.votes[spot.key] or {}

  -- whoever opened it can't say later that it isn't there
  if votes[name] ~= OPENED then
    votes[name] = opened and OPENED or MISSING
    db.votes[spot.key] = votes
    FF.changed = FF.changed + 1
  end
end

local function Cast(spot, opened)
  local me = UnitName("player")

  if db.voted[spot.key] and db.voted[spot.key] ~= me and db.votes[spot.key] then
    db.votes[spot.key][db.voted[spot.key]] = nil
  end

  db.voted[spot.key] = me
  FF.Vote(spot, me, opened)
  FF.ShareVote(spot, opened)
end

-- how many opened it, and how many didn't find it
function FF.Votes(key)
  local opened, missing = 0, 0

  for _, vote in pairs(db.votes[key] or {}) do
    if vote == OPENED then
      opened = opened + 1
    else
      missing = missing + 1
    end
  end

  return opened, missing
end

-- voted away by everyone, or by you as long as nobody opened it
function FF.Rejected(spot)
  local opened, missing = FF.Votes(spot.key)
  local score = opened * OPENED + missing * MISSING

  return score <= REJECTED or score < 0 and db.voted[spot.key] ~= nil
end

-- still something to do here for this account
function FF.Left(spot)
  if spot.covered or db.done[spot.key] or FF.Rejected(spot) then
    return false
  end

  return (db.aside[spot.key] or 0) <= time()
end

-- once one is opened, what was only seen from around there is answered
local function Cover(find)
  for _, spot in ipairs(spots[find.m]) do
    if spot.radius and spot.kind == find.kind and FF.Yards(spot, find.x, find.y) <= spot.radius then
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

-- exact finds are saved per zone under their share code: db.spots[zone][code] = { height, source, finder, time }
-- source: "mine", "shared" (somebody else's) or "noted" (mine, but not sure enough to tell others)

local function Save(spot)
  local list = db.spots[spot.zone[1]] or {}

  db.spots[spot.zone[1]] = list
  list[spot.code] = { spot.z or false, spot.source, spot.finder or false, spot.at or 0 }
  FF.dirty[spot.zone[1]] = true
end

local function Unsave(spot)
  db.spots[spot.zone[1]][spot.code] = nil
  FF.dirty[spot.zone[1]] = true
end

local function Exact(zone, code, z, source, finder, at)
  local kind, px, py = FF.Unfields(code)
  local x, y = FF.World(zone, px, py)

  return { key = zone[1] .. ";" .. code, code = code, zone = zone, m = zone[3], x = x, y = y, z = z, kind = kind,
    source = source, finder = finder, at = at }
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
  db.aside[new.key], db.aside[old.key] = db.aside[old.key] or db.aside[new.key], nil
  db.voted[new.key], db.voted[old.key] = db.voted[old.key] or db.voted[new.key], nil

  for name, vote in pairs(db.votes[old.key] or {}) do
    FF.Vote(new, name, vote == OPENED)
  end

  db.votes[old.key] = nil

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
function FF.Put(zone, kind, px, py, z, source, finder, at)
  local spot = Exact(zone, FF.Fields(kind, px, py), z, source, finder, at)
  local same, news = Same(spot), true

  for _, known in ipairs(same) do
    if not known.code or source == "noted" then
      return known, false
    elseif known.source ~= "noted" then
      if known.zone[2] .. known.code <= zone[2] .. spot.code then
        if known.key == spot.key and z and not known.z then
          known.z = z
          Save(known)
        end

        return known, false
      end

      news = false
    end
  end

  for _, known in ipairs(same) do
    if known.source ~= "noted" then
      spot.source, spot.finder, spot.at = known.source, known.finder, known.at
    end

    spot.given = spot.given or known.given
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

-- "I opened that one before I had this addon". A pile under a tree goes as a whole.
function FF.Mark(spot)
  marked = {}

  for _, other in ipairs(spots[spot.m]) do
    local included = other == spot
      or (spot.source == "tree" and other.source == "tree" and FF.Yards(other, spot.x, spot.y) < TREE)

    if included and not db.done[other.key] then
      db.done[other.key] = time()
      marked[#marked + 1] = other.key
    end
  end

  FF.changed = FF.changed + 1
  FF.Say("marked as opened: %s. /fv undo takes that back.", FF.Where(spot))
  FF.Tick()
end

function FF.Unmark()
  if not marked then
    FF.Say("nothing to undo.")
    return
  end

  for _, key in ipairs(marked) do
    db.done[key] = nil
  end

  marked = nil
  FF.changed = FF.changed + 1
  FF.Say("back on the list.")
  FF.Tick()
end

-- a live find, yours or somebody else's: into the window's list and on screen
function FF.Announce(spot, finder, mine)
  table.insert(db.feed, 1, { spot.zone[1], spot.code, finder, time() })
  db.feed[FEED + 1] = nil
  FF.ShowFind(spot, finder, mine)
end

-- kind is nil when only the buff says so. That is enough to tick off a known spot, or to note one for yourself,
-- but not to tell others about it.
local function Opened(kind)
  local x, y, z, m = FF.Here()

  if not x then
    return
  end

  lastOpened = GetTime()

  local function Fits(spot)
    return not spot.radius and (not kind or spot.kind == kind) and (not z or not spot.z or abs(spot.z - z) < LEVEL)
  end

  local reach = SAME[kind or "p"]
  local spot = FF.Nearest(m, x, y, reach, function(s) return Fits(s) and not db.done[s.key] end)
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
  end

  if kind and spot.code and spot.source ~= "noted" then
    Cast(spot, true)
  end

  db.done[spot.key] = time()
  db.aside[spot.key] = nil
  FF.changed = FF.changed + 1
  FF.Tick()
end

-- "I'm standing right at it and there is nothing"
function FF.NotThere()
  local x, y, z, m = FF.Here()
  local spot = x and FF.Nearest(m, x, y, THERE, function(s)
    return s.code and s.source ~= "noted" and (not z or not s.z or abs(s.z - z) < LEVEL)
  end)

  if not spot then
    FF.Say("stand right at the spot first. This works for spots that players reported, not for those under the trees.")
  elseif (db.done[spot.key] or 0) > 0 then
    FF.Say("you already opened that one, so it was there.")
  elseif db.voted[spot.key] then
    FF.Say("you already reported that one.")
  else
    Cast(spot, false)
    FF.Say("reported as not there: %s. You won't see it again unless somebody opens it.", FF.Where(spot))
    FF.Tick()
  end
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

local function Signal(kind)
  if not buffWorks and GetTime() - lastSignal > 1 then
    lastSignal = GetTime()
    Opened(kind)
  end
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
      Opened(kind)
    end
  end

  buffCount, buffEnds = count, ends
end

-- the arrow's target

function FF.SetAside(spot)
  db.aside[spot.key] = time() + ASIDE
  FF.changed = FF.changed + 1
end

-- final: a spot where nothing opened twice in a row is either opened already or not there
local function LeavePile(m, x, y, final)
  local count = 0

  for _, spot in ipairs(spots[m] or {}) do
    if not spot.radius and FF.Left(spot) and FF.Yards(spot, x, y) <= PILE then
      if final and db.aside[spot.key] then
        db.done[spot.key] = 0
        FF.changed = FF.changed + 1
      else
        FF.SetAside(spot)
      end

      count = count + 1
    end
  end

  return count
end

function FF.Skip()
  if not target then
    FF.Say("there's nothing to skip.")
    return
  end

  local skipped = target

  if skipped.radius then
    FF.SetAside(skipped)
  else
    LeavePile(skipped.m, skipped.x, skipped.y)
  end

  FF.Say("skipped %s.", FF.Where(skipped))
  FF.Tick()
end

-- true once you have been at the target and there is nothing more to wait for
local function DoneHere(m, x, y)
  local yards, now = FF.Yards(target, x, y), GetTime()

  if target.radius then
    if yards <= PLACE then
      target.visited = true
    elseif target.visited and yards > target.radius + 40 then
      target.visited = nil
      FF.SetAside(target)
      return true
    end

    return false
  end

  if yards > THERE or IsFlying() then
    thereSince = nil
    return false
  end

  thereSince = thereSince or now

  if now - max(thereSince, lastOpened) < WAIT or InCombatLockdown() then
    return false
  end

  thereSince = nil

  if LeavePile(m, x, y, true) > 0 then
    FF.Say("nothing left to open here, moving on. /fv reset brings skipped spots back.")
  end

  return true
end

function FF.SetTarget(spot)
  if spot ~= target then
    target, thereSince = spot, nil
    FF.target = spot
  end
end

-- picked in the window, on the map or in chat: stays the target until it is done or skipped
function FF.Choose(spot)
  local _, _, _, m = FF.Here()

  if db.done[spot.key] then
    FF.Say("you already opened that one: %s.", FF.Where(spot))
    return
  end

  db.aside[spot.key] = nil
  chosen = spot
  FF.ShowArrow(true)
  FF.Say(m and m ~= spot.m and "%s is on another continent. The arrow points there once you arrive."
    or "arrow set to %s.", FF.Where(spot))
end

function FF.Tick()
  if not db.arrow then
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

  local best, yards = FF.Nearest(m, x, y, huge, FF.Left)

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
  local opened, known = { p = 0, g = 0 }, 0

  for _, list in pairs(spots) do
    for _, spot in ipairs(list) do
      if not spot.radius then
        known = known + 1

        if (db.done[spot.key] or 0) > 0 then
          opened[spot.kind] = opened[spot.kind] + 1
        end
      end
    end
  end

  return opened, known
end

function FF.Reset()
  db.aside = {}
  FF.changed = FF.changed + 1
end

function FF.Find(zone, code)
  return byKey[zone .. ";" .. code]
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
  for _, list in ipairs({ db.done, db.aside }) do
    for key in pairs(list) do
      if match(key, "^told:") or match(key, "^town:") or match(key, "^hunch:") then
        list[key] = nil
      end
    end
  end

  db.hunches = nil

  -- up to 1.2 the channel showed in chat unless you turned that off
  db.chat = nil
end

local function Load()
  local defaults = { done = {}, aside = {}, spots = {}, seen = {}, feed = {}, copied = {}, member = {}, votes = {},
    voted = {}, share = true,
    visible = false, popup = true, sound = true, map = true, minimap = true,
    button = true }

  FrostveilFinderDB = FrostveilFinderDB or {}
  db = FrostveilFinderDB
  FF.db = db

  for key, value in pairs(defaults) do
    if db[key] == nil then
      db[key] = value
    end
  end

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

  for _, spot in pairs(db.seen) do
    Add(FF.zones[spot[1]], spot[2], spot[3], spot[4] or nil, spot[5], "seen", SIGHT)
  end

  for id, list in pairs(db.spots) do
    for code, saved in pairs(list) do
      Cover(Insert(Exact(FF.zones[id], code, saved[1] or nil, saved[2], saved[3] or nil, saved[4])))
    end
  end

  Upgrade()

  for _, line in ipairs(FF.CONFIRMED) do
    local zone, kind, px, py, z = FF.Decode(line)

    -- came with the addon, so an export code can leave it out
    FF.Put(zone, kind, px, py, z, "shared").given = true
  end

  FF.PRESENTS, FF.CONFIRMED = nil, nil
end

-- the first version of this lived inside EbonAPI and saved its finds there. Copy them over, whatever version of
-- EbonAPI is installed now, and take over its commands if it is still the old one.
local function CopyFromEbonAPI()
  local old = AutoCallboardRuntime

  if old and old.InitFrostveil then
    if old.state and old.state.frostveilFollow and old.SetField then
      old.SetField("frostveilFollow", false)
    end

    SLASH_ACBFROSTVEIL1, SLASH_ACBFROSTVEIL2, SlashCmdList.ACBFROSTVEIL = nil, nil, nil

    if type(hash_SlashCmdList) == "table" then
      hash_SlashCmdList["/FROSTVEIL"], hash_SlashCmdList["/FV"] = FF.ArrowCommand, FF.WindowCommand
    end
  end

  local book = EbonAPIDB and EbonAPIDB.addons and EbonAPIDB.addons.AutoCallboard
  local copied = 0

  book = book and book.account and book.account.frostveil

  for _, spot in ipairs(book and book.spots or {}) do
    local key = format("%s%d:%.1f:%.1f", spot.rough and "seen" or "", spot.map, spot.x, spot.y)
    local kind = spot.kind == "gift" and "g" or "p"
    local zone = FF.ZoneNamed(spot.zone or "")

    zone = zone and FF.Inside(zone, spot.map, spot.x, spot.y) and zone or FF.ZoneOf(spot.map, spot.x, spot.y)

    if zone and not db.copied[key] then
      db.copied[key] = true

      if not spot.rough then
        -- it saved a spot when you opened something there
        local px, py = FF.Percent(zone, spot.x, spot.y)

        db.done[FF.Put(zone, kind, px, py, nil, "mine", UnitName("player"), time()).key] = time()
        copied = copied + 1
      elseif not FF.Nearest(zone[3], spot.x, spot.y, SIGHT, function(s) return not s.radius or s.source == "seen" end) then
        Seen(zone, spot.x, spot.y, nil, kind)
      end
    end
  end

  if copied > 0 then
    FF.changed = FF.changed + 1
    FF.Say("copied %d opened spots from EbonAPI. Everyone in the channel gets them too.", copied)
    FF.Tell()
  end
end

local frame = CreateFrame("Frame")
local sinceLook, sinceTick, wait = 0, 0, nil

function events.PLAYER_LOGIN()
  Load()
  FF.StartArrow()
  FF.StartMap()
  FF.StartMinimap()
  FF.StartPanel()
  FF.StartButton()
  FF.StartChannel()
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

  sinceLook, sinceTick = sinceLook + elapsed, sinceTick + elapsed

  if sinceLook >= 0.2 then
    sinceLook = 0
    LookForNew()
  end

  if sinceTick >= 0.5 then
    sinceTick = 0
    FF.Tick()
  end

  if wait then
    wait = wait - elapsed

    if wait <= 0 then
      wait, settled = nil, true
      FF.UpdateZone()
      buffCount, buffEnds = ReadBuff()
      buffCount, buffEnds = buffCount or 0, buffEnds or 0
      CopyFromEbonAPI()

      if db.hello ~= 3 then
        if db.hello ~= 2 then
          FF.Say("ready. |cffffd200/fv|r opens this window, |cffffd200/frostveil|r turns the arrow on or off.")
          FrostveilFinderPanel:Show()
        end

        db.hello = 3
        FF.Say("finds are shared in the channel Frostveil, which is hidden from your chat. |cffffd200/fv chat|r shows it, "
          .. "|cffffd200/fv share|r turns sharing off.")
      end
    end
  end
end)

WorldMapFrame:HookScript("OnHide", FF.UpdateZone)
