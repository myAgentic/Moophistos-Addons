-- The settings: the timer, and the Cowsino, which can be switched off completely.

local _, BN = ...

local UI = BN.UI

local HALF, RIGHT = 244, 272            -- how wide one of the two columns is, and where the second one begins
local ROW = 22                          -- from one line to the next
local SET = 138                         -- where a line's buttons begin

local ticks, part = {}, {}

local TIMER = {
  { "timer", "Timer on the screen", "Ten marks for the ten dungeons an hour of your account, and when all of them are taken it counts down until the next one lets you in. Drag it anywhere, and right-click it for more. /lockout does the same." },
  { "timeridle", "Also when there was no dungeon in the last hour" },
  { "timernote", "Say when the next dungeon is free", "With a small note and a sound, never in a fight." },
  { "timerlock", "Lock it where it is" },
}

local COWS = {
  { "cowsino", "The Cowsino (off: only the timer stays)", "Roulette, blackjack, craps, slots and poker for free cowpies, on a floor with everybody else. Without the tick it's completely gone, with its notes and its hidden chat channel, and only the timer stays.",
    function(on) BN.Switch.Set("casino", on) end, function() return BN.Switch.On("casino") end },
  { "casinooffer", "Offer it when no dungeon is left this hour", "After the last of ten dungeons a small note asks whether you want to go there. Never in a dungeon or a fight." },
  { "casinosound", "Its sounds: cowpies, cards and the wheel" },
  { "bell", "Messages from Moophisto", "When he has something to say to everybody who plays with this addon, a small note comes up at the top of the screen, never during a fight, and it goes away by itself." },
}

local function Column(frame, title, list, x, y)
  UI.Line(frame, "GameFontHighlight", x, y, HALF):SetText(title)

  for index, one in ipairs(list) do
    local tick = UI.Tick(frame, one[2], x, y - index * ROW, HALF, function(on)
      if one[4] then
        one[4](on)
      else
        BN.opt[one[1]] = on
      end

      BN.Countdown.Look()
      BN.Changed()
    end)

    if one[3] then
      UI.Tip(tick, one[2], one[3])
    end

    -- what only the Cowsino does is gray without it
    ticks[#ticks + 1] = { tick, one[5] or function() return BN.opt[one[1]] end, string.sub(one[1], 1, 6) == "casino" }
  end
end

local function Rule(frame, y)
  local line = MooSkin.Fill(frame:CreateTexture(nil, "ARTWORK"), "line")

  line:SetPoint("TOPLEFT", 4, y)
  line:SetWidth(BN.WIDE - 8)
  line:SetHeight(1)
  MooSkin.Hair(line, true)
end

-- a line with less and more at its right end. Returns what shows the number.
local function Steps(frame, words, tip, y, change)
  local less = UI.Button(frame, "-", 4 + SET, y, 24, function() change(-10) end, "quiet", 20)
  local more = UI.Button(frame, "+", 4 + HALF - 24, y, 24, function() change(10) end, "quiet", 20)

  UI.Line(frame, "GameFontHighlightSmall", 4, y - 4, SET - 6):SetText(words)

  if tip then
    UI.Tip(less, words, tip)
    UI.Tip(more, words, tip)
  end

  return UI.Line(frame, "GameFontHighlightSmall", 4 + SET + 26, y - 4, HALF - SET - 52, "CENTER"), less, more
end

local function Build(frame)
  Column(frame, "Dungeon Lockout Countdown", TIMER, 4, -6)
  Column(frame, "Cowsino For Moogenerates", COWS, RIGHT, -6)
  Rule(frame, -126)
  UI.Line(frame, "GameFontHighlight", 4, -138, HALF):SetText("The windows")

  -- the same four things as in the suite's settings
  local y = -160

  UI.Line(frame, "GameFontHighlightSmall", 4, y - 4, SET - 6):SetText("Dark or light")
  part.look = UI.Choice(frame, 4 + SET, y, { { false, "Dark", 52 }, { true, "Light", 51 } }, function() return BN.opt.light and true or false end, BN.Light, 20)
  part.words, part.wordsless, part.wordsmore = Steps(frame, "Size of the words", "Larger words in the same windows, and where a line has no room for them it stays as it is. To make everything bigger, pull at the corner of a window.", y - 24, function(by)
    BN.TextSize(BN.opt.textsize + by)
  end)
  part.size, part.sizeless, part.sizemore = Steps(frame, "Size of all windows", nil, y - 48, function(by)
    BN.opt.winsize = BN.Clamp(BN.opt.winsize + by, 50, 200)
    MooSize.Refresh()
  end)
  UI.Line(frame, "GameFontHighlightSmall", 4, y - 76, SET - 6):SetText("Language")

  local tongues = {}

  for index, one in ipairs(BN.LANGUAGES) do
    tongues[index] = { one[1], one[2] }
  end

  part.lang = UI.Drop(frame, 4 + SET, y - 72, HALF - SET, tongues, function() return BN.opt.lang end, BN.SetLanguage, 20)
  part.open = UI.Button(frame, "To the Cowsino", RIGHT, y, HALF, function() BN.OpenPage("casino") end, "quiet", 22)

  -- everything that somebody has ticked off with "Never ask this again"
  part.asks = UI.Button(frame, "", RIGHT, y - 28, HALF, function()
    BN.db.unasked = nil
    BN.Say("I ask you everything again.")
    BN.Changed()
  end, "quiet", 20)
  UI.Tip(part.asks, "Bring the questions back", "All of those that you've ticked off with \"Never ask this again\".")
  Rule(frame, -262)

  local more = MooSkin.Ink(UI.Label(frame, "GameFontHighlightSmall", 4, -272, BN.WIDE - 8), "soft")

  more.airy = true
  more:SetText("This timer is a small part of Bull Necessities by Moophisto. The whole suite also has routes for the call board, leveling from 1 to 80, builds and Moo Chat. With it you don't need this one any more. "
    .. "Get both with EbonForge, or from github.com/myAgentic/Moophistos-Addons.")
end

local function Refresh()
  for _, one in ipairs(ticks) do
    one[1]:Set(one[2]())
    one[1]:Usable(not one[3] or BN.Switch.On("casino"))
  end

  part.look:Refresh()
  part.words:SetText(BN.opt.textsize .. "%")
  part.wordsless:Usable(BN.opt.textsize > BN.TEXTSIZES[1])
  part.wordsmore:Usable(BN.opt.textsize < BN.TEXTSIZES[2])
  part.size:SetText(BN.opt.winsize .. "%")
  part.sizeless:Usable(BN.opt.winsize > 50)
  part.sizemore:Usable(BN.opt.winsize < 200)
  part.lang:Refresh()
  UI.Show(part.open, BN.Switch.On("casino"))

  local off = UI.Silent()

  part.asks:Words(BN.Speak("Bring %d questions back", off))
  UI.Show(part.asks, off > 0)
end

BN.Page({ name = "settings", title = "Settings", moo = 17, build = Build, refresh = Refresh })
