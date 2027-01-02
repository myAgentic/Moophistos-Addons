-- The poker table of the Cowsino. Without a seat it's the place where one opens a table or finds one, and with a seat one always sits at the bottom, and the others around it. The rules are in Poker.lua,
-- and what happens at the table in PokerTable.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Cards, Poker, Wardrobe = BN.UI, BN.Casino, BN.Cards, BN.Poker, BN.Wardrobe
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local WIDE, FELT = 732, 296             -- the table
local BOARD, SMALL, MINE = 50, 30, 54   -- how wide the cards are in the middle, those of the others, and your own
local SEATS = Poker.SEATS
-- the places around the table, yours first and then on to the left: where the box is, its cards, its bet, and at which side the button lies
local PLACES = {
  { 366, -242, 308, -219, 398, -217 }, { 4, -190, 150, -194, 214, -210 }, { 4, -62, 150, -66, 156, -116 }, { 292, -15, 438, -14, 218, -30 }, { 588, -62, 516, -66, 522, -116 },
  { 588, -190, 516, -194, 452, -210 },
}
local BOX, TALL = 140, 50               -- a seat
local DID = { f = "Folds", k = "Checks", c = "Calls", r = "Raises", a = "All in", b = "Blind" }

local part = { seats = {}, board = {}, lobby = {}, table = {} }
local blind, open, cows = 10, true, true        -- how the next table of your own is set up
local want                              -- what your raise is to be
local wantFor                           -- the turn that this belongs to
local betting                           -- "Bet" was clicked in this turn, so the amounts are there

-- the Moophisto for a player: everybody has the same one each time
local function Face(seat)
  local cow = seat.kind == "cow" and Poker.Cow(seat.name)

  if cow then
    return cow.moo
  elseif seat.kind == "me" then
    return 1
  end

  local sum = 0

  for index = 1, #seat.name do
    sum = sum + seat.name:byte(index)
  end

  return ({ 2, 3, 4, 5, 6, 7, 8, 9, 12, 14, 16 })[sum % 11 + 1]
end

local function Blinds(big)
  return format("%s/%s", BN.Number(big / 2), BN.Number(big))
end

-- Without a seat

local function BuildLobby(frame)
  local own = UI.Box(frame, 0, 0, 360, 364, 1, 0.4)
  local other = UI.Box(frame, 372, 0, 360, 364, 1, 0.4)

  part.lobby = { own, other }

  -- the cows sit at a piece of the table
  local felt = UI.Plate(own, 10, -10, 340, 63, UI.FELT.felt)

  part.cow = {}

  for index, cow in ipairs({ Poker.COWS[1], Poker.WILD[1], Poker.WILD[4], Poker.COWS[3] }) do
    part.cow[index] = UI.Bust(felt, 38 + (index - 1) * 88, -60, 36, 0.56, 84, 60)
    part.cow[index]:Letters(cow.letters)
  end

  -- the edge of the table that they sit behind
  local rim = UI.Plate(own, 10, -70, 340, 5, { 0.45, 0.26, 0.13 }, 2)

  rim:SetFrameLevel(felt:GetFrameLevel() + 3)

  UI.Line(own, "GameFontNormalLarge", 16, -80, 330):SetText("Texas Hold'em")

  local what = UI.Label(own, "GameFontHighlightSmall", 16, -101, 330)

  MooSkin.Ink(what, "soft")
  what:SetText("Two cards for everybody, five in the middle, and the best five of the seven win. Four cows play with you, some of them quite mad, and other players can take their seats.")
  UI.Line(own, "GameFontNormal", 16, -146, 330):SetText("How high do you play?")

  local choices = {}

  for index, one in ipairs(Poker.BLINDS) do
    choices[index] = { one, Blinds(one), 78, "The blinds: what two of you have to put in before the cards come, in turns." }
  end

  part.blinds = UI.Choice(own, 16, -164, choices, function() return blind end, function(value) blind = value end, 24)
  part.brings = UI.Line(own, "GameFontHighlightSmall", 16, -195, 330)
  part.open = UI.Tick(own, "Other players can sit down", 14, -216, 330, function() open = not open end)
  UI.Tip(part.open, "Other players can sit down", "Everybody with this addon sees your table in the list, and whoever sits down gets the seat of a cow after the hand.")
  part.cows = UI.Tick(own, "Cows fill the empty seats", 14, -238, 330, function() cows = not cows end)
  part.go = UI.Button(own, "Open the table", 16, -270, 220, function()
    if Poker.Open(blind, open or not cows, cows) then
      want = nil
    end
  end, "main", 34)
  part.ranks = UI.Button(own, "What beats what?", 16, -316, 130, function() part.Ranks() end, "quiet", 24)
  part.note = UI.Label(own, "GameFontHighlightSmall", 156, -314, 192)
  MooSkin.Ink(part.note, "soft")

  UI.Line(other, "GameFontNormal", 14, -12, 330):SetText("Open tables of other players")
  part.list = UI.List(other, 10, -34, 340, 3, 46, function(row)
    row.face = UI.Moo(row, 1, 4, -4, 38)
    row.name = UI.Line(row, "GameFontNormal", 50, -8, 180)
    row.more = UI.Line(row, "GameFontHighlightSmall", 50, -25, 190)
    MooSkin.Ink(row.more, "soft")
    row.sit = UI.Button(row, "Sit down", 236, -11, 86, function() Poker.Join(row.item.name) end, "plain", 24)
  end, function(row, item)
    UI.MooAt(row.face, Face({ name = item.name, kind = "player" }))
    row.name:SetText(BN.Speak("%s's table", item.name))
    row.more:SetText(BN.Speak("Blinds %s, %s", Blinds(item.blind), BN.Tongue(BN.Plural(item.players, "player"))))
    row.sit:Usable(Poker.Enough(item.blind))
  end)
  part.says = UI.Label(other, "GameFontHighlightSmall", 14, -174, 330)
  MooSkin.Ink(part.says, "warn")

  -- for those who have never played it
  UI.Line(other, "GameFontNormal", 14, -212, 330):SetText("How a hand goes")

  local y = -231

  for index, text in ipairs({ "Everybody gets two cards that nobody else can see.", "Then come three in the middle, one more, and a last one. Before each of them, and once at the end, everybody can check, bet, call or fold.",
    "Whoever is left at the end shows the cards. The best five of the seven win what's in the pot. When all others have folded, you win without showing yours." }) do
    local number = UI.Line(other, "GameFontNormal", 14, y, 14)
    local label = UI.Label(other, "GameFontHighlightSmall", 30, y - 1, 316)

    BN.Verbatim(number, tostring(index))
    label:SetText(text)
    MooSkin.Ink(number, "faint")
    MooSkin.Ink(label, "soft")
    y = y - (index == 1 and 18 or 42)
  end
end

-- the hands, from the best one down, each with an example
local HANDS = {
  { "Royal flush", "AsKsQsJsTs", "Ten to ace of one suit" }, { "Straight flush", "9h8h7h6h5h", "Five in a row of one suit" }, { "Four of a kind", "QsQhQcQd4s", "The same four times" },
  { "Full house", "KsKhKcTdTs", "Three of a kind and a pair" }, { "Flush", "AdJd8d6d2d", "Five of one suit" }, { "Straight", "9c8d7s6h5c", "Five in a row, any suit" },
  { "Three of a kind", "7s7h7cKd3s", "The same three times" }, { "Two pair", "JsJh4c4dAs", "Two times two" }, { "A pair", "8s8hAcTd5s", "The same twice" }, { "High card", "AhQd9s5c3h", "Nothing of that: the highest one counts" },
}

local ranks

function part.Ranks()
  if not ranks then
    ranks = UI.Popup("DungeonLockoutCountdownPokerHands", 420, 428)
    UI.Line(ranks, "GameFontNormalLarge", 18, -14, 340):SetText("What beats what")

    for index, one in ipairs(HANDS) do
      local y = -42 - (index - 1) * 37

      for place, card in ipairs(Cards.ReadAll(one[2])) do
        UI.Card(ranks, 18 + (place - 1) * 26, y, 24):Set(card)
      end

      UI.Line(ranks, "GameFontNormal", 160, y - 3, 244):SetText(one[1])

      local more = UI.Line(ranks, "GameFontHighlightSmall", 160, y - 19, 244)

      MooSkin.Ink(more, "soft")
      more:SetText(one[3])
    end
  end

  UI.Show(ranks, not ranks:IsShown())
end

-- With a seat

local function BuildSeat(felt, place)
  local at = PLACES[place]
  local seat = UI.Box(felt, at[1], at[2], BOX, TALL, 0.92, 0.35)
  local size = place == 1 and MINE or SMALL

  -- everybody sits there, from the waist up, and the words are in front of the wings
  local front = CreateFrame("Frame", nil, seat)

  front:SetAllPoints()
  front:SetFrameLevel(seat:GetFrameLevel() + 24)
  seat.doll = UI.Bust(seat, 26, 1 - TALL, 36, 0.56, 96, 96)
  seat.doll:Do("hold")

  local behind = MooSkin.Fill(UI.Fill(front, 0, 0, 0, 0.9), "card", 0.92)

  behind:ClearAllPoints()
  behind:SetPoint("TOPLEFT", 50, -1)
  behind:SetPoint("BOTTOMRIGHT", -1, 1)
  seat.name = UI.Line(front, "GameFontNormal", 52, -7, BOX - 55)
  seat.chips = UI.Line(front, "GameFontHighlightSmall", 52, -22, BOX - 55)
  seat.did = UI.Line(front, "GameFontHighlightSmall", 52, -35, BOX - 55)
  -- somebody whose window is closed
  seat.away = front:CreateTexture(nil, "OVERLAY")
  seat.away:SetTexture(BN.ART .. "Away")
  seat.away:SetWidth(22)
  seat.away:SetHeight(22)
  seat.away:SetPoint("BOTTOMLEFT", front, "TOPLEFT", 15, 22)
  -- how much time is left, along its lower edge
  seat.time = front:CreateTexture(nil, "OVERLAY")
  MooSkin.Fill(seat.time, "gold")
  seat.time:SetPoint("BOTTOMLEFT", 1, 1)
  seat.time:SetHeight(3)
  seat.cards = {}

  for index = 1, 2 do
    seat.cards[index] = UI.Card(felt, at[3] + (index - (place == 1 and 2 or 1)) * (size + (place == 1 and 4 or 3)), at[4], size)
  end

  seat.chip = UI.Chip(felt, at[5], at[6], 20)
  seat.bet = UI.Line(felt, "GameFontNormal", at[5] + 24, at[6] - 3, 90)
  seat.button = UI.DealerButton(front, 20)
  seat.button:ClearAllPoints()
  seat.button:SetPoint("CENTER", seat, "TOPRIGHT", -6, -4)

  -- what a cow has to say about it, below its seat, where nothing lies. In the middle there's only room for one line.
  if place > 1 then
    local bubble = CreateFrame("Frame", nil, front)

    bubble:SetFrameLevel(front:GetFrameLevel() + 30)
    bubble:SetPoint("TOP", seat, "BOTTOM", 0, place == 4 and -1 or -4)
    bubble.most = place == 4 and 250 or 144
    UI.Fill(bubble, 0.98, 0.96, 0.9, 0.97)
    UI.Edge(bubble, 1, { 0.1, 0.06, 0.08 })
    bubble.text = UI.Label(bubble, "GameFontHighlightSmall", 6, -4, bubble.most - 12, "CENTER")
    bubble.text:SetTextColor(0.12, 0.08, 0.1)
    bubble.text:SetShadowColor(0, 0, 0, 0)

    local tip = bubble:CreateTexture(nil, "ARTWORK")

    tip:SetTexture(0.98, 0.96, 0.9, 0.97)
    tip:SetPoint("BOTTOM", bubble, "TOP", 0, -1)
    tip:SetWidth(5)
    tip:SetHeight(5)
    bubble:Hide()
    seat.bubble = bubble
  end

  return seat
end

-- a cow says something
local function Says(seat, text, own)
  local bubble = seat.bubble

  bubble.text:SetWidth(bubble.most - 12)

  if own then
    BN.Verbatim(bubble.text, text)
  else
    bubble.text:SetText(text)
  end

  local wide = min(bubble.most, max(30, bubble.text:GetStringWidth() + 14))

  bubble.text:SetWidth(wide - 12)
  bubble:SetWidth(wide)
  bubble:SetHeight(max(18, bubble.text:GetHeight() + 8))
  bubble.til = GetTime() + 3 + #text * 0.04
  bubble:Show()
end

local function Amount(view)
  local _, low, high = view:Options(view.me)

  return low and max(low, min(high, want or low)) or nil, low, high
end

local function BuildTable(frame)
  -- at the table it's always the same, whatever the look is
  local felt = MooSkin.Night(CreateFrame("Frame", nil, frame))

  felt:SetPoint("TOPLEFT")
  felt:SetWidth(WIDE)
  felt:SetHeight(FELT)
  part.felt = felt
  part.table = { felt }
  UI.Table(felt, 44, -14, WIDE - 88, FELT - 22)
  part.pot = UI.Line(felt, "GameFontNormal", 96, -68, WIDE - 192, "CENTER")

  for index = 1, 5 do
    part.board[index] = UI.Card(felt, (WIDE - 5 * BOARD - 24) / 2 + (index - 1) * (BOARD + 6), -87, BOARD)
  end

  part.what = UI.Line(felt, "GameFontHighlight", 96, -165, WIDE - 192, "CENTER")
  part.fair = UI.Line(felt, "GameFontHighlightSmall", 96, -183, WIDE - 192, "CENTER")
  part.fair:SetTextColor(unpack(UI.FELT.pale))

  local over = CreateFrame("Frame", nil, felt)

  over:SetAllPoints()
  over:SetFrameLevel(felt:GetFrameLevel() + 4)

  for place = 1, SEATS do
    part.seats[place] = BuildSeat(over, place)
  end

  local y = -FELT - 10
  local row = CreateFrame("Frame", nil, frame)

  row:SetPoint("TOPLEFT", 0, y)
  row:SetWidth(WIDE)
  row:SetHeight(62)
  part.table[2] = row
  part.fold = UI.Button(row, "Fold", 0, 0, 92, function()
    local view = Poker.View()
    local own = view and view.me and view.seats[view.me]

    -- was that a good idea? It's only for the face.
    if own and own.cards and own.cards[2] then
      local odds = Cards.Odds(own.cards, view.board, max(1, view:Count(Poker.In) - 1), 60)

      Casino.Play(odds > 0.55 and "bad" or odds < 0.3 and "good" or "think")
    end

    Poker.Do("f")
  end, "plain", 32)
  UI.Tip(part.fold, "Fold", "You give up this hand. What you've put in stays on the table.")
  part.call = UI.Button(row, "Check", 98, 0, 128, function() Poker.Do("c") end, "main", 32)
  UI.Tip(part.call, "Check or call", "Check: you stay in for nothing. Call: you put in as much as the others.")
  part.raise = UI.Button(row, "Raise", 232, 0, 148, function()
    local view = Poker.View()
    local amount, low, high

    if view and view.turn == view.me then
      amount, low, high = Amount(view)
    end

    -- the first click only asks how much, as long as there's something to choose
    if amount and not betting and high > low then
      betting = true
      BN.Changed()
    elseif amount then
      Poker.Do("r", amount)
      want = nil
    end
  end, "plain", 32)
  UI.Tip(part.raise, "Raise", "More than the others: they have to put in as much, or give up.")
  part.sizes = {}

  for index, one in ipairs({ { "Min", "As little more as the rules allow." }, { "1/2 pot", "Half of what's on the table on top." }, { "Pot", "As much on top as is on the table." }, { "All in", "Everything that you have." } }) do
    local button = UI.Button(row, one[1], 388 + (index - 1) * 60, 0, 57, function()
      local view = Poker.View()
      local call, low, high = view:Options(view.me)
      local pot = view:Pot() + call

      want = index == 1 and low or index == 4 and high or floor(view.top + pot * (index == 2 and 0.5 or 1))
    end, "quiet", 32)

    UI.Tip(button, one[1], one[2])
    part.sizes[index] = button
  end

  part.less = UI.Button(row, "-", 632, 0, 30, function()
    local amount = Amount(Poker.View())

    want = amount and amount - Poker.View().blind
  end, "quiet", 32)
  part.more = UI.Button(row, "+", 665, 0, 30, function()
    local amount = Amount(Poker.View())

    want = amount and amount + Poker.View().blind
  end, "quiet", 32)
  part.hint = UI.Line(row, "GameFontHighlight", 2, -9, 380)
  part.next = UI.Button(row, "Next hand", 232, 0, 148, function() Poker.Hurry() end, "main", 32)
  part.again = UI.Button(row, "", 232, 0, 190, function() Poker.More() end, "main", 32)

  -- the lower row: the way out, and how others find this table
  part.leave = UI.Button(row, "Get up", 0, -38, 92, function()
    Poker.Leave()
  end, "quiet", 24)
  UI.Tip(part.leave, "Get up", "You leave the table with your cowpies. What you have in this hand stays there.")
  part.etc = UI.Button(row, "...", 98, -38, 32, function(self)
    local list = { { "ranks", "What beats what?" } }

    for _, one in ipairs(Poker.Where() == "host" and { { "guild", "Tell the guild", "One line for your guild: there's a table with free seats." },
      { "world", "Say it in /world", "One line for the world chat, in English. After it there's a pause of three minutes." } } or {}) do
      if not Poker.AdWhy(one[1]) then
        list[#list + 1] = one
      end
    end

    UI.Menu(self, list, nil, 160)
  end, "quiet", 24)
  part.etc.set = function(what)
    if what == "ranks" then
      part.Ranks()
    elseif Poker.AdWait(what) > 0 then
      BN.HeadLine("Three minutes have to pass between two lines.")
    else
      Poker.Ad(what)
    end
  end
  UI.Tip(part.etc, "More", "What beats what, and how others hear of your table.")
  part.lets = UI.Tick(row, "Others can sit down", 142, -41, 240, function() Poker.SetOpen(not Poker.Table().open) end)
  part.whose = UI.Line(row, "GameFontHighlightSmall", 142, -45, 380)
  MooSkin.Ink(part.whose, "soft")

  felt:SetScript("OnUpdate", function()
    local view = Poker.View()

    for _, seat in ipairs(part.seats) do
      if seat.bubble and seat.bubble:IsShown() and GetTime() > seat.bubble.til then
        seat.bubble:Hide()
      end

      -- after an emote they sit down again
      if seat.calm and GetTime() > seat.calm then
        seat.calm = nil
        seat.doll:Feel(nil)
        seat.doll:Do("hold")
      end

      -- the time that's left runs along the seat
      local left = view and seat.index and seat.index == view.turn and view.til and max(0, min(1, (view.til - GetTime()) / 25))

      UI.Show(seat.time, left)

      if left then
        seat.time:SetWidth(max(1, (BOX - 2) * left))
        seat.time:SetTexture(1, left < 0.3 and 0.4 or 0.78, 0.3, 1)
      end
    end
  end)
end

local function Build(frame)
  BuildLobby(frame)
  BuildTable(frame)
end

local function Lobby()
  local waits = Poker.Where() == "waits"

  part.blinds:Refresh()
  part.open:Set(open or not cows)
  part.cows:Set(cows)
  part.go:Usable(Poker.Enough(blind) and not waits)
  part.go:Words(waits and "Sitting down..." or cows and "Play" or "Open the table")
  part.brings:SetText(Poker.Enough(blind) and BN.Speak("You bring %s along", BN.Tongue(BN.Plural(Poker.Stack(blind), "cowpie"))) or BN.Speak("You need at least %s for that", BN.Tongue(BN.Plural(blind * 10, "cowpie"))))
  part.note:SetText(cows and "Alone with the cows you have all the time in the world." or "It begins as soon as somebody sits down.")

  local trouble = BN.Channel.Trouble()

  part.list:Set(Poker.Tables(), trouble or Poker.Asking() and "Asking around..." or "Nobody has a table open right now. Open one yourself, and tell your guild about it.")
  part.says:SetText(Poker.Says() or "")
end

-- What one can read in somebody's face. Not whether the cards are good, that would be too easy.
local streaks = {}                      -- name -> { hand, lost }

local function Mood(view, seat, on)
  local all = seat.chips <= 0 and seat.cards and not seat.folded

  if view.phase == 5 and seat.cards and not seat.folded then
    local won = (seat.won or 0) > 0
    local one = streaks[seat.name] or { lost = 0 }

    streaks[seat.name] = one

    if one.hand ~= view.hand then
      one.hand, one.back = view.hand, won and one.lost >= 3
      one.lost = won and 0 or one.lost + 1
    end

    return won and ((one.back or all) and "hot" or "win") or seat.chips <= 0 and "bust" or "loss"
  elseif all then
    return "allin"
  elseif on then
    return "think"
  elseif seat.did == "r" and not seat.folded and view.phase < 5 then
    return "good"
  end

  return "neutral"
end

-- what a cow has just done, or how it went, for what it says about it
local DOES = { r = "raise", a = "allin", c = "call", k = "check", f = "fold" }

local function Quip(view, box, seat)
  local what = nil

  if view.phase == 5 then
    what = seat.won and seat.won > 0 and "win" or seat.cards and not seat.folded and "loss" or nil
  elseif seat.did then
    what = DOES[seat.did]
  end

  local key = what and format("%s;%d;%d;%s;%d", seat.name, view.hand, view.phase, what, view.phase < 5 and seat.bet or 0)

  if not key or key == box.quip then
    return
  end

  -- whoever has just come to the table doesn't hear what was before
  local first = box.quip == nil

  box.quip = key

  if first then
    return
  end

  local text, emote, own = Poker.Quip(seat, view.hand, view.phase, what)

  if text then
    Says(box, text, own)
  end

  if emote then
    BN.Emote.Do(box.doll, emote)
    box.calm = GetTime() + 4
  end
end

local function Seat(view, place)
  local box = part.seats[place]
  local index = ((view.me or 1) + place - 2) % SEATS + 1
  local seat = view.seats[index]
  local on = view.turn == index

  box.index = index
  UI.Show(box.doll, seat)

  local guest = seat and seat.kind ~= "me" and seat.kind ~= "cow" and BN.Guests.Get(seat.name)

  UI.Show(box.away, guest and guest.away)

  if seat then
    local cow = seat.kind == "cow" and Poker.Cow(seat.name)

    box.doll:Letters(cow and cow.letters or Wardrobe.Of(seat.kind == "me" and BN.name or seat.name))
    box.doll:Dim(seat.folded or view.phase > 0 and view.phase < 5 and not seat.cards)

    local mood = Mood(view, seat, on)

    box.doll:Always(mood)

    -- whoever has won hops, once for each hand
    if view.phase == 5 and (seat.won or 0) > 0 and box.cheered ~= view.hand then
      box.cheered = view.hand
      box.doll:Jump(4)
      box.doll:Do("cheer", 3)
    elseif view.phase < 5 then
      box.cheered = nil
    end

    if cow and box.bubble then
      Quip(view, box, seat)
    end

    -- the others on the floor see how you feel, too
    if seat.kind == "me" and mood ~= box.felt then
      box.felt = mood

      if mood == "win" or mood == "hot" or mood == "loss" or mood == "bust" or mood == "allin" then
        Casino.Feel(mood, true)
      end
    end
  end

  UI.Show(box.button, seat and view.button == index and view.hand > 0)
  box:SetAlpha(seat and 1 or 0.55)

  if box.bubble and not (seat and seat.kind == "cow") then
    box.bubble:Hide()
    box.quip = nil
  end

  for card = 1, 2 do
    local own = seat and seat.cards

    UI.Show(box.cards[card], own)

    if own then
      box.cards[card]:Set(own[card] or 0)
      box.cards[card]:Gray(seat.folded or view.phase == 5 and view.shown and not seat.won)
    end
  end

  BN.Verbatim(box.name, seat and seat.name or "")
  MooSkin.Ink(box.name, seat and seat.kind == "me" and "goldink" or "ink")
  box.chips:SetText(seat and (seat.chips > 0 and BN.Plural(seat.chips, "cowpie") or seat.cards and not seat.folded and "All in" or "No cowpies") or "Free seat")

  local words, color = nil, nil

  if seat and view.phase == 5 and seat.won then
    words, color = BN.Speak("Wins %s", BN.Number(seat.won)), UI.GREEN
  elseif seat and view.phase == 5 and seat.what then
    words, color = Cards.Kind(seat.what), UI.GREY
  elseif seat and on then
    words, color = seat.kind == "me" and "Your turn" or "Thinks...", UI.GREEN
  elseif seat and seat.did then
    words, color = DID[seat.did], seat.did == "f" and UI.GREY or "|cffffd98c"
  end

  box.did:SetText(words and color .. BN.Tongue(words) .. "|r" or "")

  for _, line in ipairs(box.edge) do
    MooSkin.Fill(line, (on or seat and (seat.won or 0) > 0) and "gold" or "line")
  end

  local bet = seat and seat.bet or 0

  UI.Show(box.chip, bet > 0)
  box.bet:SetText(bet > 0 and BN.Number(bet) or "")

  if bet > 0 then
    box.chip:Dye(UI.ChipFor(bet))
  end
end

-- what your cards are worth right now, in words
local function Worth(view, seat)
  if not seat or not seat.cards or not seat.cards[2] or seat.folded then
    return nil
  elseif #view.board >= 3 then
    local _, what = Cards.Best({ seat.cards[1], seat.cards[2], unpack(view.board) })

    return Cards.Words(what)
  elseif Cards.Rank(seat.cards[1]) == Cards.Rank(seat.cards[2]) then
    local _, what = Cards.Best(seat.cards)

    return Cards.Words(what)
  end
end

local function Table(view)
  local where, about = Poker.Where(), Poker.Table()
  local own = view.me and view.seats[view.me]
  local on = own and view.turn == view.me

  for place = 1, SEATS do
    Seat(view, place)
  end

  for index, card in ipairs(part.board) do
    card:Set(view.board[index])
    card:SetAlpha(view.board[index] and 1 or 0.5)
  end

  local pot = view:Pot()

  if view.phase == 5 then
    pot = 0

    for _, seat in pairs(view.seats) do
      pot = pot + (seat.won or 0)
    end
  end

  part.pot:SetText(pot > 0 and BN.Speak("In the pot: %s", BN.Number(pot)) or "")

  -- the line in the middle: who has won and with what, or what you have
  local worth, line = Worth(view, own), nil

  if view.phase == 5 then
    for _, seat in pairs(view.seats) do
      if seat.won and seat.won > 0 then
        line = seat.kind == "me" and (seat.what and BN.Speak("You win: %s", Cards.Words(seat.what)) or "You win, all others have given up")
          or not line and (seat.what and BN.Speak("%s wins: %s", seat.name, Cards.Words(seat.what)) or BN.Speak("%s wins, all others have given up", seat.name)) or line
      end
    end
  elseif view.phase == 0 then
    line = view:Count(function(seat) return seat.chips > 0 end) < 2 and "It begins as soon as somebody sits down" or "The next hand comes"
  elseif worth then
    line = BN.Speak("You have: %s", worth)
  end

  part.what:SetText(line or "")
  part.fair:SetText(view.waits and BN.Speak("%s sits down after this hand", view.waits) or view.fair == "yes" and "Everybody has shuffled, and the cards were dealt fairly" or view.fair == "late" and "Your number came too late this time, so nobody can tell about these cards" or view.fair == "no" and UI.EMBER .. BN.Tongue("The cards of this hand don't fit together. Better leave this table.") .. "|r" or "")

  -- what you can do
  local call, low, high

  if on then
    call, low, high = view:Options(view.me)

    local key = format("%d;%d;%d", view.hand, view.phase, view.top)

    if wantFor ~= key then
      want, wantFor, betting = nil, key, false
    end
  end

  for _, button in ipairs({ part.fold, part.call }) do
    UI.Show(button, on)
  end

  UI.Show(part.raise, on and low)
  local sizes = on and low and high > low and betting

  UI.Show(part.less, sizes)
  UI.Show(part.more, sizes)
  part.call:Look(sizes and "plain" or "main")
  part.raise:Look(sizes and "main" or "plain")

  for index, button in ipairs(part.sizes) do
    UI.Show(button, sizes)
  end

  if on then
    part.call:Words(call == 0 and "Check" or call >= own.chips and BN.Speak("All in: %s", BN.Number(call)) or BN.Speak("Call %s", BN.Number(call)))

    if low then
      local amount = Amount(view)

      part.raise:Words(high > low and not betting and (view.top > 0 and "Raise" or "Bet") or amount >= high and BN.Speak("All in: %s", BN.Number(amount)) or BN.Speak(view.top > 0 and "Raise to %s" or "Bet %s", BN.Number(amount)))
    end
  end

  local broke = own and own.chips == 0 and (view.phase == 0 or view.phase == 5 or not own.cards)

  UI.Show(part.next, not on and Poker.CanHurry() and not broke)
  UI.Show(part.again, broke)

  if broke then
    part.again:Words(BN.Speak("Take %s more", BN.Tongue(BN.Plural(Poker.Stack(view.blind), "cowpie"))))
    part.again:Usable(Poker.Enough(view.blind))
  end

  part.hint:SetText(on and "" or broke and "Your cowpies are gone." or not own and "You get a seat after this hand." or own.folded and "You've given up this hand." or own.did == "a" and view.phase < 5 and "You're all in."
    or view.turn and view.seats[view.turn] and BN.Speak("%s thinks...", view.seats[view.turn].name) or "")
  part.hint:SetWidth((broke or Poker.CanHurry()) and 226 or 380)

  local mine = where == "host"

  UI.Show(part.lets, mine)
  part.lets:Set(about and about.open)

  part.whose:SetText(mine and "" or BN.Speak("%s's table, blinds %s", about and about.name or "", Blinds(view.blind)))
end

local function Refresh()
  local view = Poker.Where() ~= "waits" and Poker.View()

  for _, frame in ipairs(part.lobby) do
    UI.Show(frame, not view)
  end

  for _, frame in ipairs(part.table) do
    UI.Show(frame, view)
  end

  if view then
    Table(view)
  else
    Lobby()
  end
end

Casino.Views = Casino.Views or {}
Casino.Views.poker = { build = Build, refresh = Refresh, show = function() Poker.Ask() end, busy = function() return Poker.Where() ~= nil end, parts = function()
  local seated = Poker.View() and Poker.Where() ~= "waits"

  return { own = not seated and part.go, list = not seated and part.lobby[2], blinds = not seated and part.blinds and part.blinds.buttons, ranks = seated and part.etc or part.ranks, table = seated and part.felt or nil,
    moves = seated and part.fold and { part.fold, part.sizes[4]:IsShown() and part.sizes[4] or part.raise:IsShown() and part.raise or part.call } or nil, leave = seated and part.leave or nil }
end }
