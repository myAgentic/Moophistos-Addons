-- How a contest in the Cowsino ended, also for somebody who wasn't there. Every addon writes down what it hears of the others, and at the end that stays in its saved file, see Riches.lua. So together they know
-- all of it, and Moophisto's addon asks them when he's back. In the hidden channel of his addons:
--   cuphow;<contest>;?                                                    his addon asks, once the contest is over
--   cuptell;<contest>;<mark>:<name>:<net winnings>:<rounds>:<put in>,...;?     what somebody has heard of the others, as many of them as fit into a line. "-" for below zero, "_" for zero or below
--                                                                          Behind that, ":<times>.<losses>" when the number of rounds has gone back, and what losses were gone then, see Watch in Riches.lua
--   cupdebt;<contest>;<name>:<cowpies>;?                                  who owed Moophisto the most at the end
-- Nobody has to say everything: each waits a moment, by chance, and leaves out what ENOUGH others have said in the same words. So it stays at a few lines, and there are still several for each player who say the
-- same. Whoever was in the contest and is online also says his own number again.
--
-- Rounds only ever get more, so whoever has heard of the most rounds has heard it last. That counts as soon as two say the same. What only one says counts when nobody else knows anything, and Moophisto sees
-- that. Nobody can prove anything here, but whoever has friends who say something else than everybody else stands out.

local _, BN = ...

local Casino, Channel, Riches = BN.Casino, BN.Channel, BN.Riches
local max, random = math.max, math.random
local concat, format, gmatch, match, sub = table.concat, string.format, string.gmatch, string.match, string.sub

local ENOUGH = 3                        -- so many have to say the same, then the others leave it out
local FIRST, WHILE = 3, 12              -- somebody who knows something says it after so many seconds, and as many more by chance, the more players there are
local CALM = 120                        -- nobody answers more often than that
local ROOM = 190                        -- letters of it in one line
local MOST = 40                         -- of so many players at most, those in front
local AFTER, AGAIN, TIMES = 40, 1800, 12        -- his addon asks so many seconds after the login or the end, once more after so many, and so often at most
local LISTEN = 75                       -- so long the answers take
local BOOK, WITNESSES = 200, 40         -- so many players in his book, and so many who can say something about each

local Scores = {}

BN.Scores = Scores

local asked = { at = -999 }             -- { at, number, due = when it's your turn, own = when you say your own number, said = mark -> words -> how many, most = mark -> rounds, backs = mark -> how many have said that it went back,
                                        -- owed = words -> how many }
local askedAt                           -- Moophisto's side: when he has asked the last time, by GetTime

-- What's known

-- "1a:5y:zz": net winnings, rounds and what was put in
local function Numbers(net, rounds, staked, low)
  return (low and "_" or net < 0 and "-" .. Riches.Short(-net) or Riches.Short(net)) .. ":" .. Riches.Short(rounds) .. ":" .. Riches.Short(staked)
end

local function Read(words)
  local net, rounds, staked = match(words or "", "^([%-_]?%w*):(%w+):(%w+)$")

  if not net or #net > 8 or #rounds > 7 or #staked > 7 or net == "" or net == "-" then
    return nil
  elseif net == "_" then
    return 0, Riches.Long(rounds), Riches.Long(staked), true
  elseif sub(net, 1, 1) == "-" then
    return -Riches.Long(sub(net, 2)), Riches.Long(rounds), Riches.Long(staked)
  end

  return Riches.Long(net), Riches.Long(rounds), Riches.Long(staked)
end

-- everybody that you've heard of in this contest, those in front first
local function Known(number)
  local list = {}

  for mark, one in pairs(BN.Under(BN.Under(BN.db, "casino"), "rich")) do
    local cup = type(one.cup) == "table" and one.cup.number == number and one.cup

    if cup and (cup.rounds or 0) > 0 and match(mark, "^%w%w%w%w%w$") and one.name then
      list[#list + 1] = { mark = mark, name = one.name, net = cup.low and -math.huge or cup.net or 0, rounds = cup.rounds, words = Numbers(cup.net or 0, cup.rounds, cup.staked or 0, cup.low),
        back = (tonumber(one.back) or 0) > 0 and Riches.Short(one.back) .. "." .. Riches.Short(tonumber(one.undone) or 0) or nil }
    end
  end

  table.sort(list, function(a, b) return a.net > b.net or a.net == b.net and a.mark < b.mark end)

  while #list > MOST do
    table.remove(list)
  end

  return list
end

-- Answering

local function Ask(rest)
  local number, cup, now = tonumber(match(rest, "^(%d+);")), Riches.Cup(true), GetTime()

  if not cup or cup.number ~= number or cup.til > time() or now - asked.at < CALM or BN.Bell.Boss() or not BN.Switch.On("casino") then
    return
  end

  asked = { at = now, number = number, own = now + 1 + random() * 8, due = now + FIRST + random() * max(WHILE, MooHerd:Live(BN.LETTER) or 1), said = {}, most = {}, backs = {}, owed = {} }
end

local function Answer()
  local line, lines, cup = "", {}, Riches.Cup(true)

  for _, one in ipairs(Known(asked.number)) do
    local said = asked.said[one.mark]

    -- not what ENOUGH others have said, and not what's older than what somebody has said
    if (said and said[one.words] or 0) < ENOUGH and (asked.most[one.mark] or 0) <= one.rounds or one.back and (asked.backs[one.mark] or 0) < ENOUGH then
      local words = one.mark .. ":" .. one.name .. ":" .. one.words .. (one.back and ":" .. one.back or "")

      if line ~= "" and #line + #words >= ROOM then
        lines[#lines + 1], line = line, ""
      end

      line = line .. (line ~= "" and "," or "") .. words
    end
  end

  lines[#lines + 1] = line ~= "" and line or nil

  for _, text in ipairs(lines) do
    MooHerd:Tell(format("cuptell;%d;%s;?", asked.number, Channel.Sober(text)))
  end

  local owes = cup and cup.number == asked.number and cup.last and cup.owes

  if owes then
    local words = owes[1] .. ":" .. Riches.Short(owes[2])

    if (asked.owed[words] or 0) < ENOUGH then
      MooHerd:Tell(format("cupdebt;%d;%s;?", asked.number, Channel.Sober(words)))
    end
  end
end

-- Moophisto's side

-- his book for the contest that's over, or nil: { players = mark -> { name, who = sender -> words }, owed = sender -> words }
local function Book(number)
  local cup = Riches.Cup(true)

  if not BN.Bell.CanRing() or not cup or number and cup.number ~= number or cup.til > time() then
    return nil
  end

  local book = BN.Under(cup, "book")

  BN.Under(book, "players")
  BN.Under(book, "owed")

  return book, cup
end

-- What they say about one player: the words that count, how many say them, how many have said something at all, and words with even more rounds that only one has said.
local function Vote(who)
  local count, all = {}, 0

  for _, words in pairs(who or {}) do
    count[words], all = (count[words] or 0) + 1, all + 1
  end

  -- the most rounds among what at least so many have said
  local function Most(least)
    local best, most = nil, -1

    for words, times in pairs(count) do
      local _, rounds = Read(words)

      if rounds and times >= least and (rounds > most or rounds == most and (times > count[best] or times == count[best] and words < best)) then
        best, most = words, rounds
      end
    end

    return best, most
  end

  local last, most = Most(1)
  local best, rounds = Most(2)

  best = best or last

  return best, best and count[best] or 0, all, rounds >= 0 and most > rounds and last or nil
end

-- what the others say goes into the list, as long as he hasn't heard it from the player himself after the end, and hasn't heard of more rounds
local function Settle(book, cup, mark)
  local entry = book.players[mark]
  local words = entry and Vote(entry.who)
  local net, rounds, staked, low = Read(words)

  if not net then
    return
  end

  local list = BN.Under(BN.Under(BN.db, "casino"), "rich")
  local one = list[mark] or { name = entry.name, own = 0, best = 0, debt = 0, at = time() }
  local known = type(one.cup) == "table" and one.cup.number == cup.number and one.cup or nil

  if known and known.final then
    return
  end

  -- what he had heard himself before the end stays with it, in case that those who tell more are wrong
  local before = known and (known.told and known.before or not known.told and { net = known.net or 0, rounds = known.rounds or 0, staked = known.staked or 0, low = known.low }) or nil

  if before and before.rounds >= rounds then
    one.cup = { number = cup.number, net = before.net, rounds = before.rounds, staked = before.staked, low = before.low }
  else
    one.cup = { number = cup.number, net = net, rounds = rounds, staked = staked, low = low, told = true, before = before }
  end

  list[mark] = one
end

-- how many are in a table
local function Count(list)
  local count = 0

  for _ in pairs(list) do
    count = count + 1
  end

  return count
end

local function Told(rest, sender)
  local number, text = match(rest, "^(%d+);([^;?]+)")

  number = tonumber(number)

  if not number then
    return
  end

  local book, cup = Book(number)
  local told = 0

  -- nobody has more to tell than MOST players, so nobody can fill the book alone
  for _, entry in pairs(book and book.players or {}) do
    told = told + (entry.who[sender] and 1 or 0)
  end

  for mark, name, words, back in gmatch(Channel.Unsober(text), "(%w%w%w%w%w):([^:,]+):([%-_]?%w*:%w+:%w+):?([%w%.]*)") do
    local net, rounds = Read(words)

    back = match(back, "^%w%w?%.%w+$") and #back < 11 and back or nil

    if net and rounds > 0 and #name <= 36 then
      if asked.number == number then
        local said = BN.Under(asked.said, mark)

        said[words] = (said[words] or 0) + 1
        asked.most[mark] = max(asked.most[mark] or 0, rounds)
        asked.backs[mark] = (asked.backs[mark] or 0) + (back and 1 or 0)
      end

      -- nobody needs a witness for himself: his own addon says that, see Riches.lua
      if book and name ~= sender then
        local entry = book.players[mark] or Count(book.players) < BOOK and { name = name, who = {} } or nil
        local again = entry and entry.who[sender]

        if entry and (again or told < MOST and Count(entry.who) < WITNESSES) then
          entry.name, entry.who[sender], book.players[mark] = name, words, entry
          BN.Under(entry, "back")[sender] = back
          told = told + (again and 0 or 1)
          Settle(book, cup, mark)
        end
      end
    end
  end

  if book then
    BN.Changed()
  end
end

local function Owed(rest, sender)
  local number, name, amount = match(rest, "^(%d+);([^;:?]+):([^;?]+)")

  number = tonumber(number)
  name, amount = name and Channel.Unsober(name), amount and Channel.Unsober(amount)

  if not number or #name > 36 or not match(amount, "^%w+$") or #amount > 7 then
    return
  end

  local words = name .. ":" .. amount

  if asked.number == number then
    asked.owed[words] = (asked.owed[words] or 0) + 1
  end

  local book = Book(number)

  if book then
    book.owed[sender] = words
    BN.Changed()
  end
end

-- He asks everybody. Returns false when there's nothing to ask for.
function Scores.Ask()
  local _, cup = Book()

  if not cup or not MooHerd:Inside() then
    return false
  end

  cup.askedAt, cup.asks, askedAt = time(), (cup.asks or 0) + 1, GetTime()
  MooHerd:Tell(format("cuphow;%d;?", cup.number))
  BN.Changed()

  return true
end

-- is he still waiting for answers?
function Scores.Listens()
  return askedAt ~= nil and GetTime() - askedAt < LISTEN
end

-- how many have told him something about the end
function Scores.Witnesses()
  local book, seen, count = Book(), {}, 0

  for _, entry in pairs(book and book.players or {}) do
    for name in pairs(entry.who) do
      count, seen[name] = count + (seen[name] and 0 or 1), true
    end
  end

  return count
end

-- about one player: how many heard the same number as the one on the list, how many have said something, and what they say instead: { net, rounds, how many }, or nil. Then the same for one who says something
-- later than everybody else.
function Scores.About(mark, item)
  local book = Book()
  local entry = book and book.players[mark]

  if not entry or not item then
    return 0, 0
  end

  local mine = Numbers(item.net or 0, item.rounds or 0, item.staked or 0, item.low)
  local best, times, all, last = Vote(entry.who)
  local same, other, later = 0, nil, nil

  for _, words in pairs(entry.who) do
    same = same + (words == mine and 1 or 0)
  end

  if best and best ~= mine then
    local net, rounds = Read(best)

    other = { net, rounds, times }
  end

  if last and last ~= mine then
    local net, rounds = Read(last)

    later = { net, rounds, 1 }
  end

  return same, all, other, later
end

-- How many of the others have heard the number of rounds of a player go back, how often at most, and the most losses that were gone then. After a crash that's normal once. More than that, or losses that are
-- gone, means that somebody ends the game by force when he loses.
function Scores.Backs(mark)
  local book = Book()
  local entry = book and book.players[mark]
  local count, most, undone = 0, 0, 0

  for _, back in pairs(entry and entry.back or {}) do
    local times, losses = match(back, "^(%w+)%.(%w+)$")

    if times then
      count, most, undone = count + 1, max(most, Riches.Long(times)), max(undone, Riches.Long(losses))
    end
  end

  return count, most, undone
end

-- the biggest Moogenerate at the end, by what most of them say, or nil
function Scores.Owes()
  local book = Book()
  local count, best = {}, nil

  for _, words in pairs(book and book.owed or {}) do
    count[words] = (count[words] or 0) + 1
    best = (not best or count[words] > count[best] or count[words] == count[best] and words < best) and words or best
  end

  if not best then
    return nil
  end

  local name, amount = match(best, "^([^:]+):(%w+)$")

  return { name, Riches.Long(amount) }, count[best]
end

-- all of it as a text for Discord
local MEDALS = { ":first_place:", ":second_place:", ":third_place:" }

function Scores.Text()
  local cup = Riches.Cup(true)

  if not cup then
    return ""
  end

  local list, _, played = Riches.List("cup"), Riches.CupCount()
  local owes = Riches.Owes(cup)
  local lines = { "**Cowsino contest: this is how it ended**" }

  for index = 1, 3 do
    local one = list[index]

    if one and one.value > 0 then
      lines[#lines + 1] = format("%s **%s** with %s cowpies: %d DP", MEDALS[index], one.name, BN.Number(one.value), cup.prizes[index])
    end
  end

  if owes then
    lines[#lines + 1] = format(":cow: **Biggest Moogenerate: %s** with %s cowpies of debt%s", owes[1], BN.Number(owes[2]), cup.fourth and format(": %d DP", cup.fourth) or "")
  end

  lines[#lines + 1] = ""
  lines[#lines + 1] = format("%d players took part, thank you! The prizes are items from Ebonhold's shop. Send me a message and tell me which ones you want.", played)

  return concat(lines, "\n")
end

-- He's back, or it has just ended: his addon asks by itself, and a note says who has won
local function Look()
  local now, cup = GetTime(), Riches.Cup(true)

  if asked.own and now >= asked.own then
    asked.own = nil

    if select(2, Riches.CupNet()) > 0 then
      Riches.Tell()
    end
  end

  if asked.due and now >= asked.due then
    asked.due = nil
    Answer()
  end

  if not cup or not BN.Bell.CanRing() or time() - cup.til < AFTER then
    return
  elseif now > (Scores.from or now) + AFTER and (cup.asks or 0) < TIMES and time() - (cup.askedAt or 0) > AGAIN and MooHerd:Inside() and not UnitIsAFK("player") then
    Scores.Ask()
  elseif cup.asks and not cup.noted and (cup.asks > 2 or Scores.Witnesses() > 1) and not Scores.Listens() and BN.Switch.On("casino") and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") then
    local one = Riches.List("cup")[1]

    cup.noted = true

    if one and one.value > 0 then
      Casino.Notice("The contest is over", BN.Speak("%s has won it with %s", one.name, BN.Number(one.value)), "To the list", function() BN.OpenPage("casino", "riches") end, "Later")
    end
  end
end

BN.Start(function()
  Scores.from = GetTime()
  MooHerd:Listen("cuphow", Ask)
  MooHerd:Listen("cuptell", Told)
  MooHerd:Listen("cupdebt", Owed)
  BN.Every(1, function() BN.Safe(Look) end)
end)
