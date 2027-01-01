-- Herbs, ore, chests and fishing pools (Moophisto's order, December 30, 2026): where they can come up, which ones somebody has just gathered, and when the next one is due.
--
-- The places come from the server's data, see Data/Nodes.lua, and whatever turns up somewhere else is added. The game doesn't tell any addon what the dots on the minimap are. So one counts as there when
-- somebody points at it with the mouse, and as gone when somebody gathers it. All of that goes to the others through the hidden channel, and they tell what they see.
--
-- When the next one is due: the server's own time for that kind to begin with, and what everybody sees makes it better. Many places belong together, and only some of them have something at a time: after one
-- is gone, the next one comes up at any of them.

local _, BN = ...

local concat, cos, floor, max, min, sin, sqrt = table.concat, math.cos, math.floor, math.max, math.min, math.sin, math.sqrt
local byte, find, format, gmatch, match, sub = string.byte, string.find, string.format, string.gmatch, string.match, string.sub

local Nodes = {}

BN.Nodes = Nodes

local DATA = BN.NODES
local CELL = DATA.cell
local LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-"

Nodes.LONG = 9000                       -- what takes longer than so many seconds isn't worth a clock
-- the same for the channel, without an s: a drunken character makes sh out of it
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"

local SAME = 14                         -- yards: one that comes up so close to a known place is meant to be there
local LOOK = 60                         -- so far away one can point at one in the world
local TWICE = 60                        -- seconds: some give more than once, and that's still the same one
local SURE = 1800                       -- one that somebody has seen counts as there for so long
local DAY = 86400
local MOST, NEW = 3000, 1500            -- so many that are gone are remembered, and so many places that weren't known
local FEW, MANY = 3, 25                 -- after so many times it's believed that it goes faster than the server's data says, or slower
local EACH, FITS = 15, 17               -- seconds between two lines of yours, and nodes in one line
local ANSWER, AROUND = 6, 1200          -- somebody new gets an answer within so many seconds, about what's so many yards around
local STEP = 5                          -- seconds: that's how exact the age is that others hear
local OFF = 20000                       -- so that no place has a negative number
local SQUARES = 64                      -- so many squares are kept ready
local PER = 90                          -- so many nodes a minute are believed from one player

-- the skills that open them: the spell -> the kind. Only their names in this language come with the event.
local HANDS = { [2366] = "h", [2575] = "o", [3365] = "c", [6247] = "c", [6477] = "c", [6478] = "c", [21651] = "c" }
-- the one skill whose name isn't the name of a spell
local HERBALISM = { deDE = "Kr\195\164uterkunde", frFR = "Herboristerie", esES = "Herborister\195\173a", esMX = "Herborister\195\173a" }

local VALUE, HEARD = {}, {}

for index = 1, 64 do
  VALUE[byte(LETTERS, index)] = index - 1
  HEARD[byte(ABC, index)] = index - 1
end

local function Number(values, text, from, to)
  local number = 0

  for index = from, to do
    number = number * 64 + (values[byte(text, index)] or 0)
  end

  return number
end

local function Letters(number, wide)
  local text = ""

  for _ = 1, wide do
    local rest = number % 64

    text = sub(ABC, rest + 1, rest + 1) .. text
    number = (number - rest) / 64
  end

  return text
end

-- What's remembered, for each realm on its own: gone = id -> { when, kind }, seen = the same, new = map -> { { north, west, kind, when }, ... }, gaps = kind and seconds -> { n, the shortest ones }, names =
-- what this language calls them -> kind
local saved
local den = {}                          -- the same for the dungeon that you're in. What somebody has gathered in there only counts for this visit.
local WORLD = { [0] = true, [1] = true, [530] = true, [571] = true }

local function Load()
  saved = BN.Under(BN.Under(BN.db, "nodes"), GetRealmName() or "?")

  for _, name in ipairs({ "gone", "seen", "new", "gaps", "names" }) do
    BN.Under(saved, name)
  end

  den.new, den.gaps, den.names = saved.new, saved.gaps, saved.names
end

local function Store(map)
  return WORLD[map] and saved or den
end

-- The places

-- { map, north, west, class = { seconds, percent, kinds ... }, id }
local squares, ready = {}, {}
local lone = {}                         -- kind -> the class for places that nobody knew

local function Lone(kind)
  if not lone[kind] then
    local secs, count = 300, 0

    -- like the others of its kind
    for _, class in ipairs(DATA.classes) do
      if class[3] == kind and count == 0 then
        secs, count = class[1], 1
      end
    end

    lone[kind] = { secs, 50, kind }
  end

  return lone[kind]
end

local function Square(map, column, row)
  local key = map .. ":" .. column .. ":" .. row
  local list = squares[key]

  if list then
    return list
  end

  local text = DATA.places[map] and DATA.places[map][(column + 100) * 1000 + row + 100] or ""

  list = {}

  for at = 1, #text, 5 do
    local spot = Number(VALUE, text, at + 2, at + 4)

    list[#list + 1] = { map = map, north = column * CELL + floor(spot / CELL), west = row * CELL + spot % CELL, class = DATA.classes[Number(VALUE, text, at, at + 1) + 1] }
  end

  for _, one in ipairs(saved.new[map] or {}) do
    if floor(one[1] / CELL) == column and floor(one[2] / CELL) == row then
      list[#list + 1] = { map = map, north = one[1], west = one[2], class = Lone(one[3]), new = true }
    end
  end

  squares[key] = list
  ready[#ready + 1] = key

  if #ready > SQUARES then
    squares[table.remove(ready, 1)] = nil
  end

  return list
end

local function Id(place)
  place.id = place.id or format("%d:%d:%d", place.map, place.north, place.west)

  return place.id
end

-- everything within so many yards: run(place, how many yards)
local function Each(map, north, west, far, run)
  for column = floor((north - far) / CELL), floor((north + far) / CELL) do
    for row = floor((west - far) / CELL), floor((west + far) / CELL) do
      for _, place in ipairs(Square(map, column, row)) do
        local yards = sqrt((place.north - north) ^ 2 + (place.west - west) ^ 2)

        if yards <= far then
          run(place, yards)
        end
      end
    end
  end
end

function Nodes.Kind(index)
  return DATA.kinds[index]
end

local function Has(place, kind)
  for index = 3, #place.class do
    if place.class[index] == kind then
      return true
    end
  end

  return false
end

-- the known place that somebody means. One where that kind can come up counts first, then one of the same sort: Ebonhold may have mixed them up.
local function At(map, north, west, kind, far)
  local best, yards, other, further

  Each(map, north, west, far or SAME, function(place, away)
    if Has(place, kind) then
      if not best or away < yards then
        best, yards = place, away
      end
    elseif DATA.kinds[place.class[3]][1] == DATA.kinds[kind][1] and (not other or away < further) then
      other, further = place, away
    end
  end)

  return best or other, best and yards or further
end

-- Where you are: the number of the map, north and west in yards, or nil
function Nodes.Here()
  if IsInInstance() then
    local map = DATA.maps[select(3, BN.Over.Goal()) or ""]

    if map and type(_G.EbonholdGetPlayerPosition) == "function" then
      local north, west = _G.EbonholdGetPlayerPosition()

      if type(north) == "number" and type(west) == "number" and (north ~= 0 or west ~= 0) then
        return map, north, west
      end
    end

    return nil
  end

  local north, west, _, map = BN.Here()

  return north and map or nil, north, west
end

-- What's known about one

local function Sort(place)
  return DATA.kinds[place.class[3]][1] .. place.class[1]
end

-- how long it takes until the next one is there, in seconds, and whether players have found that out
function Nodes.Takes(place)
  local gaps, secs = saved.gaps[Sort(place)], place.class[1]

  if type(gaps) == "table" then
    if (gaps.n or 0) >= FEW and gaps[2] and gaps[2] < secs then
      return max(TWICE, gaps[2]), true
    elseif (gaps.n or 0) >= MANY and gaps[1] > secs then
      return gaps[1], true
    end
  end

  return secs, false
end

-- "gone" and in how many seconds the next one is due, "there" and how many seconds ago somebody has seen it, or "maybe" and how likely one is there, in percent
function Nodes.Status(place)
  local id, now, all = Id(place), time(), Store(place.map)
  local gone, seen = all.gone[id], all.seen[id]

  if gone and (not seen or seen[1] <= gone[1]) then
    local left = gone[1] + Nodes.Takes(place) - now

    if left > 0 then
      return "gone", left
    end
  elseif seen and now - seen[1] < SURE then
    return "there", max(0, now - seen[1])
  end

  return "maybe", place.class[2]
end

-- which kind it is: the one that was seen there last, or the most likely one
function Nodes.What(place)
  local all, id = Store(place.map), Id(place)
  local gone, seen = all.gone[id], all.seen[id]

  return seen and (not gone or seen[1] >= gone[1]) and seen[2] or gone and gone[2] or place.class[3]
end

local function Learn(place, gap)
  if gap <= TWICE or gap > DAY then
    return
  end

  local gaps = BN.Under(saved.gaps, Sort(place))

  gaps.n = (gaps.n or 0) + 1
  gaps[#gaps + 1] = gap
  table.sort(gaps)
  gaps[7] = nil
end

-- Something new

local heard = {}                        -- places that nobody knew, and only one player has told about: { map, north, west, kind, from }
local news = {}                         -- what the others don't know yet: { map, north, west, kind, "g" or "t", when }
local changed = 0                       -- goes up whenever something is different

function Nodes.Turn()
  return changed
end

local function Turn()
  changed = changed + 1
end

-- a place that isn't in the server's data. What only one of the others says has to come from a second one, too.
local function Add(map, north, west, kind, from)
  if from then
    local sure = false

    for _, one in ipairs(heard) do
      sure = sure or one[1] == map and one[4] == kind and one[5] ~= from and (one[2] - north) ^ 2 + (one[3] - west) ^ 2 <= SAME ^ 2
    end

    if not sure then
      heard[#heard + 1] = { map, north, west, kind, from }

      if #heard > 200 then
        table.remove(heard, 1)
      end

      return nil
    end
  end

  local list = BN.Under(saved.new, map)

  north, west = floor(north + 0.5), floor(west + 0.5)
  list[#list + 1] = { north, west, kind, time() }

  if #list > NEW then
    table.remove(list, 1)
  end

  squares[map .. ":" .. floor(north / CELL) .. ":" .. floor(west / CELL)] = nil

  for index = #ready, 1, -1 do
    if not squares[ready[index]] then
      table.remove(ready, index)
    end
  end

  return (At(map, north, west, kind))
end

-- One has been gathered ("g") or seen ("t"). at: when. from: who has told it, nil for yourself. Returns its place.
local function Take(map, north, west, kind, what, at, from)
  local place = At(map, north, west, kind) or Add(map, north, west, kind, from)

  if not place then
    return nil
  end

  local all, id = Store(map), Id(place)
  local gone, seen = all.gone[id], all.seen[id]

  -- it's there again, so somebody has just found out how long that has taken at most
  if gone and at > gone[1] and (not seen or seen[1] <= gone[1]) then
    Learn(place, at - gone[1])
  end

  if what == "g" then
    if not gone or at > gone[1] then
      all.gone[id] = { at, kind }
    end
  elseif not seen or at > seen[1] then
    all.seen[id] = { at, kind }
  end

  Turn()

  return place
end

-- Yourself

-- the kind that this name stands for, in the language of the game. sort: "h", "o", "c" or "f" when that's known.
local names

local function Named(text, sort)
  if not names then
    names = {}

    for index, kind in ipairs(DATA.kinds) do
      names[kind[2]] = index
    end
  end

  local index = names[text] or names[match(text, "^Ooze Covered (.+)$") or ""] or saved.names[text]

  if not index then
    -- a herb is called like what it gives, in every language
    for number, kind in ipairs(DATA.kinds) do
      if kind[1] == "h" and kind[3] and GetItemInfo(kind[3]) == text then
        index = number
        names[text] = number
      end
    end
  end

  return index and DATA.kinds[index] and (not sort or DATA.kinds[index][1] == sort) and index or nil
end

local hand                              -- { name, sort, map, north, west, at, done }: what you're opening right now

local function Mine(map, north, west, kind, what)
  if not kind or not map then
    return
  end

  Take(map, north, west, kind, what, time())

  -- what's in a dungeon only concerns whoever is in there with you, and new places all
  for index = #news, 1, -1 do
    local one = news[index]

    if one[4] == kind and one[5] == what and one[1] == map and (one[2] - north) ^ 2 + (one[3] - west) ^ 2 < SAME ^ 2 then
      table.remove(news, index)
    end
  end

  news[#news + 1] = { map, north, west, kind, what, time() }

  if #news > 60 then
    table.remove(news, 1)
  end

  if what == "g" then
    Nodes.Trip.Got()
  end
end

-- One that has a name which nobody knows in this language: what comes out of it says what it was
local function ByLoot()
  for slot = 1, GetNumLootItems() or 0 do
    local item = tonumber(match(GetLootSlotLink(slot) or "", "item:(%d+)"))

    for index, kind in ipairs(DATA.kinds) do
      if item and kind[3] == item and kind[1] == hand.sort then
        return index
      end
    end
  end
end

local function Opened()
  if not hand or not hand.done then
    return
  end

  local kind = Named(hand.name, hand.sort)

  if not kind and (hand.sort == "h" or hand.sort == "o") then
    kind = ByLoot()

    if kind and hand.name ~= "" then
      saved.names[hand.name] = kind
    end
  end

  if kind then
    Mine(hand.map, hand.north, hand.west, kind, "g")
    hand = nil
  end
end

local sorts                             -- the names of those skills in this language -> "h", "o" or "c"

BN.On("UNIT_SPELLCAST_SENT", function(unit, spell, _, target)
  if unit ~= "player" or not BN.ready then
    return
  end

  if not sorts then
    sorts = {}

    for id, sort in pairs(HANDS) do
      local name = GetSpellInfo(id)

      if name then
        sorts[name] = sort
      end
    end
  end

  hand = nil

  if sorts[spell or ""] then
    local map, north, west = Nodes.Here()

    if map then
      hand = { name = target or "", spell = spell, sort = sorts[spell], map = map, north = north, west = west, at = GetTime() }
    end
  end
end)

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
  if unit == "player" and hand and hand.spell == spell and GetTime() - hand.at < 12 then
    hand.done = true
    BN.Safe(Opened)
  end
end)

for _, event in ipairs({ "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED" }) do
  BN.On(event, function(unit)
    if unit == "player" and hand and not hand.done then
      hand = nil
    end
  end)
end

-- A pool: it's gone after a few catches, and nobody says which one was the last. So it counts as fished out when no more has come for a while, or when you've left.
local LINE, PAUSE, LEFT = 30, 35, 45    -- yards that a line reaches, seconds without a catch, and yards away from it
local pool                              -- { place, at = the last catch }

local function Caught()
  local map, north, west = Nodes.Here()
  local best, yards

  Each(map or -1, north or 0, west or 0, map and LINE or 0, function(place, away)
    if DATA.kinds[place.class[3]][1] == "f" and Nodes.Status(place) == "there" and (not best or away < yards) then
      best, yards = place, away
    end
  end)

  if best then
    pool = { place = best, at = GetTime() }
  end
end

local function Fished()
  if not pool then
    return
  end

  local place = pool.place
  local map, north, west = Nodes.Here()

  if GetTime() - pool.at > PAUSE or map ~= place.map or (place.north - north) ^ 2 + (place.west - west) ^ 2 > LEFT ^ 2 then
    pool = nil
    Mine(place.map, place.north, place.west, Nodes.What(place), "g")
  end
end

BN.On("LOOT_OPENED", function()
  BN.Safe(Opened)

  if IsFishingLoot and IsFishingLoot() then
    BN.Safe(Caught)
  end
end)

-- Pointing at one: with the mouse in the world, or at its dot on the minimap

local OPEN = { [0] = 466.67, 400, 333.33, 266.67, 200, 133.33 }     -- yards from one side of the minimap to the other, by how close it is, in the open and inside of buildings
local ROOF = { [0] = 300, 240, 180, 120, 80, 50 }
local roof = false

BN.On("MINIMAP_UPDATE_ZOOM", function()
  -- the game keeps one number for the open and one for buildings. When both are the same only changing it tells which of the two counts right now.
  local zoom = Minimap:GetZoom()

  if GetCVar("minimapZoom") == GetCVar("minimapInsideZoom") then
    Minimap:SetZoom(zoom < 2 and zoom + 1 or zoom - 1)
  end

  roof = tonumber(GetCVar("minimapZoom")) ~= Minimap:GetZoom()
  Minimap:SetZoom(zoom)
end)

function Nodes.Roof()
  return roof
end

function Nodes.Yards(zoom, under)
  return (under and ROOF or OPEN)[zoom] or OPEN[0]
end

local pointed = {}                      -- what you've pointed at just now, so that it isn't said again and again: id -> when

local function Seen(map, north, west, kind, far)
  local place, best = nil, nil
  local facing = GetPlayerFacing() or 0

  if far then
    -- in the world: the nearest place in front of you where one of these can be
    local ahead, side = cos(facing), sin(facing)

    Each(map, north, west, far, function(one, yards)
      local front = ((one.north - north) * ahead + (one.west - west) * side) / max(1, yards)

      if Has(one, kind) and (yards < 6 or front > 0.3) and (not best or yards < best) then
        place, best = one, yards
      end
    end)
  else
    place = At(map, north, west, kind, SAME + 8)
  end

  if place and GetTime() - (pointed[Id(place)] or -999) > 20 then
    pointed[Id(place)] = GetTime()
    Mine(map, place.north, place.west, kind, "t")
  end
end

local function Point()
  if not GameTooltip:IsShown() then
    return
  end

  local focus, text = GetMouseFocus(), _G.GameTooltipTextLeft1 and _G.GameTooltipTextLeft1:GetText()

  if type(text) ~= "string" or text == "" then
    return
  elseif focus == Minimap then
    local map, north, west = Nodes.Here()
    local x, y = GetCursorPosition()
    local mx, my = Minimap:GetCenter()

    if map and mx then
      local scale = Minimap:GetEffectiveScale()
      local yard = Nodes.Yards(Minimap:GetZoom(), roof) / Minimap:GetWidth()
      local right, up = (x / scale - mx) * yard, (y / scale - my) * yard

      if GetCVar("rotateMinimap") == "1" then
        local facing = GetPlayerFacing() or 0
        local c, s = cos(facing), sin(facing)

        right, up = right * c - up * s, right * s + up * c
      end

      for line in gmatch(text, "[^\n]+") do
        local kind = Named(strtrim((string.gsub(string.gsub(line, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))))

        if kind then
          Seen(map, north + up, west - right, kind)
        end
      end
    end
  elseif (focus == WorldFrame or focus == nil) and not GameTooltip:GetUnit() and not GameTooltip:GetItem() then
    local kind = Named(text)
    local map, north, west = Nodes.Here()

    if kind and map then
      Seen(map, north, west, kind, LOOK)
    end
  end
end

-- What you can gather

local ranks, ranksAt = {}, -99

-- your skill in it: "h", "o" or "f", 0 without it
function Nodes.Skill(sort)
  if GetTime() - ranksAt > 20 then
    local herbs, ore, fish = HERBALISM[GetLocale()] or "Herbalism", GetSpellInfo(2575), GetSpellInfo(7620)

    local folded = false

    ranks, ranksAt = {}, GetTime()

    for index = 1, GetNumSkillLines() or 0 do
      local name, header, open, rank = GetSkillLineInfo(index)
      local one = not header and (name == herbs and "h" or name == ore and "o" or name == fish and "f") or nil

      folded = folded or header and not open

      if one then
        ranks[one] = rank or 1
      end
    end

    -- somebody has folded up the list in the game's window: then only the spells say that he can do it
    for one, spell in pairs(folded and { h = 2383, o = 2580, f = 7620 } or {}) do
      ranks[one] = ranks[one] or GetSpellInfo(GetSpellInfo(spell) or "") and 450 or nil
    end
  end

  return ranks[sort] or 0
end

BN.On("SKILL_LINES_CHANGED", function() ranksAt = -99 end)

local SHOWN = { h = "nodeherb", o = "nodeore", c = "nodechest", f = "nodepool" }

-- should this place be shown? It counts what you want to see and what you're able to gather.
function Nodes.Wants(place)
  local first = DATA.kinds[place.class[3]]

  if not BN.opt[SHOWN[first[1]]] then
    return false
  elseif first[1] == "c" or not BN.opt.nodemine then
    return true
  end

  local skill = Nodes.Skill(first[1])

  for index = 3, #place.class do
    if skill > 0 and skill >= (DATA.kinds[place.class[index]][4] or 1) then
      return true
    end
  end

  return false
end

-- what it's called, in the language of the game as far as that's known
function Nodes.Name(kind)
  local one = DATA.kinds[kind]

  if GetLocale() == "enUS" or GetLocale() == "enGB" then
    return one[2]
  end

  return one[3] and GetItemInfo(one[3]) or one[1] == "f" and BN.Tongue("Fishing pool") or one[1] == "c" and BN.Tongue("Chest") or one[2]
end

local LOOKS = { c = "Interface\\Icons\\INV_Box_01", f = "Interface\\Icons\\INV_Misc_Fish_02", h = "Interface\\Icons\\INV_Misc_Flower_02", o = "Interface\\Icons\\INV_Ore_Copper_01" }

function Nodes.Icon(kind)
  local one = DATA.kinds[kind]

  return one[3] and GetItemIcon and GetItemIcon(one[3]) or LOOKS[one[1]]
end

-- Everything around a point that you want to see, the nearest first: { place, yards, status, number }. most: at most so many.
function Nodes.Around(map, north, west, far, most)
  local list = {}

  Each(map, north, west, far, function(place, yards)
    if Nodes.Wants(place) then
      list[#list + 1] = { place = place, yards = yards }
    end
  end)

  table.sort(list, function(a, b) return a.yards < b.yards end)

  for index = #list, (most or #list) + 1, -1 do
    list[index] = nil
  end

  for _, one in ipairs(list) do
    -- its id is worked out with that
    one.status, one.number = Nodes.Status(one.place)
  end

  return list
end

-- all that can come up there: "Tin Vein, Silver Vein"
function Nodes.Names(place)
  local names, first = {}, Nodes.What(place)

  names[1] = Nodes.Name(first)

  for index = 3, #place.class do
    local kind = place.class[index]

    if kind ~= first and Nodes.Status(place) ~= "there" then
      names[#names + 1] = Nodes.Name(kind)
    end
  end

  return concat(names, ", ")
end

-- those of a zone that you want to see, at most so many: the places as they are
-- pause: is called with what each step costs, for whoever wants to do it a bit at a time
function Nodes.InZone(zone, most, pause)
  local list, step = {}, 0

  for column = floor(zone.bottom / CELL), floor(zone.top / CELL) do
    for row = floor(zone.right / CELL), floor(zone.left / CELL) do
      local fresh = not squares[zone.map .. ":" .. column .. ":" .. row]
      local here = Square(zone.map, column, row)

      if pause then
        pause(fresh and 5 + 3 * #here or 2)
      end

      for _, place in ipairs(here) do
        if pause then
          pause(2)
        end

        if place.north <= zone.top and place.north >= zone.bottom and place.west <= zone.left and place.west >= zone.right and Nodes.Wants(place) and BN.ZoneAt(zone.map, place.north, place.west) == zone then
          Id(place)
          list[#list + 1] = place
        end
      end
    end
  end

  -- too many of them: not only one corner is left out, but some everywhere
  if #list > most then
    local kept = {}

    for index, place in ipairs(list) do
      if pause then
        pause(1)
      end

      step = step + most

      if #kept < most and (step >= #list or Nodes.Status(place) ~= "maybe") then
        step = step >= #list and step - #list or step
        kept[#kept + 1] = place
      end
    end

    list = kept
  end

  return list
end

-- "4 min", for a clock next to it
function Nodes.Clock(seconds)
  return seconds >= 5400 and BN.Speak("%d h", floor(seconds / 3600 + 0.5)) or seconds >= 60 and BN.Speak("%d min", floor(seconds / 60 + 0.5)) or BN.Speak("%d s", floor(seconds))
end

-- what one can say about it, in a sentence
function Nodes.Says(place, status, number)
  if status == "there" then
    return number < 60 and "Somebody has just seen it there." or BN.Speak("Seen %s ago.", Nodes.Clock(number))
  elseif status == "gone" then
    local gone = Store(place.map).gone[Id(place)]
    local ago, how = Nodes.Clock(max(0, time() - gone[1])), place.class[2] >= 95 and "Gathered %s ago, back in about %s." or "Gathered %s ago. The next one is due in about %s, here or close by."

    if number > Nodes.LONG then
      return BN.Speak("Gathered %s ago. The next one takes a long time.", ago)
    end

    return BN.Speak(how, ago, Nodes.Clock(number))
  end

  return number >= 95 and "One should be there." or BN.Speak("One comes up here now and then, about %d%% of the time.", number)
end

-- how many places there are on all maps, how many of them players have added, and how many have been gathered in the last hour
function Nodes.Count()
  local all, added, hour = 0, 0, 0

  for _, map in pairs(DATA.places) do
    for _, text in pairs(map) do
      all = all + #text / 5
    end
  end

  for _, list in pairs(saved.new) do
    added = added + #list
  end

  for _, gone in pairs(saved.gone) do
    hour = hour + (time() - gone[1] < 3600 and 1 or 0)
  end

  return all + added, added, hour
end

-- With the others

local sentAt, answer = -99, nil         -- when your last line went out, and { map, north, west, at }: whom you're going to answer, and when
local many = {}                         -- name -> { how many he has told, since when }

local function Entry(map, north, west, kind, what, age)
  return Letters(floor(north + 0.5) + OFF, 3) .. Letters(floor(west + 0.5) + OFF, 3) .. Letters(kind, 2) .. Letters(min(4095, floor(max(0, age) / STEP + 0.5)), 2) .. what
end

local function Tell()
  if not news[1] or not MooHerd:Inside() or GetTime() - sentAt < EACH then
    return
  end

  sentAt = GetTime()

  local map, line, left = news[1][1], {}, {}

  for _, one in ipairs(news) do
    if one[1] == map and #line < FITS then
      line[#line + 1] = Entry(one[1], one[2], one[3], one[4], one[5], time() - one[6])
    else
      left[#left + 1] = one
    end
  end

  news = left
  MooHerd:Tell("node;" .. map .. ";" .. concat(line) .. ";?")
end

-- what's in such a line: run(north, west, kind, what, age)
local function Entries(text, run)
  for at = 1, #text - 10, 11 do
    local kind, what = Number(HEARD, text, at + 6, at + 7), sub(text, at + 10, at + 10)

    if DATA.kinds[kind] and (what == "g" or what == "t") then
      run(Number(HEARD, text, at, at + 2) - OFF, Number(HEARD, text, at + 3, at + 5) - OFF, kind, what, Number(HEARD, text, at + 8, at + 9) * STEP)
    end
  end
end

local function Heard(rest, sender)
  local map, text = match(rest or "", "^(%d+);([^;]+);%?$")

  map = tonumber(map)

  if not map or not DATA.places[map] or sender == BN.name or #text % 11 ~= 0 then
    return
  end

  local count = many[sender]

  if not count or GetTime() - count[2] > 60 then
    count = { 0, GetTime() }
    many[sender] = count
  end

  Entries(text, function(north, west, kind, what, age)
    count[1] = count[1] + 1

    if count[1] > PER then
      return
    elseif WORLD[map] then
      Take(map, north, west, kind, what, time() - age, sender)
    elseif not At(map, north, west, kind) then
      -- in a dungeon everybody has nodes of his own, so only places that nobody knew are worth something
      Add(map, north, west, kind, sender)
    end
  end)

  -- somebody has answered already
  if answer and answer[1] == map then
    answer = nil
  end
end

-- Somebody has come into another zone and wants to know what's gone there
local function Asked(rest, sender)
  local map, north, west = match(rest or "", "^(%d+);(%-?%d+);(%-?%d+);%?$")

  if map and sender ~= BN.name and not IsInInstance() then
    answer = { tonumber(map), tonumber(north), tonumber(west), GetTime() + 1 + math.random() * ANSWER }
  end
end

-- the line for somebody who has asked, or nil when somebody else was faster
local function Answered(one)
  if answer ~= one then
    return nil
  end

  local map, list, now = one[1], {}, time()

  answer = nil
  Each(map, one[2], one[3], AROUND, function(place)
    local status = Nodes.Status(place)
    local gone, seen = saved.gone[Id(place)], saved.seen[Id(place)]

    if status == "gone" then
      list[#list + 1] = { now - gone[1], place, gone[2], "g" }
    elseif status == "there" then
      list[#list + 1] = { now - seen[1], place, seen[2], "t" }
    end
  end)

  table.sort(list, function(a, b) return a[1] < b[1] end)

  local line = {}

  for index = 1, min(FITS, #list) do
    local other = list[index]

    line[index] = Entry(map, other[2].north, other[2].west, other[3], other[4], other[1])
  end

  return line[1] and "node;" .. map .. ";" .. concat(line) .. ";?" or nil
end

local function Reply()
  local one = answer

  if one and not one.sent and GetTime() >= one[4] then
    one.sent = true

    if DATA.places[one[1]] and not IsInInstance() then
      -- it's only made when it's its turn, and by then somebody else may have said it
      MooHerd:Tell(function() return Answered(one) end)
    end
  end
end

local askedFor, askedAt = nil, -999     -- the square of the world that you've asked about, and when

local function Ask()
  local map, north, west = Nodes.Here()

  if not map or IsInInstance() or not MooHerd:Inside() then
    return
  end

  local where = map .. ":" .. floor(north / AROUND) .. ":" .. floor(west / AROUND)

  if where ~= askedFor and GetTime() - askedAt > 30 then
    askedFor, askedAt = where, GetTime()
    MooHerd:Tell(format("nodewho;%d;%d;%d;?", map, north, west))
  end
end

-- what's too old goes
local function Tidy()
  local now, count = time(), 0

  for name, keeps in pairs({ gone = DAY, seen = SURE }) do
    for id, one in pairs(saved[name]) do
      local at = type(one) == "table" and one[1]

      if type(at) ~= "number" or not DATA.kinds[one[2] or 0] or now - at > keeps or at > now + 600 then
        saved[name][id] = nil
      elseif name == "gone" then
        count = count + 1
      end
    end
  end

  if count > MOST then
    for id, one in pairs(saved.gone) do
      if now - one[1] > DAY / 8 then
        saved.gone[id] = nil
      end
    end
  end
end

-- for tests
function Nodes.Inside()
  return { take = Take, at = At, news = function() return news end, saved = function() return saved end, named = Named, heard = Heard, entry = Entry }
end

BN.On("PLAYER_ENTERING_WORLD", function()
  den.gone, den.seen, hand = {}, {}, nil
end)

BN.Start(function()
  Load()
  den.gone, den.seen = den.gone or {}, den.seen or {}
  Tidy()
  MooHerd:Listen("node", Heard)
  MooHerd:Listen("nodewho", Asked)
  BN.Every(0.3, function()
    if BN.Does("nodes") then
      Point()
    end
  end)
  BN.Every(2, function()
    Fished()
    Tell()
    Reply()

    if BN.Does("nodes") then
      Ask()
    end
  end)
  BN.Every(900, Tidy)
end)
