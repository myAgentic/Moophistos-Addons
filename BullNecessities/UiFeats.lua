-- What goes on in a fight, for MooUI: what you and your target cast, when your weapon swings or shoots again, your combo points or runes, what you have going on your target, and what has just gone off for
-- you. On Ebonhold there's a lot of the last kind, because most Echoes work that way.

local _, BN = ...
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua

local My = BN.MooUI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

-- Casting

local CAST, CHANNEL = { 0.95, 0.66, 0.24 }, { 0.42, 0.72, 0.36 }
local STOP, SHUT = { 1, 0.84, 0.16 }, { 0.5, 0.48, 0.53 }       -- what somebody else casts: yellow, as long as it can be interrupted
local GOOD, BAD = { 0.44, 0.84, 0.44 }, { 0.86, 0.24, 0.2 }
local FADE = 0.45                       -- seconds that it still shows how a cast has ended

local casts = {}                        -- all cast bars
local sentAt                            -- when you've pressed the last spell

local function Whose(bar)
  return bar.unit == "player" and UnitHasVehicleUI and UnitHasVehicleUI("player") and "vehicle" or bar.unit
end

-- begins, goes on or ends with what the game says about it right now
local function Look(bar, failed)
  local unit = Whose(bar)
  local name, _, _, art, from, till, craft, _, shut = UnitCastingInfo(unit)
  local channel = false

  if not name then
    name, _, _, art, from, till, craft, shut = UnitChannelInfo(unit)
    channel = name ~= nil
  end

  if name and till and till > from then
    local mine = bar.unit == "player"
    local color = mine and (channel and CHANNEL or CAST) or shut and SHUT or STOP

    bar.from, bar.till, bar.channel, bar.over = from / 1000, till / 1000, channel, nil
    bar.line:SetStatusBarColor(color[1], color[2], color[3])
    bar.line:SetMinMaxValues(0, bar.till - bar.from)
    bar.name:SetText(name)
    My.Picture(bar.art.art, art)

    if bar.lock then
      -- not only by its color: the lock says it to everybody
      BN.UI.Show(bar.lock, shut)
      bar.name:SetPoint("LEFT", shut and bar.high + 1 or 6, 0)
      bar.name:SetWidth(bar.wide - (shut and bar.high + 41 or 46))
    end

    -- the part at the end in which the next spell can be pressed already, because it takes that long to the server
    local late = mine and not channel and not craft and sentAt and bar.from - sentAt or 0

    if bar.late then
      if late > 0.01 and late < bar.till - bar.from then
        bar.late:SetWidth(max(1, bar.wide * min(0.4, late / (bar.till - bar.from))))
        bar.late:Show()
      else
        bar.late:Hide()
      end
    end

    bar:SetAlpha(1)
    bar:Show()
  elseif bar.from and not bar.over then
    local color = failed and BAD or GOOD

    bar.over = GetTime()
    bar.line:SetMinMaxValues(0, 1)
    bar.line:SetValue(1)
    bar.line:SetStatusBarColor(color[1], color[2], color[3])
    bar.time:SetText("")

    if failed then
      bar.name:SetText(BN.Tongue(failed))
    end
  end
end

local function Run(bar, elapsed)
  if bar.test then
    return
  end

  local now = GetTime()

  if bar.over then
    local left = 1 - (now - bar.over) / FADE

    if left <= 0 then
      bar.from, bar.over = nil, nil
      bar:Hide()
    else
      bar:SetAlpha(left)
    end
  elseif bar.from then
    local gone = now - bar.from
    local long = bar.till - bar.from

    if gone > long + 0.5 then
      -- the game has forgotten to say that it's over
      Look(bar)

      if bar.from and not bar.over and GetTime() - bar.from > bar.till - bar.from + 0.5 then
        bar.over = now
      end

      return
    end

    bar.line:SetValue(bar.channel and max(0, long - gone) or min(long, gone))
    bar.time:SetText(format("%.1f", max(0, long - gone)))
  else
    bar:Hide()
  end
end

local function CastBar(parent, unit, wide, high, letters)
  local bar = CreateFrame("Frame", nil, parent)

  bar.unit, bar.wide, bar.high = unit, wide - high - 3, high
  bar:SetWidth(wide)
  bar:SetHeight(high)
  bar.art = My.Icon(bar, high)
  bar.art:SetPoint("LEFT")
  bar.line = My.Bar(bar, bar.wide, high)
  bar.line:SetPoint("RIGHT")

  local top = CreateFrame("Frame", nil, bar.line)

  top:SetAllPoints(bar.line)
  bar.name = My.Words(top, letters or 11, "LEFT")
  bar.name:SetPoint("LEFT", 6, 0)
  bar.name:SetWidth(bar.wide - 46)
  bar.name:SetHeight((letters or 11) + 2)
  bar.time = My.Words(top, letters or 11, "RIGHT")
  bar.time:SetPoint("RIGHT", -5, 0)

  if unit == "player" then
    bar.late = bar.line:CreateTexture(nil, "OVERLAY")
    bar.late:SetTexture(0.75, 0.14, 0.12, 0.55)
    bar.late:SetPoint("TOPRIGHT")
    bar.late:SetPoint("BOTTOMRIGHT")
  else
    bar.lock = top:CreateTexture(nil, "OVERLAY")
    bar.lock:SetTexture(BN.ART .. "Lock")
    bar.lock:SetWidth(high - 4)
    bar.lock:SetHeight(high - 4)
    bar.lock:SetPoint("LEFT", 2, 0)
    bar.lock:Hide()
  end

  bar:SetScript("OnUpdate", Run)
  bar:Hide()
  casts[#casts + 1] = bar

  return bar
end

local ENDS = { UNIT_SPELLCAST_FAILED = "Failed", UNIT_SPELLCAST_INTERRUPTED = "Interrupted" }

for _, event in ipairs({ "START", "STOP", "FAILED", "INTERRUPTED", "DELAYED", "CHANNEL_START", "CHANNEL_UPDATE", "CHANNEL_STOP", "INTERRUPTIBLE", "NOT_INTERRUPTIBLE" }) do
  event = "UNIT_SPELLCAST_" .. event
  BN.On(event, function(unit)
    for _, bar in ipairs(casts) do
      if Whose(bar) == unit then
        Look(bar, ENDS[event])
      end
    end
  end)
end

BN.On("UNIT_SPELLCAST_SENT", function(unit)
  if unit == "player" and casts[1] then
    sentAt = GetTime()
  end
end)

for event, unit in pairs({ PLAYER_TARGET_CHANGED = "target", PLAYER_FOCUS_CHANGED = "focus" }) do
  BN.On(event, function()
    for _, bar in ipairs(casts) do
      if bar.unit == unit then
        bar.from, bar.over = nil, nil
        bar:Hide()
        Look(bar)
      end
    end
  end)
end

My.Piece({ id = "cast", letter = "h", title = "What you cast", group = "fight",
  tip = "The red part at the end is the time until the server hears of it. The next spell can be pressed there already.",
  wide = 280, high = 20, paths = { "castbar.enabled" }, stock = { "CastingBarFrame", "PetCastingBarFrame" }, make = function(piece, frame)
  piece.cast = CastBar(frame, "player", piece.wide, piece.high, 11)
  piece.cast:SetPoint("TOPLEFT")
end })

My.Piece({ id = "targetcast", letter = "i", title = "What your target casts", group = "fight",
  tip = "Yellow: you can interrupt it. Gray with a lock: you can't.",
  wide = 226, high = 24, make = function(piece, frame)
  piece.cast = CastBar(frame, "target", piece.wide, piece.high, 13)
  piece.cast:SetPoint("TOPLEFT")
end })

My.Piece({ id = "focuscast", letter = "j", title = "What your focus casts", group = "fight",
  tip = "Yellow: you can interrupt it. Gray with a lock: you can't.",
  wide = 150, high = 14, make = function(piece, frame)
  piece.cast = CastBar(frame, "focus", piece.wide, piece.high, 10)
  piece.cast:SetPoint("TOPLEFT")
end })

-- The next swing

local MELEE = { 47450, 78, 47520, 845, 48480, 6807, 48996, 2973 }   -- they take the place of a swing: Heroic Strike, Cleave, Maul and Raptor Strike
local AUTO, WAND = 75, 5019
local swings                            -- the bars: main hand, off hand, and what shoots
local names                             -- those skills in the game's language

local function Names()
  names = {}

  for _, id in ipairs(MELEE) do
    names[GetSpellInfo(id) or ""] = true
  end

  names.auto, names.wand = GetSpellInfo(AUTO), GetSpellInfo(WAND)
end

local function Swing(bar, long)
  if long and long > 0 then
    bar.from, bar.long = GetTime(), long
    bar:SetMinMaxValues(0, long)
    bar:Show()
  end
end

local function Swung()
  local main, off = UnitAttackSpeed("player")
  local first, second = swings[1], swings[2]

  -- The game doesn't say which hand it was. It's the one that's due.
  if off and first.from and GetTime() - first.from < first.long * 0.9 and not (second.from and GetTime() - second.from < min(second.long * 0.9, GetTime() - first.from)) then
    Swing(second, off)
  else
    Swing(first, main)
  end
end

local me                                -- your own number, it stays the same as long as you play

BN.Log(function(_, event, from, _, _, _, _, _, _, spell)
  if not swings then
    return
  end

  me = me or UnitGUID("player")

  if from ~= me then
    return
  elseif event == "SWING_DAMAGE" or event == "SWING_MISSED" then
    Swung()
  elseif names[spell or ""] then
    Swing(swings[1], (UnitAttackSpeed("player")))
  end
end, "SWING_DAMAGE", "SWING_MISSED", "SPELL_DAMAGE", "SPELL_MISSED")

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, spell)
  if swings and unit == "player" and spell and (spell == names.auto or spell == names.wand) then
    Swing(swings[3], (UnitRangedDamage("player")))
  end
end)

My.Piece({ id = "swing", letter = "l", title = "Your next swing or shot", group = "fight",
  tip = "When your weapon swings again, one line for each hand, or when the next automatic shot goes off.",
  wide = 200, high = 14, paths = { "modules.swingtimer.enabled" }, make = function(piece, frame)
  Names()
  swings = {}

  for index = 1, 3 do
    local bar = My.Bar(frame, piece.wide, 6)

    bar:SetPoint("TOPLEFT", 0, index == 2 and -8 or 0)
    bar:SetStatusBarColor(index == 3 and 0.62 or 0.93, index == 3 and 0.84 or 0.86, index == 3 and 0.4 or 0.74)
    bar:SetScript("OnUpdate", function(self)
      local gone = GetTime() - (self.from or 0)

      if self.test then
        return
      elseif not self.from or gone > self.long + 0.6 then
        self.from = nil
        self:Hide()
      else
        self:SetValue(min(self.long, gone))
      end
    end)
    bar:Hide()
    swings[index] = bar
  end

  piece.bars = swings
end })

-- Combo points, runes and totems

local POINTS, PIP, SPACE = 5, 30, 4
local pips

local function Points()
  if not pips then
    return
  end

  local count = GetComboPoints(UnitHasVehicleUI and UnitHasVehicleUI("player") and "vehicle" or "player", "target") or 0

  for index, pip in ipairs(pips) do
    if index <= count then
      pip:SetStatusBarColor(count == POINTS and 0.95 or 0.98, count == POINTS and 0.32 or 0.72, count == POINTS and 0.16 or 0.22)
    else
      pip:SetStatusBarColor(0.17, 0.145, 0.2)
    end
  end

  -- whoever has never had any has no use for them
  if count > 0 or BN.class == "ROGUE" or BN.class == "DRUID" and UnitPowerType("player") == 3 then
    pips.frame:Show()
  else
    pips.frame:Hide()
  end
end

for _, event in ipairs({ "UNIT_COMBO_POINTS", "PLAYER_TARGET_CHANGED", "UNIT_DISPLAYPOWER", "PLAYER_ENTERING_WORLD" }) do
  BN.On(event, Points)
end

My.Piece({ id = "points", letter = "k", title = "Combo points, runes and totems", group = "fight",
  tip = "Right below your character, and only for whoever has any.",
  wide = POINTS * PIP + (POINTS - 1) * SPACE, high = 8, paths = { "modules.totemframe.enabled" }, make = function(piece, frame)
  local inner = CreateFrame("Frame", nil, frame)

  inner:SetAllPoints(frame)
  pips = { frame = inner }

  for index = 1, POINTS do
    pips[index] = My.Bar(inner, PIP, piece.high)
    pips[index]:SetPoint("LEFT", (index - 1) * (PIP + SPACE), 0)
  end

  piece.pips = pips

  -- the game's own runes and totems hang at your frame, so they'd go with it
  for class, name in pairs({ DEATHKNIGHT = "RuneFrame", SHAMAN = "TotemFrame" }) do
    local own = _G[name]

    if own and BN.class == class then
      own:SetParent(frame)
      own:ClearAllPoints()
      -- by their lower edge: they're higher than five points, and right below there's your next swing
      own:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
      own:SetScale(class == "SHAMAN" and 0.8 or 1)
    end
  end

  Points()
end })

-- What you have going on your target

local LINES, THICK, APART = 6, 17, 3
local SOON, SHORT = 3, 6                -- seconds: it's nearly over, and whatever is this short is always nearly over
local rows

-- Whose effects have changed since the last look. The game says so, and once a second it has a look anyway.
local changed = { player = true, target = true }
local READ = 1

BN.On("UNIT_AURA", function(unit)
  if changed[unit] == false then
    changed[unit] = true
  end
end)

BN.On("PLAYER_TARGET_CHANGED", function() changed.target = true end)

-- Your own effects on somebody that end some time: into list, the one that ends first at the beginning. It says how many. What's in list behind them is from before and gets used again.
-- born: a name -> since when it's there. With that one they're in the order in which they've come, so nothing jumps around when one of them begins again.
local function Gather(list, unit, filter, longest, ownonly, born)
  local count, now = 0, GetTime()

  for at = 1, 40 do
    local name, _, art, many, kind, long, ends, caster = UnitAura(unit, at, filter)

    if not name then
      break
    elseif long and long > 0 and long <= longest and (caster == "player" or caster == "pet" or caster == "vehicle" or not ownonly and not caster) then
      count = count + 1

      local one, place = list[count] or {}, count
      local rank = ends

      if born then
        born[name] = born[name] or now
        rank = born[name]
      end

      while place > 1 and list[place - 1].rank > rank do
        list[place] = list[place - 1]
        place = place - 1
      end

      list[place] = one
      one.rank = rank
      one.name, one.art, one.many, one.kind, one.long, one.ends, one.at = name, art, many or 0, kind, long, ends, at
    end
  end

  return count
end

local going, goes, goingAt = {}, 0, -9

local function Going()
  if not rows or rows.test then
    return
  end

  local now = GetTime()

  if changed.target or now - goingAt > READ then
    changed.target, goingAt = false, now
    goes = UnitExists("target") and Gather(going, "target", UnitCanAttack("player", "target") and "HARMFUL" or "HELPFUL", 3600, true) or 0
  end

  for index, row in ipairs(rows) do
    local one = going[index]

    if index <= goes then
      local left = max(0, one.ends - now)

      My.Picture(row.art.art, one.art)
      row.line:SetMinMaxValues(0, one.long)
      row.line:SetValue(left)
      My.Late(row.line, left < SOON and one.long > SHORT)
      row.name:SetText(one.name)
      row.count:SetText(one.many > 1 and one.many or "")
      row.time:SetText(My.Left(left))
      row:Show()
    else
      row:Hide()
    end
  end
end

My.Piece({ id = "effects", letter = "m", title = "Your effects on your target", group = "fight",
  tip = "Your DoTs and curses, with the time that's left. What ends first is at the bottom, and in its last 3 seconds the whole row is red.",
  wide = 190, high = LINES * (THICK + APART) - APART, make = function(piece, frame)
  rows = {}

  for index = 1, LINES do
    local row = CreateFrame("Frame", nil, frame)

    row:SetWidth(piece.wide)
    row:SetHeight(THICK)
    row:SetPoint("BOTTOMLEFT", 0, (index - 1) * (THICK + APART))
    row.art = My.Icon(row, THICK)
    row.art:SetPoint("LEFT")
    -- the stacks stand on the picture, like on your short buffs, so a long name can't push them out
    row.count = My.Words(row.art, 11, "RIGHT")
    row.count:SetPoint("BOTTOMRIGHT", 3, -2)
    row.count:SetTextColor(1, 0.82, 0.4)
    row.line = My.Bar(row, piece.wide - THICK - 3, THICK)
    row.line:SetPoint("RIGHT")
    My.Late(row.line, false)

    local top = CreateFrame("Frame", nil, row.line)

    top:SetAllPoints(row.line)
    row.name = My.Words(top, 11, "LEFT")
    row.name:SetPoint("LEFT", 5, 0)
    row.name:SetWidth(piece.wide - THICK - 40)
    row.name:SetHeight(13)
    row.time = My.Words(top, 12, "RIGHT")
    row.time:SetPoint("RIGHT", -4, 0)
    row:Hide()
    rows[index] = row
  end

  piece.lines = rows
end })

-- What has just gone off for you

local SHOWN, BIG, BETWEEN = 8, 34, 4
local LONGEST = 45                      -- seconds: whatever lasts longer isn't one of those
local procs
local born = {}                         -- a name -> since when it's there

local fresh, news, freshAt = {}, 0, -9

local function Off()
  if not procs or procs.test then
    return
  end

  local now = GetTime()

  if changed.player or now - freshAt > READ then
    changed.player, freshAt = false, now
    news = Gather(fresh, "player", "HELPFUL", LONGEST, nil, born)

    -- what isn't there any more is new again the next time
    for name in pairs(born) do
      local there = false

      for index = 1, news do
        there = there or fresh[index].name == name
      end

      if not there then
        born[name] = nil
      end
    end
  end

  local count = news
  local first = count > SHOWN and count - SHOWN or 0

  for index, icon in ipairs(procs) do
    local one = fresh[first + index]

    if one and index <= count then
      local left = max(0, one.ends - now)

      icon.at = one.at
      My.Picture(icon.art, one.art)
      icon.count:SetText(one.many > 1 and one.many or "")
      icon.time:SetText(left > 0 and My.Left(left) or "")

      -- a new one shines for a moment
      local shine = 1 - (now - one.rank) / 0.7

      BN.UI.Show(icon.glow, shine > 0)
      icon.glow:SetAlpha(max(0, min(1, shine)))
      icon:Show()
    else
      icon:Hide()
    end
  end
end

My.Piece({ id = "procs", letter = "n", title = "Your short buffs (procs)", group = "fight",
  tip = "Whatever lasts up to 45 seconds on you, like most Echoes: the seconds in the middle, the stacks in the corner.",
  wide = SHOWN * (BIG + BETWEEN) - BETWEEN, high = BIG, make = function(piece, frame)
  procs = {}

  for index = 1, SHOWN do
    local icon = My.Icon(frame, BIG)

    icon:SetPoint("TOPLEFT", (index - 1) * (BIG + BETWEEN), 0)
    icon.glow = My.Glow(icon, 8)
    icon.glow:SetVertexColor(1, 0.76, 0.3)
    icon.time = My.Words(icon, 14, "CENTER")
    icon.time:SetPoint("CENTER", 0, -1)
    icon.count = My.Words(icon, 12, "RIGHT")
    icon.count:SetPoint("TOPRIGHT", 3, 3)
    icon.count:SetTextColor(1, 0.82, 0.4)
    icon:EnableMouse(true)
    icon:SetScript("OnEnter", function(self)
      if self.at then
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        GameTooltip:SetUnitAura("player", self.at, "HELPFUL")
        GameTooltip:Show()
      end
    end)
    icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
    icon:Hide()
    procs[index] = icon
  end

  piece.icons = procs
end })

-- One clock for all of MooUI: it only runs while there's something of it
local since = 0

My.OnLayout(Points)

BN.Start(function()
  local clock = CreateFrame("Frame")

  clock:SetScript("OnUpdate", function(_, elapsed)
    if not My.Built() then
      return
    end

    since = since + elapsed
    My.UnitClock(elapsed)

    if since >= 0.1 then
      since = 0
      Going()
      Off()
    end
  end)
end)
