-- The window: a page with the ranks, a page with the members, and a strip that shows how far the work is. Nothing here moves anybody,
-- that's all in Job.lua.

local _, MR = ...
local CreateFrame = MooSize.Frame
local Skin = MooSkin

local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local format = string.format

local WIDTH, HEIGHT = 716, 522
local ART = "Interface\\AddOns\\MooRanks\\"
local TOP, DEEP, STRIP = -88, 342, 64    -- where the pages begin, how high they are, and the strip below them
local SIDE = 22                         -- free room at the left and the right
local FORM = 226                        -- width of the panel at the right
local LIST = WIDTH - 2 * SIDE - FORM - 16 -- and of the ranks beside it
local RANK, TIGHT, FEW = 28, 24, 7      -- the height of one of those, and what it is with more of them than that
local ROWS, MOST, LINE = 12, 15, 20     -- members that show at once, as many without the strip, and the height of one
-- inside of a text, as the tones of the dark look have them: the second line, hints, careful, and fine. Skin.lua turns them into light ones.
local SOFT, GREY, ORANGE, GREEN = "|cffabb1bd", "|cff7d8593", "|cffffa35e", "|cff4dd691"
local MANY = 50                         -- more members than this are orange, because everybody online sees a line for each one
local SIZES = { 90, 130, 10 }           -- of the words: the smallest and the largest, and one step, in percent

local window, ranks, people, strip, menu, question, looks
local stale, clock, slow = false, 0, 0
local picked = false                    -- is the list on the members page still right?
local chosen, under = 2, nil            -- the rank that's picked in the list, and the one that the mouse is on: only these two have buttons
local form                              -- what the panel at the right is for: { kind = "new", below = 2 } or { kind = "remove", rank = 3 }
local tell = true                       -- tell the guild first?
local host                              -- the addon that has this one as a module, see MooRanks at the end
local ticked, shown, first = {}, {}, 1  -- the members page: who has a tick, who fits the filters, the first one that shows
local filter = { words = "", low = 0, high = 0, away = 0 }
local sorting, backwards = "rank", false

-- Building blocks

local function Show(frame, on)
  if on then
    frame:Show()
  else
    frame:Hide()
  end
end

-- a part of the window, or a window of its own. What's darker than that is for writing in, or the empty part of a bar.
local function Back(frame, tone, radius)
  Skin.Fill(Skin.Soft(frame, nil, radius or 6), tone)

  return Skin.Edge(frame)
end

-- a white sign in a tone
local function Sign(parent, name, size, tone, layer)
  local sign = parent:CreateTexture(nil, layer or "OVERLAY")

  sign:SetTexture(ART .. name)
  sign:SetWidth(size)
  sign:SetHeight(size)

  return Skin.Fill(sign, tone or "soft")
end

-- what lies behind a row that's picked, or that the mouse is on
local function Glow(row, layer, high, tone, alpha)
  local piece = Skin.Soft(row, layer, nil, 0, 2, 1)

  if piece.Bend then
    piece:Bend(high - 2)
  end

  return Skin.Fill(piece, tone, alpha)
end

-- a thin line at the lower edge of a row
local function Under(row)
  local line = row:CreateTexture(nil, "BACKGROUND")

  line:SetPoint("BOTTOMLEFT", 8, 0)
  line:SetPoint("BOTTOMRIGHT", -8, 0)
  line:SetHeight(1)
  Skin.Hair(line, true)

  return Skin.Fill(line, "line", 0.07)
end

-- The size of the words. Bull Necessities by Moophisto has a setting for that, and as long as it's there, that one counts.

local labels = setmetatable({}, { __mode = "k" })
local part = 1                          -- 1.2 is a fifth larger

-- the other addon, when it's there
local function Suite()
  local suite = _G.BullNecessities

  return type(suite) == "table" and suite or nil
end

local function TextSize()
  local suite = Suite()
  local percent = MR.db.textsize

  if suite then
    percent = type(suite.TextSize) == "function" and suite.TextSize() or 100
  end

  return max(SIZES[1], min(SIZES[2], tonumber(percent) or 100))
end

-- Larger words in the same place. One line gets no higher than the row that it's in, and what's too wide gets smaller instead of ending in three dots.
local function Fit(label)
  local file, now, flags = label:GetFont()

  if not file then
    return
  end

  local plain = label.plain or now
  -- headings are large already, so they only grow half as much
  local size = floor(plain * (plain >= 16 and 1 + (part - 1) / 2 or part) + 0.5)

  label.plain = plain

  if label.one then
    if label.low then
      size = max(plain, min(size, label.low - 3))
    end

    label:SetFont(file, size, flags)

    if label.room > 0 then
      label:SetWidth(0)

      while size > plain * 0.8 and label:GetStringWidth() > label.room do
        size = size - 0.5
        label:SetFont(file, size, flags)
      end

      label:SetWidth(label.room)
    end

    label:SetHeight(size + 2)
  elseif abs(size - now) > 0.1 then
    label:SetFont(file, size, flags)
  end
end

local function Size(label)
  local write = label.SetText

  function label:SetText(text)
    if text ~= self.says then
      self.says = text
      write(self, text)
      Fit(self)
    end
  end

  labels[label] = true

  return label
end

-- after somebody has picked another size
local function Refit()
  part = TextSize() / 100

  for label in pairs(labels) do
    if label.says or label.box then
      Fit(label)
    end
  end

  MR.Changed()
end

-- words with as many lines as they need
local function Label(parent, font, x, y, width, justify)
  local text = MooSize.Text(parent, font)

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")

  return Size(text)
end

-- One line. y: where its middle is, so larger words grow up and down alike, or nil for the middle of the parent. low: how high the row is that it's in.
local function Line(parent, font, x, y, width, justify, low)
  local text = MooSize.Text(parent, font)

  if y then
    text:SetPoint("LEFT", parent, "TOPLEFT", x, y)
  else
    text:SetPoint("LEFT", x, 0)
  end

  text.one, text.room, text.low = true, width, low
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")

  return Size(text)
end

-- title, text: words, or functions that give them. It shows on a button that's off, too, because that's when people wonder.
local function Tip(frame, title, text)
  if frame.SetMotionScriptsWhileDisabled then
    frame:SetMotionScriptsWhileDisabled(true)
  end

  frame:SetScript("OnEnter", function(self)
    local words = type(text) == "function" and text() or type(text) == "string" and text or nil

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(type(title) == "function" and title() or title, 1, 0.82, 0.4, 1, 1)

    if words then
      GameTooltip:AddLine(words, 1, 1, 1, 1)
    end

    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The looks of a button, the same as in Bull Necessities by Moophisto: its tone, how much of it, and the tone of the words. "main" is what brings you on, and there's only one of it in one place.
-- "danger" can't be undone. One that's switched off has no ground at all.
local LOOKS = { main = { "gold", 1, "ongold" }, plain = { "raised", 1, "ink" }, quiet = { "raised", 0.55, "ink" }, danger = { "bad", 0.2, "bad" }, off = { "raised", 0, "faint" },
  tab = { "raised", 0, "soft" }, tabon = { "raised", 1, "ink" } }

local function Paint(button)
  local one = LOOKS[button.isOff and "off" or button.look]

  Skin.Fill(button.back, one[1], one[2])
  Skin.Ink(button.label, one[3])

  if button.sign then
    Skin.Fill(button.sign, one[3])
  end
end

local function Style(button, look)
  if button.look ~= look then
    button.look = look
    Paint(button)
  end

  return button
end

local function Enable(button, on)
  on = on and true or false

  if on == (button.isOff or false) then
    button.isOff = not on or nil

    if on then
      button:Enable()
    else
      button:Disable()
    end

    Paint(button)
  end
end

local function Push(parent, text, x, y, width, onClick, look, high)
  local button = CreateFrame("Button", nil, parent)

  high = high or 22
  button:SetWidth(width)
  button:SetHeight(high)
  button:SetPoint("TOPLEFT", x, y)
  button.back, button.lit = Skin.Soft(button), Skin.Fill(Skin.Soft(button, "HIGHLIGHT"), "veil")

  for _, piece in ipairs({ button.back, button.lit }) do
    if piece.Bend then
      piece:Bend(high)
    end
  end

  button.label = Line(button, look == "main" and high > 24 and "GameFontHighlight" or "GameFontHighlightSmall", 4, nil, width - 8, "CENTER", high)

  function button:SetText(words)
    self.label:SetText(words)
  end

  button:SetText(text)
  button:SetScript("OnClick", function(...)
    PlaySound("igMainMenuOptionCheckBoxOn")
    onClick(...)
  end)

  return Style(button, look or "plain")
end

-- a small one with only a sign on it
local function Signed(parent, name, size, onClick, x, y, look, high)
  local button = Push(parent, "", 0, 0, high or 22, onClick, look or "quiet", high)

  button:ClearAllPoints()
  button:SetPoint("TOPRIGHT", x, y)
  button.sign = Sign(button, name, size, "soft")
  button.sign:SetPoint("CENTER")

  return button
end

-- A line to write in. hint: what stands there as long as it's empty.
local function Input(name, parent, x, y, width, letters, numbers, onChange, hint)
  local box = CreateFrame("EditBox", name, parent)

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetFontObject(MooSize.Font("ChatFontSmall"))
  box:SetTextInsets(7, 6, 0, 0)
  -- it gets larger with the words, too
  box.box, box.one, box.room, box.low = true, nil, 0, 20
  labels[box] = true
  Fit(box)

  local edge = Back(box, "sunk", 5)

  if numbers then
    box:SetNumeric(true)
  end

  if hint then
    box.hint = Line(box, "GameFontDisableSmall", 8, nil, width - 14, "LEFT", 20)
    box.hint:SetText(hint)
  end

  -- golden around it while somebody writes there
  local function Rim(tone, alpha)
    for _, line in ipairs(edge) do
      Skin.Fill(line, tone, alpha)
    end
  end

  box:SetScript("OnEditFocusGained", function() Rim("gold", 0.8) end)
  box:SetScript("OnEditFocusLost", function() Rim("line") end)
  box:SetScript("OnTextChanged", function(self)
    if self.hint then
      Show(self.hint, self:GetText() == "")
    end

    onChange(self)
  end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

  return box
end

-- a box for a tick, or a round one for a choice, with its text next to it
local function Tick(parent, x, y, width, round, onClick)
  local tick = CreateFrame("CheckButton", nil, parent)
  local check = tick.SetChecked

  tick:SetWidth(width + 21)
  tick:SetHeight(18)
  tick:SetPoint("TOPLEFT", x, y)

  if width > 0 then
    Skin.Fill(Skin.Soft(tick, "HIGHLIGHT", 4, 3), "veil")
  end

  local parts = { round and Sign(tick, "Dot", 12, "sunk", "BACKGROUND") or Sign(tick, "Soft", 12, "sunk", "BACKGROUND"), Sign(tick, round and "Ring" or "Box", 14, "faint", "BORDER") }

  tick.mark = round and Sign(tick, "Dot", 8, "ink") or Sign(tick, "Tick", 11, "ink")
  parts[3] = tick.mark

  for _, piece in ipairs(parts) do
    piece:SetPoint("CENTER", tick, "LEFT", 7, 0)
  end

  tick.mark:Hide()
  tick.label = Line(tick, "GameFontHighlightSmall", 21, nil, width, "LEFT", 18)

  function tick:SetChecked(on)
    check(self, on)
    Show(self.mark, on)
  end

  tick:SetScript("OnClick", function(self)
    -- one of several stays the one that's picked
    self:SetChecked(round or self:GetChecked())
    PlaySound("igMainMenuOptionCheckBoxOn")
    onClick(self)
  end)

  return tick
end

-- A thin bar: bar:Set(part of it that's full, is it done?). It's gray, and green when it's done. y: of its upper edge, or nil for the middle of the parent.
local function Meter(parent, x, y, width, high)
  local function Strip(under, left, top)
    local one = CreateFrame("Frame", nil, under)

    one:SetPoint(top and "TOPLEFT" or "LEFT", left, top or 0)
    one:SetWidth(width)
    one:SetHeight(high)
    one.back = Skin.Soft(one)

    if one.back.Bend then
      one.back:Bend(high)
    end

    return one
  end

  local bar = Strip(parent, x, y)
  local full = Strip(bar, 0, 0)

  Skin.Fill(bar.back, "sunk")

  function bar:Set(much, done)
    Skin.Fill(full.back, done and "good" or "faint")
    much = max(0, min(1, much))
    Show(full, much > 0)
    full:SetWidth(max(high, width * much))
  end

  return bar
end

-- Three lines in the corner where the size changes, as in Bull Necessities by Moophisto. The picture is a line from left to right, turned by an eighth here: what's outside of it stays clear.
local function Grip(parent)
  local grip = CreateFrame("Button", nil, parent)

  grip:SetPoint("BOTTOMRIGHT", -1, 1)
  grip:SetWidth(13)
  grip:SetHeight(13)
  grip:SetFrameLevel(parent:GetFrameLevel() + 20)

  for index = 1, 3 do
    local line = Sign(grip, "Thread", 1, "faint", "ARTWORK")
    local side = index * 3.64           -- how far it goes to the left, and up
    local wide = 7
    local box = (side + wide * 0.7071) / 2
    local long, across = 0.7071 * 2 * box / (side * 1.4142), 0.7071 * 2 * box / wide

    line:SetTexCoord(0.5, 0.5 - across, 0.5 - long, 0.5, 0.5 + long, 0.5, 0.5, 0.5 + across)
    line:SetWidth(2 * box)
    line:SetHeight(2 * box)
    line:SetPoint("CENTER", grip, "BOTTOMRIGHT", -1 - side / 2, 1 + side / 2)
  end

  return grip
end

-- What opens over the window: a list, or the few settings. A click anywhere else closes it again.
local shield

local function Popup(frame, owner)
  if not shield then
    shield = CreateFrame("Button", nil, window)
    shield:SetAllPoints(UIParent)
    shield:SetFrameStrata("FULLSCREEN")
    shield:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    shield:SetScript("OnClick", function() shield.over:Hide() end)
  end

  if shield.over and shield.over ~= frame then
    shield.over:Hide()
  end

  shield.over, frame.owner = frame, owner
  shield:Show()
  frame:Show()
end

local function Over(tone)
  local frame = CreateFrame("Frame", nil, window)

  frame:SetFrameStrata("FULLSCREEN_DIALOG")
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:Hide()
  frame:SetScript("OnHide", function() shield:Hide() end)
  Back(frame, tone)

  return frame
end

-- The list that opens under a picker. options: { text, value }, ...

local ITEM, RIM = 22, 4                 -- the height of one line, and the room around them

-- value: what's picked now. ticks: is there one that can be?
local function OpenMenu(owner, options, onPick, value, ticks)
  menu = menu or Over("card")
  menu.rows = menu.rows or {}

  if menu:IsShown() and menu.owner == owner then
    menu:Hide()
    return
  end

  local wide = max(owner:GetWidth(), 150)

  for index = 1, max(#options, #menu.rows) do
    local row, option = menu.rows[index], options[index]

    if not row then
      row = CreateFrame("Button", nil, menu)
      row:SetHeight(ITEM)
      row:SetPoint("TOPLEFT", RIM, -RIM - (index - 1) * ITEM)
      row:SetPoint("TOPRIGHT", -RIM, -RIM - (index - 1) * ITEM)
      row.text = Line(row, "GameFontHighlightSmall", 22, nil, 100, "LEFT", ITEM)
      row.mark = Sign(row, "Tick", 10, "goldink")
      row.mark:SetPoint("LEFT", 7, 0)
      Glow(row, "HIGHLIGHT", ITEM, "veil", 0.1)
      row:SetScript("OnClick", function(self)
        PlaySound("igMainMenuOptionCheckBoxOn")
        menu:Hide()
        menu.onPick(self.value)
        MR.Changed()
      end)
      menu.rows[index] = row
    end

    if option then
      row.text:ClearAllPoints()
      row.text:SetPoint("LEFT", ticks and 22 or 10, 0)
      row.text.room = wide - 2 * RIM - (ticks and 28 or 16)
      row.text.says = nil
      row.text:SetText(option[1])
      row.value = option[2]
      Show(row.mark, ticks and option[2] == value)
    end

    Show(row, option)
  end

  menu.onPick = onPick
  menu:ClearAllPoints()

  -- one at the lower edge of the window opens upwards
  if owner.upwards then
    menu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 3)
  else
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -3)
  end

  menu:SetWidth(wide)
  menu:SetHeight(#options * ITEM + 2 * RIM)
  Popup(menu, owner)
end

-- get(): what's picked
local function Picker(parent, x, y, width, options, get, onPick)
  local picker = Push(parent, "", x, y, width, function(self) OpenMenu(self, options(), onPick, get(), true) end, "plain", 20)

  picker.text = picker.label
  picker.label:ClearAllPoints()
  picker.label:SetPoint("LEFT", 8, 0)
  picker.label.room = width - 28
  picker.label:SetWidth(width - 28)
  picker.label:SetJustifyH("LEFT")
  Sign(picker, "Down", 9, "soft"):SetPoint("RIGHT", -7, 0)
  picker:SetScript("OnHide", function(self)
    if menu and menu.owner == self then
      menu:Hide()
    end
  end)

  return picker
end

-- The few settings that this window has. With Bull Necessities by Moophisto there are none here: its own ones are for all windows, this one included.

local function Dark(on)
  MR.db.light = not on
  Skin.Set(on and "dark" or "light")
end

-- right after the login, and when another one of Moophisto's addons switches
function MR.Dress()
  if Suite() then
    return
  elseif MR.db.light ~= nil then
    Skin.Set(MR.db.light and "light" or "dark")
  end

  Skin.Heard(function(mode)
    if not Suite() then
      MR.db.light = mode == "light"
    end

    if looks then
      looks:Fill()
    end
  end)
end

local function OpenLooks(owner, which)
  local suite = Suite() and rawget(SlashCmdList, "BULLNECESSITIES")

  if Suite() then
    if suite then
      suite(which == "RightButton" and "light" or "settings")
    end

    return
  elseif which == "RightButton" then
    return Dark(Skin.Mode() == "light")
  elseif looks and looks:IsShown() then
    return looks:Hide()
  elseif not looks then
    looks = Over("card")
    looks:SetWidth(236)
    looks:SetHeight(76)
    looks.light = Tick(looks, 12, -12, 190, false, function(self) Dark(not self:GetChecked()) end)
    looks.light.label:SetText("Light windows")
    Tip(looks.light, "Light windows", "All of Moophisto's windows are bright then, with dark words. What lies over the game itself stays dark.")
    Line(looks, "GameFontHighlightSmall", 12, -53, 110, "LEFT", 24):SetText("Size of the words")

    local function Step(way)
      return function()
        MR.db.textsize = max(SIZES[1], min(SIZES[2], TextSize() + way * SIZES[3]))
        Refit()
        looks:Fill()
      end
    end

    looks.more = Signed(looks, "Plus", 10, Step(1), -12, -43, "plain", 20)
    looks.size = Line(looks, "GameFontHighlightSmall", 154, -53, 46, "CENTER", 24)
    looks.less = Signed(looks, "Minus", 10, Step(-1), -84, -43, "plain", 20)

    for _, button in ipairs({ looks.less, looks.more }) do
      Tip(button, "Size of the words", "Larger or smaller words in the same window. To make everything bigger, pull at the lower right corner of the window.")
    end

    function looks:Fill()
      self.light:SetChecked(Skin.Mode() == "light")
      self.size:SetText(TextSize() .. "%")
      Enable(self.less, TextSize() > SIZES[1])
      Enable(self.more, TextSize() < SIZES[2])
    end
  end

  looks:Fill()
  looks:ClearAllPoints()
  looks:SetPoint("TOPRIGHT", owner, "BOTTOMRIGHT", 0, -6)
  Popup(looks, owner)
end

-- A question with two buttons.

-- how big all windows are that have no size of their own: Bull Necessities by Moophisto has a setting for that
local function All()
  local suite = Suite()

  return suite and type(suite.WindowSize) == "function" and suite.WindowSize() or 100
end

-- A window that can be dragged anywhere and stays where it was left, even after a logout, and whose size can be changed at its corner. x, y: how far from the middle of the screen it is
-- before that. Places are in the units of the screen.
local function Drag(frame, name, x, y)
  MR.db.places = type(MR.db.places) == "table" and MR.db.places or {}

  local at, size = MR.db.places[name], "big_" .. name

  local function Keep(self)
    local middleX, middleY = self:GetCenter()
    local k = MooSize.K(self)

    -- folded up: where the middle of the whole window would be
    if self.folded then
      middleX, middleY = self:Middle()
    end

    if middleX then
      MR.db.places[name] = { floor(middleX * k + 0.5), floor(middleY * k + 0.5) }
    end
  end

  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    Keep(self)
  end)
  MooSize.Window(frame, { all = All, get = function() return MR.db.places[size] end, set = function(percent) MR.db.places[size] = percent end, after = function(self, done)
    if done then
      Keep(self)
    end
  end })

  local k = MooSize.K(frame)

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local left, low = MooSize.Inside(at[1], at[2])

    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", left / k, low / k)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", x / k, y / k)
  end
end

-- What somebody doesn't want to be asked any more: the key of a question -> true. /mooranks ask brings all of them back.
local function Unasked()
  MR.db.unasked = MR.db.unasked or {}

  return MR.db.unasked
end

-- key: what it's about, for the tick that makes it the last time. look: how the yes looks. no: the words on the other button
local function Ask(key, title, text, yes, run, look, no)
  if menu then
    menu:Hide()
  end

  if key and Unasked()[key] then
    run()
    MR.Changed()
    return
  end

  if not question then
    question = CreateFrame("Frame", "MooRanksQuestion", UIParent)
    question:SetWidth(400)
    question:SetHeight(160)
    question:SetFrameStrata("FULLSCREEN_DIALOG")
    Drag(question, "question", 0, 60)
    Back(question, "ground", 8)
    tinsert(UISpecialFrames, "MooRanksQuestion")
    question.title = Line(question, "GameFontHighlight", 20, -24, 360)
    question.text = Skin.Ink(Label(question, "GameFontHighlightSmall", 20, -42, 360), "soft")
    question.never = Tick(question, 20, 0, 330, false, function() end)
    question.never.label:SetText("Never ask this again")
    question.never:ClearAllPoints()
    question.never:SetPoint("BOTTOMLEFT", 20, 50)
    Tip(question.never, "Never ask this again", "It's always done from then on, right after your click. /mooranks ask brings all questions back.")
    question.yes = Push(question, "", 0, 0, 176, function()
      question:Hide()

      if question.never:GetChecked() then
        Unasked()[question.key] = true
      end

      question.run()
      MR.Changed()
    end, "main", 26)
    question.no = Push(question, "Cancel", 0, 0, 176, function() question:Hide() end, "quiet", 26)
    question.yes:ClearAllPoints()
    question.yes:SetPoint("BOTTOMLEFT", 20, 16)
    question.no:ClearAllPoints()
    question.no:SetPoint("BOTTOMRIGHT", -20, 16)
  end

  question.run, question.key = run, key
  question.never:SetChecked(false)
  -- what can't be taken back is asked every time
  Show(question.never, key)
  question.title:SetText(title)
  question.text:SetText(text)
  question.yes:SetText(yes)
  Style(question.yes, look or "main")
  question.no:SetText(no or "Cancel")
  question:SetHeight(question.text:GetHeight() + (key and 132 or 104))
  question:Show()
end

-- Words

local function Time(seconds)
  if seconds < 50 then
    return format("about %d seconds", max(5, floor(seconds / 5 + 0.5) * 5))
  elseif seconds < 90 then
    return "about a minute"
  end

  return format("about %d minutes", floor(seconds / 60 + 0.5))
end

local function Away(member)
  if member.online then
    return GREEN .. "online|r"
  elseif member.away < 1 then
    return "today"
  elseif member.away < 60 then
    return MR.Plural(floor(member.away), "day")
  elseif member.away < 730 then
    return MR.Plural(floor(member.away / 30), "month")
  end

  return MR.Plural(floor(member.away / 365), "year")
end

local function List(names)
  if #names < 2 then
    return names[1] or ""
  end

  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

-- The ranks

-- a rank that nobody is in, and that isn't the one above the new rank
local function EmptyRanks(below)
  local list = {}

  for index = 2, MR.RankCount() do
    if index ~= below and MR.CountIn(index) == 0 then
      list[#list + 1] = index
    end
  end

  return list
end

local function OpenForm(what)
  form = what
  chosen = form and (form.below or form.rank) or chosen

  if form and form.kind == "new" then
    form.empty = MR.RankCount() >= MR.MOST and EmptyRanks(form.below)[1] or nil
    ranks.form.name:SetText("")
    ranks.form.name:SetFocus()
  elseif form then
    -- two of the same after a crash: the members of the second one belong into the one above it, see Hint
    form.up = form.rank == MR.RankCount() or form.rank - 1 == MR.Twins()
  end

  MR.Changed()
end

-- A click on a rank picks it. A new one that's being filled in comes below that one then, and removing another one begins again.
local function PickRank(index)
  chosen = index

  if form and form.kind == "new" and form.below ~= index then
    form.below = index

    if form.empty == index or not form.empty and MR.RankCount() >= MR.MOST then
      form.empty = MR.RankCount() >= MR.MOST and EmptyRanks(index)[1] or nil
    end
  elseif form and form.kind == "remove" and form.rank ~= index then
    form = nil
  end

  MR.Changed()
end

-- the ranks whose rights the new one can start with: { number, what it is }
local function Models()
  local list = {}
  local below, count = form.below, MR.RankCount()

  if below < count and below + 1 ~= form.empty then
    list[#list + 1] = { below + 1, "the rank below it" }
  end

  if below > 1 then
    list[#list + 1] = { below, "the rank above it" }
  end

  if form.empty then
    list[#list + 1] = { form.empty, "as they are now" }
  end

  return list
end

local function CleanName()
  return strtrim((ranks.form.name:GetText():gsub("[|\n]", "")))
end

local NAMELESS = "Give it a name first"

-- the work that the form describes, or nil and what's missing
local function Planned()
  if form.kind == "remove" then
    return MR.PlanRemove(form.rank, form.up)
  end

  local name = CleanName()

  if MR.RankCount() >= MR.MOST and not form.empty then
    return nil, format("Your guild has %d ranks, the game doesn't allow more. Remove one first, or empty one: then the new rank can take "
      .. "its place.", MR.MOST)
  end

  -- twice the same name, and later nobody can tell them apart. One that only goes to another place keeps its own.
  for index = 1, name ~= "" and MR.RankCount() or 0 do
    if index ~= form.empty and MR.RankName(index):lower() == name:lower() then
      return nil, "There's a rank with this name already."
    end
  end

  return MR.PlanNew(form.below, name, form.like, form.empty), name == "" and NAMELESS or nil
end

-- an empty rank whose place the new one takes, so that it's gone. Not when it's only that one that goes somewhere else.
local function Replaced()
  return form.kind == "new" and form.empty and CleanName():lower() ~= MR.RankName(form.empty):lower() and MR.RankName(form.empty) or nil
end

-- what will happen, in words, how many members have to be moved, and how long that takes
local function Describe(work)
  local moving, up = {}, nil

  for _, step in ipairs(work.steps) do
    if step[1] == "write" and type(step[3]) == "number" then
      moving[#moving + 1] = step[3]
      up = step[2] < step[3]
    end
  end

  table.sort(moving)

  local who = {}

  for index, rank in ipairs(moving) do
    who[index] = MR.RankName(rank)
  end

  local moves = MR.Moves(work)
  local lines = {}

  if #moving > 0 then
    lines[1] = format("%s %s one place %s, with name, rights and members. %s", #moving > 3
      and format("The %d ranks from %s to %s", #moving, who[1], who[#who]) or List(who), #moving == 1 and "goes" or "go", up and "up"
      or "down", work.kind == "remove" and "Everybody else keeps their rank." or "So nobody gets another rank.")
  end

  return table.concat(lines, "\n\n"), moves, moves > 0 and Time(MR.Seconds(work, moves)) or nil
end

local function Message(work)
  if work.kind == "new" then
    return format("MooRanks: I'm adding the rank %s. You may see lines that say you were promoted or demoted, but everybody keeps their "
      .. "rank and their rights.", work.new.name)
  end

  return format("MooRanks: I'm removing the rank %s, its members go to %s. You may see lines that say you were promoted or demoted, but "
    .. "everybody else keeps their rank and their rights.", work.name, work.other)
end

local function StartForm()
  local work, problem = Planned()

  if not work or problem or not IsGuildLeader() then
    return
  end

  local _, moves = Describe(work)

  form = nil
  ranks.form.name:ClearFocus()
  MR.Start(work, tell and moves > 0 and Message(work) or nil)
end

local FOOT = 58                         -- the tick and the buttons at the lower edge of the panel, they never move

-- puts the parts of the panel under each other, those that show
local function Flow(parts)
  local y = -12

  for _, part in ipairs(parts) do
    if part[1]:IsShown() then
      part[1]:ClearAllPoints()
      part[1]:SetPoint("TOPLEFT", part[3] or 12, y)
      y = y - part[1]:GetHeight() - part[2]
    end
  end

  return y
end

-- what the panel says while there is nothing to fill in
local function Hint(job, running)
  if not IsGuildLeader() then
    return "Only for the guild leader", "Only the leader of the guild can add and remove ranks, the game doesn't let anybody else do that."
      .. "\n\nIf your rank may promote or demote, you can do that for many members at once on the Members page."
  elseif running then
    return "MooRanks is working", "You can close this window and play on, it keeps going. /mr shows how far it is.\n\nPlease don't "
      .. "promote, demote or change any ranks yourself until it's done." .. (job.kind ~= "move" and "\n\nTwo ranks have the same name "
      .. "for a while. That's how it should be: one is being emptied into the other." or "")
  elseif job then
    return "It isn't done yet", (job.paused and job.paused .. "\n\n" or "") .. "Continue goes on where it stopped." .. (job.kind == "new" and "\n\nPut it back takes back what was done "
      .. "so far, and the new rank is gone again." or "") .. (job.kind ~= "move" and "\n\nNobody has lost anything meanwhile. If two "
      .. "ranks have the same name now, they also have the same rights." or "")
  end

  local twin = MR.RankCount() > MR.FEWEST and MR.Twins()

  if twin then
    return "Was something interrupted?", format("Rank %d and %d are both called %s and have the same rights. That's what is left when the "
      .. "game crashes in the middle of a change.\n\nTo repair it, click rank %d, press Remove and let its members go to the one above. "
      .. "Then everything is in order, and you can start again.\n\nIf you want two ranks like that, never mind.", twin, twin + 1,
      MR.RankName(twin), twin + 1)
  end

  return "New ranks", "Click a rank, then \"New rank below\" in its row. MooRanks puts the new one right there. The ranks below make room, and "
    .. "everybody keeps the name and the rights of their rank.\n\nThe game itself can only add ranks at the end of the list."
end

local function RefreshForm(busy)
  local f = ranks.form
  local job, running = MR.Job()
  local isNew = form and form.kind == "new"
  local on = form and not busy and IsGuildLeader()

  Show(f.count, on)
  Show(f.gone, on)
  Show(f.nameLabel, on and isNew)
  Show(f.name, on and isNew)
  Show(f.choose, on)
  Show(f.tell, on)
  Show(f.start, on)
  Show(f.cancel, on)
  Show(f.placeLabel, on and isNew and (form.empty or #EmptyRanks(form.below) > 0))
  Show(f.place, on and isNew and (form.empty or #EmptyRanks(form.below) > 0))

  for _, choice in ipairs(f.choices) do
    choice:Hide()
  end

  -- as long as the strip isn't there, the panel can have its place
  f:SetHeight(job and DEEP or DEEP + STRIP)
  Show(f.time, on)
  Show(f.about, on)

  if not on then
    local title, text = Hint(job, running)

    f.title:SetText(title)
    f.text:SetText(text)
    Show(f.text, true)
    -- and then it's only as high as its words
    f:SetHeight(4 - Flow({ { f.title, 8 }, { f.text, 8 } }))
    return
  end

  local choices = {}

  if isNew then
    local models = Models()
    local known

    for index, model in ipairs(models) do
      choices[index] = { MR.RankName(model[1]) .. SOFT .. ", " .. model[2] .. "|r", model[1] }
      known = known or model[1] == form.like
    end

    if not known then
      form.like = models[1] and models[1][1]
    end

    f.title:SetText("New rank below " .. MR.RankName(form.below))
    f.choose:SetText("Starts with the same rights as")
    f.place.text:SetText(form.empty and "Use " .. MR.RankName(form.empty) or "Add a rank")
    f.start:SetText(Replaced() and "Replace " .. Replaced() or form.empty and "Move it there" or "Add this rank")
  elseif MR.CountIn(form.rank) == 0 then
    form.up = form.rank == MR.RankCount()
    f.title:SetText("Remove " .. MR.RankName(form.rank))
    f.choose:SetText("Nobody is in it.")
    f.start:SetText("Remove this rank")
  else
    if form.rank < MR.RankCount() then
      choices[1] = { MR.RankName(form.rank + 1) .. SOFT .. ", the one below|r", false }
    end

    if form.rank > 2 then
      choices[#choices + 1] = { MR.RankName(form.rank - 1) .. SOFT .. ", the one above|r", true }
    end

    f.title:SetText("Remove " .. MR.RankName(form.rank))
    f.choose:SetText(format("Its %s go to", MR.Plural(MR.CountIn(form.rank), "member")))
    f.start:SetText("Remove this rank")
  end

  local parts = { { f.title, 10 }, { f.nameLabel, 4 }, { f.name, 12 }, { f.placeLabel, 4 }, { f.place, 12 }, { f.choose, 4 } }

  for index, choice in ipairs(choices) do
    local button = f.choices[index]

    button.value = choice[2]
    button.label:SetText(choice[1])
    button:SetChecked(choice[2] == (isNew and form.like or not isNew and form.up))
    button:Show()
    parts[#parts + 1] = { button, index == #choices and 12 or 2 }
  end

  local work, problem = Planned()
  local words, moves, time = "", 0, nil

  if work then
    words, moves, time = Describe(work)
  end

  -- the number that matters stands on its own, and what can't be undone is orange
  f.count:SetText(not work and "" or moves == 0 and "Nobody moves" or MR.Plural(moves, "member"))
  Skin.Ink(f.count, moves > MANY and "warn" or "ink")
  f.time:SetText(moves > 0 and time .. ", a line in chat for each" or "")
  f.gone:SetText(not work and "" or Replaced() and format("%s%s is gone then with its rights, the new rank takes its place.|r", ORANGE, Replaced())
    or form.kind == "remove" and format("%s%s and its rights are gone for good then.|r", ORANGE, MR.RankName(form.rank)) or "")
  Show(f.count, work)
  Show(f.time, work and moves > 0)
  Show(f.gone, f.gone:GetText() ~= "")
  f.words, f.problem = words, problem
  -- a name that's missing says so itself, in the empty field
  f.text:SetText(problem and problem ~= NAMELESS and ORANGE .. problem .. "|r" or "")
  Show(f.text, f.text.says ~= "")
  Show(f.about, work and words ~= "")
  f.tell:SetChecked(tell)
  Style(f.start, isNew and "main" or "danger")
  Enable(f.start, work and not problem)
  parts[#parts + 1] = { f.count, 2 }
  parts[#parts + 1] = { f.time, 8 }
  parts[#parts + 1] = { f.gone, 8 }
  parts[#parts + 1] = { f.text, 8 }

  -- with larger words all of that can be too much for the panel: then the small ones get smaller again, as far as it takes
  for _, label in ipairs({ f.text, f.gone, f.choose, f.placeLabel, f.nameLabel, f.time }) do
    Fit(label)
  end

  for _, label in ipairs({ f.text, f.gone, f.choose, f.placeLabel, f.nameLabel, f.time }) do
    local file, size, flags = label:GetFont()

    while -Flow(parts) > f:GetHeight() - FOOT and size > label.plain do
      size = size - 1
      label:SetFont(file, size, flags)
    end
  end

  Flow(parts)
end

-- only the picked rank and the one that the mouse is on have buttons
local function Buttons()
  local leader = IsGuildLeader()

  for index, row in ipairs(ranks.rows) do
    local on = leader and (index == chosen or index == under)

    Show(row.add, on)
    -- only the one that's picked is gold, the one below the mouse isn't
    Style(row.add, index == chosen and "main" or "plain")
    Show(row.remove, on and index > 1)
  end
end

-- why they're off, or nil
local function Resting()
  return MR.Job() and "Something else isn't done yet, see below." or nil
end

local function RefreshRanks(busy)
  local count, leader = MR.RankCount(), IsGuildLeader()
  local job, running, note = MR.Job()
  -- two ranks have the same name meanwhile: which one empties?
  local from, to = nil, nil
  local most = 1

  if job and running and note then
    from, to = note:match("from place (%d+) to (%d+)")
    from, to = tonumber(from), tonumber(to)
  end

  for index = 1, count do
    most = max(most, MR.CountIn(index))
  end

  chosen = max(1, min(chosen, count))

  local high = count > FEW and TIGHT or RANK

  if ranks.high ~= high then
    ranks.high = high

    for index, row in ipairs(ranks.rows) do
      row:SetHeight(high)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", SIDE, -20 - (index - 1) * high)

      for _, piece in ipairs({ row.lit, row.veil }) do
        if piece.Bend then
          piece:Bend(high - 2)
        end
      end

      for _, label in ipairs({ row.number, row.name, row.word, row.members }) do
        label.low = high
        Fit(label)
      end
    end
  end

  for index, row in ipairs(ranks.rows) do
    if index <= count then
      local members = MR.CountIn(index)

      row.number:SetText(index)
      row.name:SetText(MR.RankName(index))
      row.members:SetText(members)
      row.share:Set(members / most)
      row.word:SetText(index == from and (to > from and "moving down" or "moving up") or "")
      Show(row.share, index ~= from)
      row:EnableMouse(leader and true or false)
      Enable(row.add, not busy)
      Enable(row.remove, not busy and count > MR.FEWEST)
      -- while it works, the one that empties is the one to look at
      Show(row.lit, leader and index == (from or chosen))
      Show(row.hair, index < count)
      row:Show()
    else
      row:Hide()
    end
  end

  ranks.hint:SetText(leader and count <= MR.FEWEST and "A guild needs at least 5 ranks, so none can be removed right now." or "")
  ranks.hint:ClearAllPoints()
  ranks.hint:SetPoint("TOPLEFT", SIDE + 30, -20 - count * high - 8)
  Buttons()
  RefreshForm(busy)
end

local function BuildRanks()
  ranks = CreateFrame("Frame", nil, window)
  ranks:SetPoint("TOPLEFT", 0, TOP)
  ranks:SetWidth(WIDTH)
  ranks:SetHeight(DEEP)
  ranks.rows = {}
  Skin.Ink(Line(ranks, "GameFontHighlightSmall", SIDE + 30, -10, 100), "soft"):SetText("Rank")
  Skin.Ink(Line(ranks, "GameFontHighlightSmall", SIDE + 156, -10, 92, "RIGHT"), "soft"):SetText("Members")

  for index = 1, MR.MOST do
    local row = CreateFrame("Button", nil, ranks)

    row.index = index
    row:SetWidth(LIST)
    row:SetHeight(RANK)
    row:SetPoint("TOPLEFT", SIDE, -20 - (index - 1) * RANK)
    row.lit = Skin.Picked(Glow(row, "BACKGROUND", RANK, "veil"), row)
    row.veil = Glow(row, "HIGHLIGHT", RANK, "veil")
    row.hair = Under(row)
    row.number = Skin.Ink(Line(row, "GameFontDisableSmall", 4, nil, 18, "RIGHT", RANK), "faint")
    row.name = Line(row, "GameFontHighlight", 30, nil, 124, "LEFT", RANK)
    -- how many of them, next to the rank that has the most
    row.share = Meter(row, 158, nil, 52, 4)
    row.word = Skin.Ink(Line(row, "GameFontHighlightSmall", 150, nil, 62, "LEFT", RANK), "warn")
    row.members = Line(row, "GameFontHighlight", 212, nil, 36, "RIGHT", RANK)
    row.add = Push(row, "New rank below", 0, 0, 100, function() OpenForm({ kind = "new", below = index }) end, "main", 20)
    row.remove = Push(row, "Remove", 0, 0, 60, function() OpenForm({ kind = "remove", rank = index }) end, "quiet", 20)
    Tip(row.add, "New rank below", function() return Resting() or "You give it a name first. Nothing happens to your guild yet." end)
    Tip(row.remove, "Remove", function()
      return Resting() or MR.RankCount() <= MR.FEWEST and "A guild needs at least 5 ranks, so none can be removed right now."
        or "You pick first where its members go. Nothing happens to your guild yet."
    end)
    row:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      PickRank(index)
    end)

    for place, button in ipairs({ row.add, row.remove }) do
      button:ClearAllPoints()
      button:SetPoint("LEFT", place == 1 and 264 or 368, 0)
    end

    -- from the row to one of its buttons the mouse is still on the row
    for _, piece in ipairs({ row, row.add, row.remove }) do
      piece:HookScript("OnEnter", function()
        under = index
        Buttons()
      end)
      piece:HookScript("OnLeave", function()
        if under == index and not MouseIsOver(row) then
          under = nil
          Buttons()
        end
      end)
    end

    ranks.rows[index] = row
  end

  ranks.hint = Skin.Ink(Label(ranks, "GameFontDisableSmall", 0, 0, LIST - 30), "faint")

  local f = CreateFrame("Frame", nil, ranks)

  f:SetPoint("TOPRIGHT", -SIDE, 0)
  f:SetWidth(FORM)
  f:SetHeight(DEEP)
  Back(f, "card")
  f.title = Label(f, "GameFontHighlight", 12, -12, FORM - 24)
  f.count = Label(f, "GameFontNormalLarge", 12, 0, FORM - 24)
  f.time = Skin.Ink(Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24), "soft")
  f.gone = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  -- what happens to whom, for those who want to know
  f.about = CreateFrame("Frame", nil, f)
  f.about:SetPoint("TOPLEFT", f.count)
  f.about:SetWidth(FORM - 24)
  f.about:SetHeight(36)
  f.about:EnableMouse(true)
  Tip(f.about, function() return f.count:GetText() end, function() return f.words end)
  f.nameLabel = Skin.Ink(Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24), "soft")
  f.nameLabel:SetText("Name")
  f.name = Input("MooRanksName", f, 12, 0, FORM - 24, MR.LETTERS, false, function() MR.Changed() end, "Name of the new rank")
  f.placeLabel = Skin.Ink(Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24), "soft")
  f.placeLabel:SetText("Where it comes from")
  f.place = Picker(f, 12, 0, FORM - 24, function()
    local options = {}

    if MR.RankCount() < MR.MOST then
      options[1] = { "Add a rank" }
    end

    for _, rank in ipairs(EmptyRanks(form.below)) do
      options[#options + 1] = { "Use " .. MR.RankName(rank) .. ", nobody is in it", rank }
    end

    return options
  end, function() return form and form.empty end, function(rank)
    form.empty, form.like = rank, rank

    -- somebody who has added the rank in the game's own window already wants to keep its name
    if rank and CleanName() == "" then
      f.name:SetText(MR.RankName(rank))
    end
  end)
  Tip(f.place, "Where it comes from", "MooRanks can add a rank, or take one that nobody is in. That one is then gone from its old place. "
    .. "Good if you have already added a rank at the end of the list and it only has to go to the right place.")
  f.choose = Skin.Ink(Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24), "soft")
  f.choices = {}

  for index = 1, 3 do
    f.choices[index] = Tick(f, 12, 0, FORM - 46, true, function(self)
      if form.kind == "new" then
        form.like = self.value
      else
        form.up = self.value
      end

      MR.Changed()
    end)
  end

  f.text = Skin.Ink(Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24), "soft")
  f.tell = Tick(f, 12, 0, FORM - 50, false, function(self)
    tell = self:GetChecked() and true or false
    MR.Changed()
  end)
  f.tell.label:SetText("Tell the guild first")
  -- always in the same place above the buttons, so that nothing lies on it
  f.tell:ClearAllPoints()
  f.tell:SetPoint("BOTTOMLEFT", 12, 40)
  f.tell:SetScript("OnEnter", function(self)
    local work = form and Planned()

    if work then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Goes to guild chat")
      GameTooltip:AddLine(Message(work), 1, 1, 1, 1)
      GameTooltip:AddLine("Everybody online also sees a line in chat for each member who is moved, like \"has promoted Bob to Member\". This says why.", 0.8, 0.8, 0.8, 1)
      GameTooltip:Show()
    end
  end)
  f.tell:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.start = Push(f, "", 0, 0, 126, StartForm, "main", 26)
  f.start:ClearAllPoints()
  f.start:SetPoint("BOTTOMLEFT", 12, 12)
  Tip(f.start, function() return f.start.label:GetText() end, function() return f.problem or "It begins right away. You can stop it at any time." end)
  f.cancel = Push(f, "Cancel", 0, 0, 70, function()
    ranks.form.name:ClearFocus()
    OpenForm(nil)
  end, "quiet", 26)
  f.cancel:ClearAllPoints()
  f.cancel:SetPoint("BOTTOMRIGHT", -12, 12)
  ranks.form = f

  -- a button of the picked rank, for the walkthrough
  function ranks.Shown(name)
    local button = ranks.rows[chosen][name]

    return button:IsShown() and button or nil
  end
end

-- The members

-- may you bring them there? The server has the last word.
local function CanGo(member, goal)
  local mine = MR.MyRank()

  if not mine or member.name == UnitName("player") or member.rank <= mine or goal <= mine or goal > MR.RankCount() or goal == member.rank
    or member.rank == 1 then
    return false
  end

  return (goal < member.rank and CanGuildPromote() or goal > member.rank and CanGuildDemote()) and true or false
end

local SORT = {
  name = function(a, b) return a.name < b.name end,
  level = function(a, b) return a.level > b.level end,
  rank = function(a, b) return a.rank < b.rank end,
  away = function(a, b) return a.away > b.away end,
}

local function Fits(member)
  if filter.rank and member.rank ~= filter.rank or member.level < filter.low or filter.high > 0 and member.level > filter.high
    or member.away < filter.away then
    return false
  end

  return filter.words == "" or (member.name .. "\n" .. member.note .. "\n" .. member.officerNote):lower():find(filter.words, 1, true) ~= nil
end

local function Pick()
  shown = {}

  for _, member in ipairs(MR.Members()) do
    if Fits(member) then
      shown[#shown + 1] = member
    end
  end

  local before = SORT[sorting]

  table.sort(shown, function(a, b)
    if before(a, b) then
      return not backwards
    elseif before(b, a) then
      return backwards
    end

    return a.name < b.name
  end)
end

local function Ticked()
  local list = {}

  for _, member in ipairs(MR.Members()) do
    if ticked[member.name] then
      list[#list + 1] = member
    end
  end

  return list
end

-- how many of those with a tick aren't in the list that shows right now
local function Hidden(list)
  local there, hidden = {}, 0

  for _, member in ipairs(shown) do
    there[member.name] = true
  end

  for _, member in ipairs(list) do
    hidden = hidden + (there[member.name or member[1]] and 0 or 1)
  end

  return hidden
end

-- goal: a rank, or how many ranks up (-1) or down (1)
local function MoveTicked(goal, relative)
  local list, cant = {}, 0
  local steps = 0
  local all = Ticked()

  -- the highest ranks first, because with those it matters most
  table.sort(all, function(a, b)
    if a.rank ~= b.rank then
      return a.rank < b.rank
    end

    return a.name < b.name
  end)

  for _, member in ipairs(all) do
    local there = relative and member.rank + goal or goal

    if CanGo(member, there) then
      list[#list + 1] = { member.name, there, member.rank }
      steps = steps + math.abs(there - member.rank)
    elseif there ~= member.rank then
      cant = cant + 1
    end
  end

  if #list == 0 then
    MR.Say(cant > 0 and "none of them can go there. The game only lets you move members below your own rank, and not above the one right "
      .. "below yours." or "they are all in that rank already.")
    return
  end

  local who = MR.Plural(#list, "member")
  local title = relative and format("%s %s by one rank?", goal < 0 and "Promote" or "Demote", who)
    or format("Move %s to %s?", who, MR.RankName(goal))
  local done = relative and (goal < 0 and "Promoted by one rank" or "Demoted by one rank") or "Moved to " .. MR.RankName(goal)
  local names, kinds, count = {}, {}, {}

  for index = 1, min(#list, 8) do
    names[index] = list[index][1]
  end

  -- what they are now and what they become: "30 Veteran become Officer"
  for _, one in ipairs(list) do
    count[one[3]] = (count[one[3]] or 0) + 1
  end

  for rank = 1, MR.RankCount() do
    if count[rank] then
      kinds[#kinds + 1] = format("%s%d %s|r %s |cffffffff%s|r", "|cffffffff", count[rank], MR.RankName(rank), count[rank] == 1 and "becomes" or "become", MR.RankName(relative and rank + goal or goal))
    end
  end

  local hidden = Hidden(list)

  Ask("move", title, format("%s\n\n%s%s\n\nThat takes %s. Everybody online sees a line in chat for each step. You can put it back until you close the window.%s%s", table.concat(kinds, "\n"),
    table.concat(names, ", "), #list > 8 and format(" and %d more", #list - 8) or "", Time(steps * 0.6), hidden > 0 and format("\n\n%s%d of them %s in the list that you see right now.|r",
    ORANGE, hidden, hidden == 1 and "isn't" or "aren't") or "", cant > 0 and format("\n\n%sLeft out: %d that you can't bring there.|r", ORANGE, cant) or ""),
    relative and (goal < 0 and "Promote" or "Demote") or "Move", function()
      ticked = {}
      MR.StartMoves(list, done)
    end)
end

-- Everybody with a tick leaves the guild. It says who that is and how long each of them has been away, longest first, and it asks every time.
local LATELY = 30                       -- days: somebody who was online since then gets a line of his own in the question

local function KickTicked()
  local list, names, lately, online = {}, {}, 0, 0
  local all = Ticked()
  local mine = MR.MyRank() or MR.MOST

  table.sort(all, function(a, b)
    if a.away ~= b.away then
      return a.away > b.away
    end

    return a.name < b.name
  end)

  for _, member in ipairs(all) do
    if member.online then
      online = online + 1
    elseif member.rank > mine and member.name ~= UnitName("player") then
      list[#list + 1] = { member.name }
      lately = lately + (member.away < LATELY and 1 or 0)

      if #names < 12 then
        names[#names + 1] = format("%s %s(%s)|r", member.name, SOFT, Away(member))
      end
    end
  end

  if #list == 0 then
    MR.Say(online > 0 and "all of them are online right now, so nobody was removed. The game's own window does that one by one." or "none of them can be removed. The game only lets you remove members below your own rank.")
    return
  end

  local hidden = Hidden(list)

  Ask(nil, format("Remove %s from the guild?", MR.Plural(#list, "member")), format("%s%s\n\nThey're out of the guild then. That can't be put back: whoever shall come back has to be invited again.%s%s%s",
    table.concat(names, ", "), #list > #names and format(" and %d more", #list - #names) or "",
    lately > 0 and format("\n\n%s%d of them %s online in the last %d days.|r", ORANGE, lately, lately == 1 and "was" or "were", LATELY) or "",
    hidden > 0 and format("\n\n%s%d of them %s in the list that you see right now.|r", ORANGE, hidden, hidden == 1 and "isn't" or "aren't") or "",
    online > 0 and format("\n\n%sLeft out: %d who %s online right now.|r", ORANGE, online, online == 1 and "is" or "are") or ""),
    format("Remove %s", MR.Plural(#list, "member")), function()
      ticked = {}
      MR.StartKicks(list)
    end, "danger")
end

-- why these buttons are off, or nil
local function Barred(what)
  local may = what == "up" and CanGuildPromote() or what == "down" and CanGuildDemote() or what == "go" and (CanGuildPromote() or CanGuildDemote()) or what == "out" and CanGuildRemove()

  if not may then
    return format("Your rank may not %s anybody.", what == "up" and "promote" or what == "down" and "demote" or what == "out" and "remove" or "promote or demote")
  elseif MR.Job() then
    return "Something else isn't done yet, see below."
  end

  return #Ticked() == 0 and "Tick somebody first. Only ranks below yours have a box." or nil
end

local function FillMember(row, member)
  row.member = member

  if not member then
    row:Hide()
    return
  end

  local color = RAID_CLASS_COLORS[member.class or ""]
  local red, green, blue = color and color.r or 0.8, color and color.g or 0.8, color and color.b or 0.8
  -- a dark one gets a little white, so that it can be read on a dark ground, too. On a light one Skin.lua does the rest.
  local white = 0.299 * red + 0.587 * green + 0.114 * blue < 0.4 and 0.3 or 0

  local free = member.name ~= UnitName("player") and member.rank > (MR.MyRank() or MR.MOST)

  row.tick:SetChecked(ticked[member.name] and true or false)
  Show(row.tick, free)
  row.name:SetText(member.name)
  row.name:SetTextColor(red + (1 - red) * white, green + (1 - green) * white, blue + (1 - blue) * white)
  row.level:SetText(member.level > 0 and member.level or "")
  Show(row.chosen, ticked[member.name])
  row.rank:SetText(MR.RankName(member.rank))
  row.away:SetText(Away(member))
  row.note:SetText(member.note ~= "" and member.note or member.officerNote)
  row:Show()
end

local function RefreshPeople(busy, roomy)
  if not picked then
    picked = true
    Pick()
  end

  -- without the strip there's room for a few more
  local rows = roomy and MOST or ROWS
  local last = max(1, #shown - rows + 1)

  first = max(1, min(first, last))

  for index, row in ipairs(people.rows) do
    FillMember(row, index <= rows and shown[first + index - 1] or nil)
    row:SetWidth(WIDTH - 2 * SIDE - (last > 1 and 14 or 0))
    Show(row.hair, index < rows and shown[first + index])
  end

  if people.long ~= rows then
    people.long = rows
    people.slider:SetHeight(rows * LINE)
    people.foot:ClearAllPoints()
    people.foot:SetPoint("TOPLEFT", 0, -50 - rows * LINE)
  end

  people.setting = true
  people.slider:SetMinMaxValues(1, last)
  people.slider:SetValue(first)
  people.setting = false
  people.slider:GetThumbTexture():SetHeight(max(24, min(rows * LINE, floor(rows * LINE * rows / max(1, #shown)))))
  Show(people.slider, last > 1)

  local all = Ticked()
  local count, hidden = #all, Hidden(all)

  people.rank:SetText(filter.rank and MR.RankName(filter.rank) or "Every rank")
  people.count:SetText(hidden > 0 and format("%s%d ticked, %d of them hidden by the filter|r", ORANGE, count, hidden)
    or format("%d ticked, %d shown, %d in the guild", count, #shown, #MR.Members()))

  for name, head in pairs(people.heads) do
    local on = name == sorting

    Skin.Ink(head.text, on and "ink" or "soft")
    Show(head.up, on and backwards)
    Show(head.down, on and not backwards)
  end

  -- a normal member can only look
  Show(people.barred, GetGuildInfo("player") and not CanGuildPromote() and not CanGuildDemote() and not CanGuildRemove())
  Enable(people.up, count > 0 and not busy and CanGuildPromote())
  Enable(people.down, count > 0 and not busy and CanGuildDemote())
  Enable(people.go, count > 0 and not busy and (CanGuildPromote() or CanGuildDemote()))
  Enable(people.out, count > 0 and not busy and CanGuildRemove())
  Show(people.none, #shown == 0)

  for _, button in ipairs({ people.up, people.down, people.go, people.out, people.all, people.clear }) do
    Show(button, not people.barred:IsShown())
  end
end

local function Number(box)
  return tonumber(box:GetText()) or 0
end

local function BuildPeople()
  people = CreateFrame("Frame", nil, window)
  people:SetPoint("TOPLEFT", 0, TOP)
  people:SetWidth(WIDTH)
  people:SetHeight(DEEP)
  people.rows, people.heads = {}, {}

  local function Changed()
    filter.low, filter.high, filter.away = Number(people.low), Number(people.high), Number(people.away)
    filter.words = strtrim(people.words:GetText()):lower()
    first = 1
    MR.Changed()
  end

  people.rank = Picker(people, SIDE, 0, 140, function()
    local options = { { "Every rank" } }

    for index = 1, MR.RankCount() do
      options[#options + 1] = { format("%s (%d)", MR.RankName(index), MR.CountIn(index)), index }
    end

    return options
  end, function() return filter.rank end, function(rank)
    filter.rank, first = rank, 1
  end)

  local function Word(x, width, text)
    Skin.Ink(Line(people, "GameFontHighlightSmall", x, -10, width, "LEFT", 20), "soft"):SetText(text)
  end

  Word(182, 30, "Level")
  people.low = Input("MooRanksLow", people, 214, 0, 30, 2, true, Changed)
  Word(250, 14, "to")
  people.high = Input("MooRanksHigh", people, 266, 0, 30, 2, true, Changed)
  Word(316, 58, "Offline for")
  people.away = Input("MooRanksAway", people, 376, 0, 38, 4, true, Changed)
  Word(420, 72, "days or more")
  people.words = Input("MooRanksWords", people, 510, 0, WIDTH - SIDE - 510, 40, false, Changed, "Name or note")
  Sign(people.words, "Lens", 12, "faint"):SetPoint("RIGHT", -6, 0)

  for _, head in ipairs({ { "Name", 50, 110, "name" }, { "Level", 160, 44, "level" }, { "Rank", 224, 126, "rank" }, { "Last online", 354, 90, "away" }, { "Note", 454, 220 } }) do
    local button = CreateFrame("Button", nil, people)

    button:SetWidth(head[3])
    button:SetHeight(20)
    button:SetPoint("TOPLEFT", head[2], -27)
    button.text = Skin.Ink(Line(button, "GameFontHighlightSmall", 0, nil, 0, "LEFT", 20), "soft")
    button.text:SetText(head[1])

    if head[4] then
      -- behind the one that the list is sorted by
      button.up, button.down = Sign(button, "Up", 9, "ink"), Sign(button, "Down", 9, "ink")
      button.up:SetPoint("LEFT", button.text, "RIGHT", 4, 0)
      button.down:SetPoint("LEFT", button.text, "RIGHT", 4, 0)
      people.heads[head[4]] = button
      button:SetScript("OnClick", function()
        backwards = sorting == head[4] and not backwards
        sorting, first = head[4], 1
        MR.Changed()
      end)
      Tip(button, "Sort by this", "Click again for the other way round.")
    end
  end

  for index = 1, MOST do
    local row = CreateFrame("Button", nil, people)

    row:SetWidth(WIDTH - 2 * SIDE)
    row:SetHeight(LINE)
    row:SetPoint("TOPLEFT", SIDE, -48 - (index - 1) * LINE)
    row.hair = Under(row)
    row.chosen = Skin.Picked(Glow(row, "BORDER", LINE, "veil"), row)
    Glow(row, "HIGHLIGHT", LINE, "veil")
    row.tick = Tick(row, 6, -1, 0, false, function() end)
    row.tick:SetWidth(14)
    row.tick:EnableMouse(false)
    row.name = Line(row, "GameFontHighlightSmall", 28, nil, 108, "LEFT", LINE)
    row.level = Line(row, "GameFontHighlightSmall", 138, nil, 26, "RIGHT", LINE)
    row.rank = Line(row, "GameFontHighlightSmall", 202, nil, 126, "LEFT", LINE)
    row.away = Skin.Ink(Line(row, "GameFontHighlightSmall", 332, nil, 92, "LEFT", LINE), "soft")
    row.note = Skin.Ink(Line(row, "GameFontDisableSmall", 432, nil, 220, "LEFT", LINE), "soft")
    row:SetScript("OnClick", function(self)
      if self.member and self.tick:IsShown() then
        ticked[self.member.name] = not ticked[self.member.name] or nil
        MR.Changed()
      end
    end)
    people.rows[index] = row
  end

  people.none = Skin.Ink(Label(people, "GameFontDisableSmall", SIDE, -120, WIDTH - 2 * SIDE, "CENTER"), "soft")
  people.none:SetText("Nobody fits these filters.")

  local slider = CreateFrame("Slider", nil, people)

  slider:SetOrientation("VERTICAL")
  slider:SetPoint("TOPRIGHT", -SIDE, -48)
  slider:SetWidth(8)
  slider:SetHeight(ROWS * LINE)
  slider:SetMinMaxValues(1, 1)
  slider:SetValueStep(1)
  Skin.Thumb(slider, ART .. "Thumb")
  slider:GetThumbTexture():SetWidth(8)
  slider:GetThumbTexture():SetHeight(28)
  slider:SetScript("OnValueChanged", function(_, value)
    if not people.setting then
      first, stale = floor(value + 0.5), true
    end
  end)
  people.slider = slider
  people:EnableMouseWheel(true)
  people:SetScript("OnMouseWheel", function(_, turn)
    first, stale = first - turn * 3, true
  end)

  -- what's below the list
  local foot = CreateFrame("Frame", nil, people)

  foot:SetPoint("TOPLEFT", 0, -50 - ROWS * LINE)
  foot:SetWidth(WIDTH)
  foot:SetHeight(50)
  people.foot = foot
  people.count = Line(foot, "GameFontHighlightSmall", SIDE + 2, -12, 420, "LEFT", 22)
  people.all = Push(foot, "Tick all shown", 482, -1, 104, function()
    for _, member in ipairs(shown) do
      if member.name ~= UnitName("player") and member.rank > (MR.MyRank() or MR.MOST) then
        ticked[member.name] = true
      end
    end

    MR.Changed()
  end, "quiet")
  people.clear = Push(foot, "Untick all", 590, -1, 104, function()
    ticked = {}
    MR.Changed()
  end, "quiet")
  people.barred = Skin.Ink(Label(foot, "GameFontHighlightSmall", SIDE + 2, -33, WIDTH - 2 * SIDE), "soft")
  people.barred:SetText("Your rank may not promote, demote or remove anybody, so here you can only look.")
  people.up = Push(foot, "Promote by one rank", SIDE, -27, 162, function() MoveTicked(-1, true) end)
  people.down = Push(foot, "Demote by one rank", SIDE + 170, -27, 162, function() MoveTicked(1, true) end)
  people.go = Push(foot, "Move to a rank...", SIDE + 340, -27, 162, function(self)
    local options, mine = {}, MR.MyRank() or MR.MOST

    for index = mine + 1, MR.RankCount() do
      options[#options + 1] = { MR.RankName(index), index }
    end

    OpenMenu(self, options, function(rank) MoveTicked(rank) end)
  end)
  people.go.upwards = true
  people.out = Push(foot, "Remove from guild", SIDE + 510, -27, 162, KickTicked, "danger")
  Tip(people.up, "Promote by one rank", function() return Barred("up") or "Everybody who has a tick. It asks before it begins." end)
  Tip(people.down, "Demote by one rank", function() return Barred("down") or "Everybody who has a tick. It asks before it begins." end)
  Tip(people.go, "Move to a rank...", function() return Barred("go") or "Everybody who has a tick, wherever they are now. It asks before it begins." end)
  Tip(people.out, "Remove from guild", function()
    return Barred("out") or "Everybody who has a tick, for good. It says who that is and asks every time. For those who haven't been here for long: type a number at \"Offline for\", and tick who shall go."
  end)
end

-- How far it is

local function RefreshStrip(job, running, note)
  local last = MR.Last()

  Show(strip, job or last)
  Show(strip.fine, last)
  Show(strip.tick, last)
  Show(strip.done, last)

  -- done, and it can still be put back
  if last then
    strip.done:SetText("Done")
    strip.title:SetText("")
    strip.note:SetText(format("%s: %s. %sYou can put it back until you close this window.|r", last.text, MR.Plural(last.count, "member"), SOFT))
    strip.bar:Set(1, true)
    Show(strip.back, MR.CanGoBack())
    strip.back:ClearAllPoints()
    strip.back:SetPoint("TOPLEFT", 492, -17)
    Show(strip.stop, false)
    Show(strip.go, false)
    Show(strip.leave, false)

    return
  elseif not job then
    return
  end

  local what = job.kind == "new" and "Adding " .. job.new.name or job.kind == "remove" and "Removing " .. job.name
    or job.kind == "back" and "Putting the ranks back" or job.kind == "kick" and "Removing members" or "Moving members"
  local all = max(job.total, job.moved, 1)

  strip.title:SetText(what .. (job.total > 0 and format(": %d of %d %s", job.moved, max(job.total, job.moved), job.kind == "kick" and "removed" or "moved") or "")
    .. (running and job.moved < job.total and SOFT .. ", " .. Time(MR.SecondsLeft()) .. " left|r" or ""))
  strip.note:SetText(running and SOFT .. note .. "|r" or ORANGE .. (job.paused or "") .. "|r")
  strip.bar:Set(job.total > 0 and job.moved / all or running and 0 or 1)
  Show(strip.stop, running)
  Show(strip.go, not running)
  Show(strip.back, not running and MR.CanGoBack())
  strip.back:ClearAllPoints()
  strip.back:SetPoint("TOPLEFT", 430, -17)
  Show(strip.leave, not running)
end

local ROOM = 332                        -- for the words in the strip, beside its buttons

local function BuildStrip()
  strip = CreateFrame("Frame", nil, window)
  strip:SetPoint("BOTTOMLEFT", SIDE, 32)
  strip:SetWidth(WIDTH - 44)
  strip:SetHeight(56)
  Back(strip, "card")
  strip.title = Line(strip, "GameFontHighlight", 12, -14, ROOM, "LEFT", 20)
  -- when it's done, that comes first
  strip.tick = Sign(strip, "Tick", 14, "good")
  strip.tick:SetPoint("LEFT", strip, "TOPLEFT", 12, -14)
  strip.done = Line(strip, "GameFontNormalLarge", 32, -14, 120, "LEFT", 24)
  Skin.Ink(strip.done, "ink")
  strip.bar = Meter(strip, 12, -27, ROOM, 6)
  strip.note = Line(strip, "GameFontHighlightSmall", 12, -43, ROOM, "LEFT", 18)
  strip.stop = Push(strip, "Stop", 574, -17, 86, MR.Stop)
  strip.go = Push(strip, "Continue", 352, -17, 74, MR.Continue, "main")
  strip.back = Push(strip, "Put it back", 430, -17, 76, function()
    local job = MR.Job()

    if job and job.kind ~= "move" then
      return Ask("back", "Put everything back?", "The ranks and the members go back to where they were before, the same way they came. The new rank is gone "
        .. "then.", "Put it back", MR.GoBack)
    end

    Ask("back", "Put them back?", format("%s back to the rank that they had before. Whoever was promoted or demoted by somebody else meanwhile stays there.",
      MR.BackCount() == 1 and "One member goes" or MR.BackCount() .. " members go"), "Put them back", MR.GoBack)
  end)
  strip.leave = Push(strip, "Stop here, keep what's done", 510, -17, 150, function()
    local job = MR.Job()

    Ask("leave", "Stop here?", job.kind == "move" and "Who has been moved stays there, and the rest stays where they are."
      or job.kind == "kick" and "Who has been removed is out, and the rest stays in the guild."
      or "MooRanks forgets what was left to do. Two ranks have the same name then, and you would have to tidy up by hand in Guild Control.",
      "Stop here", MR.Forget, "danger", "Go back")
  end)
  strip.fine = Push(strip, "That's right", 572, -17, 90, MR.ForgetLast)
  Tip(strip.go, "Continue", "Goes on where it stopped.")
  Tip(strip.back, "Put it back", "Takes back what was done.")
  Tip(strip.fine, "That's right", "Closes this line. Then it can't be put back any more.")
  Tip(strip.leave, "Stop here, keep what's done", "Doesn't change anything any more.")
  -- a longer reason doesn't fit in there
  strip:EnableMouse(true)
  Tip(strip, function() return MR.Last() and "Done" or strip.title:GetText() end, function() return strip.note:GetText() end)
end

-- The window itself

local function Choose(page)
  window.page = page
  Show(ranks, page == "ranks")
  Show(people, page == "people")

  for name, tab in pairs(window.tabs) do
    Style(tab, name == page and "tabon" or "tab")
    Show(tab.lit, name == page)
  end

  MR.Changed()
end

local function Refresh()
  local job, running, note = MR.Job()
  local guild = GetGuildInfo("player")
  local rank = MR.MyRank()

  if not guild or not rank then
    window.guild:SetText("You're not in a guild.")
  elseif IsGuildLeader() then
    window.guild:SetText(format("%s: %s, %d ranks", guild, MR.Plural(#MR.Members(), "member"), MR.RankCount()))
  else
    window.guild:SetText(format("%s: %s. You are %s here.", guild, MR.Plural(#MR.Members(), "member"), MR.RankName(rank)))
  end

  if window.page == "ranks" then
    RefreshRanks(job or not guild)
  else
    RefreshPeople(job or not guild, not job and not MR.Last())
  end

  RefreshStrip(job, running, note)
end

-- A tab on top of the window, at the left. A click on it goes back to the addon that has this one as a module, in the same place.
local function ShowHost()
  if not window or not host then
    return
  end

  if not window.host then
    local tab = CreateFrame("Button", nil, window)

    tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 10, -1)
    tab:SetHeight(27)
    Back(tab, "ground")
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetPoint("TOPLEFT", 4, -3)
    tab.icon:SetWidth(21)
    tab.icon:SetHeight(21)
    tab.label = Skin.Ink(Line(tab, "GameFontHighlightSmall", 31, nil, 300, "LEFT", 27), "soft")

    Skin.Fill(Skin.Soft(tab, "HIGHLIGHT", 6), "veil")
    tab:SetScript("OnClick", function()
      local x, y = window:GetCenter()

      local k = MooSize.K(window)

      if window.folded then
        x, y = window:Middle()
      end

      PlaySound("igCharacterInfoTab")
      window:Hide()
      host.open(x * k, y * k)
    end)
    Tip(tab, "Back to the big window", "This one closes. Work that's running goes on.")
    window.host = tab
  end

  window.host.icon:SetTexture(host.picture)
  window.host.label:SetText("Back to " .. host.name)
  window.host:SetWidth(window.host.label:GetStringWidth() + 42)
end

local walk                              -- the walkthroughs, see Tours.lua

local function Build()
  part = TextSize() / 100
  window = CreateFrame("Frame", "MooRanksWindow", UIParent)
  window:SetWidth(WIDTH)
  window:SetHeight(HEIGHT)
  Drag(window, "window", 0, 20)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  Back(window, "ground", 8)

  -- contour lines like on a map, the same as on the other windows
  local map = window:CreateTexture(nil, "BACKGROUND")

  map:SetTexture(ART .. "Contours")
  map:SetPoint("TOPLEFT", 1, -1)
  map:SetWidth(WIDTH - 2)
  map:SetHeight(HEIGHT - 2)
  map:SetTexCoord(0, WIDTH / 1024, 0, 1)
  tinsert(UISpecialFrames, "MooRanksWindow")

  local face = window:CreateTexture(nil, "ARTWORK")

  face:SetTexture(ART .. "Icon")
  face:SetPoint("TOPLEFT", SIDE, -10)
  face:SetWidth(36)
  face:SetHeight(36)

  -- folded up it ends before the buttons
  local title = Line(window, "GameFontNormalLarge", 68, -19, 166)

  title:SetText("MooRanks " .. GREY .. MR.VERSION .. "|r")
  window.guild = Skin.Ink(Line(window, "GameFontHighlightSmall", 68, -38, 226), "soft")

  Tip(Signed(window, "Cross", 14, function() window:Hide() end, -10, -11), "Close", "/mr opens it again.")

  local sign
  -- the same size and height as the cross next to it
  local fold = MooHerd:Fold(window, 300, 56, -38, -11, function(folded)
    stale = true
    map:SetHeight((folded and 56 or HEIGHT) - 2)
    map:SetWidth((folded and 300 or WIDTH) - 2)
    map:SetTexCoord(0, (folded and 300 or WIDTH) / 1024, 0, folded and 56 / HEIGHT or 1)
    sign:SetTexture(ART .. (folded and "Plus" or "Minus"))
    window.guild.room = folded and 226 or 420
    Fit(window.guild)
  end)

  fold:SetWidth(22)
  fold:SetHeight(22)
  fold:SetText("")
  Skin.Fill(Skin.Push(fold, "quiet").soft, "raised", 0.55)
  sign = Sign(fold, "Minus", 14, "soft")
  sign:SetPoint("CENTER")
  window.guild.room = 420
  MooSize.Corner(window, window, Grip(window))
  window.wheel = Signed(window, "Wheel", 16, function(self, which) OpenLooks(self, which) end, -66, -11)
  window.wheel:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  Tip(window.wheel, "Settings", function()
    return Suite() and "The size of the words and light windows: Bull Necessities by Moophisto decides that for all of its windows, and a click opens its settings. Right-click: light windows, or dark ones again."
      or "Light windows, and the size of the words. Right-click: light windows, or dark ones again."
  end)
  window.walk = Push(window, "Walkthrough", WIDTH - 94 - 96, -11, 96, function() walk:Menu(window.page) end, "quiet")
  Tip(window.walk, function() return walk:IsNew(window.walk) and "New here? Moophisto shows you around." or "Walkthrough" end, "Moophisto shows you this page step by step.")
  window.tabs = {}

  for index, tab in ipairs({ { "ranks", "Ranks" }, { "people", "Members" } }) do
    local button = Push(window, tab[2], SIDE + (index - 1) * 111, -54, 108, function() Choose(tab[1]) end, "tab", 24)

    button.lit = button:CreateTexture(nil, "OVERLAY")
    Skin.Fill(button.lit, "gold")
    button.lit:SetPoint("BOTTOMLEFT", 8, 0)
    button.lit:SetPoint("BOTTOMRIGHT", -8, 0)
    button.lit:SetHeight(2)
    window.tabs[tab[1]] = button
  end

  BuildRanks()
  BuildPeople()
  BuildStrip()
  -- how many use this, and how to reach Moophisto
  window.footer = MooHerd:Footer(window, "M")
  window.footer:SetPoint("BOTTOMLEFT", SIDE + 2, 11)
  window.footer:SetWidth(WIDTH - 48)

  window:SetScript("OnShow", function()
    Refit()
    MR.ShowOffline()
    MR.Opened()
    stale = true
  end)
  window:SetScript("OnHide", function()
    local _, running = MR.Job()

    for _, one in pairs({ menu, looks }) do
      one:Hide()
    end

    if running then
      MR.Say("still working. /mr shows how far it is.")
    end

    MR.ForgetLast()
    MR.HideOffline()
  end)
  window:SetScript("OnUpdate", function(_, elapsed)
    clock, slow = clock + elapsed, slow + elapsed

    if window.folded then
      return
    elseif stale and clock > 0.15 then
      stale, clock = false, 0
      Refresh()
    end

    if slow > 1 then
      slow = 0

      -- the other addon can change it at any time
      if TextSize() / 100 ~= part then
        Refit()
      end

      stale = stale or MR.Job() ~= nil
      MR.KeepNew()
      -- a small golden dot for whoever is new
      walk:Offer(window.page, window.walk)
    end
  end)
  ShowHost()
  Choose("ranks")
  walk = MR.Walkthroughs({ window = window, ranks = ranks, people = people, low = { window, 22, 86 - HEIGHT, WIDTH - 44, 56 }, wide = WIDTH, art = ART, top = -TOP, go = Choose, form = function() return form and form.kind end })
  MR.walk = walk
end

function MR.Shown()
  return window and window:IsShown() and true or false
end

-- something is different, so the window has to be drawn again soon
function MR.Changed()
  stale, picked = true, false
end

function MR.Toggle()
  if not window then
    Build()
  end

  if window:IsShown() and window.folded then
    window:Fold(false)
  else
    Show(window, not window:IsShown())
  end
end

-- a job from before isn't done yet
function MR.Remind()
  local wait, frame = 6, CreateFrame("Frame")

  frame:SetScript("OnUpdate", function(self, elapsed)
    wait = wait - elapsed

    if wait > 0 then
      return
    end

    self:Hide()

    local job, running = MR.Job()

    if job and not running then
      MR.Say("|cffff9040the last change isn't finished yet.|r Press Continue in the window. /mr opens it.")

      if not MR.Shown() then
        MR.Toggle()
      end
    end
  end)
end

SLASH_MOORANKS1 = "/mooranks"
SLASH_MOORANKS2 = "/mr"
SlashCmdList.MOORANKS = function(words)
  local word = strtrim(words):lower()

  if word == "stop" then
    MR.Stop()
  elseif word == "ask" then
    MR.db.unasked = nil
    MR.Say("I ask you everything again.")
  elseif word == "bell" then
    MooRing:Open()
  else
    MR.Toggle()
  end
end

-- a button in the game's own guild window
if GuildFrame then
  local button = CreateFrame("Button", "MooRanksGuildButton", GuildFrame, "UIPanelButtonTemplate")

  button:SetWidth(64)
  button:SetHeight(20)
  button:SetPoint("TOPLEFT", 70, -39)
  button:SetText("MooRanks")
  button:SetNormalFontObject(MooSize.Font("GameFontNormalSmall"))
  button:SetHighlightFontObject(MooSize.Font("GameFontHighlightSmall"))
  button:SetScript("OnClick", MR.Toggle)
  Tip(button, "MooRanks", "New ranks anywhere in the list, and promoting or demoting many members at once.")

  -- whoever may not change anything doesn't need it. /mr opens the window all the same.
  local function Look()
    Show(button, IsGuildLeader() or CanGuildPromote() or CanGuildDemote())
  end

  Look()
  GuildFrame:HookScript("OnShow", Look)
end

-- Bull Necessities by Moophisto has this addon as one of its modules, and this is what it asks for. x, y: where the middle of the window should be, in
-- the units of the screen. one: { name, picture, open = function(x, y) that shows the other window in the same place }
_G.MooRanks = { version = MR.VERSION, Shown = MR.Shown }

function _G.MooRanks.Open(x, y)
  if not MR.Shown() then
    MR.Toggle()
  end

  if window.folded then
    window:Fold(false)
  end

  if x and y then
    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  end
end

-- the list with the walkthroughs
function _G.MooRanks.Walkthrough()
  _G.MooRanks.Open()
  walk:Menu(window.page)
end

function _G.MooRanks.Host(one)
  if type(one) == "table" and type(one.name) == "string" and type(one.open) == "function" then
    host = one
    ShowHost()
  end
end
