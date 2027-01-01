-- From node to node: Moophisto leads you to the nearest place where a herb, a vein, a chest or a pool should be, and from there on to the next one. And all of them as dots on the world map. What's known about
-- them is in Nodes.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Nodes, UI = BN.Nodes, BN.UI
local max, min, sqrt = math.max, math.min, math.sqrt

local Trip = {}

Nodes.Trip = Trip

local FAR, MANY = 1100, 90              -- so far away it looks, and through so many of them
local THERE = 12                        -- yards from which you'd see it
local LOOKS = 3                         -- so many seconds you're there, and then it's clear whether there's one
local REST = 600                        -- seconds that a place without one is left out
local BETTER = 40                       -- yards that another one has to be better, so that he doesn't point here and there

local on, target, picked = false, nil, nil      -- target: { place, status, number }, picked: the one that you've clicked yourself
local skipped = {}                      -- id -> until when
local since                             -- since when you're standing there
local found = 0

function Trip.On()
  return on
end

function Trip.Target()
  return target and target.place or nil
end

-- What a way is worth: one that somebody has seen is the best, and the rest goes by how likely one is there
local function Costs(one)
  return one.status == "there" and one.yards * 0.6 or one.yards * (1.7 - 0.7 * one.number / 100) + 25
end

function Trip.Think()
  if not on then
    return
  end

  local map, north, west = Nodes.Here()

  if not map or IsInInstance() then
    target = nil
    return
  end

  local best, costs, now, nowCosts

  for _, one in ipairs(Nodes.Around(map, north, west, FAR, MANY)) do
    local id = one.place.id or ""

    if one.status ~= "gone" and (skipped[id] or 0) < GetTime() then
      local this = Costs(one)

      if picked == id or target and target.place.id == id then
        now, nowCosts = one, picked == id and -1 or this
      end

      if not best or this < costs then
        best, costs = one, this
      end
    end
  end

  -- the one that you're on your way to stays, as long as nothing much better comes up
  if now and (nowCosts < 0 or nowCosts - BETTER <= costs) then
    best = now
  end

  if best and (not target or target.place.id ~= best.place.id) then
    since = nil

    if target and BN.opt.sound then
      PlaySound("igMiniMapOpen")
    end
  end

  target = best

  if target and target.yards <= THERE then
    since = since or GetTime()

    if GetTime() - since > LOOKS and not UnitCastingInfo("player") and not UnitAffectingCombat("player") then
      skipped[target.place.id] = GetTime() + REST
      picked, since = nil, nil
      Trip.Think()
    end
  else
    since = nil
  end
end

-- you've just gathered one, wherever it was
function Trip.Got()
  if on then
    found = found + 1
    BN.Cheer()
    Trip.Think()
    BN.Changed()
  end
end

-- place: the one to begin with, or nil for the nearest
function Trip.Begin(place)
  if BN.Switch.Blocks("farm", function() Trip.Begin(place) end) then
    return
  end

  on, target, since, found = true, nil, nil, 0
  picked = place and place.id or nil

  if picked then
    skipped[picked] = nil
  end

  BN.SetMode("nodes")
  Trip.Think()
  BN.Changed()
end

function Trip.End()
  on, target, picked = false, nil, nil
end

function Trip.Next()
  if target then
    skipped[target.place.id] = GetTime() + REST
    picked = nil
  end

  Trip.Think()
  BN.Changed()
end

function Trip.Show()
  if not on then
    return nil
  end

  local view = { title = "Herbs, ore, chests", sign = "Head", other = { "Stop", function() BN.SetMode(nil) end, "Moophisto is free again." } }

  if IsInInstance() then
    view.line = "in dungeons they're on the map over the screen"
    return view
  elseif not target then
    view.line = "nothing around here that you want to see"
    view.button = { "What's shown", function() BN.OpenPage("nodes") end, "Pick what you want to gather." }
    return view
  end

  local place = target.place

  view.title = Nodes.Names(place)
  view.line = Nodes.Says(place, target.status, target.number)
  view.note = found > 0 and BN.Speak("%s so far", BN.Plural(found, "node")) or nil
  view.target = { map = place.map, x = place.north, y = place.west, reach = 6 }
  view.button = { "Next one", Trip.Next, "This place is left out for ten minutes." }

  return view
end

-- The world map

local DOTS = 420                        -- so many at most
local CLOSE = 7                         -- the mouse is on one from so many dots away
local AHEAD = 300                       -- so much is done in one picture: a new dot counts 10, one that stays 3, a place that's looked at 2
local holder
local dots, list, listFor = {}, {}, nil
local drawnFor                          -- the zone and the size that the dots stand for
local work, workFor                     -- what's being drawn right now, a bit with each picture
local spent, due = 0, false
local ahead = AHEAD                     -- with fewer pictures a second it's more in each, or the dots would take too long

local function Shows()
  local zone = BN.opt.nodemap and BN.Does("nodemap") and BN.Does("nodes") and WorldMapButton:IsVisible() and BN.ZoneOnMap() or nil

  return zone and zone.key ~= "Dalaran" and zone or nil
end

local function Pause(cost)
  spent = spent + cost

  if spent >= ahead then
    spent = 0
    coroutine.yield()
  end
end

-- one dot, and nothing that it already shows. true if there was something to draw.
local function Dot(index, zone, one, wide, high)
  local dot = dots[index]

  if not dot then
    dot = { round = holder:CreateTexture(nil, "ARTWORK") }
    dot.round:SetTexture(BN.ART .. "Dot")
    dots[index] = dot
  end

  local status, number = Nodes.Status(one)
  local kind = Nodes.What(one)
  local there = status == "there"
  local new = not dot.on

  if dot.one ~= one or dot.wide ~= wide or dot.high ~= high then
    local px, py = BN.Percent(zone, one.north, one.west)

    dot.one, dot.wide, dot.high = one, wide, high
    dot.x, dot.y = px / 100 * wide, py / 100 * high
    dot.status, new = nil, true
    dot.round:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", dot.x, -dot.y)
  end

  dot.place = one

  if dot.status ~= status or dot.kind ~= kind then
    local tint = Nodes.TINT[Nodes.Kind(kind)[1]]
    local size = there and 16 or 6

    dot.status, dot.kind, new = status, kind, true
    dot.round:SetWidth(size)
    dot.round:SetHeight(size)

    if status == "gone" then
      dot.round:SetVertexColor(0.5, 0.48, 0.5, 0.9)
    else
      dot.round:SetVertexColor(tint[1], tint[2], tint[3], there and 1 or 0.55 + min(100, number) / 250)
    end

    if there then
      dot.pic = dot.pic or UI.Icon(holder, 0, 0, 11, "OVERLAY")
      dot.pic:SetTexture(Nodes.Icon(kind))
      dot.pic:ClearAllPoints()
      dot.pic:SetPoint("CENTER", dot.round)
    end

    if dot.pic then
      UI.Show(dot.pic, there)
    end
  end

  if not dot.on then
    dot.on = true
    dot.round:Show()

    if dot.pic then
      UI.Show(dot.pic, there)
    end
  end

  return new
end

local function Dots(zone, now, place, wide, high)
  if now ~= listFor then
    local fresh = Nodes.InZone(zone, DOTS, Pause)

    listFor, list = now, fresh
  end

  for index, one in ipairs(list) do
    Pause(Dot(index, zone, one, wide, high) and 10 or 3)
  end

  for index = #list + 1, #dots do
    local dot = dots[index]

    dot.place = nil

    if dot.on then
      dot.on = false
      dot.round:Hide()

      if dot.pic then
        dot.pic:Hide()
      end

      Pause(3)
    end
  end

  drawnFor = place
  UI.Show(holder, #list > 0)
end

local function GoOn(elapsed)
  if not work then
    return
  end

  ahead = AHEAD * max(1, min(3, elapsed * 60))

  local mine = work
  local ok, problem = coroutine.resume(mine)

  if not ok or coroutine.status(mine) == "dead" then
    work, workFor = nil, nil
  end

  if not ok then
    geterrorhandler()(problem)
  end
end

-- Hundreds of dots in one picture are a stop that everybody feels when the map opens. So they're drawn a bit at a time and come into sight together, a moment after the map.
local function Draw()
  due = false

  local zone = Shows()

  if not zone then
    work, workFor, drawnFor = nil, nil, nil

    for _, dot in ipairs(dots) do
      dot.place = nil
    end

    if holder then
      holder:Hide()
    end

    return
  end

  if not holder then
    holder = CreateFrame("Frame", nil, WorldMapButton)
    holder:SetAllPoints(WorldMapDetailFrame)
    holder:SetFrameLevel(WorldMapButton:GetFrameLevel() + 3)
    holder:Hide()
    holder:SetScript("OnUpdate", function(self, elapsed)
      self.since = (self.since or 0) + elapsed

      if self.since > 0.1 then
        self.since = 0
        BN.Safe(Trip.Point)
      end
    end)
  end

  local wide, high = WorldMapDetailFrame:GetWidth(), WorldMapDetailFrame:GetHeight()
  local now = table.concat({ zone.id, Nodes.Turn(), tostring(BN.opt.nodeherb), tostring(BN.opt.nodeore), tostring(BN.opt.nodepool), tostring(BN.opt.nodechest), tostring(BN.opt.nodemine) }, " ")
  local place = table.concat({ zone.id, wide, high }, " ")

  -- what stood there for another zone goes at once
  if drawnFor ~= place then
    drawnFor = nil
    holder:Hide()
  end

  if not work or workFor ~= now .. place then
    spent, workFor = 0, now .. place
    work = coroutine.create(function() Dots(zone, now, place, wide, high) end)
  end
end

-- what the mouse is on, in the map's own tooltip
function Trip.Point()
  local x, y = GetCursorPosition()
  local scale = holder:GetEffectiveScale()
  local left, top = holder:GetLeft(), holder:GetTop()
  local best, far

  if left and not WorldMapTooltip.asks then
    x, y = x / scale - left, top - y / scale

    for _, dot in ipairs(dots) do
      if dot.place then
        local yards = (dot.x - x) ^ 2 + (dot.y - y) ^ 2

        if yards < CLOSE ^ 2 and (not best or yards < far) then
          best, far = dot, yards
        end
      end
    end
  end

  if best and (holder.tip or not WorldMapTooltip:IsShown()) then
    if holder.tip ~= best.place then
      holder.tip = best.place
      WorldMapTooltip:SetOwner(holder, "ANCHOR_CURSOR")
      WorldMapTooltip:SetText(Nodes.Names(best.place), 1, 0.82, 0.4)
      WorldMapTooltip:AddLine(Nodes.Says(best.place, Nodes.Status(best.place)), 1, 1, 1, 1)
      WorldMapTooltip:Show()
    end
  elseif holder.tip then
    holder.tip = nil
    WorldMapTooltip:Hide()
  end
end

-- The game says several times in a row that the map has changed, above all when it opens. Once is enough, and not at all if the dots stand for that map already.
local function Changed()
  due = true
end

-- for tests
function Trip.Dots()
  return list, dots
end

Trip.Draw = Draw

BN.On("WORLD_MAP_UPDATE", Changed)
BN.Start(function()
  BN.Every(1, function() Trip.Think() end)
  BN.Every(2, function()
    if WorldMapButton and WorldMapButton:IsVisible() then
      Draw()
    end
  end)

  if WorldMapButton then
    WorldMapButton:HookScript("OnShow", Changed)
    -- it only runs while the map is open
    CreateFrame("Frame", nil, WorldMapButton):SetScript("OnUpdate", function(_, elapsed)
      if due then
        BN.Safe(Draw)
      elseif work then
        BN.Safe(GoOn, elapsed)
      end
    end)
  end
end)
