-- The page Cowsino: four tables behind four tabs, your chips at the top, and at the bottom the clock that says when the next dungeon lets you in.

local _, BN = ...

local UI, Casino = BN.UI, BN.Casino

local WIDE, HIGH = 732, 462
local TOP, FOOT = 38, 32                -- the row with the tabs, and the one with the clock
local GAMES = { { "roulette", "Roulette", 104 }, { "blackjack", "Blackjack", 104 }, { "slots", "Slots", 84 }, { "poker", "Poker", 134 } }

local frames = {}                       -- a game -> its frame
local tabs, chips, most, clock, news, go, help
local at                                -- the game that's open

local function View(name)
  return Casino.Views[name]
end

local function Go(name)
  if at and at ~= name and View(at).leave then
    View(at).leave()
  end

  at, BN.opt.casinotab = name, name

  if View(name).show then
    BN.Safe(View(name).show)
  end

  BN.Changed()
end

function Casino.Tab()
  return at
end

-- the words of a tab: the one for poker says when somebody waits for you
local function Words(name, words)
  local view = name == "poker" and at ~= "poker" and BN.Poker.View()

  return view and (view.turn and view.turn == view.me and "Poker: your turn" or "Poker: you sit") or words
end

local function Clock()
  local count, all, wait = Casino.Clock()

  if not count and not wait then
    return UnitLevel("player") < 80 and "At level 80 there are ten dungeons an hour. When you've done them, this counts down to the next one." or "All dungeons of this hour are free"
  elseif wait then
    return BN.Speak("The next dungeon is free in %s", BN.Clock(wait))
  end

  return BN.Speak("Dungeons this hour: %d of %d. The next one is free now.", count or 0, all or 10)
end

local function Build(frame)
  tabs = UI.Choice(frame, 0, 0, GAMES, function() return at end, Go, 26, true)
  chips = UI.Line(frame, "GameFontNormalLarge", WIDE - 214, -1, 184, "RIGHT")
  UI.Chip(frame, WIDE - 26, 0, 24)
  most = CreateFrame("Frame", nil, frame)
  most:SetPoint("TOPLEFT", WIDE - 170, 0)
  most:SetWidth(170)
  most:SetHeight(26)
  most:EnableMouse(true)
  UI.Tip(most, function() return BN.Plural(Casino.Chips(), "chip") end, function()
    return BN.Speak("The most that you ever had: %s. You get more for every dungeon and every raid that you finish, and each day for your first visit. They're only for this page: nobody can buy, sell or trade "
      .. "them, and they have nothing to do with gold.", BN.Number(Casino.Peak()))
  end)

  for _, game in ipairs(GAMES) do
    local name = game[1]
    local body = CreateFrame("Frame", nil, frame)

    body:SetPoint("TOPLEFT", 0, -TOP)
    body:SetWidth(WIDE)
    body:SetHeight(HIGH - TOP - FOOT - 6)
    body:Hide()
    frames[name] = body

    if not BN.Safe(View(name).build, body) then
      body.failed = true
    end
  end

  local foot = UI.Box(frame, 0, FOOT - HIGH, WIDE, FOOT, 0.72, 0.22)

  clock = UI.Line(foot, "GameFontHighlight", 12, -9, 560)
  news = UI.Line(foot, "GameFontHighlight", 12, -9, 560)
  news:SetTextColor(0.56, 0.86, 0.6)
  go = UI.Button(foot, "To the dungeons", WIDE - 142, -4, 136, Casino.Leave, "plain", 24)
  UI.Tip(go, "To the dungeons", "Closes this page. Moovelong goes on by itself, and without it the dungeon finder opens.")
  help = UI.Button(foot, "", WIDE - 350, -4, 200, Casino.Help, "main", 24)
  UI.Tip(help, "Chips from the house", "Whoever has lost everything gets some new ones, every ten minutes.")
  frame:SetScript("OnHide", function()
    if at and View(at).leave then
      View(at).leave()
    end
  end)
end

local function Foot()
  local says, broke = Casino.News(), Casino.Broke()

  -- at a table, or with chips on one, nobody is broke yet
  if broke and (View("poker").busy() or View("slots").busy() or View("roulette").busy() or View("blackjack").busy()) then
    broke = nil
  end

  clock:SetText(says and "" or Clock())
  news:SetText(says or "")
  UI.Show(help, broke)

  if broke then
    help:Words(broke > 0 and BN.Speak("Chips from the house in %s", BN.Clock(broke)) or "Chips from the house")
    help:Usable(broke <= 0)
  end

  for _, label in ipairs({ clock, news }) do
    label:SetWidth(broke and 360 or 570)
  end

  chips:SetText(BN.Number(Casino.Chips()))
end

local function Refresh()
  tabs:Refresh()

  for index, game in ipairs(GAMES) do
    tabs.buttons[index]:Words(Words(game[1], game[2]))
    UI.Show(frames[game[1]], game[1] == at)
  end

  View(at).refresh()
  Foot()
end

BN.Page({ name = "casino", title = "Cowsino", plain = "free chips, no gold", moo = 17, hat = "casino", big = { WIDE + 28, HIGH + 58 },
  tip = "Roulette, blackjack, slots and poker for the time in which no dungeon lets you in. You play for free chips that nobody can buy or trade.",
  build = Build, refresh = Refresh,
  show = function(more)
    Casino.Visit()
    Go(View(more or "") and more or at or View(BN.opt.casinotab or "") and BN.opt.casinotab or "roulette")
  end,
  running = function() return BN.Poker.Where() ~= nil end,
  parts = function()
    local parts = at and View(at).parts and View(at).parts() or {}

    parts.tabs, parts.count, parts.clock, parts.tab = tabs and tabs.buttons, most, go, at
    for index, game in ipairs(GAMES) do
      parts["tab" .. game[1]] = tabs and tabs.buttons[index]
    end

    return parts
  end })

BN.Start(function()
  -- the clock ticks
  BN.Every(1, function()
    if BN.PageOpen("casino") and at then
      BN.Safe(Foot)
    end
  end)
end)
