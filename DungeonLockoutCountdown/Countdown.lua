-- Dungeon Lockout Countdown: a small timer on the screen for the ten dungeons an hour. Ten marks show how many you've done, and when all of them are taken, big numbers count down until the next dungeon lets
-- you in. A small note says when that is. The Cowsino For Moogenerates is only there to kill the time until then: with it switched off nothing is left of it, and the timer goes on (see Switch.lua).
--
-- The note is for the Cowsino as well, see Casino.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Hour = BN.UI, BN.Hour
local floor, max, min = math.floor, math.max, math.min
local format, sub = string.format, string.sub

local WIDE, HIGH, PIC = 318, 84, 52     -- the note
local STAY, COMES, GOES = 25, 0.2, 0.6  -- seconds that it stays, until it's all there, and until it's gone
local BOX, TALL = 286, 48               -- the timer
local MARK, GAP = 10, 4                 -- one of its ten marks, and between two of them
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent
local BIG = 24                          -- how high its numbers are
local HOME = 350                        -- so far above the middle of the screen it is at first
local WORTH = 20                        -- shorter waits than that don't need a note
local RAIDS = 32                        -- the button for the raid lockouts at its right end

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

  -- there are only digits in that picture, so a word has the game's letters, as large as those
  one.word = UI.Line(one, "GameFontNormalLarge", 0, 0, 4 * digit + colon, "CENTER")
  one.word.stiff = true

  local file = one.word:GetFont()

  -- a game that doesn't take the letters of an addon leaves the words without any
  if not file or not one.word:SetFont(file, floor(high * 0.82), "") then
    one.word:SetFontObject(MooSize.Font("GameFontNormalLarge"))
    one.word:SetJustifyH("CENTER")
  end

  one.word:SetHeight(high)
  one.word:SetJustifyV("MIDDLE")
  one.word:SetText("FREE")

  -- seconds: hours and minutes when it's more than an hour. The colon blinks while it runs. Nothing to count: it says that it's free, 00:00 looks like a broken clock.
  function one:Set(seconds, red, green, blue)
    UI.Show(self.word, seconds <= 0)

    for _, art in ipairs(self.art) do
      UI.Show(art, seconds > 0)
    end

    if seconds <= 0 then
      self.word:SetTextColor(red, green, blue)
      return
    end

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

  -- it counts seconds, so it doesn't have to be written anew with every picture that the game draws
  if self.wait and (self.told or 0) <= GetTime() then
    local _, _, wait = Hour.Clock()

    self.told = GetTime() + 0.2

    self.line:SetText(wait and BN.Speak("The next one is free in %s", BN.Clock(wait)) or "The next one is free now")
  end
end

local function Build()
  note = MooSkin.Night(CreateFrame("Frame", "DungeonLockoutCountdownCowsino", UIParent))
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  note:SetFrameStrata("DIALOG")
  note:SetToplevel(true)
  UI.Sizable(note, "cowsino", false)
  UI.Place(note, "cowsino", 0, 190)
  UI.Drag(note, "cowsino")
  MooSkin.Fill(UI.Soft(note, nil, 8), "ground", 0.94)
  UI.Edge(note, 0.5)
  UI.Moo(note, 17, 10, -16, PIC)
  note.title = UI.Line(note, "GameFontNormal", PIC + 20, -12, WIDE - PIC - 30)
  note.line = MooSkin.Ink(UI.Line(note, "GameFontHighlightSmall", PIC + 20, -30, WIDE - PIC - 30), "soft")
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

-- the button at its right end: how far the character that you play is with its raids this week
local function TipRaids(self)
  local Week = BN.Week
  local me = Week.People()[1]
  local reset = Week.Reset()

  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(BN.Tongue("Raid Lockouts"), 1, 0.82, 0.4)

  if me and me.me and me.at then
    for _, raid in ipairs(Week.Raids()) do
      local done, all = Week.Count(me, raid)
      local left = done < all

      GameTooltip:AddDoubleLine(raid.title, done == 0 and BN.Tongue("open") or left and BN.Speak("%d of %d", done, all) or BN.Tongue("done"), left and 0.92 or 0.6, left and 0.9 or 0.57, left and 0.86 or 0.62,
        done == 0 and 0.5 or left and 1 or 0.6, done == 0 and 0.87 or left and 0.72 or 0.57, done == 0 and 0.58 or left and 0.35 or 0.62)
    end
  end

  GameTooltip:AddLine(BN.Speak("New loot in %s", BN.Tongue(BN.Long(reset - time()))), 0.8, 0.78, 0.74)
  GameTooltip:AddLine(BN.Tongue("Click: all of your characters"), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

local function Menu()
  local on = BN.Switch.On("casino")

  local list = {
    { "raids", "Raid lockouts of all characters", "Which raid bosses each of them has looted this week.", BN.PageOpen("raids") },
    { "timerraids", "Button for the raid lockouts", "At the right end of the timer.", BN.opt.timerraids },
    { "timeridle", "Show it without a dungeon, too", "Otherwise it's only there when you've done one in the last hour.", BN.opt.timeridle },
    { "timernote", "Say when the next one is free", "With a small note, never in a fight.", BN.opt.timernote },
    { "timerlock", "Lock it where it is", nil, BN.opt.timerlock },
    { "bigger", "Bigger", nil, false },
    { "smaller", "Smaller", nil, false },
    { "casino", "Cowsino For Moogenerates", "The time killer until the next dungeon. Without the tick it's completely gone, and only the timer stays.", on },
    { "hide", "Hide the timer", "The settings bring it back, and so does /lockout.", false },
  }

  -- the small addon with only the timer doesn't have that
  if BN.ResetAll then
    table.insert(list, 1, { "instances", "Reset all instances", "In a party or raid it waits until everybody is out. Only the leader can do it." })
  end

  UI.Menu(timer, list)
end

-- opens the page with the raid lockouts, or closes it
local function Raids()
  if BN.PageOpen("raids") then
    BN.ClosePage("raids")
  else
    BN.OpenPage("raids")
  end
end

local function Picked(value)
  if value == "casino" then
    BN.Switch.Set("casino", not BN.Switch.On("casino"))
  elseif value == "instances" then
    BN.ResetAll()
  elseif value == "raids" then
    Raids()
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
  timer = MooSkin.Night(CreateFrame("Button", "DungeonLockoutCountdownTimer", UIParent))
  timer:SetWidth(BOX)
  timer:SetHeight(TALL)
  timer:SetFrameStrata("MEDIUM")
  UI.Sizable(timer, "timer", false)
  UI.Place(timer, "timer", 0, HOME)
  UI.Drag(timer, "timer")
  timer:SetScript("OnDragStart", function(self)
    if not BN.opt.timerlock then
      self.moving = true
      self:StartMoving()
    end
  end)
  MooSkin.Fill(UI.Soft(timer, nil, 8), "ground", 0.94)
  UI.Edge(timer, 0.5)
  timer.moo = UI.Moo(timer, 17, 8, -7, 34)
  timer.title = MooSkin.Ink(UI.Line(timer, "GameFontHighlightSmall", 50, -9, 10 * (MARK + GAP) + 4), "soft")
  timer.title:SetText("Dungeon Lockout Countdown")
  timer.marks = {}

  for index = 1, Hour.MOST do
    timer.marks[index] = UI.Art(timer, "Soft", 0, 0, MARK, MARK)
  end

  timer.time = UI.Line(timer, "GameFontNormalLarge", 0, -11, 78, "RIGHT")
  timer.time:SetFont(timer.time:GetFont(), BIG, "")
  timer.time:SetHeight(BIG + 2)
  timer.left = UI.Line(timer, "GameFontNormalLarge", 0, -15, 78, "RIGHT")
  timer.raids = CreateFrame("Button", nil, timer)
  timer.raids:SetWidth(RAIDS)
  timer.raids:SetHeight(TALL - 2)
  timer.raids:SetPoint("RIGHT", -1, 0)

  -- only a thin line keeps it apart
  local line = MooSkin.Fill(timer.raids:CreateTexture(nil, "ARTWORK"), "line")

  line:SetPoint("TOPLEFT", 0, -10)
  line:SetPoint("BOTTOMLEFT", 0, 10)
  line:SetWidth(1)
  MooSkin.Hair(line)
  timer.raids.sign = MooSkin.Fill(UI.Art(timer.raids, "Lock", 8, -(TALL - 2 - RAIDS + 16) / 2, RAIDS - 16, RAIDS - 16, "ARTWORK"), "soft")
  timer.raids:SetScript("OnClick", function()
    GameTooltip:Hide()
    Raids()
  end)
  timer.raids:SetScript("OnEnter", function(self)
    MooSkin.Fill(self.sign, "ink")
    BN.Safe(TipRaids, self)
  end)
  timer.raids:SetScript("OnLeave", function(self)
    MooSkin.Fill(self.sign, "soft")
    GameTooltip:Hide()
  end)
  UI.Hold(timer.raids, timer)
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
local function Lay(cows, raids)
  if timer.cows == cows and timer.with == raids then
    return
  end

  timer.cows, timer.with = cows, raids

  local left = cows and 50 or 12

  UI.Show(timer.moo, cows)
  UI.Show(timer.raids, raids)
  timer:SetWidth(BOX - 50 + left + (raids and RAIDS + 1 or 0))
  timer.title:SetPoint("TOPLEFT", left, -9)

  for index, mark in ipairs(timer.marks) do
    mark:ClearAllPoints()
    mark:SetPoint("TOPLEFT", left + (index - 1) * (MARK + GAP), -28)
  end

  timer.time:SetPoint("TOPLEFT", left + 10 * (MARK + GAP) + 6, -11)
  timer.left:SetPoint("TOPLEFT", left + 10 * (MARK + GAP) + 6, -15)
end

local function Draw(count, all, wait)
  Lay(BN.Switch.On("casino"), BN.opt.timerraids and BN.Switch.May("raids") and true or false)

  for index, mark in ipairs(timer.marks) do
    -- gold: done. Gray: still there.
    MooSkin.Fill(mark, index <= (count or 0) and "gold" or "high")
    UI.Show(mark, index <= (all or Hour.MOST))
  end

  UI.Show(timer.time, wait)
  UI.Show(timer.left, not wait)

  if wait then
    timer.time:SetText(BN.Clock(wait))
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
  Countdown.Notice("Your mooment: a dungeon is free", cows and came and BN.Speak("Your %s wait for you here", BN.Tongue(BN.Plural(BN.Casino.Chips(), "cowpie"))) or "Your lockout is over", "To the dungeons", Hour.Go,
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
