-- The Circle of the Remnant: nine artisans who make Ebonhold's Tormented things, one for each profession that can. Finding all of them makes every ash worth more. They stand in Dalaran, each beside the trainer of
-- that profession (from Ebonhold's player guide, like the places in the Tradesman Panel), so the places here are those of the trainers. Who's still missing is read from the game. This file has the way from one to
-- the next, and their signs on the map of Dalaran. The button for it is on the page Moo's Medals.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local find, lower, match = string.find, string.lower, string.match

local NORTHREND, CITY = 4, "Dalaran"
local REACH = 12                        -- yards: the trainer's place is known, and the artisan stands beside it
local TOWN = 700                        -- yards: closer than that you're in the city, and it's worth asking who's the nearest
local SIZE = 24

-- { the trainer, the house, x, y, icon, how the artisan's line in the achievement is known }
local PLACES = {
  { "Linzy Blackbolt", "The Agronomical Apothecary", 42.6, 32.1, "Trade_Alchemy", { "alchem" } },
  { "Alard Schmied", "Tanks for Everything", 45.3, 27.7, "Trade_BlackSmithing", { "blacksmith" } },
  { "Enchanter Nalthanis", "Simply Enchanting", 39.0, 39.8, "Trade_Engraving", { "enchant" } },
  { "Timofey Oshenko", "Like Clockwork", 38.4, 25.9, "Trade_Engineering", { "engineer" } },
  { "Professor Pallin", "The Scribes' Sacellum", 41.6, 37.2, "INV_Inscription_Tradeskill01", { "scribe", "inscri" } },
  { "Timothy Jones", "Cartier & Co.", 40.7, 35.4, "INV_Misc_Gem_01", { "jewelcraft" } },
  { "Diane Cannings", "Legendary Leathers", 34.7, 28.6, "INV_Misc_ArmorKit_17", { "leatherwork" } },
  { "Charles Worth", "Talismanic Textiles", 36.1, 33.6, "Trade_Tailoring", { "tailor" } },
  { "Katherine Lee", "A Hero's Welcome", 40.6, 64.9, "INV_Misc_Food_15", { "cook", "chef" } },
}

local Circle = { id = 30542 }

BN.Circle = Circle

local passed = {}                       -- those that you've gone past with "Next one"
local settled                           -- the nearest one has been picked from where you are
local pins = {}

-- the place for a line of the achievement, like "Sister Idrielle, Torment Tailor". nil when nobody knows it.
function Circle.Place(text)
  local trade = lower(match(text or "", ",([^,]*)$") or text or "")

  for _, place in ipairs(PLACES) do
    for _, word in ipairs(place[6]) do
      if find(trade, word, 1, true) then
        return place
      end
    end
  end
end

-- "Next to Charles Worth, Talismanic Textiles"
function Circle.Beside(place)
  return BN.Speak("Next to %s, %s", place[1], place[2])
end

-- for the tooltip of its line on the page
function Circle.Hover(text)
  local place = Circle.Place(text)

  return function(tip)
    tip:SetText(text, 1, 0.83, 0.45)
    tip:AddLine(place and Circle.Beside(place) or BN.Tongue("I don't know where this one stands."), 0.85, 0.8, 0.88, 1)

    if place then
      tip:AddLine(BN.Tongue("Click: Moophisto leads you there"), 1, 1, 1)
    end
  end
end

-- Those that are still missing: { text, name, place }, and how many of them nobody has a place for
function Circle.Open()
  local list, lost = {}, 0

  for _, part in ipairs(BN.Medals.Parts(Circle)) do
    if not part.done then
      local place = Circle.Place(part.text)

      if place then
        list[#list + 1] = { text = part.text, name = match(part.text, "^(.-),[^,]*$") or part.text, place = place }
      else
        lost = lost + 1
      end
    end
  end

  return list, lost
end

-- the one that the pointer leads to, as its line in the achievement
function Circle.Now()
  local spot = BN.Lead.Spot()

  return spot and spot.circle or nil
end

local function Spot(one)
  local zone = BN.ZoneNamed(CITY)
  local x, y = BN.World(zone, one.place[3], one.place[4])

  return { map = zone.map, x = x, y = y, zone = zone, reach = REACH, circle = one.text, beside = Circle.Beside(one.place), on = Circle.Next }
end

local function Nearest(list)
  local best, least

  for _, one in ipairs(list) do
    local far = BN.Far(Spot(one)) or 0

    if not passed[one.text] and (not best or far < least) then
      best, least = one, far
    end
  end

  return best, least
end

local function To(one)
  BN.Lead.Begin(Spot(one), one.name)
  BN.Changed()
end

-- On to the nearest one that's still missing. After the last one it begins again with those that were passed.
function Circle.Next()
  local now, list, lost = Circle.Now(), Circle.Open()

  if now then
    passed[now] = true
  end

  local one = Nearest(list)

  if not one and list[1] then
    passed = {}
    one = Nearest(list)
  end

  if one then
    To(one)

    return
  end

  BN.SetMode(nil)

  if lost > 0 then
    BN.Say("I don't know where the others stand. Ask in Dalaran, next to the trainers.")
  end
end

-- the game's map with Dalaran on it. Not in a fight: it's the game's own window.
local function Map()
  if InCombatLockdown() or not WorldMapFrame then
    return
  end

  if not WorldMapFrame:IsShown() then
    ToggleFrame(WorldMapFrame)
  end

  for index = 1, select("#", GetMapZones(NORTHREND)) do
    SetMapZoom(NORTHREND, index)

    if GetMapInfo() == CITY then
      break
    end
  end

  -- below it are the sewers
  if (GetNumDungeonMapLevels() or 0) > 1 then
    SetDungeonMapLevel(1)
  end

  Circle.Pins()
end

-- Shows all that are missing on the map, and leads to one of them: to this one, or to the nearest
function Circle.Go(text)
  local list = Circle.Open()
  local one

  for _, other in ipairs(list) do
    one = other.text == text and other or one
  end

  if text and not one then
    return
  end

  passed, settled = {}, text ~= nil
  one = one or Nearest(list)

  if one then
    To(one)
    BN.CloseWindow()
    Map()
  end
end

-- for the button on the page: nil when there's nobody left that we have a place for
function Circle.Way()
  if Circle.Open()[1] then
    return { "Show me where they are", "Opens the map of Dalaran with everybody who's still missing, and Moophisto leads you from one to the next. A click on a name in the list begins with that one.",
      function() Circle.Go() end }
  end
end

-- Their signs on the map, as long as he leads you around

local function Pin()
  local pin = CreateFrame("Button", nil, WorldMapButton)

  pin:SetWidth(SIZE)
  pin:SetHeight(SIZE)
  pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + 16)
  UI.Fill(pin, 0.95, 0.72, 0.28, 1)
  pin.art = pin:CreateTexture(nil, "ARTWORK")
  pin.art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pin.art:SetPoint("TOPLEFT", 1.5, -1.5)
  pin.art:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
  pin:SetScript("OnClick", function(self)
    settled = true
    To(self.one)
  end)
  pin:SetScript("OnEnter", function(self)
    -- the map lies above the game's normal tooltip
    WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
    WorldMapTooltip:SetText(self.one.text, 1, 0.82, 0.4)
    WorldMapTooltip:AddLine(Circle.Beside(self.one.place), 0.85, 0.8, 0.88)
    WorldMapTooltip:AddLine(BN.Tongue("Click: Moophisto leads you there"), 1, 1, 1)
    WorldMapTooltip:Show()
  end)
  pin:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)

  return pin
end

function Circle.Pins()
  local on = Circle.Now() and WorldMapButton:IsVisible() and GetMapInfo() == CITY and (tonumber(GetCurrentMapDungeonLevel()) or 0) <= 1
  local list = on and Circle.Open() or {}

  for index, one in ipairs(list) do
    local pin = pins[index] or Pin()

    pins[index], pin.one = pin, one
    pin.art:SetTexture("Interface\\Icons\\" .. one.place[5])
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", one.place[3] / 100 * WorldMapDetailFrame:GetWidth(), -one.place[4] / 100 * WorldMapDetailFrame:GetHeight())
    pin:Show()
  end

  for index = #list + 1, #pins do
    pins[index]:Hide()
  end
end

BN.Start(function()
  BN.Every(0.5, function()
    if WorldMapButton and (Circle.Now() and WorldMapButton:IsVisible() or pins[1] and pins[1]:IsShown()) then
      Circle.Pins()
    end
  end)

  -- found: on to the next one. And once you're in the city, the nearest one comes first.
  BN.Every(1, function()
    local now = Circle.Now()

    if not now then
      return
    end

    local list = Circle.Open()
    local open = false

    for _, one in ipairs(list) do
      open = open or one.text == now
    end

    if not open then
      Circle.Next()
    elseif not settled then
      local far = BN.Far(BN.Lead.Spot())

      if far and far < TOWN then
        settled = true

        local one = Nearest(list)

        if one and one.text ~= now then
          To(one)
        end
      end
    end
  end)
end)
