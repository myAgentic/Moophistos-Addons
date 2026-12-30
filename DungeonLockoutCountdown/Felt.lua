-- What lies on the tables of the Cowsino: cards, chips, and the row in which one picks how much a chip is worth. The pictures are in Cards.tga, and the tables in Table.tga.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Cards = BN.UI, BN.Cards
local format = string.format

local WIDE, HIGH = 512, 256             -- the picture
local FACE, BACK, EMPTY = { 0, 0, 100, 140 }, { 104, 0, 100, 140 }, { 208, 0, 100, 140 }
local CHIP, DEALER = { 0, 144, 72, 72 }, { 76, 156, 48, 48 }
local SUITS = { { 312, 0, 60, 60 }, { 372, 0, 60, 60 }, { 312, 60, 60, 60 }, { 372, 60, 60, 60 } }
-- the colors of the five chips, from the smallest to the biggest, and what one can read on them
local COLORS = { { 0.93, 0.93, 0.95 }, { 0.92, 0.24, 0.2 }, { 0.25, 0.72, 0.36 }, { 0.3, 0.36, 0.5 }, { 0.98, 0.72, 0.2 } }
local RED, BLACK = { 0.78, 0.09, 0.12 }, { 0.11, 0.08, 0.13 }

local function Cut(texture, place)
  texture:SetTexCoord(place[1] / WIDE, (place[1] + place[3]) / WIDE, place[2] / HIGH, (place[2] + place[4]) / HIGH)
end

function UI.Suit(parent, suit, x, y, size, layer)
  local art = UI.Art(parent, "Cards", x, y, size, size, layer)

  Cut(art, SUITS[suit])

  return art
end

-- A chip. chip:Dye(index): which of the five colors
function UI.Chip(parent, x, y, size, layer)
  local chip = UI.Art(parent, "Cards", x, y, size, size, layer or "ARTWORK")

  Cut(chip, CHIP)

  function chip:Dye(index)
    self:SetVertexColor(unpack(COLORS[index]))
  end

  chip:Dye(5)

  return chip
end

-- A table: wood around green felt. half: the one for blackjack, with a straight side at the top
function UI.Table(parent, x, y, width, height, half)
  local art = UI.Art(parent, "Table", x, y, width, height, "BACKGROUND")

  -- a bit less than the half, so that nothing of the other one shines in
  art:SetTexCoord(0, 1, half and 0.504 or 0, half and 1 or 0.496)

  return art
end

-- the small button that shows whose turn it is to deal
function UI.DealerButton(parent, size)
  local art = UI.Art(parent, "Cards", 0, 0, size, size, "OVERLAY")

  Cut(art, DEALER)

  return art
end

-- A card, so and so wide. card:Set(number), card:Set(0) for its back, card:Set(nil) for an empty place, card:Gray(on) when it's out
function UI.Card(parent, x, y, width)
  local card = CreateFrame("Frame", nil, parent)
  local high = width * 1.4
  local large = width >= 46

  card:SetPoint("TOPLEFT", x, y)
  card:SetWidth(width)
  card:SetHeight(high)
  card.paper = UI.Art(card, "Cards", 0, 0, width, high, "BORDER")
  card.rank = MooSize.Text(card, large and "GameFontNormalLarge" or "GameFontHighlight")
  card.rank:SetPoint("TOP", card, "TOPLEFT", width * 0.29, large and -5 or -3)
  card.rank:SetShadowColor(0, 0, 0, 0)
  BN.Reads(card.rank)
  card.small = UI.Suit(card, 1, 0, 0, width * 0.27, "OVERLAY")
  card.small:ClearAllPoints()
  card.small:SetPoint("TOP", card, "TOPLEFT", width * 0.29, large and -23 or -17)
  card.big = UI.Suit(card, 1, 0, 0, width * 0.62, "ARTWORK")
  card.big:ClearAllPoints()
  card.big:SetPoint("BOTTOMRIGHT", -width * 0.07, width * 0.09)

  function card:Set(number)
    local open = number and number > 0

    Cut(self.paper, open and FACE or number and BACK or EMPTY)
    UI.Show(self.rank, open)
    UI.Show(self.small, open)
    UI.Show(self.big, open)

    if open and self.number ~= number then
      local suit = Cards.Suit(number)
      local color = suit % 2 == 0 and RED or BLACK

      BN.Verbatim(self.rank, Cards.Face(number))
      self.rank:SetTextColor(unpack(color))

      for _, art in ipairs({ self.small, self.big }) do
        Cut(art, SUITS[suit])
        art:SetVertexColor(unpack(color))
      end
    end

    self.number = number
  end

  function card:Gray(on)
    self:SetAlpha(on and 0.35 or 1)
  end

  return card
end

-- The five chips to pick from, with a ring around the one that's picked. get() says which one it is, set(index) changes it. row:Refresh()
function UI.Chooser(parent, x, y, size, get, set)
  local row = { buttons = {} }

  for index = 1, 5 do
    local button = CreateFrame("Button", nil, parent)

    button:SetPoint("TOPLEFT", x + (index - 1) * (size + 6), y)
    button:SetWidth(size)
    button:SetHeight(size)
    button.ring = UI.Art(button, "Ring", -4, 4, size + 8, size + 8, "BACKGROUND")
    button.ring:SetVertexColor(1, 0.82, 0.4)
    button.chip = UI.Chip(button, 0, 0, size)
    button.chip:Dye(index)
    button.words = UI.Line(button, "GameFontHighlightSmall", 0, -(size - 11) / 2, size, "CENTER")
    button:SetScript("OnClick", function()
      BN.Casino.Sound("igBackPackCoinSelect")
      set(index)
      BN.Changed()
    end)
    UI.Tip(button, function() return BN.Speak("Cowpies worth %s", BN.Number(BN.Casino.Values()[index])) end, "They're worth more when you have many.")
    row.buttons[index] = button
  end

  function row:Refresh()
    local values = BN.Casino.Values()

    for index, button in ipairs(self.buttons) do
      local can = values[index] <= BN.Casino.Chips()

      button.words:SetText(BN.Short(values[index]))
      button:SetAlpha(can and 1 or 0.4)
      UI.Show(button.ring, get() == index)
    end
  end

  -- what the chip that's picked is worth
  function row:Worth()
    return BN.Casino.Values()[get()]
  end

  return row
end

-- the color of a chip for so much: the best one that it's worth
function UI.ChipFor(amount)
  local worth = 1

  for index, value in ipairs(BN.Casino.Values()) do
    worth = amount >= value and index or worth
  end

  return worth
end

-- "+360" in green or "-50" in ember
function UI.Won(amount)
  return amount > 0 and format("%s+%s|r", UI.GREEN, BN.Number(amount)) or amount < 0 and format("%s-%s|r", UI.EMBER, BN.Number(-amount)) or UI.GREY .. "0|r"
end
