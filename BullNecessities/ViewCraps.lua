-- The craps table of the Cowsino: Moophisto stands at its left end, shakes the dice, blows on them and throws them against the wall at the other end. Below the way of the dice lie the fields for the bets.
-- The rules are in Craps.lua, and his pictures come from art/clay/craps.py.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Craps, PICS, Tables = BN.UI, BN.Casino, BN.Craps, BN.CRAPS, BN.Tables
local abs, floor, max, min, pi, random, sin = math.abs, math.floor, math.max, math.min, math.pi, math.random, math.sin
local format = string.format

local SIDE, STAGE = 172, 190            -- his place at the left: how wide, and how high
local LEFT, WIDE, GAP = 182, 546, 2     -- the table: where it begins, how wide it is, and the room between two fields
local LANE = 84                         -- where the dice roll
local MID, SEAT, GROW = 76, -106, 1.08  -- the middle of his pictures, and how big he is
local BONE = 42                         -- a die
local WALL = 24                         -- how thick the wall is that they bounce off
local HAND, HIGH = -26, 58              -- where they leave his hand, from the left end of the table, and how high they fly
local SHAKE, BLOW, BACK, SWING = 0.95, 1.4, 1.62, 1.72     -- seconds until he has shaken them, has blown on them, is at the end of his swing, and lets them go
local AFTER, OUT, LIE = 2, 2.3, 3.1     -- until he stands up again, until the dice are at the wall, and until they lie still
local MOOD = 2.6                        -- seconds that he's glad or sad
local COLORS = UI.FELT
local SHOWN, ROW = 18, 9                -- so many of the last throws, and how many of them in a row

-- what's written on a field, what it pays, and what one should know about it
local NUMBER = "Wins each time that this number comes, and stays there until a 7 takes it."
local DOUBLE = "Wins when this number comes with two equal dice, and stays there. It's lost when the number comes in another way, or with a 7."
local ONCE = "Only for the next throw."
local WORDS = {
  pass = { "Pass line", "1:1", "The first throw wins with a 7 or 11 and loses with a 2, 3 or 12. Any other number is the point, and then it has to come again before a 7. With a point nothing can be changed here." },
  dont = { "Don't pass", "1:1", "The other way around. At the first throw a 2 or 3 wins, a 7 or 11 loses, and with a 12 it stays there. With a point the 7 wins. Nothing can be changed here then." },
  odds = { "Odds", nil, "More on the pass line as soon as there's a point. It pays 2 to 1 for a 4 or 10, 3 to 2 for a 5 or 9, and 6 to 5 for a 6 or 8, so the house keeps nothing of it. At most 3, 4 or 5 times what lies on the line." },
  field = { "Field: 2 3 4 9 10 11 12", nil, "Only for the next throw. A 2 pays 2 to 1, a 12 pays 3 to 1, and the others 1 to 1." },
  seven = { "Any 7", "4:1", ONCE }, craps = { "2, 3 or 12", "7:1", ONCE }, two = { "2", "30:1", ONCE }, eleven = { "11", "15:1", ONCE }, twelve = { "12", "30:1", ONCE },
}

for number, pays in pairs(Craps.PLACE) do
  WORDS["place" .. number] = { tostring(number), format("%d:%d", pays[1], pays[2]), NUMBER }
end

for number, pays in pairs(Craps.HARD) do
  WORDS["hard" .. number] = { format("%d + %d", number / 2, number / 2), format("%d:1", pays), DOUBLE }
end

local LINES = {
  bet = { "Place your bets. I've warmed them up.", "These dice are honest. I raised them myself.", "Who wants a 7? Everybody wants a 7." },
  point = { "Now the same once more, and no 7!", "Don't say that number with the 7." },
  win = { "Winner! Who taught you that?", "My wrist is worth every cowpie.", "Moo-ney for you." },
  lose = { "Blame the dice, not the bull.", "The house says moo.", "That was the wind." },
}

local part = { cells = {} }
local pick = 2                          -- which of the five chips
local throw                             -- { at, one, two, done, from = { where each of them comes to rest }, hit, wall, noise }
local result                            -- { one, two, sum, point = the one before, next, won, back, hits, at }
local said                              -- { key, text }
local does                              -- the picture that one sees of him
local history = {}                      -- the last throws at a table with others: { who = whose table, throws }

-- the table with others that you sit at, or nil when you play alone
local function With()
  return Tables.At("craps")
end

-- your bets, the point, and what was there at the last throw: of that table, or of your own one
local function Here()
  local with = With()

  if with then
    -- the point of the next round counts as soon as the dice lie still
    local over = with.phase == "over" and not throw

    return with.bets, tonumber(over and with.next or not over and with.kept or nil), with.last or {}
  end

  return Craps.bets, Craps.point, Craps.Last()
end

local function Him(name)
  if does ~= name then
    does = name

    local one = PICS.him[name]

    part.him:SetTexCoord(one[1] / PICS.wide, (one[1] + one[3]) / PICS.wide, one[2] / PICS.tall, (one[2] + one[4]) / PICS.tall)
    part.him:SetWidth(one[3] * GROW)
    part.him:SetHeight(one[4] * GROW)
    part.him:ClearAllPoints()
    part.him:SetPoint("TOPLEFT", part.top, "TOPLEFT", MID + one[5] * GROW, SEAT - one[6] * GROW)
  end
end

-- x, y: its middle, from the upper left corner of the table
local function Bone(index, picture, x, y)
  local one, bone = PICS.bones[picture], part.bones[index]

  bone:SetTexCoord(one[1] / PICS.wide, (one[1] + one[3]) / PICS.wide, one[2] / PICS.tall, (one[2] + one[4]) / PICS.tall)
  bone:ClearAllPoints()
  bone:SetPoint("CENTER", part.top, "TOPLEFT", LEFT + x, y)
  bone:Show()
end

-- a die with this number on top. The two of them are seen from two sides.
local function Top(index, number)
  return 8 + (index - 1) * 6 + number
end

-- Where a die is at this moment. They fly to the wall, bounce off it and roll back to where they come to rest.
local function Fly(index, age)
  local rest = throw.rest[index]
  local wall = WIDE - WALL - BONE / 2

  age = age - (index - 1) * 0.06

  if age < SWING then
    part.bones[index]:Hide()
  elseif age < OUT then
    local t = (age - SWING) / (OUT - SWING)
    -- it touches the felt once on its way
    local hop = t < 0.62 and sin(t / 0.62 * pi) * HIGH * 0.62 or sin((t - 0.62) / 0.38 * pi) * 16

    Bone(index, floor(age * 26 + index * 3) % 8 + 1, HAND + (wall - HAND) * t, -66 + (rest[2] + 66) * t + hop)
  elseif age < LIE - 0.06 then
    local t = (age - OUT) / (LIE - 0.06 - OUT)
    local slow = 1 - (1 - t) ^ 2.4
    local hop = abs(sin(t * pi * 2.5)) * 20 * (1 - t) ^ 1.5

    Bone(index, t > 0.86 and Top(index, index == 1 and throw.one or throw.two) or floor(slow * 15 + index * 3) % 8 + 1, wall + (rest[1] - wall) * slow, rest[2] + hop)

    if index == 1 and not throw.wall then
      throw.wall = true
      Casino.Sound("igMiniMapZoomOut")
    end
  else
    Bone(index, Top(index, index == 1 and throw.one or throw.two), rest[1], rest[2])
  end
end

-- two places at the right half of the lane, next to each other
local function Places()
  local x = 330 + random() * 80

  return { { x, -40 - random() * 12 }, { x + BONE + 6 + random() * 26, -34 - random() * 16 } }
end

local function Move(now)
  local age = now - throw.at

  if age < SHAKE then
    local beat = floor(age * 11)

    Him(beat % 2 == 0 and "shake" or "shake2")

    if beat ~= throw.noise then
      throw.noise = beat
      Casino.Sound("igMiniMapZoomIn")
    end
  else
    Him(age < BLOW and "blow" or age < BACK and "back" or age < SWING and "swing" or age < AFTER and "throw" or age < OUT + 0.15 and "after" or "ready")
  end

  Fly(1, age)
  Fly(2, age)

  if age >= LIE then
    local done = throw.done

    throw = nil
    BN.Safe(done)
    BN.Changed()
  end
end

-- He throws, and the dice show these two numbers. done is called when they lie still. He doesn't roll anything by himself, so these can also be the dice of a table with others.
-- late: so many seconds of it are over already. false: he's still busy with the throw before.
local function Throw(one, two, done, late)
  if throw then
    return false
  end

  result, said = nil, nil
  throw = { at = GetTime() - (late or 0), one = one, two = two, done = done, rest = Places() }
  BN.Changed()

  return true
end

-- the dice lie still: the bets are decided
local function End(one, two, before, got, pay)
  pay()
  result = { one = one, two = two, sum = one + two, point = before, next = got.point, won = got.back - got.stake, played = got.played, hits = got.hits, at = GetTime() }
  said = nil

  -- at a table with others that's done where it's paid
  if got.played > 0 and not With() then
    Casino.Joy(result.won, got.played)
    Casino.Sound(result.won > 0 and "LOOTWINDOWCOINSOUND" or "igBackPackCoinCancel")
  end
end

-- A whole throw of your own bets: one and two are the dice of a table with others, without them he rolls his own. false when that isn't possible.
local function Play(one, two, late)
  if throw then
    return false
  end

  local before = Craps.point
  local a, b, got, pay = Craps.Roll(one, two)

  return a and Throw(a, b, function() End(a, b, before, got, pay) end, late) or false
end

-- A round at a table with others has its dice
local function Went(with)
  if with.phase ~= "over" then
    return
  end

  -- nobody has looked at the one before, so it isn't over yet
  if throw then
    local done = throw.done

    throw = nil
    BN.Safe(done)
  end

  local state, got = with.state, with.me and with.state.got[with.me] or Craps.Settle({}, with.state.point, with.state.one, with.state.two)

  if history.who ~= with.who then
    history = { who = with.who }
  end

  local mine = history

  Throw(state.one, state.two, function()
    table.insert(mine, 1, { state.one + state.two, state.point ~= nil and state.one + state.two == 7 })
    mine[SHOWN + 1] = nil
    End(state.one, state.two, state.point, got, function() end)
    result.round = with.round
  end, GetTime() - with.overAt)
  throw.round = with.round
end

local function Live()
  local now = GetTime()

  if throw then
    Move(now)
  elseif result and now - result.at < MOOD and result.won ~= 0 then
    local past = now - result.at

    Him(result.won > 0 and (floor(past * 6) % 2 == 0 and "glad" or "glad2") or past % 1.5 < 0.25 and "sadblink" or "sad")
  else
    Him(now % 4.3 < 0.16 and "blink" or "ready")
  end
end

local function Cell(field, x, y, wide, high, color)
  local cell = CreateFrame("Button", nil, part.table)
  local words, small = WORDS[field], wide < 70

  cell:SetPoint("TOPLEFT", LEFT + x, y)
  cell:SetWidth(wide)
  cell:SetHeight(high)
  cell.color = COLORS[color or "cell"]
  cell.back = UI.Fill(cell, cell.color[1], cell.color[2], cell.color[3], 1)
  cell.edge = UI.Edge(cell, 0.2, { 0.95, 0.9, 0.75 })

  -- its name, and below or beside it what it pays
  local two = words[2] and (small or high >= 32)

  cell.label = UI.Line(cell, "GameFontHighlight", small and 2 or 8, two and (small and -3 or -4) or -(high - 13) / 2, small and wide - 4 or wide - 44)
  cell.label:SetJustifyH(small and "CENTER" or "LEFT")
  UI.Wrote(cell.label)
  cell.label:SetText(words[1])
  cell.pays = UI.Line(cell, "GameFontHighlightSmall", small and 2 or 8, two and -high + (small and 13 or 15) or -(high - 11) / 2, small and wide - 4 or wide - (two and 44 or 48))
  cell.pays:SetJustifyH(small and "CENTER" or two and "LEFT" or "RIGHT")
  UI.Wrote(cell.pays, "pale")
  cell.pays:SetText(words[2] or "")
  cell.small = small

  local size = small and 24 or 27
  local pile = CreateFrame("Frame", nil, cell)

  pile:SetWidth(size)
  pile:SetHeight(size)
  pile:SetPoint(small and "CENTER" or "RIGHT", small and 0 or -8, 0)
  pile.art = UI.Chip(pile, 0, 0, size)
  pile.sum = UI.Line(pile, "GameFontHighlightSmall", -8, -(size - 11) / 2, size + 16, "CENTER")
  cell.pile = pile

  local lit = cell:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.95, 0.75, 0.16)
  lit:SetAllPoints()
  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:SetScript("OnClick", function(_, which)
    if throw then
      return
    end

    local with = With()
    local bets, point = Here()
    local may, back = Craps.Allowed(field, point)

    if with and not Tables.Bets() then
      return
    elseif which == "RightButton" then
      if bets[field] and not back then
        BN.HeadLine(UI.EMBER .. BN.Tongue("It stays there until the point or a 7 comes.") .. "|r")
      elseif (with and Tables or Craps).Take(field, part.chips:Worth()) then
        Casino.Sound("igBackPackCoinCancel")
      end
    elseif not may then
      BN.HeadLine(UI.EMBER .. BN.Tongue(field == "odds" and "Odds only go there with a point." or "Not any more: there's a point already.") .. "|r")
    elseif field == "odds" and Craps.Most(bets, field, point) <= (bets.odds or 0) then
      BN.HeadLine(UI.EMBER .. BN.Tongue(bets.pass and "More odds than that aren't possible." or "For odds something has to lie on the pass line.") .. "|r")
    elseif (with and Tables or Craps).Put(field, part.chips:Worth()) then
      Casino.Sound("igBackPackCoinSelect")
    else
      BN.HeadLine(UI.EMBER .. BN.Tongue("You don't have that many cowpies.") .. "|r")
      return
    end

    result = nil
    BN.Changed()
  end)
  UI.Tip(cell, function()
    return words[2] and format("%s  (%s)", BN.Tongue(words[1]), BN.Speak("pays %s", BN.Tongue(words[2]))) or words[1]
  end, function()
    local lines = { BN.Tongue(words[3]), "", BN.Tongue("Click: puts the cowpie there that you've picked. Right-click: takes one back.") }

    for _, one in ipairs(With() and Tables.Others() or {}) do
      if one.bets[field] then
        lines[#lines + 1] = format("%s: %s", one.name, BN.Number(one.bets[field]))
      end
    end

    return table.concat(lines, "\n")
  end)
  part.cells[field] = cell
end

local function Build(frame)
  -- he stands in the dark in both looks
  local night = MooSkin.Night(CreateFrame("Frame", nil, frame))

  night:SetAllPoints()
  part.side = UI.Box(night, 0, -4, SIDE, STAGE, 1, 0)

  -- a piece of the wall and of the boards behind him
  local wall = part.side:CreateTexture(nil, "BORDER")

  wall:SetTexture(BN.ART .. "Floor\\ground1")
  wall:SetTexCoord(0.05, 0.19, 0.08, 0.34)
  wall:SetPoint("TOPLEFT", 1, -1)
  wall:SetPoint("BOTTOMRIGHT", -1, 1)

  local shadow = part.side:CreateTexture(nil, "ARTWORK")

  shadow:SetTexture(BN.ART .. "Floor\\shadow")
  shadow:SetWidth(132)
  shadow:SetHeight(44)
  shadow:SetPoint("CENTER", part.side, "TOPLEFT", MID + 2, -167)

  -- the wood around the table, and the way of the dice with the wall that they bounce off
  local ground = UI.Plate(frame, LEFT - 4, -4, WIDE + 8, LANE + 152, COLORS.felt, 10)

  part.table = MooSkin.Keep(CreateFrame("Frame", nil, frame))
  part.table:SetAllPoints()
  part.table:SetFrameLevel(ground:GetFrameLevel() + 1)

  local lane = UI.Plate(part.table, LEFT - 4, -4, WIDE + 8, LANE, COLORS.wood, 10)

  part.lane = lane

  local felt = lane:CreateTexture(nil, "BORDER")

  felt:SetTexture(unpack(COLORS.felt))
  felt:SetPoint("TOPLEFT", 0, -6)
  felt:SetPoint("BOTTOMRIGHT", -WALL + 8, 6)

  -- small pyramids of rubber
  for row = 0, 5 do
    for column = 0, 1 do
      local stud = lane:CreateTexture(nil, "ARTWORK")
      local lit = (row + column) % 2 == 0

      stud:SetTexture(lit and 0.2 or 0.12, lit and 0.46 or 0.32, lit and 0.31 or 0.2, 1)
      stud:SetPoint("TOPRIGHT", -5 - column * 10, -7 - row * 12)
      stud:SetWidth(9)
      stud:SetHeight(11)
    end
  end

  part.state = UI.Line(lane, "GameFontNormal", 12, -16, 260)
  part.words = UI.Line(lane, "GameFontHighlight", 12, -36, 260)
  part.won = UI.Label(lane, "GameFontHighlightSmall", 12, -54, 290)
  UI.Wrote(part.state)
  UI.Wrote(part.words)
  UI.Wrote(part.won)

  -- the fields
  local y = -LANE - 8
  local wide = (WIDE + GAP) / 6

  for index, number in ipairs(Craps.POINTS) do
    Cell("place" .. number, (index - 1) * wide, y, wide - GAP, 40)
  end

  local big, little = 370, (WIDE - 370) / 3

  Cell("field", 0, y - 42, big - GAP, 30)
  Cell("dont", 0, y - 74, big - GAP, 28, "dont")
  Cell("pass", 0, y - 104, 246 - GAP, 36, "line")
  Cell("odds", 246, y - 104, big - 246 - GAP, 36, "line")

  for index, field in ipairs({ "hard4", "hard6", "seven", "hard10", "hard8", "craps", "two", "eleven", "twelve" }) do
    Cell(field, big + (index - 1) % 3 * little, y - 42 - floor((index - 1) / 3) * 33, little - (index % 3 == 0 and 0 or GAP), index > 6 and 32 or 31, (index > 6 or index % 3 == 0) and "once" or nil)
  end

  -- he and the dice lie above all of it, and above the puck that shows the point
  part.puck = CreateFrame("Frame", nil, part.table)
  part.puck:SetWidth(29)
  part.puck:SetHeight(29)
  part.puck:SetFrameLevel(part.table:GetFrameLevel() + 6)
  part.puck.art = UI.Art(part.puck, "Dot", 0, 0, 29, 29)
  part.puck.words = UI.Line(part.puck, "GameFontHighlightSmall", -4, -9, 37, "CENTER")
  part.puck.words:SetShadowColor(0, 0, 0, 0)
  part.top = CreateFrame("Frame", nil, frame)
  part.top:SetAllPoints()
  part.top:SetFrameLevel(part.table:GetFrameLevel() + 8)
  part.him = part.top:CreateTexture(nil, "ARTWORK")
  part.him:SetTexture(BN.ART .. "Craps")
  part.bones = {}

  for index = 1, 2 do
    local bone = part.top:CreateTexture(nil, "OVERLAY")

    bone:SetTexture(BN.ART .. "Craps")
    bone:SetWidth(BONE)
    bone:SetHeight(BONE)
    bone:Hide()
    part.bones[index] = bone
  end

  part.top:SetScript("OnUpdate", Live)
  Him("ready")

  -- below him: what he says, and the last throws
  part.talk = UI.Label(frame, "GameFontHighlightSmall", 4, -STAGE - 12, SIDE - 8, "CENTER")
  MooSkin.Ink(part.talk, "soft")
  part.shown = {}

  for index = 1, SHOWN do
    part.shown[index] = UI.Before(frame, 3 + (index - 1) % ROW * 18.7, -STAGE - 58 - floor((index - 1) / ROW) * 19)
  end

  y = y - 154
  part.hint = UI.Line(frame, "GameFontHighlightSmall", LEFT, y, 300)
  MooSkin.Ink(part.hint, "soft")
  part.hint:SetText("Pick a cowpie, and click on the table")
  part.chips = UI.Chooser(frame, LEFT + 4, y - 18, 34, function() return pick end, function(index) pick = index end)
  part.sum = UI.Line(frame, "GameFontNormal", LEFT + 218, y - 28, 336)
  part.go = UI.Button(frame, "Throw the dice", LEFT, y - 61, 168, function()
    if With() then
      Tables.Ready()
    else
      Play()
    end
  end, "main", 30)
  part.again = UI.Button(frame, "Same again", LEFT + 176, y - 61, 120, function()
    if With() then
      Tables.Again()
    elseif Craps.Again() then
      Play()
    end
  end, "plain", 30)
  UI.Tip(part.again, "Same again", "What was there at the last throw and isn't any more goes there once more, and he throws right away.")
  part.clear = UI.Button(frame, "Clear", LEFT + 332, y - 61, 100, function()
    if With() then
      Tables.Clear()
    else
      Craps.Clear()
    end

    result = nil
    BN.Changed()
  end, "quiet", 30)
  UI.Tip(part.clear, "Clear", "Takes everything back that can be taken back. With a point the line stays there.")
end

local function Say(key)
  if not said or said.key ~= key then
    said = { key = key, text = LINES[key][random(#LINES[key])] }
  end

  return said.text
end

local function State(point_)
  local with = With()

  if throw or with and with.phase == "play" then
    return "No more bets", ""
  elseif not result then
    return point_ and BN.Speak("The point is %d", point_) or "The first throw", point_ and "It has to come before a 7." or "7 and 11 win on the pass line."
  end

  local sum, point = result.sum, result.point
  local words

  if point then
    words = sum == point and "The point is made!" or sum == 7 and "Seven out" or BN.Speak("The point is still %d", point)
  else
    words = result.next and "That's the point now" or (sum == 7 or sum == 11) and "The pass line wins" or "Craps: the pass line loses"
  end

  return BN.Speak("%d and %d make %d", result.one, result.two, sum), words
end

local function Refresh()
  local with = With()

  -- what's left of a round with others, or of one alone
  if result and result.round ~= (with and with.round or nil) then
    result = nil
  end

  if throw and throw.round and not with then
    throw = nil
  end

  local bets, point, last = Here()
  local others = with and Tables.Others() or {}
  local hits = result and result.hits
  local sum = Craps.Sum(bets)

  part.chips:Refresh()

  for field, cell in pairs(part.cells) do
    local hit = hits and hits[field]
    local chips = bets[field] or hit and last[field]
    local may = Craps.Allowed(field, point)

    UI.Show(cell.pile, chips)
    -- what's written below a chip would shine through it
    UI.Show(cell.label, not (chips and cell.small))
    UI.Show(cell.pays, not (chips and (cell.small or field == "field" or field == "dont")))

    if chips then
      cell.pile.sum:SetText(BN.Short(chips))
      cell.pile.art:Dye(UI.ChipFor(chips))
      UI.ChipInk(cell.pile.sum, UI.ChipFor(chips))
      cell.pile:SetAlpha(hit and hit <= 0 and 0.4 or 1)
    end

    cell.label:SetAlpha((may or chips) and 1 or 0.45)
    cell.pays:SetAlpha((may or chips) and 1 or 0.45)

    for _, line in ipairs(cell.edge) do
      line:SetTexture(0.95, hit and hit > 0 and 0.78 or 0.9, hit and hit > 0 and 0.3 or 0.75, hit and hit > 0 and 1 or 0.2)
    end

    Casino.Dots(cell, field, others, true)

    local bright = hit and hit > 0 and 1.35 or 1

    cell.back:SetTexture(cell.color[1] * bright, cell.color[2] * bright, cell.color[3] * bright, 1)
  end

  -- the puck: white and on the number, or dark at the end of the line
  local at = point and part.cells["place" .. point]

  part.puck:ClearAllPoints()

  if at then
    part.puck:SetPoint("CENTER", at, "TOPRIGHT", -48, -14)
  else
    part.puck:SetPoint("RIGHT", part.cells.pass, "RIGHT", -42, 0)
  end

  part.puck.art:SetVertexColor(at and 1 or 0.12, at and 1 or 0.1, at and 0.96 or 0.14)
  part.puck.words:SetTextColor(at and 0.1 or 0.75, at and 0.06 or 0.7, at and 0.1 or 0.78)
  part.puck.words:SetText(at and "ON" or "OFF")

  local state, words = State(point)

  part.state:SetText(state)
  part.words:SetText(words)

  -- the line and the rest can go different ways, and then one sum alone looks wrong
  local line = result and result.hits.pass
  local rest = result and result.won - (line or 0)
  local parts = false

  for field in pairs(line and result.hits or {}) do
    parts = parts or field ~= "pass"
  end

  part.won:SetText(parts and BN.Speak("Pass line %s. Your other bets %s. Together %s.", UI.Won(line), UI.Won(rest), UI.Won(result.won)) or result and result.played > 0 and BN.Speak("%s cowpies", UI.Won(result.won)) or "")
  part.talk:SetText(throw and "" or Say(result and result.won > 0 and "win" or result and result.won < 0 and "lose" or point and "point" or "bet"))

  if not throw and not result then
    part.bones[1]:Hide()
    part.bones[2]:Hide()
  end

  for index, box in ipairs(part.shown) do
    local one = (with and (history.who == with.who and history or {}) or Craps.Shown())[index]

    UI.Show(box, one)

    if one then
      box:Put(one[1], one[2] and "red" or "black")
    end
  end

  part.sum:SetText(sum > 0 and BN.Speak("On the table: %s", BN.Tongue(BN.Plural(sum, "cowpie"))) or "")

  -- after a throw the next step is the same once more, until something new lies there
  local again = not throw and (with and Tables.CanAgain() or not with and Craps.New() == 0 and Craps.CanAgain())

  part.go:Look(again and "plain" or "main")
  part.again:Look(again and "main" or "plain")

  if with then
    part.go:Words(with.ready and not with.closed and with.phase == "bets" and "Waiting..." or "Ready")
    part.go:Usable(Tables.Bets() and sum > 0 and not with.ready)
    part.again:Usable(Tables.CanAgain())
    part.clear:Usable(Tables.Bets() and Tables.CanClear())

    return
  end

  part.go:Words("Throw the dice")
  part.go:Usable(sum > 0 and not throw and Craps.New() <= Casino.Chips())
  part.again:Usable(not throw and Craps.CanAgain())
  part.clear:Usable(not throw and Craps.CanClear())
end

Casino.Views = Casino.Views or {}
-- throw(one, two, done, late): only the throw. play(one, two, late): with your own bets
Casino.Views.craps = { build = Build, refresh = Refresh, busy = function() return throw ~= nil end, throw = Throw, play = Play, went = Went,
  alone = function() return throw ~= nil and not throw.round or Craps.Stuck() end, parts = function()
  return { table = part.cells.pass and { part.cells.pass, part.cells.place4, part.cells.twelve }, cells = part.cells, chips = part.chips and part.chips.buttons, go = part.go, him = part.side, lane = part.lane, bones = part.bones, doing = does }
end }
