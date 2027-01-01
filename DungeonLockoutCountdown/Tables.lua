-- Tables for several players in the Cowsino: roulette, blackjack and craps together. Everybody plays against the house, out of his own purse, so nobody can lose cowpies to somebody else. Whoever opens a table
-- keeps the clock. Up to five others sit down at it, everybody sees what the others have put down, and all of them see the same ball, the same cards and the same dice.
--
-- Nobody makes these alone, also not the one whose table it is. Each addon thinks of a number that nobody knows, and hashes it again and again. With the bets goes only the last one of that chain. When the bets
-- are closed everybody gets all of these ends, and only then each addon says the number before the end. That one fits to the end and to nothing else, so it can't be another one any more, and all of them
-- together make the ball, the cards or the dice. For the next card comes the number before that one. Each addon works the result out by itself and looks whether everything fits. After a round all guests
-- tell each other what they've seen, in few letters, so the one with the table can't tell them different things either.
--
-- Everything travels as whispers that nobody sees, and only the question who has a table open goes through the hidden channel. The one with the table sends the same lines to himself, so he plays like a guest.
--   To the table:    sit;<version>;<game>;<rules>    b;<round>;<end of the chain>;<bets>    e;<round>;<1 when he has all he wants>    l;<round>;<step>;<number>    a;<round>;<step>;<what>    hi    bye
--   From the table:  ok;<game>    no;<why>    x;<why>    n;<names>    o;<round>;<what stays from the last one>    g;<round>;<seconds>    u;<round>;<name>;<ready>;<bets>
--                    k;<round>;<which>;<of how many>;<name>;<end of the chain>;<bets>    s;<round>;<step>;<who does what>    w;<round>;<step>;<numbers>    p    t;<game>;<free seats>;<players>;<rules>
--   Between guests:  z;<round>;<what they've seen, hashed>
-- A line that's too long comes in pieces, and all but the last one have a + in front. In the hidden channel: ctq;? who has a table?   ct;<game>;<free seats>;<players>;<rules>;? I have one, or none any more with 0 seats
--
-- What the games do with it is in TableGames.lua, and what one sees of it in ViewTables.lua and in the view of each game.

local _, BN = ...

local Casino, Channel, Seal = BN.Casino, BN.Channel, BN.Seal
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, concat, format, gmatch, gsub, lower, match, sub = string.byte, table.concat, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local PREFIX, VERSION = "BNCowTable", "1"
local SEATS = 6
local LONG, PIECES = 230, 6             -- letters of a line, and so many pieces at most
local PACE, BURST = 0.1, 4              -- so often do lines go out, and so many at once
local CHANGES = 0.5                     -- bets are said at most so often
local GRACE = 1.2                       -- seconds for bets that are still on their way when the time is over
local LINK = 8                          -- seconds for a number. The others don't wait any longer.
local TURN, LAG = 25, 3                 -- seconds for a move, and a bit more for those who are far away
local EARLY = 20                        -- nobody can be passed over before so many seconds
local BEAT, DEAD = 12, 50               -- a line comes at least so often, and after so long without one nobody is there any more
local ANSWER = 7                        -- seconds until a table has to say something
local ASK, WAIT, OLD = 40, 8, 240       -- seconds between two questions for tables, for the answers, and until a table is taken off the list
local SAY = 45                          -- seconds between two lines about the own table in the hidden channel
local FAIR = 60                         -- lines that are taken from one player in ten seconds
local LAZY, EMPTY = 180, 60             -- seconds with a closed window and without a bet until you get up, and until a table without guests is closed
local MOST = 1000000000

local Tables = { GAMES = {}, SEATS = SEATS, TURN = TURN }

BN.Tables = Tables

-- Tables.GAMES: name -> what TableGames.lua says about it:
--   letter, and Rules() = a text that's another one as soon as something pays differently: only the same ones play together
--   time, show: seconds for the bets, and for looking at the result. chain: so many steps at most
--   Field(field, kept) = can one put something there now? Keeps(field, kept) = does it have to stay there? kept: what stays from round to round, the point at craps, as a text
--   New(seats, kept) makes the state of a round, seats: { { name, bets }, ... }
--   Ask(state) = "*" when something happens by itself, nil while somebody has to say what he wants, false when it's over
--   Turns(state, seat) = is this one asked? May(state, seat, what) = can he do that? what: one letter. Costs(state, seat, what) = what he has to put down for it
--   Play(state, moves, draw) goes one step on. moves: { [seat] = what }, "t" when somebody took too long, draw(n) = 1 to n, for everybody the same
--   Pay(state, seat) = what he has put in, what comes back, the bets that stay there, and when it isn't the first one how much was decided at all. Keep(state) = what stays for the next round
--   Takes(state) = seconds until one has seen how it ends
-- And only where bets stay on the table for several rounds, at craps:
--   Fine(bets, kept) = can these lie there together? Most(bets, field, kept) = the most for a field, or nil. Worth(bets, kept) = what they're worth for somebody who's gone now, and for the ones that can't be
--   taken back what they've cost and what they bring. Sits() is called when you sit down, and Away(bets, kept) when you get up: true when you go on with them alone

local own                               -- your own table: { game, kept, round, phase, seats = { { name, ... } }, ... }
local sits                              -- where you sit, also when it's your own table: { who, game, bets, held, ... }
local open = {}                         -- the open ones: name -> { game, free, players, at }
local outbox, home = {}, {}             -- { name, text, key }, and the lines to yourself
local wrote, lines, halves = {}, {}, {}
local askedAt, saidAt, said = -999, nil, nil
local message                           -- { text, at }
local salt = ""

local function Tell(text)
  message = { text = text, at = GetTime() }
  BN.Changed()
end

-- what the page says about it for a while, or nil
function Tables.Says()
  return message and GetTime() - message.at < 10 and message.text or nil
end

local function Def(one)
  return Tables.GAMES[one.game]
end

-- Lines

-- key: a newer line takes the place of one with the same key that's still waiting
local function Send(name, text, key)
  if name == BN.name then
    home[#home + 1] = text
    return
  end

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
    local one = outbox[1]

    if not one then
      return
    end

    local text = one[2]

    if #text > LONG then
      -- what has begun can't be changed any more
      text, one[2], one[3] = "+" .. sub(text, 1, LONG), sub(text, LONG + 1), nil
    else
      table.remove(outbox, 1)
    end

    wrote[lower(one[1])] = GetTime()
    SendAddonMessage(PREFIX, text, "WHISPER", one[1])
  end
end

local function Whole(text, most)
  local number = tonumber(text)

  return number and number >= 0 and number <= (most or MOST) and floor(number) == number and number or nil
end

-- a name is only letters: nothing that the game would take for a picture or a link
local function Clean(name)
  return sub(gsub(name or "", "[%c|;,/:%s]", ""), 1, 25)
end

-- Bets as a text, always in the same order, and back. nil when something about them is wrong.

local function Write(bets)
  local list = {}

  for field, chips in pairs(bets) do
    list[#list + 1] = format("%s:%.0f", field, chips)
  end

  table.sort(list)

  return concat(list, ",")
end

local function Sum(bets)
  local sum = 0

  for _, chips in pairs(bets) do
    sum = sum + chips
  end

  return sum
end

Tables.Sum = Sum

-- was: the bets that were there when the round began. They don't have to be allowed any more, and some of them have to stay.
local function Read(text, def, kept, was)
  local bets, sum = {}, 0

  for piece in gmatch((text or "") .. ",", "([^,]*),") do
    if piece ~= "" then
      local field, chips = match(piece, "^(%w+):(%d+)$")

      chips = Whole(chips)

      if not field or not chips or chips == 0 or bets[field] or not def.Field(field, kept) and (was and was[field] or 0) < chips then
        return nil
      end

      bets[field], sum = chips, sum + chips
    end
  end

  for field, chips in pairs(was or {}) do
    if def.Keeps(field, kept) and (bets[field] or 0) < chips then
      return nil
    end
  end

  return sum <= MOST and (not def.Fine or def.Fine(bets, kept)) and bets or nil
end

-- The numbers

local function Print(text)
  return sub(Seal.Pack(Seal.Hash(text)), 1, 20)
end

-- A chain: the last one is said first. Every one before goes back into the next chain, too, so it isn't only the game's own chance.
local function Chain(count)
  local parts = { salt, BN.name, format("%.3f", GetTime()), time() }

  for index = 5, 16 do
    parts[index] = random(0, 2147483646)
  end

  salt = Print(concat(parts, ":"))

  local list = { Print("first:" .. salt) }

  for index = 2, count + 1 do
    list[index] = Print(list[index - 1])
  end

  return list
end

-- What these numbers make: each call is one more draw from 1 to so many
local function Draws(round, step, numbers)
  local text, bytes, at, turn = format("%d:%d:%s", round, step, concat(numbers, "/")), "", 1, 0

  return function(most)
    if at + 3 > #bytes then
      turn = turn + 1
      bytes, at = Seal.Hash(text .. ":" .. turn), 1
    end

    local a, b, c, d = byte(bytes, at, at + 3)

    at = at + 4

    return (((a * 256 + b) * 256 + c) * 256 + d) % most + 1
  end
end

-- "1h,3s" and back
local function ReadMoves(text)
  local moves = {}

  for seat, what in gmatch(text or "", "(%d+)(%a)") do
    moves[tonumber(seat)] = what
  end

  return moves
end

-- The table itself. What's in here only happens in the addon of the one who has opened it.

local function All(text, key)
  for _, seat in ipairs(own.seats) do
    if not seat.gone then
      Send(seat.name, text, key)
    end
  end
end

local function Seat(name)
  for index, seat in ipairs(own and own.seats or {}) do
    if lower(seat.name) == lower(name) and not seat.gone then
      return seat, index
    end
  end
end

local function Players()
  local count = 0

  for _, seat in ipairs(own.seats) do
    count = count + (seat.gone and 0 or 1)
  end

  return count
end

local function Free()
  return max(0, SEATS - #own.seats)
end

local function Names()
  local list = {}

  for _, seat in ipairs(own.seats) do
    if not seat.gone then
      list[#list + 1] = seat.name
    end
  end

  All("n;" .. concat(list, ","), "n")
end

-- the free seats, for those who look for a table. Only said when it's news.
local function Announce()
  local free = Free()
  local now = free > 0 and format("%s;%d;%d;%s", Def(own).letter, free, Players(), Def(own).Rules()) or format("%s;0;0;-", Def(own).letter)

  if now ~= said and (said or free > 0) and (not saidAt or GetTime() - saidAt > SAY or free == 0) then
    said, saidAt = now, GetTime()
    Channel.Want()
    Channel.Say("ct;" .. now .. ";?")
  end
end

-- a new round: the bets can be put down
local function Open()
  for index = #own.seats, 1, -1 do
    if own.seats[index].gone then
      table.remove(own.seats, index)
    end
  end

  for _, seat in ipairs(own.seats) do
    -- what stays there from the last round is known here, too
    seat.was, seat.bets, seat.tip, seat.ready, seat.news = seat.left or {}, seat.left or {}, nil, nil, nil
  end

  own.round, own.phase, own.til, own.state, own.list, own.betAt = own.round + 1, "bets", nil, nil, nil, GetTime()
  All(format("o;%d;%s", own.round, own.kept))
end

local function Goes(seat, why)
  if why then
    Send(seat.name, "x;" .. why)
  end

  seat.gone, seat.left = true, nil

  -- in the middle of a round the others need to know who he was
  if own.phase == "bets" then
    for index, one in ipairs(own.seats) do
      if one == seat then
        table.remove(own.seats, index)
        break
      end
    end
  end

  Names()
end

local function Lock()
  own.list = {}

  for _, seat in ipairs(own.seats) do
    if seat.tip and next(seat.bets) then
      own.list[#own.list + 1] = seat
    end
  end

  if #own.list == 0 then
    own.til = nil
    return
  end

  local seats = {}

  for index, seat in ipairs(own.list) do
    seats[index] = { name = seat.name, bets = seat.bets }
    seat.want, seat.number, seat.due = nil, nil, nil
    All(format("k;%d;%d;%d;%s;%s;%s", own.round, index, #own.list, seat.name, seat.tip, Write(seat.bets)))
  end

  own.phase, own.step, own.waits = "play", 0, nil
  own.state = Def(own).New(seats, own.kept)
end

-- who does what in the next step, or nil while the table waits for somebody
local function Moves()
  local def, now, list = Def(own), GetTime(), {}
  local asks = def.Ask(own.state)

  if asks then
    return asks
  end

  for index, seat in ipairs(own.list) do
    if def.Turns(own.state, index) then
      seat.due = seat.due or now + TURN + LAG

      if seat.gone or now > seat.due or own.step >= def.chain - 2 then
        list[#list + 1] = index .. "t"
      elseif seat.want then
        list[#list + 1] = index .. seat.want
      end
    end
  end

  return list[1] and concat(list, ",") or nil
end

local function Step(moves)
  own.step, own.moves, own.waits = own.step + 1, moves, GetTime() + LINK

  for index, seat in ipairs(own.list) do
    seat.number = nil

    -- only who did something gets his time again
    if match("," .. moves .. ",", "," .. index .. "%a,") then
      seat.want, seat.due = nil, nil
    end
  end

  All(format("s;%d;%d;%s", own.round, own.step, moves))
end

local function Steps()
  local missing, numbers, known = false, {}, {}

  for index, seat in ipairs(own.list) do
    missing = missing or not seat.number and not seat.gone
    numbers[index] = seat.number or "-"
    known[#known + 1] = seat.number
  end

  if missing and GetTime() < own.waits then
    return
  end

  All(format("w;%d;%d;%s", own.round, own.step, concat(numbers, ",")))

  for _, seat in ipairs(own.list) do
    if not seat.number and not seat.gone then
      Goes(seat, "late")
    end
  end

  own.waits = nil
  Def(own).Play(own.state, ReadMoves(own.moves), Draws(own.round, own.step, known))

  if Def(own).Ask(own.state) == false then
    for index, seat in ipairs(own.list) do
      local _, _, left = Def(own).Pay(own.state, index)

      seat.left = left or {}
    end

    own.kept = Def(own).Keep(own.state)
    own.phase, own.nextAt = "over", GetTime() + Def(own).Takes(own.state) + Def(own).show
  end
end

local function Close(why)
  for _, seat in ipairs(own.seats) do
    if not seat.gone and seat.name ~= BN.name then
      Send(seat.name, "x;" .. why)
    end
  end

  if said and not match(said, "^%a;0;") then
    Channel.Say(format("ct;%s;0;0;-;?", Def(own).letter))
  end

  own, said, saidAt = nil, nil, nil
end

local function Run()
  local now = GetTime()

  if own.phase == "bets" then
    local any, ready, news = false, true, false

    for _, seat in ipairs(own.seats) do
      any = any or next(seat.bets) ~= nil and seat.tip ~= nil
      ready = ready and seat.ready
    end

    if not any then
      -- everybody has taken everything back: the clock stands still again
      if own.til then
        own.til = nil
        All(format("g;%d;0", own.round), "g")
      end
    elseif not own.til then
      own.til = now + Def(own).time
      All(format("g;%d;%d", own.round, Def(own).time), "g")
    elseif now > own.til + GRACE or ready then
      Lock()
    end

    -- what somebody has put down, for all of the others
    if own and own.phase == "bets" and now - (own.newsAt or 0) > CHANGES then
      for _, seat in ipairs(own.seats) do
        if seat.news then
          seat.news, news = nil, true

          for _, other in ipairs(own.seats) do
            if other ~= seat then
              Send(other.name, format("u;%d;%s;%d;%s", own.round, seat.name, seat.ready and 1 or 0, Write(seat.bets)), "u" .. seat.name)
            end
          end
        end
      end

      own.newsAt = news and now or own.newsAt
    end
  elseif own.phase == "play" then
    if own.waits then
      Steps()
    else
      local moves = Moves()

      if moves then
        Step(moves)
      end
    end
  elseif own.phase == "over" and now >= own.nextAt then
    Open()
  end

  for index = #own.seats, 1, -1 do
    local seat = own.seats[index]

    if not seat.gone and seat.name ~= BN.name and now - seat.seen > DEAD then
      Goes(seat)
    end
  end

  if now - (own.beat or 0) > BEAT then
    own.beat = now
    All("p", "p")
  end

  Announce()
end

local ASKS = {}

function ASKS.sit(who, rest)
  local version, game, rules = match(rest, "^(%w+);(%a+);([%w%.%-]+)$")

  if not own or game ~= own.game then
    Send(who, "no;closed")
  elseif version ~= VERSION or rules ~= Def(own).Rules() then
    Send(who, "no;old")
  elseif Seat(who) then
    -- he has been away for a moment, and doesn't know any more that he sits here
    Goes((Seat(who)))
    Send(who, "no;again")
  elseif Free() == 0 then
    Send(who, "no;full")
  else
    own.seats[#own.seats + 1] = { name = who, bets = {}, was = {}, seen = GetTime() }
    Send(who, "ok;" .. own.game)
    Names()

    if own.phase == "bets" then
      Send(who, format("o;%d;%s", own.round, own.kept))

      for _, seat in ipairs(own.seats) do
        seat.news = next(seat.bets) and true or seat.news
      end

      if own.til then
        Send(who, format("g;%d;%d", own.round, max(1, floor(own.til - GetTime()))))
      end
    end
  end
end

function ASKS.b(who, rest)
  local seat = Seat(who)
  local round, tip, text = match(rest, "^(%d+);([^;]+);([^;]*)$")

  if seat and own.phase == "bets" and Whole(round) == own.round and #tip == 20 and match(tip, "^[%w%+%-%*/]+$") then
    local bets = Read(text, Def(own), own.kept, seat.was)

    -- one chain for each round: the first end that's said counts
    if bets and (not seat.tip or seat.tip == tip) then
      seat.tip, seat.bets, seat.news, own.betAt = tip, bets, true, GetTime()
    end
  end
end

function ASKS.e(who, rest)
  local seat = Seat(who)
  local round, ready = match(rest, "^(%d+);([01])$")

  if seat and own.phase == "bets" and Whole(round) == own.round then
    seat.news = seat.news or (seat.ready or false) ~= (ready == "1")
    seat.ready = ready == "1"
  end
end

function ASKS.l(who, rest)
  local seat = Seat(who)
  local round, step, number = match(rest, "^(%d+);(%d+);([^;]+)$")

  if seat and own.phase == "play" and own.waits and Whole(round) == own.round and Whole(step) == own.step and not seat.number and seat.tip and Print(number) == seat.tip then
    seat.number, seat.tip = number, number
  end
end

function ASKS.a(who, rest)
  local seat = Seat(who)
  local round, step, what = match(rest, "^(%d+);(%d+);(%a)$")

  if seat and own.phase == "play" and Whole(round) == own.round and not seat.want then
    for index, one in ipairs(own.list) do
      -- others may have gone on meanwhile, so an older step is fine, as long as he can still do it
      if one == seat and what ~= "t" and Whole(step) and Def(own).May(own.state, index, what) then
        seat.want = what
      end
    end
  end
end

function ASKS.hi(who)
  if not Seat(who) then
    Send(who, "x;gone", "x")
  end
end

function ASKS.bye(who)
  local seat = Seat(who)

  if seat then
    Goes(seat)
  end
end

-- Where you sit

local WHY = {
  closed = "That table is closed.",
  full = "That table is full.",
  old = "One of you has an older version. Update it, and you can play together.",
  again = "You were still sitting there. Try it once more.",
  late = "Your answer took too long, so the others went on without you. Your cowpies are back.",
  gone = "Whoever had the table is gone. Your cowpies are back.",
  silent = "Nobody answers at that table. It may be closed already.",
  lazy = "You haven't played for a while, so you got up from the table.",
  wrong = "Something at that table doesn't fit together, so you got up. Your cowpies are back.",
}

-- What comes back when you log out right now. As long as nobody knows how it ends that's everything, and in the middle of a hand it's lost.
local function Owes()
  local def, kept = Def(sits), sits.phase == "over" and sits.next or sits.kept
  local pays = sits.phase == "over" and sits.pays
  local bets = pays and pays.left or sits.bets
  local sum, stake, back = Sum(bets), 0, 0

  if def.Worth then
    sum, stake, back = def.Worth(bets, kept)
  end

  if pays then
    Casino.Owe(sits.game, pays.back + sum, pays.played + stake, pays.back + pays.played - pays.stake + back, sits.others)
  elseif sits.phase == "play" and sits.me and sits.step > 0 then
    Casino.Owe(sits.game, 0, sits.put + sits.extra, 0, sits.others)
  else
    Casino.Owe(sits.game, sum + sits.extra, stake, back, true)
  end
end

-- the round has been looked at long enough: the cowpies go where they belong
local function Paid()
  local pays = sits.pays

  if pays then
    sits.pays, sits.bets, sits.extra = nil, pays.left, 0
    Casino.Back(pays.back, sits.game)
    Owes()
    sits.won = pays.back - pays.stake
    sits.result = { won = sits.won, back = pays.back, stake = pays.stake }

    -- a throw of the dice can also decide nothing at all
    if pays.played > 0 then
      Casino.Count(sits.game, pays.played, pays.back + pays.played - pays.stake, sits.others)
      Casino.Joy(sits.won, pays.played)
      Casino.Sound(sits.won > 0 and "LOOTWINDOWCOINSOUND" or "igBackPackCoinCancel")
    end
  end

  sits.seen = true
  BN.Changed()
end

-- You get up. Everything that's still yours goes back into the purse.
local function Up(why)
  if sits.pays then
    Paid()
  end

  local game, bets, kept, held = sits.game, sits.bets, sits.phase == "over" and sits.next or sits.kept, Sum(sits.bets) + sits.extra
  local def, mine = Def(sits), sits.phase == "play" and sits.me
  local who = sits.who

  sits, home = nil, {}
  Casino.Owe(game, 0)
  Casino.Quiet(Tables.TURNS)

  -- at craps some bets have to stay until they're decided, so one goes on with them alone
  if held > 0 and not (not mine and def.Away and def.Away(bets, kept)) then
    Casino.Back(held, game)
  end

  if own and who == BN.name then
    Close("closed")
  end

  if why then
    Tell(WHY[why] or WHY.closed)
  end

  BN.Changed()
end

-- something isn't the way it has to be
local function Wrong()
  Send(sits.who, "bye")
  Up("wrong")
end

local function Later(round)
  return Whole(round) == sits.round
end

local TELLS = {}

function TELLS.ok(rest)
  if sits.waits and rest == sits.game then
    sits.waits, sits.phase = nil, "looks"
    BN.Changed()
  end
end

function TELLS.no(rest)
  if sits.waits then
    if rest == "closed" or rest == "full" then
      open[sits.who] = nil
    end

    Up(rest)
  end
end

function TELLS.x(rest)
  if rest == "closed" then
    open[sits.who] = nil
  end

  Up(rest)
end

function TELLS.n(rest)
  sits.names = {}

  for name in gmatch(rest .. ",", "([^,]*),") do
    name = Clean(name)

    if name ~= "" and #sits.names < SEATS then
      sits.names[#sits.names + 1] = name
    end
  end

  for name in pairs(sits.shown) do
    local there = false

    for _, other in ipairs(sits.names) do
      there = there or other == name
    end

    sits.shown[name] = there and sits.shown[name] or nil
  end

  BN.Changed()
end

local function SayBets()
  if sits.phase == "bets" and (next(sits.bets) or sits.tip) then
    sits.chain = sits.chain or Chain(Def(sits).chain)
    sits.tip = sits.chain[#sits.chain]
    sits.sent[Write(sits.bets)], sits.sentAt, sits.dirty = true, GetTime(), nil
    Send(sits.who, format("b;%d;%s;%s", sits.round, sits.tip, Write(sits.bets)), "b")
  end
end

local function SayReady(on)
  if sits.ready ~= on then
    sits.ready = on
    Send(sits.who, format("e;%d;%d", sits.round, on and 1 or 0), "e")
  end
end

-- a new round
function TELLS.o(rest)
  local round, kept = match(rest, "^(%d+);(%w*)$")

  round = Whole(round)

  if not round or sits.waits then
    return
  end

  if sits.phase == "play" and sits.me then
    -- the last one hasn't come to an end here
    return Wrong()
  elseif sits.pays then
    Paid()
  end

  -- whoever was there knows what has to stay
  if sits.next and kept ~= sits.next then
    return Wrong()
  end

  sits.round, sits.kept, sits.next, sits.phase, sits.til = round, kept, nil, "bets", nil
  sits.list, sits.state, sits.me, sits.step, sits.extra, sits.put = {}, nil, nil, 0, 0, 0
  sits.chain, sits.tip, sits.sent, sits.ready, sits.asks, sits.notes, sits.sum, sits.heard = nil, nil, {}, nil, nil, {}, nil, nil
  sits.was, sits.shown = {}, {}

  for field, chips in pairs(sits.bets) do
    sits.was[field] = chips
  end

  if sits.leaves then
    Send(sits.who, "bye")
    return Up()
  end

  Owes()
  SayBets()
  BN.Changed()
end

function TELLS.g(rest)
  local round, seconds = match(rest, "^(%d+);(%d+)$")

  if Later(round) and sits.phase == "bets" then
    seconds = Whole(seconds) or 0
    sits.til = seconds > 0 and GetTime() + min(120, seconds) or nil
    BN.Changed()
  end
end

function TELLS.u(rest)
  local round, name, ready, text = match(rest, "^(%d+);([^;]+);([01]);([^;]*)$")

  if Later(round) and sits.phase == "bets" and name ~= BN.name then
    -- only for the eyes: what counts comes with the k
    sits.shown[Clean(name)] = { bets = Read(text, { Field = Def(sits).Known, Fine = Def(sits).Fine, Keeps = function() end }, sits.kept) or {}, ready = ready == "1" }
    BN.Changed()
  end
end

-- somebody's bets, as they count
function TELLS.k(rest)
  local round, index, count, name, tip, text = match(rest, "^(%d+);(%d+);(%d+);([^;]+);([^;]+);([^;]*)$")

  index, count = Whole(index), Whole(count)

  if not Later(round) or sits.phase ~= "bets" or not index or index ~= #sits.list + 1 or not count or count > SEATS or index > count or name ~= Clean(name) then
    return
  end

  local bets = Read(text, { Field = Def(sits).Known, Fine = Def(sits).Fine, Keeps = function() end }, sits.kept)

  if not bets or not next(bets) or #tip ~= 20 then
    return Wrong()
  end

  if name == BN.name then
    if sits.me or tip ~= sits.tip or not sits.sent[Write(bets)] then
      return Wrong()
    end

    sits.me = index

    -- what was changed when it was too late isn't on the table
    local before = Sum(sits.bets)

    sits.bets, sits.put = bets, Sum(bets)

    if before > sits.put then
      Casino.Back(before - sits.put)
    elseif before < sits.put and not Casino.Stake(sits.put - before) then
      return Wrong()
    end
  end

  sits.list[index] = { name = name, tip = tip, bets = bets }
  sits.notes[index] = name .. ";" .. tip .. ";" .. Write(bets)

  if index == count then
    sits.phase, sits.step, sits.til, sits.dirty = "play", 0, nil, nil
    -- somebody else is in this round: for a contest it doesn't count
    sits.others = count > 1 or sits.who ~= BN.name
    sits.state = Def(sits).New(sits.list, sits.kept)
    sits.lockedAt, sits.turnAt = GetTime(), GetTime()
    sits.missed = next(sits.bets) and not sits.me or nil
    Owes()
    BN.Changed()
  end
end

-- a step: who does what. Only when that's certain everybody says his next number.
function TELLS.s(rest)
  local round, step, moves = match(rest, "^(%d+);(%d+);([%w%*,]+)$")

  step = Whole(step)

  if not Later(round) or sits.phase ~= "play" then
    return
  elseif step ~= sits.step + 1 or sits.moves then
    return sits.me and Wrong() or nil
  end

  local def = Def(sits)
  local asks = def.Ask(sits.state)

  if asks then
    if moves ~= asks then
      return Wrong()
    end
  elseif asks == false or moves == "*" then
    return Wrong()
  else
    local list = ReadMoves(moves)

    for index, what in pairs(list) do
      if not sits.list[index] or not def.Turns(sits.state, index) or what ~= "t" and not def.May(sits.state, index, what) then
        return Wrong()
      end
    end

    -- nobody else moves for you, and nobody passes you over before your time is up
    local mine = sits.me and list[sits.me]

    if mine and mine ~= sits.asks and not (mine == "t" and (GetTime() - sits.turnAt > EARLY or step >= def.chain - 1)) then
      return Wrong()
    end

    if mine and sits.asks and mine ~= sits.asks then
      -- it came too late, so what was put down for it is yours
      Casino.Back(sits.asked)
      sits.extra = sits.extra - sits.asked
    end

    if mine then
      sits.asks, sits.asked = nil, nil
    end
  end

  sits.moves = moves

  if sits.me then
    local number = sits.chain[#sits.chain - step]

    if not number then
      return Wrong()
    end

    Send(sits.who, format("l;%d;%d;%s", sits.round, step, number))
  end
end

-- the numbers of everybody: here it's known how it goes on
function TELLS.w(rest)
  local round, step, text = match(rest, "^(%d+);(%d+);([^;]+)$")

  if not Later(round) or sits.phase ~= "play" then
    return
  elseif Whole(step) ~= sits.step + 1 or not sits.moves then
    return Wrong()
  end

  local def, numbers, index = Def(sits), {}, 0

  for number in gmatch(text .. ",", "([^,]*),") do
    local one = sits.list[index + 1]

    index = index + 1

    if not one or number ~= "-" and (one.out or Print(number) ~= one.tip) then
      return Wrong()
    elseif number == "-" then
      one.out = true

      -- but your number was on its way
      if index == sits.me then
        for _, name in ipairs(sits.names) do
          if name ~= sits.who and name ~= BN.name then
            Send(name, format("z;%d;!", sits.round))
          end
        end

        Send(sits.who, "bye")

        return Up("late")
      end
    else
      one.tip, numbers[#numbers + 1] = number, number
    end
  end

  if index ~= #sits.list or #numbers == 0 then
    return Wrong()
  end

  sits.step = sits.step + 1
  sits.notes[#sits.notes + 1] = sits.moves .. ";" .. text

  def.Play(sits.state, ReadMoves(sits.moves), Draws(sits.round, sits.step, numbers))
  sits.moves, sits.turnAt = nil, sits.me and ReadMoves(sits.moves)[sits.me] and GetTime() or sits.step == 1 and GetTime() or sits.turnAt

  if def.Ask(sits.state) == false then
    sits.phase, sits.seen, sits.overAt = "over", nil, GetTime()
    sits.payAt = GetTime() + def.Takes(sits.state)
    sits.next = def.Keep(sits.state)

    if sits.me then
      local stake, back, left, played = def.Pay(sits.state, sits.me)

      sits.pays = { stake = stake, back = back, left = left, played = played or stake }
      -- the last bets, for the next time
      sits.last = sits.list[sits.me].bets
    end

    sits.sum = Print(concat(sits.notes, "|"))

    for _, name in ipairs(sits.names) do
      if name ~= sits.who and name ~= BN.name and sits.who ~= BN.name then
        Send(name, format("z;%d;%s", sits.round, sits.sum))
      end
    end
  end

  Owes()

  if sits.heard then
    for name, sum in pairs(sits.heard) do
      Tables.Compare(name, sum)
    end
  end


  if Casino.Views[sits.game].went then
    BN.Safe(Casino.Views[sits.game].went, sits)
  end

  BN.Changed()
end

function TELLS.p() end

-- What another guest has seen. It has to be the same as here.
function Tables.Compare(name, sum)
  if sum == "!" then
    sits.doubt = BN.Speak("%s was passed over, but says that the answer was on its way. If that happens again, better leave this table.", name)
  elseif sits.sum and sum ~= sits.sum then
    sits.doubt = BN.Speak("%s has seen something else than you. Better leave this table.", name)
  end
end

local function Peer(who, rest)
  local round, sum = match(rest, "^(%d+);(%S+)$")
  local there = false

  for _, name in ipairs(sits.names) do
    there = there or name == who
  end

  -- somebody who was passed over has lost his seat by now
  for _, one in ipairs(sits.list) do
    there = there or one.name == who
  end

  if there and Later(round) and #sum <= 20 then
    if sits.sum or sum == "!" then
      Tables.Compare(who, sum)
      BN.Changed()
    else
      sits.heard = sits.heard or {}
      sits.heard[who] = sum
    end
  end
end

-- a word of somebody, after it has come in one piece
local function Hear(who, text)
  local word, rest = match(text, "^(%l+);?(.*)$")

  if not word then
    return
  end

  if word == "t" then
    Tables.Heard(who, rest)
  elseif word == "z" then
    if sits then
      Peer(who, rest)
    end
  elseif TELLS[word] then
    if sits and sits.who == who then
      sits.heardAt = GetTime()
      TELLS[word](rest)
    end
  elseif ASKS[word] then
    if own then
      local seat = Seat(who)

      if seat then
        seat.seen = GetTime()
      end

      ASKS[word](who, rest)
    elseif word == "sit" then
      Send(who, "no;closed")
    elseif word == "hi" then
      Send(who, "x;gone", "x")
    end
  end
end

local function Take(who, text)
  local now, one = GetTime(), lines[who]

  if not one or now - one.since > 10 then
    one = { since = now, count = 0 }
    lines[who] = one
  end

  one.count = one.count + 1

  if one.count > FAIR * (sits and sits.who == who and 3 or 1) then
    return
  end

  local half = halves[who]

  if sub(text, 1, 1) == "+" then
    half = half or { count = 0, text = "" }
    half.count, half.text = half.count + 1, half.text .. sub(text, 2)
    halves[who] = half.count < PIECES and half or nil
  else
    halves[who] = nil
    Hear(who, (half and half.text or "") .. text)
  end
end

-- For the pages

-- where you sit, or nil. game: only when it's this one
function Tables.At(game)
  return sits and not sits.waits and (not game or sits.game == game) and sits or nil
end

-- "own", "guest", "waits" for an answer, or nil, and which game
function Tables.Where()
  return sits and (sits.waits and "waits" or sits.who == BN.name and "own" or "guest") or nil, sits and sits.game
end

-- can bets be put down right now?
function Tables.Bets()
  return sits ~= nil and sits.phase == "bets" and not sits.leaves and (not sits.til or GetTime() < sits.til)
end

-- What lies on the table: everybody's name and bets, yours first
function Tables.Shown()
  local list = {}

  for _, name in ipairs(sits and sits.names or {}) do
    local one = { name = name, bets = {}, me = name == BN.name or nil }

    if sits.phase == "play" or sits.phase == "over" then
      for index, other in ipairs(sits.list) do
        if other.name == name then
          one.bets, one.seat, one.out = other.bets, index, other.out
        end
      end
    elseif one.me then
      one.bets, one.ready = sits.bets, sits.ready
    elseif sits.shown[name] then
      one.bets, one.ready = sits.shown[name].bets, sits.shown[name].ready
    end

    table.insert(list, one.me and 1 or #list + 1, one)
  end

  return list
end

local function Changes()
  sits.dirty = true
  SayReady(false)
  Owes()
  BN.Changed()
end

-- one more chip on a field: true, or false when there aren't enough, or nil when that isn't possible now
function Tables.Put(field, chips)
  if not Tables.Bets() or not Def(sits).Field(field, sits.kept) then
    return nil
  end

  local most = Def(sits).Most and Def(sits).Most(sits.bets, field, sits.kept)

  if most then
    chips = min(chips, most - (sits.bets[field] or 0))
  end

  if chips < 1 then
    return nil
  elseif Sum(sits.bets) + chips > MOST or not Casino.Stake(chips) then
    return false
  end

  sits.bets[field] = (sits.bets[field] or 0) + chips
  Changes()

  return true
end

function Tables.Take(field, chips)
  local there = sits and sits.bets[field] or 0

  if Tables.Bets() and there > 0 and not Def(sits).Keeps(field, sits.kept) then
    chips = min(chips, there)
    sits.bets[field] = there > chips and there - chips or nil
    Casino.Back(chips)
    Changes()

    return true
  end
end

function Tables.CanClear()
  for field in pairs(sits and sits.bets or {}) do
    if not Def(sits).Keeps(field, sits.kept) then
      return true
    end
  end

  return false
end

function Tables.Clear()
  if Tables.Bets() then
    for field, chips in pairs(sits.bets) do
      if not Def(sits).Keeps(field, sits.kept) then
        sits.bets[field] = nil
        Casino.Back(chips)
      end
    end

    Changes()
  end
end

-- the bets of the last round that aren't there any more
local function Missing()
  local list, def = {}, Def(sits)

  for field, chips in pairs(sits.last or {}) do
    -- where bets stay for several rounds the ones that are still there don't stand in the way
    if def.Worth and not sits.bets[field] and def.Field(field, sits.kept) and not def.Most(sits.bets, field, sits.kept) or not def.Worth and not next(sits.bets) then
      list[field] = chips
    end
  end

  return list
end

-- the bets of the last round once more, or the ones that are there twice
function Tables.CanAgain()
  local sum = Tables.Bets() and Sum(Missing()) or 0

  return sum > 0 and sum <= Casino.Chips()
end

function Tables.Again()
  if Tables.CanAgain() then
    for field, chips in pairs(Missing()) do
      Tables.Put(field, chips)
    end
  end
end

function Tables.CanDouble()
  local sum = sits and Sum(sits.bets) or 0

  return Tables.Bets() and sum > 0 and sum <= Casino.Chips()
end

function Tables.Double()
  if Tables.CanDouble() then
    local list = {}

    for field, chips in pairs(sits.bets) do
      list[field] = chips
    end

    for field, chips in pairs(list) do
      Tables.Put(field, chips)
    end
  end
end

-- you have all that you want: when everybody says so it goes on right away
function Tables.Ready()
  if Tables.Bets() and next(sits.bets) and not sits.ready then
    if sits.dirty then
      SayBets()
    end

    SayReady(true)
    BN.Changed()
  end
end

-- can you do that now? what: see TableGames.lua
function Tables.May(what)
  if not sits or sits.phase ~= "play" or not sits.me or sits.asks or sits.moves and ReadMoves(sits.moves)[sits.me] or not Def(sits).May(sits.state, sits.me, what) then
    return false
  end

  return Def(sits).Costs(sits.state, sits.me, what) <= Casino.Chips()
end

function Tables.Do(what)
  if Tables.May(what) then
    local costs = Def(sits).Costs(sits.state, sits.me, what)

    if costs > 0 and not Casino.Stake(costs) then
      return
    end

    sits.asks, sits.asked, sits.extra = what, costs, sits.extra + costs
    Owes()
    Send(sits.who, format("a;%d;%d;%s", sits.round, sits.step, what))
    Casino.Quiet(Tables.TURNS)
    BN.Changed()
  end
end

-- how much time there is for your move, in seconds, or nil when it isn't yours
function Tables.Left()
  return sits and sits.phase == "play" and sits.me and not sits.asks and Def(sits).Turns(sits.state, sits.me) and max(0, sits.turnAt + TURN - GetTime()) or nil
end

-- You get up: right away, or after the round that's on. Nobody loses anything by that.
function Tables.Leave()
  if not sits then
    return
  end

  -- the one with the table waits for the others, too
  local busy = sits.phase == "play" and (sits.me or sits.who == BN.name)

  if busy then
    sits.leaves = true
    BN.Changed()
  else
    Send(sits.who, "bye")
    Up()
  end
end

local function New(who, game)
  message = nil

  if Tables.GAMES[game].Sits then
    Tables.GAMES[game].Sits()
  end

  sits = { who = who, game = game, waits = GetTime() + ANSWER, heardAt = GetTime(), beat = GetTime(), at = GetTime(), playedAt = GetTime(), phase = "waits", names = {}, shown = {}, list = {}, notes = {}, sent = {}, bets = {}, was = {},
    extra = 0, put = 0, step = 0, round = 0, kept = "" }
  Send(who, format("sit;%s;%s;%s", VERSION, game, Tables.GAMES[game].Rules()))
  BN.Changed()
end

-- a round of your own is still on, or you sit somewhere else
function Tables.Can(game)
  return not sits and not own and not (Casino.Views[game].alone and Casino.Views[game].alone())
end

function Tables.Open(game)
  if Tables.Can(game) then
    own = { game = game, kept = "", round = random(1, 90000), phase = "bets", seats = {}, betAt = GetTime() }
    New(BN.name, game)

    return true
  end

  return false
end

function Tables.Join(name)
  local one = open[name]

  if one and Tables.Can(one.game) then
    New(name, one.game)

    return true
  end

  return false
end

-- The open tables

function Tables.List(game)
  local list = {}

  for name, one in pairs(open) do
    if GetTime() - one.at < OLD and one.game == game and name ~= BN.name then
      list[#list + 1] = { name = name, game = one.game, free = one.free, players = one.players }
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

function Tables.Heard(who, text)
  local letter, free, players, rules = match(text, "^(%a);(%d+);(%d+);([%w%.%-]+)")
  local game

  for name, def in pairs(Tables.GAMES) do
    game = def.letter == letter and rules == def.Rules() and name or game
  end

  free, players = Whole(free), Whole(players)
  open[who] = game and free and free > 0 and free < SEATS and players and players > 0 and players <= SEATS and { game = game, free = free, players = players, at = GetTime() } or nil
  BN.Changed()
end

-- who has a table? Everybody who opens the page asks that, but not again and again
function Tables.Ask()
  if GetTime() - askedAt > ASK then
    askedAt = GetTime()
    Channel.Want()
    Channel.Say("ctq;?")
    BN.After(WAIT + 0.1, BN.Changed)
  end
end

function Tables.Asking()
  return GetTime() - askedAt < WAIT
end

Channel.On("ctq", function(_, who)
  if own and Free() > 0 then
    BN.After(random() * 2, function()
      if own and Free() > 0 then
        Send(who, format("t;%s;%d;%d;%s", Def(own).letter, Free(), Players(), Def(own).Rules()), "t")
      end
    end)
  end
end)

Channel.On("ct", function(rest, who)
  Tables.Heard(who, rest)
end)

-- somebody can't be reached any more
local function Lost(name)
  if open[name] then
    open[name] = nil
    BN.Changed()
  end

  for index = #outbox, 1, -1 do
    if lower(outbox[index][1]) == lower(name) then
      table.remove(outbox, index)
    end
  end

  halves[name] = nil

  if own and Seat(name) and lower(name) ~= lower(BN.name) then
    Goes((Seat(name)))
  end

  if sits and sits.who ~= BN.name and lower(sits.who) == lower(name) then
    Up(sits.waits and "silent" or "gone")
  end
end

Channel.OnLeft(Lost)

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, who)
  if prefix == PREFIX and way == "WHISPER" and who and who ~= "" and who ~= BN.name and type(text) == "string" and BN.Switch.On("casino") then
    Take(who, text)
  end
end)

-- your move, and you don't look: a note says so
Tables.TURNS = "It's your turn at the blackjack table"

local function Mind()
  local left = Tables.Left()

  if left and not BN.PageOpen("casino") then
    -- whoever gets up doesn't want to be asked
    local key = sits.round .. ":" .. sits.step

    if sits.minded ~= key and not sits.leaves and left > 3 then
      sits.minded = key
      Casino.Sound("igPlayerInvite")
      Casino.Notice(Tables.TURNS, BN.Speak("You have %d seconds", max(1, floor(left))), "To the table", function() BN.OpenPage("casino", sits and sits.game or nil) end, "Not now")
    end
  elseif sits.minded then
    sits.minded = nil
    Casino.Quiet(Tables.TURNS)
  end

  if left and sits.leaves and Tables.May("s") then
    Tables.Do("s")
  end
end

local function Sit()
  local now = GetTime()
  local looks = BN.PageOpen("casino")

  if not BN.Switch.On("casino") then
    Send(sits.who, "bye")
    return Up()
  end

  if sits.waits then
    if now > sits.waits then
      Send(sits.who, "bye")
      open[sits.who] = nil
      Up("silent")
    end

    return
  end

  if sits.phase == "over" and not sits.seen and now >= sits.payAt then
    Paid()
  end

  if sits.leaves and (sits.phase == "over" and sits.seen or sits.phase == "looks") then
    Send(sits.who, "bye")
    return Up()
  end

  if sits.phase == "bets" then
    if sits.dirty and now - (sits.sentAt or 0) > CHANGES then
      SayBets()
    end

    -- nobody has to wait for somebody who isn't looking
    if not looks and not sits.ready then
      SayReady(true)
      sits.closed = true
    elseif looks and sits.closed then
      sits.closed = nil
      SayReady(false)
    end
  end

  if looks or next(sits.bets) then
    sits.playedAt = now
  end

  Mind()

  if sits.who == BN.name then
    if own and Players() < 2 and now - sits.playedAt > EMPTY then
      Up("lazy")
    elseif own and now - own.betAt > LAZY * 3 and not looks then
      Up("lazy")
    end
  elseif now - sits.heardAt > DEAD then
    Lost(sits.who)
  elseif now - sits.playedAt > LAZY then
    Send(sits.who, "bye")
    Up("lazy")
  elseif now - sits.beat > BEAT then
    sits.beat = now
    Send(sits.who, "hi", "hi")
  end
end

local function Work()
  -- the lines to yourself, and what they bring with them
  for _ = 1, 40 do
    local text = table.remove(home, 1)

    if not text then
      break
    end

    BN.Safe(Hear, BN.name, text)
  end

  if outbox[1] then
    Post()
  end

  if own then
    BN.Safe(Run)
  end

  if sits then
    BN.Safe(Sit)
  end
end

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

  BN.Every(PACE, Work)
end)
