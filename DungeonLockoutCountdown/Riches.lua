-- Who has won the most at the tables, and who's in front in a contest. Everybody who plays in the Cowsino says it behind the greeting in the hidden channel of Moophisto's addons (Herd.lua): so many are
-- really theirs, their biggest win, and how they look. The purse is one for all characters of an account, so each account has a mark of its own, five letters by chance, and is on the list once, with the
-- character that was heard last.
--
-- The net winnings are what counts: all that has come back from the tables, less all that was put on them. So what Moophisto gives, what dungeons and raids bring, the shop and debts have nothing to do with
-- it. They're counted from version 1.5.5 on, for everybody from zero.
--
-- A contest is a stretch of time that Moophisto sets, with his seal under it, see Bell.lua. Every addon counts the net winnings from its beginning, and at its end that number stays where it is, so the list
-- can still be read the next days. What one wins from other players at poker doesn't count for it: two friends could hand their cowpies to each other.
--
-- The greeting only comes every ten or twenty minutes. So those who are in the Cowsino hear of a round right after it, and of a new biggest win and of a new debt everybody does:
--   cowbig;<the same words as behind the greeting>;<debt>;<net winnings>;?
-- The net winnings are words of their own, because older versions don't know them: net.rounds.staked.contest.net.rounds.staked.sign, the last three numbers for that contest. They only know zero and more. So
-- how far somebody is below zero, in all and in the contest, comes in two more numbers behind them, since version 1.5.7. In a contest everybody who has played is on the list, also those who are behind.
--
-- Nobody can look into the purse of somebody else, so the others have to believe what an addon says. Four letters behind the numbers keep lines out that somebody types by hand. Whoever has changed the addon
-- itself can still say what he likes, and for him there's Moophisto: his addon keeps the steps of everybody's numbers and tells him what can't be right, and he takes an account off the lists. Everybody's
-- addon hears of that with his seal under it, see Bell.lua.

local _, BN = ...

local Casino, Channel, Tokens, Wardrobe = BN.Casino, BN.Channel, BN.Tokens, BN.Wardrobe
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, gmatch, match, sub = string.byte, string.gmatch, string.match, string.sub

local ABC = "0123456789abcdefghijklmnopqrstuvwxyz"
local KEEP, MANY = 21 * 86400, 200      -- so long somebody stays on the list without a word, and so many are kept
local TOP = 25                          -- so many are shown
local MOST = 2000000000
local SALT = "Not a single cowpie more. "
local THROWN = 150                      -- so many accounts at most are off the lists
local CALM, AGAIN = 20, 5 * 86400       -- seconds until Moophisto's addon tells the others, all of his clicks at once, and when it says the same list once more for those who are new
local ROOM = 45                         -- seconds until those in the Cowsino hear of your purse again while you play. A new biggest win they hear at once.
local NEWS, LATER, MORE = 60, 300, 1.1  -- and everybody else: at most so often when it's at least so many times the last one, and a bit later when it isn't
local SEARCH = 30                       -- seconds between two searches for the debt of the same player, see Small
local SHOWN, NEWEST = 45 * 86400, 7 * 86400     -- so long the list of a contest that's over can be seen, and so long it's the first one that comes up
local STEPS = 40                        -- so many steps of an account Moophisto can look at
local RACE = 90                         -- seconds between two words about your place in a contest
local STILL = 300                       -- and so often it's said again although nothing has changed, for those who have just come online
local OWES = 12                         -- and between two about what you owe
local RISK, PART, BIG = 30, 0.1, 1000   -- a round of a contest is said before it's known how it ends: at most so often, and only when it's for such a part of your cowpies, and for so many
local SPEED, SLACK = 1, 30              -- nobody plays more rounds a second, and so many may come on top of that

local Riches = {}

BN.Riches = Riches

-- the lists: what they go by, and their words
Riches.LISTS = { { "cup", "Contest" }, { "net", "Net winnings" }, { "best", "Biggest win" }, { "debt", "Biggest Moogenerates" } }

local first                             -- whose account is at the top right now, so that it can be said when somebody else is
local room, news = { best = 0, at = -999 }, { best = 0, at = -999, net = 0, debt = nil }     -- the biggest win that those in the Cowsino know of, and the one that everybody else does
local risk = { at = -999 }              -- { at, game, stake }: a round that the others have heard of already
local tried = {}                        -- name -> { words, the debt that fits to them or false, when }

local function Store()
  return BN.Under(BN.db, "casino")
end

-- a number in few letters, and back
local function Short(number)
  local text = ""

  number = max(0, min(floor(number), MOST))

  repeat
    local digit = number % 36

    text = sub(ABC, digit + 1, digit + 1) .. text
    number = floor(number / 36)
  until number == 0

  return text
end

local function Long(text)
  return min(tonumber(text, 36) or 0, MOST)
end

Riches.Short, Riches.Long = Short, Long

-- one more letter goes into the two sums, and what becomes of them in the end
local function Stir(one, two, index, letter)
  return (one * 131 + letter) % 1679611, (two * 137 + letter * index) % 1679609
end

local function Done(one, two)
  return (one * 3 + two) % 1679616
end

local function Stirred(text)
  local one, two = 7, 11

  for index = 1, #text do
    one, two = Stir(one, two, index, byte(text, index))
  end

  return one, two
end

-- Four letters that only fit to these words from this name
function Riches.Sign(name, text)
  local sum, word = Done(Stirred(SALT .. name .. ";" .. text)), ""

  for _ = 1, 4 do
    local digit = sum % 36

    word = word .. sub(ABC, digit + 1, digit + 1)
    sum = floor(sum / 36)
  end

  return word
end

-- Up to version 1.5.3 nobody said in his greeting that he owes less than the first level, but it was in his four letters. So such a line didn't seem to fit, and those who had borrowed a little were on nobody's
-- list. Here all debts below that level are tried, digit by digit. Gives back the one that fits, or nil.
local function Small(name, words, sign)
  local last, now = tried[name], GetTime()

  if last and last[1] == words .. sign then
    return last[2] or nil
  elseif last and now - last[3] < SEARCH then
    return nil
  end

  local text, goal = SALT .. name .. ";" .. words .. ".", 0

  for place = 4, 1, -1 do
    goal = goal * 36 + tonumber(sub(sign, place, place), 36)
  end

  local function Try(one, two, index, debt)
    for digit = debt == 0 and 1 or 0, 9 do
      local more = debt * 10 + digit

      if more >= Tokens.STEP then
        return nil
      end

      local a, b = Stir(one, two, index, 48 + digit)
      local found = Done(a, b) == goal and more or more * 10 < Tokens.STEP and Try(a, b, index + 1, more) or nil

      if found then
        return found
      end
    end
  end

  local one, two = Stirred(text)
  local found = Try(one, two, #text + 1, 0)

  tried[name] = { words .. sign, found or false, now }

  return found
end

-- the mark of this account
function Riches.Mark()
  local store = Store()

  if not store.mark then
    local text = ""

    for _ = 1, 5 do
      local digit = random(36)

      text = text .. sub(ABC, digit, digit)
    end

    store.mark = text
  end

  return store.mark
end

-- So many are really yours. What lies in front of you on a poker table is yours, too.
function Riches.Own()
  local chips = Casino.Chips()

  return max(0, chips + (tonumber(BN.Under(Store(), "owed").poker) or 0) - Tokens.Debt() - (Store().minted or 0))
end

-- the most that one round has ever brought you
function Riches.Best()
  local best = 0

  for _, one in pairs(BN.Under(Store(), "games")) do
    best = max(best, one.best or 0)
  end

  return best
end

-- The net winnings

-- all rounds of all games: how many, what was put in and what came back. house: without those against other players
local function Sums(house)
  local rounds, staked, back = 0, 0, 0

  for _, one in pairs(BN.Under(Store(), "games")) do
    local theirs = house and one.others or {}

    rounds = rounds + (one.rounds or 0) - (theirs.rounds or 0)
    staked = staked + (one.staked or 0) - (theirs.staked or 0)
    back = back + (one.back or 0) - (theirs.back or 0)
  end

  return { net = back - staked, rounds = rounds, staked = staked }
end

local function Since(from, to)
  return to.net - (from.net or 0), to.rounds - (from.rounds or 0), to.staked - (from.staked or 0)
end

-- won minus lost, in how many rounds, and what was put in for that
function Riches.Net()
  local from = Store().netfrom

  if type(from) ~= "table" then
    return 0, 0, 0
  end

  return Since(from, Sums())
end

-- the contest: { number, from, til, prizes = { 100, 50, 25 }, base = what it was when it began for you, last = and when it was over }, or nil. over: also one that has ended
function Riches.Cup(over)
  local cup = BN.db and Store().cup

  if type(cup) ~= "table" or time() > cup.til + (over and SHOWN or 0) then
    return nil
  end

  return cup, cup.til - time()
end

-- It's over: from now on nothing counts for it any more. Asked before every round is booked, so the last one that counts is the last one before the end.
function Riches.CupEnds()
  local cup = Store().cup

  if type(cup) == "table" and not cup.last and time() >= cup.til then
    cup.last = Sums(true)
    -- whoever owes Moophisto the most at the end, as far as you've heard
    cup.owes = Riches.Owes()
    news.at = -999
    BN.Changed()
  end
end

-- your net winnings in the contest, rounds and what was put in
function Riches.CupNet()
  local cup = Riches.Cup(true)

  if not cup then
    return 0, 0, 0
  end

  return Since(cup.base, cup.last or Sums(true))
end

-- is the contest still what one wants to see first?
function Riches.CupFresh()
  local cup = Riches.Cup(true)

  return cup ~= nil and time() - cup.til < NEWEST
end

-- the biggest Moogenerate right now, or how it was when the contest was over: { name, how much }, or nil. Moophisto may have been offline then, so for him it's what the others have told, see Scores.lua.
function Riches.Owes(cup)
  if cup and cup.last then
    local told, times = BN.Scores.Owes()

    return told and (times > 1 or not cup.owes) and told or cup.owes
  end

  local one = Riches.List("debt")[1]

  return one and { one.name, one.value } or nil
end

-- how many are in the contest, as far as you've heard, and how many of them have played for it
function Riches.CupCount()
  local cup = Riches.Cup(true)
  local all, played = 0, 0

  for _, one in pairs(cup and BN.Under(Store(), "rich") or {}) do
    if type(one.cup) == "table" and one.cup.number == cup.number then
      all, played = all + 1, played + ((one.cup.rounds or 0) > 0 and 1 or 0)
    end
  end

  return all, played
end

-- Moophisto has begun one. text: "from.until.first.second.third.hour", the hour by the clock of the realm. more: how many DP the biggest Moogenerate gets, or nothing
function Riches.CupBegins(number, text, more)
  local store = Store()
  local from, til, one, two, three, hour = match(text or "", "^(%d+)%.(%d+)%.(%d+)%.(%d+)%.(%d+)%.(%d+)$")

  if not from or number <= (type(store.cup) == "table" and tonumber(store.cup.number) or 0) then
    return
  end

  store.cup = { number = number, from = tonumber(from), til = tonumber(til), prizes = { tonumber(one), tonumber(two), tonumber(three) }, hour = tonumber(hour) % 24, base = Sums(true),
    fourth = tonumber(match(more or "", "^%d+$")) }
  -- whoever comes online after its end hasn't won anything
  Riches.CupEnds()
  BN.Changed()
end

-- a note says once that there's one, but not in a fight
local function Invite()
  local cup = Riches.Cup()

  if cup and not cup.told and BN.Switch.On("casino") and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") then
    cup.told = true

    if not BN.Bell.Boss() then
      Casino.Notice("A contest in the Cowsino!", BN.Speak("Most net winnings until %s realm time", Riches.CupTime(cup)), "To the Cowsino", function() BN.OpenPage("casino", "riches") end, "Later")
    end
  end
end

-- "7:00 AM": when it's over, by the clock of the realm
function Riches.CupTime(cup)
  return ("%d:00 %s"):format((cup.hour + 11) % 12 + 1, cup.hour < 12 and "AM" or "PM")
end

-- your numbers for others: net winnings, rounds and what was put in, the contest, and the same three for that
local function Standing()
  local net, rounds, staked = Riches.Net()
  local won, times, put = Riches.CupNet()
  local cup = Riches.Cup(true)

  if BN.Bell.Boss() then
    return 0, 0, 0, 0, 0, 0, 0
  end

  -- a round that they've heard of, and it isn't over yet
  if risk.stake then
    net, rounds, staked = net - risk.stake, rounds + 1, staked + risk.stake

    if cup and not cup.last then
      won, times, put = won - risk.stake, times + 1, put + risk.stake
    end
  end

  return net, rounds, staked, cup and cup.number or 0, won, times, put
end

-- words for others, see above
function Riches.NetWords()
  local words = {}

  for index, number in ipairs({ Standing() }) do
    words[index] = Short(number)
  end

  local text = table.concat(words, ".")

  return text .. "." .. Riches.Sign(BN.name, Riches.Mark() .. "." .. text)
end

-- and how far below zero that is, in all and in the contest
function Riches.Minus()
  local net, _, _, _, won = Standing()

  return Short(-net) .. "." .. Short(-won)
end

-- "mark.own.best.sign", for the lines of the Cowsino, and with your looks for the greeting
function Riches.Words(looks)
  local boss = BN.Bell.Boss()
  local words = Riches.Mark() .. "." .. Short(boss and 0 or Riches.Own()) .. "." .. Short(boss and 0 or Riches.Best())

  return words .. "." .. Riches.Sign(BN.name, words .. "." .. Tokens.Debt()) .. (looks and "." .. Wardrobe.Of(BN.name) or "")
end

-- to everybody who has one of Moophisto's addons
local function Tell()
  news.best, news.at, news.net, news.debt = Riches.Best(), GetTime(), (Riches.CupNet()), Tokens.Debt()
  MooHerd:Tell(function()
    return "cowbig;" .. Channel.Sober(Riches.Words(true)) .. ";" .. Tokens.Debt() .. ";" .. Channel.Sober(Riches.NetWords()) .. ";" .. Channel.Sober(Riches.Minus()) .. ";?"
  end)
end

Riches.Tell = Tell

-- A big round of a contest is on. The others hear of it as if it was lost, before anybody knows how it ends: whoever ends his game by force after a loss, so that nothing of it gets saved, comes back with
-- fewer rounds than they've heard of.
function Riches.Risk(game, stake, others)
  local now = GetTime()

  if risk.game == game then
    risk.stake = stake > 0 and stake or nil
    risk.game = risk.stake and game
  elseif not others and not risk.stake and stake >= max(BIG, Riches.Own() * PART) and now - risk.at > RISK and Riches.Cup() and not BN.Bell.Boss() and MooHerd:Inside() then
    risk.game, risk.stake, risk.at = game, stake, now
    Tell()
  end
end

-- A round is over. Those who are in the Cowsino with you hear of a new biggest win right away, and of what you have now and then.
function Riches.Round()
  local best, now = Riches.Best(), GetTime()

  if not BN.Bell.Boss() and (best > room.best or now - room.at > ROOM) then
    room.best, room.at = best, now
    BN.Guests.Look()
  end
end

-- and everybody else, but not with every little step
local function News()
  local best, now = Riches.Best(), GetTime()

  -- in a contest others also hear how it stands with you
  local won, times = Riches.CupNet()
  local race = Riches.Cup(true) and won ~= news.net and now - news.at > RACE or Riches.Cup() and times > 0 and now - news.at > STILL
  -- Moophisto has given you some, or you've paid something back
  local owes = news.debt ~= nil and news.debt ~= Tokens.Debt() and now - news.at > OWES

  if owes and not BN.Bell.Boss() and BN.Switch.On("casino") and MooHerd:Inside() then
    return Tell()
  end

  if (race or best > news.best and now - news.at > (best >= news.best * MORE and NEWS or LATER)) and not BN.Bell.Boss() and Casino.Ever() and BN.Switch.On("casino") and MooHerd:Inside() and not UnitIsAFK("player") then
    Tell()
  end
end

-- Off the lists

-- mark -> true: Moophisto has taken them off
local function Out()
  local out = Store().out

  return type(out) == "table" and type(out.marks) == "table" and out.marks or {}
end

-- are you one of them?
function Riches.IsOut()
  return Out()[Riches.Mark()] ~= nil
end

-- his list, whoever has passed it on. The newest one counts.
function Riches.Out(number, text)
  local store = Store()

  if number > (type(store.out) == "table" and tonumber(store.out.number) or 0) then
    store.out = { number = number, marks = {} }

    for mark in gmatch(text or "", "%w+") do
      store.out.marks[mark] = #mark == 5 or nil
    end

    BN.Changed()
  end
end

-- Moophisto's side

local ringAt                            -- when the others hear of it

-- the ones that he has taken off: { { mark, name }, ... }, the last one first
function Riches.Thrown()
  local list = {}

  for mark, one in pairs(BN.Under(Store(), "thrown")) do
    list[#list + 1] = { mark, one.name, one.at }
  end

  table.sort(list, function(a, b) return a[3] > b[3] or a[3] == b[3] and a[1] < b[1] end)

  return list
end

-- takes an account off, or lets it back in when there's no name
function Riches.Throw(mark, name)
  -- one that hasn't said a word yet has no mark that others know
  if not BN.Bell.CanRing() or not match(mark or "", "^%w%w%w%w%w$") then
    return
  end

  BN.Under(Store(), "thrown")[mark] = name and { name = name, at = time() } or nil

  local out = BN.Under(Store(), "out")

  -- he sees it at once
  BN.Under(out, "marks")[mark] = name and true or nil
  ringAt = GetTime() + CALM
  BN.Changed()
end

local function Ring()
  local store, now = Store(), GetTime()
  local thrown = Riches.Thrown()

  if not ringAt and time() - (tonumber(store.rung) or 0) > AGAIN then
    ringAt = now + CALM
  end

  if not ringAt or now < ringAt or UnitAffectingCombat("player") or not BN.Bell.CanRing() then
    return
  end

  local marks = { Riches.Mark() }

  for index = 1, min(THROWN - 1, #thrown) do
    marks[index + 1] = thrown[index][1]
  end

  ringAt = nil
  BN.Bell.Out(table.concat(marks, " "), function(fine)
    if fine then
      store.rung = time()
    end
  end)
end

-- Moophisto looks closer at who wins something. When the number of rounds goes back, somebody has brought an old file back, or ended the game by force after he had lost. And nobody can play as fast as he likes.
local function Watch(one, rounds, net)
  if one.rounds and rounds < one.rounds then
    -- A big round is said before it's known how it ends, see RISK. So whoever ends the game by force after a loss has more afterwards than he had said, and after a crash he hasn't.
    one.back, one.undone = (one.back or 0) + 1, (one.undone or 0) + max(0, net - (one.net or net))
  elseif one.rounds and rounds - one.rounds > (time() - (one.heard or 0)) * SPEED + SLACK then
    one.fast = (one.fast or 0) + 1
  end

  one.heard = time()

  if BN.Bell.CanRing() and (not one.rounds or rounds ~= one.rounds) then
    one.steps = one.steps or {}
    table.insert(one.steps, { time(), rounds, net })

    if #one.steps > STEPS then
      table.remove(one.steps, 1)
    end
  end
end

-- the net winnings of an account
local function HeardNet(one, name, mark, text, minus)
  local a, b, c, d, e, f, g, sign = match(text or "", "^(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w%w%w%w)$")

  if not sign or #text > 60 or sign ~= Riches.Sign(name, mark .. "." .. sub(text, 1, -6)) then
    return
  end

  -- how far below zero, or nothing from a version that doesn't say it
  local below, behind = match(minus or "", "^(%w+)%.(%w+)$")
  local net, won = Long(a), Long(e)

  net = net == 0 and below and #below < 8 and -Long(below) or net
  won = won == 0 and behind and #behind < 8 and -Long(behind) or won
  Watch(one, Long(b), net)
  one.net, one.rounds, one.staked = net, Long(b), Long(c)

  local cup, his, known = Riches.Cup(true), Long(d) > 0 and { number = Long(d), net = won, rounds = Long(f), staked = Long(g), low = won == 0 and not behind or nil } or nil, type(one.cup) == "table" and one.cup
    or nil

  -- What somebody says first after the end stays. More rounds than that can only come from a clock that's wrong, or from a changed addon.
  if his and cup and cup.number == his.number and time() > cup.til + SLACK then
    if known and known.number == his.number and known.final then
      known.late = known.late or his.rounds > known.rounds or nil
      his = known
    else
      his.final = true
    end
  end

  -- who doesn't know of the contest any more doesn't take back what he has said about it before
  if known and cup and known.number == cup.number and (not his or his.number < cup.number) then
    his = known
  end

  one.cup = his

  if BN.PageOpen("casino") then
    BN.Changed()
  end
end

-- what it means when the number of rounds has gone back so many times. undone: so many cowpies of losses were gone after that.
function Riches.Backwards(times, undone)
  return BN.Speak("The number of rounds has gone back %s.", BN.Tongue(BN.Plural(times, "time"))) .. " " .. ((undone or 0) > 0 and BN.Speak("Losses of %s were gone after that. So the game was ended by force, or an old file "
    .. "was brought back.", BN.Number(undone)) or BN.Tongue("Either the game crashed, or it was ended by force after a loss."))
end

-- Moophisto's side: what can't be right about an account, as lines of text
function Riches.Doubts(mark)
  local one, list = BN.Under(Store(), "rich")[mark], {}
  local cup = Riches.Cup(true)

  if not one then
    return list
  end

  if one.back then
    list[#list + 1] = Riches.Backwards(one.back, one.undone)
  end

  if one.fast then
    list[#list + 1] = BN.Tongue("More rounds than anybody can play in that time.")
  end

  if cup and one.cup and one.cup.number == cup.number and one.cup.late then
    list[#list + 1] = BN.Tongue("Still counted rounds after the end. They aren't in here.")
  end

  for other, his in pairs(Store().rich) do
    if other ~= mark and his.name == one.name then
      list[#list + 1] = BN.Tongue("This character is on the list with another saved file, too.")
      break
    end
  end

  return list
end

-- somebody says how much he has: the same words, what he owes, or nil when he has said nothing about that, his net winnings, and how far below zero they are
function Riches.Heard(name, text, debt, net, minus)
  local mark, own, best, sign, looks = match(text or "", "^(%w%w%w%w%w)%.(%w+)%.(%w+)%.(%w%w%w%w)%.?(%w*)$")

  if not mark or mark == Riches.Mark() or #own > 7 or #best > 7 then
    return
  end

  local words = mark .. "." .. own .. "." .. best

  if sign ~= Riches.Sign(name, words .. "." .. (debt or 0)) then
    debt = not debt and Small(name, words, sign)

    if not debt then
      return
    end
  end

  local list = BN.Under(Store(), "rich")
  local one = list[mark] or {}

  list["?" .. name] = nil
  one.name, one.own, one.best, one.at = name, Long(own), Long(best), time()
  one.debt = debt or 0
  HeardNet(one, name, mark, net, minus)

  if looks and Wardrobe.Read(looks) then
    one.looks = looks
    Wardrobe.Hear(name, looks)
  end

  list[mark] = one
end

-- Moophisto has just given somebody cowpies, so he knows what's owed before that player's own addon says it. Without a line of theirs yet they stand there under their name.
function Riches.Given(name, debt)
  local list = BN.Under(Store(), "rich")
  local known = false

  for mark, one in pairs(list) do
    if one.name == name and mark ~= "?" .. name then
      one.debt, one.at, known = debt, time(), true
    end
  end

  if not known then
    list["?" .. name] = { name = name, own = 0, best = 0, debt = debt, at = time() }
  end

  BN.Changed()
end

-- who comes first: whoever has more. In a contest those come last who are at zero or below, and nobody knows how far.
local function First(a, b)
  if a.low ~= b.low then
    return not a.low
  end

  local one, other = a.low and a.rounds or a.value, b.low and b.rounds or b.value

  return one > other or one == other and a.mark < b.mark
end

-- everybody that you've heard of, and yourself: { place, name, value, debt, looks, me }. by: one of the lists. Then your own line, also when it's far below. For a contest that's everybody who has played for it.
function Riches.List(by)
  local list, mine = {}, nil
  local out = Out()

  local cup = Riches.Cup(true)

  if not Riches.IsOut() and not BN.Bell.Boss() then
    list[1] = { name = BN.name, own = Riches.Own(), best = Riches.Best(), debt = Tokens.Debt(), net = (Riches.Net()), cup = cup and (Riches.CupNet()) or 0, looks = Wardrobe.Of(BN.name), me = true,
      mark = Riches.Mark(), rounds = cup and select(2, Riches.CupNet()) or 0 }
  end

  for mark, one in pairs(BN.Under(Store(), "rich")) do
    local his = cup and type(one.cup) == "table" and one.cup.number == cup.number and one.cup or nil
    local old = time() - (one.at or 0) > KEEP

    -- whoever has played in a contest is kept as long as its list is
    if old and (not his or (his.rounds or 0) <= 0) then
      Store().rich[mark] = nil
    elseif not out[mark] and (not old or by == "cup") then
      list[#list + 1] = { name = one.name, own = one.own or 0, best = one.best or 0, debt = one.debt or 0, net = one.net or 0, cup = his and his.net or 0, looks = one.looks or Wardrobe.Of(one.name), mark = mark,
        all = one, his = his, rounds = his and his.rounds or 0, low = by == "cup" and his and his.low or nil }
    end
  end

  for index = #list, 1, -1 do
    list[index].value = list[index][by]

    if by == "cup" and list[index].rounds <= 0 or by ~= "cup" and list[index].value <= 0 then
      table.remove(list, index)
    end
  end

  table.sort(list, First)

  for index, one in ipairs(list) do
    one.place = index
    mine = one.me and one or mine
  end

  local above = mine and list[mine.place - 1]

  -- how many more it takes to pass the next one
  if above then
    mine.more = above.value - mine.value + 1
  end

  while #list > TOP do
    table.remove(list)
  end

  return list, mine
end

-- The three at the top, for the podium on the floor. As long as you know of nobody else there's no point in one.
function Riches.Top()
  local list = Riches.List("net")

  return #list > 2 and { list[1], list[2], list[3] } or {}
end

-- whoever has the least goes when the list gets too long
local function Trim()
  local list, order = BN.Under(Store(), "rich"), {}

  for mark, one in pairs(list) do
    order[#order + 1] = { mark, max(one.own or 0, one.best or 0, one.debt or 0, one.net or 0, type(one.cup) == "table" and one.cup.net * 1000 or 0) }
  end

  table.sort(order, function(a, b) return a[2] > b[2] end)

  for index = MANY + 1, #order do
    list[order[index][1]] = nil
  end
end

-- somebody new at the top: that's worth a line in the Cowsino
local function Look()
  local one = Riches.Top()[1]

  if one and one.mark ~= first then
    if first and BN.PageOpen("casino") then
      BN.Guests.Note("cowsino", BN.Speak("%s has the most net winnings now: %s", one.name, BN.Number(one.value)))
    end

    first = one.mark
  end
end

-- Moophisto's side: he begins a contest that ends at this hour of the realm's clock, today or tomorrow, or so many days later. prizes: how many DP for the first three, and for the
-- biggest Moogenerate
function Riches.StartCup(hour, prizes, done, days)
  local now, minute = GetGameTime()
  local left = (hour * 60 - now * 60 - minute) % 1440

  -- in less than half an hour nobody can win anything
  if left < 30 then
    left = left + 1440
  end

  local til = time() + (left + (days or 0) * 1440) * 60

  return BN.Bell.Cup(til, ("%d.%d.%d.%d.%d.%d"):format(time(), til, prizes[1] or 0, prizes[2] or 0, prizes[3] or 0, hour), done, (prizes[4] or 0) > 0 and ("%d"):format(prizes[4]) or nil)
end

BN.Start(function()
  local store = Store()

  -- the first time with a version that counts them
  store.netfrom = type(store.netfrom) == "table" and store.netfrom or Sums()

  -- Who has heard of a contest with a version before 1.5.5: that one has kept the message and didn't know what it is. Nobody sends it again to somebody who has it, so after the update it's looked for here.
  local bell = BN.Bell.Contest()

  if bell then
    BN.Safe(Riches.CupBegins, bell.number, bell.text, bell.link)
  end

  news.debt = Tokens.Debt()
  Trim()
  MooHerd:Greet(function()
    -- only whoever has been in here
    if Casino.Ever() and BN.Switch.On("casino") then
      news.best, news.at, news.debt = Riches.Best(), GetTime(), Tokens.Debt()

      return "k" .. Riches.Words(true)
    end
  end, function(sender, _, more)
    local text, debt, net = match(";" .. more, ";k([%w%.]+);"), match(";" .. more, ";c(%d+);"), match(";" .. more, ";n([%w%.]+);")

    if text then
      Riches.Heard(sender, text, debt and tonumber(debt), net, match(";" .. more, ";z([%w%.]+);"))
    end
  end)
  MooHerd:Greet(function()
    if Casino.Ever() and BN.Switch.On("casino") then
      news.net = (Riches.CupNet())

      return "n" .. Riches.NetWords()
    end
  end, function() end)
  MooHerd:Greet(function()
    local minus = Casino.Ever() and BN.Switch.On("casino") and Riches.Minus()

    return minus and minus ~= "0.0" and "z" .. minus or nil
  end, function() end)
  MooHerd:Listen("cowbig", function(rest, sender)
    local text, debt, net, minus = match(rest, "^([^;]+);(%d+);([^;?]*);?([%w%.]*)")

    if text then
      Riches.Heard(sender, Channel.Unsober(text), tonumber(debt), Channel.Unsober(net), Channel.Unsober(minus))
    end
  end)
  BN.Every(5, function()
    BN.Safe(Riches.CupEnds)
    BN.Safe(Invite)
    BN.Safe(Ring)
    BN.Safe(News)
  end)
  BN.Every(15, function()
    if BN.PageOpen("casino") then
      BN.Safe(Look)
    end
  end)
end)
