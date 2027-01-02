-- Your tab with Moophisto: what you owe him, how much of a Moogenerate that makes you, and two ways to change it: ask him for more, or pay some of it back. Next to it are those who owe him the most. On
-- Moophisto's own side there are those who ask him instead.

local _, BN = ...

local UI, Casino, Tokens = BN.UI, BN.Casino, BN.Tokens
local max, min = math.max, math.min

local LEFT, RIGHT, HIGH = 398, 322, 470
local part = {}
local plea, own = "", 5000              -- what one says to him, and how many he gives by himself
local gift = ""

local function When(seconds)
  return seconds < 3600 and BN.Speak("%d min ago", max(1, seconds / 60)) or seconds < 86400 and BN.Speak("%d h ago", seconds / 3600) or BN.Speak("%d days ago", seconds / 86400)
end

-- Everybody's side

local function Yours(frame)
  local box = UI.Box(frame, 0, 0, LEFT, HIGH, 1, 0.4)

  part.yours = box
  part.moo = UI.Doll(box, LEFT - 62, -146, 76)
  part.moo:Letters(BN.Wardrobe.Write(BN.Wardrobe.Named({ race = "Tauren", skin = 4, top = "Cow tabard", hat = "Crown" })))
  UI.Line(box, "GameFontNormalLarge", 16, -14, 250):SetText("Your tab with Moophisto")
  -- only he gets to see this one, until his key is in
  part.me = UI.Button(box, "I'm Moophisto", LEFT - 122, -12, 112, function() BN.Bell.Open("key") end, "main", 22)
  part.debt = UI.Line(box, "GameFontNormalLarge", 16, -40, 270)
  part.level = UI.Line(box, "GameFontNormal", 16, -66, 270)
  part.bar = UI.Bar(box, 16, -87, 250, 8)
  MooSkin.Fill(part.bar.full, "gold")
  part.next = UI.Line(box, "GameFontHighlightSmall", 16, -104, 270)
  MooSkin.Ink(part.next, "soft")
  part.what = UI.Label(box, "GameFontHighlightSmall", 16, -124, 262)
  MooSkin.Ink(part.what, "soft")
  part.what:SetText("It's only a number and has nothing to do with gold. Every 15,000 make you a level more of a Moogenerate, and everybody here sees that.")

  UI.Line(box, "GameFontNormal", 16, -182, 350):SetText("Ask him for cowpies")
  part.plea = UI.Input(box, 18, -202, LEFT - 38, Tokens.PLEA, "Something nice for Moophisto", function(text) plea = text end)
  part.asks = {}

  for index, amount in ipairs(Tokens.AMOUNTS) do
    part.asks[index] = UI.Button(box, "", 16 + (index - 1) * 124, -232, 118, function()
      if Tokens.Ask(amount, plea) then
        part.plea:Write("")
        plea = ""
      end
    end, "plain", 28)
  end

  part.state = UI.Label(box, "GameFontHighlightSmall", 16, -268, 270)
  part.cancel = UI.Button(box, "Never mind", 292, -266, 92, Tokens.Cancel, "quiet", 22)

  part.paying = UI.Line(box, "GameFontNormal", 16, -326, 350)
  part.paying:SetText("Pay some of it back")
  part.pays = {}

  for index, amount in ipairs({ 1000, 5000, false }) do
    part.pays[index] = UI.Button(box, "", 16 + (index - 1) * 124, -346, 118, function() Tokens.Pay(amount or nil) end, "plain", 28)
    part.pays[index].amount = amount
  end

  local note = UI.Label(box, "GameFontHighlightSmall", 16, -386, LEFT - 32)

  part.note = note
  MooSkin.Ink(note, "soft")
  note:SetText("More cowpies come only from Moophisto himself, and from the dungeons and raids that you finish. When you've paid everything back, you're no Moogenerate any more.")
end

-- his

local function His(frame)
  local box = UI.Box(frame, 0, 0, LEFT, HIGH, 1, 0.4)

  part.his = box
  UI.Line(box, "GameFontNormalLarge", 16, -14, 360):SetText("Who wants cowpies?")
  part.list = UI.List(box, 10, -40, LEFT - 20, 5, 58, function(row)
    row.name = UI.Line(row, "GameFontNormal", 8, -6, 190)
    row.more = UI.Line(row, "GameFontHighlightSmall", 8, -22, 220)
    MooSkin.Ink(row.more, "soft")
    row.plea = UI.Line(row, "GameFontHighlightSmall", 8, -37, 220)
    MooSkin.Ink(row.plea, "soft")
    row.give = UI.Button(row, "", 236, -6, 116, function() Tokens.Give(row.item.name, row.item.amount) end, "plain", 24)
    row.less = UI.Button(row, "1,000", 236, -32, 56, function() Tokens.Give(row.item.name, 1000) end, "quiet", 20)
    row.no = UI.Button(row, "No", 296, -32, 56, function() Tokens.Give(row.item.name, 0) end, "quiet", 20)
  end, function(row, item)
    local title = Tokens.Title(Tokens.Level(item.debt))

    BN.Verbatim(row.name, item.name)
    row.more:SetText(BN.Speak("Has %s, owes %s", BN.Number(item.tokens), BN.Number(item.debt)) .. (title and ". " .. BN.Tongue(title) or ""))

    if item.plea ~= "" then
      BN.Verbatim(row.plea, "\"" .. item.plea .. "\"")
    else
      row.plea:SetText(When(time() - item.at))
    end

    row.give:Words(BN.Speak("Grant %s", BN.Number(item.amount)))
  end)
  part.none = UI.Label(box, "GameFontHighlight", 40, -150, LEFT - 80, "CENTER")
  MooSkin.Ink(part.none, "soft")
  part.none:SetText("Nobody asks for anything right now. Whoever does shows up here, and you get a small note.")
  part.all = UI.Button(box, "Grant all of them", 10, -340, 150, function()
    for _, one in ipairs(Tokens.Asks()) do
      Tokens.Give(one.name, one.amount)
    end
  end, "plain", 24)
  part.busy = UI.Line(box, "GameFontHighlightSmall", 172, -346, 210)

  UI.Line(box, "GameFontNormal", 16, -376, 360):SetText("On the house, for everybody")
  part.gift = UI.Input(box, 18, -396, 190, 80, "A few words to it", function(text) gift = text end)
  part.gifts = UI.Drop(box, 216, -394, 76, { { 1000, "1,000" }, { 5000, "5,000" }, { 15000, "15,000" } }, function() return own end, function(value) own = value end, 24)
  part.send = UI.Button(box, "Give", 298, -394, 84, function()
    UI.Ask("Cowpies for everybody?", BN.Speak("Everybody with this addon gets %s, also those who come online in the next seven days. This one doesn't go on their tab.", BN.Tongue(BN.Plural(own, "cowpie"))), "Give them", function()
      BN.Bell.Gift(own, gift)
      part.gift:Write("")
      gift = ""
    end)
  end, "plain", 24)
  part.self = UI.Button(box, "Some for myself", 10, -430, 150, function()
    Casino.Mint(own)
    Casino.Sound("LOOTWINDOWCOINSOUND")
    BN.Changed()
  end, "quiet", 24)
  UI.Tip(part.self, "Some for myself", "You're the bank. As many as you've picked above.")
end

local function Build(frame)
  Yours(frame)
  His(frame)

  local box = UI.Box(frame, LEFT + 12, 0, RIGHT, HIGH, 1, 0.4)

  UI.Line(box, "GameFontNormalLarge", 14, -14, 290):SetText("The biggest Moogenerates")
  part.board = UI.List(box, 8, -42, RIGHT - 16, 11, 34, function(row)
    row.place = UI.Line(row, "GameFontNormal", 4, -10, 22, "RIGHT")
    row.name = UI.Line(row, "GameFontNormal", 34, -4, 158)
    row.title = UI.Line(row, "GameFontHighlightSmall", 34, -19, 158)
    MooSkin.Ink(row.title, "soft")
    row.debt = UI.Line(row, "GameFontHighlight", 194, -10, 88, "RIGHT")
  end, function(row, item)
    MooSkin.Ink(row.place, "faint"):SetText(tostring(item.place))
    BN.Verbatim(row.name, item.name)
    MooSkin.Ink(row.name, item.me and "goldink" or "ink")
    row.title:SetText(item.title and BN.Speak("%d: %s", item.level, BN.Tongue(item.title)) or "Not yet one of them")
    row.debt:SetText(BN.Number(item.debt))
  end)
  part.empty = UI.Label(box, "GameFontHighlight", 30, -150, RIGHT - 60, "CENTER")
  MooSkin.Ink(part.empty, "soft")
  part.empty:SetText("Nobody owes him anything. That can't stay like this.")
  part.foot = UI.Label(box, "GameFontHighlightSmall", 14, -424, RIGHT - 28)
  MooSkin.Ink(part.foot, "soft")
  part.foot:SetText("Everybody that you've heard of in the last three weeks.")
end

local function Refresh()
  local his = Tokens.CanGive()

  UI.Show(part.yours, not his)
  UI.Show(part.his, his)

  if his then
    local list = Tokens.Asks()
    local busy = Tokens.Busy()

    part.list:Set(list)
    UI.Show(part.none, not list[1])
    UI.Show(part.all, list[2])
    part.busy:SetText(busy > 0 and BN.Speak("Putting your seal on %d", busy) or "")
    part.gifts:Refresh()
  else
    local debt, level = Tokens.Debt(), Tokens.Level()
    local waits, chips = Tokens.Waiting(), Casino.Chips()

    UI.Show(part.me, BN.Bell.Open and BN.Bell.Home())
    part.debt:SetText(debt > 0 and BN.Speak("You owe him %s", BN.Tongue(BN.Plural(debt, "cowpie"))) or "You owe him nothing")
    MooSkin.Ink(part.debt, debt > 0 and "warn" or "ink")
    part.level:SetText(level > 0 and BN.Speak("Moogenerate level %d: %s", level, BN.Tongue(Tokens.Title(level))) or "No Moogenerate yet")
    part.bar:Set(debt % Tokens.STEP / Tokens.STEP)
    part.next:SetText(BN.Speak("%s more until level %d: %s", BN.Number(Tokens.STEP - debt % Tokens.STEP), level + 1, BN.Tongue(Tokens.Title(level + 1))))

    for index, amount in ipairs(Tokens.AMOUNTS) do
      part.asks[index]:Words(BN.Plural(amount, "cowpie"))
      part.asks[index]:Usable(not waits)
      part.asks[index]:Look(index == 2 and not waits and Casino.Broke() and "main" or "plain")
    end

    part.state:SetText(waits and BN.Speak("You've asked for %s. When Moophisto is online, he sees it and decides.", BN.Tongue(BN.Plural(waits.amount, "cowpie"))) or "He sees who asks, what you write to it, and how deep you're in already.")
    MooSkin.Ink(part.state, waits and "goldink" or "soft")
    UI.Show(part.cancel, waits)

    -- without a debt there's nothing to pay
    UI.Show(part.paying, debt > 0)
    part.note:SetPoint("TOPLEFT", 16, debt > 0 and -386 or -326)

    for _, button in ipairs(part.pays) do
      UI.Show(button, debt > 0)
      button:Words(button.amount and BN.Plural(button.amount, "cowpie") or min(debt, chips) > 0 and BN.Speak("All I can: %s", BN.Number(min(debt, chips))) or "All I can")
      button:Usable(debt > 0 and chips >= (button.amount and min(button.amount, debt) or 1))
    end

    part.moo:Feel(debt == 0 and "bad" or level >= 3 and "win" or "good")
  end

  local board = Tokens.Board()

  for index, one in ipairs(board) do
    one.place = index
  end

  part.board:Set(board)
  UI.Show(part.empty, not board[1])
end

Casino.Views = Casino.Views or {}
Casino.Views.tab = { build = Build, refresh = Refresh, busy = function() return false end, show = Tokens.Here,
  parts = function() return { ask = part.asks and part.asks[2], pay = part.pays and part.pays[1]:IsShown() and part.pays[1] or nil, board = part.board, requests = part.list } end, all = part }
