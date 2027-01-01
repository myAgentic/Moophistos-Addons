-- Moo's Meter on the screen: a small window with a bar for everybody in the group, the longest one on top. A click on a bar shows where that player's damage comes from: his own spells, his Echoes, his affixes.
-- And the small window for a test of your own damage.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Meter = BN.UI, BN.Meter
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local WIDE, HIGH, HEAD, ROW = 236, 150, 21, 17
local LEAST_W, LEAST_H, MOST_W, MOST_H = 190, 72, 460, 520
local EVERY = 0.4                       -- seconds between two looks
local TEST_W, TEST_H = 300, 112

local Bars = {}

BN.MeterBars = Bars

local KINDS = { own = "Own skills", echo = "Echoes", affix = "Affixes", pet = "Pets", other = "Items and other" }
local COLORS = { echo = { 0.36, 0.56, 0.93 }, affix = { 0.93, 0.55, 0.2 }, pet = { 0.42, 0.68, 0.36 }, other = { 0.55, 0.53, 0.58 }, own = { 0.78, 0.62, 0.3 } }

Meter.KINDWORDS, Meter.COLORS = KINDS, COLORS

local window
local view = { which = "now", first = 1 }       -- which: "now", "all" or a fight. person: the number of the player whose skills it shows. first: the row on top.
local drawn = -1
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

-- "1.24M  12.4k  31%"
function Meter.Words(one, mode)
  if mode == "deaths" or mode == "kicks" then
    return BN.Number(one.value)
  elseif mode == "dps" then
    return format("%s  |cffa99fae%.0f%%|r", BN.Short(one.rate), one.share * 100)
  end

  return format("%s  |cffa99fae%s  %.0f%%|r", BN.Short(one.value), BN.Short(one.rate), one.share * 100)
end

-- What stands in a tooltip about somebody
function Meter.Tip(owner, fight, one, mode)
  local person = one.person
  local what = (mode == "healing" or mode == "taken") and mode or "damage"
  local parts, kinds, total = Meter.Parts(person, what)

  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(person.name, Meter.ClassColor(person.class))
  GameTooltip:AddDoubleLine(BN.Tongue(what == "healing" and "Healing" or what == "taken" and "Damage taken" or "Damage"), BN.Number(total), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("In a second"), BN.Number(total / Meter.Length(fight)), 0.85, 0.82, 0.86, 1, 1, 1)

  if what == "healing" and person.over > 0 then
    GameTooltip:AddDoubleLine(BN.Tongue("Too much"), format("%.0f%%", person.over / (person.over + person.healing) * 100), 0.85, 0.82, 0.86, 1, 1, 1)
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

  GameTooltip:AddLine(BN.Tongue("Click: all of it"), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

-- and about one of the things that he does
function Meter.PartTip(owner, part)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(part.name, 1, 0.82, 0.4)

  local color = COLORS[part.kind] or COLORS.own

  GameTooltip:AddLine(BN.Tongue(({ own = "One of the player's own skills", echo = "An Echo", affix = "An affix", pet = "A pet or a totem", other = "From an item, or something else" })[part.kind]), color[1], color[2], color[3])
  GameTooltip:AddDoubleLine(BN.Tongue("Together"), format("%s, %.1f%%", BN.Number(part.amount), part.share * 100), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("Blows"), format("%s, %.0f%% %s", BN.Number(part.hits), part.hits > 0 and part.crits / part.hits * 100 or 0, BN.Tongue("critical")), 0.85, 0.82, 0.86, 1, 1, 1)
  GameTooltip:AddDoubleLine(BN.Tongue("The biggest one"), BN.Number(part.top), 0.85, 0.82, 0.86, 1, 1, 1)

  if part.hits > 0 then
    GameTooltip:AddDoubleLine(BN.Tongue("On average"), BN.Number(part.amount / part.hits), 0.85, 0.82, 0.86, 1, 1, 1)
  end

  -- what an Echo has set off
  if part.kind ~= "own" and part.kind ~= "other" and (part.parts[2] or part.parts[1] and part.parts[1].name ~= part.name) then
    GameTooltip:AddLine(" ")

    for index = 1, min(8, #part.parts) do
      GameTooltip:AddDoubleLine(part.parts[index].name, format("%s, %.0f%%", BN.Short(part.parts[index].amount), part.amount > 0 and part.parts[index].amount / part.amount * 100 or 0), 1, 0.95, 0.85, 1, 1, 1)
    end
  end

  GameTooltip:Show()
end

-- One bar of a list: a colored part behind the words. Used here and on the page.
function Meter.Bar(row, wide, high)
  row.back = UI.Fill(row, 0.05, 0.04, 0.07, 0.75)
  row.back:ClearAllPoints()
  row.back:SetPoint("TOPLEFT", 0, 0)
  row.back:SetPoint("BOTTOMRIGHT", 0, 1)
  row.full = row:CreateTexture(nil, "BORDER")
  row.full:SetPoint("TOPLEFT", 0, 0)
  row.full:SetHeight(high - 1)
  row.full:SetWidth(1)
  row.icon = UI.Icon(row, 1, -1, high - 3)
  row.left = UI.Line(row, "GameFontHighlightSmall", 4, -(high - 12) / 2, wide - 110)
  row.right = UI.Line(row, "GameFontHighlightSmall", wide - 124, -(high - 12) / 2, 120, "RIGHT")
end

-- index: its number in front of the name. most: the value of the longest one.
function Meter.PaintPerson(row, one, index, most, mode, wide)
  local r, g, b = Meter.ClassColor(one.person.class)

  row.full:SetTexture(r * 0.62, g * 0.62, b * 0.62, 0.9)
  row.full:SetWidth(max(1, wide * (most > 0 and one.value / most or 0)))
  row.icon:Hide()
  row.left:SetPoint("TOPLEFT", 4, -(row:GetHeight() - 12) / 2)
  BN.Verbatim(row.left, index .. ". " .. one.person.name)
  row.left:SetTextColor(1, one.person.guid == UnitGUID("player") and 0.86 or 1, one.person.guid == UnitGUID("player") and 0.45 or 1)
  BN.Verbatim(row.right, Meter.Words(one, mode))
end

function Meter.PaintPart(row, part, most, wide)
  local color = COLORS[part.kind] or COLORS.own

  row.full:SetTexture(color[1] * 0.66, color[2] * 0.66, color[3] * 0.66, 0.9)
  row.full:SetWidth(max(1, wide * (most > 0 and part.amount / most or 0)))
  row.icon:SetTexture(part.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  row.icon:Show()
  row.left:SetPoint("TOPLEFT", row:GetHeight() + 2, -(row:GetHeight() - 12) / 2)
  BN.Verbatim(row.left, part.name)
  row.left:SetTextColor(1, 1, 1)
  BN.Verbatim(row.right, format("%s  |cffa99fae%.0f%%|r", BN.Short(part.amount), part.share * 100))
end

-- The window

local function Room()
  return max(1, floor((window:GetHeight() - HEAD - 3) / ROW))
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
        row.left:SetWidth(wide - 118)
        row.right:SetPoint("TOPLEFT", wide - 124, -(ROW - 12) / 2)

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
    window.back:Words("< " .. (person and person.name or "?"))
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
  local button = UI.Button(parent, "", 0, 0, 17, run, "quiet", 17)

  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", x, -2)
  button.sign = UI.Flat(button, sign, 1.5, -1.5, 14, "OVERLAY")
  button.sign:SetVertexColor(0.92, 0.84, 0.72)
  UI.Tip(button, title, tip)

  return button
end

local function Which()
  local list = { { "now", "This fight" }, { "all", "All fights" } }

  for index, fight in ipairs(Meter.fights) do
    if index > 14 then
      break
    end

    list[#list + 1] = { fight, format("%s  |cffa99fae%s|r", fight.boss and "|cffffb347" .. Meter.Title(fight) .. "|r" or Meter.Title(fight), BN.Clock(Meter.Length(fight))) }
  end

  return list
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesMeter", UIParent)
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
  UI.Fill(window, 0.055, 0.042, 0.075, 0.82)
  UI.Edge(window, 0.55)
  window.rows = {}

  local head = UI.Fill(window, 0.13, 0.095, 0.16, 0.95, "BORDER")

  head:ClearAllPoints()
  head:SetPoint("TOPLEFT", 1, -1)
  head:SetPoint("TOPRIGHT", -1, -1)
  head:SetHeight(HEAD - 1)
  window.mode = UI.Drop(window, 3, -2, 78, Meter.MODES, Mode, function(value)
    BN.opt.metermode, view.first, drawn = value, 1, -1
    Bars.Look()
  end, 17)
  window.which = UI.Drop(window, 83, -2, 74, Which, function() return view.which end, function(value)
    view.which, view.person, view.first, drawn = value, nil, 1, -1
    Bars.Look()
  end, 17)
  window.back = UI.Button(window, "", 83, -2, 74, function()
    view.person, view.first, drawn = nil, 1, -1
    Bars.Look()
  end, "quiet", 17)
  UI.Tip(window.back, "Back", "Everybody again. A right-click on a bar does the same.")
  window.close = UI.Button(window, "x", 0, 0, 17, function()
    Bars.Set("off")
    BN.Say("The meter is hidden, and it goes on counting. /bull meter brings the bars back.")
  end, "quiet", 17)
  window.close:ClearAllPoints()
  window.close:SetPoint("TOPRIGHT", -2, -2)
  UI.Tip(window.close, "Hide", "It goes on counting. /bull meter brings the bars back.")
  window.share = Small(window, 10, -21, "Into a chat", "Puts what you see into the chat that you pick.", Share)
  window.test = Small(window, 30, -40, "Test my DPS", "A clean start, only your own blows, and a fixed time. Best at a training dummy.", function() Bars.Test() end)
  window.clear = Small(window, 31, -59, "Begin at zero", "Forgets all fights.", function()
    view.which, view.person, view.first = "now", nil, 1
    Meter.Clear()
    Bars.Look()
  end)
  window.body = CreateFrame("Frame", nil, window)
  window.body:SetPoint("TOPLEFT", 2, -HEAD - 1)
  window.body:SetPoint("BOTTOMRIGHT", -2, 2)
  window.none = UI.Line(window.body, "GameFontHighlightSmall", 6, -6, WIDE - 20)
  window.none:SetTextColor(0.66, 0.62, 0.7)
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

-- what's written below the number, when it's done
function Meter.About(result)
  local list = {}

  for _, kind in ipairs(Meter.KINDS) do
    if (result.shares[kind] or 0) >= 0.5 then
      list[#list + 1] = format("%s %.0f%%", BN.Tongue(KINDS[kind]), result.shares[kind])
    end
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
    number, line, more = BN.Tongue("Ready"), BN.Speak("Hit a training dummy. The %d seconds begin with your first blow.", test.seconds), "Only your own blows count, with your pets."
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
  box.bar:Set(part)
  UI.Show(box.stop, test.state ~= "done")
  UI.Show(box.share, test.state == "done")
  UI.Show(box.again, test.state == "done")
  UI.Show(box.all, test.state == "done")
end

local function BuildTest()
  box = CreateFrame("Frame", "BullNecessitiesMeterTest", UIParent)
  box:Hide()
  box:SetFrameStrata("HIGH")
  box:SetWidth(TEST_W)
  box:SetHeight(TEST_H)
  UI.Sizable(box, "metertest", false)
  UI.Place(box, "metertest", 0, 190)
  UI.Drag(box, "metertest")
  UI.Fill(box, 0.075, 0.057, 0.1, 0.95)
  UI.Edge(box, 0.9)
  box.moo = UI.Moo(box, 20, 8, -8, 52)
  box.number = UI.Line(box, "GameFontNormalLarge", 70, -11, TEST_W - 100)
  box.line = UI.Line(box, "GameFontHighlightSmall", 70, -33, TEST_W - 78)
  box.more = UI.Line(box, "GameFontHighlightSmall", 70, -48, TEST_W - 78)
  box.more:SetTextColor(0.74, 0.69, 0.76)
  box.bar = UI.Bar(box, 9, -67, TEST_W - 18, 7, 0.93, 0.68, 0.24)
  box.close = UI.Button(box, "x", TEST_W - 24, -7, 17, function() Meter.Stop() end, "quiet", 17)
  box.stop = UI.Button(box, "Stop", 9, -82, 90, function() Meter.Stop() end, "plain", 22)
  box.share = UI.Button(box, "Share", 9, -82, 90, function(self)
    function self.set(where)
      local test = Meter.Test()

      if test and test.result then
        Meter.Send({ Meter.TestLine(test.result) }, where)
      end
    end

    UI.Menu(self, Meter.Chats(), nil, 130)
  end, "main", 22)
  UI.Tip(box.share, "Share", "One line about this test into the chat that you pick, in English.")
  box.again = UI.Button(box, "Once more", 104, -82, 90, function() Meter.Start(chosen) end, "plain", 22)
  box.all = UI.Button(box, "All tests", 199, -82, 92, function()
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
