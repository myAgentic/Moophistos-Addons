-- The blackjack table of the Cowsino: Moophisto deals, and he has something to say. The rules are in Blackjack.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Cards, Blackjack, Tables = BN.UI, BN.Casino, BN.Cards, BN.Blackjack, BN.Tables
local floor, max, min, random = math.floor, math.max, math.min, math.random
local format = string.format

local WIDE, FELT = 732, 292             -- the table
local CARD, NEXT = 64, 34               -- how wide a card is, and how far the next one lies from it
local MOST = 9                          -- so many cards can one hand have here
local PACE, LAST = 0.4, 0.55            -- seconds from one of his cards to the next, and until he turns his second one

local LINES = {
  bet = { "Place your bet. I'll be gentle.", "Take a seat. The dungeons run on without you for a while.", "Moo. That means: place your bet." },
  play = { "One more card? Think about it.", "Your turn.", "I don't look at your cards. Mostly." },
  blackjack = { "Blackjack! Three to two for you." },
  win = { "You win. Don't tell the boss.", "Well played.", "Fine, take them." },
  push = { "As much as I have. Keep your cowpies." },
  lose = { "The house says moo.", "Better luck next time.", "That one's mine." },
  bust = { "Too many. That's how it goes.", "That was one card too many." },
}
local RESULTS = { blackjack = "Blackjack", win = "Won", push = "Push", lose = "Lost", bust = "Bust" }

local part = { dealer = {}, hands = {} }
local bet = 0                           -- what's on the table. It stays there for the next round.
local shown, shownAt = 0, 0             -- how many of his cards one sees, and since when
local said                              -- { key, text }: what he says

-- all of his cards lie open, and the chips have moved
local function Done()
  return Blackjack.phase ~= "over" or shown >= #Blackjack.dealer
end

-- the table with others that you sit at, or nil when you play alone
local function With()
  return Tables.At("blackjack")
end

-- and how many of his cards one sees there
local function Open(with)
  local state = with.state

  if not state or #state.dealer == 0 then
    return 0
  elseif with.phase ~= "over" then
    return 1
  end

  local since = GetTime() - with.overAt

  return since < LAST and 1 or min(#state.dealer, 2 + floor((since - LAST) / PACE))
end

local function Say(key)
  if not said or said.key ~= key then
    local list = LINES[key]

    said = { key = key, text = list[random(#list)] }
  end

  return said.text
end

local function Watch()
  local with = With()

  if with then
    local count = Open(with)

    if count ~= part.count then
      if count > (part.count or 0) then
        Casino.Sound("igAbiliityPageTurn")
      end

      part.count = count
      BN.Changed()
    end

    return
  end

  if Blackjack.phase == "over" and shown < #Blackjack.dealer and GetTime() - shownAt > (shown < 2 and LAST or PACE) then
    shown, shownAt = shown + 1, GetTime()
    Casino.Sound("igAbiliityPageTurn")

    if shown >= #Blackjack.dealer then
      Blackjack.Pay()
      said = nil
      Casino.Joy(Blackjack.won, Blackjack.Sum())
      Casino.Sound(Blackjack.won > 0 and "LOOTWINDOWCOINSOUND" or "igBackPackCoinCancel")
    end

    BN.Changed()
  end
end

-- after everything that's done: his second card stays down until it's over
local function After()
  if Blackjack.phase == "over" then
    shown, shownAt = 1, GetTime()
  end

  said = nil
  Casino.Sound("igAbiliityPageTurn")
  BN.Changed()
end

local function Deal()
  if Blackjack.phase == "over" then
    if not Done() then
      return
    end

    Blackjack.Away()
  end

  if bet > 0 and Blackjack.Deal(bet) then
    After()
  end
end

local function Row(parent, x, y)
  local row = { cards = {} }

  for index = 1, MOST do
    row.cards[index] = UI.Card(parent, x + (index - 1) * NEXT, y, CARD)
    row.cards[index]:SetFrameLevel(parent:GetFrameLevel() + 1 + index)
  end

  return row
end

local function Lay(row, x, y, cards, open, tight)
  local step = min(NEXT, tight and #cards > 1 and (tight - CARD) / (#cards - 1) or NEXT)

  for index, card in ipairs(row.cards) do
    UI.Show(card, cards[index])

    if cards[index] then
      card:ClearAllPoints()
      card:SetPoint("TOPLEFT", x + (index - 1) * step, y)
      card:Set(index <= open and cards[index] or 0)
    end
  end
end

-- one of the others: his name, his bet and his cards, small, one row for each
local OTHERS, TALL, TINY = 5, 39, 24

local function Other(felt, index)
  local row = { cards = {} }
  local y = -8 - (index - 1) * TALL

  row.name = UI.Line(felt, "GameFontHighlightSmall", 462, y - 3, 92)
  row.sum = UI.Line(felt, "GameFontHighlightSmall", 462, y - 18, 92)

  for card = 1, MOST * 2 do
    row.cards[card] = UI.Card(felt, 560, y, TINY)
    row.cards[card]:SetFrameLevel(felt:GetFrameLevel() + 1 + card)
  end

  row.y = y

  return row
end

local function Build(frame)
  local felt = MooSkin.Night(CreateFrame("Frame", nil, frame))

  felt:SetPoint("TOPLEFT")
  felt:SetWidth(WIDE)
  felt:SetHeight(FELT)
  part.felt = felt
  UI.Table(felt, -4, 0, WIDE + 8, FELT, true)
  UI.Moo(felt, 17, 52, -14, 88)
  part.talk = UI.Label(felt, "GameFontHighlightSmall", 52, -110, 142)
  part.talk:SetTextColor(unpack(UI.FELT.cream))
  part.dealer = Row(felt, 216, -8)
  part.his = UI.Line(felt, "GameFontNormal", 216, -101, 260)

  for index = 1, 2 do
    local hand = Row(felt, 216, -122)

    hand.sum = UI.Line(felt, "GameFontNormal", 216, -216, 250)
    -- the chips lie at the left of the cards
    hand.pile = UI.Chip(felt, 0, 0, 34)
    hand.bet = UI.Line(felt, "GameFontHighlightSmall", 0, 0, 90, "CENTER")
    part.hands[index] = hand
  end

  part.others = {}

  for index = 1, OTHERS do
    part.others[index] = Other(felt, index)
  end

  part.rules = UI.Label(felt, "GameFontHighlightSmall", 464, -18, 200, "RIGHT")
  part.rules:SetTextColor(unpack(UI.FELT.pale))
  part.rules:SetText("Blackjack pays 3 to 2\nMoophisto stands on 17\nDouble on any two cards\nSplit a pair once")

  local y = -FELT - 12

  part.chips = UI.Chooser(frame, 2, y - 1, 36, function() return nil end, function(index)
    local more = Casino.Values()[index]

    if With() then
      if Tables.Put("bet", more) == false then
        BN.HeadLine(UI.EMBER .. BN.Tongue("You don't have that many cowpies.") .. "|r")
      end

      return
    end

    if Blackjack.phase ~= "play" and Done() and bet + more <= Casino.Chips() then
      Blackjack.Away()
      bet, said = bet + more, nil
    end
  end)
  part.sum = UI.Line(frame, "GameFontNormal", 226, y - 13, 140)
  part.deal = UI.Button(frame, "Deal", 372, y - 4, 128, function()
    if not With() then
      Deal()
    elseif next(With().bets) then
      Tables.Ready()
    else
      Tables.Again()
    end
  end, "main", 32)
  part.clear = UI.Button(frame, "Clear", 526, y - 4, 96, function()
    if With() then
      Tables.Clear()

      return
    end

    Blackjack.Away()
    bet, said = 0, nil
  end, "quiet", 32)
  part.moves = {}

  for index, one in ipairs({ { "Hit me", "One more card.", Blackjack.Hit, nil, "h" }, { "Stand", "That's enough, now it's his turn.", Blackjack.Stand, nil, "s" }, { "Double", "Twice as much, one more card, and then it's his turn.", Blackjack.Double,
    Blackjack.CanDouble, "d" }, { "Split", "Two hands out of a pair, each with its own bet.", Blackjack.Split, Blackjack.CanSplit, "p" } }) do
    local button = UI.Button(frame, one[1], 226 + (index - 1) * 127, y - 4, 121, function()
      if With() then
        Tables.Do(one[5])

        return
      end

      one[3]()
      After()
    end, index == 1 and "main" or "plain", 32)

    UI.Tip(button, one[1], one[2])
    button.can, button.what = one[4], one[5]
    part.moves[index] = button
  end

  felt:SetScript("OnUpdate", Watch)
end

local WORDS = { lose = UI.EMBER, bust = UI.EMBER, push = UI.GREY }

-- Your hands, where they lie when you play alone, or further to the left when the others need the room. list: the hands, at: the one that's on, done: one knows how it went
local function Hands(list, at, playing, done, with)
  local two = #list > 1

  for index, row in ipairs(part.hands) do
    local hand = list[index]
    local x = with and (two and 110 + (index - 1) * 178 or 216) or two and 170 + (index - 1) * 258 or 216

    Lay(row, x, -122, hand and hand.cards or {}, MOST, with and (two and 104 or 230) or two and 190 or 400)

    for _, label in ipairs({ row.sum, row.bet }) do
      label:SetText("")
    end

    UI.Show(row.pile, hand)

    if hand then
      local sum, soft = Cards.Sum(hand.cards)
      local on = playing and at == index
      local how = done and hand.result
      local open = soft and sum < 21 and playing

      row.sum:ClearAllPoints()
      row.sum:SetPoint("TOPLEFT", x, -216)
      row.sum:SetWidth(with and two and 174 or 250)
      row.pile:ClearAllPoints()
      row.pile:SetPoint("TOPLEFT", x - 48, -142)
      row.pile:Dye(UI.ChipFor(hand.bet))
      row.bet:ClearAllPoints()
      row.bet:SetPoint("TOPLEFT", x - 76, -180)
      row.sum:SetText(format("%s%s", BN.Speak(open and "You have %d or %d" or "You have %d", open and sum - 10 or sum, sum), how and "  " .. (WORDS[how] or UI.GREEN) .. BN.Tongue(RESULTS[how]) .. "|r"
        or on and two and "  " .. UI.GREEN .. BN.Tongue("your turn") .. "|r" or ""))
      row.bet:SetText(how and hand.back and UI.Won(hand.back - hand.bet) or BN.Number(hand.bet))

      for _, card in ipairs(row.cards) do
        card:Gray(two and playing and not on)
      end
    end
  end
end

local function Dealer(cards, open)
  Lay(part.dealer, 216, -8, cards, open)

  local seen = {}

  for index = 1, open do
    seen[index] = cards[index]
  end

  part.his:SetText(#seen > 0 and BN.Speak("Moophisto has %d", Cards.Sum(seen)) or "")
end

local function Buttons(playing, can)
  for index, button in ipairs(part.moves) do
    UI.Show(button, playing)
    button:Usable(playing and can(button) or false)
    button:Look(index == 1 and "main" or "plain")
  end

  UI.Show(part.deal, not playing)
  UI.Show(part.clear, not playing)
end

-- one of the others at the table, or nobody
local function Neighbor(row, one, state, done)
  local hands = one and one.seat and state and state.hands[one.seat] or {}
  local sum, used = one and Tables.Sum(one.bets) or 0, 0
  local words = sum > 0 and BN.Number(sum) or ""

  BN.Verbatim(row.name, one and one.name or "")

  if one then
    row.name:SetTextColor(unpack(one.color))
  end

  for index, hand in ipairs(hands) do
    local wide = #hands > 1 and 54 or 118
    local step = #hand.cards > 1 and min(17, (wide - TINY) / (#hand.cards - 1)) or 0

    for place, number in ipairs(hand.cards) do
      local card = row.cards[used + 1]

      if card then
        used = used + 1
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 560 + (index - 1) * 60 + (place - 1) * step, row.y)
        card:Set(number)
        card:Gray(hand.result == "bust" or done and hand.result == "lose")
      end
    end
  end

  for index, card in ipairs(row.cards) do
    UI.Show(card, index <= used)
  end

  if hands[1] then
    if done then
      local put, back = Tables.GAMES.blackjack.Pay(state, one.seat)

      words = UI.Won(back - put)
    else
      local hand, number = Tables.Hand(state, one.seat)

      -- which of his hands is on, and what it counts
      hand = hand or hands[#hands]
      words = format("%s  %s", BN.Speak("has %d", (Cards.Sum(hand.cards))), number and "" or hand.result == "bust" and UI.EMBER .. BN.Tongue("Bust") .. "|r" or UI.GREY .. BN.Tongue("done") .. "|r")
    end
  end

  row.sum:SetText(words)
end

-- with others at the table
local function Shared(with)
  local state, mine = with.state, with.me and with.state and with.state.hands[with.me] or {}
  local open = Open(with)
  local done = with.phase == "over" and with.seen and true or false
  local turn = with.me and state and Tables.GAMES.blackjack.Turns(state, with.me)
  local _, at = nil, nil

  if turn then
    _, at = Tables.Hand(state, with.me)
  end

  -- his second card lies there with its back up, although nobody has drawn it yet
  local cards = state and { unpack(state.dealer) } or {}

  if #cards == 1 then
    cards[2] = cards[1]
  end

  Dealer(cards, open)
  Hands(mine, at, turn, done, true)

  local others = Tables.Others()

  for index, row in ipairs(part.others) do
    Neighbor(row, others[index], state, done)
  end

  local key = done and mine[1] and ((with.won or 0) > 0 and (mine[1].result == "blackjack" and "blackjack" or "win") or (with.won or 0) == 0 and "push" or #mine == 1 and mine[1].result == "bust" and "bust" or "lose")
    or turn and "play" or with.phase == "bets" and "bet" or nil

  part.talk:SetText(done and state.spared and state.spared[with.me] and "Blackjack. I only take your first bet." or key and Say(key) or "")
  Buttons(turn, function(button) return Tables.May(button.what) end)

  local bet = Tables.Sum(with.bets)

  part.sum:SetText(turn and "" or with.phase ~= "bets" and (with.me and "" or "You're in the next round.") or bet > 0 and BN.Speak("Your bet: %s", BN.Number(bet)) or "Click a cowpie to bet")
  part.deal:Words(with.phase == "bets" and (bet > 0 and (with.ready and not with.closed and "Waiting..." or "Ready") or Tables.CanAgain() and "Same again") or "Ready")
  part.deal:Usable(Tables.Bets() and (bet > 0 and not with.ready or Tables.CanAgain()) or false)
  part.clear:Usable(Tables.Bets() and bet > 0)
end

local function Refresh()
  local with = With()

  part.chips:Refresh()
  UI.Show(part.rules, not with)

  if with then
    Shared(with)

    return
  end

  for _, row in ipairs(part.others) do
    Neighbor(row)
  end

  local phase, done = Blackjack.phase, Done()
  local playing = phase == "play"

  bet = phase == "bet" and min(bet, Casino.Chips()) or bet
  Dealer(Blackjack.dealer, playing and 1 or phase == "over" and shown or 0)
  Hands(Blackjack.hands, Blackjack.at, playing, done)

  -- what he says
  local key = phase == "over" and done and Blackjack.hands[1].result or phase

  if #Blackjack.hands > 1 and phase == "over" and done then
    key = (Blackjack.won or 0) > 0 and "win" or (Blackjack.won or 0) == 0 and "push" or "lose"
  end

  part.talk:SetText(LINES[key] and Say(key) or "")
  Buttons(playing, function(button) return not button.can or button.can() end)
  part.sum:SetText(playing and "" or bet > 0 and BN.Speak("Your bet: %s", BN.Number(bet)) or "Click a cowpie to bet")
  part.deal:Words(phase == "over" and "Same again" or "Deal")
  part.deal:Usable(done and bet > 0 and bet <= Casino.Chips())
  part.clear:Usable(done and (bet > 0 or phase == "over"))
end

Casino.Views = Casino.Views or {}
Casino.Views.blackjack = { build = Build, refresh = Refresh, busy = function() return Blackjack.phase == "play" or not Done() end, alone = function() return Blackjack.phase == "play" or not Done() end, parts = function()
  return { table = part.felt, chips = part.chips and part.chips.buttons, deal = part.deal, clear = part.clear, moves = part.moves }
end }
