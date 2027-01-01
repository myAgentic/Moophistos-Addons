-- Moo's Bossmods on the screen: a bar for everything that the boss does next, the next one on top, and big words in the middle when there's something to do right now. What he does and when is in Fights.lua.
-- None of this is a button that the game guards, so it also comes and goes in the middle of a fight, and nothing of it is in the way of the mouse while you fight.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Fights = BN.UI, BN.Fights
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local WIDE, TALL, SPACE = 236, 20, 2    -- a bar
local ROWS = 8                          -- so many at once
local HEAD = 18                         -- the line above them while you can move them
local AHEAD = 75                        -- what comes later than in so many seconds isn't shown yet
local CLOSE = 10                        -- seconds from which a bar stands out
local LAST = 120                        -- the berserk is only worth a bar at the end
local HOMEX, HOMEY = 360, 120           -- where the bars are at first, from the middle of the screen
local WORDY = 190                       -- and the words
local STAY, FADE = 3, 1                 -- how long words stay, and how long they take to go
local BROAD = 560                       -- how wide the words may be
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent

local Bars = {}

BN.BossBars = Bars

local box, words
local moving = false                    -- they can be dragged right now

-- the game's own sounds: one for what matters most, one for the rest
local LOUD, SOFT = "RaidWarning", "RaidBossEmoteWarning"

-- blue while there's time, then gold, and red when it can come any moment
local function Color(bar)
  if bar.pull then
    return 0.3, 0.75, 0.35
  elseif bar.berserk or bar.late then
    return 0.8, 0.2, 0.15
  elseif bar.left <= CLOSE then
    return 0.86, 0.5, 0.14
  end

  return 0.24, 0.33, 0.55
end

local function Menu(self)
  UI.Menu(self, {
    { "page", "Open Moo's Bossmods", nil, false },
    { "bosssound", "Sounds", nil, BN.opt.bosssound },
    { "bigger", "Bigger", nil, false },
    { "smaller", "Smaller", nil, false },
    { "done", "Done moving", nil, false },
  })
end

local function Resize(name, x, y, frame, by)
  local key = "big_" .. name

  BN.SetPlace(key, max(SMALLEST, min(BIGGEST, (tonumber(BN.Place(key)) or BN.opt.winsize) + by)))
  MooSize.Refresh()
  UI.Place(frame, name, x, y)
end

local function Picked(value)
  if value == "page" then
    BN.OpenPage("bossmods")
  elseif value == "done" then
    Bars.Move(false)
  elseif value == "bigger" or value == "smaller" then
    local by = value == "bigger" and STEP or -STEP

    Resize("bossbars", HOMEX, HOMEY, box, by)
    Resize("bosswords", 0, WORDY, words, by)
  else
    BN.opt[value] = not BN.opt[value]
  end

  BN.Changed()
end

local function Handle(frame)
  frame.head = CreateFrame("Frame", nil, frame)
  frame.head:SetPoint("TOPLEFT")
  frame.head:SetPoint("TOPRIGHT")
  frame.head:SetHeight(HEAD)
  UI.Fill(frame.head, 0.44, 0.29, 0.13, 0.95)
  frame.head.label = UI.Line(frame.head, "GameFontHighlightSmall", 6, -4, frame:GetWidth() - 12, "CENTER")
  frame.head.label:SetText("Drag me. Right-click when it's fine.")
  frame.set = Picked
  frame:SetScript("OnMouseUp", function(self, button)
    if button == "RightButton" and moving then
      Menu(self)
    end
  end)
  frame:EnableMouse(false)
  frame.head:Hide()
end

local function Make()
  box = CreateFrame("Frame", "BullNecessitiesBossBars", UIParent)
  box:SetWidth(WIDE)
  box:SetHeight(HEAD + ROWS * (TALL + SPACE))
  box:SetFrameStrata("MEDIUM")
  UI.Sizable(box, "bossbars", false)
  UI.Place(box, "bossbars", HOMEX, HOMEY)
  UI.Drag(box, "bossbars")
  Handle(box)
  box.rows = {}

  for index = 1, ROWS do
    local row = CreateFrame("Frame", nil, box)

    row:SetPoint("TOPLEFT", 0, -HEAD - (index - 1) * (TALL + SPACE))
    row:SetWidth(WIDE)
    row:SetHeight(TALL)
    UI.Fill(row, 0.03, 0.02, 0.05, 0.8)
    row.icon = UI.Icon(row, 0, 0, TALL)
    row.full = row:CreateTexture(nil, "BORDER")
    row.full:SetPoint("TOPLEFT", TALL, 0)
    row.full:SetHeight(TALL)
    row.name = UI.Line(row, "GameFontHighlightSmall", TALL + 5, -4, WIDE - TALL - 50)
    row.time = UI.Line(row, "GameFontHighlightSmall", WIDE - 45, -4, 40, "RIGHT")
    row:Hide()
    box.rows[index] = row
  end

  words = CreateFrame("Frame", "BullNecessitiesBossWords", UIParent)
  words:SetWidth(BROAD)
  words:SetHeight(84)
  words:SetFrameStrata("HIGH")
  UI.Sizable(words, "bosswords", false)
  UI.Place(words, "bosswords", 0, WORDY)
  UI.Drag(words, "bosswords")
  Handle(words)
  words.big = UI.Line(words, "GameFontNormalLarge", 0, -22, BROAD, "CENTER")
  words.small = UI.Line(words, "GameFontHighlight", 0, -60, BROAD, "CENTER")

  for label, size in pairs({ [words.big] = 26, [words.small] = 17 }) do
    local file = label:GetFont()

    label:SetFont(file, size, "OUTLINE")
    label:SetHeight(size + 4)
  end

  words.big:SetText("")
  words.small:SetText("")
end

-- Are the bars and words allowed right now? To move them, and to try them, always.
local function May(option)
  return BN.Switch.On("bossmods") and (moving or Fights.Trying() or BN.opt[option] and not Fights.Silent())
end

Bars.May = May

-- Words

local saidAt, weight = -99, 0

-- big, small: what to write. much: 3 = loud, 2 = big, 1 = only the small line
local function Say(big, small, much, red, green, blue)
  if not May("bosswarn") then
    return
  end

  local time = GetTime()

  -- what matters less doesn't wipe out what has just been said
  if time - saidAt < 1.5 and much < weight then
    return
  end

  if not box then
    Make()
  end

  saidAt, weight = time, much
  words.big:SetText(big)
  words.big:SetTextColor(red or 1, green or 0.82, blue or 0.3)
  words.small:SetText(small or "")
  words:SetAlpha(1)
  words:Show()

  if BN.opt.bosssound and much > 1 then
    PlaySound(much > 2 and LOUD or SOFT)
  end
end

local RED = { 1, 0.35, 0.25 }

local HEAR = {}

-- the boss does it right now
function HEAR.does(one, target)
  local advice = Fights.Advice(one)

  if advice then
    Say(advice[2] > 1 and BN.Tongue(advice[1]) or one.name, advice[2] > 1 and (target and BN.Speak("%s on %s", one.name, target) or one.name) or BN.Tongue(advice[1]), advice[2])
  end
end

function HEAR.soon(bar)
  local advice = Fights.Advice(bar)

  Say(BN.Speak("Soon: %s", bar.name), BN.Tongue(advice[1]), 2, 1, 0.9, 0.55)
end

function HEAR.you(one)
  local advice = Fights.Advice(one)

  Say(BN.Speak("%s is on you!", one.name), one.kind == "o" and BN.Tongue("Away from the others") or one.kind == "s" and BN.Tongue("Spread out") or one.kind == "H" and BN.Tongue("You need a healer") or BN.Tongue(advice[1]), 4, unpack(RED))
end

function HEAR.out(one)
  Say(BN.Tongue("Get out of it!"), one.name, 4, unpack(RED))
end

function HEAR.phase(part)
  Say(BN.Speak("Something new begins at %d%%", part), "", 2, 0.72, 0.8, 1)
end

function HEAR.berserk(seconds)
  Say(BN.Speak("Berserk in %d seconds", seconds), "", seconds <= 10 and 3 or 2, unpack(RED))
end

function HEAR.pull(pull)
  if pull then
    Say(BN.Speak("Pull in %d seconds", pull.all), pull.who, 2, 0.55, 0.95, 0.6)
  else
    Say(BN.Tongue("No pull yet"), "", 2)
  end
end

HEAR["go"] = function()
  Say(BN.Tongue("Go!"), "", 3, 0.55, 0.95, 0.6)
end

HEAR["end"] = function(fight, killed, long, best)
  if killed then
    Say(BN.Speak("%s is defeated", fight.boss.name), best and BN.Speak("%s, your best time so far", BN.Clock(long)) or BN.Clock(long), 1, 0.55, 0.95, 0.6)
  end

  Bars.Look()
end

Fights.Watch(function(what, ...)
  if HEAR[what] then
    HEAR[what](...)
  end
end)

-- Bars

-- 4.2, 31 and 2:05
local function Time(left)
  return left < 10 and format("%.1f", left) or left < 60 and format("%d", ceil(left)) or BN.Clock(left)
end

local counted                           -- the last second of a countdown that was said

local function Draw(list)
  local shown = 0

  for _, bar in ipairs(list) do
    if shown < ROWS and (bar.berserk and bar.left <= LAST or not bar.berserk and bar.left <= AHEAD) then
      shown = shown + 1

      local row = box.rows[shown]
      local red, green, blue = Color(bar)
      local own = bar.pull or bar.berserk

      row.icon:SetTexture(bar.icon)
      row.name:SetText(own and BN.Tongue(bar.name) or bar.name)
      row.time:SetText(bar.late and BN.Tongue("now") or Time(bar.left))
      row.full:SetTexture(red, green, blue, 0.95)
      -- it gets shorter, and a late one is full and blinks
      row.full:SetWidth(max(1, (WIDE - TALL) * (bar.late and 1 or min(1, bar.left / min(bar.all, AHEAD)))))
      row.full:SetAlpha(bar.late and 0.55 + 0.4 * math.sin(GetTime() * 7) or 1)
      row:Show()
    end
  end

  for index = shown + 1, ROWS do
    box.rows[index]:Hide()
  end

  return shown
end

function Bars.Look()
  local list = May("bossbars") and Fights.Bars() or {}

  if (list[1] or moving) and not box then
    Make()
  end

  if not box then
    return
  end

  UI.Show(box, Draw(list) > 0 or moving)

  local pull = Fights.Pulling()
  local left = pull and ceil(pull.at - GetTime())

  if left and left <= 5 and left > 0 and left ~= counted then
    Say(tostring(left), "", 2, 0.55, 0.95, 0.6)
  end

  counted = left

  -- the words go away slowly
  local past = GetTime() - saidAt

  if moving then
    words:SetAlpha(1)
  elseif past > STAY + FADE then
    words:Hide()
  elseif past > STAY then
    words:SetAlpha(1 - (past - STAY) / FADE)
  end
end

-- Can they be moved? It ends by itself when a fight begins.
function Bars.Move(on)
  on = on and true or false

  if on and not box then
    Make()
  end

  moving = on

  if box then
    for _, frame in ipairs({ box, words }) do
      if not on and frame.moving then
        frame:GetScript("OnDragStop")(frame)
      end

      frame:EnableMouse(on)
      UI.Show(frame.head, on)
    end

    if on then
      words.big:SetText(BN.Tongue("Words for right now"))
      words.big:SetTextColor(1, 0.82, 0.3)
      words.small:SetText(BN.Tongue("and what to do"))
      words:Show()
    else
      saidAt = -99
    end
  end

  Bars.Look()
  BN.Changed()
end

function Bars.Moving()
  return moving
end

-- for the tests, and for the tour
function Bars.Frames()
  return box, words
end

function HEAR.begin(fight)
  if moving and not Fights.Trying() then
    Bars.Move(false)
  end

  if fight.berserk == nil and not next(fight.have) and May("bosswarn") then
    Say(fight.boss.name, BN.Tongue("New to me. I'll learn what he does."), 1, 0.72, 0.8, 1)
  end
end

BN.Start(function()
  BN.Every(0.1, function() BN.Safe(Bars.Look) end)
end)
