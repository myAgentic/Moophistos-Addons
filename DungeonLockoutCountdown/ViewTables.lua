-- The bar at the lower edge of roulette, blackjack and craps: there one opens a table for others or sits down at one, and sees who's there, what they've put down and how much time is left. See Tables.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Tables = BN.UI, BN.Casino, BN.Tables
local ceil, format, max = math.ceil, string.format, math.max

local HIGH, OFFERS = 30, 3              -- and so many open tables have a button
-- the others at the table, each in a color of its own
local COLORS = { { 0.45, 0.8, 1 }, { 0.6, 0.95, 0.5 }, { 1, 0.6, 0.85 }, { 1, 0.7, 0.35 }, { 0.8, 0.68, 1 } }
local GAMES = { roulette = "Roulette", blackjack = "Blackjack", craps = "Craps" }

local bars = {}

-- the others without you, each with a color: { { name, bets, ready, seat, out, color }, ... }
function Tables.Others()
  local list = {}

  for _, one in ipairs(Tables.Shown()) do
    if not one.me then
      list[#list + 1] = one
      one.color = COLORS[(#list - 1) % #COLORS + 1]
    end
  end

  return list
end

-- a small dot for each of the others who has something there, in his own color, see Tables.Others. upright: below each other, where words begin in that corner
function Casino.Dots(cell, field, others, upright)
  local count = 0

  for _, one in ipairs(others) do
    if one.bets[field] then
      count = count + 1
      cell.dots = cell.dots or {}

      if not cell.dots[count] then
        cell.dots[count] = UI.Art(cell, "Dot", upright and 1 or 2 + (count - 1) * 6, upright and -2 - (count - 1) * 5 or -2, 6, 6, "OVERLAY")
      end

      cell.dots[count]:SetVertexColor(unpack(one.color))
    end
  end

  for index, dot in ipairs(cell.dots or {}) do
    UI.Show(dot, index <= count)
  end
end

-- what happens there right now
local function Status(with)
  local own = with.who == BN.name
  local left = with.til and max(0, ceil(with.til - GetTime()))
  local mine = Tables.Left()

  if with.leaves then
    return "You get up after this round"
  elseif with.phase == "looks" then
    return "You're in the next round."
  elseif with.phase == "over" then
    return with.seen and "The next round comes" or "No more bets"
  elseif mine then
    return BN.Speak("Your turn: %d seconds", ceil(mine))
  elseif with.phase == "play" then
    return Tables.GAMES[with.game].chain > 1 and with.step > 0 and "The others are still playing" or "No more bets"
  elseif left then
    return left > 0 and BN.Speak("%d seconds for your bets", left) or "No more bets"
  end

  return own and #with.names < 2 and "Your table is open. Others can sit down." or "It begins with the first bet"
end

local function Words(bar)
  local with = Tables.At(bar.game)

  if with then
    local own = with.who == BN.name

    bar.whose:SetText(own and "Your table" or BN.Speak("%s's table", with.who))
    bar.status:SetText(with.doubt and UI.EMBER .. with.doubt .. "|r" or Status(with))
  end
end

-- the bar of a game, so and so far down
function Casino.Bar(frame, game, y, wide)
  local bar = CreateFrame("Frame", nil, frame)

  bar.game = game
  bar:SetPoint("TOPLEFT", 0, y)
  bar:SetWidth(wide)
  bar:SetHeight(HIGH)
  bar:SetFrameLevel(frame:GetFrameLevel() + 3)
  bar.back = UI.Box(bar, 0, 0, wide, HIGH, 0.9, 0.25)

  local box = CreateFrame("Frame", nil, bar.back)

  box:SetAllPoints()
  bar.open = UI.Button(box, "Open a table", 3, -3, 118, function() Tables.Open(game) end, "plain", 24)
  UI.Tip(bar.open, "Open a table", "Up to five others with this addon can sit down with you. Everybody plays against the house with their own cowpies, and all of you see the same. What comes up is made by all of you together, so nobody can choose it. For a contest only rounds without others count.")
  bar.says = UI.Line(box, "GameFontHighlightSmall", 130, -10, wide - 140)
  MooSkin.Ink(bar.says, "soft")
  bar.offers = {}

  for index = 1, OFFERS do
    bar.offers[index] = UI.Button(box, "", 130 + (index - 1) * 199, -3, 193, function(self)
      Tables.Join((self or bar.offers[index]).who)
    end, "plain", 24)
    UI.Tip(bar.offers[index], function() return BN.Speak("%s's table", bar.offers[index].who or "") end, "You sit down there and play with your own cowpies. When you get up in the middle of a round you do it after that round, so nothing is lost.")
  end

  bar.there = UI.Button(box, "To the table", wide - 125, -3, 122, function()
    local _, other = Tables.Where()

    if other then
      Casino.Go(other)
    end
  end, "plain", 24)

  -- with a seat
  bar.whose = UI.Line(box, "GameFontNormal", 10, -2, 212)
  bar.status = UI.Line(box, "GameFontHighlightSmall", 10, -15, 212)
  MooSkin.Ink(bar.status, "soft")
  bar.names = {}

  for index = 1, Tables.SEATS do
    local x, line = 228 + (index - 1) % 3 * 136, index > 3 and 1 or 0
    local one = { dot = UI.Art(box, "Dot", x, -5 - line * 13, 7, 7, "OVERLAY"), words = UI.Line(box, "GameFontHighlightSmall", x + 11, -3 - line * 13, 122) }

    bar.names[index] = one
  end

  bar.up = UI.Button(box, "Get up", wide - 89, -3, 86, function() Tables.Leave() end, "quiet", 24)
  UI.Tip(bar.up, "Get up", function()
    local with = Tables.At(game)

    return with and with.who == BN.name and "It's your table, so it closes for everybody, after the round that's on. Nobody loses anything by that." or "In the middle of a round you get up after it. Nothing is lost."
  end)

  -- the whole doubt doesn't fit into the line
  local over = CreateFrame("Frame", nil, box)

  over:SetPoint("TOPLEFT", 4, 0)
  over:SetWidth(220)
  over:SetHeight(HIGH)
  over:EnableMouse(true)
  UI.Tip(over, function() return Tables.At(game) and bar.whose:GetText() or nil end, function()
    local with = Tables.At(game)

    return with and (with.doubt or "What comes up is made out of numbers of everybody at the table, and your addon checks each of them.")
  end)
  bar.over = over

  local ticked = 0

  bar:SetScript("OnUpdate", function()
    if GetTime() - ticked > 0.25 then
      ticked = GetTime()
      Words(bar)
    end
  end)
  bars[game] = bar
end

function Casino.BarRefresh(game)
  local bar = bars[game]
  local with = Tables.At(game)
  local where, other = Tables.Where()
  -- why you don't sit any more comes first, for a moment
  local list = not where and not Tables.Says() and Tables.Can(game) and Tables.List(game) or {}

  UI.Show(bar.open, not where)
  bar.open:Usable(Tables.Can(game))

  for index, button in ipairs(bar.offers) do
    local one = list[index]

    UI.Show(button, one)

    if one then
      button.who = one.name
      button:Words(BN.Speak("Sit down with %s (%d)", one.name, one.players))
      button:Usable(Tables.Can(game))
    end
  end

  UI.Show(bar.says, not with and not list[1])
  UI.Show(bar.there, where and other ~= game)
  bar.says:SetText(Tables.Says() or where == "waits" and "Sitting down..." or where and BN.Speak("You sit at a table: %s", BN.Tongue(GAMES[other] or other)) or BN.Channel.Trouble() or not where and not Tables.Can(game) and "First your own round has to end. Then you can play with others." or Tables.Asking() and "Asking around..."
    or "Play together: open a table, and up to five others can sit down.")

  for _, part in ipairs({ bar.whose, bar.status, bar.up, bar.over }) do
    UI.Show(part, with)
  end

  local shown, colors = with and Tables.Shown() or {}, {}

  for _, one in ipairs(with and Tables.Others() or {}) do
    colors[one.name] = one.color
  end

  for index, line in ipairs(bar.names) do
    local one = shown[index]

    UI.Show(line.dot, one)
    UI.Show(line.words, one)

    if one then
      -- up to three are in the middle of its height, and more of them in two lines
      local down = #shown > 3 and -3 - (index > 3 and 13 or 0) or -9
      local x = 228 + (index - 1) % 3 * 136

      line.dot:SetPoint("TOPLEFT", x, down - 2)
      line.words:SetPoint("TOPLEFT", x + 11, down)

      local sum, words = Tables.Sum(one.bets), ""

      if with.phase == "over" and with.seen and one.seat then
        local stake, back, _, played = Tables.GAMES[game].Pay(with.state, one.seat)

        -- a throw that hasn't decided anything for him
        words = (played or stake) > 0 and UI.Won(back - stake) or ""
      elseif sum > 0 then
        words = (one.ready and UI.GREEN or "|cffffd98c") .. BN.Short(sum) .. "|r"
      end

      line.dot:SetVertexColor(unpack(colors[one.name] or { 1, 0.83, 0.45 }))
      BN.Verbatim(line.words, one.name .. (words ~= "" and "  " .. words or ""))
      line.words:SetAlpha(one.out and 0.4 or 1)
    end
  end

  bar.up:Usable(with and not with.leaves)
  Words(bar)
end

function Casino.BarParts(game)
  return bars[game]
end
