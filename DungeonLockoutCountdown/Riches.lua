-- Who has the most cowpies. Everybody who plays in the Cowsino says it behind the greeting in the hidden channel of Moophisto's addons (Herd.lua): so many are really theirs, their biggest win, and how they
-- look. The purse is one for all characters of an account, so each account has a mark of its own, five letters by chance, and is on the list once, with the character that was heard last.
--
-- What's borrowed from Moophisto doesn't count, and neither does what he has taken for himself as the bank. Otherwise the shortest way to the top would be to ask.
--
-- The greeting only comes every ten or twenty minutes. So those who are in the Cowsino hear of a round right after it, and of a new biggest win everybody does:
--   cowbig;<the same words as behind the greeting>;<debt>;?
--
-- Nobody can look into the purse of somebody else, so the others have to believe what an addon says. Four letters behind the numbers keep lines out that somebody types by hand. Whoever has changed the addon
-- itself can still say what he likes, and for him there's Moophisto: he takes an account off the lists, and everybody's addon hears of it with his seal under it, see Bell.lua.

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

local Riches = {}

BN.Riches = Riches

-- the lists: what they go by, and their words
Riches.LISTS = { { "own", "Most cowpies" }, { "best", "Biggest win" }, { "debt", "Biggest Moogenerates" } }

local first                             -- whose account is at the top right now, so that it can be said when somebody else is
local room, news = { best = 0, at = -999 }, { best = 0, at = -999 }     -- the biggest win that those in the Cowsino know of, and the one that everybody else does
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

-- "mark.own.best.sign", for the lines of the Cowsino, and with your looks for the greeting
function Riches.Words(looks)
  local boss = BN.Bell.Boss()
  local words = Riches.Mark() .. "." .. Short(boss and 0 or Riches.Own()) .. "." .. Short(boss and 0 or Riches.Best())

  return words .. "." .. Riches.Sign(BN.name, words .. "." .. Tokens.Debt()) .. (looks and "." .. Wardrobe.Of(BN.name) or "")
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

  if best > news.best and now - news.at > (best >= news.best * MORE and NEWS or LATER) and not BN.Bell.Boss() and Casino.Ever() and BN.Switch.On("casino") and MooHerd:Inside() and not UnitIsAFK("player") then
    news.best, news.at = best, now
    MooHerd:Tell(function()
      return "cowbig;" .. Channel.Sober(Riches.Words(true)) .. ";" .. Tokens.Debt() .. ";?"
    end)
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
  if not BN.Bell.CanRing() then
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

-- somebody says how much he has: the same words, and what he owes, or nil when he has said nothing about that
function Riches.Heard(name, text, debt)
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

  one.name, one.own, one.best, one.at = name, Long(own), Long(best), time()
  one.debt = debt or 0

  if looks and Wardrobe.Read(looks) then
    one.looks = looks
    Wardrobe.Hear(name, looks)
  end

  list[mark] = one
end

-- everybody that you've heard of, and yourself: { place, name, value, debt, looks, me }. by: one of the lists. Then your own line, also when it's far below.
function Riches.List(by)
  local list, mine = {}, nil
  local out = Out()

  if not Riches.IsOut() and not BN.Bell.Boss() then
    list[1] = { name = BN.name, own = Riches.Own(), best = Riches.Best(), debt = Tokens.Debt(), looks = Wardrobe.Of(BN.name), me = true, mark = Riches.Mark() }
  end

  for mark, one in pairs(BN.Under(Store(), "rich")) do
    if time() - (one.at or 0) > KEEP then
      Store().rich[mark] = nil
    elseif not out[mark] then
      list[#list + 1] = { name = one.name, own = one.own or 0, best = one.best or 0, debt = one.debt or 0, looks = one.looks or Wardrobe.Of(one.name), mark = mark }
    end
  end

  for index = #list, 1, -1 do
    list[index].value = list[index][by]

    if list[index].value <= 0 then
      table.remove(list, index)
    end
  end

  table.sort(list, function(a, b) return a.value > b.value or a.value == b.value and a.mark < b.mark end)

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
  local list = Riches.List("own")

  return #list > 2 and { list[1], list[2], list[3] } or {}
end

-- whoever has the least goes when the list gets too long
local function Trim()
  local list, order = BN.Under(Store(), "rich"), {}

  for mark, one in pairs(list) do
    order[#order + 1] = { mark, max(one.own or 0, one.best or 0, one.debt or 0) }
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
      BN.Guests.Note("cowsino", BN.Speak("%s has the most cowpies now: %s", one.name, BN.Number(one.value)))
    end

    first = one.mark
  end
end

BN.Start(function()
  Trim()
  MooHerd:Greet(function()
    -- only whoever has been in here
    if Casino.Ever() and BN.Switch.On("casino") then
      news.best, news.at = Riches.Best(), GetTime()

      return "k" .. Riches.Words(true)
    end
  end, function(sender, _, more)
    local text, debt = match(";" .. more, ";k([%w%.]+);"), match(";" .. more, ";c(%d+);")

    if text then
      Riches.Heard(sender, text, debt and tonumber(debt))
    end
  end)
  MooHerd:Listen("cowbig", function(rest, sender)
    local text, debt = match(rest, "^([^;]+);(%d+);")

    if text then
      Riches.Heard(sender, Channel.Unsober(text), tonumber(debt))
    end
  end)
  BN.Every(5, function()
    BN.Safe(Ring)
    BN.Safe(News)
  end)
  BN.Every(15, function()
    if BN.PageOpen("casino") then
      BN.Safe(Look)
    end
  end)
end)
