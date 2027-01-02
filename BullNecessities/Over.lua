-- The map over the screen (beta): the game's own map, see-through and in the middle, with you in the middle of it and always the way around that you
-- know, like in Diablo 2. In dungeons and raids it shows where the bosses and your group are, and arrows run along the shortest way to the nearest
-- one that's still alive. The minimap is gone meanwhile.
--
-- Clicks go through it. Only while the mouse is at its edge there's a small bar at its top to drag it with, and a corner to pull at.
--
-- Where the bosses are comes from Ebonhold's own Adventure Journal, and where one can walk from Halls.lua. Only the rooms and corridors of a dungeon are shown, not the empty picture around them.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local abs, cos, floor, max, min, sin, sqrt = math.abs, math.cos, math.floor, math.max, math.min, math.sin, math.sqrt
local format = string.format

local WIDTH, HEIGHT = 560, 420          -- so much room is 100%
local LEAST, LOW = 180, 130             -- how big it is at least
local PART_WIDE, PART_HIGH = 0.85, 0.72 -- so much of the screen it takes at first, at most
local RIM = 80                          -- its bar, its corner and its outline show while the mouse is this close to its edge
local CLEAR = 0.5                       -- the way, the bosses and you stay at least so clear, however see-through the map is
local WIDE, HIGH = 1002, 668            -- the part of the game's map pictures that has something on it
local INSIDE, OUTSIDE = 1.5, 0.32       -- dots on the screen for a yard, in dungeons and out in the world. A city's map is at least as big as the game's own.
local BELOW = 563                       -- the Underbelly is smaller than the city above it
local UNKNOWN = 700                     -- yards from one side to the other for a map that nobody has measured
local GAP, SPEED = 34, 26               -- dots between two of the running arrows, and how fast they are
local THICK, THIN, ARROW = 5, 2.5, 11   -- how wide the way to the next boss is, the rest of it, and an arrow
local BEND, STRAIGHT = 3, 0.3           -- so many yards of a corner are cut off, so that the way has no edges, and so far off a point still lies on a straight line
local FADES = { { 0, 0.3 }, { 2.5, 0.65 }, { 5, 1 } }  -- the rooms fade out at their edge: so many yards further in they're that much of the picture
local MARGIN = 50                       -- so many yards more than one sees are cut out, so that it needn't be done with every step
local SOON = 0.5                        -- after such a part of those yards the next cut begins
local LEARNS = 6                        -- seconds until new ways of yours are cut out, too, when you stay in the same place
local SLICE, HURRY = 1.5, 6             -- so many milliseconds of a picture of the game cutting may take, and so many when there's nothing to be seen yet
local CELLS = { VioletHold = true }     -- where the bosses come out one by one, wherever you are: no way leads to them
-- In a town there's nothing to find on it, so only an arrow and a line would lie on top of you, and the minimap is worth more there (a picture of Moophisto's, December 31)
local TOWNS = { Ogrimmar = true, ThunderBluff = true, Undercity = true, SilvermoonCity = true, Stormwind = true, Ironforge = true, Darnassis = true, TheExodar = true, ShattrathCity = true, Dalaran = true }
local BESIDE = 0.6                      -- so far outside of its picture a place still belongs to a map, as a part of its size
-- Ways in that lie outside of their picture, out of data/doors.py: name of the map -> { floor, x, y }. Whoever has just come in is there, even when the game doesn't say it.
local DOORS = { VioletHold = { 1, 0.46, 1.03 }, BlackrockDepths = { 1, 0.31, 1.25 }, AzjolNerub = { 1, -0.1, 0.77 }, SunwellPlateau = { 1, -0.18, 0.32 }, TheArcatraz = { 2, 0.55, 1.12 },
  HallsofLightning = { 2, -0.13, 0.21 } }

local Over = {}

BN.Over = Over

local layers = {}                       -- run(board, at) with each picture: what other files put on the map
local at = {}                           -- for them: file, level, north and west = where you are in yards, scale = dots for a yard, x and y = that place on the board, wide and high, clear
local moved = false                     -- somebody has put it where he wants it since the login, so it stays there

function Over.Layer(run)
  layers[#layers + 1] = run
end

local frame, clip, child, board, me, words, note   -- the game's picture lies on one of the grounds, and everything else on the board above it
-- There are two grounds: one is shown, and on the other one the next picture is put together, a little with each picture of the game. Doing it at once made the game stutter while one walks (Moophisto, December 30, 2026).
local grounds, front = {}, 1            -- { frame, tiles, extras }
local job, slice, since, jobClear       -- the one that's being put together: a coroutine, how long it may take each time, since when it's at it, and how clear it's made
local lines, rests, arrows, pins, friends = {}, {}, {}, {}, {}
local file, level = "", 0               -- the map that is shown, and its floor
local yards = UNKNOWN                   -- how wide it is in yards
local zoom = 1                          -- dots on the screen for a dot of the game's picture
local route = {}                        -- points { x, y, guess } from you to where it goes
local trail, behind = {}, 0             -- the rest of the set way up to the last boss, piece by piece as far as it's on this floor, and a number that goes up when it's another one
local cutAt                             -- where you were when the rooms were cut out last: { north, west, with how many ways, when, how wide and how high the map was on the screen }
local goal                              -- { name, yards, floor }
local living                            -- a boss of this map that's alive, wherever he is
local dead = {}                         -- bosses that have died while you were there
local seen = {}                         -- where the game has said last that you are: { file, level, x, y }
local hidden = false                    -- have we hidden the minimap?
local shownAt = -99                     -- since when it's on the screen
local SAYS = 12                         -- so many seconds it says how to get rid of it
local FIGHT = 0.6                       -- how much of it is left during a fight
local FAINT = 0.55                      -- how clear the bar and the corner are until the mouse is on one of them
local bar, corner, rim                  -- to move it, to change its size, and its outline
local pulled = false                    -- is somebody doing that right now?
local turn = 0

-- The maps of the game

-- The floor that the game shows. Some dungeons begin with a map without a floor, then theirs count one too much.
local function Floor()
  local now = GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
  local terrain = DungeonUsesTerrainMap and DungeonUsesTerrainMap()

  if terrain and terrain ~= 0 then
    now = now - 1
  end

  return max(now, 0)
end

local function Inside()
  local inside, kind = IsInInstance()

  return inside and (kind == "party" or kind == "raid") and kind or nil
end

local function MapOpen()
  return WorldMapFrame:IsShown() and WorldMapFrame:GetAlpha() > 0.05
end

-- where you are in the world, in yards: north, west and how high, or nil
local function World()
  if type(_G.EbonholdGetPlayerPosition) == "function" then
    local north, west, high = _G.EbonholdGetPlayerPosition()

    if type(north) == "number" and type(west) == "number" and (north ~= 0 or west ~= 0) then
      return north, west, type(high) == "number" and high or nil
    end
  end
end

-- Where you are on the map that's shown, both from 0 to 1, or nil. Less than 0 or more than 1 is a place beside its picture, like the way in of the Violet Hold.
-- And how it knows that: "map" when the game's map says it, "place" when it's worked out, "about" when you must be somewhere around there.
local function Me()
  local x, y = GetPlayerMapPosition("player")
  local north, west = World()

  if x and (x > 0 or y > 0) then
    seen.file, seen.level, seen.x, seen.y = file, level, x, y

    if north and Inside() then
      BN.Halls.Measure(level, x, y, north, west)
    end

    return x, y, "map"
  elseif not Inside() then
    return nil
  end

  -- a place that the map doesn't have, on one that we've measured
  if north then
    x, y = BN.Halls.OnMap(north, west, level)

    if x and x > -BESIDE and x < 1 + BESIDE and y > -BESIDE and y < 1 + BESIDE then
      return x, y, "place"
    end
  end

  -- nobody says it: you've just left the picture, or you haven't been on it yet
  if seen.file == file and seen.level == level then
    return seen.x, seen.y, "about"
  end

  local door = DOORS[file]

  if door and door[1] == level then
    return door[2], door[3], "about"
  end
end

-- The bosses of this map: { name, floor, x, y, icon }, out of Ebonhold's journal
local bossesOf = {}

-- The pins in the journal are only set roughly, and some lie somewhere else altogether, or on another floor. Where the ways know his place it's that one, so that the mark is where the way ends.
local function Pinned(name, floor_, x, y)
  local known = BN.HALLS[file]
  local at = known and known.bosses[name]
  local scale = at and known.floors[at[4]]

  if scale then
    local px, py = (scale[1] - at[2]) / scale[3], (scale[2] - at[1]) / (scale[3] / 1.5)

    if px > 0 and px < 1 and py > 0 and py < 1 then
      return at[4], px, py
    end
  end

  return floor_, x, y
end

local function Bosses()
  if bossesOf[file] then
    return bossesOf[file]
  end

  local journal = BN.Part("Journal", "INSTANCES")

  if type(journal) ~= "table" then
    journal = BN.Part("JournalData", "instances")
  end

  if type(journal) ~= "table" then
    return {}
  end

  local list = {}

  for _, one in ipairs(journal) do
    if type(one) == "table" and one.file == file then
      for _, boss in ipairs(type(one.bosses) == "table" and one.bosses or {}) do
        local pin, name = boss.pin, BN.BossName(boss.name) or "?"

        if type(pin) == "table" and tonumber(pin[2]) and tonumber(pin[3]) then
          local on, x, y = Pinned(name, tonumber(pin[1]) or 0, pin[2], pin[3])

          list[#list + 1] = { name = name, floor = on, x = x, y = y, icon = name == boss.name and boss.icon and "Interface\\Icons\\" .. boss.icon or nil }
        end
      end
    end
  end

  -- and those that it leaves out, although they have to be beaten to get on, like the six trolls in the Sunken Temple
  local known = list[1] and BN.HALLS[file]

  for _, name in ipairs(known and known.more or {}) do
    local on, x, y = Pinned(name, list[1].floor, -1, -1)

    if x > 0 then
      list[#list + 1] = { name = name, floor = on, x = x, y = y, more = true }
    end
  end

  bossesOf[file] = list

  return list
end

-- Ebonhold writes some of its bosses in two ways, one in its journal and one in its other texts
local ALSO = {}

-- all: he's only dead when every one of these is
for _, one in ipairs({ { "Skarvold & Dalronn", "Skarvald & Dalronn", "Skarvald the Constructor & Dalronn the Controller", all = { "Skarvald the Constructor", "Dalronn the Controller" } },
  { "Ramnstein", "Ramstein", "Ramstein the Gorger" }, { "Salram", "Salramm", "Salramm the Fleshcrafter" }, { "Ghaz'rilla", "Gahz'rilla" },
  { "Blood Council", "Blood Prince Council" },
  { "The Four Horsemen", "Four Horsemen", all = { "Thane Korth'azz", "Lady Blaumeux", "Sir Zeliek", "Baron Rivendare" } } }) do
  for _, name in ipairs(one) do
    ALSO[BN.Plain(name)] = one
  end
end

local SAME = 5                          -- so many yards up or down it's still the same floor, whatever that piece of the way is said to be on
local STANDS = 6                        -- so many yards from his place are right there

-- Is he dead? The server's own list says it where it has one, and otherwise the fight log.
local function Dead(boss)
  local names = ALSO[BN.Plain(boss.name)] or { boss.name }
  local all = names.all ~= nil

  for _, name in ipairs(names.all or {}) do
    all = all and dead[BN.Plain(name)] or false
  end

  if all then
    return true
  end

  -- Nobody says whether one of those is still alive that the journal leaves out. When you stand in his place and nobody fights you he's gone.
  if boss.more and not dead[BN.Plain(boss.name)] and not UnitAffectingCombat("player") then
    local north, west, high = World()
    local a, b, c = BN.Halls.Place(boss)

    if north and a and (north - a) ^ 2 + (west - b) ^ 2 < STANDS ^ 2 and abs((high or c) - c) < STANDS then
      dead[BN.Plain(boss.name)] = true
    end
  end

  for _, name in ipairs(names) do
    local plain = BN.Plain(name)

    if dead[plain] then
      return true
    end

    for _, one in ipairs(select(2, BN.BossList()) or {}) do
      if one.dead and BN.Plain(one.name) == plain then
        return true
      end
    end
  end

  return false
end

-- where you are in yards of the world, and whether it's a dungeon or a raid, for others
Over.World, Over.Inside, Over.Floor = World, Inside, Floor

-- the bosses of any dungeon, by the name of its map: { name, floor, x, y, icon }. For Moo's Map.
function Over.Bosses(name)
  local before = file

  file = name

  local ok, list = pcall(Bosses)

  file = before

  return ok and list or {}
end

Over.Dead = Dead

local LOCATES = 20                      -- seconds until it looks again which dungeon this is while the map is switched off
local locatedAt = -999

-- Where one of the server's bosses stands: north, west and how high in yards of the world, or nil when nobody knows it
function Over.Place(name)
  local plain = BN.Plain(name)

  if not Inside() then
    return
  elseif not Over.Shown() and GetTime() - locatedAt > LOCATES then
    locatedAt = GetTime()
    Over.Locate()
  end

  for _, boss in ipairs(file and Bosses() or {}) do
    local names = ALSO[BN.Plain(boss.name)] or { boss.name }

    for _, list in ipairs({ names, names.all or {} }) do
      for _, one in ipairs(list) do
        if BN.Plain(one) == plain then
          return BN.Halls.Place(boss)
        end
      end
    end
  end
end

-- The ways

-- how wide this map is, in yards
local function Size(on)
  local wide

  if Inside() then
    wide = select(3, BN.Halls.Scale(on))
  else
    local zone = BN.zone

    wide = zone and zone.key == file and (file == "Dalaran" and on == 2 and BELOW or zone.left - zone.right)
  end

  -- without a width all of its tiles would lie on top of each other
  return wide and wide > 0 and wide or UNKNOWN
end

-- how many yards lie between two places of this map
local function Yards(x1, y1, x2, y2, wide)
  return sqrt(((x1 - x2) * wide) ^ 2 + ((y1 - y2) * wide * HIGH / WIDE) ^ 2)
end

-- The corners of a way are cut off, twice, and only a little: behind them there's a wall.
local function Bent(list)
  local wide = Size(level)

  for _ = 1, 2 do
    local new = { list[1] }

    for index = 2, #list - 1 do
      local a, b, c = list[index - 1], list[index], list[index + 1]
      local before, behind = Yards(a[1], a[2], b[1], b[2], wide), Yards(b[1], b[2], c[1], c[2], wide)
      local one, two = min(BEND / max(before, 0.01), 0.3), min(BEND / max(behind, 0.01), 0.3)

      new[#new + 1] = { b[1] + (a[1] - b[1]) * one, b[2] + (a[2] - b[2]) * one, guess = b.guess }
      new[#new + 1] = { b[1] + (c[1] - b[1]) * two, b[2] + (c[2] - b[2]) * two, guess = c.guess and b.guess }
    end

    new[#new + 1] = list[#list]
    list = new
  end

  -- what lies on a straight line is one piece
  local few = { list[1] }

  for index = 2, #list - 1 do
    local a, b, c = few[#few], list[index], list[index + 1]
    local dx, dy = (c[1] - a[1]) * wide, (c[2] - a[2]) * wide * HIGH / WIDE
    local off = abs(dx * (b[2] - a[2]) * wide * HIGH / WIDE - dy * (b[1] - a[1]) * wide) / max(sqrt(dx * dx + dy * dy), 0.01)

    if off > STRAIGHT or (b.guess or false) ~= (c.guess or false) then
      few[#few + 1] = b
    end
  end

  few[#few + 1] = list[#list]

  return few
end

-- out in the world: straight to where the hand points
local function Straight(x, y)
  local target, zone = BN.Target(), BN.zone

  if target and zone and zone.key == file and target.map == zone.map then
    local px, py = BN.Percent(zone, target.x, target.y)

    if px > 0 and px < 100 and py > 0 and py < 100 then
      goal = { yards = Yards(x, y, px / 100, py / 100, yards), floor = level, x = px / 100, y = py / 100 }

      return { { x, y }, { px / 100, py / 100 } }
    end
  end

  return {}
end

-- The set way behind the boss that comes next, up to the last one that's alive. It's only put together again when it's another one.
local trailed = ""

local function Trail(next)
  local key = format("%s %d %s %s", file, level, next and next.name or "", tostring((BN.Halls.Scale(level))))
  local list = next and BN.opt.overtour and BN.Halls.Trail() or {}

  key = key .. " " .. #list

  if key == trailed then
    return
  end

  trailed, trail, behind = key, {}, behind + 1

  local piece

  for index = 1, #list + 1 do
    local one = list[index]
    local px, py

    if one and BN.Halls.Along(one[4], level) then
      px, py = BN.Halls.OnMap(one[1], one[2], level)
    end

    if px then
      piece = piece or {}
      piece[#piece + 1] = { px, py }
    elseif piece then
      trail[#trail + 1] = #piece > 1 and Bent(piece) or nil
      piece = nil
    end
  end
end

-- Works out where the way goes: in a dungeon to the boss that comes next on the set way, out in the world to where the hand points.
local function Way(x, y)
  local alive, dead = {}, {}

  goal, living = nil, nil

  if not Inside() then
    Trail()

    return Straight(x, y)
  elseif not BN.opt.overroute then
    Trail()

    return {}
  end

  for _, boss in ipairs(Bosses()) do
    local list = Dead(boss) and dead or alive

    list[#list + 1] = boss
  end

  living = alive[1]

  if not living or CELLS[file] then
    Trail()

    return {}
  end

  local Halls = BN.Halls
  local north, west, high = World()

  if not north then
    north, west = Halls.InWorld(x, y, level)
  end

  if north and Halls.Load(file) then
    local next = Halls.Next(alive, dead, north, west, high, level)

    Halls.Aim({ next })

    local way, boss, far = Halls.Way(north, west, high, level)

    Trail(way and next or nil)

    if way then
      local list = {}

      goal = { name = boss.name, yards = far, floor = boss.floor, x = boss.x, y = boss.y }

      -- only as far as it's on this floor, or on one beside it. Where it leaves it there are stairs.
      for index, one in ipairs(way) do
        local px, py = Halls.OnMap(one[1], one[2], level)

        if not px then
          -- a floor that isn't measured yet: that takes a few steps
          goal.blind = true
          break
        elseif one.port then
          -- the line ends where the teleporter stands
          goal.port = true
          break
        elseif not Halls.Along(one[4], level) and index > 2 and boss.floor ~= level and not (high and abs(one[3] - high) < SAME) then
          goal.next = one[4]
          break
        end

        list[#list + 1] = { px, py, guess = one.guess }
      end

      if list[1] then
        list[1] = { x, y }
      end

      return #list > 1 and Bent(list) or {}
    end
  end

  -- nobody knows a way: it only points to the nearest one on this floor
  local best, bestFar

  for _, boss in ipairs(alive) do
    local this = boss.floor == level and Yards(x, y, boss.x, boss.y, yards)

    if this and (not best or this < bestFar) then
      best, bestFar = boss, this
    end
  end

  if best then
    goal = { name = best.name, yards = bestFar, floor = level, x = best.x, y = best.y, guess = true }

    return { { x, y }, { best.x, best.y, guess = true } }
  end

  return {}
end

-- Drawing

-- turns a picture to the left by an angle. c and s: half of its cosine and half of its sine
local function Spin(texture, c, s)
  texture:SetTexCoord(0.5 - c + s, 0.5 - c - s, 0.5 - c - s, 0.5 + c - s, 0.5 + c + s, 0.5 - c + s, 0.5 + c - s, 0.5 + c + s)
end

function BN.Turn(texture, angle)
  Spin(texture, cos(angle) / 2, sin(angle) / 2)
end

-- from a place on the map to dots from the middle of the board
local function Dots(x, y)
  return (x - 0.5) * WIDE * zoom, (0.5 - y) * HIGH * zoom
end

-- one picture out of a pool, and whether it's a new one
local function Texture(pool, index, layer, path, on)
  local one, new = pool[index], false

  if not one then
    one, new = (on or board):CreateTexture(nil, layer), true
    pool[index] = one

    if path then
      one:SetTexture(path)
    end
  end

  one:Show()

  return one, new
end

local function HideFrom(pool, index)
  for at = index, #pool do
    pool[at]:Hide()
  end
end

local Clock = debugprofilestop or function() return 0 end

-- is it time for a break? Whatever is left goes on with the next picture of the game.
local function Rest()
  if slice and Clock() - since > slice then
    coroutine.yield()
  end
end

-- How clear a piece is. The rooms lie on top of each other, narrower each time: together they're as clear as the picture should be, and at the edge there are only the lower ones.
local function Clearly(fade)
  local alpha = BN.opt.overalpha / 100

  if not fade then
    return alpha
  end

  return 1 - (1 - alpha * FADES[fade][2]) / max(0.001, 1 - alpha * (fade > 1 and FADES[fade - 1][2] or 0))
end

local LAYERS = { "BACKGROUND", "BORDER", "ARTWORK" }

-- One rectangle of the game's picture, from left to right and top to bottom in its own dots. It can lie on several of its twelve tiles. Gives back how many pieces there are by now.
local function Patch(ground, used, name, left, right, top, bottom, fade, alpha)
  left, right, top, bottom = max(0, left), min(WIDE, right), max(0, top), min(HIGH, bottom)

  if right - left < 0.5 or bottom - top < 0.01 then
    return used
  end

  for row = floor(top / 256), floor((bottom - 0.001) / 256) do
    for column = floor(left / 256), floor((right - 0.001) / 256) do
      local x1, x2, y1, y2 = max(left, column * 256), min(right, (column + 1) * 256), max(top, row * 256), min(bottom, (row + 1) * 256)

      used = used + 1

      local layer, number = LAYERS[fade or 1], row * 4 + column + 1
      local piece = Texture(ground.tiles, used, layer, nil, ground.frame)

      -- most of them get the same picture as the last time
      if piece.layer ~= layer then
        piece.layer = layer
        piece:SetDrawLayer(layer)
      end

      if piece.name ~= name or piece.number ~= number then
        piece.name, piece.number = name, number
        piece:SetTexture(name .. number)
      end

      piece.fade = fade
      piece:SetTexCoord(x1 / 256 - column, x2 / 256 - column, y1 / 256 - row, y2 / 256 - row)
      piece:SetWidth((x2 - x1) * zoom)
      piece:SetHeight((y2 - y1) * zoom)
      piece:SetAlpha(alpha)
      piece:ClearAllPoints()
      piece:SetPoint("TOPLEFT", board, "CENTER", (x1 - WIDE / 2) * zoom, (HIGH / 2 - y1) * zoom)
    end
  end

  return used
end

-- The game's picture of this map. In a dungeon only its rooms and corridors, as many thin strips that are cut out of it, and out in the world all of it with what you've discovered.
local function Tiles(ground, north, west, high)
  local name = format("Interface\\WorldMap\\%s\\%s", file, level > 0 and file .. level .. "_" or file)
  local used = 0
  local rooms

  if north then
    local dot = 1 / (zoom * WIDE / Size(level))
    local up, side = frame:GetHeight() / 2 * dot + MARGIN, frame:GetWidth() / 2 * dot + MARGIN

    for index, look in ipairs(FADES) do
      local alpha = Clearly(index)

      rooms = BN.Halls.Rooms(level, north, west, high, up, side, look[1], Rest)

      for _, row in ipairs(rooms or {}) do
        local _, top = BN.Halls.OnMap(row[1], 0, level)
        local _, bottom = BN.Halls.OnMap(row[1] - row[2], 0, level)

        for _, part in ipairs(row[3]) do
          used = Patch(ground, used, name, BN.Halls.OnMap(0, part[2], level) * WIDE, BN.Halls.OnMap(0, part[1], level) * WIDE, top * HIGH, bottom * HIGH, index, alpha)
        end

        Rest()
      end
    end
  end

  if not rooms then
    used = Patch(ground, 0, name, 0, WIDE, 0, HIGH, nil, Clearly())
  end

  HideFrom(ground.tiles, used + 1)
  used = 0

  for index = 1, not Inside() and GetNumMapOverlays and GetNumMapOverlays() or 0 do
    local texture, width, height, left, top = GetMapOverlayInfo(index)

    if texture and texture ~= "" and (width or 0) > 0 and (height or 0) > 0 then
      local across = math.ceil(width / 256)

      for row = 0, math.ceil(height / 256) - 1 do
        for column = 0, across - 1 do
          used = used + 1

          local piece = Texture(ground.extras, used, "BORDER", nil, ground.frame)
          local w, h = min(256, width - column * 256), min(256, height - row * 256)
          -- their pictures are as big as the next power of two
          local fullW, fullH = 16, 16

          while fullW < w do fullW = fullW * 2 end
          while fullH < h do fullH = fullH * 2 end

          piece:SetAlpha(Clearly())
          piece:SetTexture(texture .. (row * across + column + 1))
          piece:SetTexCoord(0, w / fullW, 0, h / fullH)
          piece:SetWidth(w * zoom)
          piece:SetHeight(h * zoom)
          piece:ClearAllPoints()
          piece:SetPoint("TOPLEFT", board, "CENTER", (left + column * 256 - WIDE / 2) * zoom, (HIGH / 2 - top - row * 256) * zoom)
        end
      end
    end
  end

  HideFrom(ground.extras, used + 1)
end

-- Goes on with the picture that's being put together. When it's done it takes the place of the old one.
local function Work()
  since = Clock()

  local ok, problem = coroutine.resume(job)

  if not ok then
    job = nil
    geterrorhandler()(problem)
  elseif coroutine.status(job) == "dead" then
    job = nil
    grounds[front].frame:Hide()
    front = 3 - front
    grounds[front].frame:Show()

    if jobClear ~= BN.opt.overalpha then
      Over.Fade()
    end
  end
end

-- Another picture is needed. fresh: the one that's shown is of another map or of another size, so it goes away right now. north and west: only the rooms around that place
local function Begin(fresh, north, west, high)
  local ground = grounds[3 - front]

  job, jobClear = coroutine.create(function() Tiles(ground, north, west, high) end), BN.opt.overalpha

  if fresh then
    grounds[front].frame:Hide()
    slice = HURRY
  else
    slice = SLICE
  end

  -- the whole map is only a few pieces
  if not north then
    slice = nil
  end

  Work()
end

-- only how clear it is has changed
function Over.Fade()
  for _, ground in ipairs(grounds) do
    for _, piece in ipairs(ground.tiles) do
      piece:SetAlpha(Clearly(piece.fade))
    end

    for _, piece in ipairs(ground.extras) do
      piece:SetAlpha(Clearly())
    end
  end
end

-- how clear everything is that lies on the map
local function Clear()
  return CLEAR + (1 - CLEAR) * BN.opt.overalpha / 100
end

-- where a boss is on the map that's shown, or nil when he's above or below it. A way goes on over the floors beside this one, so whoever it leads to is there, too.
local function Spot(boss)
  if boss.floor == level then
    return boss.x, boss.y
  elseif BN.Halls.State() == file and BN.Halls.Along(boss.floor, level) then
    local north, west = BN.Halls.Place(boss)

    if north then
      return BN.Halls.OnMap(north, west, level)
    end
  end
end

local function Pins()
  local used = 0

  for _, boss in ipairs(Inside() and Bosses() or {}) do
    local x, y = Spot(boss)

    if x then
      used = used + 1

      local pin = pins[used]

      if not pin then
        pin = CreateFrame("Frame", nil, board)
        pin:SetWidth(24)
        pin:SetHeight(24)
        pin.icon = pin:CreateTexture(nil, "ARTWORK")
        pin.icon:SetPoint("TOPLEFT", 3, -3)
        pin.icon:SetPoint("BOTTOMRIGHT", -3, 3)
        pin.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
        pin.ring = pin:CreateTexture(nil, "BORDER")
        pin.ring:SetTexture(BN.ART .. "Dot")
        pin.ring:SetAllPoints()
        pin.cross = pin:CreateTexture(nil, "OVERLAY")
        pin.cross:SetTexture(BN.ART .. "Cross")
        pin.cross:SetVertexColor(0.95, 0.3, 0.2)
        pin.cross:SetAllPoints()
        pin.name = MooSize.Text(pin, "GameFontNormalSmall")
        pin.name:SetPoint("TOP", pin, "BOTTOM", 0, -1)
        pins[used] = pin
      end

      local gone = Dead(boss)
      local next = goal and goal.name == boss.name

      pin.icon:SetTexture(boss.icon or "Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
      pin.icon:SetVertexColor(gone and 0.4 or 1, gone and 0.4 or 1, gone and 0.4 or 1)
      pin.ring:SetVertexColor(next and 1 or 0.75, next and 0.78 or 0.2, next and 0.2 or 0.14)
      UI.Show(pin.cross, gone)
      pin.name:SetText(gone and "" or boss.name)
      pin:ClearAllPoints()
      pin:SetPoint("CENTER", board, "CENTER", Dots(x, y))
      pin:SetAlpha(Clear())
      pin:Show()
    end
  end

  HideFrom(pins, used + 1)
end

-- how clear a piece of the way is: what's far away steps back, and what's only a guess is hardly there
local function Faint(long, guess)
  return Clear() * max(0.45, 1 - long / 900) * (guess and 0.35 or 1)
end

-- the part of a line that lies in the window, or nil. x and y: the middle of it, in dots of the board
local function Seen(x1, y1, x2, y2, x, y)
  local wide, high = frame:GetWidth() / 2 + 60, frame:GetHeight() / 2 + 60

  return max(x1, x2) > x - wide and min(x1, x2) < x + wide and max(y1, y2) > y - high and min(y1, y2) < y + high
end

-- The way itself, a dark line below a golden one
local function Lines()
  local used, long = 0, 0
  local x, y = 0, 0

  if route[1] then
    x, y = Dots(route[1][1], route[1][2])
  end

  for index = 1, #route - 1 do
    local x1, y1 = Dots(route[index][1], route[index][2])
    local x2, y2 = Dots(route[index + 1][1], route[index + 1][2])
    local guess = route[index + 1].guess

    if Seen(x1, y1, x2, y2, x, y) then
      local alpha = Faint(long, guess)

      for _, look in ipairs({ { THICK + 4, 0.1, 0.045, 0.02, 0.85, "BORDER" }, { THICK, 1, 0.76, 0.28, 1, "ARTWORK" } }) do
        used = used + 1

        local line = Texture(lines, used, look[6], BN.ART .. "Path")

        line:SetDrawLayer(look[6])
        line:SetVertexColor(look[2], look[3], look[4], look[5] * alpha)
        -- a quarter of its picture is the line, the rest around it is empty
        UI.Stretch(line, board, x1, y1, x2, y2, look[1] * 2)
      end
    end

    long = long + sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
  end

  HideFrom(lines, used + 1)
end

-- the rest of the set way: only a thin line, without arrows. The bright one lies on top of it where both go along the same corridor.
local shown = ""

local function Behind()
  local key = format("%d %.4f", behind, zoom)
  local used = 0

  if key == shown then
    return
  end

  shown = key

  for _, piece in ipairs(trail) do
    for index = 1, #piece - 1 do
      local x1, y1 = Dots(piece[index][1], piece[index][2])
      local x2, y2 = Dots(piece[index + 1][1], piece[index + 1][2])

      for _, look in ipairs({ { THIN + 3, 0.1, 0.045, 0.02, 0.4, "BACKGROUND" }, { THIN, 0.97, 0.88, 0.66, 0.5, "BORDER" } }) do
        used = used + 1

        local line = Texture(rests, used, look[6], BN.ART .. "Path")

        line:SetDrawLayer(look[6])
        line:SetVertexColor(look[2], look[3], look[4], look[5])
        UI.Stretch(line, board, x1, y1, x2, y2, look[1] * 2)
      end
    end
  end

  HideFrom(rests, used + 1)
end

-- the arrows that run along it
local function Run()
  local used, at, before = 0, turn % GAP, 0
  local x, y = 0, 0

  if route[1] then
    x, y = Dots(route[1][1], route[1][2])
  end

  for index = 1, #route - 1 do
    local x1, y1 = Dots(route[index][1], route[index][2])
    local x2, y2 = Dots(route[index + 1][1], route[index + 1][2])
    local long = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)

    if long > 0.5 then
      local c, s = (x2 - x1) / long, (y2 - y1) / long
      local there = not route[index + 1].guess and Seen(x1, y1, x2, y2, x, y)

      while at <= long and used < 80 do
        if there and before + at > GAP / 2 then
          used = used + 1

          local arrow, new = Texture(arrows, used, "OVERLAY", BN.ART .. "Chevron")

          if new then
            arrow:SetWidth(ARROW)
            arrow:SetHeight(ARROW)
            arrow:SetVertexColor(1, 0.97, 0.88)
          end

          arrow:SetPoint("CENTER", board, "CENTER", x1 + c * at, y1 + s * at)
          arrow:SetAlpha(Faint(before))
          -- its picture points to the right
          Spin(arrow, c / 2, s / 2)
        end

        at = at + GAP
      end

      at = at - long
      before = before + long
    end
  end

  HideFrom(arrows, used + 1)
end

-- the dot of somebody in your group, with his name below it while you're five at most
local function Friend(index, unit, name, small)
  local dot = friends[index]

  if not dot then
    dot = CreateFrame("Frame", nil, board)
    dot.ring = dot:CreateTexture(nil, "ARTWORK")
    dot.ring:SetTexture(BN.ART .. "Dot")
    dot.ring:SetVertexColor(0.06, 0.04, 0.03)
    dot.ring:SetAllPoints()
    dot.full = dot:CreateTexture(nil, "OVERLAY")
    dot.full:SetTexture(BN.ART .. "Dot")
    dot.full:SetPoint("TOPLEFT", 2, -2)
    dot.full:SetPoint("BOTTOMRIGHT", -2, 2)
    dot.name = MooSize.Text(dot, "GameFontNormalSmall")
    dot.name:SetPoint("TOP", dot, "BOTTOM", 0, 0)
    friends[index] = dot
  end

  local color = RAID_CLASS_COLORS[select(2, UnitClass(unit)) or ""] or { r = 0.4, g = 0.8, b = 1 }
  local down = UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit)

  dot:SetWidth(small and 11 or 15)
  dot:SetHeight(small and 11 or 15)
  dot.full:SetVertexColor(down and 0.45 or color.r, down and 0.45 or color.g, down and 0.45 or color.b)
  dot.name:SetText(small and "" or name)
  dot.name:SetTextColor(down and 0.6 or color.r, down and 0.6 or color.g, down and 0.6 or color.b)
  dot:SetAlpha(max(0.8, Clear()))
  dot:ClearAllPoints()
  dot:Show()

  return dot
end

-- Everybody in your group. The game's map says where they are, and beside its picture those with this addon tell each other. Of all others the game at least says when they're close to
-- you, then their dots are in a row right below you.
local function Friends()
  local raid = GetNumRaidMembers()
  local used, close = 0, {}

  for index = 1, raid > 0 and raid or GetNumPartyMembers() do
    local unit = (raid > 0 and "raid" or "party") .. index
    local name = UnitName(unit)

    if name and not UnitIsUnit(unit, "player") then
      local x, y = GetPlayerMapPosition(unit)

      if not x or x <= 0 and y <= 0 then
        x, y = BN.Mates.Of(name, file, level)
      end

      if x then
        used = used + 1
        Friend(used, unit, name, raid > 5):SetPoint("CENTER", board, "CENTER", Dots(x, y))
      elseif raid <= 5 and Inside() and CheckInteractDistance(unit, 4) then
        close[#close + 1] = { unit, name }
      end
    end
  end

  for index, one in ipairs(close) do
    used = used + 1
    Friend(used, one[1], one[2]):SetPoint("CENTER", me, "CENTER", (index - (#close + 1) / 2) * 62, -30)
  end

  HideFrom(friends, used + 1)
end

-- how: how it knows where you are
local function Words(how)
  if goal and goal.name then
    local more = goal.blind and BN.Tongue(", the way comes after a few steps") or goal.port and BN.Tongue(", through the portal") or goal.next and BN.Speak(", first to floor %d", max(1, goal.next)) or goal.guess and BN.Tongue(", straight ahead") or ""

    words:SetText(format("%s: %s%s", goal.name, BN.Tongue(BN.Plural(BN.Round(goal.yards), "yard")), more))
  elseif goal then
    words:SetText(BN.Plural(BN.Round(goal.yards), "yard"))
  elseif living and CELLS[file] then
    words:SetText("The bosses come out one by one")
  elseif living then
    -- he's on another floor, and nobody knows the way there yet
    words:SetText(living.floor ~= level and living.floor > 0 and BN.Speak("%s is alive, on floor %d", living.name, living.floor) or BN.Speak("%s is alive", living.name))
  else
    words:SetText(Inside() and Bosses()[1] and BN.opt.overroute and "Every boss on this map is dead" or "")
  end

  -- that it's a beta, and how to get rid of it, only stands there for the first moments
  note:SetText(how == "about" and "You're about here, just outside of this map. From the first steps on it on you're exactly where the arrow is." or GetTime() - shownAt < SAYS and (Inside() and "Beta: the way can be wrong. It learns from your steps. /bull map hides this map." or "/bull map hides this map.") .. (BN.opt.overlock
    and "" or "\n" .. BN.Tongue("Put the mouse at its edge to move it or to change its size.")) or "")
end

-- When it's there

-- should it be on the screen right now?
local function Wanted()
  return BN.opt.over and (Inside() ~= nil or BN.opt.overworld and not TOWNS[file]) and not MapOpen() and not UnitOnTaxi("player")
end

-- The game doesn't let anybody touch it during a fight, once a boss has had his bar on it. So it waits, and looks whether it's really there.
local function Mini(away)
  if not MinimapCluster or InCombatLockdown() then
    return
  elseif away and MinimapCluster:IsShown() then
    hidden = true
    MinimapCluster:Hide()
  elseif not away and hidden then
    MinimapCluster:Show()
    hidden = not MinimapCluster:IsShown()

    if not hidden then
      Over.Ground()
    end
  end
end

-- Moving it, and how big it is

-- The number in the settings says how much room it takes, and pulling at its corner changes its shape, too
local function Extent()
  local room, shape = sqrt(WIDTH * HEIGHT) * BN.opt.oversize / 100, sqrt(BN.Clamp(BN.opt.overshape, 0.3, 4))
  -- never bigger than the screen, whatever somebody has done to the size of the whole interface since then
  local part = min(1, UIParent:GetWidth() / (room * shape), (UIParent:GetHeight() - 36) / (room / shape))

  return max(LEAST, room * shape * part), max(LOW, room / shape * part)
end

-- the size that it has at first: Moophisto's own, or less on a screen where that's too much
local function First()
  local room, shape = sqrt(WIDTH * HEIGHT) / 100, sqrt(BN.DEFAULTS.overshape)

  return floor(min(BN.DEFAULTS.oversize, UIParent:GetWidth() * PART_WIDE / (room * shape), UIParent:GetHeight() * PART_HIGH / (room / shape)))
end

-- what's inside of it goes along with its size, and the words get as many lines as they need
local function Fill(wide, high)
  child:SetWidth(wide)
  child:SetHeight(high)
  words:SetWidth(wide - 16)
  note:SetWidth(wide - 16)
end

-- what the mouse has made of it goes into the settings
local function Keep()
  if not pulled then
    return
  end

  pulled = false
  frame:StopMovingOrSizing()

  local wide, high = frame:GetWidth(), frame:GetHeight()
  local x, y = frame:GetCenter()

  if x then
    BN.opt.oversize = BN.Round(sqrt(wide * high / (WIDTH * HEIGHT)) * 100)
    BN.opt.overshape = floor(wide / high * 1000 + 0.5) / 1000
    BN.SetPlace("over", { BN.Round(x), BN.Round(y) })
    moved = true
  end

  Over.Look()
  BN.Changed()
end

-- the bar says for a moment what the wheel has changed
local toldAt = -99

local function Tell(text)
  toldAt = GetTime()
  bar.words:SetText(text)
end

local function Wheel(_, way)
  if IsShiftKeyDown() then
    BN.opt.overalpha = BN.Clamp(BN.opt.overalpha + way * 5, 5, 100)
    Tell(format("%d%% solid", BN.opt.overalpha))
  else
    BN.opt.overzoom = BN.Clamp(BN.opt.overzoom + way * 10, 30, 400)
    Tell(format("%d%% close", BN.opt.overzoom))
  end

  Over.Look()
  BN.Changed()
end

local function Handles()
  frame:SetMovable(true)
  frame:SetResizable(true)
  frame:SetClampedToScreen(true)
  -- the bar on top of it has to stay on the screen, too
  frame:SetClampRectInsets(0, 0, 18, 0)
  frame:SetMinResize(LEAST, LOW)

  rim = CreateFrame("Frame", nil, frame)
  rim:SetAllPoints()
  rim:SetFrameLevel(frame:GetFrameLevel() + 25)
  UI.Edge(rim, 0.45)
  bar = CreateFrame("Button", nil, frame)
  bar:SetPoint("BOTTOM", frame, "TOP")
  bar:SetWidth(112)
  bar:SetHeight(18)
  -- above whatever else lies on the screen's background, so that the mouse gets hold of it
  bar:SetFrameStrata("LOW")
  bar:SetFrameLevel(frame:GetFrameLevel() + 30)
  UI.Fill(bar, 0.05, 0.03, 0.07, 0.8)
  UI.Edge(bar, 0.8)
  bar.words = UI.Line(bar, "GameFontHighlightSmall", 4, -4, 104, "CENTER")
  bar:RegisterForDrag("LeftButton")
  bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  bar:EnableMouseWheel(true)
  bar:SetScript("OnDragStart", function()
    pulled = true
    frame:StartMoving()
  end)
  bar:SetScript("OnDragStop", Keep)
  bar:SetScript("OnClick", function(_, which)
    if which == "RightButton" then
      BN.OpenPage("settings", "look")
    else
      Over.ToggleSet()
    end
  end)
  bar:SetScript("OnMouseWheel", Wheel)
  UI.Tip(bar, "Map over the screen", "Drag it to move the map. A click opens the small window with the sliders, or closes it.\nTurn the wheel here to get closer or further away, and with Shift to make it more or less see-through.\n"
    .. "A right-click opens the settings. They lock it, too.")

  corner = CreateFrame("Button", nil, frame)
  corner:SetPoint("BOTTOMRIGHT")
  corner:SetWidth(22)
  corner:SetHeight(22)
  corner:SetFrameStrata("LOW")
  corner:SetFrameLevel(frame:GetFrameLevel() + 30)

  -- three short lines across it
  for index = 1, 3 do
    local line = corner:CreateTexture(nil, "ARTWORK")

    line:SetTexture(BN.ART .. "Thread")
    line:SetVertexColor(0.98, 0.72, 0.36)
    UI.Stretch(line, corner, 11 - index * 6, -9, 9, index * 6 - 11, 10)
  end

  corner:SetScript("OnMouseDown", function()
    pulled = true
    frame:StartSizing("BOTTOMRIGHT")
  end)
  corner:SetScript("OnMouseUp", Keep)
  UI.Tip(corner, "Size", "Pull here to make the map bigger or smaller, in any shape.")
  frame:SetScript("OnSizeChanged", function(_, wide, high) Fill(wide, high) end)
  frame:SetScript("OnHide", Keep)
end

-- Is the mouse at the edge of the map? It doesn't notice that itself, because clicks go through. In its middle it's quiet: that's where one plays.
local function On(more)
  local x, y = GetCursorPosition()
  local scale, left = frame:GetEffectiveScale(), frame:GetLeft()

  if not left then
    return false
  end

  x, y = x / scale, y / scale

  local far = max(left - x, x - frame:GetRight(), frame:GetBottom() - y, y - frame:GetTop())

  return far < more and far > -RIM
end

local function Grips()
  local fight = UnitAffectingCombat("player")

  if pulled and fight then
    Keep()
  end

  local on = pulled or not BN.opt.overlock and not fight and not (IsMouselooking and IsMouselooking()) and On(18)

  for _, one in ipairs({ bar, corner, rim }) do
    UI.Show(one, on)
  end

  if on then
    bar:SetAlpha((pulled or GetMouseFocus() == bar or GetTime() - toldAt < 2) and 1 or FAINT)
    corner:SetAlpha((pulled or GetMouseFocus() == corner) and 1 or FAINT)

    if GetTime() - toldAt >= 2 then
      bar.words:SetText("Drag the map")
    end
  end
end

-- into the middle of the screen, where everybody sees it (Moophisto's order, December 30, 2026)
function Over.Center()
  moved = false
  BN.SetPlace("over", nil)
  Over.Look()
  BN.Changed()
end

-- /bull map reset
function Over.Reset()
  for _, name in ipairs({ "overalpha", "oversize", "overzoom", "overshape" }) do
    BN.opt[name] = BN.DEFAULTS[name]
  end

  BN.opt.oversize = First()
  BN.SetPlace("over", nil)
  Over.Look()
  BN.Changed()
  BN.Say("The map over the screen is back in the middle, with its first size.")
end

local function Build()
  frame = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesOver", UIParent))
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("BACKGROUND")
  frame:EnableMouse(false)
  frame:Hide()
  clip = CreateFrame("ScrollFrame", nil, frame)
  clip:SetAllPoints()
  child = CreateFrame("Frame", nil, clip)
  clip:SetScrollChild(child)
  board = CreateFrame("Frame", nil, child)
  board:SetWidth(2)
  board:SetHeight(2)
  board:SetFrameLevel(child:GetFrameLevel() + 3)
  -- its pictures come first, and then what's on the board
  for index = 1, 2 do
    local ground = CreateFrame("Frame", nil, child)

    ground:SetAllPoints(board)
    ground:SetFrameLevel(child:GetFrameLevel() + 1)
    ground:Hide()
    grounds[index] = { frame = ground, tiles = {}, extras = {} }
  end

  -- you, above everything
  local top = CreateFrame("Frame", nil, frame)

  top:SetAllPoints()
  top:SetFrameLevel(frame:GetFrameLevel() + 20)
  me = top:CreateTexture(nil, "OVERLAY")
  me:SetTexture(BN.ART .. "You")
  me:SetWidth(30)
  me:SetHeight(30)
  me:SetPoint("CENTER")
  -- at its top: a big one reaches down to your action bars, and nobody could read it there
  words = BN.Reads(MooSize.Text(top, "GameFontNormal"))
  words:SetPoint("TOP", 0, -8)
  note = BN.Reads(MooSize.Text(top, "GameFontHighlightSmall"))
  note:SetPoint("TOP", words, "BOTTOM", 0, -3)
  note:SetTextColor(0.85, 0.8, 0.85)
  Handles()
end

-- the settings of it: where, how big, how clear, how close
local function Layout()
  if not pulled then
    local wide, high = Extent()

    UI.Place(frame, "over")
    frame:SetWidth(wide)
    frame:SetHeight(high)
    Fill(wide, high)
  end

  yards = Size(level)
  zoom = (Inside() and yards * INSIDE / WIDE or max(1, yards * OUTSIDE / WIDE)) * BN.opt.overzoom / 100
end

local drawn, clear = "", nil            -- what the tiles have been made for, and how clear they are
local thoughtAt, friendsAt = 0, 0

local function Draw(elapsed)
  local x, y, how = Me()

  -- the picture lets the game through, what matters stays clearer. In a fight all of it steps back.
  frame:SetAlpha(UnitAffectingCombat("player") and FIGHT or 1)
  Grips()

  local north, west, high = World()

  if Inside() and x and not north then
    north, west = BN.Halls.InWorld(x, y, level)
  end

  -- only the rooms, as soon as it's known how big this map is
  local cut = Inside() and BN.opt.overcut and north and BN.Halls.Load(file) and BN.Halls.Scale(level) ~= nil
  -- out in the world it grows with what you discover
  local now = format("%s %d %.3f %s %s", file, level, zoom, tostring(BN.zone and BN.zone.id), cut and "cut" or not Inside() and GetNumMapOverlays and GetNumMapOverlays() or "")
  local ways, wide, tall = cut and select(2, BN.Halls.State()) or 0, frame:GetWidth(), frame:GetHeight()
  -- the last time nobody may have known yet where you are
  local gone = cut and cutAt and cutAt[1] and (north - cutAt[1]) ^ 2 + (west - cutAt[2]) ^ 2 or 0

  if drawn ~= now or gone > MARGIN ^ 2 or cut and not job and (gone > (MARGIN * SOON) ^ 2 or ways ~= cutAt[3] and GetTime() - cutAt[4] > LEARNS or wide > cutAt[5] + 1 or tall > cutAt[6] + 1) then
    local fresh = drawn ~= now

    drawn, cutAt = now, { north, west, ways, GetTime(), wide, tall }
    Begin(fresh, cut and north or nil, west, high)
  elseif job then
    Work()
  end

  if clear ~= BN.opt.overalpha then
    clear = BN.opt.overalpha
    Over.Fade()
  end

  if not x then
    -- the game doesn't say where you are here
    words:SetText(Inside() and "The game doesn't say where you are in here" or "")
    note:SetText("")
    HideFrom(friends, 1)
    route, goal = {}, nil
    Trail()
    Behind()
    Lines()
    Run()
    me:Hide()
    board:ClearAllPoints()
    board:SetPoint("CENTER", child, "CENTER")
    Pins()

    return
  end

  me:Show()
  me:SetAlpha(how == "about" and 0.6 or max(0.8, Clear()))

  if GetTime() - thoughtAt > 0.5 then
    thoughtAt = GetTime()
    route = Way(x, y)
    Behind()
    Lines()
    Pins()
    Words(how)
  elseif route[1] then
    route[1][1], route[1][2] = x, y
  end

  if GetTime() - friendsAt > 0.1 then
    friendsAt = GetTime()
    Friends()
  end

  local px, py = Dots(x, y)

  -- out in the world the place on the map says it when nobody else does
  if not north and not Inside() and BN.zone and BN.zone.key == file then
    north, west = BN.World(BN.zone, x * 100, y * 100)
  end

  if north then
    at.file, at.level, at.north, at.west, at.scale, at.x, at.y, at.wide, at.high, at.clear = file, level, north, west, WIDE * zoom / yards, px, py, wide, tall, Clear()

    for _, run in ipairs(layers) do
      run(board, at, frame)
    end
  end

  board:ClearAllPoints()
  board:SetPoint("CENTER", child, "CENTER", -px, -py)
  BN.Turn(me, GetPlayerFacing() or 0)
  turn = turn + elapsed * SPEED
  Run()
end

-- which map it is. The game only says that for the map that it would show, so it's asked while nobody looks at that one.
local function Where()
  if MapOpen() then
    return
  end

  -- out in the world World.lua does it whenever you come into another zone
  if Inside() or not BN.zone or GetMapInfo() ~= BN.zone.key then
    BN.AskMap()
  end

  local now, on = GetMapInfo() or "", Floor()

  if now ~= file or on ~= level then
    file, level = now, on

    if Inside() then
      BN.Halls.Load(file)
    end

    route, goal, thoughtAt, friendsAt = {}, nil, 0, 0

    if frame then
      Layout()
    end
  end
end

Over.Locate = Where

-- everything that has changed in the settings
function Over.Look()
  if not frame then
    return
  end

  Where()
  Layout()
  thoughtAt = 0

  local on = Wanted() and file ~= ""

  if on and not frame:IsShown() then
    shownAt = GetTime()
  end

  UI.Show(frame, on)
  Mini(on and BN.opt.overmini)
end

function Over.Switch(on)
  local new = on and not BN.opt.over

  BN.opt.over = on
  BN.db.askedOver = true

  -- whoever tries it sees it in the middle. One that's locked stays where it is, and so does one that you've just moved.
  if new and not BN.opt.overlock and not moved then
    BN.SetPlace("over", nil)
  end

  Over.Look()
  BN.Changed()

  if on and not Inside() and not BN.opt.overworld then
    BN.Say("The map over the screen comes as soon as you're in a dungeon or a raid. The settings have a tick for the rest of the world.")
  end
end

function Over.Shown()
  return frame ~= nil and frame:IsShown() and true or false
end

-- for tests, and for whoever wants to know: where it goes, and the points of the way
function Over.Goal()
  return goal, route, file, level
end

-- The question whether you want it: once, the first time that you're in a dungeon or a raid. Not in the Violet Hold, which is only one big room (Moophisto's order).
local NOT_IN = { VioletHold = true }

local function Offer()
  if BN.opt.over or BN.db.askedOver or not Inside() then
    return
  end

  BN.AskMap()

  if NOT_IN[GetMapInfo() or ""] then
    return
  elseif UI.Asking() or UnitAffectingCombat("player") then
    -- something else is asked right now, or there's a fight
    BN.After(5, Offer)
    return
  end

  BN.db.askedOver = true
  UI.Ask({ false, "A map over your screen? (beta)" }, "It lies in the middle of the screen, see-through, like in Diablo 2: where you are, where the bosses are, and arrows along the shortest way to the nearest one. The "
    .. "minimap is gone meanwhile.\n\nThis is a beta. Ebonhold has changed some dungeons and changes more of them over time, so some directions may be wrong. It learns from every run of yours.\n\nA small window stays open next to it: one click there switches the map off "
    .. "again, and a slider makes it more or less see-through.", "Try it",
    function()
      BN.opt.overset = true
      Over.Switch(true)
    end, "No, thanks", nil, function()
      BN.opt.overset = false
      BN.Say("Alright. /bull map turns it on whenever you want it, and the settings have it for the rest of the world, too.")
    end)
end

BN.Log(function(_, _, _, _, _, _, name)
  if type(name) == "string" and Inside() then
    dead[BN.Plain(name)] = true
  end
end, "UNIT_DIED", "PARTY_KILL")

BN.On("PLAYER_ENTERING_WORLD", function()
  dead, seen, locatedAt = {}, {}, -999
  BN.After(1.5, Over.Look)
  BN.After(4, Offer)
end)

-- the minimap must not stay away when the addon is gone at the next login
BN.On("PLAYER_LOGOUT", function() Mini(false) end)

BN.Start(function()
  -- the first time: as big as Moophisto has it, as long as that fits on this screen
  if not BN.opt.overbig then
    BN.opt.overbig = true

    if BN.opt.oversize == BN.DEFAULTS.oversize and BN.opt.overshape == BN.DEFAULTS.overshape then
      BN.opt.oversize = First()
    end
  end

  Build()
  Layout()

  local passed = 0

  frame:SetScript("OnUpdate", function(_, elapsed)
    passed = passed + elapsed

    if passed >= 0.03 then
      BN.Safe(Draw, passed)
      passed = 0
    elseif job then
      BN.Safe(Work)
    end
  end)
  -- where you walk is remembered whether the map is on or not, so that it knows the way when you turn it on
  BN.Every(0.25, function()
    if Inside() and not MapOpen() and not BN.ZoneOnMap() and file ~= "" then
      local x, y, how = Me()
      local north, west, high = World()

      if north and how == "map" and BN.Halls.State() == file then
        BN.Halls.Step(north, west, high, level)
      elseif how == "place" then
        BN.Mates.Tell(file, level, x, y)
      end
    end
  end)
  BN.Every(1, function()
    if Inside() or BN.opt.over then
      Where()
    end

    local on = Wanted() and file ~= ""

    if on ~= Over.Shown() then
      Over.Look()
    else
      Mini(on and BN.opt.overmini)
    end
  end)
end)
