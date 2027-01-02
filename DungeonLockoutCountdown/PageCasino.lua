-- The page Cowsino For Moogenerates. At the top your cowpies and the big clock that counts down until the next dungeon lets you in, below it the floor, the five games, the wardrobe and your tab with
-- Moophisto behind tabs of their own, and at the right side what everybody says.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Guests, Tokens = BN.UI, BN.Casino, BN.Guests, BN.Tokens
local max, min = math.max, math.min

local WIDE, HIGH = 960, 566
local HEAD, TABS = 54, 32               -- the head with the clock, and the tabs
local VIEW, GAME = 732, 386             -- what's below them, and how high a game is
local TALK, GAP = 218, 10              -- the chat, and the room beside it
local FOLDED = 28                       -- how wide it is while it's folded
local TABLES = { { "floor", "The floor", 84 }, { "roulette", "Roulette", 84 }, { "blackjack", "Blackjack", 86 }, { "craps", "Craps", 62 }, { "slots", "Slots", 62 }, { "poker", "Poker", 126 }, { "shop", "Shop", 62 }, { "wardrobe", "Wardrobe", 90 }, { "riches", "Leaderboard", 104 }, { "tab", "Moophisto's tab", 124 } }
local PLACE = { tab = "desk", riches = "podium" }          -- where that is on the floor, when it isn't called the same
local ROWS = { roulette = true, blackjack = true, craps = true, slots = true, poker = true }      -- below these there's the row with everybody at the table
local SHARED = { roulette = true, blackjack = true, craps = true }        -- here several players can share a table, see Tables.lua
local DIGIT, TALL = 25, 34              -- a number of the clock

local frames = {}                       -- a table -> its frame
local tabs, purse, owes, clock, news, go, ask
local at                                -- what's open

local function View(name)
  return Casino.Views[name]
end

local function Go(name)
  if at and at ~= name and View(at).leave then
    View(at).leave()
  end

  at, BN.opt.cowstab = name, name

  if View(name).show then
    BN.Safe(View(name).show)
  end

  if SHARED[name] or name == "floor" then
    BN.Tables.Ask()
  end

  Casino.At(name)
  Casino.Stand(PLACE[name] or name)
  BN.Changed()
end

Casino.Go = Go

function Casino.Tab()
  return at
end

-- the words of a tab: the one for poker says when somebody waits for you, and Moophisto's own how many ask him
local function Words(name, words)
  local view = name == "poker" and at ~= "poker" and BN.Poker.View()

  if view then
    return view.turn and view.turn == view.me and "Poker: your turn" or "Poker: you sit"
  elseif SHARED[name] then
    local where, game = BN.Tables.Where()
    local count = #BN.Tables.List(name)

    -- green is where you sit. Otherwise how many tables of others there are.
    return where and game == name and name ~= at and UI.GREEN .. BN.Tongue(words) .. "|r" or not where and count > 0 and BN.Speak("%s (%d)", BN.Tongue(words), count) or words
  elseif name == "tab" then
    local count = Tokens.CanGive() and #Tokens.Asks() or 0

    return count > 0 and BN.Speak("%s (%d)", BN.Tongue(words), count) or words
  end

  return words
end

local function Head()
  local count, all, wait = Casino.Clock()
  local debt, level = Tokens.Debt(), Tokens.Level()
  local tokens = Casino.Chips()

  purse:SetText(BN.Number(tokens))

  if Tokens.CanGive() then
    owes:SetText("The owner of this place")
  else
    owes:SetText(level > 0 and BN.Speak("Moogenerate %d: %s", level, BN.Tongue(Tokens.Title(level))) or debt > 0 and BN.Speak("You owe him %s", BN.Tongue(BN.Plural(debt, "cowpie"))) or "No debts at all")
  end


  if wait then
    clock.time:Set(wait, 1, 0.42, 0.22)
    clock.line:SetText("Until the next dungeon lets you in")
  else
    clock.time:Set(0, 0.35, 1, 0.5)
    clock.line:SetText(UnitLevel("player") < 80 and "Counts from level 80 on" or BN.Speak("%d left", max(0, (all or 10) - (count or 0))))
  end

  local says = Casino.News()

  news:SetText(says or "")
  UI.Show(owes, not says)
  ask:Look(Casino.Broke() and at ~= "tab" and "main" or "plain")
end

local function Build(frame)
  local head = CreateFrame("Frame", nil, frame)

  head:SetPoint("TOPLEFT")
  head:SetWidth(WIDE)
  head:SetHeight(HEAD - 6)
  UI.Art(head, "Cowpie", 2, -5, 38, 38)
  purse = UI.Line(head, "GameFontNormalLarge", 50, -6, 190)
  owes = UI.Line(head, "GameFontHighlightSmall", 50, -27, 230)
  news = UI.Line(head, "GameFontHighlightSmall", 50, -27, 300)
  MooSkin.Ink(owes, "soft")
  MooSkin.Ink(news, "good")

  local own = CreateFrame("Frame", nil, head)

  own:SetPoint("TOPLEFT", 6, 0)
  own:SetWidth(240)
  own:SetHeight(HEAD - 6)
  own:EnableMouse(true)
  frame.own = own
  UI.Tip(own, function() return BN.Plural(Casino.Chips(), "cowpie") end, function()
    return BN.Speak("The most that you ever had: %s. Finished dungeons and raids bring you more, and for everything else there's Moophisto. They're only for this page: nobody can buy, sell or trade them, and they have "
      .. "nothing to do with gold.", BN.Number(Casino.Peak()))
  end)

  -- the clock, right in the middle
  local night = MooSkin.Night(CreateFrame("Frame", nil, head))

  night:SetAllPoints()
  clock = UI.Box(night, 302, -2, 356, HEAD - 12, 1, 0.3)
  MooSkin.Fill(clock.back, "sunk")

  local title = UI.Line(clock, "GameFontNormal", 12, -7, 208)

  title:SetText("Dungeon Lockout Countdown")
  clock.line = UI.Line(clock, "GameFontHighlightSmall", 12, -24, 208)
  MooSkin.Ink(clock.line, "soft")
  clock.time = UI.Clocks(clock, 230, -4, DIGIT, TALL)
  clock:EnableMouse(true)
  clock:SetScript("OnMouseUp", function() BN.Countdown.Switch() end)
  UI.Tip(clock, "Dungeon Lockout Countdown", "At level 80 there are ten dungeons an hour for your whole account. When they're done, this counts down until the next one lets you in, and a small note tells you. A click puts it on your screen, too, and another one takes it away again.")

  ask = UI.Button(head, "Ask Moophisto", WIDE - 280, -10, 136, function() Go("tab") end, "plain", 26)
  UI.Tip(ask, "Ask Moophisto", "Only he can give you more cowpies. It goes on your tab with him, and that's how one becomes a Moogenerate.")
  go = UI.Button(head, "To the dungeons", WIDE - 140, -10, 140, Casino.Leave, "plain", 26)
  UI.Tip(go, "To the dungeons", "Closes this page. Moovelong goes on by itself, and without it the dungeon finder opens.")

  tabs = UI.Choice(frame, 0, -HEAD, TABLES, function() return at end, Go, 26, true)

  for _, one in ipairs(TABLES) do
    local name = one[1]
    local body = CreateFrame("Frame", nil, frame)

    body:SetPoint("TOPLEFT", 0, -HEAD - TABS)
    body:SetWidth(VIEW)
    body:SetHeight(ROWS[name] and GAME or HIGH - HEAD - TABS)
    body:Hide()
    frames[name] = body

    if not BN.Safe(View(name).build, body) then
      body.failed = true
    end

    if SHARED[name] then
      Casino.Bar(body, name, -GAME + 32, VIEW)
    end

    if ROWS[name] then
      Casino.Row(body, name, 0, -GAME - 6, VIEW)
    end
  end

  Casino.Talk(frame, WIDE, -HEAD - TABS, TALK, HIGH - HEAD - TABS, FOLDED)
  frame:SetScript("OnShow", Guests.Enter)
  frame:SetScript("OnHide", function()
    if at and View(at).leave then
      View(at).leave()
    end

    Guests.Leave()
  end)

  if frame:IsVisible() then
    Guests.Enter()
  end
end

-- While the chat is folded, the game gets its room: the floor is wider, a table is larger, and everything else stands in the middle. The row of figures is only there when somebody else is.
local function Room()
  local wide = WIDE - GAP - (Casino.Folded() and FOLDED or TALK)
  local alone = Guests.Count() == 0
  local body, scale = frames[at], 1

  if View(at).wide then
    View(at).wide(wide)
  else
    scale = ROWS[at] and alone and min(wide / VIEW, (HIGH - HEAD - TABS) / GAME) or 1
    body:SetScale(scale)
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", max(0, (wide / scale - VIEW) / 2), (-HEAD - TABS) / scale)
  end

  if ROWS[at] then
    UI.Show(Casino.Rows()[at], not alone)
  end
end

local function Refresh()
  tabs:Refresh()

  for index, one in ipairs(TABLES) do
    tabs.buttons[index]:Words(Words(one[1], one[2]))
    UI.Show(frames[one[1]], one[1] == at)
  end

  Casino.TalkRefresh()
  Room()
  View(at).refresh()

  if SHARED[at] then
    Casino.BarRefresh(at)
  end

  if ROWS[at] then
    Casino.RowRefresh(at)
  end

  Head()
end

BN.Page({ name = "casino", title = "Cowsino For Moogenerates", short = "Cowsino", rest = "For Moogenerates", plain = "a time killer", moo = 17, hat = "casino", big = { WIDE + 28, HIGH + 58 },
  tip = "The time killer until the next dungeon lets you in: walk around with everybody else and play roulette, blackjack, craps, slots and poker, for cowpies that nobody can buy or trade.",
  build = Build, refresh = Refresh,
  at = function() return at end,
  show = function(more)
    Casino.Visit()
    Go(View(more or "") and more or at or View(BN.opt.cowstab or "") and BN.opt.cowstab or "floor")
  end,
  running = function() return BN.Poker.Where() ~= nil or BN.Tables.Where() ~= nil end,
  parts = function()
    local parts = at and View(at).parts and View(at).parts() or {}
    local talk = Casino.TalkParts()

    parts.tabs, parts.count, parts.clock, parts.go, parts.asking, parts.tab, parts.talk, parts.say = tabs and tabs.buttons, purse and purse:GetParent(), clock, go, ask, at, talk.shown or talk.box, talk.shown or talk.input

    parts.bar = SHARED[at] and Casino.BarParts(at) or nil
    parts.timer = BN.Countdown.Shown() and BN.Countdown.Frame() or nil

    for index, one in ipairs(TABLES) do
      parts["tab" .. one[1]] = tabs and tabs.buttons[index]
    end

    return parts
  end })

BN.Start(function()
  -- the clock ticks
  BN.Every(0.5, function()
    if BN.PageOpen("casino") and at then
      BN.Safe(Head)
    end
  end)
end)
