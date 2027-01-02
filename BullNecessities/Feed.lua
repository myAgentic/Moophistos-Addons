-- The combat feed: what does what damage. With floating numbers there are so many dots and procs that nobody can tell where they come from. So here each skill gets one line with its picture and all that it has done within
-- a few seconds, however often it has hit: at the right what you, your pet and your totems do, at the left what hits you and what heals you. Big hits stand out. A player's wish.
--
-- It's off until somebody switches it on, on the page Moo's Meter or with /bull feed. While it's locked, clicks go through it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local band = bit.band
local format = string.format
local max, min = math.max, math.min

local MINE = 0x00000001                 -- the flag of the fight log for you, your pet, totems and whatever else is yours
local STAYS, FADES = 3.2, 0.9           -- seconds without another hit until a line is done, and how long it takes to go
local LONGEST = 6                       -- a dot that never stops begins a new line after so many seconds
local ROW, WIDE = 19, 132               -- how high a line is, and how wide a column
local MOST = { out = 11, got = 9 }      -- so many lines at once
local PACE = 0.1                        -- seconds between two looks
local MELEE, SHOT, FALL = "Interface\\Icons\\Ability_MeleeDamage", "Interface\\Icons\\Ability_Marksmanship", "Interface\\Icons\\Ability_Rogue_FeignDeath"

-- the colors of the schools of magic, by the game's own numbers: physical, holy, fire, nature, frost, shadow, arcane
local SCHOOL = { [1] = { 0.98, 0.93, 0.84 }, [2] = { 1, 0.9, 0.5 }, [4] = { 1, 0.6, 0.3 }, [8] = { 0.55, 0.92, 0.5 }, [16] = { 0.55, 0.85, 1 }, [32] = { 0.78, 0.6, 1 }, [64] = { 1, 0.6, 0.95 } }

local Feed = {}

BN.Feed = Feed

local window, on
local own                               -- the game's number for you
local lines = { out = {}, got = {} }    -- side -> the lines, the newest first: { key, icon, name, sum, hits, crits, heal, color, at, since, done }
local open = { out = {}, got = {} }     -- side -> key -> the line that the next hit of the same skill goes into
local pictures = {}                     -- number of a spell -> its picture
local example                           -- since when it shows made-up numbers

local function Picture(spell)
  if pictures[spell] == nil then
    pictures[spell] = select(3, GetSpellInfo(spell)) or false
  end

  return pictures[spell] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function Hit(side, key, icon, name, amount, crit, heal, school)
  if amount < (BN.opt.feedmin or 0) * 1000 then
    return
  end

  local now = GetTime()
  local line = open[side][key]

  if not line or now - line.at > STAYS or now - line.since > LONGEST then
    line = { key = key, icon = icon, name = name, sum = 0, hits = 0, crits = 0, heal = heal, color = SCHOOL[school or 1] or SCHOOL[1], since = now }
    open[side][key] = line
    table.insert(lines[side], 1, line)

    if #lines[side] > MOST[side] then
      local old = table.remove(lines[side])

      if open[side][old.key] == old then
        open[side][old.key] = nil
      end
    end
  end

  line.sum, line.hits, line.crits, line.at, line.dirty = line.sum + amount, line.hits + 1, line.crits + (crit and 1 or 0), now, true
end

-- what the fight log says: { event = whether it's a heal, and where the numbers stand }
local function Heard(_, event, source, _, flags, dest, _, _, a, b, c, d, e, f, g, h, i, j)
  local mine, me = band(flags or 0, MINE) ~= 0, dest == own

  if not mine and not me then
    return
  end

  local key, icon, name, amount, crit, school, heal

  if event == "SWING_DAMAGE" then
    key, icon, name, amount, school, crit = source == own and "swing" or "pet", MELEE, source == own and "Melee" or "Pet", a, c, g
  elseif event == "ENVIRONMENTAL_DAMAGE" then
    key, icon, name, amount = "world", FALL, "Fall, fire or water", b
  elseif event == "SPELL_HEAL" or event == "SPELL_PERIODIC_HEAL" then
    -- only what has really healed
    key, icon, name, amount, crit, heal = a, Picture(a), b, (d or 0) - (e or 0), g, true
  else
    key, icon, name, amount, school, crit = a, event == "RANGE_DAMAGE" and SHOT or Picture(a), b, d, f, j
  end

  if type(amount) ~= "number" or amount <= 0 then
    return
  end

  -- what you do yourself, and heals of yours only when somebody wants to see them
  if mine and not (heal and (not BN.opt.feedheals or me)) and not (me and not heal) then
    Hit("out", key, icon, name, amount, crit, heal, school)
  end

  if me and (heal or not mine) and BN.opt.feedgot then
    Hit("got", heal and "heal" .. tostring(key) or key, icon, name, amount, crit, heal, school)
  end
end

local EVENTS = { "SWING_DAMAGE", "RANGE_DAMAGE", "SPELL_DAMAGE", "SPELL_PERIODIC_DAMAGE", "SPELL_BUILDING_DAMAGE", "DAMAGE_SHIELD", "DAMAGE_SPLIT", "SPELL_HEAL", "SPELL_PERIODIC_HEAL", "ENVIRONMENTAL_DAMAGE" }

-- The window

local function Row(side, index)
  local rows = window[side]
  local row = rows[index]

  if not row then
    row = CreateFrame("Frame", nil, window)
    row:SetWidth(WIDE)
    row:SetHeight(ROW)
    row.icon = UI.Icon(row, 0, -1, ROW - 3)
    row.text = MooSize.Text(row, "GameFontHighlight")
    row.many = MooSize.Text(row, "GameFontHighlightSmall")
    MooSkin.Ink(row.many, "soft")
    row.icon:ClearAllPoints()

    if side == "out" then
      row.icon:SetPoint("LEFT", 0, 0)
      row.text:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
      row.many:SetPoint("LEFT", row.text, "RIGHT", 5, 0)
    else
      row.icon:SetPoint("RIGHT", 0, 0)
      row.text:SetPoint("RIGHT", row.icon, "LEFT", -5, 0)
      row.many:SetPoint("RIGHT", row.text, "LEFT", -5, 0)
    end

    rows[index] = row
  end

  return row
end

local function Fill(row, line, side)
  local big = line.crits * 2 >= line.hits
  local names = BN.opt.feednames

  row.line, line.dirty = line, nil
  row.icon:SetTexture(line.icon)
  row.text:SetFontObject(MooSize.Font(big and "GameFontNormalLarge" or "GameFontHighlight"))
  row.text:SetText((side == "got" and not line.heal and "-" or line.heal and "+" or "") .. BN.Short(line.sum))

  if line.heal then
    row.text:SetTextColor(0.45, 0.95, 0.5)
  elseif side == "got" then
    row.text:SetTextColor(1, 0.42, 0.36)
  else
    row.text:SetTextColor(line.color[1], line.color[2], line.color[3])
  end

  row.many:SetText((line.hits > 1 and "x" .. line.hits or "") .. (names and (line.hits > 1 and " " or "") .. line.name or ""))
end

local function Draw()
  local now = GetTime()

  for side, list in pairs(lines) do
    for index = #list, 1, -1 do
      local line = list[index]

      if now - line.at > STAYS + FADES then
        table.remove(list, index)

        if open[side][line.key] == line then
          open[side][line.key] = nil
        end
      end
    end

    -- the newest one is at the bottom, and the others go up
    for index, line in ipairs(list) do
      local row = Row(side, index)

      if row.line ~= line or line.dirty then
        Fill(row, line, side)
      end

      row:ClearAllPoints()
      row:SetPoint(side == "out" and "BOTTOMLEFT" or "BOTTOMRIGHT", window, "BOTTOM", side == "out" and 10 or -10, (index - 1) * ROW)
      row:SetAlpha(min(1, max(0, (STAYS + FADES - (now - line.at)) / FADES)))
      row:Show()
    end

    for index = #list + 1, #window[side] do
      window[side][index]:Hide()
      window[side][index].line = nil
    end
  end
end

-- made-up numbers, so that somebody who looks at the settings sees what it's like
local SAMPLES = { { "out", 1, "Fireball", 4, 3 }, { "out", 2, "Living Bomb", 4, 1 }, { "out", 3, "Smite", 2, 2 }, { "out", 4, "Thorns", 8, 1 }, { "out", 5, "Frostbolt", 16, 2 }, { "got", 6, "Shadow Bolt", 32, 2 } }
local ART = { "Spell_Fire_FlameBolt", "Ability_Mage_LivingBomb", "Spell_Holy_HolySmite", "Spell_Nature_Thorns", "Spell_Frost_FrostBolt02", "Spell_Shadow_ShadowBolt" }

local function Sample()
  local one = SAMPLES[math.random(#SAMPLES)]

  Hit(one[1], "sample" .. one[2], "Interface\\Icons\\" .. ART[one[2]], BN.Tongue(one[3]), math.random(200, 5000) * 1000 * one[5] * max(1, (BN.opt.feedmin or 0) / 100), math.random() < 0.3, false, one[4])

  if BN.opt.feedgot and math.random() < 0.2 then
    Hit("got", "sampleheal", "Interface\\Icons\\Spell_Holy_FlashHeal", BN.Tongue("Flash Heal"), math.random(500, 4000) * 1000, false, true)
  end
end

local function Build()
  window = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesFeed", UIParent))
  window.out, window.got = {}, {}
  window:SetFrameStrata("MEDIUM")
  window:SetWidth(2 * WIDE + 20)
  window:SetHeight(MOST.out * ROW)
  UI.Drag(window, "feed")
  window.back = MooSkin.Fill(UI.Fill(window, 0, 0, 0, 0.55), "ground", 0.6)
  window.head = CreateFrame("Frame", nil, window)
  window.head:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 0, 2)
  window.head:SetPoint("BOTTOMRIGHT", window, "TOPRIGHT", 0, 2)
  window.head:SetHeight(22)
  MooSkin.Fill(UI.Soft(window.head, nil, 6), "card", 1)
  UI.Edge(window.head, 0.5)
  window.title = UI.Line(window.head, "GameFontHighlightSmall", 8, -5, 170)
  window.title:SetText("Combat feed: drag it")
  window.lock = UI.Button(window.head, "Lock it", 2 * WIDE - 62, -1, 80, function() Feed.Move(false) end, "main", 20)
  window.since = 0
  window:SetScript("OnUpdate", function(self, elapsed)
    self.since = self.since + elapsed

    if self.since < PACE then
      return
    end

    self.since = 0

    if example then
      self.next = (self.next or 0) - 1

      if self.next <= 0 then
        self.next = math.random(2, 5)
        Sample()
      end
    end

    Draw()
  end)
end

-- Can it be dragged? Then it has a head and a back, and some numbers to look at.
function Feed.Move(go)
  if go and not BN.opt.feed then
    Feed.Switch(true)
  end

  Feed.moving = go and true or false
  Feed.Refresh()
end

function Feed.Refresh()
  if not BN.opt.feed or not BN.Switch.On("meter") then
    if window then
      window:Hide()
    end

    lines, open, example = { out = {}, got = {} }, { out = {}, got = {} }, nil
    on = false
    return
  elseif not window then
    Build()
  end

  on = true
  example = Feed.moving and GetTime() or nil

  -- The size comes before the place, because the place is counted in its units. Otherwise it jumps away with every new start, the further the bigger it is.
  local size = (BN.opt.feedsize or 100) / 100

  if window.size ~= size then
    window.size = size
    window:SetScale(size)
    UI.Place(window, "feed", 250, -20)
  end

  window:EnableMouse(Feed.moving and true or false)
  UI.Show(window.back, Feed.moving)
  UI.Show(window.head, Feed.moving)
  window:Show()
end

function Feed.Switch(go)
  BN.opt.feed = go and true or false

  if not go then
    Feed.moving = false
  end

  Feed.Refresh()
  BN.Changed()
end

-- for the checks
function Feed.State()
  return lines, window
end

BN.Log(function(...)
  if on and not Feed.moving then
    Heard(...)
  end
end, unpack(EVENTS))

BN.Start(function()
  own = UnitGUID("player")
  Feed.Refresh()
  -- when its module gets switched off or on
  BN.Every(1, function()
    if (on or false) ~= (BN.opt.feed and BN.Switch.On("meter") and true or false) then
      Feed.Refresh()
    end
  end)
end)
