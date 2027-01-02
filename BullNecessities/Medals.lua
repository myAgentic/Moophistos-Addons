-- Moo's Medals: the achievements that make every ash worth more, for good and for all of your characters. Which ones do that, and how much each of them brings, stands in Ebonhold's own addon. What's
-- done and how far the others are the game says itself. The page is in PageMedals.lua. The small list for the screen is in here, and so is the popup for a new one.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local Skin = MooSkin
local floor, max, min = math.floor, math.max, math.min
local format, find, lower, match = string.format, string.find, string.lower, string.match

local FRESH, LONG = 8, 60               -- seconds that a look at everything is good for, and for the small list, which looks at its own ones more often
local MONEY = 32                        -- how the game marks a number that's in copper
local MANY, CLOSE = 8, 5                -- so many fit on the small list, and so many of the closest ones when you haven't picked any
local WIDE, HIGH = 232, 36              -- how wide the small list is, and how high one of its lines
local PAUSE = 2                         -- seconds between two looks of the small list

local Medals = {}

BN.Medals = Medals

local all, known = {}, {}               -- all of them, and by their number
local lookedAt = -99
local stale = true                      -- there's a new one since the last look
local small

-- Who helps with which: from this number to that one, and the page of this addon or of the Tradesman Panel
local HELP = {
  { 30000, 30047, "level" }, { 30654, 30675, "level" }, { 30676, 30679, "routes" }, { 30846, 30848, "routes" }, { 30406, 30419, "ash" }, { 30542, 30542, nil, "artisan" },
  { 30815, 30818, "farm" }, { 30843, 30845, "farm" }, { 30339, 30365, "raids" }, { 30555, 30577, "raids" }, { 30684, 30702, "raids" }, { 30790, 30790, "raids" },
  { 30438, 30447, "moomog" }, { 30543, 30544, "moomog" }, { 30707, 30707, "moomog" }, { 30456, 30463, "stable" }, { 30708, 30711, "stable" }, { 30597, 30597, "stable" },
  { 30578, 30596, nil, "artisan" }, { 30819, 30842, nil, "crafts" }, { 30849, 30851, nil, "piggy" },
}

local function Store()
  return BN.Under(BN.db, "medals")
end

-- The uppermost of its headings in the game's own window: "Torment", "Prestige"
local function Group(id)
  local ok, category = pcall(GetAchievementCategory, id)
  local name

  category = ok and tonumber(category) or nil

  for _ = 1, 6 do
    if not category or category < 0 then
      break
    end

    local fine, title, parent = pcall(GetCategoryInfo, category)

    if not fine or not title then
      break
    end

    name, category = title, tonumber(parent)
  end

  return name or "Other"
end

-- What never changes about them. Nothing until Ebonhold's addon and the game have told it.
local function Read()
  local service = _G.AchievementBonusService
  local data = type(service) == "table" and type(service.data) == "table" and service.data or {}

  for id, factor in pairs(data) do
    local gain = floor(((tonumber(factor) or 1) - 1) * 100 + 0.5)

    if type(id) == "number" and gain > 0 and not known[id] then
      local ok, _, name, _, _, _, _, _, text, _, icon = pcall(GetAchievementInfo, id)

      if ok and name and name ~= "" then
        local group = Group(id)
        local one = { id = id, name = name, text = type(text) == "string" and text or "", icon = icon and icon ~= "" and icon or "Interface\\Icons\\INV_Misc_QuestionMark", gain = gain, group = group,
          -- those of the old realm: nobody can do them any more
          old = find(lower(name .. " " .. group), "legacy", 1, true) ~= nil }

        one.key = lower(name .. " " .. one.text .. " " .. group)
        all[#all + 1], known[id] = one, one
      end
    end
  end
end

-- one of its parts: { text, done, have, need, gold = it counts gold }
local function Part(id, index)
  local ok, text, _, done, have, need, _, flags = pcall(GetAchievementCriteriaInfo, id, index)

  if ok and (text or need) then
    local gold = floor((tonumber(flags) or 0) / MONEY) % 2 == 1
    local unit = gold and 10000 or 1

    return { text = type(text) == "string" and text or "", done = done and true or false, have = floor((tonumber(have) or 0) / unit), need = floor((tonumber(need) or 0) / unit), gold = gold }
  end
end

function Medals.Parts(one)
  local ok, count = pcall(GetAchievementNumCriteria, one.id)
  local list = {}

  for index = 1, ok and tonumber(count) or 0 do
    list[#list + 1] = Part(one.id, index)
  end

  -- what's missing comes first
  local open = {}

  for _, done in ipairs({ false, true }) do
    for _, part in ipairs(list) do
      open[#open + 1] = part.done == done and part or nil
    end
  end

  return open
end

-- how it stands with one of them right now
local function Look(one)
  local ok, _, _, _, done, month, day, year = pcall(GetAchievementInfo, one.id)

  one.done, one.have, one.need, one.gold = ok and done and true or false, nil, nil, nil
  one.at = one.done and tonumber(month) and tonumber(day) and tonumber(year) and month > 0 and format("%d/%d/%02d", month, day, year) or nil

  if one.done then
    one.far = 1

    return
  end

  local fine, count = pcall(GetAchievementNumCriteria, one.id)

  count = fine and tonumber(count) or 0

  if count == 1 then
    local part = Part(one.id, 1)

    if part and part.need > 1 then
      one.have, one.need, one.gold = min(part.have, part.need), part.need, part.gold
    end
  elseif count > 1 then
    one.have, one.need = 0, count

    for index = 1, count do
      local part = Part(one.id, index)

      one.have = one.have + (part and part.done and 1 or 0)
    end
  end

  one.far = one.need and one.have / one.need or 0
end

-- All of them, with how far they are. age: so many seconds old it may be.
function Medals.All(age)
  if not all[1] or stale or GetTime() - lookedAt > (age or FRESH) then
    Read()
    lookedAt, stale = GetTime(), false

    for _, one in ipairs(all) do
      Look(one)
    end
  end

  return all
end

function Medals.One(id)
  -- somebody can ask for one before the page has been open
  if not known[id] then
    Read()
  end

  return known[id]
end

-- { got = percent that they bring already, most = with all of those that one can still do, done, count = how many }
function Medals.Sum(group)
  local sum = { got = 0, most = 0, done = 0, count = 0 }

  for _, one in ipairs(Medals.All()) do
    if (one.done or not one.old) and (not group or one.group == group) then
      sum.most, sum.count = sum.most + one.gain, sum.count + 1

      if one.done then
        sum.got, sum.done = sum.got + one.gain, sum.done + 1
      end
    end
  end

  return sum
end

-- what the server gives you on top of all ashes, in percent: the achievements and Endless Harvest together. nil when it hasn't said it.
function Medals.Server()
  local factor = tonumber(BN.Run().soulPointsMultiplier)

  return factor and floor(factor * 100 + 0.5)
end

-- the headings, in the order of what's missing: { name, missing = percent }
function Medals.Groups()
  local list, by = {}, {}

  for _, one in ipairs(Medals.All()) do
    if one.done or not one.old then
      local group = by[one.group]

      if not group then
        group = { name = one.group, missing = 0 }
        by[one.group], list[#list + 1] = group, group
      end

      group.missing = group.missing + (one.done and 0 or one.gain)
    end
  end

  table.sort(list, function(a, b)
    if a.missing ~= b.missing then
      return a.missing > b.missing
    end

    return a.name < b.name
  end)

  return list
end

local SORTS = {
  close = function(a, b)
    if a.far ~= b.far then
      return a.far > b.far
    elseif a.gain ~= b.gain then
      return a.gain > b.gain
    end
  end,
  most = function(a, b)
    if a.gain ~= b.gain then
      return a.gain > b.gain
    elseif a.far ~= b.far then
      return a.far > b.far
    end
  end,
}

-- which: "missing", "done" or "all". group: only below this heading. sort: "close", "most" or "name". words: what's looked for. age: see Medals.All
function Medals.Find(which, group, sort, words, age)
  local list = {}

  words = lower(words or "")

  for _, one in ipairs(Medals.All(age)) do
    if (one.done or not one.old) and (which == "all" or (which == "done") == one.done) and (not group or one.group == group) then
      local fits = true

      for word in string.gmatch(words, "%S+") do
        fits = fits and find(one.key, word, 1, true) ~= nil
      end

      list[#list + 1] = fits and one or nil
    end
  end

  table.sort(list, function(a, b)
    if a.done ~= b.done then
      return b.done
    end

    local before = SORTS[sort] and SORTS[sort](a, b)

    if before ~= nil then
      return before
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  return list
end

-- "340 of 500", or nothing when there's nothing to count. row: as short as it gets, "340/500"
function Medals.Far(one, row)
  local unit, Say = one.gold and "g" or "", one.need and one.need < 1000000 and BN.Number or BN.Short

  return one.need and one.need > 1 and not one.done and (row and Say(one.have) .. unit .. "/" .. Say(one.need) .. unit or BN.Speak("%s of %s", Say(one.have) .. unit, Say(one.need) .. unit)) or ""
end

-- The way to it: { words, tip, run }, or nil when nobody here helps with it
function Medals.Help(one)
  local spot

  if one.done then
    return nil
  end

  for _, slayer in ipairs(BN.Summit and BN.Summit.SLAYERS or {}) do
    spot = spot or slayer.id == one.id and slayer.zone and BN.Summit.Spot(slayer) or nil
  end

  if spot then
    return { "Lead me there", "Moophisto points the way to a place where many of them stand close together.", function()
      BN.Lead.Begin(spot, one.name)
      BN.CloseWindow()
    end }
  end

  local around = one.id == BN.Circle.id and BN.Circle.Way()

  if around then
    return around
  end

  for _, help in ipairs(HELP) do
    if one.id >= help[1] and one.id <= help[2] then
      if help[4] and BN.PanelState() ~= nil then
        return { "Help me with it", "Opens the page that helps with it.", function() BN.OpenPanel(help[4]) end }
      elseif help[3] and BN.HasPage(help[3]) and BN.Switch.May(help[3]) then
        return { "Help me with it", "Opens the page that helps with it.", function() BN.OpenPage(help[3]) end }
      end
    end
  end
end

-- the game's own window, with this one
function Medals.Theirs(one)
  if type(_G.AchievementFrame_LoadUI) == "function" then
    BN.Call(_G.AchievementFrame_LoadUI)
    BN.Call(_G.AchievementFrame_SelectAchievement, one.id)
  end
end

-- Those on the small list. They count for the whole account, like the bonus.
function Medals.Pinned(one)
  return BN.Under(Store(), "pins")[one.id] ~= nil
end

function Medals.Pin(one)
  local pins, count, last = BN.Under(Store(), "pins"), 0, 0

  if pins[one.id] then
    pins[one.id] = nil
    BN.Changed()

    return
  end

  for _, place in pairs(pins) do
    count, last = count + 1, max(last, place)
  end

  if count >= MANY then
    BN.Say("The small list is full: %d of them fit. Take one off first.", MANY)

    return
  end

  pins[one.id] = last + 1

  -- who marks one wants to see it
  if not BN.opt.medallist then
    BN.opt.medallist = true
  end

  BN.Changed()
end

-- What the small list shows: those that you've marked, in the order of that, or else the ones that are closest
function Medals.Small()
  local pins, list = BN.Under(Store(), "pins"), {}

  Medals.All(LONG)

  for id in pairs(pins) do
    list[#list + 1] = known[id]
  end

  if list[1] then
    table.sort(list, function(a, b) return pins[a.id] < pins[b.id] or pins[a.id] == pins[b.id] and a.id < b.id end)
  else
    for index, one in ipairs(Medals.Find("missing", nil, "close", nil, LONG)) do
      list[#list + 1] = index <= CLOSE and one or nil
    end
  end

  for _, one in ipairs(list) do
    Look(one)
  end

  return list, next(pins) ~= nil
end

-- the tooltip of one of them
function Medals.Tip(owner, one, more)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(one.name, 1, 0.83, 0.45)
  GameTooltip:AddLine(one.text, 1, 1, 1, 1)
  GameTooltip:AddLine(BN.Speak("+%d%% Soul Ashes from everything, permanently and for all of your characters.", one.gain), 0.6, 0.9, 0.62, 1)

  local parts, open = Medals.Parts(one), 0

  if #parts > 1 and not one.done then
    GameTooltip:AddLine(" ")

    for _, part in ipairs(parts) do
      if not part.done then
        open = open + 1

        if open <= 8 then
          GameTooltip:AddLine(part.need > 1 and format("%s: %s", part.text, Medals.Far(part)) or part.text, 0.85, 0.8, 0.88)
        end
      end
    end

    if open > 8 then
      GameTooltip:AddLine(BN.Speak("and %d more", open - 8), 0.6, 0.55, 0.62)
    end
  end

  if more then
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(BN.Tongue(more), 0.5, 0.85, 0.58, 1)
  end

  GameTooltip:Show()
end

-- the thin line that says how far one is
Medals.Strip = UI.Thin

-- The small list for the screen

local function Row(index)
  local row = CreateFrame("Button", nil, small)

  row:SetPoint("TOPLEFT", 1, -28 - (index - 1) * HIGH)
  row:SetWidth(WIDE - 2)
  row:SetHeight(HIGH)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row.icon = UI.Icon(row, 8, -5, 24)
  row.name = UI.Line(row, "GameFontHighlightSmall", 40, -4, WIDE - 88)
  row.gain = UI.Line(row, "GameFontHighlightSmall", WIDE - 48, -4, 36, "RIGHT")
  row.bar = UI.Thin(row, 40, -23, 72)
  row.far = UI.Line(row, "GameFontHighlightSmall", 118, -19, WIDE - 130, "RIGHT")
  row.tick = UI.Art(row, "Tick", 40, -19, 11, 11, "OVERLAY")
  Skin.Ink(row.far, "soft")
  UI.Row(row, "HIGHLIGHT", HIGH, "veil")
  row:SetScript("OnEnter", function(self) Medals.Tip(self, self.one, small.marked and "Click: opens Moo's Medals. Right-click: off the list." or "Click: opens Moo's Medals.") end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", function(self, button)
    if button == "RightButton" and small.marked then
      GameTooltip:Hide()
      Medals.Pin(self.one)
    else
      BN.OpenPage("medals", self.one.id)
    end
  end)

  return row
end

local function Build()
  small = Skin.Night(CreateFrame("Frame", "BullNecessitiesMedals", UIParent))
  small:SetWidth(WIDE)
  small:SetHeight(34 + HIGH)
  small:SetFrameStrata("MEDIUM")
  UI.Sizable(small, "medals", false)
  UI.Place(small, "medals", 305, -70)
  UI.Drag(small, "medals")
  Skin.Fill(UI.Soft(small, nil, 8), "ground", 0.88)
  UI.Edge(small, 0.5)
  small.title = UI.Line(small, "GameFontNormalSmall", 9, -9, WIDE - 38)
  Skin.Ink(small.title, "soft")
  small.rows = {}

  local cross = UI.Button(small, "x", WIDE - 24, -6, 18, function() Medals.Show(false) end, "quiet", 18)

  UI.Tip(cross, "Close", "/bull medals list brings it back, and so does the tick on the page Moo's Medals.")
end

function Medals.Show(on)
  BN.opt.medallist = on and true or false
  BN.Changed()
end

function Medals.Frame()
  return small and small:IsShown() and small or nil
end

local drawnAt = -99

local function Draw(now)
  local on = BN.opt.medallist and BN.Switch.On("medals")

  if on and not small then
    Build()
  end

  if not small then
    return
  end

  UI.Show(small, on)

  if not on or not now and GetTime() - drawnAt < PAUSE then
    return
  end

  drawnAt = GetTime()

  local list, marked = Medals.Small()

  small.marked = marked
  small.title:SetText(marked and "Permanent ash bonus" or "Closest ones for more ashes")
  small:SetHeight(34 + max(1, #list) * HIGH)

  for index = 1, max(#list, #small.rows) do
    local one = list[index]

    if one and not small.rows[index] then
      small.rows[index] = Row(index)
    end

    local row = small.rows[index]

    UI.Show(row, one)

    if one then
      row.one = one
      row.icon:SetTexture(one.icon)
      BN.Verbatim(row.name, one.name)
      row.gain:SetText(format("+%d%%", one.gain))
      UI.Show(row.bar, one.need and not one.done)
      UI.Show(row.tick, one.done)
      row.bar:Set(one.far)
      row.far:SetText(one.done and BN.Tongue("done") or Medals.Far(one, true))
    end
  end
end

-- A new one: the small popup says so, and it comes off the small list
BN.On("ACHIEVEMENT_EARNED", function(id)
  stale = true

  if not BN.db then
    return
  end

  BN.Safe(function()
    local one = Medals.All() and known[tonumber(id) or 0]

    if one and BN.Switch.On("medals") then
      local sum = Medals.Sum()

      BN.Under(Store(), "pins")[one.id] = nil

      if BN.opt.medalpop then
        BN.Got.Show({ icon = one.icon, name = one.name, quality = 4, what = BN.Speak("+%d%% Soul Ashes, permanently", one.gain), have = 1, most = 1, done = sum.got, want = max(1, sum.most),
          all = format("%d%%", sum.got), medal = one })
        BN.Cheer()
      end

      BN.Changed()
    end
  end)
end)

BN.Start(function()
  BN.View(function() Draw(true) end)
  BN.Every(PAUSE, function() Draw() end)
end)
