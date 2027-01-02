-- What things really sell for. The auction house only shows what people ask, and nobody may ever pay that. So once after the login each panel tells the others what its owner has sold there in the last 48 hours: which
-- thing, how many auctions and pieces, and for how much one of them went. No names of buyers, and nothing older. It's only a few lines, so that it doesn't flood the server, and whoever turns it off (Settings) doesn't
-- see the numbers of the others either.
--
--   MOO1 sold;<account 6><part 1><of 1><sales>;?     the sales of one player, 15 letters for each
--   MOO1 soldq;<accounts that are known here>;?      asked once after the login: does anybody know more?
--   MOO1 solda;<name>;?                              somebody answers this one already
-- These go through the channel that all of Moophisto's addons share (Herd.lua). What others have told before one was online comes behind the hidden prefix, from one player to the other one: <account 6><part 1><of 1><how old 1><sales>
--
-- A sale: <what 4><when 1><auctions 2><pieces 3><price for one, in copper 5>, in letters that count from 0 to 63. What: the number of an item, or _ and the number of an affix. When: in steps of six hours.

local _, TP = ...

local Channel = TP.Channel
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, concat, format, gsub, lower, match, sub = string.byte, table.concat, string.format, string.gsub, string.lower, string.match, string.sub

local PREFIX = "MTPSold"
local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local HOUR, LONG = 3600, 48 * 3600      -- nothing older than that counts
local STEP = 6 * HOUR
local SALE, EACH, PARTS = 15, 13, 8     -- letters of a sale, so many in one line, and so many lines at most
local FROM, TO = 50, 160                -- seconds after the login until it's said, by chance, so that not everybody talks at once
local REST = 3600                       -- it isn't said again before that, however often somebody logs in
local ASKS, ANSWERS = 25, 9             -- seconds until it's asked who knows more, and until somebody has answered that
local GIVES, PACE = 70, 0.2             -- so many players at most in one answer, and seconds between two lines of it
local MOST, ALL = 400, 12000            -- so many players are kept, and so many sales of theirs
local DEAREST = 64 ^ 5 - 1
local SURE, SELLERS = 5, 2              -- with so many auctions of so many players a price is good enough to go by

local WHERE = {}

for index = 1, 64 do
  WHERE[byte(ABC, index)] = index - 1
end

local function Code(number, letters)
  local text = ""

  number = floor(number)

  for _ = 1, letters do
    text = sub(ABC, number % 64 + 1, number % 64 + 1) .. text
    number = floor(number / 64)
  end

  return text
end

local function Read(text, at, letters)
  local number = 0

  for index = at, at + letters - 1 do
    number = number * 64 + (WHERE[byte(text, index) or 0] or 0)
  end

  return number
end

-- "12345" and "V12", the keys of the prices. An affix that's only known by its name has no number that others would know.
local function What(key)
  local affix = TP.AffixKey(key)
  local number = tonumber(match(affix or key, "^V?(%d+)"))

  if not number or number < 1 then
    return nil
  elseif affix then
    return number < 64 ^ 3 and "_" .. Code(number, 3) or nil
  end

  return number < 63 * 64 ^ 3 and Code(number, 4) or nil
end

local function KeyOf(text, at)
  return sub(text, at, at) == "_" and "V" .. Read(text, at + 1, 3) or tostring(Read(text, at, 4))
end

local function On()
  return TP.realm ~= nil and TP.opt.soldshare and true or false
end

TP.SharesSales = On

local function Store()
  if type(TP.realm.sales) ~= "table" then
    TP.realm.sales = {}
  end

  return TP.realm.sales
end

-- six letters for all of your characters, only so that nothing of yours counts twice
local function Sign()
  if type(TP.realm.soldsign) ~= "string" or #TP.realm.soldsign ~= 6 then
    TP.realm.soldsign = Code(random(1, 64 ^ 3 - 1), 3) .. Code(random(0, 64 ^ 3 - 1), 3)
  end

  return TP.realm.soldsign
end

-- What's known: key -> { sign -> { { at, auctions, pieces, price }, ... } }

local index, order = {}, {}             -- order: sign -> how many sales of that one are in there
local yours, yoursFrom = nil, nil
local answers, answersAt = {}, -99

local function Out(sign)
  if order[sign] then
    for _, who in pairs(index) do
      who[sign] = nil
    end

    order[sign] = nil
  end
end

local function In(sign, at, text)
  Out(sign)

  local count = 0

  for place = 1, #text - SALE + 1, SALE do
    local key, when = KeyOf(text, place), at - (Read(text, place + 4, 1) + 0.5) * STEP
    local auctions, pieces, price = Read(text, place + 5, 2), Read(text, place + 7, 3), Read(text, place + 10, 5)

    if auctions > 0 and pieces >= auctions and price > 0 and time() - when < LONG then
      local who = index[key] or {}

      index[key] = who
      who[sign] = who[sign] or {}
      who[sign][#who[sign] + 1] = { when, auctions, pieces, price }
      count = count + 1
    end
  end

  order[sign], answers = count > 0 and count or nil, {}
end

-- what somebody has told: the last one of him counts, and the oldest ones go when there are too many
local function Keep(sign, at, text)
  local store = Store()
  local old = tonumber(match(store[sign] or "", "^(%d+)"))

  if sign == Sign() or old and old >= at or at < time() - LONG or at > time() + 600 then
    return false
  end

  store[sign] = format("%d|%s", at, text)
  In(sign, at, text)

  local list, all = {}, 0

  for one, kept in pairs(store) do
    list[#list + 1] = { one, tonumber(match(kept, "^(%d+)")) or 0, #kept / SALE }
  end

  table.sort(list, function(a, b) return a[2] > b[2] end)

  for number, one in ipairs(list) do
    all = all + one[3]

    if number > MOST or all > ALL or one[2] < time() - LONG then
      store[one[1]] = nil
      Out(one[1])
    end
  end

  return true
end

-- how many others one knows something of
local function Count()
  local count = 0

  for _, kept in pairs(Store()) do
    count = count + ((tonumber(match(kept, "^(%d+)")) or 0) > time() - LONG and 1 or 0)
  end

  return count
end

-- your own sales as such a text: what has brought most comes first
local function Mine(lines)
  local groups, list = {}, {}

  for _, one in ipairs(TP.SalesSince(time() - LONG)) do
    local what = What(one.key)

    if what then
      local slot = min(7, floor(max(0, time() - one.when) / STEP))
      local id = what .. slot
      local group = groups[id]

      if not group then
        group = { what = what, slot = slot, auctions = 0, pieces = 0, sum = 0 }
        groups[id], list[#list + 1] = group, group
      end

      group.auctions, group.pieces, group.sum = group.auctions + 1, group.pieces + one.count, group.sum + one.copper
    end
  end

  table.sort(list, function(a, b)
    if a.sum ~= b.sum then
      return a.sum > b.sum
    end

    return a.what .. a.slot < b.what .. b.slot
  end)

  for number, one in ipairs(list) do
    list[number] = number <= lines * EACH and one.what .. Code(one.slot, 1) .. Code(min(one.auctions, 4095), 2) .. Code(min(one.pieces, 64 ^ 3 - 1), 3) .. Code(min(DEAREST, max(1, one.sum / one.pieces)), 5) or nil
  end

  return concat(list)
end

-- the middle price: half of all pieces went for less. Nobody counts for more than all the others together, so that one player can't make a price.
local function Middle(sales, sellers)
  local each, all = {}, 0

  for _, one in ipairs(sales) do
    each[one[5]] = (each[one[5]] or 0) + one[3]
    all = all + one[3]
  end

  for sign, pieces in pairs(each) do
    each[sign] = sellers > 1 and pieces > all / 2 and max(1, all - pieces) / pieces or 1
  end

  local whole, run = 0, 0

  table.sort(sales, function(a, b) return a[4] < b[4] end)

  for _, one in ipairs(sales) do
    whole = whole + one[3] * each[one[5]]
  end

  for _, one in ipairs(sales) do
    run = run + one[3] * each[one[5]]

    if run >= whole / 2 then
      return one[4]
    end
  end
end

-- What a thing has really sold for in the last 48 hours: { price = for one piece, auctions, pieces, day = pieces in the last 24 hours, dayAuctions, sellers, sure = one can go by it }, or nil when nobody has told about it
function TP.Really(key)
  if not On() or type(key) ~= "string" then
    return nil
  end

  key = TP.AffixKey(key) or TP.Base(key)

  -- what you've sold yourself counts, too
  if yoursFrom ~= TP.turn and (not yours or GetTime() - yours > 5) then
    yours, yoursFrom = GetTime(), TP.turn
    In("yours", time(), Mine(64))
  end

  if GetTime() - answersAt > 60 then
    answers, answersAt = {}, GetTime()
  end

  if answers[key] == nil then
    local sales, sum, sellers = {}, { auctions = 0, pieces = 0, day = 0, dayAuctions = 0 }, 0

    for sign, list in pairs(index[key] or {}) do
      local counts = false

      for _, one in ipairs(list) do
        local old = time() - one[1]

        if old < LONG then
          counts = true
          sales[#sales + 1] = { one[1], one[2], one[3], one[4], sign }
          sum.auctions, sum.pieces = sum.auctions + one[2], sum.pieces + one[3]

          if old < LONG / 2 then
            sum.day, sum.dayAuctions = sum.day + one[3], sum.dayAuctions + one[2]
          end
        end
      end

      sellers = sellers + (counts and 1 or 0)
    end

    if sales[1] then
      sum.sellers, sum.price = sellers, Middle(sales, sellers)
      sum.sure = sum.auctions >= SURE and sellers >= SELLERS
      answers[key] = sum
    else
      answers[key] = false
    end
  end

  return answers[key] or nil
end

-- "37 in 24 hours, for 1g 20s each"
function TP.ReallyWords(key)
  local real = TP.Really(key)

  if not real then
    return nil
  end

  local day = real.day > 0

  return format("for %s each, %d in %d hours", TP.Coins(real.price), day and real.day or real.pieces, day and 24 or 48), real
end

-- how many players have told something, for the settings
function TP.SalesHeard()
  return On() and Count() or 0
end

-- Telling

local function Say(text)
  local count = floor((#text - 1) / (EACH * SALE)) + 1

  for part = 1, count do
    MooHerd:Tell(format("sold;%s;?", Channel.Sober(Sign() .. Code(part, 1) .. Code(count, 1) .. sub(text, (part - 1) * EACH * SALE + 1, part * EACH * SALE))))
  end
end

local tellAt, askAt, asked              -- when it's time for these two, and until when an answer may come
local coming = {}                       -- sign -> { from, of, at, parts }

local function Tell()
  local text = Mine(PARTS)

  -- the same again right after a reload says nothing new
  if text == "" or time() - (tonumber(TP.realm.toldsales) or 0) < REST then
    return
  end

  TP.realm.toldsales = time()
  Say(text)
end

-- one of several lines about the same player. Returns all of it when it's complete.
local function Part(from, sign, part, of, text, old)
  local one = coming[sign]

  if part < 1 or of < 1 or of > PARTS or part > of or #text % SALE ~= 0 or #text > EACH * SALE then
    return nil
  elseif not one or one.from ~= from or one.of ~= of or one.old ~= old or GetTime() - one.at > 60 then
    one = { from = from, of = of, old = old, parts = {} }
    coming[sign] = one
  end

  one.parts[part], one.at = text, GetTime()

  for number = 1, of do
    if not one.parts[number] then
      return nil
    end
  end

  coming[sign] = nil

  return concat(one.parts)
end

MooHerd:Listen("sold", function(rest, sender)
  local text = On() and match(rest, "^([^;]+);")

  if text then
    text = Channel.Unsober(text)

    local whole = Part(sender, sub(text, 1, 6), Read(text, 7, 1), Read(text, 8, 1), sub(text, 9))

    if whole and Keep(sub(text, 1, 6), time(), whole) then
      TP.Changed()
    end
  end
end)

-- What others have told before you came

local outbox, waits = {}, {}            -- lines for somebody, and who has asked: name -> when it's our turn to answer

MooHerd:Listen("soldq", function(rest, sender)
  local knows = tonumber(match(rest, "^(%d+);"))

  if On() and knows and sender ~= TP.name and #outbox == 0 and Count() > knows + max(2, knows / 4) then
    waits[sender] = GetTime() + random() * ANSWERS
  end
end)

MooHerd:Listen("solda", function(rest)
  local name = match(rest, "^([^;]+);")

  if name then
    waits[name] = nil
  end
end)

local sending = false

local function Send()
  local line = table.remove(outbox, 1)

  sending = line ~= nil

  if line then
    SendAddonMessage(PREFIX, line[2], "WHISPER", line[1])
    TP.After(PACE, Send)
  end
end

local function Give(name)
  local list = {}

  for sign, kept in pairs(Store()) do
    local at, text = match(kept, "^(%d+)|(.*)$")

    at = tonumber(at)

    if at and time() - at < LONG - STEP and text ~= "" then
      list[#list + 1] = { sign, at, text }
    end
  end

  table.sort(list, function(a, b) return a[2] > b[2] end)

  for number = 1, min(GIVES, #list) do
    local sign, at, text = list[number][1], list[number][2], list[number][3]
    local count = floor((#text - 1) / (EACH * SALE)) + 1

    for part = 1, count do
      outbox[#outbox + 1] = { name, sign .. Code(part, 1) .. Code(count, 1) .. Code(min(63, floor((time() - at) / HOUR + 0.5)), 1) .. sub(text, (part - 1) * EACH * SALE + 1, part * EACH * SALE) }
    end
  end

  if not sending then
    Send()
  end
end

TP.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix == PREFIX and way == "WHISPER" and On() and asked and GetTime() < asked and type(text) == "string" and #text > 9 then
    local old = Read(text, 9, 1)
    local whole = Part(sender, sub(text, 1, 6), Read(text, 7, 1), Read(text, 8, 1), sub(text, 10), old)

    -- as long as something comes the next one may, too
    asked = max(asked, GetTime() + 15)

    if whole then
      Keep(sub(text, 1, 6), time() - old * HOUR, whole)
    end
  end
end)

-- he has left in the middle of it: the rest doesn't go to nobody
TP.On("CHAT_MSG_SYSTEM", function(text)
  local name = outbox[1] and Channel.NotThere(text)

  for index = #outbox, 1, -1 do
    if name and lower(outbox[index][1]) == lower(name) then
      table.remove(outbox, index)
    end
  end
end)

TP.OnStart(function()
  local begun = GetTime()

  tellAt = begun + random(FROM, TO)
  askAt = begun + ASKS + random() * 15

  -- what's still good from the last time, a few at once
  local list = {}

  for sign, kept in pairs(Store()) do
    list[#list + 1] = { sign, kept }
  end

  local function Load()
    for _ = 1, 15 do
      local one = table.remove(list)

      if not one then
        return
      end

      local at, text = match(type(one[2]) == "string" and one[2] or "", "^(%d+)|([%w%-_]*)$")

      at = tonumber(at)

      if at and time() - at < LONG and #text % SALE == 0 then
        In(one[1], at, text)
      else
        Store()[one[1]] = nil
      end
    end

    TP.After(0.2, Load)
  end

  Load()

  local function Look()
    TP.After(1, Look)

    if not On() then
      waits, outbox = {}, {}
      return
    elseif askAt and GetTime() > askAt then
      askAt, asked = nil, GetTime() + ANSWERS + 20
      MooHerd:Tell(format("soldq;%d;?", Count()))
    elseif tellAt and GetTime() > tellAt then
      tellAt = nil
      Tell()
    end

    for name, at in pairs(waits) do
      if GetTime() > at then
        waits = {}
        MooHerd:Tell(format("solda;%s;?", name))
        Give(name)
        break
      end
    end
  end

  TP.After(1, Look)
end)
