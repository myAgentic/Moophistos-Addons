-- Who has the most cowpies. Everybody who plays in the Cowsino says it behind the greeting in the hidden channel of Moophisto's addons (Herd.lua): so many are really theirs, their biggest win, and how they
-- look. The purse is one for all characters of an account, so each account has a mark of its own, five letters by chance, and is on the list once, with the character that was heard last.
--
-- What's borrowed from Moophisto doesn't count, and neither does what he has taken for himself as the bank. Otherwise the shortest way to the top would be to ask.
--
-- Nobody can look into the purse of somebody else, so the others have to believe what an addon says. Four letters behind the numbers keep lines out that somebody types by hand. Whoever has changed the addon
-- itself can still say what he likes, and for him there's Moophisto: he takes an account off the lists, and everybody's addon hears of it with his seal under it, see Bell.lua.

local _, BN = ...

local Casino, Tokens, Wardrobe = BN.Casino, BN.Tokens, BN.Wardrobe
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, gmatch, match, sub = string.byte, string.gmatch, string.match, string.sub

local ABC = "0123456789abcdefghijklmnopqrstuvwxyz"
local KEEP, MANY = 21 * 86400, 200      -- so long somebody stays on the list without a word, and so many are kept
local TOP = 25                          -- so many are shown
local MOST = 2000000000
local SALT = "Not a single cowpie more. "
local THROWN = 150                      -- so many accounts at most are off the lists
local CALM, AGAIN = 20, 5 * 86400       -- seconds until Moophisto's addon tells the others, all of his clicks at once, and when it says the same list once more for those who are new

local Riches = {}

BN.Riches = Riches

-- the lists: what they go by, and their words
Riches.LISTS = { { "own", "Most cowpies" }, { "best", "Biggest win" }, { "debt", "Biggest Moogenerates" } }

local first                             -- whose account is at the top right now, so that it can be said when somebody else is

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

-- Four letters that only fit to these words from this name
function Riches.Sign(name, text)
  local one, two = 7, 11

  text = SALT .. name .. ";" .. text

  for index = 1, #text do
    local letter = byte(text, index)

    one = (one * 131 + letter) % 1679611
    two = (two * 137 + letter * index) % 1679609
  end

  local sum, word = (one * 3 + two) % 1679616, ""

  for _ = 1, 4 do
    local digit = sum % 36

    word = word .. sub(ABC, digit + 1, digit + 1)
    sum = floor(sum / 36)
  end

  return word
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

-- so many are really yours
function Riches.Own()
  return max(0, Casino.Chips() - Tokens.Debt() - (Store().minted or 0))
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

-- somebody says how much he has: the same words, and what he owes
function Riches.Heard(name, text, debt)
  local mark, own, best, sign, looks = match(text or "", "^(%w%w%w%w%w)%.(%w+)%.(%w+)%.(%w%w%w%w)%.?(%w*)$")

  if not mark or mark == Riches.Mark() or #own > 7 or #best > 7 or sign ~= Riches.Sign(name, mark .. "." .. own .. "." .. best .. "." .. (debt or 0)) then
    return
  end

  local list = BN.Under(Store(), "rich")
  local one = list[mark] or {}

  one.name, one.own, one.best, one.at = name, Long(own), Long(best), time()
  one.debt = debt or one.debt or 0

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
    return Casino.Ever() and BN.Switch.On("casino") and "k" .. Riches.Words(true) or nil
  end, function(sender, _, more)
    local text = match(";" .. more, ";k([%w%.]+);")

    if text then
      Riches.Heard(sender, text, tonumber(match(";" .. more, ";c(%d+);") or 0))
    end
  end)
  BN.Every(5, function()
    BN.Safe(Ring)
  end)
  BN.Every(15, function()
    if BN.PageOpen("casino") then
      BN.Safe(Look)
    end
  end)
end)
