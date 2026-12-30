-- Where new cowpies come from. Everybody begins with some, and dungeons and raids bring a few more, but whoever has gambled all of them away can only ask one person: Moophisto. He sees who asks, and gives
-- or doesn't. Each time it goes on that player's tab as a debt to him. It isn't real: there's no gold in it anywhere, only a number that grows. Every 15,000 of it make one a level more of a
-- Moogenerate, and everybody in the Cowsino sees that. Whoever pays cowpies back gets rid of it again.
--
-- Only Moophisto can give, because every answer carries his seal (Seal.lua), and nobody else can make one. In the hidden channel that all of his addons are in:
--   cowask;<number>;<how many>;<cowpies>;<debt>;<what one says>;?     somebody asks. Everybody hears it, and only his addon listens.
--   cowpay;<letters>;?                                                his answer: "T", the number, how many (0: no), and the seal
--   cowmoo;?                                                          he's here, so whoever still waits asks again
-- What somebody owes also stands behind his greeting ("c45000"), for the leaderboard.

local _, BN = ...

local Casino, Seal = BN.Casino, BN.Seal
local floor, max, min, random = math.floor, math.max, math.min, math.random
local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub

local STEP = 15000                      -- so much debt is one level
local BETWEEN, SEAL = "\1", 128
local AGAIN, SOON = 1500, 90            -- seconds until you ask once more by yourself, and at least so many in between
local PLEA = 60                         -- letters of what one says to it
local KEEP, OLD = 14 * 86400, 30 * 86400        -- so long an answer is kept, and what somebody owes
local ASKS = 60                         -- so many requests are kept
local TOP = 25                          -- so many are on the list of those who owe the most
local MOST = 1000000                    -- nobody gets more at once
local HERE = 300                        -- seconds between two times that he says he's here

local Tokens = { STEP = STEP, PLEA = PLEA, AMOUNTS = { 1000, 5000, 15000 } }

BN.Tokens = Tokens

-- the names of the levels. From the last one on they stay the same.
Tokens.TITLES = { "Casual Calf", "Cow Tipper", "Hay Roller", "Milk Money Maniac", "Barn Burner", "Credit Cow", "Reckless Rancher", "Udder Disaster", "Bankrupt Bull", "Grand Moogenerate" }

local saidAt, hereAt = -9999, -9999
local dueAt                             -- he's back, so ask again then
local jobs, working = {}, false

-- BN.db.casino: debt, ask = { id, amount, plea, at }, answers = id -> when it came, owes = name -> { debt, at }. His own: asks = name -> { id, amount, cowpies, debt, plea, at }, gave = id -> { raw, at }
local function Store()
  return BN.Under(BN.db, "casino")
end

-- (He doesn't owe himself anything.)
function Tokens.Debt()
  return BN.db and not BN.Bell.Boss() and Store().debt or 0
end

function Tokens.Level(debt)
  return floor((debt or Tokens.Debt()) / STEP)
end

-- the name of a level, or nil for somebody who owes less than the first one
function Tokens.Title(level)
  return level > 0 and Tokens.TITLES[min(level, #Tokens.TITLES)] or nil
end

-- What others owe

function Tokens.Heard(name, debt)
  local owes = BN.Under(Store(), "owes")

  if debt and debt >= STEP then
    owes[name] = { debt = debt, at = time() }
  else
    owes[name] = nil
  end
end

-- the title of somebody, by name, or nil
function Tokens.Of(name)
  local one = name == BN.name and { debt = Tokens.Debt() } or BN.db and BN.Under(Store(), "owes")[name]

  return one and Tokens.Title(Tokens.Level(one.debt)) or nil
end

-- those who owe the most: { name, debt, level, title, me }. Each account once, see Riches.lua.
function Tokens.Board()
  local list = BN.Riches.List("debt")

  while #list > TOP do
    table.remove(list)
  end

  for _, one in ipairs(list) do
    one.level = Tokens.Level(one.debt)
    one.title = Tokens.Title(one.level)
  end

  return list
end

-- Asking

local function Number(seed)
  return format("%x%04x", time(), (seed or random(65536)) % 65536)
end

-- what you wait for, or nil
function Tokens.Waiting()
  return Store().ask
end

local function Say()
  local one = Store().ask

  if one then
    saidAt, dueAt = GetTime(), nil
    MooHerd:Tell(function()
      return Store().ask == one and format("cowask;%s;%d;%d;%d;%s;?", one.id, one.amount, Casino.Chips(), Tokens.Debt(), BN.Channel.Sober(one.plea)) or nil
    end)
  end
end

-- You ask him for so many. plea: a few words for him
function Tokens.Ask(amount, plea)
  if Tokens.CanGive() then
    return false
  end

  plea = strtrim(sub(gsub(plea or "", "[;?|%c]", " "), 1, PLEA))
  Store().ask = { id = Number(), amount = amount, plea = plea, at = time() }
  Say()
  BN.Changed()

  return true
end

function Tokens.Cancel()
  Store().ask = nil
  BN.Changed()
end

-- You pay back. nil: as much as you can. Gives back how many it were.
function Tokens.Pay(amount)
  local store = Store()
  local before = Tokens.Level()

  amount = min(amount or store.chips, Tokens.Debt(), store.chips)

  if amount <= 0 or not Casino.Stake(amount) then
    return 0
  end

  store.debt = Tokens.Debt() - amount
  store.debt = store.debt > 0 and store.debt or nil
  Casino.Sound("LOOTWINDOWCOINSOUND")

  if not store.debt then
    Casino.Tell("You're out of it! Moophisto is almost a little sad.")
  elseif Tokens.Level() < before then
    Casino.Tell(BN.Speak("Moogenerate level %d. You're getting better!", Tokens.Level()))
  else
    Casino.Tell(BN.Speak("%s less on your tab", BN.Tongue(BN.Plural(amount, "cowpie"))))
  end

  BN.Guests.Look()
  BN.Changed()

  return amount
end

-- the answer: what's in it, when it's from him
local function Read(raw)
  local bytes = type(raw) == "string" and Seal.Unpack(raw) or ""

  if #bytes <= SEAL then
    return nil
  end

  local body = sub(bytes, 1, -SEAL - 1)
  local id, amount = match(body, "^T\1(%x+)\1(%d+)$")

  return id, tonumber(amount), body, sub(bytes, -SEAL)
end

local function Take(rest)
  local store = Store()
  local id, amount, body, seal = Read(match(rest, "^([^;]+);"))

  -- only the answer to your own question counts, and only once
  if not id or not store.ask or store.ask.id ~= id or BN.Under(store, "answers")[id] or amount > MOST or not Seal.Check(body, seal) then
    return
  end

  store.answers[id], store.ask = time(), nil

  if amount <= 0 then
    BN.Safe(Casino.Notice, "Moophisto says no", "Not this time. You can ask him again.", "To the Cowsino", function() BN.OpenPage("casino", "tab") end, "All right")
  else
    local before = Tokens.Level()

    store.debt = Tokens.Debt() + amount
    Casino.Back(amount)
    Casino.Sound("LOOTWINDOWCOINSOUND")

    local level = Tokens.Level()
    local line = level > before and BN.Speak("Moogenerate level %d: %s", level, BN.Tongue(Tokens.Title(level))) or BN.Speak("Your tab: %s", BN.Tongue(BN.Plural(store.debt, "cowpie")))

    Casino.Tell(BN.Speak("Moophisto gives you %s. It's on your tab.", BN.Tongue(BN.Plural(amount, "cowpie"))))
    BN.Safe(Casino.Notice, BN.Speak("Moophisto gives you %s", BN.Tongue(BN.Plural(amount, "cowpie"))), line, "To the Cowsino", function() BN.OpenPage("casino") end, "Later")
    BN.Guests.Look()

    if level > before then
      BN.Safe(Casino.Leveled, level)
    end
  end

  BN.Changed()
end

-- a gift of his for everybody, see Bell.lua. That one doesn't go on the tab.
function Tokens.Gift(number, amount, text)
  local store = Store()
  local gifts = BN.Under(store, "gifted")

  if gifts[number] or not amount or amount <= 0 or amount > MOST then
    return
  end

  gifts[number] = time()
  Casino.Back(amount)
  BN.Safe(Casino.Notice, BN.Speak("%s from Moophisto, on the house!", BN.Tongue(BN.Plural(amount, "cowpie"))), text ~= "" and text or "He's in a good mood today.", "To the Cowsino", function() BN.OpenPage("casino") end, "Later")
  BN.Changed()
end

-- His side

function Tokens.CanGive()
  return BN.Bell.CanRing()
end

-- who asks him, the longest waiting first: { name, id, amount, cowpies, debt, plea, at }
function Tokens.Asks()
  local list = {}

  for name, one in pairs(BN.Under(Store(), "asks")) do
    one.name = name
    list[#list + 1] = one
  end

  table.sort(list, function(a, b) return a.at < b.at end)

  return list
end

local function Asked(rest, sender)
  if not Tokens.CanGive() then
    return
  end

  local id, amount, tokens, debt, plea = match(rest, "^(%x+);(%d+);(%d+);(%d+);([^;]*);")

  if not id then
    return
  end

  local store = Store()
  local gave = BN.Under(store, "gave")[id]

  -- he has answered already, and it didn't arrive
  if gave then
    if GetTime() - (gave.again or -999) > 60 then
      gave.again = GetTime()
      MooHerd:Tell(format("cowpay;%s;?", gave.raw))
    end

    return
  end

  local asks = BN.Under(store, "asks")
  local new, count = not asks[sender] or asks[sender].id ~= id, 0

  for _ in pairs(asks) do
    count = count + 1
  end

  if new and count >= ASKS and not asks[sender] then
    return
  end

  asks[sender] = { id = id, amount = min(tonumber(amount), MOST), tokens = tonumber(tokens), debt = tonumber(debt), plea = sub(BN.Channel.Unsober(plea), 1, PLEA), at = asks[sender] and asks[sender].at or time() }

  if new then
    Tokens.fresh = true
    BN.Changed()
  end
end

-- one seal after the other, because each of them takes the game a moment
local function Work()
  local job = table.remove(jobs, 1)

  working = job ~= nil

  if not job then
    return
  end

  local body = table.concat({ "T", job.id, job.amount }, BETWEEN)

  Seal.Make(Seal.Key(BN.db.bellkey), body, function(seal)
    if seal then
      local raw = Seal.Pack(body .. seal)

      BN.Under(Store(), "gave")[job.id] = { raw = raw, at = time() }
      MooHerd:Tell(format("cowpay;%s;?", raw))
    end

    Work()
    BN.Changed()
  end)
end

-- He gives somebody so many. 0: he doesn't.
function Tokens.Give(name, amount)
  local asks = BN.Under(Store(), "asks")
  local one = asks[name]

  if not one or not Tokens.CanGive() then
    return false
  end

  asks[name] = nil
  amount = max(0, min(floor(amount), MOST))
  jobs[#jobs + 1] = { id = one.id, amount = amount }

  if amount > 0 then
    BN.Riches.Given(name, (one.debt or 0) + amount)
  end

  if not working then
    Work()
  end

  BN.Changed()

  return true
end

function Tokens.Busy()
  return working and #jobs + 1 or 0
end

-- he's here, so whoever waits says it again
function Tokens.Here()
  if Tokens.CanGive() and GetTime() - hereAt > HERE then
    hereAt = GetTime()
    MooHerd:Tell("cowmoo;?")
  end
end

BN.Start(function()
  local store = Store()

  for id, at in pairs(BN.Under(store, "answers")) do
    store.answers[id] = time() - at < OLD and at or nil
  end

  for id, one in pairs(BN.Under(store, "gave")) do
    store.gave[id] = time() - one.at < KEEP and one or nil
  end

  MooHerd:Listen("cowask", Asked)
  -- with the Cowsino switched off nothing of it is said, but what Moophisto has given still comes
  MooHerd:Listen("cowpay", Take)
  MooHerd:Listen("cowmoo", function()
    -- not all of them at the same moment, and nobody too soon after the last time
    if store.ask and BN.Switch.On("casino") then
      dueAt = max(GetTime() + random() * 20, saidAt + SOON)
    end
  end)
  MooHerd:Greet(function() return BN.Switch.On("casino") and Tokens.Debt() > 0 and "c" .. Tokens.Debt() or nil end, function(sender, _, more)
    local debt = match(";" .. more, ";c(%d+);")

    Tokens.Heard(sender, tonumber(debt) or 0)
  end)
  BN.Every(10, function()
    if not BN.Switch.On("casino") then
      return
    end

    if store.ask and MooHerd:Inside() and (GetTime() - saidAt > (saidAt < 0 and 0 or AGAIN) or dueAt and GetTime() >= dueAt) and not UnitIsAFK("player") then
      Say()
    end

    -- he hears it at the login, and after that whenever somebody asks
    if MooHerd:Inside() and hereAt < 0 then
      Tokens.Here()
    end

    if Tokens.fresh and Tokens.CanGive() and not UnitAffectingCombat("player") and not BN.PageOpen("casino") and #Tokens.Asks() > 0 then
      Tokens.fresh = nil

      local list = Tokens.Asks()

      Casino.Notice(#list == 1 and BN.Speak("%s asks you for %s", list[1].name, BN.Tongue(BN.Plural(list[1].amount, "cowpie"))) or BN.Speak("%d players ask you for cowpies", #list), list[1].plea ~= "" and list[1].plea or "Give them some, or don't.",
        "Show me", function() BN.OpenPage("casino", "tab") end, "Later")
    end
  end)
end)
