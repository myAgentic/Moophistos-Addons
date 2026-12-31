-- Make your own build, what one sees of it (MyOwn.lua does the thinking): the window that comes up with every choice and tells about each card, and the same words in the tooltips of Ebonhold's own cards.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Picker, MyOwn = BN.UI, BN.Echoes, BN.Picker, BN.MyOwn
local floor, max, min = math.floor, math.max, math.min

local WIDE = 360
local HEAD = 58                         -- the title and the name of the build
local INNER = WIDE - 16
local CARDS = 4
local LETTERS = 190                     -- so much of what an Echo does stands on its card, that's all of it for three out of four. The tooltip has the rest
local NAME, NAMES, HIGH = 174, 10, 22    -- a name with its picture: how wide, how many of the last ones that you've taken, and how high each is
local NEXT = 8                          -- and so many of what goes well with it

local window
local hidden                            -- you've closed it, so it stays away until the next choice
local seen                              -- the choice that it has come up for
local asked                             -- the cards for which you've asked what Moophisto would take

function MyOwn.Shown()
  return window ~= nil and window:IsVisible() and true or false
end

function MyOwn.Window()
  return window
end

-- Tooltips

function MyOwn.Write(tooltip, one)
  tooltip:AddLine(" ")
  tooltip:AddLine(BN.Tongue("What I know about it"), 1, 0.83, 0.45)

  for _, line in ipairs(one.lines) do
    tooltip:AddLine(line, 0.9, 0.88, 0.94, 1)
  end
end

-- one: a card out of MyOwn.Table, or one of the picker's, and then the same card there
function MyOwn.Tip(owner, one)
  one = one and (one.lines and one or (MyOwn.Table() or {})[one.index])

  if one then
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("spell:" .. one.id)
    BN.TipNumbers(GameTooltip)
    MyOwn.Write(GameTooltip, one)
    GameTooltip:Show()
  end
end

-- The tooltip that Ebonhold opens at one of its own cards gets the same words
local written                           -- the card whose tooltip has them already

local function Extend()
  local owner = GameTooltip:IsVisible() and GameTooltip:GetOwner() or nil

  if not owner or owner == written or Picker.Mode() == "off" then
    written = owner and written or nil
    return
  end

  for index = 1, 8 do
    if _G["PerkChoice" .. index] == owner then
      local one = Picker.CardOf(owner, MyOwn.Table() or {})

      written = owner

      if one then
        MyOwn.Write(GameTooltip, one)
        GameTooltip:Show()
      end

      return
    end
  end
end

-- The window

local function Block(parent)
  local row = CreateFrame("Frame", nil, parent)

  row:SetWidth(INNER)
  row:EnableMouse(true)
  UI.Fill(row, 0.1, 0.078, 0.13, 0.95)
  row.edge = UI.Edge(row, 0.35)
  row.icon = UI.Icon(row, 6, -6, 34)
  row.name = UI.Line(row, "GameFontHighlight", 47, -6, 168)
  row.word = UI.Line(row, "GameFontNormal", 216, -6, INNER - 224, "RIGHT")
  row.text = UI.Label(row, "GameFontHighlightSmall", 47, -23, INNER - 55)
  row.text:SetTextColor(0.95, 0.93, 0.98)
  -- why somebody would take it, in one sentence
  row.why = UI.Label(row, "GameFontHighlightSmall", 47, -23, INNER - 55)
  row.why:SetTextColor(0.7, 0.66, 0.75)
  row.take = UI.Button(row, "Take it", 47, 0, 96, function() Echoes.ByHand("take", row.one.index) end, "main", 20)
  row.freeze = UI.Button(row, "Freeze", 147, 0, 78, function() Echoes.ByHand("freeze", row.one.index) end, "quiet", 20)
  row.banish = UI.Button(row, "Banish", 229, 0, 78, function() Echoes.ByHand("banish", row.one.index) end, "quiet", 20)
  UI.Tip(row.freeze, "Freeze", function()
    return BN.Speak("Keeps this card for your next choice. Good when you want two of them: take the other one now. You have %d left.", select(3, Echoes.Tools()))
  end)
  UI.Tip(row.banish, "Banish", function()
    return BN.Speak("Throws this Echo out for the rest of this life, and another card takes its place. Good for one that you never want, because the others come more often then. You have %d left.", select(2, Echoes.Tools()))
  end)
  row:SetScript("OnEnter", function(self) MyOwn.Tip(self, self.one) end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

-- a picture with its name, a number, and the tooltip
local function Tile(parent)
  local tile = CreateFrame("Button", nil, parent)

  tile:SetWidth(NAME - 4)
  tile:SetHeight(HIGH - 2)
  tile.icon = UI.Icon(tile, 1, -1, HIGH - 4)
  tile.name = UI.Line(tile, "GameFontHighlightSmall", HIGH + 3, -5, NAME - HIGH - 10)
  tile.lit = tile:CreateTexture(nil, "HIGHLIGHT")
  tile.lit:SetTexture(1, 0.9, 0.7, 0.08)
  tile.lit:SetAllPoints()
  tile:SetScript("OnEnter", function(self)
    if self.id then
      UI.SpellTip(self, self.id, self.why)
    end
  end)
  tile:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return tile
end

local function Set(tile, id, name, count, why, quality)
  UI.Show(tile, id)
  tile.id, tile.why = id, why

  if id then
    tile.icon:SetTexture(select(3, GetSpellInfo(id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    BN.Verbatim(tile.name, Echoes.Color(name or "?", quality) .. (count and UI.GREY .. " x" .. count .. "|r" or ""))
  end
end

-- two next to each other
local function Seat(tile, index, y)
  tile:ClearAllPoints()
  tile:SetPoint("TOPLEFT", 8 + (index - 1) % 2 * NAME, -y - floor((index - 1) / 2) * HIGH)
end

-- What's to be done with it when you like it
function MyOwn.Finish()
  local build = MyOwn.Build()

  if not build then
    return
  end

  UI.Ask({ false, "Is your build ready?" }, BN.Speak("%s has %d Echoes now.\n\n\"Pick it for me\": from now on I take its Echoes for you, in this life and in the next ones.\n\"Just stop\": it stays in your list, and everything is like before.",
    build.name, #build.echoes), "Pick it for me", function() MyOwn.Stop(true) end, "Not yet", nil, nil, nil, { "Just stop", function() MyOwn.Stop() end })
end

-- the question before it begins
function MyOwn.Ask()
  if MyOwn.On() then
    MyOwn.Open(true)
    return
  end

  local build = BN.Build()

  UI.Ask({ "myown", "Make your own build?" }, BN.Tongue("You pick every Echo yourself from now on. I don't take, reroll, banish, lock or spend anything. As soon as the cards come up I tell you about each one: who takes it, what it goes with, and "
    .. "what it's good for.\n\nI write down what you take, and that's your build. In your next life I can pick it for you.")
    .. (build and "\n\n" .. BN.Speak("You follow %s right now. It stays in your list, and comes back when you stop.", build.name) or ""), "Let's go", function()
      MyOwn.Start()
      MyOwn.Open(true)
    end, "Not now")
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesMyOwn", UIParent)
  window:Hide()
  window:SetWidth(WIDE)
  window:SetHeight(400)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  UI.Sizable(window, "myown")
  -- next to the cards, and on the screen also when that's a narrow one
  UI.Place(window, "myown", min(470, floor(UIParent:GetWidth() / 2 - WIDE / 2 - 10)), 40)
  window:SetClampedToScreen(true)
  UI.Drag(window, "myown")
  UI.Fill(window, 0.075, 0.057, 0.1, 0.96)
  UI.Edge(window, 0.9)
  UI.Moo(window, 9, 7, -6, 24)
  UI.Line(window, "GameFontNormalLarge", 38, -10, WIDE - 80):SetText("Your own build")
  window.close = UI.Button(window, "x", WIDE - 26, -8, 18, function()
    hidden = true
    window:Hide()
  end, "quiet", 18)
  window.name = UI.Line(window, "GameFontHighlight", 8, -37, 220)
  window.sum = UI.Line(window, "GameFontHighlightSmall", 230, -38, INNER - 222, "RIGHT")

  -- something else picks, too
  window.other = CreateFrame("Frame", nil, window)
  window.other:SetWidth(WIDE)
  window.other.text = UI.Label(window.other, "GameFontHighlightSmall", 8, -2, INNER - 112)
  window.other.off = UI.Button(window.other, "Switch it off", INNER - 92, -2, 100, function()
    BN.Belt.SetRule("autoAcceptLoadoutEchoes", false)
  end, "plain", 20)

  -- the cards
  window.table = CreateFrame("Frame", nil, window)
  window.table:SetWidth(WIDE)
  window.cards = {}

  for index = 1, CARDS do
    window.cards[index] = Block(window.table)
  end

  window.roll = UI.Button(window.table, "", 8, 0, 168, function() Echoes.ByHand("reroll") end, "plain", 22)
  UI.Tip(window.roll, "Roll again", function()
    return BN.Speak("Puts three others on the table. Good when none of these helps you. You have %d left, and the skill tree has more of them.", (Echoes.Tools()))
  end)
  window.ask = UI.Button(window.table, "What would you take?", 180, 0, 172, function()
    asked = Echoes.Choice()
    BN.Changed()
  end, "quiet", 22)
  UI.Tip(window.ask, "What would you take?", "Have a look at the cards first, and then see whether Moophisto thinks the same. His card lights up.")
  window.advice = UI.Label(window.table, "GameFontHighlightSmall", 8, 0, INNER)
  window.advice:SetTextColor(1, 0.83, 0.45)

  -- while there's nothing to choose
  window.calm = CreateFrame("Frame", nil, window)
  window.calm:SetWidth(WIDE)
  window.none = UI.Label(window.calm, "GameFontHighlightSmall", 8, -2, INNER)
  window.none:SetTextColor(0.78, 0.74, 0.82)
  window.have = UI.Line(window.calm, "GameFontNormal", 8, 0, INNER)
  window.have:SetText("What you've taken")
  window.tiles, window.next = {}, {}

  for index = 1, NAMES do
    window.tiles[index] = Tile(window.calm)
  end

  window.more = UI.Line(window.calm, "GameFontHighlightSmall", 8, 0, INNER)
  window.more:SetTextColor(0.74, 0.7, 0.78)
  window.look = UI.Line(window.calm, "GameFontNormal", 8, 0, INNER)
  window.look:SetText("Look out for these, they go well with it")

  for index = 1, NEXT do
    window.next[index] = Tile(window.calm)
  end

  -- at the bottom
  window.foot = CreateFrame("Frame", nil, window)
  window.foot:SetWidth(WIDE)
  window.foot:SetHeight(50)
  window.calmly = UI.Line(window.foot, "GameFontHighlightSmall", 8, -2, INNER)
  window.calmly:SetText("Nothing is picked, rolled or spent for you.")
  window.calmly:SetTextColor(0.66, 0.62, 0.7)
  window.done = UI.Button(window.foot, "Finish it", 8, -19, 168, MyOwn.Finish, "plain", 23)
  UI.Tip(window.done, "Finish it", "Your build is ready when you like it. From then on it can be picked for you, in this life and in the next ones.")
  window.all = UI.Button(window.foot, "Show my build", 180, -19, 172, function() BN.OpenPage("tomes", "mine") end, "quiet", 23)
  UI.Tip(window.all, "Show my build", "In By the Tomes you change it by hand, give it another name, or share it.")
end

-- the beginning of a text, up to a whole word
local function Begin(text)
  if #text <= LETTERS then
    return text
  end

  return (string.gsub(string.gsub(string.sub(text, 1, LETTERS), "%s+%S*$", ""), "[,;:%.]$", "")) .. "..."
end

-- the cards one below the other, each as high as its words. Returns how high all of it is.
local function Cards(list)
  local y = 0
  local wants = asked ~= nil and asked == Echoes.Choice()
  local best, advice = nil, nil

  if wants then
    best, advice = MyOwn.Advice(list)
  end

  for index, row in ipairs(window.cards) do
    local one = list and list[index]

    row.one = one
    UI.Show(row, one)

    if one then
      local _, banishes, freezes = Echoes.Tools()
      local stays = one.card.isFrozen or one.card.justFrozen or one.card.isCarried or one.card.isGuaranteed
      local orb = Echoes.OrbOffer()

      row.icon:SetTexture(select(3, GetSpellInfo(one.id)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.name:SetText(Echoes.Color(one.name, one.quality))
      local mine = best == one
      -- what it does comes first, in the words of the game
      local does = BN.SpellText(one.id)

      row.word:SetText(mine and "I'd take this one" or one.word)
      row.word:SetTextColor(mine and 1 or one.red, mine and 0.83 or one.green, mine and 0.45 or one.blue)
      BN.Verbatim(row.text, does ~= "" and Begin(does) or BN.Tongue("The game hasn't said yet what it does. Move the mouse over it."))
      BN.Verbatim(row.why, one.lines[1] or "")
      row.why:ClearAllPoints()
      row.why:SetPoint("TOPLEFT", 47, -23 - row.text:GetHeight() - 3)
      UI.Show(row.freeze, freezes > 0 and not stays and not orb)
      UI.Show(row.banish, banishes > 0 and not stays and not orb)
      row.freeze:Words(BN.Speak("Freeze (%d)", freezes))
      row.banish:Words(BN.Speak("Banish (%d)", banishes))

      local high = max(44, 25 + row.text:GetHeight() + 3 + (one.lines[1] and row.why:GetHeight() or 0) + 5)

      for _, button in ipairs({ row.take, row.freeze, row.banish }) do
        button:ClearAllPoints()
      end

      row.take:SetPoint("TOPLEFT", 47, -high)
      row.freeze:SetPoint("TOPLEFT", 147, -high)
      row.banish:SetPoint("TOPLEFT", row.freeze:IsShown() and 229 or 147, -high)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 8, -y)
      row:SetHeight(high + 26)
      y = y + high + 30

      for _, line in ipairs(row.edge) do
        -- all the same until somebody asks: a green rim would read as a green quality
        line:SetTexture(mine and 1 or 0.55, mine and 0.75 or 0.46, mine and 0.3 or 0.36, mine and 1 or 0.4)
      end

      row.take:Look(wants and best and not mine and "plain" or "main")
    end
  end

  local rolls = (Echoes.Tools())

  window.roll:SetPoint("TOPLEFT", 8, -y - 1)
  window.ask:SetPoint("TOPLEFT", 180, -y - 1)
  window.roll:Words(BN.Speak("Roll again (%d left)", rolls))
  window.roll:Usable(rolls > 0 and not Echoes.OrbOffer())

  -- none of them is a good one: then there's no card that could light up
  UI.Show(window.advice, wants and not best)

  if wants and not best then
    window.advice:SetText(advice)
    window.advice:SetPoint("TOPLEFT", 8, -y - 29)
    y = y + window.advice:GetHeight() + 6
  end

  return y + 30
end

-- what you have, and what goes well with it
local function Calm(build)
  local mine = Echoes.Mine()
  local level = UnitLevel("player")
  local y

  window.none:SetText(level < 80 and "The next three cards come with your next level. Then I tell you about each of them." or
    "The next choice comes when you forget an Echo with an Orb of Lost Memories: Swap in By the Tomes, or Ebonhold's own window. Then I tell you about each card.")
  y = 2 + window.none:GetHeight() + 9

  local count = #build.echoes
  local shown = min(count, NAMES)

  UI.Show(window.have, count > 0)
  window.have:SetText(count > shown and BN.Speak("The last %d that you've taken", shown) or "What you've taken")
  window.have:SetPoint("TOPLEFT", 8, -y)
  y = count > 0 and y + 18 or y

  -- the newest first
  for index, tile in ipairs(window.tiles) do
    local wish = index <= shown and build.echoes[count + 1 - index]
    local echo = wish and Echoes.Echo(wish.g)
    local one = echo and mine[wish.g]
    local quality = one and one.best or echo and echo.best

    Seat(tile, index, y)
    Set(tile, echo and (echo.ids[quality] or echo.ids[echo.best]), echo and echo.name, wish and wish.n > 1 and wish.n or nil, nil, quality)
  end

  y = y + math.ceil(shown / 2) * HIGH

  UI.Show(window.more, count > shown)
  window.more:SetText(BN.Speak("and %d more", count - shown))
  window.more:SetPoint("TOPLEFT", 8, -y - 2)
  y = y + (count > shown and 17 or 0) + (count > 0 and 8 or 0)

  local list = MyOwn.Next(NEXT)

  UI.Show(window.look, list[1])
  window.look:SetText(count > 0 and "Look out for these, they go well with it" or "What most people of your class take")
  window.look:SetPoint("TOPLEFT", 8, -y)

  for index, tile in ipairs(window.next) do
    local one = list[index]

    Seat(tile, index, y + 18)
    Set(tile, one and one.echo.ids[one.echo.best], one and one.echo.name, one and one.have > 0 and one.have or nil, one and one.why, one and one.echo.best)
  end

  return y + (list[1] and 18 + math.ceil(min(#list, NEXT) / 2) * HIGH + 6 or 0)
end

local calmAt, calmHigh, calmKey = 0, 0, nil

local function Refresh()
  local on, cards = MyOwn.On(), Echoes.Choice()

  -- it comes up by itself with every choice
  if on and cards and BN.opt.pickerwin and not hidden and seen ~= cards then
    seen = cards

    if not window then
      Build()
    end

    window.came = window.came or not window:IsShown()
    window:Show()
  elseif not cards and window and window.came then
    -- and goes again when it has come by itself
    window.came, seen, hidden = nil, nil, nil
    window:Hide()
  elseif not cards then
    hidden = nil
  end

  if window and not on then
    window:Hide()
  end

  if not MyOwn.Shown() then
    return
  end

  local build = MyOwn.Build()
  local _, all = Echoes.Mine()
  local auto, rival = BN.Setting("autoAcceptLoadoutEchoes"), BN.Rival("echoes")
  local y = HEAD

  BN.Verbatim(window.name, build.name)
  window.sum:SetText(BN.Plural(all, "Echo", "Echoes"))

  UI.Show(window.other, auto or rival)

  if auto or rival then
    window.other.text:SetText(UI.EMBER .. BN.Tongue(auto and "Ebonhold's own auto accept is on, so it takes the Echoes of your loadout before you can choose." or
      "Another addon takes Echoes by itself. Switch that off there, or it chooses before you can.") .. "|r")
    UI.Show(window.other.off, auto)
    window.other:SetPoint("TOPLEFT", 0, -y)
    y = y + max(24, window.other.text:GetHeight() + 6)
    window.other:SetHeight(24)
  end

  UI.Show(window.table, cards)
  UI.Show(window.calm, not cards)

  if cards then
    window.table:SetPoint("TOPLEFT", 0, -y)

    local high = Cards(MyOwn.Table(cards))

    window.table:SetHeight(high)
    y = y + high
  else
    window.calm:SetPoint("TOPLEFT", 0, -y)

    -- working out what goes well with it isn't needed twice a second
    local key = #build.echoes .. ":" .. all .. ":" .. UnitLevel("player")

    if key ~= calmKey or GetTime() - calmAt > 5 then
      calmKey, calmAt = key, GetTime()
      calmHigh = Calm(build)
      window.calm:SetHeight(calmHigh)
    end

    y = y + calmHigh
  end

  window.foot:SetPoint("TOPLEFT", 0, -y)
  window:SetHeight(y + 50)
end

-- /bull own, and the buttons for it
function MyOwn.Open(on)
  if on == nil then
    on = not MyOwn.Shown()
  end

  if on and not MyOwn.On() then
    MyOwn.Ask()
    return
  elseif on and not window then
    Build()
  end

  if window then
    hidden, window.came, calmKey = not on or nil, nil, nil
    UI.Show(window, on)
  end

  BN.Changed()
end

BN.Start(function()
  GameTooltip:HookScript("OnTooltipCleared", function() written = nil end)
  BN.View(Refresh)
  BN.Every(0.1, Extend)
  BN.Every(0.5, function()
    if MyOwn.Shown() or MyOwn.On() and Echoes.Choice() then
      BN.Changed()
    end
  end)
end)
