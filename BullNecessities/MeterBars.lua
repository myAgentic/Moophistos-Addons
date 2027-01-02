-- Moo's Meter on the screen: a small window with a bar for everybody in the group, the longest one on top. A click on a bar shows where that player's damage comes from: his own spells, his Echoes, his affixes.
-- And the small window for a test of your own damage.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Meter = BN.UI, BN.Meter
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local WIDE, HIGH, HEAD, ROW = 236, 150, 23, 18
local FULL = 220                        -- from this width on all buttons fit in its head
local LEAST_W, LEAST_H, MOST_W, MOST_H = 190, 72, 460, 520
local EVERY = 0.4                       -- seconds between two looks
local AFTER = 4                         -- so many seconds after a fight the bars go away
local TEST_W, TEST_H = 320, 120

local Bars = {}

BN.MeterBars = Bars

local KINDS = { own = "Own skills", echo = "Echoes", affix = "Affixes", pet = "Pets", other = "Items and other" }
-- none of them is golden: gold is for what's picked and for what comes next
local COLORS = { own = { 0.27, 0.68, 0.72 }, echo = { 0.62, 0.52, 0.94 }, affix = { 0.94, 0.57, 0.25 }, pet = { 0.63, 0.73, 0.34 }, other = { 0.57, 0.59, 0.64 } }

Meter.KINDWORDS, Meter.COLORS = KINDS, COLORS

-- Words lie on the bars, and they have to be readable on each of the colors, from a white priest to a dark blue shaman. So a bar is as dark as it takes (or as pale, on a light page), and a thin edge at its left shows the
-- color as everybody knows it. Each one is worked out once.
local DARK, PALE, EDGE, GONE = 0.09, { 0.66, 0.78 }, 0.36, 0.2  -- how bright: a bar in the dark look at most, one in the light look from and to, an edge in the light look at most. And how much of its color a bar loses
local shades = { dark = {}, light = {} }

local function Shine(red, green, blue)
  return 0.2126 * red ^ 2.2 + 0.7152 * green ^ 2.2 + 0.0722 * blue ^ 2.2
end

local function Dim(most, red, green, blue)
  local k = min(1, (most / max(0.001, Shine(red, green, blue))) ^ (1 / 2.2))

  return red * k, green * k, blue * k
end

-- the color of a bar, and the one of its edge
function Meter.Shade(red, green, blue, look)
  local key = floor(red * 255 + 0.5) * 65536 + floor(green * 255 + 0.5) * 256 + floor(blue * 255 + 0.5)
  local one = shades[look][key]

  if not one then
    local gray = (red + green + blue) / 3
    local r, g, b = red + (gray - red) * GONE, green + (gray - green) * GONE, blue + (gray - blue) * GONE

    if look == "dark" then
      r, g, b = Dim(DARK, r, g, b)
      one = { r, g, b, red, green, blue }
    else
      local k = 0.6

      while k > 0.1 and Shine(1 - (1 - r) * k, 1 - (1 - g) * k, 1 - (1 - b) * k) < PALE[1] do
        k = k - 0.05
      end

      r, g, b = Dim(PALE[2], 1 - (1 - r) * k, 1 - (1 - g) * k, 1 - (1 - b) * k)
      one = { r, g, b, Dim(EDGE, red, green, blue) }
    end

    shades[look][key] = one
  end

  return one
end

-- a color that stays what it is in both looks
function Meter.Plain(piece, red, green, blue)
  (piece._SetTexture or piece.SetTexture)(piece, red, green, blue, 1)
end

-- the look that a piece has: what lies over the game is always dark
function Meter.LookOf(piece)
  return piece.night and "dark" or MooSkin.Mode()
end

local window
local view = { which = "now", first = 1 }       -- which: "now", "all" or a fight. person: the number of the player whose skills it shows. first: the row on top.
local drawn = -1
local fought                            -- when you've last been in a fight
local since = 0

function Meter.ClassColor(class)
  local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]

  if color then
    return color.r, color.g, color.b
  end

  return 0.6, 0.6, 0.62
end

-- the fight that a view shows: the one that's going on or the last one, everything, or one of the list
function Meter.Pick(which)
  if which == "now" then
    return Meter.Now()
  elseif which == "all" then
    return Meter.All()
  end

  return which
end

local function Mode()
  return BN.opt.metermode or "damage"
end

-- The numbers at the right of a bar: "1.24M", "12.4k", "31%"
function Meter.Words(one, mode)
  if mode == "deaths" or mode == "kicks" then
    return BN.Number(one.value)
  elseif mode == "dps" then
    return BN.Short(one.rate), nil, format("%.0f%%", one.share * 100)
  end

  return BN.Short(one.value), BN.Short(one.rate), format("%.0f%%", one.share * 100)
end

-- What stands in a tooltip about somebody
function Meter.Tip(owner, fight, one, mode)
  local person = one.person
  local what = (mode == "healing" or mode == "taken") and mode or "damage"
  local parts, kinds, total = Meter.Parts(person, what)

  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(person.name, Meter.ClassColor(person.class))
  GameTooltip:AddDoubleLine(BN.Tongue(what == "healing" and "Healing" or what == "taken" and "Damage taken" or "Damage"), BN.Number(total), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("Per second"), BN.Number(total / Meter.Length(fight)), 0.85, 0.82, 0.86, 1, 1, 1)

  if what == "healing" and person.over > 0 then
    GameTooltip:AddDoubleLine(BN.Tongue("Overhealing"), format("%.0f%%", person.over / (person.over + person.healing) * 100), 0.85, 0.82, 0.86, 1, 1, 1)
  end

  if what ~= "taken" then
    for _, kind in ipairs(Meter.KINDS) do
      if (kinds[kind] or 0) > 0 and kind ~= "own" and total > 0 then
        local color = COLORS[kind]

        GameTooltip:AddDoubleLine(BN.Tongue(KINDS[kind]), format("%.0f%%", kinds[kind] / total * 100), color[1], color[2], color[3], 1, 1, 1)
      end
    end
  end

  GameTooltip:AddLine(" ")

  for index = 1, min(6, #parts) do
    GameTooltip:AddDoubleLine(parts[index].name, format("%.0f%%", parts[index].share * 100), 1, 0.95, 0.85, 1, 1, 1)
  end

  GameTooltip:AddLine(BN.Tongue("Click to see every skill"), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

-- and about one of the things that he does
function Meter.PartTip(owner, part)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(part.name, 1, 0.82, 0.4)

  local color = COLORS[part.kind] or COLORS.own

  GameTooltip:AddLine(BN.Tongue(({ own = "One of the player's own skills", echo = "An Echo", affix = "An affix", pet = "A pet or a totem", other = "From an item, or something else" })[part.kind]), color[1], color[2], color[3])
  GameTooltip:AddDoubleLine(BN.Tongue("Total"), format("%s, %.1f%%", BN.Number(part.amount), part.share * 100), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("Hits"), format("%s, %.0f%% %s", BN.Number(part.hits), part.hits > 0 and part.crits / part.hits * 100 or 0, BN.Tongue("critical")), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("Biggest hit"), BN.Number(part.top), 0.85, 0.82, 0.86, 1, 1, 1)

  if part.hits > 0 then
    GameTooltip:AddDoubleLine(BN.Tongue("Average hit"), BN.Number(part.amount / part.hits), 0.85, 0.82, 0.86, 1, 1, 1)
  end

  -- what an Echo has set off
  if part.kind ~= "own" and part.kind ~= "other" and part.kind ~= "pet" and (part.parts[2] or part.parts[1] and part.parts[1].name ~= part.name) then
    GameTooltip:AddLine(" ")

    for index = 1, min(8, #part.parts) do
      GameTooltip:AddDoubleLine(part.parts[index].name, format("%s, %.0f%%", BN.Short(part.parts[index].amount), part.amount > 0 and part.parts[index].amount / part.amount * 100 or 0), 1, 0.95, 0.85, 1, 1, 1)
    end
  end

  GameTooltip:Show()
end

-- One bar of a list: a colored part behind the words, and three columns of numbers. Used here and on the page. at: where it begins.
local SHARE, RATE, VALUE = 34, 44, 50   -- how wide the columns are: percent, in a second, and all of it
local NARROW = 205                      -- below that there's no room for what's in a second

function Meter.Bar(row, wide, high, at)
  row.at, row.high = at or 0, high
  row.full = row:CreateTexture(nil, "BORDER")
  row.full:SetPoint("TOPLEFT", row.at, -1)
  row.full:SetHeight(high - 2)
  row.full:SetWidth(1)
  row.side = row:CreateTexture(nil, "ARTWORK")
  row.side:SetPoint("TOPLEFT", row.at, -1)
  row.side:SetHeight(high - 2)
  row.side:SetWidth(3)
  row.icon = UI.Icon(row, row.at + 3, -1, high - 2)
  row.left = UI.Line(row, "GameFontHighlightSmall", row.at + 9, -(high - 12) / 2, 60)
  row.cells = {}

  for index = 1, 3 do
    row.cells[index] = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 0, -(high - 12) / 2, 40, "RIGHT"), "ink")
  end

  -- a bit quieter than the first number, and the bar may still be any color
  row.cells[2]:SetAlpha(0.8)
  row.cells[3]:SetAlpha(0.8)
  row.right = row.cells[1]

  -- the line of the list would be one more stripe between the bars
  if row.hair then
    row.hair:SetAlpha(0)
  end
end

-- The numbers, from the right to the left, and the name has what's left. Only what has changed is written: that's several times in a second for a whole raid.
local function Cells(row, wide, name, icon, value, rate, share)
  local size = BN.opt.textsize or 100
  local k = max(1, size / 100)

  rate = wide >= NARROW * k and rate or nil

  local shape = format("%d %d %s%s%s", wide, size, icon and "i" or "", rate and "r" or "", share and "s" or "")
  local words = { value, rate or "", share or "" }

  if row.shape ~= shape then
    local x = row.at + wide - 6

    for index, room in ipairs({ share and SHARE * k or 0, rate and RATE * k or 0, VALUE * k }) do
      local cell = row.cells[4 - index]

      x = x - room
      UI.Show(cell, room > 0)
      cell:SetWidth(max(1, room - 4))
      cell:SetPoint("TOPLEFT", x + 4, -(row.high - 12) / 2)
    end

    -- the first number seldom needs all of its room
    row.left:SetWidth(max(20, x + 12 - row.at - (icon and row.high + 7 or 9)))
    row.left:SetPoint("TOPLEFT", row.at + (icon and row.high + 7 or 9), -(row.high - 12) / 2)
    row.says = {}
    row.shape = shape
  end

  for index, text in ipairs(words) do
    if row.says[index] ~= text then
      row.says[index] = text
      BN.Verbatim(row.cells[index], text)
    end
  end

  if row.says.name ~= name then
    row.says.name = name
    BN.Verbatim(row.left, name)
  end
end

local function Color(row, red, green, blue, part, wide)
  local shade = Meter.Shade(red, green, blue, Meter.LookOf(row.full))

  if row.shade ~= shade then
    row.shade = shade
    Meter.Plain(row.full, shade[1], shade[2], shade[3])
    Meter.Plain(row.side, shade[4], shade[5], shade[6])
  end

  row.full:SetWidth(max(3, wide * max(0, min(1, part))))
end

local function Name(row, tone)
  if row.tone ~= tone then
    row.tone = tone
    MooSkin.Ink(row.left, tone)
  end
end

-- index: its number in front of the name. most: the value of the longest one.
function Meter.PaintPerson(row, one, index, most, mode, wide)
  local red, green, blue = Meter.ClassColor(one.person.class)

  Color(row, red, green, blue, most > 0 and one.value / most or 0, wide)
  row.icon:Hide()
  Cells(row, wide, index .. ". " .. one.person.name, false, Meter.Words(one, mode))
  -- your own name is a little warmer
  Name(row, one.person.guid == UnitGUID("player") and "goldink" or "ink")
end

function Meter.PaintPart(row, part, most, wide)
  local color = COLORS[part.kind] or COLORS.own

  Color(row, color[1], color[2], color[3], most > 0 and part.amount / most or 0, wide)
  row.icon:SetTexture(part.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  row.icon:Show()
  Cells(row, wide, part.name, true, BN.Short(part.amount), nil, format("%.0f%%", part.share * 100))
  Name(row, "ink")
end

-- the same for what a test has kept: { name, kind, percent }
function Meter.PaintTop(row, index, one, most, wide)
  local color = COLORS[one[2]] or COLORS.own

  Color(row, color[1], color[2], color[3], most > 0 and one[3] / most or 0, wide)
  row.icon:Hide()
  Cells(row, wide, index .. ". " .. one[1], false, format("%.1f%%", one[3]))
  Name(row, "ink")
end

-- What comes from where, as a thin line out of up to five parts, and below it a dot with words for each of them. lines: so many lines of words at most.
local ORDER = { "own", "echo", "affix", "pet", "other" }

function Meter.Shares(parent, x, y, wide)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetPoint("TOPLEFT", x, y)
  bar:SetWidth(wide)
  bar:SetHeight(36)
  bar.parts, bar.dots, bar.words = {}, {}, {}

  for index, kind in ipairs(ORDER) do
    bar.parts[index] = bar:CreateTexture(nil, "ARTWORK")
    bar.parts[index]:SetHeight(6)
    bar.dots[index] = bar:CreateTexture(nil, "ARTWORK")
    bar.dots[index]:SetWidth(7)
    bar.dots[index]:SetHeight(7)
    bar.words[index] = MooSkin.Ink(UI.Line(bar, "GameFontHighlightSmall", 0, 0, wide), "soft")
  end

  -- shares: kind -> percent
  function bar:Set(shares)
    local look = Meter.LookOf(self.parts[1])
    local at, left, down = 0, 0, -11
    local step = 14 * max(1, (BN.opt.textsize or 100) / 100)

    for index, kind in ipairs(ORDER) do
      local share = shares and shares[kind] or 0
      local long = floor(wide * share / 100 + 0.5)
      local part, dot, words = self.parts[index], self.dots[index], self.words[index]
      local color = COLORS[kind]
      local shade = Meter.Shade(color[1], color[2], color[3], look)

      UI.Show(part, long > 0)
      UI.Show(dot, share >= 0.5)
      UI.Show(words, share >= 0.5)

      if long > 0 then
        Meter.Plain(part, shade[4], shade[5], shade[6])
        part:ClearAllPoints()
        part:SetPoint("TOPLEFT", at, 0)
        -- a gap between two of them, so that one sees where one ends without the colors, too
        part:SetWidth(max(1, min(long, wide - at) - 1))
        at = at + long
      end

      if share >= 0.5 then
        Meter.Plain(dot, shade[4], shade[5], shade[6])
        words:SetWidth(wide)
        BN.Verbatim(words, format("%s %.0f%%", BN.Tongue(KINDS[kind]), share))

        local room = ceil(words:GetStringWidth()) + 2

        if left > 0 and left + 11 + room > wide then
          left, down = 0, down - step
        end

        dot:ClearAllPoints()
        dot:SetPoint("TOPLEFT", left, down - 3)
        words:SetPoint("TOPLEFT", left + 11, down)
        words:SetWidth(min(room, wide - left - 11))
        left = left + 11 + room + 9
      end
    end
  end

  return bar
end

-- The window

local function Room()
  return max(1, floor((window:GetHeight() - HEAD - 4) / ROW))
end

local function Current()
  local fight = Meter.Pick(view.which)

  if not fight then
    return nil
  end

  if view.person then
    local person = fight.people[view.person]

    return fight, person and Meter.Parts(person, Mode() == "healing" and "healing" or Mode() == "taken" and "taken" or "damage") or {}, person
  end

  return fight, Meter.Ranks(fight, Mode())
end

local function Draw()
  local fight, list, person = Current()
  local room, wide = Room(), window:GetWidth() - 4
  local mode = Mode()

  list = list or {}
  view.first = max(1, min(view.first, #list - room + 1))
  window.mode:Refresh()
  window.which:Refresh()

  -- with little room the two that the page has, too, make place for the lists
  local narrow = window:GetWidth() < FULL
  local drop = floor((window:GetWidth() - (narrow and 2 or 4) * 20 - 8) / 2)

  UI.Show(window.test, not narrow)
  UI.Show(window.clear, not narrow)

  if window.drop ~= drop then
    window.drop = drop
    window.mode:Wide(drop)
    window.which:Wide(drop)
    window.back:SetWidth(drop)
    window.back.label:SetWidth(drop - 8)

    for _, button in ipairs({ window.which, window.back }) do
      button:SetPoint("TOPLEFT", 5 + drop, -3)
    end
  end

  local most = list[1] and (list[1].value or list[1].amount) or 0

  for index = 1, max(room, #window.rows) do
    local row, item = window.rows[index], index <= room and list[view.first + index - 1] or nil

    if not row and item then
      row = CreateFrame("Button", nil, window.body)
      row:SetHeight(ROW)
      row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW)
      Meter.Bar(row, wide, ROW)
      row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      row:SetScript("OnClick", function(self, which)
        GameTooltip:Hide()

        if which == "RightButton" or view.person then
          view.person, view.first = nil, 1
        elseif self.item then
          view.person, view.first = self.item.person.guid, 1
        end

        drawn = -1
        Bars.Look()
      end)
      row:SetScript("OnEnter", function(self)
        if self.item and self.item.person then
          Meter.Tip(self, Meter.Pick(view.which) or self.fight, self.item, Mode())
        elseif self.item then
          Meter.PartTip(self, self.item)
        end
      end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
      window.rows[index] = row
    end

    if row then
      UI.Show(row, item)
      row.item, row.fight = item, fight

      if item then
        row:SetWidth(wide)

        if item.person then
          Meter.PaintPerson(row, item, view.first + index - 1, most, mode, wide)
        else
          Meter.PaintPart(row, item, most, wide)
        end
      end
    end
  end

  window.none:SetText(not list[1] and (BN.Switch.On("meter") and "Nobody has done anything yet." or "") or "")
  -- whose skills these are, and the way back
  UI.Show(window.back, view.person)

  if view.person then
    window.back:Words(person and person.name or "?")
  end

  UI.Show(window.which, not view.person)
end

-- the bars come by themselves in dungeons and raids, always, or never. When somebody has another meter, only when it's asked for.
local OTHERS = { "Details", "Recount", "Skada", "EchoMeter", "TinyDPS", "DamageMeters" }

-- Details comes inside Ebonhold's own addon now, so it isn't in the list of addons, and only its table gives it away. Somebody who has it as an addon of his own wants it, and that one stays alone.
function Bars.Details()
  local other = _G._detalhes

  if type(other) == "table" and type(other.tabela_instancias) == "table" and other.parser_frame and not IsAddOnLoaded("Details") then
    return other
  end
end

-- With the tick, and as long as this module is on, its windows are closed and it doesn't count: two of them only do the same work twice. Its files and its settings stay as they are. Without the tick it gets
-- back what was taken away here, and only that: a window that was closed before stays closed.
local LINES, FIGHT = "COMBAT_LOG_EVENT_UNFILTERED", "PLAYER_REGEN_DISABLED"
local quiet                             -- it has been switched off here
local watched = {}                      -- the frames of its windows that can't come up by themselves any more

-- A window of it can be closed and still be seen: it fades its windows in again a moment after a fight or a change of the group, also those that have been closed in between, and when it stumbles while it closes one
-- it takes it for closed already. So what counts is whether the frames are to be seen, and they go as soon as they come. The rows have a frame of their own.
local function Gone(frame)
  if not frame then
    return
  end

  if not watched[frame] then
    watched[frame] = true
    frame:HookScript("OnShow", function(self)
      if quiet then
        self:Hide()
      end
    end)
  end

  if frame:IsShown() then
    frame:Hide()
  end
end

local function Hush()
  local other = Bars.Details()

  if not other or other.initializing then -- it's still on its way
    return
  end

  -- whoever had said that he never wants these bars has used that one until now
  if BN.db.detailsknown == nil then
    BN.db.detailsknown = true

    if BN.opt.meterbars == "off" then
      BN.opt.meteralone = false
    end
  end

  local shut = BN.Under(BN.me, "detailsshut")

  if BN.opt.meteralone and BN.Switch.On("meter") then
    other.parser_frame:UnregisterEvent(LINES)

    -- it doesn't begin a fight any more, but one that it's in right now still ends
    if other.listener then
      other.listener:UnregisterEvent(FIGHT)
    end

    quiet = true

    for index, one in ipairs(other.tabela_instancias) do
      if one.ativa and one.baseframe and one.ShutDown then
        shut[index] = true

        -- one that stumbles doesn't keep the others open
        local ok, problem = pcall(one.ShutDown, one)

        if not ok then
          BN.Trouble(problem)
        end
      end

      Gone(one.baseframe)
      Gone(one.rowframe)
    end
  elseif quiet or next(shut) then
    if quiet then
      other.parser_frame:RegisterEvent(LINES)

      if other.listener then
        other.listener:RegisterEvent(FIGHT)
      end

      quiet = nil
    end

    -- forgotten first, so that one that can't be opened isn't tried again and again
    local list = {}

    for index in pairs(shut) do
      list[#list + 1] = index
    end

    wipe(shut)
    table.sort(list)

    for _, index in ipairs(list) do
      local one = other.tabela_instancias[index]

      if one and not one.ativa and one.AtivarInstancia then
        one:AtivarInstancia()
      end
    end
  end
end

function Bars.Hush()
  local ok, problem = pcall(Hush)

  if not ok then
    BN.Trouble(problem)
  end
end

function Bars.Wanted()
  local how = BN.opt.meterbars

  if not BN.Switch.On("meter") or how == "off" then
    return false
  elseif how == "on" then
    return true
  end

  if Bars.Details() and not BN.opt.meteralone then
    return false
  end

  for _, name in ipairs(OTHERS) do
    if IsAddOnLoaded(name) then
      return false
    end
  end

  if how == "fight" then
    -- a moment longer, so that one can read the end, and that they don't blink between two groups of enemies
    if UnitAffectingCombat("player") then
      fought = GetTime()
    end

    return fought ~= nil and GetTime() - fought < AFTER or window ~= nil and window:IsVisible() and MouseIsOver(window) and true or false
  end

  local inside, kind = IsInInstance()

  return inside and (kind == "party" or kind == "raid") and true or false
end

function Bars.Set(how)
  BN.opt.meterbars = how
  Bars.Look()
  BN.Changed()
end

-- the list of the chats for what's shown right now
local function Share(owner)
  local list = Meter.Chats()

  function owner.set(where)
    local fight = Meter.Pick(view.which)

    if not fight then
      return
    end

    local person = view.person and fight.people[view.person]

    Meter.Send(person and Meter.PersonLines(fight, person, Mode(), where == "WORLD") or Meter.Lines(fight, Mode(), where == "WORLD"), where)
  end

  UI.Menu(owner, list, nil, 130)
end

local function Small(parent, sign, x, title, tip, run)
  local button = UI.Button(parent, "", 0, 0, 18, run, "tab", 18)

  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", x, -3)
  button.sign = MooSkin.Fill(UI.Flat(button, sign, 2, -2, 14, "OVERLAY"), "soft")
  UI.Tip(button, title, tip)

  return button
end

local function Which()
  local list = { { "now", "This fight" }, { "all", "All fights" } }

  for index, fight in ipairs(Meter.fights) do
    if index > 14 then
      break
    end

    list[#list + 1] = { fight, format("%s  |cffa99fae%s%s|r", Meter.Title(fight), fight.boss and BN.Tongue("Boss") .. ", " or "", BN.Clock(Meter.Length(fight))) }
  end

  return list
end

local function Build()
  window = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesMeter", UIParent))
  window:Hide()
  window:SetFrameStrata("LOW")

  local size = BN.Place("size_meter")

  window:SetWidth(type(size) == "table" and max(LEAST_W, min(MOST_W, tonumber(size[1]) or WIDE)) or WIDE)
  window:SetHeight(type(size) == "table" and max(LEAST_H, min(MOST_H, tonumber(size[2]) or HIGH)) or HIGH)
  UI.Place(window, "meter", min(430, floor(UIParent:GetWidth() / 2 - window:GetWidth() / 2 - 10)), -190)
  UI.Drag(window, "meter")
  window:SetResizable(true)
  window:SetMinResize(LEAST_W, LEAST_H)
  window:SetMaxResize(MOST_W, MOST_H)
  MooSkin.Fill(UI.Soft(window, nil, 6), "ground", 0.88)
  UI.Edge(window, 0.5)
  window.rows = {}

  -- a thin line between its head and the bars
  local line = window:CreateTexture(nil, "BORDER")

  line:SetPoint("TOPLEFT", 1, -HEAD)
  line:SetPoint("TOPRIGHT", -1, -HEAD)
  line:SetHeight(1)
  MooSkin.Hair(line, true)
  MooSkin.Fill(line, "line")
  window.mode = UI.Drop(window, 3, -3, 74, Meter.MODES, Mode, function(value)
    BN.opt.metermode, view.first, drawn = value, 1, -1
    Bars.Look()
  end, 18)
  window.which = UI.Drop(window, 79, -3, 74, Which, function() return view.which end, function(value)
    view.which, view.person, view.first, drawn = value, nil, 1, -1
    Bars.Look()
  end, 18)
  window.back = UI.Button(window, "", 79, -3, 74, function()
    view.person, view.first, drawn = nil, 1, -1
    Bars.Look()
  end, "quiet", 18)
  UI.Art(window.back, "Chevron", 4, -4.5, 9, 9, "OVERLAY"):SetTexCoord(1, 0, 0, 1)
  UI.Tip(window.back, "Go back", "Everybody again. A right-click on a bar does the same.")
  window.close = UI.Button(window, "x", 0, 0, 18, function()
    Bars.Set("off")
    BN.Say("The meter is hidden, and it goes on counting. /bull meter brings the bars back.")
  end, "tab", 18)
  window.close:ClearAllPoints()
  window.close:SetPoint("TOPRIGHT", -3, -3)
  UI.Tip(window.close, "Hide", "It goes on counting. /bull meter brings the bars back.")
  window.share = Small(window, 10, -23, "Into a chat", "Puts what you see into the chat that you pick.", Share)
  window.test = Small(window, 30, -43, "Test my DPS", "A clean start, only your own hits, and a fixed time. Best at a training dummy.", function() Bars.Test() end)
  window.clear = Small(window, 31, -63, "Begin at zero", "Forgets all fights.", function()
    view.which, view.person, view.first = "now", nil, 1
    Meter.Clear()
    Bars.Look()
  end)
  window.body = CreateFrame("Frame", nil, window)
  window.body:SetPoint("TOPLEFT", 2, -HEAD - 2)
  window.body:SetPoint("BOTTOMRIGHT", -2, 2)
  window.none = UI.Line(window.body, "GameFontHighlightSmall", 6, -6, WIDE - 20)
  MooSkin.Ink(window.none, "soft")
  window:EnableMouseWheel(true)
  window:SetScript("OnMouseWheel", function(_, turn)
    view.first, drawn = view.first - turn, -1
    Bars.Look()
  end)

  -- more bars, or longer ones: the corner
  local grip = UI.Grip(window, 12)

  window.grip = grip
  grip:SetScript("OnMouseDown", function() window:StartSizing("BOTTOMRIGHT") end)
  grip:SetScript("OnMouseUp", function()
    window:StopMovingOrSizing()
    BN.SetPlace("size_meter", { floor(window:GetWidth() + 0.5), floor(window:GetHeight() + 0.5) })
    UI.Keep(window, "meter")
    drawn = -1
    Bars.Look()
  end)
  UI.Tip(grip, "Size", "Pull here: more bars, or longer ones.")
  window:SetScript("OnSizeChanged", function() drawn = -1 end)
end

function Bars.Window()
  return window
end

function Bars.View()
  return view
end

function Bars.Look()
  local wanted = Bars.Wanted()

  if wanted and not window then
    Build()
  end

  if window then
    UI.Show(window, wanted)

    if wanted then
      Draw()
      drawn = Meter.Sum()
    end
  end
end

-- The test

local box
local chosen = 60

local function Result(result)
  local before = Meter.Before(result)
  local change = before and before.dps > 0 and (result.dps / before.dps - 1) * 100

  return change and BN.Speak(change >= 0 and "%.1f%% more than the last time" or "%.1f%% less than the last time", math.abs(change)) or "Your first test of this length", change
end

-- what's written below the number, when it's done: the three that did most, and the page has all of them
function Meter.About(result)
  local kinds, list = {}, {}

  for _, kind in ipairs(ORDER) do
    if (result.shares[kind] or 0) >= 0.5 then
      kinds[#kinds + 1] = kind
    end
  end

  table.sort(kinds, function(a, b) return result.shares[a] > result.shares[b] end)

  for index = 1, min(3, #kinds) do
    list[index] = format("%s %.0f%%", BN.Tongue(KINDS[kinds[index]]), result.shares[kinds[index]])
  end

  return table.concat(list, ", ")
end

local function PaintTest()
  local test = Meter.Test()

  UI.Show(box, test)

  if not test then
    return
  end

  local number, line, more = "", "", ""
  local part = 0

  if test.state == "ready" then
    number, line, more = BN.Tongue("Ready"), BN.Speak("Hit a training dummy. Your first hit starts the %d seconds.", test.seconds), "Only you and your pets count."
  elseif test.state == "runs" then
    local passed = max(0.1, min(test.seconds, GetTime() - test.started))

    number, line = BN.Number(test.person.damage / max(1, passed)) .. " DPS", BN.Speak("%d seconds left", ceil(test.seconds - passed))
    part = passed / test.seconds
    more = test.foreign[1] and BN.Speak("With a buff from somebody else: %s", test.foreign[1]) or ""
  else
    local result = test.result

    part = 1
    number = BN.Number(result.dps) .. " DPS"
    line = Result(result)
    more = result.foreign and BN.Speak("With a buff from somebody else: %s", result.foreign) or Meter.About(result)
  end

  BN.Verbatim(box.number, number)
  box.line:SetText(line)
  box.more:SetText(more)
  box.full:SetWidth(max(4, (TEST_W - 24) * part))
  UI.Show(box.full, part > 0)
  MooSkin.Fill(box.full.back, test.state == "done" and "good" or "gold")
  UI.Show(box.stop, test.state ~= "done")
  UI.Show(box.share, test.state == "done")
  UI.Show(box.again, test.state == "done")
  UI.Show(box.all, test.state == "done")
end

local function BuildTest()
  box = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesMeterTest", UIParent))
  box:Hide()
  box:SetFrameStrata("HIGH")
  box:SetWidth(TEST_W)
  box:SetHeight(TEST_H)
  UI.Sizable(box, "metertest", false)
  UI.Place(box, "metertest", 0, 190)
  UI.Drag(box, "metertest")
  MooSkin.Fill(UI.Soft(box, nil, 8), "ground", 1)
  UI.Edge(box, 0.5)
  box.moo = UI.Moo(box, 20, 12, -12, 48)
  box.number = UI.Line(box, "GameFontNormalLarge", 72, -12, TEST_W - 108)
  box.line = UI.Line(box, "GameFontHighlightSmall", 72, -33, TEST_W - 84)
  box.more = MooSkin.Ink(UI.Line(box, "GameFontHighlightSmall", 72, -48, TEST_W - 84), "soft")

  -- how much of the time is over
  local function Strip(tone, low)
    local strip = CreateFrame("Frame", nil, box)

    strip:SetPoint("TOPLEFT", 12, -70)
    strip:SetWidth(TEST_W - 24)
    strip:SetHeight(4)
    strip:SetFrameLevel(box:GetFrameLevel() + low)
    strip.back = UI.Soft(strip)

    if strip.back.Bend then
      strip.back:Bend(4)
    end

    MooSkin.Fill(strip.back, tone)

    return strip
  end

  box.empty, box.full = Strip("raised", 1), Strip("gold", 2)
  box.close = UI.Button(box, "x", TEST_W - 26, -8, 18, function() Meter.Stop() end, "tab", 18)
  box.stop = UI.Button(box, "Stop", 12, -86, 94, function() Meter.Stop() end, "plain", 22)
  box.share = UI.Button(box, "Share", 12, -86, 94, function(self)
    function self.set(where)
      local test = Meter.Test()

      if test and test.result then
        Meter.Send({ Meter.TestLine(test.result) }, where)
      end
    end

    UI.Menu(self, Meter.Chats(), nil, 130)
  end, "main", 22)
  UI.Tip(box.share, "Share", "One line about this test into the chat that you pick, in English.")
  box.again = UI.Button(box, "Once more", 112, -86, 94, function() Meter.Start(chosen) end, "plain", 22)
  box.all = UI.Button(box, "All tests", 212, -86, 96, function()
    -- the page has all of it
    BN.OpenPage("meter", "test")
    Meter.Stop()
  end, "plain", 22)
end

-- seconds: how long, or the same as the last time
function Bars.Test(seconds)
  chosen = seconds or chosen

  if not box then
    BuildTest()
  end

  Meter.Start(chosen)
  PaintTest()
end

function Bars.Chosen()
  return chosen
end

function Bars.Box()
  return box
end

BN.Start(function()
  BN.Every(1, Bars.Hush)
  BN.Every(EVERY, function()
    if box and (box:IsShown() or Meter.Test()) then
      PaintTest()
    end

    since = since + 1

    -- the time goes on during a fight, so the values change even when nobody hits anything
    if window and window:IsShown() and (drawn ~= Meter.Sum() or Meter.Runs()) or since % 5 == 0 then
      Bars.Look()
    end
  end)
  BN.On("PLAYER_ENTERING_WORLD", function() BN.After(1, Bars.Look) end)
end)
