-- The world map stays where you've put it. The game and a few addons ask it every now and then where you are, and can only do that by turning it to your own zone: the game's small zone map (Shift-M) even does it with
-- each picture, as long as you aren't on the map that's shown. So whoever looks for a waystone in another zone was thrown back. Nobody's function is replaced here, it only puts your zone back.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Hold = {}

BN.Hold = Hold

local held                              -- the map that you've picked since you've opened it: { name, continent, zone, area, floor }
local busy = false                      -- are we putting it back right now?

local function Open()
  return WorldMapFrame:IsShown() and WorldMapFrame:GetAlpha() > 0.05
end

local function Now()
  return { GetMapInfo() or "", GetCurrentMapContinent() or 0, GetCurrentMapZone() or 0, GetCurrentMapAreaID() or 0, GetCurrentMapDungeonLevel() or 0 }
end

-- somebody has picked a map: a click on it, its lists, the game's quests, or another addon that shows you a place
local function Picked()
  if not busy and Open() then
    held = Now()
  end
end

local function Back()
  local _, continent, zone, area, floor = unpack(held)

  if continent > 0 then
    SetMapZoom(continent, zone > 0 and zone or nil)
  elseif area > 0 then
    SetMapByID(area - 1)                -- a dungeon: the number that the game tells is one more than the one that it takes
  else
    SetMapZoom(continent)
  end

  if floor > 0 and GetCurrentMapDungeonLevel() ~= floor then
    SetDungeonMapLevel(floor)
  end
end

-- Is it on another map than the one you've picked? Then back to that one.
function Hold.Look()
  if busy or not held or not Open() then
    return
  end

  local now = Now()

  if now[1] == held[1] and now[2] == held[2] and now[3] == held[3] and now[5] == held[5] then
    return
  end

  busy = true

  local ok, problem = pcall(Back)

  busy = false

  if not ok then
    held = nil                          -- rather a map that jumps than one that can't be used
    geterrorhandler()(problem)
  end
end

-- Turns the map for a moment to read something that the game only says of the map that's shown, and then back to where it was. Nobody hears of it: not the game's own map, not other addons, and the zone that you've
-- picked stays. run() gets done in between. For Moo's Map.
function Hold.Quiet(run)
  if busy then
    return false
  end

  local before, list = held, GetFramesRegisteredForEvent and { GetFramesRegisteredForEvent("WORLD_MAP_UPDATE") } or {}

  for _, frame in ipairs(list) do
    frame:UnregisterEvent("WORLD_MAP_UPDATE")
  end

  busy, held = true, Now()

  local ok, problem = pcall(run)
  -- mostly it was your own zone
  local back, other = pcall(function()
    SetMapToCurrentZone()

    local now = Now()

    if now[1] ~= held[1] or now[5] ~= held[5] then
      Back()
    end
  end)

  busy, held = false, before

  for _, frame in ipairs(list) do
    frame:RegisterEvent("WORLD_MAP_UPDATE")
  end

  if not ok or not back then
    geterrorhandler()(not ok and problem or other)
  end

  return ok
end

-- does it stand on a map that you've picked, and you aren't on that one?
function Hold.Held()
  if not held or not Open() then
    return false
  end

  local x, y = GetPlayerMapPosition("player")

  return x == 0 and y == 0
end

-- The small zone map would turn it with each picture, and everybody would draw twice each time. It rests as long as you look at another zone on the big one.
local function Small()
  local small = _G.BattlefieldMinimap

  if not small or Hold.small then
    return
  end

  Hold.small = true

  for _, name in ipairs({ "OnUpdate", "OnEvent" }) do
    local before = small:GetScript(name)

    if before then
      small:SetScript(name, function(self, what, ...)
        if Hold.Held() and (name == "OnUpdate" or what == "ZONE_CHANGED" or what == "ZONE_CHANGED_NEW_AREA") then
          return
        end

        return before(self, what, ...)
      end)
    end
  end
end

BN.On("ADDON_LOADED", Small)
BN.Start(function()
  for _, name in ipairs({ "SetMapZoom", "SetMapByID", "SetDungeonMapLevel", "ZoomOut", "ProcessMapClick" }) do
    if type(_G[name]) == "function" then
      hooksecurefunc(name, Picked)
    end
  end

  hooksecurefunc("SetMapToCurrentZone", Hold.Look)

  -- Whoever has kept the game's function for himself before we came isn't heard above, and neither is the game itself. Then it's back with the next picture, and only from your own zone: every other map is one that
  -- somebody has picked.
  CreateFrame("Frame", nil, WorldMapFrame):SetScript("OnUpdate", function()
    if held and BN.zone and held[1] ~= BN.zone.key and GetMapInfo() == BN.zone.key then
      BN.Safe(Hold.Look)
    end
  end)

  -- it opens on your own zone, and closed it belongs to everybody
  WorldMapFrame:HookScript("OnShow", function() held = nil end)
  WorldMapFrame:HookScript("OnHide", function() held = nil end)
  Small()
end)
