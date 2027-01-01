-- The settings: the timer, and the Cowsino, which can be switched off completely.

local _, BN = ...

local UI = BN.UI

local HALF = 252                        -- how wide one of the two columns is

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
  UI.Line(frame, "GameFontNormal", x, y, HALF):SetText(title)

  for index, one in ipairs(list) do
    local tick = UI.Tick(frame, one[2], x, y - 4 - index * 20, HALF, function(on)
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

    ticks[#ticks + 1] = { tick, one[5] or function() return BN.opt[one[1]] end }
  end
end

local function Size(step)
  return function()
    BN.opt.winsize = BN.Clamp(BN.opt.winsize + step, 50, 200)
    MooSize.Refresh()
  end
end

local function Build(frame)
  Column(frame, "Dungeon Lockout Countdown", TIMER, 4, -8)
  Column(frame, "Cowsino For Moogenerates", COWS, 272, -8)

  UI.Line(frame, "GameFontNormal", 4, -124, HALF):SetText("The windows")
  UI.Line(frame, "GameFontHighlightSmall", 4, -148, 110):SetText("Size of all windows")
  UI.Button(frame, "-", 150, -144, 20, Size(-10), "quiet", 18)
  part.size = UI.Line(frame, "GameFontHighlightSmall", 172, -148, 44, "CENTER")
  UI.Button(frame, "+", 218, -144, 20, Size(10), "quiet", 18)
  UI.Line(frame, "GameFontHighlightSmall", 4, -172, 110):SetText("Language")

  local tongues = {}

  for index, one in ipairs(BN.LANGUAGES) do
    tongues[index] = { one[1], one[2] }
  end

  part.lang = UI.Drop(frame, 150, -168, 90, tongues, function() return BN.opt.lang end, BN.SetLanguage, 18)
  part.open = UI.Button(frame, "To the Cowsino", 272, -140, 160, function() BN.OpenPage("casino") end, "main", 26)

  -- everything that somebody has ticked off with "Never ask this again"
  part.asks = UI.Button(frame, "", 272, -172, 160, function()
    BN.db.unasked = nil
    BN.Say("I ask you everything again.")
    BN.Changed()
  end, "quiet", 20)
  UI.Tip(part.asks, "Bring the questions back", "All of those that you've ticked off with \"Never ask this again\".")

  local box = UI.Box(frame, 0, -206, BN.WIDE, 96, 0.8, 0.3)
  local more = UI.Label(box, "GameFontHighlightSmall", 12, -12, BN.WIDE - 24)

  more:SetTextColor(0.8, 0.75, 0.82)
  more:SetText("This is a part of Bull Necessities by Moophisto. The whole suite has routes for the call board, leveling 1 to 80, builds with Echoes and affixes, Moo Chat, and a lot more. It has this timer and the Cowsino, too, so with it you don't "
    .. "need this one any more. Get both with EbonForge, or from github.com/myAgentic/Moophistos-Addons.")
end

local function Refresh()
  for _, one in ipairs(ticks) do
    one[1]:Set(one[2]())
  end

  part.size:SetText(BN.opt.winsize .. "%")
  part.lang:Refresh()
  UI.Show(part.open, BN.Switch.On("casino"))

  local off = UI.Silent()

  part.asks:Words(string.format("Bring %d questions back", off))
  UI.Show(part.asks, off > 0)
end

BN.Page({ name = "settings", title = "Settings", moo = 17, build = Build, refresh = Refresh })
