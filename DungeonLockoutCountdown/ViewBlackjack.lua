-- The blackjack table of the Cowsino: Moophisto deals, and he has something to say. The rules are in Blackjack.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Cards, Blackjack = BN.UI, BN.Casino, BN.Cards, BN.Blackjack
local max, min, random = math.max, math.min, math.random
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

local function Say(key)
  if not said or said.key ~= key then
    local list = LINES[key]

    said = { key = key, text = list[random(#list)] }
  end

  return said.text
end

local function Watch()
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

local function Build(frame)
  local felt = CreateFrame("Frame", nil, frame)

  felt:SetPoint("TOPLEFT")
  felt:SetWidth(WIDE)
  felt:SetHeight(FELT)
  part.felt = felt
  UI.Table(felt, -4, 0, WIDE + 8, FELT, true)
  UI.Moo(felt, 17, 52, -14, 88)
  part.talk = UI.Label(felt, "GameFontHighlightSmall", 52, -110, 142)
  part.talk:SetTextColor(0.93, 0.88, 0.72)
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

  part.rules = UI.Label(felt, "GameFontHighlightSmall", 482, -18, 200, "RIGHT")
  part.rules:SetTextColor(0.55, 0.72, 0.6)
  part.rules:SetText("Blackjack pays 3 to 2\nHe stands on every 17\nDouble on any two cards\nSplit a pair once")

  local y = -FELT - 12

  part.chips = UI.Chooser(frame, 2, y - 1, 36, function() return nil end, function(index)
    local more = Casino.Values()[index]

    if Blackjack.phase ~= "play" and Done() and bet + more <= Casino.Chips() then
      Blackjack.Away()
      bet, said = bet + more, nil
    end
  end)
  part.sum = UI.Line(frame, "GameFontNormal", 226, y - 13, 140)
  part.deal = UI.Button(frame, "Deal", 372, y - 4, 128, Deal, "main", 32)
  part.clear = UI.Button(frame, "Clear", 508, y - 4, 108, function()
    Blackjack.Away()
    bet, said = 0, nil
  end, "quiet", 32)
  part.moves = {}

  for index, one in ipairs({ { "Hit me", "One more card.", Blackjack.Hit }, { "Stand", "That's enough, now it's his turn.", Blackjack.Stand }, { "Double", "Twice as much, one more card, and then it's his turn.", Blackjack.Double,
    Blackjack.CanDouble }, { "Split", "Two hands out of a pair, each with its own bet.", Blackjack.Split, Blackjack.CanSplit } }) do
    local button = UI.Button(frame, one[1], 226 + (index - 1) * 127, y - 4, 121, function()
      one[3]()
      After()
    end, index == 1 and "main" or "plain", 32)

    UI.Tip(button, one[1], one[2])
    button.can = one[4]
    part.moves[index] = button
  end

  felt:SetScript("OnUpdate", Watch)
end

local function Refresh()
  local phase, done = Blackjack.phase, Done()
  local playing = phase == "play"

  bet = phase == "bet" and min(bet, Casino.Chips()) or bet
  part.chips:Refresh()

  -- his cards
  local open = playing and 1 or phase == "over" and shown or 0

  Lay(part.dealer, 216, -8, Blackjack.dealer, open)

  local seen = {}

  for index = 1, open do
    seen[index] = Blackjack.dealer[index]
  end

  part.his:SetText(#seen > 0 and BN.Speak("Moophisto has %d", Cards.Sum(seen)) or "")

  -- and yours
  local two = #Blackjack.hands > 1

  for index, row in ipairs(part.hands) do
    local hand = Blackjack.hands[index]
    local x = two and 170 + (index - 1) * 258 or 216

    Lay(row, x, -122, hand and hand.cards or {}, MOST, two and 190 or 400)

    for _, label in ipairs({ row.sum, row.bet }) do
      label:SetText("")
    end

    UI.Show(row.pile, hand)

    if hand then
      local sum, soft = Cards.Sum(hand.cards)
      local on = playing and Blackjack.at == index
      local how = done and hand.result

      row.sum:ClearAllPoints()
      row.sum:SetPoint("TOPLEFT", x, -216)
      row.pile:ClearAllPoints()
      row.pile:SetPoint("TOPLEFT", x - 48, -142)
      row.pile:Dye(UI.ChipFor(hand.bet))
      row.bet:ClearAllPoints()
      row.bet:SetPoint("TOPLEFT", x - 76, -180)
      row.sum:SetText(format("%s%s", BN.Speak(soft and sum < 21 and playing and "You have %d or %d" or "You have %d", soft and sum < 21 and playing and sum - 10 or sum, sum), how and "  " .. (how == "lose"
        and UI.EMBER or how == "bust" and UI.EMBER or how == "push" and UI.GREY or UI.GREEN) .. BN.Tongue(RESULTS[how]) .. "|r" or on and two and "  " .. UI.GREEN .. BN.Tongue("your turn") .. "|r" or ""))
      row.bet:SetText(how and hand.back and UI.Won(hand.back - hand.bet) or BN.Number(hand.bet))

      for _, card in ipairs(row.cards) do
        card:Gray(two and playing and not on)
      end
    end
  end

  -- what he says
  local key = phase == "over" and done and Blackjack.hands[1].result or phase

  if two and phase == "over" and done then
    key = (Blackjack.won or 0) > 0 and "win" or (Blackjack.won or 0) == 0 and "push" or "lose"
  end

  part.talk:SetText(LINES[key] and Say(key) or "")

  for index, button in ipairs(part.moves) do
    UI.Show(button, playing)
    button:Usable(playing and (not button.can or button.can()))
    button:Look(index == 1 and "main" or "plain")
  end

  UI.Show(part.deal, not playing)
  UI.Show(part.clear, not playing)
  part.sum:SetText(playing and "" or bet > 0 and BN.Speak("Your bet: %s", BN.Number(bet)) or "Click a cowpie")
  part.deal:Words(phase == "over" and "Deal again" or "Deal")
  part.deal:Usable(done and bet > 0 and bet <= Casino.Chips())
  part.clear:Usable(done and (bet > 0 or phase == "over"))
end

Casino.Views = Casino.Views or {}
Casino.Views.blackjack = { build = Build, refresh = Refresh, busy = function() return Blackjack.phase == "play" or not Done() end, parts = function()
  return { table = part.felt, chips = part.chips and part.chips.buttons, deal = part.deal, moves = part.moves }
end }
