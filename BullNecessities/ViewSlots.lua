-- The slot machine of the Cowsino: three reels that run and stop one after the other, and next to them what each hat pays. The rules are in Slots.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Slots = BN.UI, BN.Casino, BN.Slots
local floor, max, min = math.floor, math.max, math.min

local SEAT, GAP = 86, 4                 -- how big a picture is on the reels
local X, Y = 30, -16                    -- the first reel
local STOPS = { 0.9, 1.35, 1.8 }        -- seconds until each of them stands still
local SPEED = 17                        -- pictures in a second
local SETTLE = 0.16                     -- seconds in which a reel swings back
local AGAIN, LONGER = 0.9, 2.2          -- seconds until it pulls again by itself, and after a win
local COLORS = { { 1, 0.82, 0.35 }, { 0.45, 0.85, 0.6 }, { 0.45, 0.7, 1 }, { 1, 0.5, 0.4 }, { 0.85, 0.6, 1 } }     -- of the five lines

local part = { reels = {}, lines = {}, pays = {} }
local pick = 1                          -- which chip lies on each line
local stops = { 4, 9, 16 }              -- where the reels stand
local run                               -- { at, one = Slots.Pull(), from, stopped }
local won                               -- the last one, for its lines
local auto, nextAt                      -- it goes on by itself

local function Each()
  return Casino.Values()[pick]
end

-- puts the pictures of a reel where they belong. at: a number with a part behind the point while it runs
local function Lay(reel, at)
  local one = part.reels[reel]
  local whole = floor(at)
  local shift = at - whole

  for row = 0, 3 do
    local picture = one[row + 1]
    local sign = Slots.Sign(reel, whole, row)

    if picture.sign ~= sign then
      picture.sign = sign
      UI.MooAt(picture, Slots.SIGNS[sign][1])
    end

    picture:ClearAllPoints()

    -- the reel is a window: what sticks out at the top or at the bottom is cut
    local top = (row - 1 + shift) * (SEAT + GAP)
    local over, under = max(0, -top), max(0, top + SEAT - 3 * SEAT - 2 * GAP)
    local high = SEAT - over - under

    UI.Show(picture, high > 1)

    if high > 1 then
      picture:SetPoint("TOPLEFT", one.frame, "TOPLEFT", 0, -max(0, top))
      picture:SetHeight(high)
      UI.MooAt(picture, Slots.SIGNS[sign][1], over / SEAT, 1 - under / SEAT)
    end
  end
end

local function Pull()
  nextAt = nil

  local one = not run and Slots.Pull(Each())

  if one then
    run, won = { at = GetTime(), one = one, from = { stops[1], stops[2], stops[3] }, stopped = 0 }, nil
    Casino.Sound("igMiniMapOpen")
  else
    auto = false
  end

  BN.Changed()
end

local function End()
  local one = run.one

  stops, run, won = one.stops, nil, one
  one.pay()

  Casino.Joy(one.back - one.sum, one.sum)

  if one.back > 0 then
    Casino.Sound(one.back >= one.sum and "LOOTWINDOWCOINSOUND" or "igBackPackCoinSelect")
  end

  nextAt = auto and GetTime() + (one.back > one.sum and LONGER or AGAIN) or nil
  BN.Changed()
end

local function Move()
  if not run then
    if nextAt and auto and GetTime() >= nextAt then
      Pull()
    end

    -- the lines that have won take turns
    if won and won.wins[1] then
      local shown = floor(GetTime() * 1.6) % #won.wins + 1

      for index, line in ipairs(part.lines) do
        local on = won.wins[shown][1] == index

        for _, mark in ipairs(line.marks) do
          UI.Show(mark, on)
        end
      end
    end

    return
  end

  local age = GetTime() - run.at

  for reel = 1, 3 do
    local strip = #Slots.REELS[reel]
    local goal, left = run.one.stops[reel], STOPS[reel] - age

    if left > 0 then
      Lay(reel, (goal - left * SPEED) % strip + strip)
    else
      -- it goes a bit too far and swings back
      local swing = left > -SETTLE and math.sin(-left / SETTLE * math.pi) * -0.12 or 0

      Lay(reel, goal + swing + strip)

      if run.stopped < reel then
        run.stopped = reel
        Casino.Sound("igMiniMapZoomIn")
      end
    end
  end

  if age > STOPS[3] + SETTLE then
    End()
  end
end

local function Build(frame)
  local wide = 3 * SEAT + 2 * GAP
  -- the machine is dark in both looks
  local night = MooSkin.Night(CreateFrame("Frame", nil, frame))

  night:SetAllPoints()

  local box = UI.Box(night, 0, 0, wide + 2 * X, wide + 2 * -Y, 1, 0)

  part.box = box
  box.back:SetTexture(0.2, 0.07, 0.09, 1)

  for reel = 1, 3 do
    local seat = CreateFrame("Frame", nil, box)

    seat:SetPoint("TOPLEFT", X + (reel - 1) * (SEAT + GAP), Y)
    seat:SetWidth(SEAT)
    seat:SetHeight(wide)
    UI.Fill(seat, 0.05, 0.035, 0.06, 1)
    part.reels[reel] = { frame = seat }

    for row = 1, 4 do
      part.reels[reel][row] = UI.Moo(seat, 1, 0, 0, SEAT)
    end
  end

  -- a line that has won gets a frame around its three pictures, and its number stands at both sides
  local top = CreateFrame("Frame", nil, box)

  top:SetAllPoints()
  top:SetFrameLevel(box:GetFrameLevel() + 5)

  for index, line in ipairs(Slots.LINES) do
    local color, marks = COLORS[index], {}

    for reel, row in ipairs(line) do
      local x, y = X + (reel - 1) * (SEAT + GAP), Y - (row - 1) * (SEAT + GAP)

      for _, side in ipairs({ { 0, 0, SEAT, 3 }, { 0, 3 - SEAT, SEAT, 3 }, { 0, 0, 3, SEAT }, { SEAT - 3, 0, 3, SEAT } }) do
        local mark = top:CreateTexture(nil, "OVERLAY")

        mark:SetTexture(color[1], color[2], color[3], 1)
        mark:SetPoint("TOPLEFT", x + side[1], y + side[2])
        mark:SetWidth(side[3])
        mark:SetHeight(side[4])
        mark:Hide()
        marks[#marks + 1] = mark
      end
    end

    -- its number stands where it begins and where it ends
    for _, side in ipairs({ { 6, line[1] }, { X + 3 * SEAT + 2 * GAP + 6, line[3] } }) do
      local number = UI.Line(top, "GameFontNormal", side[1], Y - (side[2] - 1) * (SEAT + GAP) - SEAT / 2 + 6 + (index > 3 and (side[2] == 1 and 26 or -26) or 0), 18, "CENTER")

      number:SetTextColor(color[1], color[2], color[3])
      BN.Verbatim(number, tostring(index))
    end

    part.lines[index] = { marks = marks }
  end

  -- what the hats pay
  local at = wide + 2 * X + 14

  UI.Line(frame, "GameFontNormal", at, -2, 380):SetText("Three in a line pay, for each cowpie on it")

  for index, sign in ipairs(Slots.SIGNS) do
    local column, row = (index - 1) % 2, floor((index - 1) / 2)
    local x, y = at + column * 196, -24 - row * 44

    UI.Moo(frame, sign[1], x, y, 38)
    MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", x + 46, y - 6, 144), "soft"):SetText(sign[3])

    local pays = UI.Line(frame, "GameFontNormal", x + 46, y - 20, 144)

    BN.Verbatim(pays, BN.Number(sign[2]))
    part.pays[index] = pays
  end

  part.note = UI.Label(frame, "GameFontHighlightSmall", at, -206, 392)
  MooSkin.Ink(part.note, "soft")
  part.note:SetText("The croupier stands for every other hat. Two explorers from the left give one cowpie back. There are five lines: the three rows, and both ways across.")
  part.won = UI.Line(frame, "GameFontNormalLarge", at, -250, 392)
  part.how = UI.Line(frame, "GameFontHighlightSmall", at, -272, 392)
  MooSkin.Ink(part.how, "soft")

  local y = -(wide + 2 * -Y) - 12

  part.hint = UI.Line(frame, "GameFontHighlightSmall", 2, y - 1, 220)
  MooSkin.Ink(part.hint, "soft")
  part.hint:SetText("On each of the five lines")
  part.chips = UI.Chooser(frame, 2, y - 18, 36, function() return pick end, function(index)
    if not run then
      pick = index
    end
  end)
  part.go = UI.Button(frame, "", at, y - 16, 184, function()
    auto = false
    Pull()
  end, "main", 34)
  part.auto = UI.Button(frame, "", at + 194, y - 16, 116, function()
    auto = not auto

    if auto and not run then
      Pull()
    end
  end, "quiet", 34)
  UI.Tip(part.auto, "By itself", "It pulls again and again until you stop it, until you run out of cowpies, or until this window is closed.")
  box:SetScript("OnUpdate", Move)

  for reel = 1, 3 do
    Lay(reel, stops[reel] + #Slots.REELS[reel])
  end
end

local function Refresh()
  local sum = Each() * #Slots.LINES

  part.chips:Refresh()

  if not (won and won.wins[1]) then
    for _, line in ipairs(part.lines) do
      for _, mark in ipairs(line.marks) do
        mark:Hide()
      end
    end
  end

  part.won:SetText(run and "" or won and (won.back > 0 and BN.Speak("%s cowpies!", BN.Number(won.back)) or "Nothing this time") or "")
  MooSkin.Ink(part.won, won and won.back > 0 and "goldink" or "soft")
  part.how:SetText(won and won.back > 0 and BN.Speak("%s, and you've put in %s", BN.Tongue(BN.Plural(#won.wins, "winning line")), BN.Number(won.sum)) or "")
  part.go:Words(BN.Speak("Pull for %s", BN.Tongue(BN.Plural(sum, "cowpie"))))
  part.go:Usable(not run and sum <= Casino.Chips())
  part.auto:Words(auto and "Stop" or "By itself")
  part.auto:Look(auto and "on" or "quiet")
  part.auto:Usable(auto or sum <= Casino.Chips())
end

Casino.Views = Casino.Views or {}
Casino.Views.slots = { build = Build, refresh = Refresh, leave = function() auto, nextAt = false, nil end, busy = function() return run ~= nil end, parts = function()
  return { reels = part.box, seats = part.reels, pays = part.pays, chips = part.chips and part.chips.buttons, go = part.go, auto = part.auto }
end }
