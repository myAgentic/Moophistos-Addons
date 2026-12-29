-- Dungeon Lockout Countdown: a small timer on the screen for the ten dungeons an hour. Ten marks show how many you've done, and when all of them are taken, big numbers count down until the next dungeon lets
-- you in. A small note says when that is. The Cowsino For Moogenerates is only there to kill the time until then: with it switched off nothing is left of it, and the timer goes on (see Switch.lua).
--
-- The note is for the Cowsino as well, see Casino.lua.

local _, BN = ...

local UI, Hour = BN.UI, BN.Hour
local floor, max, min = math.floor, math.max, math.min
local format, sub = string.format, string.sub

local WIDE, HIGH, PIC = 318, 84, 52     -- the note
local STAY, COMES, GOES = 25, 0.2, 0.6  -- seconds that it stays, until it's all there, and until it's gone
local BOX, TALL = 274, 44               -- the timer
local MARK, GAP = 11, 3                 -- one of its ten marks, and between two of them
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent
local DIGIT, BIG = 17, 24               -- a number of it
local HOME = 350                        -- so far above the middle of the screen it is at first
local WORTH = 20                        -- shorter waits than that don't need a note

local Countdown = {}

BN.Countdown = Countdown

local note                              -- the small note on the screen
local timer                             -- the timer
local locked                            -- no dungeon lets you in right now

-- Numbers made of light. digit, high: how big one of them is

function UI.Clocks(parent, x, y, digit, high)
  local one, colon = CreateFrame("Frame", nil, parent), floor(digit * 0.48)

  one:SetPoint("TOPLEFT", x, y)
  one:SetWidth(4 * digit + colon)
  one:SetHeight(high)
  one.art = {}

  local left = 0

  for index = 1, 5 do
    local art = one:CreateTexture(nil, "ARTWORK")

    art:SetTexture(BN.ART .. "Digits")
    art:SetPoint("TOPLEFT", left, 0)
    art:SetHeight(high)

    if index == 3 then
      art:SetWidth(colon)
      art:SetTexCoord(486 / 512, 506 / 512, 0, 1)
      left = left + colon
    else
      art:SetWidth(digit)
      left = left + digit
    end

    one.art[index] = art
  end

  -- seconds: hours and minutes when it's more than an hour. The colon blinks while it runs.
  function one:Set(seconds, red, green, blue)
    local big, small = floor(seconds / 60), floor(seconds % 60)

    if big > 99 then
      big, small = floor(seconds / 3600), floor(seconds / 60) % 60
    end

    local text = format("%02d%02d", big, small)

    for index, place in ipairs({ 1, 2, 4, 5 }) do
      local number = tonumber(sub(text, index, index))

      self.art[place]:SetTexCoord((number * 48 + 1) / 512, (number * 48 + 47) / 512, 0, 1)
    end

    for _, art in ipairs(self.art) do
      art:SetVertexColor(red, green, blue)
    end

    self.art[3]:SetAlpha(seconds > 0 and GetTime() % 1 < 0.5 and 0.35 or 1)
  end

  return one
end

-- The note

local function Live(self)
  local age = GetTime() - self.at

  if MouseIsOver(self) then
    -- it's being read
    self.at = GetTime() - max(COMES, min(age, STAY - 4))
    self:SetAlpha(1)
  elseif age < COMES then
    self:SetAlpha(age / COMES)
  elseif age < STAY then
    self:SetAlpha(1)
  elseif age < STAY + GOES then
    self:SetAlpha(1 - (age - STAY) / GOES)
  else
    self:Hide()
  end

  if self.wait then
    local _, _, wait = Hour.Clock()

    self.line:SetText(wait and BN.Speak("The next one is free in %s", BN.Clock(wait)) or "The next one is free now")
  end
end

local function Build()
  note = CreateFrame("Frame", "DungeonLockoutCountdownCowsino", UIParent)
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  note:SetFrameStrata("HIGH")
  UI.Sizable(note, "cowsino", false)
  UI.Place(note, "cowsino", 0, 190)
  UI.Drag(note, "cowsino")
  UI.Fill(note, 0.075, 0.057, 0.1, 0.95)
  UI.Edge(note, 0.9)
  UI.Moo(note, 17, 10, -16, PIC)
  note.title = UI.Line(note, "GameFontNormal", PIC + 20, -12, WIDE - PIC - 30)
  note.line = UI.Line(note, "GameFontHighlightSmall", PIC + 20, -30, WIDE - PIC - 30)
  note.yes = UI.Button(note, "", PIC + 20, -51, 128, function()
    note:Hide()
    note.run()
  end, "main", 22)
  note.no = UI.Button(note, "", PIC + 154, -51, 82, function()
    note:Hide()

    if note.denied then
      note.denied()
    end
  end, "quiet", 22)
  note:SetScript("OnUpdate", Live)
end

-- wait: its line counts down to the next dungeon. denied: what comes after a No
function Countdown.Notice(title, line, yes, run, no, wait, denied)
  if not note then
    Build()
  end

  note.says = title
  note.title:SetText(title)
  note.line:SetText(line)
  note.yes:Words(yes)
  note.no:Words(no)
  note.run, note.wait, note.denied, note.at = run, wait, denied, GetTime()
  note:SetAlpha(0)
  note:Show()
end

function Countdown.Note()
  return note
end

-- the note goes away, when it's still that one
function Countdown.Quiet(title)
  if note and note:IsShown() and (not title or note.says == title) then
    note:Hide()
  end
end

-- The timer

local function Tip(self)
  local count, all, wait = Hour.Clock()

  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(BN.Tongue("Dungeon Lockout Countdown"), 1, 0.82, 0.4)

  if not count then
    GameTooltip:AddLine(BN.Tongue("At level 80 there are ten dungeons an hour for your whole account, and this counts them."), 0.8, 0.78, 0.74, true)
  else
    GameTooltip:AddLine(wait and BN.Speak("All %d are done. The next one is free in %s.", all, BN.Clock(wait)) or BN.Speak("%d of %d done in the last hour, for your whole account.", count, all), 0.8, 0.78, 0.74, true)

    for index, one in ipairs(Hour.Places()) do
      if index <= all then
        GameTooltip:AddDoubleLine(one.name ~= "" and one.name or "?", BN.Clock(one.left), 0.92, 0.9, 0.86, index == 1 and 1 or 0.7, index == 1 and 0.72 or 0.66, index == 1 and 0.35 or 0.6)
      end
    end
  end

  if BN.Switch.On("casino") then
    GameTooltip:AddLine(BN.Tongue("Click: Cowsino For Moogenerates"), 0.56, 0.86, 0.6)
  end

  GameTooltip:AddLine(BN.Tongue("Right-click: what it can do. Drag it anywhere."), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

local function Menu()
  local on = BN.Switch.On("casino")

  UI.Menu(timer, {
    { "timeridle", "Show it without a dungeon, too", "Otherwise it's only there when you've done one in the last hour.", BN.opt.timeridle },
    { "timernote", "Say when the next one is free", "With a small note, never in a fight.", BN.opt.timernote },
    { "timerlock", "Lock it where it is", nil, BN.opt.timerlock },
    { "bigger", "Bigger", nil, false },
    { "smaller", "Smaller", nil, false },
    { "casino", "Cowsino For Moogenerates", "The time killer until the next dungeon. Without the tick it's completely gone, and only the timer stays.", on },
    { "hide", "Hide the timer", "The settings bring it back, and so does /lockout.", false },
  })
end

local function Picked(value)
  if value == "casino" then
    BN.Switch.Set("casino", not BN.Switch.On("casino"))
  elseif value == "hide" then
    BN.opt.timer = false
    BN.Say("The timer is gone. /lockout brings it back.")
  elseif value == "bigger" or value == "smaller" then
    BN.SetPlace("big_timer", max(SMALLEST, min(BIGGEST, (tonumber(BN.Place("big_timer")) or BN.opt.winsize) + (value == "bigger" and STEP or -STEP))))
    MooSize.Refresh()
    UI.Place(timer, "timer", 0, HOME)
  else
    BN.opt[value] = not BN.opt[value]
  end

  Countdown.Look()
  BN.Changed()
end

local function Make()
  timer = CreateFrame("Button", "DungeonLockoutCountdownTimer", UIParent)
  timer:SetWidth(BOX)
  timer:SetHeight(TALL)
  timer:SetFrameStrata("MEDIUM")
  UI.Sizable(timer, "timer", false)
  UI.Place(timer, "timer", 0, HOME)
  UI.Drag(timer, "timer")
  timer:SetScript("OnDragStart", function(self)
    if not BN.opt.timerlock then
      self:StartMoving()
    end
  end)
  UI.Fill(timer, 0.055, 0.042, 0.065, 0.9)
  UI.Edge(timer, 0.8)
  timer.moo = UI.Moo(timer, 17, 6, -6, 32)
  timer.title = UI.Line(timer, "GameFontNormalSmall", 44, -7, 10 * (MARK + GAP) + 4)
  timer.title:SetText("Dungeon Lockout Countdown")
  timer.title:SetTextColor(1, 0.72, 0.35)
  timer.marks = {}

  for index = 1, Hour.MOST do
    local mark = timer:CreateTexture(nil, "ARTWORK")

    mark:SetWidth(MARK)
    mark:SetHeight(8)
    timer.marks[index] = mark
  end

  timer.time = UI.Clocks(timer, 0, -11, DIGIT, BIG)
  timer.left = UI.Line(timer, "GameFontNormal", 0, -16, 78, "RIGHT")
  timer.left:SetTextColor(0.42, 0.95, 0.5)
  timer:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  timer:SetScript("OnClick", function(_, button)
    GameTooltip:Hide()

    if button == "RightButton" then
      Menu()
    elseif BN.Switch.On("casino") then
      if BN.PageOpen("casino") then
        BN.ClosePage("casino")
      else
        BN.OpenPage("casino")
      end
    end
  end)
  timer:SetScript("OnEnter", Tip)
  timer:SetScript("OnLeave", function() GameTooltip:Hide() end)
  timer.set = Picked
end

-- its pieces: without the Cowsino there's no Moophisto on it either, and it's shorter
local function Lay(cows)
  if timer.cows == cows then
    return
  end

  timer.cows = cows

  local left = cows and 44 or 10

  UI.Show(timer.moo, cows)
  timer:SetWidth(BOX - 44 + left)
  timer.title:SetPoint("TOPLEFT", left, -7)

  for index, mark in ipairs(timer.marks) do
    mark:ClearAllPoints()
    mark:SetPoint("TOPLEFT", left + (index - 1) * (MARK + GAP), -26)
  end

  timer.time:SetPoint("TOPLEFT", left + 10 * (MARK + GAP) + 4, -10)
  timer.left:SetPoint("TOPLEFT", left + 10 * (MARK + GAP), -16)
end

local function Draw(count, all, wait)
  local now = GetTime()

  Lay(BN.Switch.On("casino"))

  for index, mark in ipairs(timer.marks) do
    if index <= (count or 0) then
      -- the next one that's free again blinks
      local dim = wait and index == 1 and now % 1 < 0.5 and 0.45 or 1

      mark:SetTexture((wait and 1 or 0.95) * dim, (wait and 0.36 or 0.62) * dim, 0.2 * dim, 1)
    else
      mark:SetTexture(0.2, 0.36, 0.25, 1)
    end

    UI.Show(mark, index <= (all or Hour.MOST))
  end

  UI.Show(timer.time, wait)
  UI.Show(timer.left, not wait)

  if wait then
    timer.time:Set(wait, 1, 0.42, 0.22)
  else
    timer.left:SetText(count and BN.Speak("%d left", max(0, (all or Hour.MOST) - count)) or "Level 80")
  end
end

function Countdown.Frame()
  return timer
end

-- Is it there? When you want it, and there's something to count
function Countdown.Shown()
  local count = Hour.Clock()

  return BN.opt.timer and (BN.opt.timeridle or (count or 0) > 0) and true or false
end

function Countdown.Look()
  local on = Countdown.Shown()

  if on and not timer then
    Make()
  end

  if timer then
    UI.Show(timer, on)

    if on then
      Draw(Hour.Clock())
    end
  end
end

-- shows it or puts it away: /lockout, and the clock in the Cowsino
function Countdown.Switch(on)
  if on == nil then
    on = not (BN.opt.timer and BN.opt.timeridle)
  end

  -- whoever asks for it wants to see it now
  BN.opt.timer, BN.opt.timeridle = on, on or BN.opt.timeridle
  Countdown.Look()
  BN.Changed()
end

-- a dungeon is free again: that's worth a note
local function Free(came)
  local cows = BN.Switch.On("casino")

  if UnitAffectingCombat("player") then
    return false
  end

  PlaySound("ReadyCheck")
  Countdown.Notice("A dungeon is free again", cows and came and BN.Speak("Your %s wait for you here", BN.Tongue(BN.Plural(BN.Casino.Chips(), "cowpie"))) or "Your lockout is over", "To the dungeons", Hour.Go,
    cows and came and "Play on" or "All right")

  return true
end

local function Look()
  local _, _, wait = Hour.Clock()

  if wait and not locked then
    locked = { long = wait > WORTH }
  elseif not wait and locked then
    local came = locked.came or BN.PageOpen("casino")

    if not ((locked.long and BN.opt.timernote or came and BN.Does("casinooffer")) and Free(came)) then
      Countdown.Quiet()
    end

    locked = nil
  end
end

-- somebody has gone into the Cowsino while he waits
function Countdown.Came()
  if locked then
    locked.came = true
  end
end

function Countdown.Locked()
  return locked
end

BN.Start(function()
  BN.Every(0.5, function() BN.Safe(Countdown.Look) end)
  BN.Every(2, function() BN.Safe(Look) end)
end)
