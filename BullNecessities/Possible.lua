-- What the dungeon finder can give you right now. While it looks for one certain dungeon a small window beside the pointer has the list: every dungeon that can come up at your level, the one that you want in gold, and
-- how many tries that takes on average. When yours can't come up at all it says so, before somebody has tried 30 times. A player's wish.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, max = math.ceil, math.max
local format = string.format

local DUNGEON, HEROIC = 1, 5            -- kinds of the finder
local ROWS, HIGH, WIDE = 11, 14, 196    -- lines in one column, how high a line is, and how wide a column

local Possible = {}

BN.Possible = Possible

-- the random dungeon that gets joined: Ebonhold's own version of the finder takes the best one for your level
local function Random()
  local picked = type(LFDQueueFrame) == "table" and tonumber(LFDQueueFrame.type) or nil
  local best = GetRandomDungeonBestChoice and tonumber((BN.Call(GetRandomDungeonBestChoice))) or nil

  return best and best > 0 and best or picked
end

-- is this one of the finder's list the dungeon that you want? In a game that runs in another language only the parts of a dungeon have a number that's known.
local function Is(id, name, dungeon)
  if dungeon.wing then
    return dungeon.number == id
  end

  local one = BN.Dungeon(nil, name)

  return one ~= nil and one.id == dungeon.id
end

-- Every dungeon that can come up now: { { id, name, wanted }, ... }, sorted by name, how many of them are the wanted one, and whether the finder has that one at all. At 59 the random dungeon is one of Outland,
-- and Stratholme is none of those, so "at all" means at any level. The fourth one: the server has answered. nil when the game doesn't say.
function Possible.List(dungeon)
  if not (GetLFDChoiceOrder and GetLFDChoiceLockedState and GetLFGDungeonInfo) then
    return nil
  end

  local order, locked = BN.Call(GetLFDChoiceOrder, {}), BN.Call(GetLFDChoiceLockedState, {})
  local random = Random()

  if type(order) ~= "table" or type(locked) ~= "table" or not random then
    return nil
  end

  -- without an answer from the server nothing is locked for it, and then only the levels count
  local answered, level = next(locked) ~= nil, UnitLevel("player")
  local _, _, _, _, _, _, _, age, group, _, hard = GetLFGDungeonInfo(random)
  local list, wanted, known = {}, 0, false

  for _, id in ipairs(order) do
    -- the numbers below 0 are headlines
    local name, kind, low, high, _, _, _, from, of, _, difficulty = GetLFGDungeonInfo(max(id, 0))
    local fits = id > 0 and name and (kind == DUNGEON or kind == HEROIC) and ((group or 0) ~= 0 and of == group or (group or 0) == 0 and from == age and (difficulty or 0) == (hard or 0))

    local mine = id > 0 and name and (kind == DUNGEON or kind == HEROIC) and dungeon and dungeon.id and Is(id, name, dungeon) or false

    known = known or mine

    if fits then
      if answered and not locked[id] or not answered and level >= (low or 0) and level <= ((high or 0) > 0 and high or 80) then
        list[#list + 1], wanted = { id = id, name = name, wanted = mine }, wanted + (mine and 1 or 0)
      end
    end
  end

  table.sort(list, function(a, b)
    if a.wanted ~= b.wanted then
      return a.wanted
    end

    return a.name < b.name
  end)

  return list, wanted, known, answered
end

local nevers = setmetatable({}, { __mode = "k" }) -- a dungeon -> { when, never }

-- Does the server say that this one can't come up at your level? Only when it's sure: the finder has the dungeon, and others can come up.
function Possible.Never(dungeon)
  local one = nevers[dungeon]

  if not one or GetTime() - one[1] > 2 or one[3] ~= UnitLevel("player") then
    local list, wanted, known, answered = Possible.List(dungeon)

    one = { GetTime(), list and list[1] and known and answered and wanted == 0 or false, UnitLevel("player") }
    nevers[dungeon] = one
  end

  return one[2]
end

-- what it says below the list, and whether that's bad news
function Possible.Words(list, wanted, known, dungeon)
  if wanted > 0 then
    local tries = ceil(#list / wanted)

    return tries == 1 and "It's the only one, so the first try is the right one." or format("One of these comes up at random, so about %d tries on average.", tries)
  elseif known then
    return BN.Speak("%s can't come up at level %d.", BN.ShortName(dungeon), UnitLevel("player")) .. " " .. BN.Tongue(BN.NotAtLevel(dungeon) or "Your level is too low or too high for it."), true
  end

  return "One of these comes up at random."
end

-- The window

local window

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesPossible", UIParent)
  window:SetFrameStrata("MEDIUM")
  window:EnableMouse(true)
  window:SetClampedToScreen(true)
  UI.Fill(window, 0.075, 0.057, 0.1, 0.88)
  UI.Edge(window, 0.55)
  window.title = UI.Line(window, "GameFontHighlight", 10, -7, WIDE - 40)
  window.title:SetTextColor(0.98, 0.94, 0.86)
  window.rows = {}
  window.words = UI.Label(window, "GameFontHighlightSmall", 10, -30, WIDE - 20)
  window.walk = UI.Button(window, "Walk in", 10, -30, 100, function()
    local dungeon = BN.Finder.Goal()

    if dungeon then
      BN.Level.Walk(dungeon)
    end
  end, "main", 19)
  UI.Tip(window.walk, "Walk in", "Stops looking, and Moophisto shows the way to its entrance instead.")
  window.off = CreateFrame("Button", nil, window)
  window.off:SetPoint("TOPRIGHT", -2, -2)
  window.off:SetWidth(14)
  window.off:SetHeight(14)
  window.off.sign = UI.Art(window.off, "Minus", 0, 0, 14)
  window.off.sign:SetVertexColor(0.7, 0.62, 0.7)
  window.off:SetScript("OnClick", function()
    GameTooltip:Hide()
    BN.opt.possible = false
    BN.Say("The list of possible dungeons is closed. Settings has a tick for it, under Moovelong.")
    BN.Changed()
  end)
  UI.Tip(window.off, "Close it", "It doesn't come up any more while the finder looks. Settings has a tick for it.")
  window:Hide()
end

local function Row(index)
  local row = window.rows[index]

  if not row then
    row = UI.Line(window, "GameFontHighlightSmall", 10, -26, WIDE - 16)
    window.rows[index] = row
  end

  return row
end

-- at the right of the pointer, or at its left when there's no room
local function Place(wide)
  local strip = _G.BullNecessitiesPointer
  local shown = strip and strip:IsVisible()
  local right = shown and strip:GetRight()

  window:ClearAllPoints()

  if not shown then
    window:SetPoint("TOP", UIParent, "TOP", 0, -190)
  elseif right and right * strip:GetEffectiveScale() + wide * window:GetEffectiveScale() + 8 > UIParent:GetRight() * UIParent:GetEffectiveScale() then
    -- his figure stands out at the left
    window:SetPoint("TOPRIGHT", strip, "TOPLEFT", -34, 0)
  else
    window:SetPoint("TOPLEFT", strip, "TOPRIGHT", 6, 0)
  end
end

function Possible.Refresh()
  local dungeon = BN.opt.possible and BN.Finder.On() and not IsInInstance() and BN.Finder.Goal() or nil
  local list, wanted, known

  if dungeon and dungeon.id then
    list, wanted, known = Possible.List(dungeon)
  end

  if not list or #list == 0 and not known then
    if window then
      window:Hide()
    end

    return
  elseif not window then
    Build()
  end

  local columns = #list > ROWS and 2 or 1
  local lines = ceil(#list / columns)
  local words, bad = Possible.Words(list, wanted, known, dungeon)

  window.title:SetText(BN.Speak("Can come up at level %d", UnitLevel("player")))

  for index, one in ipairs(list) do
    local row, column = Row(index), index > lines and 1 or 0

    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 10 + column * WIDE, -26 - (index - 1 - column * lines) * HIGH)
    BN.Verbatim(row, (one.wanted and UI.GOLD or "|cffd8cfc8") .. one.name .. "|r")
    row:Show()
  end

  for index = #list + 1, #window.rows do
    window.rows[index]:Hide()
  end

  local low = -30 - lines * HIGH

  window.words:ClearAllPoints()
  window.words:SetPoint("TOPLEFT", 10, low)
  window.words:SetWidth(columns * WIDE - 20)
  window.words:SetText((bad and "|cffff9050" or "|cffb8aeb4") .. BN.Tongue(words) .. "|r")
  low = low - max(12, window.words:GetHeight() or 12) - 8
  UI.Show(window.walk, bad)

  if bad then
    window.walk:ClearAllPoints()
    window.walk:SetPoint("TOPLEFT", 10, low + 2)
    low = low - 24
  end

  window:SetWidth(columns * WIDE)
  window:SetHeight(-low)
  Place(columns * WIDE)
  window:Show()
end

BN.Start(function()
  BN.Every(0.5, function() BN.Safe(Possible.Refresh) end)
end)
