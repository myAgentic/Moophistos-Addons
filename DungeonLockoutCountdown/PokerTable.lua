-- The poker tables of the Cowsino. Whoever opens one deals: his addon shuffles, asks everybody in turn, and tells them how it stands. Cows fill the empty seats, and other players with this addon can take
-- their places. All of that travels as whispers that nobody sees, and only the question who has a table open goes through the hidden channel.
--
-- Whoever deals could look at the cards, and nothing that an addon does can change that. What can be ruled out is that he chooses them or swaps some. Before a hand the dealer thinks of a number and tells everybody
-- its fingerprint. Then everybody else throws in a number, too, and all of them together shuffle the deck. After the hand the dealer says all numbers, and each addon looks whether the fingerprint belongs to
-- his, whether its own number is in there, and whether these were the cards that it has seen.
--
-- From a guest:   sit;<version>;<chips>    a;<hand>;<f, c or r>;<amount>    more;<chips>    n?    hi    bye    f;<what his figure looks like>    r;<hand>;<his number>
-- From the host:  ok;<seat, or 0 when there's one after this hand>    no;<why>    n;<number>;<six names>    t;<how it stands, see Pack>    m;<hand>;<fingerprint>    c;<hand>;<two cards>    d;<hand>;<number>;<name>,<number>/...
--                 l;<blind>;<free seats>;<players>    x;<why>;<chips>    f;<name>,<what the figure looks like>/<name>,...
-- In the hidden channel:   pkq;?    who has a table?     pk;<blind>;<free seats>;<players>;?    I have one, or none any more when the blind is 0

local _, BN = ...

local Cards, Casino, Channel, Poker, Seal, Wardrobe = BN.Cards, BN.Casino, BN.Channel, BN.Poker, BN.Seal, BN.Wardrobe
local floor, max, min, random = math.floor, math.max, math.min, math.random
local concat, format, gmatch, gsub, lower, match, sub = table.concat, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local PREFIX, VERSION = "BNCowsino", "2"
local SEATS = Poker.SEATS
local STACK, LEAST = 50, 10             -- so many big blinds does one bring along, and at least so many
local TURN, LAG, MISSED = 25, 2, 3      -- seconds for a move, a bit more for those who are far away, and after so many that nobody has made one is out
local STEP, OVER, LONG = 1, 3.5, 6.5    -- seconds until the next cards come, and that one sees how a hand went: when all have given up, and with open cards
local QUICK, SLOW = 0.7, 1.7            -- how long a cow thinks
local BROKE = 30                        -- seconds for somebody without chips to take new ones
local BEAT, DEAD = 15, 50               -- a line comes at least so often, and after so long without one nobody is there any more
local ANSWER = 7                        -- seconds until a table has to say something
local ASK, WAIT, OLD = 40, 8, 240       -- seconds between two questions for tables, for the answers, and until a table is taken off the list
local PACE, BURST = 0.1, 3              -- so often do lines go out, and so many at once
local FAIR = 40                         -- lines that a table takes from one player in ten seconds
local MIX = 3                           -- seconds for everybody's number before a hand begins without it
local COWS = 4                          -- so many of them at most
local AD = { world = 180, guild = 60 }  -- seconds until the same chat gets the next line

Poker.BLINDS = { 10, 50, 200, 1000 }

local host                              -- your own table: { game, open, cows, at, turnAt, nextAt, serial, queue, seen = { name -> when }, ... }
local guest                             -- your seat at somebody else's: { who, waits = until when, view, names, cards, start, heard }
local tables = {}                       -- the open ones: name -> { blind, free, players, at }
local askedAt = -999
local outbox = {}                       -- { name, text, key }
local wrote = {}                        -- small name -> when we've written to him, for the server's answer when he isn't there
local lines = {}                        -- name -> { since, count }
local sent = {}                         -- "world" or "guild" -> when the last line went there
local message                           -- { text, at }: what the page says

local Changed                           -- after each change at your own table

local function Tell(text)
  message = { text = text, at = GetTime() }
  BN.Changed()
end

-- what the page says about it for a while, or nil
function Poker.Says()
  return message and GetTime() - message.at < 14 and message.text or nil
end

-- key: a newer line takes the place of one with the same key that's still waiting
local function Whisper(name, text, key)
  for _, one in ipairs(outbox) do
    if key and one[3] == key and one[1] == name then
      one[2] = text
      return
    end
  end

  outbox[#outbox + 1] = { name, text, key }
end

local function Post()
  for _ = 1, BURST do
    local one = table.remove(outbox, 1)

    if not one then
      return
    end

    wrote[lower(one[1])] = GetTime()
    SendAddonMessage(PREFIX, one[2], "WHISPER", one[1])
  end
end

-- How a game stands, as one line, and back

local KINDS = { me = "+", player = "+", cow = "*" }

local function Names(game)
  local list = {}

  for index = 1, SEATS do
    local seat = game.seats[index]

    list[index] = seat and KINDS[seat.kind] .. seat.name or ""
  end

  return concat(list, ",")
end

-- <number of the names>;<hand>;<phase>;<button>;<turn>;<seconds>;<blind>;<pot>;<highest bet>;<least raise>;<board>;<six seats, each with chips,bet,what it did,in it,won,open cards>
local function Pack(game, serial, left)
  local list = {}

  for index = 1, SEATS do
    local seat = game.seats[index]

    list[index] = seat and format("%d,%d,%s,%s,%s,%s", seat.chips, seat.bet or 0, seat.did or "", seat.cards and (seat.folded and "0" or "1") or "", seat.won and tostring(seat.won) or "",
      game.shown and Poker.In(seat) and Cards.Codes(seat.cards) or "") or ""
  end

  return format("t;%d;%d;%d;%d;%d;%d;%d;%d;%d;%d;%s;%s", serial, game.hand, game.phase, game.button, game.turn or 0, left or 0, game.blind, game.pot, game.top, game.raise, Cards.Codes(game.board),
    concat(list, "/"))
end

local function Whole(text)
  local number = tonumber(text)

  return number and number >= 0 and number < 1e9 and floor(number) or nil
end

-- A game that one can only look at. Cards that nobody shows are an empty list. nil when something about the line is wrong.
local function Unpack(text, names)
  local head, board, seats = match(text, "^t;([%d;]+);(%w*);([^;]*)$")
  local n = {}

  for number in gmatch(head or "", "%d+") do
    n[#n + 1] = Whole(number)
  end

  if #n ~= 10 or n[3] > 5 or n[4] > SEATS or n[5] > SEATS or n[7] < 1 or #board > 10 then
    return nil
  end

  local view = Poker.New(n[7])
  local index, each = 0, {}

  view.serial, view.hand, view.phase, view.button, view.turn, view.left = n[1], n[2], n[3], n[4], n[5] > 0 and n[5] or nil, n[6]
  view.pot, view.top, view.raise, view.board = n[8], n[9], n[10], Cards.ReadAll(board)

  -- a name is only letters: nothing that the game would take for a picture or a link
  for name in gmatch(gsub(names, "[|%c]", "") .. ",", "([^,]*),") do
    each[#each + 1] = sub(name, 1, 25)
  end

  for one in gmatch(seats .. "/", "([^/]*)/") do
    index = index + 1

    local chips, bet, did, is, won, cards = match(one, "^(%d+),(%d+),(%a?),([01]?),(%d*),(%w*)$")
    local name = each[index] or ""

    if chips and index <= SEATS and name ~= "" then
      local seat = { name = sub(name, 2), kind = sub(name, 1, 1) == "*" and "cow" or "player", chips = Whole(chips) or 0, bet = Whole(bet) or 0, did = did ~= "" and did or nil, all = 0,
        folded = is == "0", won = won ~= "" and Whole(won) or nil }

      seat.cards = is ~= "" and Cards.ReadAll(cards) or nil
      seat.acted = seat.did and seat.did ~= "b" and seat.bet >= view.top or nil

      if seat.cards and #seat.cards == 2 then
        view.shown = true

        if #view.board >= 3 then
          seat.what = select(2, Cards.Best({ seat.cards[1], seat.cards[2], unpack(view.board) }))
        end
      end

      view.seats[index] = seat
    end
  end

  return view
end

-- The fingerprint of the dealer's number

local function Print(hand, number)
  return sub(Seal.Pack(Seal.Hash(hand .. ":" .. number)), 1, 20)
end

local function Number()
  local text = ""

  for _ = 1, 16 do
    text = text .. format("%x", random(0, 15))
  end

  return text
end

-- The deck that these numbers make. numbers: small name -> number. The order of the names is always the same, so there's nothing to choose either.
local function Shuffled(hand, number, numbers)
  local names = {}

  for name in pairs(numbers) do
    names[#names + 1] = name
  end

  table.sort(names)

  for index, name in ipairs(names) do
    names[index] = name .. "," .. numbers[name]
  end

  return Cards.From(hand .. ":" .. number .. ":" .. concat(names, "/"))
end

-- Do these belong together, and were it the cards that one has seen? view: the end of that hand, mine: { cards, sign, number }, what you had, the fingerprint and your own number, number: the dealer's. Returns
-- "yes", "no", or "late" when your number wasn't there in time, so that nothing is sure.
local function Honest(view, me, mine, number, list)
  local numbers = {}

  for name, one in gmatch(list, "([^,/]+),(%x+)") do
    numbers[lower(name)] = one
  end

  if not mine.sign then
    return "late"
  elseif Print(view.hand, number) ~= mine.sign then
    return "no"
  end

  local own = numbers[lower(BN.name)]

  if own and own ~= mine.number then
    return "no"
  end

  local deck = Shuffled(view.hand, number, numbers)

  -- they're taken from the end: one for each, another one for each, and then the board
  local count = view:Count(function(seat) return seat.cards end)
  local index = view.button

  for place = 1, count do
    local seat

    index, seat = view:After(index, function(one) return one.cards end)

    local cards = index == me and mine.cards or seat.cards

    if #cards == 2 and (cards[1] ~= deck[53 - place] or cards[2] ~= deck[53 - place - count]) then
      return "no"
    end
  end

  for place, card in ipairs(view.board) do
    if card ~= deck[53 - 2 * count - place] then
      return "no"
    end
  end

  return own and "yes" or "late"
end

-- Your own table

local function Seat(name)
  for index, seat in pairs(host and host.game.seats or {}) do
    if seat.kind == "player" and lower(seat.name) == lower(name) then
      return index, seat
    end
  end
end

local function Players()
  return host.game:Count(function(seat) return seat.kind == "player" end)
end

-- What you have in the pot of a hand that isn't over yet. Whoever gets up now, or logs out, has lost that.
local function Put(phase, seat, all)
  return phase >= 1 and phase <= 4 and seat.cards and all or 0
end

local function Mine()
  for index, seat in pairs(host.game.seats) do
    if seat.kind == "me" then
      return index, seat
    end
  end
end

-- how many more players can sit down: every cow gets up for one
local function Free()
  return host.open and SEATS - 1 - Players() - #host.queue or 0
end

-- does anybody real play here, or wait for a seat? Then nobody thinks forever.
local function Company()
  return Players() + #host.queue > 0
end

local function Left()
  return host.game.turn and Company() and max(0, floor(host.turnAt + TURN - GetTime() + 0.5)) or 0
end

-- what everybody at the table looks like, without the cows: every addon knows those
local function Figures()
  local list = {}

  for index = 1, SEATS do
    local seat = host.game.seats[index]

    if seat and seat.kind ~= "cow" then
      list[#list + 1] = seat.name .. "," .. Wardrobe.Of(seat.name)
    end
  end

  return "f;" .. concat(list, "/")
end

-- how it stands, for one of them. The names and the figures only when somebody has come or gone since, or has changed his clothes.
local function Inform(one)
  if one.serial ~= host.serial then
    one.serial = host.serial
    Whisper(one.name, format("n;%d;%s", host.serial, Names(host.game)), "n")
  end

  local figures = Figures()

  if one.figures ~= figures then
    one.figures = figures
    Whisper(one.name, figures, "f")
  end

  Whisper(one.name, Pack(host.game, host.serial, Left()), "t")
end

-- for everybody at the table, and for those who wait for a seat
local function Report()
  host.at = GetTime()

  for _, seat in pairs(host.game.seats) do
    if seat.kind == "player" then
      Inform(seat)
    end
  end

  for _, one in ipairs(host.queue) do
    Inform(one)
  end
end

-- what one sees of the own table: the same as everybody else
local function Look()
  local index, seat = Mine()

  host.view = Unpack(Pack(host.game, host.serial, Left()), Names(host.game))
  host.view.me = index
  host.view.til = host.game.turn and Company() and host.turnAt + TURN or nil
  host.view.waits = host.queue[1] and host.queue[1].name or nil

  if seat and host.view.seats[index] then
    host.view.seats[index].kind = "me"
    host.view.seats[index].cards = seat.cards
    -- once another player has sat here the table counts as one with others: he could have left his cowpies with a cow
    host.others = host.others or Players() > 0
    Casino.Owe("poker", seat.chips, Put(host.game.phase, seat, seat.all), 0, host.others)
  end
end

-- your move, and you don't look: a note says so
local TURNS = "It's your turn at the poker table"

local function Mind(view)
  local on = view.turn and view.turn == view.me

  if on and not BN.PageOpen("casino") and view.til then
    Casino.Sound("igPlayerInvite")
    Casino.Notice(TURNS, BN.Speak("You have %d seconds", max(1, floor(view.til - GetTime()))), "To the table", function() BN.OpenPage("casino", "poker") end, "Not now")
  elseif not on then
    Casino.Quiet(TURNS)
  end
end

-- a hand is over: what you've put in, and what has come back. start: your chips when it began, others: with other players
local function Book(view, before, start, others)
  local seat = view.phase == 5 and before and before.phase ~= 5 and view.me and view.seats[view.me]

  if seat and seat.cards and start then
    Casino.Count("poker", max(0, start - seat.chips + (seat.won or 0)), seat.won or 0, others)
  end
end

local heardTurn                         -- the hand, phase and bet of the last sound for your turn

local function Sounds(view, before)
  local key = view.turn == view.me and format("%d;%d;%d", view.hand, view.phase, view.top) or nil

  if view.phase == 5 and before and before.phase ~= 5 then
    local seat = view.seats[view.me or 0]

    Casino.Sound(seat and (seat.won or 0) > 0 and "LOOTWINDOWCOINSOUND" or "igBackPackCoinCancel")
  elseif before and (view.phase ~= before.phase or view.hand ~= before.hand) then
    Casino.Sound("igAbiliityPageTurn")
  elseif before and view:Pot() > before:Pot() then
    Casino.Sound("igBackPackCoinSelect")
  end

  if key and key ~= heardTurn then
    Mind(view)
  elseif not key and heardTurn then
    Mind(view)
  end

  heardTurn = key
end

function Changed()
  local game, now, before = host.game, GetTime(), host.view

  host.turnAt = now

  if game.phase == 5 then
    host.nextAt = now + (game.shown and LONG or OVER)
  elseif game.phase > 0 and not game.turn then
    host.nextAt = now + STEP
  elseif game.turn then
    host.nextAt = now + QUICK + (SLOW - QUICK) * random()
  end

  Report()

  -- and when it's over, everybody gets the numbers that have made the deck
  if game.phase == 5 and host.mixed then
    local list = {}

    for name, number in pairs(host.mixed.numbers) do
      list[#list + 1] = name .. "," .. number
    end

    for _, seat in pairs(game.seats) do
      if seat.kind == "player" then
        Whisper(seat.name, format("d;%d;%s;%s", game.hand, host.mixed.number, concat(list, "/")))
      end
    end

    host.mixed = nil
  end

  Look()
  Book(host.view, before, host.start, host.others)
  Sounds(host.view, before)
  BN.Changed()
end

-- The next hand: the dealer's number first, and then everybody throws in one. true as soon as all numbers are there, or when it has taken too long.
local function Mix()
  local hand, now = host.game.hand + 1, GetTime()
  local mix = host.mix

  if not mix or mix.hand ~= hand then
    mix = { hand = hand, number = Number(), asked = {}, numbers = {} }
    host.mix = mix
  end

  local waits

  for _, seat in pairs(host.game.seats) do
    if seat.kind == "player" and seat.chips > 0 then
      local name = lower(seat.name)

      if not mix.asked[name] then
        mix.asked[name], mix.deck = now, nil
        Whisper(seat.name, format("m;%d;%s", hand, Print(hand, mix.number)))
      end

      waits = waits or not mix.numbers[name] and now - mix.asked[name] < MIX
    end
  end

  return not waits
end

-- the cards of the next hand
local function Deck()
  local mix = host.mix

  mix.deck = mix.deck or Shuffled(mix.hand, mix.number, mix.numbers)

  return mix.deck
end

local function Began()
  local _, own = Mine()

  host.mixed, host.mix, host.start = host.mix, nil, own.chips + own.bet

  for _, seat in pairs(host.game.seats) do
    if seat.kind == "player" and seat.cards then
      Whisper(seat.name, format("c;%d;%s", host.game.hand, Cards.Codes(seat.cards)))
    end
  end
end

-- the free seats and how many real players there are, for those who look for a table. Only said when it's news.
local function Announce()
  local free = Free()
  local now = free > 0 and format("%d;%d;%d", host.game.blind, free, Players() + 1) or "0;0;0"

  if now ~= host.said and (host.said or free > 0) and (not host.saidAt or GetTime() - host.saidAt > 45 or free == 0) then
    host.said, host.saidAt = now, GetTime()
    Channel.Want()
    Channel.Say("pk;" .. now .. ";?")
  end
end

-- Which cow sits down next, by chance. Each table has room for one to three wild cards, and that's always used.
local function Cow()
  local there, wild = {}, 0

  for _, seat in pairs(host.game.seats) do
    local cow = seat.kind == "cow" and Poker.Cow(seat.name)

    there[seat.name] = true
    wild = wild + (cow and cow.mad and 1 or 0)
  end

  host.wild = host.wild or ({ 1, 2, 2, 2, 3 })[random(5)]

  local free = {}

  for _, cow in ipairs(wild < host.wild and Poker.WILD or Poker.COWS) do
    if not there[cow.name] then
      free[#free + 1] = cow.name
    end
  end

  return free[random(#free)]
end

-- the seat of a cow for somebody real, or nil
local function Milk()
  for index = SEATS, 1, -1 do
    local seat = host.game.seats[index]

    if seat and seat.kind == "cow" then
      host.game:Rise(index)

      return true
    end
  end
end

-- between two hands: who has waited sits down, cows come and go, and whoever has no chips has a moment to take new ones
local function Seats()
  local game, now, news = host.game, GetTime(), false

  while host.queue[1] and (game:Count(function() return true end) < SEATS or Milk()) do
    local one = table.remove(host.queue, 1)
    local index = game:Sit(one.name, "player", one.chips)

    host.seen[one.name] = now
    Whisper(one.name, format("ok;%d", index))
    news = true
  end

  for index, seat in pairs(game.seats) do
    if seat.kind == "cow" and seat.chips < game.blind * LEAST then
      local cow = Poker.Cow(seat.name)

      -- a wild card that has gambled everything away makes room for another one
      if cow and cow.mad then
        game.seats[index] = nil
      else
        seat.chips = game.blind * STACK
      end

      news = true
    elseif seat.kind == "player" and seat.chips == 0 then
      seat.broke = seat.broke or now

      if now - seat.broke > BROKE then
        Whisper(seat.name, "x;broke;0")
        game.seats[index] = nil
        news = true
      end
    else
      seat.broke = nil
    end
  end

  -- a seat always stays free for the next player
  while host.cows and game:Count(function(seat) return seat.kind == "cow" end) < COWS and game:Count(function() return true end) < SEATS - 1 do
    game:Sit(Cow(), "cow", game.blind * STACK)
    news = true
  end

  if news then
    host.serial = host.serial + 1
    Changed()
  end
end

-- is anybody there who'd miss it when it stands still?
local function Asleep()
  return not Company() and not BN.PageOpen("casino")
end

local function Close(why)
  local game = host.game
  local index = Mine()

  -- whoever sits there gets what he had when this hand began
  for other, seat in pairs(game.seats) do
    if seat.kind == "player" then
      Whisper(seat.name, format("x;%s;%d", why, seat.chips + (game.phase > 0 and game.phase < 5 and seat.all or 0)))
      game.seats[other] = nil
    end
  end

  for _, one in ipairs(host.queue) do
    Whisper(one.name, "no;closed")
  end

  if host.said and host.said ~= "0;0;0" then
    Channel.Say("pk;0;0;0;?")
  end

  local put = index and Put(game.phase, game.seats[index], game.seats[index].all) or 0

  Casino.Back(index and game:Rise(index) or 0, "poker")

  -- your part of the pot stays there
  if put > 0 then
    Casino.Count("poker", put, 0, host.others)
  end

  host = nil
  Casino.Quiet(TURNS)
  BN.Changed()
end

-- Opens a table of your own. open: other players can sit down, cows: they fill the empty seats. false when you don't have enough chips.
function Poker.Open(blind, open, cows)
  local chips = min(Casino.Chips(), blind * STACK)

  if host or guest or chips < blind * LEAST or not Casino.Stake(chips) then
    return false
  end

  Casino.Owe("poker", chips)
  host = { game = Poker.New(blind), open = open, cows = cows, serial = 1, queue = {}, seen = {}, start = chips, nextAt = GetTime() + 1, turnAt = GetTime() }
  host.game:Sit(BN.name, "me", chips)
  Seats()
  Changed()
  host.nextAt = GetTime() + 1

  return true
end

-- other players can sit down from now on, or no new ones any more
function Poker.SetOpen(on)
  if host then
    host.open = on
    Announce()
    BN.Changed()
  end
end

-- does somebody have so much for a table?
function Poker.Enough(blind)
  return Casino.Chips() >= blind * LEAST
end

function Poker.Stack(blind)
  return min(Casino.Chips(), blind * STACK)
end

local function Move(index, seat)
  local game = host.game
  local call = game:Options(index)

  seat.missed = (seat.missed or 0) + 1
  game:Act(index, call == 0 and "c" or "f")

  if seat.missed >= MISSED and seat.kind == "player" then
    Whisper(seat.name, format("x;away;%d", seat.chips))
    game:Rise(index)
    host.serial = host.serial + 1
  elseif seat.missed >= MISSED then
    -- your own seat stays yours, and the others play on without you
    seat.away = true
  end

  Changed()
end

local function Run()
  local game, now = host.game, GetTime()
  local index, seat = Mine()

  if seat and seat.away and BN.PageOpen("casino") then
    seat.away, seat.missed = nil, nil
  end

  if Asleep() then
    host.turnAt = now
    return
  end

  if game.phase == 0 then
    Seats()

    if now >= host.nextAt and Mix() and game:Start(Deck()) then
      Began()
      Changed()
    end
  elseif game.phase == 5 then
    -- there's time for it while everybody looks at the cards
    if Players() > 0 then
      Mix()
    end

    if now >= host.nextAt then
      game:Over()
      Changed()
      host.nextAt = now + 0.4
    end
  elseif not game.turn then
    if now >= host.nextAt then
      game:Step()
      Changed()
    end
  else
    seat = game.seats[game.turn]

    if seat.kind == "cow" then
      if now >= host.nextAt then
        game:Act(game.turn, Poker.Think(game, game.turn))
        Changed()
      end
    elseif Company() and now > host.turnAt + TURN + (seat.kind == "player" and LAG or 0) then
      Move(game.turn, seat)
    end
  end

  -- somebody who's gone without a word
  for name, at in pairs(host.seen) do
    index, seat = Seat(name)

    if not index then
      host.seen[name] = nil
    elseif now - at > DEAD then
      game:Rise(index)
      host.serial, host.seen[name] = host.serial + 1, nil
      Changed()
      break
    end
  end

  if host.at and now - host.at > BEAT then
    Report()
  end

  Announce()
end

-- the next hand comes right away
function Poker.Hurry()
  if host and host.game.phase == 5 and Players() == 0 then
    host.nextAt = 0
  end
end

function Poker.CanHurry()
  return host and host.game.phase == 5 and Players() == 0
end

local ASKS = {}

function ASKS.sit(who, version, chips)
  local game = host and host.game

  chips = Whole(chips)

  if not host then
    Whisper(who, "no;closed")
  elseif version ~= VERSION then
    Whisper(who, "no;old")
  elseif Seat(who) then
    Whisper(who, format("ok;%d", (Seat(who))))
  elseif Free() <= 0 then
    Whisper(who, "no;full")
  elseif not chips or chips < game.blind * LEAST or chips > game.blind * STACK then
    Whisper(who, "no;chips")
  else
    for _, one in ipairs(host.queue) do
      if one.name == who then
        return
      end
    end

    host.queue[#host.queue + 1] = { name = who, chips = chips }

    if game.phase == 0 then
      Seats()
    else
      host.turnAt = #host.queue == 1 and Players() == 0 and GetTime() or host.turnAt
      Whisper(who, "ok;0")
      Inform(host.queue[#host.queue])
      Look()
      BN.Changed()
    end
  end
end

function ASKS.a(who, hand, what, amount)
  local index, seat = Seat(who)

  if index and Whole(hand) == host.game.hand and match(what or "", "^[fcr]$") and host.game:Act(index, what, Whole(amount)) then
    seat.missed = nil
    Changed()
  end
end

function ASKS.r(who, hand, number)
  local mix, name = host and host.mix, lower(who)

  if mix and Whole(hand) == mix.hand and mix.asked[name] and not mix.numbers[name] and match(number or "", "^%x+$") and #number <= 16 then
    mix.numbers[name], mix.deck = number, nil
  end
end

function ASKS.more(who, chips)
  local _, seat = Seat(who)

  chips = Whole(chips)

  if seat and chips and seat.chips == 0 and not Poker.In(seat) and chips <= host.game.blind * STACK then
    seat.chips, seat.broke = chips, nil
    Changed()
  end
end

ASKS["n?"] = function(who)
  if Seat(who) then
    host.game.seats[Seat(who)].serial = nil
    Inform(host.game.seats[Seat(who)])
  end
end

function ASKS.bye(who)
  local index = Seat(who)

  if index then
    host.game:Rise(index)
    host.serial = host.serial + 1
    Changed()
  end

  for place, one in ipairs(host and host.queue or {}) do
    if one.name == who then
      table.remove(host.queue, place)
      break
    end
  end
end

function ASKS.hi() end

function ASKS.f(who, letters)
  if host and Wardrobe.Hear(who, letters) then
    Report()
    BN.Changed()
  end
end

-- At somebody else's table

local WHY = {
  closed = "That table is closed.",
  full = "That table is full.",
  old = "One of you has an older version. Update it, and you can play together.",
  chips = "That table wants a different number of cowpies.",
  broke = "You've left the table without cowpies.",
  away = "You didn't answer three times in a row, so your seat went to somebody else. Your cowpies are back.",
  gone = "Whoever dealt is gone. You have the cowpies back that you had when this hand began.",
  silent = "Nobody answers at that table. It may be closed already.",
}

-- it's over there: what one has goes back into the purse. put: what stays in the pot
local function Up(chips, why, put)
  Casino.Back(chips, "poker")

  if put and put > 0 then
    Casino.Count("poker", put, 0, true)
  end

  guest = nil
  Casino.Quiet(TURNS)

  if why then
    Tell(WHY[why] or WHY.closed)
  end

  BN.Changed()
end

-- your seat there, with what the last line said about it
local function Own()
  local view = guest and guest.view

  return view and view.me and view.seats[view.me] or nil
end

function Poker.Join(name)
  local one = tables[name]
  local chips = one and min(Casino.Chips(), one.blind * STACK)

  if host or guest or not one or chips < one.blind * LEAST or not Casino.Stake(chips) then
    return false
  end

  Casino.Owe("poker", chips)
  message = nil
  guest = { who = name, blind = one.blind, waits = GetTime() + ANSWER, start = chips, heard = GetTime(), beat = GetTime(), cards = {} }
  Whisper(name, format("sit;%s;%d", VERSION, chips))
  BN.Changed()

  return true
end

local TELLS = {}

function TELLS.ok(seat)
  guest.waits, guest.sits = nil, Whole(seat) ~= 0
  Whisper(guest.who, "f;" .. Wardrobe.Of(BN.name), "f")
  BN.Changed()
end

function TELLS.no(why)
  if why == "closed" or why == "full" then
    tables[guest.who] = nil
  end

  Up(guest.start, why)
end

function TELLS.x(why, chips)
  local own = Own()

  chips = Whole(chips) or own and own.chips or guest.start

  if why == "closed" then
    tables[guest.who] = nil
  end

  Up(chips, why)
end

function TELLS.n(serial, names)
  guest.serial, guest.names = Whole(serial), names

  if guest.late then
    TELLS.t(nil, guest.late)
  end
end

function TELLS.f(list)
  for name, letters in gmatch(list or "", "([^,/]+),(%w+)") do
    if name ~= BN.name then
      Wardrobe.Hear(name, letters)
    end
  end

  BN.Changed()
end

-- the next hand gets shuffled. Only the first fingerprint of a hand counts, and only then comes your number.
function TELLS.m(hand, sign)
  hand = Whole(hand)

  if hand and (not guest.mix or guest.mix.hand ~= hand) then
    guest.mix = { hand = hand, sign = sign, number = Number() }
    Whisper(guest.who, format("r;%d;%s", hand, guest.mix.number))
  end
end

function TELLS.c(hand, cards)
  cards, hand = Cards.ReadAll(cards), Whole(hand)

  if #cards == 2 then
    local mix = guest.mix and guest.mix.hand == hand and guest.mix or {}

    guest.cards = { hand = hand, cards = cards, sign = mix.sign, number = mix.number }
  end
end

-- the whole line, not cut into its parts
function TELLS.t(_, text)
  local before = guest.view
  local view = Unpack(text, guest.names or "")

  if not view then
    return
  elseif view.serial ~= guest.serial then
    -- somebody has come or gone, and the names are still on their way
    guest.late = text

    if not guest.askedNames or GetTime() - guest.askedNames > 3 then
      guest.askedNames = GetTime()
      Whisper(guest.who, "n?")
    end

    return
  end

  guest.late, guest.waits = nil, nil

  for index, seat in pairs(view.seats) do
    if seat.name == BN.name and seat.kind == "player" then
      view.me, seat.kind = index, "me"

      if seat.cards and guest.cards.hand == view.hand then
        seat.cards = guest.cards.cards
        seat.what = view.shown and #view.board >= 3 and select(2, Cards.Best({ seat.cards[1], seat.cards[2], unpack(view.board) })) or nil
      end

      if not before or before.hand ~= view.hand then
        guest.start = seat.chips + seat.bet
      end

      Casino.Owe("poker", seat.chips, Put(view.phase, seat, guest.start - seat.chips), 0, true)
    end
  end

  view.til = view.turn and view.left > 0 and GetTime() + view.left or nil
  view.fair = before and before.hand == view.hand and before.fair or nil
  guest.view = view
  Book(view, before, guest.start, true)
  Sounds(view, before)
  BN.Changed()
end

function TELLS.d(hand, number, list)
  local view, mine = guest.view, guest.cards

  hand = Whole(hand)

  if view and view.me and hand == view.hand and mine.hand == hand and view.phase == 5 then
    view.fair = Honest(view, view.me, mine, number or "", list or "")
    BN.Changed()
  end
end

local function Hear(who, text)
  local now = GetTime()
  local one = lines[who]

  if not one or now - one.since > 10 then
    one = { since = now, count = 0 }
    lines[who] = one
  end

  one.count = one.count + 1

  local word, rest = match(text, "^([%a%?]+);?(.*)$")

  if not word or one.count > FAIR * 3 then
    return
  end

  local a, b, c = match(rest .. ";;;", "^([^;]*);([^;]*);([^;]*)")

  if word == "l" then
    Poker.Heard(who, a, b, c)
  elseif guest and who == guest.who and TELLS[word] then
    guest.heard = now

    if word == "t" then
      TELLS.t(nil, text)
    else
      TELLS[word](a, b, c)
    end
  elseif ASKS[word] and one.count <= FAIR then
    if host then
      host.seen[who] = Seat(who) and now or host.seen[who]
    end

    ASKS[word](who, a, b, c)
  end
end

-- For both

-- What there is to see: a game with me = your own seat, til = until when it waits, fair = "yes", "no" or "late" once the cards of this hand are checked. nil when you don't sit anywhere.
function Poker.View()
  return host and host.view or guest and guest.view or nil
end

-- "host", "guest", "waits" for an answer, or nil
function Poker.Where()
  return host and "host" or guest and (guest.view and not guest.waits and "guest" or "waits") or nil
end

-- whose table it is, and how it's set up
function Poker.Table()
  return host and { name = BN.name, blind = host.game.blind, open = host.open, players = Players(), free = Free() } or guest and { name = guest.who, blind = guest.blind } or nil
end

-- your move, see Game:Act
function Poker.Do(what, amount)
  local view = Poker.View()

  if not view or not view.me or view.turn ~= view.me then
    return
  end

  if host then
    local index, seat = Mine()

    seat.missed = nil

    if host.game:Act(index, what, amount) then
      Changed()
    end
  else
    Whisper(guest.who, format("a;%d;%s;%d", view.hand, what, amount or 0))
    -- until the table has answered nobody can click twice
    view.turn, view.til = nil, nil
    BN.Changed()
  end
end

-- new chips after all of them are gone
function Poker.More()
  local view = Poker.View()
  local seat = view and view.me and view.seats[view.me]
  local chips = view and Poker.Stack(view.blind)

  if not seat or seat.chips > 0 or Poker.In(seat) and view.phase < 5 or chips < view.blind * LEAST or not Casino.Stake(chips) then
    return false
  end

  if host then
    local _, own = Mine()

    own.chips = chips
    Changed()
  else
    Whisper(guest.who, format("more;%d", chips))
  end

  Casino.Owe("poker", chips)

  return true
end

-- You get up, with your chips. What you have in this hand stays on the table.
function Poker.Leave()
  if host then
    Close("closed")
  elseif guest then
    local own = Own()

    Whisper(guest.who, "bye")
    Up(own and own.chips or guest.start, nil, own and Put(guest.view.phase, own, guest.start - own.chips))
  end
end

-- The open tables

-- { { name, blind, free, players }, ... }, those with real players first
function Poker.Tables()
  local list = {}

  for name, one in pairs(tables) do
    if GetTime() - one.at < OLD then
      list[#list + 1] = { name = name, blind = one.blind, free = one.free, players = one.players }
    end
  end

  table.sort(list, function(a, b)
    if a.players ~= b.players then
      return a.players > b.players
    end

    return a.name < b.name
  end)

  return list
end

function Poker.Heard(who, blind, free, players)
  blind, free, players = Whole(blind), Whole(free), Whole(players)

  local known

  for _, one in ipairs(Poker.BLINDS) do
    known = known or one == blind
  end

  tables[who] = known and free and free > 0 and free < SEATS and players and players <= SEATS and { blind = blind, free = free, players = players, at = GetTime() } or nil
  BN.Changed()
end

-- who has a table? Everybody who opens the page asks that, but not again and again
function Poker.Ask()
  if GetTime() - askedAt > ASK then
    askedAt = GetTime()
    Channel.Want()
    Channel.Say("pkq;?")
    -- the page says something else then
    BN.After(WAIT + 0.1, BN.Changed)
  end
end

-- the answers are still coming
function Poker.Asking()
  return GetTime() - askedAt < WAIT
end

Channel.On("pkq", function(_, who)
  if host and Free() > 0 then
    BN.After(random() * 2, function()
      if host and Free() > 0 then
        Whisper(who, format("l;%d;%d;%d", host.game.blind, Free(), Players() + 1), "l")
      end
    end)
  end
end)

Channel.On("pk", function(rest, who)
  Poker.Heard(who, match(rest, "^(%d+);(%d+);(%d+)"))
end)

-- A line about your table for the guild or the world chat

function Poker.AdWait(chat)
  return max(0, (sent[chat] or -999) + AD[chat] - GetTime())
end

-- why that isn't possible, or nil
function Poker.AdWhy(chat)
  return chat == "guild" and not IsInGuild() and "You aren't in a guild." or chat == "world" and not BN.WorldChat() and "You aren't in the world chat. Type /join World, and try again." or nil
end

function Poker.Ad(chat)
  if not host or Poker.AdWhy(chat) or Poker.AdWait(chat) > 0 then
    return
  end

  -- the world chat is English only, and only 244 letters of a line come through
  local line = format("No dungeons left this hour? Poker at my table in the Cowsino, blinds %d/%d, free cowpies, just for fun. Get %s, type %s and sit down at %s's table.", host.game.blind / 2, host.game.blind, BN.TITLE,
    BN.LETTER == "C" and "/cowsino" or "/bull cowsino", BN.name)

  if chat == "guild" then
    SendChatMessage(line, "GUILD")
  else
    SendChatMessage(line, "CHANNEL", nil, BN.WorldChat())
  end

  sent[chat] = GetTime()
  BN.After(AD[chat] + 0.1, BN.Changed)
  Poker.SetOpen(true)
end

-- somebody can't be reached any more
local function Lost(name)
  if tables[name] then
    tables[name] = nil
    BN.Changed()
  end

  if host and Seat(name) then
    host.game:Rise((Seat(name)))
    host.serial = host.serial + 1
    Changed()
  end

  if guest and lower(guest.who) == lower(name) then
    local own = Own()

    Up(own and guest.view.phase == 5 and own.chips or guest.start, guest.waits and "silent" or "gone")
  end
end

Channel.OnLeft(Lost)

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, who)
  if prefix == PREFIX and way == "WHISPER" and who and who ~= "" and who ~= BN.name and type(text) == "string" and BN.Switch.On("casino") then
    Hear(who, text)
  end
end)

BN.Start(function()
  -- "No player named ... is currently playing" after one of these lines: it's for the table, not for the chat
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = Channel.NotThere(text)

    return name ~= nil and Channel.Hides(name, wrote[lower(name)], 15)
  end)

  BN.On("CHAT_MSG_SYSTEM", function(text)
    local name = Channel.NotThere(text)

    if name and GetTime() - (wrote[lower(name)] or -99) < 15 then
      Lost(name)
    end
  end)

  -- somebody else's clothes, or your own ones
  Wardrobe.OnNew(function()
    if host then
      Report()
    elseif guest and not guest.waits then
      Whisper(guest.who, "f;" .. Wardrobe.Of(BN.name), "f")
    end
  end)

  BN.Every(PACE, function()
    if outbox[1] then
      Post()
    end

    if host then
      BN.Safe(Run)
    elseif guest then
      local now = GetTime()

      if guest.waits and now > guest.waits then
        Whisper(guest.who, "bye")
        tables[guest.who] = nil
        Up(guest.start, "silent")
      elseif now - guest.heard > DEAD then
        Lost(guest.who)
      elseif now - guest.beat > BEAT then
        guest.beat = now
        Whisper(guest.who, "hi")
      end
    end
  end)
end)
