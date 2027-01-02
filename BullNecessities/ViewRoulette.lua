-- The roulette table of the Cowsino: the wheel with its ball at the left, the fields for the chips at the right. The rules are in Roulette.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Roulette, Tables = BN.UI, BN.Casino, BN.Roulette, BN.Tables
local cos, floor, max, min, pi, sin = math.cos, math.floor, math.max, math.min, math.pi, math.sin
local format, sub = string.format, string.sub

local SIZE = 248                        -- the wheel
local LEFT, NUMBERS, WIDE, HIGH, GAP = 270, 298, 31, 38, 1     -- where the table and its numbers begin, and how big a field is
local STEP = 2 * pi / 37
local SPIN = 5.4                        -- seconds until the ball lies still
local TURNS, ROUNDS = 1.4, 6            -- how often the wheel turns meanwhile, and how often the ball runs around it the other way
local RIM, POCKET = 0.462, 0.3          -- where the ball runs and where it comes to rest, in wheels from the middle
local COLORS = UI.FELT
local SHOWN = 14                        -- so many of the last numbers

local part = { cells = {} }
local pick = 2                          -- which of the five chips
local angle = 0                         -- of the wheel
local spin                              -- { at, number, back, sum, done, from, tick }
local result                            -- { number, won, sum }
local history = {}                      -- the last numbers of a table with others: { who = whose table, numbers }

-- the table with others that you sit at, or nil when you play alone
local function With()
  return Tables.At("roulette")
end

-- the wheel and its ball, turned so and so far. The ball lies at an angle of its own.
local function Turn(ball, far)
  local c, s = cos(angle) / 2, sin(angle) / 2

  part.wheel:SetTexCoord(0.5 - c - s, 0.5 + s - c, 0.5 - c + s, 0.5 + s + c, 0.5 + c - s, 0.5 - s - c, 0.5 + c + s, 0.5 - s + c)
  UI.Show(part.ball, ball)

  if ball then
    part.ball:ClearAllPoints()
    part.ball:SetPoint("CENTER", part.dish, "CENTER", far * SIZE * sin(ball), far * SIZE * cos(ball))
  end
end

-- the place of a number on the wheel, as an angle from its zero
local function Place(number)
  for index, other in ipairs(Roulette.WHEEL) do
    if other == number then
      return (index - 1) * STEP
    end
  end
end

local function Slow(t)
  return 1 - (1 - t) ^ 3
end

local function End()
  -- with others the table itself pays, see Tables.lua
  if spin.round then
    result = { number = spin.number, won = spin.back - spin.sum, back = spin.back, round = spin.round, looks = spin.looks }
    spin = nil
    table.insert(history, 1, result.number)
    history[SHOWN + 1] = nil
    BN.Changed()

    return
  end

  spin.done()
  result = { number = spin.number, won = spin.back - spin.sum, back = spin.back }
  spin = nil
  Casino.Joy(result.won, result.back - result.won)
  Casino.Sound(result.won > 0 and "LOOTWINDOWCOINSOUND" or "igBackPackCoinCancel")
  BN.Changed()
end

local function Move()
  local t = min(1, (GetTime() - spin.at) / SPIN)
  local slow = Slow(t)
  local goal = spin.from + 2 * pi * TURNS

  angle = spin.from + 2 * pi * TURNS * slow

  local ball = goal + Place(spin.number) + 2 * pi * ROUNDS * (1 - slow)
  -- late in its run it falls down to the pockets, and jumps twice
  local fall = min(1, max(0, (t - 0.62) / 0.3))
  local jump = fall > 0 and fall < 1 and math.abs(sin(fall * pi * 2.5)) * 0.05 * (1 - fall) or 0

  Turn(ball, RIM + (POCKET - RIM) * fall * fall + jump)

  -- it clatters past the pockets
  local tick = floor(ball / (STEP * 6))

  if tick ~= spin.tick and t < 0.97 then
    spin.tick = tick
    Casino.Sound("igMiniMapZoomIn")
  end

  if t >= 1 then
    End()
  end
end

local function Go()
  local number, back, sum, done = Roulette.Spin()

  if number then
    result, spin = nil, { at = GetTime(), number = number, back = back, sum = sum, done = done, from = angle % (2 * pi) }
  end
end

-- a round with others has its number
local function Went(table)
  if table.phase == "over" then
    local pays = table.pays or {}

    if history.who ~= table.who then
      history = { who = table.who }
    end

    result, spin = nil, { at = table.overAt, number = table.state.number, back = pays.back or 0, sum = pays.stake or 0, round = table.round, looks = not table.me, from = angle % (2 * pi) }
  end
end

-- "17: 35 to 1"
local NAMES = { red = "Red", black = "Black", odd = "Odd", even = "Even", low = "1 to 18", high = "19 to 36" }

local function Name(field)
  if sub(field, 1, 1) == "n" then
    return sub(field, 2)
  elseif sub(field, 1, 5) == "dozen" then
    local index = tonumber(sub(field, 6))

    return BN.Speak("%d to %d", index * 12 - 11, index * 12)
  elseif sub(field, 1, 6) == "column" then
    return "2:1"
  end

  return NAMES[field]
end

local function Cell(field, x, y, wide, high, color, words)
  local cell = CreateFrame("Button", nil, part.table)

  cell:SetPoint("TOPLEFT", x, y)
  cell:SetWidth(wide)
  cell:SetHeight(high)
  cell.color = COLORS[color or "cell"]
  cell.back = UI.Fill(cell, cell.color[1], cell.color[2], cell.color[3], 1)
  cell.edge = UI.Edge(cell, 0.2, { 0.95, 0.9, 0.75 })
  cell.label = UI.Line(cell, "GameFontHighlight", 0, -(high - 13) / 2, wide, "CENTER")
  UI.Wrote(cell.label)
  cell.label:SetText(words or Name(field))
  -- on a number the chip lies right on it, beside the words of the wide fields, and on the corner of the others
  cell.small = wide < 50

  local size = cell.small and 27 or wide > 90 and 25 or 22
  local pile = CreateFrame("Frame", nil, cell)

  pile:SetWidth(size)
  pile:SetHeight(size)

  if cell.small then
    pile:SetPoint("CENTER")
  elseif wide > 90 then
    pile:SetPoint("RIGHT", -4, 0)
  else
    pile:SetPoint("CENTER", cell, "TOPRIGHT", -9, -3)
  end

  pile.art = UI.Chip(pile, 0, 0, size)
  pile.sum = UI.Line(pile, "GameFontHighlightSmall", -8, -(size - 11) / 2, size + 16, "CENTER")
  cell.pile = pile

  local lit = cell:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.95, 0.75, 0.16)
  lit:SetAllPoints()
  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:SetScript("OnClick", function(_, which)
    if spin then
      return
    elseif With() then
      if which == "RightButton" then
        if Tables.Take(field, part.chips:Worth()) then
          Casino.Sound("igBackPackCoinCancel")
        end
      else
        local put = Tables.Put(field, part.chips:Worth())

        if put then
          Casino.Sound("igBackPackCoinSelect")
        elseif put == false then
          BN.HeadLine(UI.EMBER .. BN.Tongue("You don't have that many cowpies.") .. "|r")
        end
      end

      BN.Changed()
      return
    end

    result = nil

    if which == "RightButton" then
      Roulette.Take(field, part.chips:Worth())
      Casino.Sound("igBackPackCoinCancel")
    elseif Roulette.Put(field, part.chips:Worth()) then
      Casino.Sound("igBackPackCoinSelect")
    else
      BN.HeadLine(UI.EMBER .. BN.Tongue("You don't have that many cowpies.") .. "|r")
      return
    end

    BN.Changed()
  end)
  UI.Tip(cell, function()
    local pays = Roulette.FIELDS[field][1] - 1

    return format("%s  (%s)", BN.Tongue(Name(field)), BN.Speak("pays %d to 1", pays))
  end, function()
    local lines = { BN.Tongue("Click: puts the cowpie there that you've picked. Right-click: takes one back.") }

    for _, one in ipairs(With() and Tables.Shown() or {}) do
      if not one.me and one.bets[field] then
        lines[#lines + 1] = format("%s: %s", one.name, BN.Number(one.bets[field]))
      end
    end

    return table.concat(lines, "\n")
  end)
  part.cells[field] = cell
end

local function Build(frame)
  part.dish = MooSkin.Night(CreateFrame("Frame", nil, frame))
  part.dish:SetPoint("TOPLEFT", 6, -4)
  part.dish:SetWidth(SIZE)
  part.dish:SetHeight(SIZE)
  part.wheel = UI.Art(part.dish, "Roulette", 0, 0, SIZE, SIZE, "ARTWORK")
  part.ball = UI.Art(part.dish, "Dot", 0, 0, 13, 13, "OVERLAY")
  part.ball:SetVertexColor(1, 1, 0.97)
  part.dish:SetScript("OnUpdate", function()
    if spin then
      Move()
    end
  end)
  -- Moophisto sits in the middle of it, and he doesn't turn
  part.head = UI.Art(part.dish, "Head", SIZE / 2 - 19, 19 - SIZE / 2, 38, 38, "OVERLAY")

  part.box = UI.Plate(frame, 6, -266, 46, 46, COLORS.felt)
  part.number = UI.Line(part.box, "GameFontNormalLarge", 0, -14, 46, "CENTER")
  UI.Wrote(part.number)
  part.words = UI.Line(frame, "GameFontNormal", 62, -272, 196)
  part.won = UI.Line(frame, "GameFontHighlight", 62, -291, 196)
  part.shown = {}

  for index = 1, SHOWN do
    part.shown[index] = UI.Before(frame, 6 + (index - 1) * 17.7, -326)
  end

  -- the felt, and on it everything keeps its colors
  local felt = UI.Plate(frame, LEFT - 8, -4, 732 - LEFT + 8, 197, COLORS.felt, 10)

  part.table = MooSkin.Keep(CreateFrame("Frame", nil, frame))
  part.table:SetAllPoints()
  part.table:SetFrameLevel(felt:GetFrameLevel() + 1)
  Cell("n0", LEFT, -14, NUMBERS - LEFT - GAP, 3 * HIGH - GAP, "green")

  for index = 0, 11 do
    for row = 0, 2 do
      local number = index * 3 + 3 - row

      Cell("n" .. number, NUMBERS + index * (WIDE + GAP), -14 - row * HIGH, WIDE, HIGH - GAP, Roulette.Color(number))
    end
  end

  for row = 0, 2 do
    Cell("column" .. (3 - row), NUMBERS + 12 * (WIDE + GAP), -14 - row * HIGH, 42, HIGH - GAP)
  end

  local y, wide = -14 - 3 * HIGH, 4 * (WIDE + GAP)

  for index = 1, 3 do
    Cell("dozen" .. index, NUMBERS + (index - 1) * wide, y, wide - GAP, 30)
  end

  for index, one in ipairs({ { "low" }, { "even" }, { "red", "red" }, { "black", "black" }, { "odd" }, { "high" } }) do
    Cell(one[1], NUMBERS + (index - 1) * wide / 2, y - 31, wide / 2 - GAP, 32, one[2])
  end

  part.hint = UI.Line(frame, "GameFontHighlightSmall", LEFT, -211, 300)
  MooSkin.Ink(part.hint, "soft")
  part.hint:SetText("Pick a cowpie, and click on the table")
  part.chips = UI.Chooser(frame, LEFT + 2, -230, 36, function() return pick end, function(index) pick = index end)
  part.sum = UI.Line(frame, "GameFontNormal", LEFT + 224, -241, 236)
  part.go = UI.Button(frame, "Spin", LEFT, -281, 128, function()
    if With() then
      Tables.Ready()
    else
      Go()
    end
  end, "main", 32)
  part.again = UI.Button(frame, "Same again", LEFT + 136, -281, 104, function()
    if With() then
      Tables.Again()
    elseif Roulette.Again(1) then
      Go()
    end
  end, "plain", 32)
  UI.Tip(part.again, "Same again", "The cowpies of the last spin once more, and the wheel turns right away.")
  part.double = UI.Button(frame, "Double", LEFT + 246, -281, 84, function()
    if With() then
      Tables.Double()
    else
      Roulette.Again(2)
    end
  end, "quiet", 32)
  UI.Tip(part.double, "Double", "Twice as much on each field that has cowpies.")
  part.clear = UI.Button(frame, "Clear", LEFT + 372, -281, 84, function()
    if With() then
      Tables.Clear()
    else
      Roulette.Clear()
    end
  end, "quiet", 32)
  part.rules = UI.Label(frame, "GameFontHighlightSmall", LEFT, -322, 456)
  MooSkin.Ink(part.rules, "soft")
  Turn(nil)
end

local function Refresh()
  local with = With()

  -- what's left of a round with others, or of one alone
  if result and result.round ~= (with and with.round or nil) then
    result = nil
  end

  if spin and spin.round and not with then
    spin = nil
  end

  local own = with and (with.phase == "bets" and with.bets or with.me and with.list[with.me].bets or with.bets)
  local sum = with and Tables.Sum(own) or Roulette.Sum()
  local bets = own or next(Roulette.bets) and Roulette.bets or (spin or result) and Roulette.Last() or {}
  local others = with and Tables.Others() or {}

  part.chips:Refresh()
  part.rules:SetText(BN.Speak("The green zero pays %d to 1, every other number 35 to 1, a dozen or a column 2 to 1, and the lowest row 1 to 1. When it's the zero, only the zero wins.", Roulette.FIELDS.n0[1] - 1))

  for field, cell in pairs(part.cells) do
    local chips = bets[field]
    local wins = result and Roulette.FIELDS[field][2](result.number)
    local own = result and field == "n" .. result.number

    Casino.Dots(cell, field, others)
    UI.Show(cell.pile, chips)
    -- the number below a chip would shine through it
    UI.Show(cell.label, not (chips and cell.small))

    if chips then
      cell.pile.sum:SetText(BN.Short(chips))
      cell.pile.art:Dye(UI.ChipFor(chips))
      UI.ChipInk(cell.pile.sum, UI.ChipFor(chips))
      cell.pile:SetAlpha(result and not wins and 0.4 or 1)
    end

    for _, line in ipairs(cell.edge) do
      line:SetTexture(own and 1 or 0.95, own and 0.82 or 0.9, own and 0.35 or 0.75, own and 1 or wins and 0.75 or 0.2)
    end

    cell.back:SetTexture(cell.color[1] * (own and 1.5 or 1), cell.color[2] * (own and 1.5 or 1), cell.color[3] * (own and 1.5 or 1), 1)
  end

  local number = result and result.number

  part.box:Dye(COLORS[number and Roulette.Color(number) or "felt"])
  BN.Verbatim(part.number, number and tostring(number) or "")
  part.words:SetText((spin or with and with.phase == "play") and "No more bets" or number and (number == 0 and (bets.n0 and "Zero: green wins!" or "Zero: the house wins") or BN.Speak("The ball landed on %d", number)) or "Place your bets")
  part.won:SetText(result and not result.looks and (result.back > 0 and BN.Speak("%s cowpies come back, %s", BN.Number(result.back), UI.Won(result.won)) or BN.Speak("%s cowpies", UI.Won(result.won))) or "")

  for index, box in ipairs(part.shown) do
    local one = (with and (history.who == with.who and history or {}) or Roulette.Shown())[index]

    UI.Show(box, one)

    if one then
      box:Put(one, Roulette.Color(one))
    end
  end

  part.sum:SetText(sum > 0 and BN.Speak("On the table: %s", BN.Tongue(BN.Plural(sum, "cowpie"))) or "")

  -- after a round the next step is the same once more, until something new lies there
  local again = sum == 0 and not spin and (with and Tables.CanAgain() or not with and Roulette.CanAgain())

  part.go:Look(again and "plain" or "main")
  part.again:Look(again and "main" or "plain")

  if with then
    part.go:Words(with.ready and not with.closed and with.phase == "bets" and "Waiting..." or "Ready")
    part.go:Usable(Tables.Bets() and sum > 0 and not with.ready)
    part.again:Usable(Tables.CanAgain())
    part.double:Usable(Tables.CanDouble())
    part.clear:Usable(Tables.Bets() and sum > 0)

    return
  end

  part.go:Words("Spin")
  part.go:Usable(sum > 0 and not spin)
  part.again:Usable(not spin and Roulette.CanAgain())
  part.double:Usable(not spin and sum > 0 and sum * 2 <= Casino.Chips())
  part.clear:Usable(not spin and sum > 0)
end

Casino.Views = Casino.Views or {}
Casino.Views.roulette = { build = Build, refresh = Refresh, busy = function() return spin ~= nil end, alone = function() return spin ~= nil and not spin.round end, went = Went, parts = function()
  return { wheel = part.dish, table = part.cells.n0 and { part.cells.n0, part.cells.column1, part.cells.high }, chips = part.chips and part.chips.buttons, go = part.go, cells = part.cells }
end }
