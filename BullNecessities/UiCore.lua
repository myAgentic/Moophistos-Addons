-- MooUI: an interface of its own for Ebonhold, in pieces, and each of them can be left out: frames for you, your target and your group, action bars without the gryphons, cast bars, what you have going on
-- your target, your short procs, and one line with what counts on this server. Where everything stands is a layout. There's one for melee, one for casters and one for ranged classes, everybody can
-- move things around, and a code hands a layout on to somebody else, see UiMarket.lua.
--
-- Ebonhold has an interface of its own, too (DragonUI by NeticSoul, inside of Ebonhold's addon), and it knows how to step aside for another one: each of its parts has a switch in its settings. So
-- MooUI switches off exactly those parts that it has itself, remembers how they were, and puts them back when it's switched off. For that the game has to load its interface again, once.
--
-- In a fight the game doesn't let any addon move, show or hide what can be clicked to cast or to target. So all of that is built before one, the game itself shows and hides those frames by the unit
-- that they belong to, and whatever has to be changed waits until the fight is over, see My.Calm.

local _, BN = ...
local CreateFrame = CreateFrame         -- the game's own one: these are no windows, and nothing here is ever raised

local floor, max, min = math.floor, math.max, math.min
local byte, find, format, gmatch, match, sub = string.byte, string.find, string.format, string.gmatch, string.match, string.sub

local HIGH = 768                        -- a layout counts as if every screen were so high
local LEAST = 1180                      -- and at least so wide. An old 4:3 one isn't, so there it's a little smaller instead, and nothing lies on top of something else.
local WIDEST = 2047                     -- and nobody has a screen that's wider than twice that

local My = {}

BN.MooUI = My
My.pieces, My.by = {}, {}               -- in their order, and by their names
My.POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }

-- A piece of it: { id, letter = its one in a code, title, tip, wide, high, make = function(piece, frame) that builds it, once, look = function(piece, place) after its place has changed,
-- paths = the switches of Ebonhold's interface that belong to it, stock = the names of the game's own frames that go away for it, bar = its buttons can stand in rows, see My.Extent }
function My.Piece(one)
  My.pieces[#My.pieces + 1] = one
  My.by[one.id] = one

  return one
end

-- What this character has: { on = true, set = { [1] = { name, code, id = its number on the market }, [2] = the one for the second talents }, kept = { switches of Ebonhold's interface } }

local function Mine()
  return BN.Under(BN.me, "mooui")
end

My.Mine = Mine

function My.On()
  return BN.me ~= nil and Mine().on == true and BN.Switch.On("mooui")
end

-- After the fight, or right now when there's none. Returns whether it has been done already.
local waiting = {}

function My.Calm(run)
  if InCombatLockdown() then
    waiting[#waiting + 1] = run

    return false
  end

  BN.Safe(run)

  return true
end

BN.On("PLAYER_REGEN_ENABLED", function()
  local list = waiting

  waiting = {}

  for _, run in ipairs(list) do
    BN.Safe(run)
  end
end)

-- Codes. A layout as text: "MU1", its style, how it looks, and then eight letters for each piece: which one it is, at which side of the screen, two for how far from there to the right, two for how far
-- up, its size, and the rest: 1 = it's left out, 2 = it hides until the mouse is there, and the rows of its buttons times 4.

local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local FROM = {}

for index = 1, 64 do
  FROM[byte(ABC, index)] = index - 1
end

local function One(number)
  number = max(0, min(63, floor(number + 0.5)))

  return sub(ABC, number + 1, number + 1)
end

local function Two(number)
  number = max(0, min(4095, floor(number + 0.5)))

  return One(floor(number / 64)) .. One(number % 64)
end

local function Get(text, at, count)
  local number = 0

  for index = at, at + (count or 1) - 1 do
    local one = FROM[byte(text, index) or 0]

    if not one then
      return nil
    end

    number = number * 64 + one
  end

  return number
end

My.STYLES = { "melee", "caster", "ranged", "own" }
My.HEALTH = { "class", "calm", "smooth" }                -- the color of a health bar: the class, dark with the class only in the name, or from green to red
My.TEXTS = { "short", "full", "percent", "none" }        -- what stands on it
local LARGE, STEP = 50, 2.5                              -- the smallest size in percent, and the steps up from there

My.ROWS = { [0] = 12, 6, 4, 3, 2, 1 }                    -- so many buttons side by side

local function Place(list, letter)
  for index, one in ipairs(list) do
    if one == letter then
      return index
    end
  end

  return 1
end

-- short: only what somebody has changed of the style. Everything else is read from there, see Whole.
function My.Code(layout, short)
  local style = short and My.STYLE[layout.style] and My.Fresh(layout.style)
  local parts = { "MU1", One(Place(My.STYLES, layout.style)), One(Place(My.HEALTH, layout.health)), One(Place(My.TEXTS, layout.texts)), layout.line or "", "." }

  for _, piece in ipairs(My.pieces) do
    local at = layout.at[piece.id]
    local from = style and style.at[piece.id]

    if at and not (from and at.point == from.point and at.x == from.x and at.y == from.y and (at.size or 100) == from.size and not at.off == not from.off and not at.fade == not from.fade
      and (at.rows or 0) == from.rows) then
      parts[#parts + 1] = piece.letter .. at.point .. Two(at.x + WIDEST + 1) .. Two(at.y + WIDEST + 1) .. One(((at.size or 100) - LARGE) / STEP)
        .. One((at.off and 1 or 0) + (at.fade and 2 or 0) + (at.rows or 0) * 4)
    end
  end

  return table.concat(parts)
end

-- and back: a layout, or nil when it isn't one. Pieces that this version doesn't know are left out, and those that the code doesn't have get their place from the style.
function My.Read(code)
  local style, health, texts, line, rest = match(type(code) == "string" and code or "", "^MU1(.)(.)(.)(%l*)%.([%w_%-]*)$")

  if not style or #rest % 8 ~= 0 then
    return nil
  end

  local layout = { style = My.STYLES[Get(style, 1) or 0] or "own", health = My.HEALTH[Get(health, 1) or 0] or "class", texts = My.TEXTS[Get(texts, 1) or 0] or "short", line = line, at = {} }

  for at = 1, #rest, 8 do
    local letter, point = sub(rest, at, at), tonumber(sub(rest, at + 1, at + 1))
    local x, y, size, more = Get(rest, at + 2, 2), Get(rest, at + 4, 2), Get(rest, at + 6), Get(rest, at + 7)

    if not (point and point > 0 and x and y and size and more) then
      return nil
    end

    for _, piece in ipairs(My.pieces) do
      if piece.letter == letter then
        layout.at[piece.id] = { point = point, x = x - WIDEST - 1, y = y - WIDEST - 1, size = min(200, LARGE + size * STEP), off = more % 2 == 1 or nil, fade = floor(more / 2) % 2 == 1 or nil,
          rows = min(5, floor(more / 4)) }
      end
    end
  end

  -- without a single piece it's one of the three styles as it is
  return (next(layout.at) or layout.style ~= "own") and layout or nil
end

-- The layout that's on, and changes in it

local now                               -- as a table, see My.Read
local frames = {}                       -- a piece -> its frame
local built = {}                        -- which of them have been made
local root

-- which of the two sets of talents
local function Talents()
  return GetActiveTalentGroup and GetActiveTalentGroup() == 2 and 2 or 1
end

My.Talents = Talents

-- the style that fits a class best
local FITS = { WARRIOR = "melee", ROGUE = "melee", DEATHKNIGHT = "melee", PALADIN = "melee", HUNTER = "ranged", MAGE = "caster", PRIEST = "caster", WARLOCK = "caster", SHAMAN = "caster", DRUID = "caster" }

function My.Fits(class)
  -- a shaman or a druid who fights with his weapon, by where most of his talent points are
  if (class == "SHAMAN" or class == "DRUID") and class == BN.class and GetTalentTabInfo then
    local _, _, first = GetTalentTabInfo(1)
    local _, _, second = GetTalentTabInfo(2)
    local _, _, third = GetTalentTabInfo(3)

    if (tonumber(second) or 0) > max(tonumber(first) or 0, tonumber(third) or 0) then
      return "melee"
    end
  end

  return FITS[class] or "melee"
end

-- a style as a layout of one's own, ready to be changed
function My.Fresh(style)
  local from = My.STYLE[style] or My.STYLE.melee
  local layout = { style = My.STYLE[style] and style or "melee", health = from.health or "class", texts = from.texts or "short", line = from.line, at = {} }

  for _, piece in ipairs(My.pieces) do
    local at = from.at[piece.id] or { 5, 0, 0, off = true }

    -- bars of your own stay where they are in every layout, see UiOwn.lua
    if not piece.own then
      layout.at[piece.id] = { point = at[1], x = at[2], y = at[3], size = at[4] or 100, off = at.off, fade = at.fade, rows = at.rows or 0 }
    end
  end

  return layout
end

-- what a layout doesn't say about a piece comes from its style
local function Whole(layout)
  local style = My.Fresh(layout.style ~= "own" and layout.style or My.Fits(BN.class))

  for id, at in pairs(style.at) do
    layout.at[id] = layout.at[id] or at
  end

  layout.line = layout.line ~= "" and layout.line or style.line

  return layout
end

function My.Set()
  local set = BN.lists.set

  return set[Talents()] or set[1]
end

function My.Layout()
  if not now then
    local set = My.Set()

    now = Whole(set and My.Read(set.code) or My.Fresh(My.Fits(BN.class)))
  end

  return now
end

function My.At(id)
  return My.OwnAt(id) or My.Layout().at[id]
end

local changed = {}                      -- run(): who wants to know when the layout has changed

function My.OnLayout(run)
  changed[#changed + 1] = run
end

local function Tell()
  for _, run in ipairs(changed) do
    BN.Safe(run)
  end

  BN.Changed()
end

-- writes down what has been moved
function My.Save(name, id)
  local set = BN.lists.set
  local at = set[Talents()] and Talents() or 1
  local one = set[at] or {}

  -- somebody who has moved a thing or two still plays with that one
  set[at] = { name = name or one.name or My.StyleName(My.Layout().style), code = My.Code(My.Layout()), id = id or one.id, was = one.was }
  Tell()
end

function My.StyleName(style)
  return My.STYLE[style] and My.STYLE[style].title or "Your own"
end

-- takes another one. second: only for the talents that are on now.
function My.Wear(layout, name, id, second)
  local set = BN.lists.set
  local at = second and Talents() or set[Talents()] and Talents() or 1

  set[at] = { name = name, code = My.Code(Whole(layout)), id = id, was = set[at] and { name = set[at].name, code = set[at].code, id = set[at].id } or nil }
  now = nil

  -- in a fight that waits, and whoever wants to know of it hears of it then
  if built.any then
    My.Calm(My.Arrange)
  else
    Tell()
  end
end

-- The layout that this one began as, without anything that has been moved since then: the offer from the market, or the style
function My.Original()
  local set, style = My.Set(), My.Layout().style
  local offer = set and set.id and My.Market.Get(set.id)

  if offer then
    My.Wear(offer.layout, offer.name, set.id)

    return
  end

  style = My.STYLE[style] and style or My.Fits(BN.class)
  My.Wear(My.Fresh(style), My.StyleName(style), My.Market.Built(style))
end

-- the one before that, once
function My.Back()
  local set = My.Set()
  local was = set and set.was

  if was then
    local layout = My.Read(was.code)

    if layout then
      My.Wear(layout, was.name, was.id)

      return true
    end
  end

  return false
end

-- Ebonhold's own interface

local function Node(path)
  local dragon = _G.DragonUI
  local node, leaf = type(dragon) == "table" and type(dragon.db) == "table" and dragon.db.profile or nil, nil

  for key in gmatch(path, "[^%.]+") do
    if leaf then
      node = type(node) == "table" and node[leaf] or nil
    end

    leaf = key
  end

  return type(node) == "table" and node or nil, leaf
end

-- Switches the parts of it off that MooUI has itself, or back on. Returns whether something has changed: then the interface has to be loaded again.
function My.Aside(on)
  local kept, wants, done = BN.Under(Mine(), "kept"), {}, false

  for _, piece in ipairs(My.pieces) do
    for _, path in ipairs(piece.paths or {}) do
      wants[path] = wants[path] or on and not My.At(piece.id).off or false
    end
  end

  for path, off in pairs(wants) do
    local node, leaf = Node(path)

    if node and off and node[leaf] == true then
      node[leaf], kept[path], done = false, true, true
    elseif node and not off and kept[path] then
      node[leaf], kept[path], done = true, nil, true
    end
  end

  return done
end

-- The game's chat is 430 wide and begins at the left edge, so it reaches under your health bar. It isn't MooUI's, so it only moves when somebody asks for that, and it goes back with MooUI.

local CHAT = { 10, 26, 280, 140 }       -- from the left, from the bottom, how wide and how high, in the numbers of a layout

local function Lies(chat)
  return { chat:GetLeft() or 0, chat:GetBottom() or 0, chat:GetWidth(), chat:GetHeight() }
end

local function PutChat(chat, point, to, x, y, wide, high)
  chat:ClearAllPoints()
  chat:SetPoint(point, UIParent, to, x, y)
  chat:SetWidth(wide)
  chat:SetHeight(high)

  -- the game writes it down like after a drag with the mouse, so it's still there after the next login
  if type(_G.FCF_SavePositionAndDimensions) == "function" then
    FCF_SavePositionAndDimensions(chat)
  end
end

function My.MoveChat()
  local chat = _G.ChatFrame1
  local _, high = My.Screen()
  local scale = UIParent:GetHeight() / high
  local point, _, to, x, y = chat:GetPoint(1)

  Mine().chat = Mine().chat or { point = point or "BOTTOMLEFT", to = to or point or "BOTTOMLEFT", x = x or 32, y = y or 95, wide = chat:GetWidth(), high = chat:GetHeight() }
  PutChat(chat, "BOTTOMLEFT", "BOTTOMLEFT", CHAT[1] * scale, CHAT[2] * scale, CHAT[3] * scale, CHAT[4] * scale)
  Mine().chat.now = Lies(chat)
end

-- back to where it was. Whoever has moved it himself since then keeps that.
function My.ChatBack()
  local was, chat = Mine().chat, _G.ChatFrame1

  Mine().chat = nil

  if type(was) ~= "table" or type(was.now) ~= "table" or not chat then
    return
  end

  for index, number in ipairs(Lies(chat)) do
    if math.abs(number - (was.now[index] or 0)) > 3 then
      return
    end
  end

  PutChat(chat, was.point, was.to, was.x, was.y, was.wide, was.high)
end

-- On and off. Both load the interface again, because the game only builds its own frames once.
function My.Switch(on)
  if on then
    Mine().on, Mine().fresh, BN.lists.set.on = true, true, true

    if not My.Set() then
      My.Wear(My.Fresh(My.Fits(BN.class)), My.StyleName(My.Fits(BN.class)))
    end

    My.Aside(true)
  else
    Mine().on, Mine().fresh, BN.lists.set.on = nil, nil, nil
    My.Aside(false)
    BN.Safe(My.ChatBack)
  end

  ReloadUI()
end

-- Building it

local nowhere

-- a frame of the game that isn't needed any more. It keeps its name, because other addons ask for it.
function My.Away(frame)
  if type(frame) ~= "table" or not frame.SetParent then
    return
  end

  if not nowhere then
    nowhere = CreateFrame("Frame")
    nowhere:Hide()
  end

  if frame.UnregisterAllEvents then
    frame:UnregisterAllEvents()
  end

  frame:SetParent(nowhere)
end

function My.Root()
  if not root then
    root = CreateFrame("Frame", "MooUIRoot", UIParent)
    root:SetFrameStrata("LOW")
    root:SetPoint("CENTER")
    root:SetWidth(HIGH)
    root:SetHeight(HIGH)
  end

  return root
end

-- the screen in the numbers of a layout: how wide and how high it is
function My.Screen()
  local shape = max(1, UIParent:GetWidth()) / max(1, UIParent:GetHeight())

  if HIGH * shape >= LEAST then
    return HIGH * shape, HIGH
  end

  return LEAST, LEAST / shape
end

local function Fit()
  local wide, high = My.Screen()
  local scale = UIParent:GetHeight() / high

  My.Root():SetScale(scale > 0 and scale or 1)
  root:SetWidth(wide)
  root:SetHeight(high)
end

-- how many pixels the screen is high
function My.Points()
  local _, points = match(type(GetCVar) == "function" and GetCVar("gxResolution") or "", "^(%d+)x(%d+)")

  return max(600, tonumber(points) or 1080)
end

-- and one of them, whatever the size of the interface is
function My.Pixel()
  local _, high = My.Screen()

  return high / My.Points()
end

function My.Frame(id)
  return frames[id]
end

-- how many buttons of a bar stand side by side. A bar of your own keeps the number itself, and all others one of My.ROWS.
function My.Many(piece, at)
  return min(piece.bar.count, piece.own and (at.rows or piece.bar.count) or not piece.own and My.ROWS[at.rows or 0] or piece.bar.count)
end

-- How big a piece is, without its size in percent. A bar stands in rows: { count = its buttons, step = from one to the next, gap }
function My.Extent(piece, at)
  local bar = piece.bar

  if not bar then
    return piece.wide, piece.high
  end

  local many = My.Many(piece, at)

  return many * bar.step - bar.gap, math.ceil(bar.count / many) * bar.step - bar.gap
end

-- Where the middle of a piece is, counted from the middle of such a screen, how big it is there, and how far it was moved in: layouts go from wide screens to narrow ones, and nothing should stand
-- outside of those.
function My.Where(id, at, wide, high)
  local width, height = My.Extent(My.by[id], at)
  local scale = (at.size or 100) / 100
  local column, row = (at.point - 1) % 3 - 1, 1 - floor((at.point - 1) / 3)

  width, height = width * scale, height * scale

  local x, y = column * (wide - width) / 2 + at.x, row * (high - height) / 2 + at.y
  local far, up = max(0, (wide - width) / 2), max(0, (high - height) / 2)
  local inX, inY = max(-far, min(far, x)), max(-up, min(up, y))

  return inX, inY, width, height, inX - x, inY - y
end

-- The small windows over the game are as large as all others, and so are their words. down: so far below the upper edge of the screen.
function My.Sized(window, down)
  window:SetScale(min((BN.opt.winsize or 100) / 100, (UIParent:GetWidth() - 16) / window:GetWidth()))

  if down then
    window:ClearAllPoints()
    window:SetPoint("TOP", UIParent, "TOP", 0, down / window:GetScale())
  end
end

-- puts a piece where the layout wants it
function My.Put(id)
  local frame, at = frames[id], My.At(id)

  if not frame or not at then
    return
  end

  local scale = (at.size or 100) / 100
  local wide, high = My.Screen()
  local x, y, width, height, moreX, moreY = My.Where(id, at, wide, high)
  local one = My.Pixel()

  -- Its left and its lower edge lie on whole pixels, or all of its thin lines get blurry. That's never more than half a pixel, and the layout itself stays as it is.
  local left, low = (wide - width) / 2 + x, (high - height) / 2 + y

  moreX, moreY = moreX + floor(left / one + 0.5) * one - left, moreY + floor(low / one + 0.5) * one - low
  frame:SetScale(scale)
  frame:ClearAllPoints()
  frame:SetPoint(My.POINTS[at.point], root, My.POINTS[at.point], (at.x + moreX) / scale, (at.y + moreY) / scale)

  if My.by[id].look then
    BN.Safe(My.by[id].look, My.by[id], at)
  end
end

local function Make(piece)
  local at = My.At(piece.id)

  if built[piece.id] or at.off then
    return
  end

  local frame = CreateFrame("Frame", "MooUI_" .. piece.id, My.Root())

  frame:SetWidth(piece.wide)
  frame:SetHeight(piece.high)
  frames[piece.id] = frame
  built[piece.id], built.any = true, true

  -- what doesn't work leaves the game's own frame alone
  if BN.Safe(piece.make, piece, frame) == false then
    frame:Hide()

    return
  end

  for _, name in ipairs(piece.stock or {}) do
    My.Away(_G[name])
  end
end

-- everything in its place. Pieces that have just been switched on are made now, and those that are left out go.
function My.Arrange()
  Fit()
  My.Own.Ready()

  for _, piece in ipairs(My.pieces) do
    local at = My.At(piece.id)

    Make(piece)

    if frames[piece.id] then
      My.Put(piece.id)

      if at.off then
        frames[piece.id]:Hide()
      else
        frames[piece.id]:Show()
      end
    end
  end

  My.Sharpen()
  Tell()
end

function My.Built()
  return built.any and true or false
end

-- is ElvUI there, too? Two of them at once would lie on each other.
function My.Rival()
  return BN.Elvui.State() == "on"
end

-- Another layout counts now, because this character goes with the others or has its own again. It may be that MooUI is on there and off here.
function My.Other()
  now = nil

  if (BN.lists.set.on and true or false) ~= (Mine().on and true or false) then
    My.Switch(BN.lists.set.on)
  elseif built.any then
    My.Calm(My.Arrange)
  else
    Tell()
  end
end

BN.Start(function()
  if BN.Same.Level("screen") == "me" then
    BN.lists.set.on = Mine().on and true or nil
  elseif BN.lists.set.on and not Mine().on then
    -- switched on with another character, for all of them
    Mine().on, Mine().fresh = true, true
  elseif Mine().on and not BN.lists.set.on then
    Mine().on, Mine().fresh = nil, nil
    Mine().again = My.Aside(false) or nil
    BN.Safe(My.ChatBack)
  end

  if not My.On() or My.Rival() then
    return
  end

  -- a part of Ebonhold's interface that has been switched on again since then, or a character with other settings
  Mine().again = My.Aside(true) or nil
  My.Calm(My.Arrange)
end)

BN.On("DISPLAY_SIZE_CHANGED", function()
  if built.any then
    My.Calm(My.Arrange)
  end
end)

BN.On("UI_SCALE_CHANGED", function()
  if built.any then
    My.Calm(My.Arrange)
  end
end)

BN.On("ACTIVE_TALENT_GROUP_CHANGED", function()
  now = nil

  if built.any then
    My.Calm(My.Arrange)
  end
end)
