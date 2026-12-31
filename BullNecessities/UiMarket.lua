-- The market for layouts of MooUI: everybody can offer his own, sees those of the others with a picture of each, tries one with a click, and says which ones he likes. Next to each stands how many like it and how
-- many play with it. All of that travels through the hidden channel, because an addon can't reach the internet. Offers stay when somebody logs out: whoever has heard one tells it on.
--   lay;<offer>;<account><seconds>;<part><of>;<text>;?     an offer, or a part of a long one. Its text: style, class, "by", its name and the code, or an x when it was taken back.
--   fan;<account>;<seconds>;<the one that he plays with>;<those that he likes>;?
--   lays;?                                                somebody opens the market and hardly knows any
-- An account is six letters that mean nothing, made once. They're only there so that everybody counts once, no matter with how many characters he plays.

local _, BN = ...

local My = BN.MooUI
local floor, max, min, random = math.floor, math.max, math.min, math.random
local concat = table.concat
local find, format, gmatch, gsub, lower, match, sub = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local ABC = "0123456789ABCDEFGHJKLMNPQRTUVWXYZabcdefghijkmnopqrtuvwxyz"     -- without s, see Channel.Sober, and without those that look alike
local BEGAN = 1767225600                -- January 1, 2026: seconds are counted from there
local ROOM = 190                        -- letters of a text that fit into one line
local NAME = 24                         -- letters of a name
local YOURS = 5                         -- so many offers for each account
local LIKES = 38                        -- and so many that one can like, because they have to fit into a line
local MOST, FANS = 150, 800             -- offers and accounts that are kept
local DAY = 86400
local LIVE = 14 * DAY                   -- seconds: whoever hasn't been heard from for so long doesn't play with it any more
local GONE = 45 * DAY                   -- and so long it's remembered that an offer was taken back
local AFTER = 60                        -- seconds after login
local PAUSE, EACH = 30, 7               -- seconds between two lines of yours, and more of them for every other player who's there
local QUIET, ASKED = 2700, 50           -- so long nobody says the same again, and how long when somebody has asked for them
local OPEN, AGAIN = 60, 1500            -- seconds that such a question counts, and until you ask the next one
local LETTERS = { WARRIOR = "w", PALADIN = "p", HUNTER = "h", ROGUE = "r", PRIEST = "i", DEATHKNIGHT = "d", SHAMAN = "a", MAGE = "m", WARLOCK = "k", DRUID = "u" }
local CLASSES = {}

for class, letter in pairs(LETTERS) do
  CLASSES[letter] = class
end

local Market = {}

My.Market = Market

-- the three that are always there
Market.BUILT = { { id = "Moo1m", style = "melee" }, { id = "Moo1c", style = "caster" }, { id = "Moo1r", style = "ranged" } }

local saidAt = {}                       -- an offer or an account -> when it was in the channel last, whoever said it
local coming = {}                       -- parts of an offer that isn't complete yet
local lineAt, askedAt, hurryAt = 0, -AGAIN, nil
local waiting = false
local counts                            -- { likes = { offer -> number }, users = { offer -> number } }, or nil when something has changed

local function Word(count)
  local word = {}

  for index = 1, count do
    local at = random(#ABC)

    word[index] = sub(ABC, at, at)
  end

  return concat(word)
end

local function Now()
  return max(0, time() - BEGAN)
end

local function Store()
  local store = BN.Under(BN.db, "layouts")

  for _, name in ipairs({ "offers", "fans", "likes" }) do
    store[name] = type(store[name]) == "table" and store[name] or {}
  end

  if type(store.account) ~= "string" or not match(store.account, "^%w%w%w%w%w%w$") then
    store.account = Word(6)
  end

  return store
end

-- a name that can travel, or nil when nothing is left of it
function Market.Clean(name)
  name = gsub(gsub(type(name) == "string" and name or "", "[|;,~%^%c]", ""), "%s+", " ")
  name = match(name, "^%s*(.-)%s*$")

  -- letters with a sign on top are two bytes, and half of one would be no letter at all
  while #name > NAME do
    name = gsub(name, "[^\128-\191][\128-\191]*$", "")
  end

  return name ~= "" and name or nil
end

local function Built(id)
  for _, one in ipairs(Market.BUILT) do
    if one.id == id then
      return one
    end
  end
end

-- the number that a style has here
function Market.Built(style)
  for _, one in ipairs(Market.BUILT) do
    if one.style == style then
      return one.id
    end
  end
end

-- What you play with: an offer, or one of the three. nil when that's something of your own.
function Market.Mine()
  local set = My.On() and My.Set()

  return set and set.id or nil
end

-- one of the offers of other players, as { layout, name }, or nil when it's one of the three or not there any more
function Market.Get(id)
  local one = Store().offers[id]
  local layout = type(one) == "table" and not one.gone and My.Read(one.code)

  return layout and { layout = layout, name = one.name } or nil
end

local function Changed()
  counts = nil
  BN.Changed()
end

-- Counting

local function Add(list, id)
  list[id] = (list[id] or 0) + 1
end

local function Count()
  if counts then
    return counts
  end

  local store, now = Store(), Now()

  counts = { likes = {}, users = {} }

  for account, fan in pairs(store.fans) do
    if type(fan) == "table" and account ~= store.account then
      for id in gmatch(type(fan[3]) == "string" and fan[3] or "", "%w%w%w%w%w") do
        Add(counts.likes, id)
      end

      if type(fan[2]) == "string" and now - (tonumber(fan[1]) or 0) < LIVE then
        Add(counts.users, fan[2])
      end
    end
  end

  for id in pairs(store.likes) do
    Add(counts.likes, id)
  end

  if Market.Mine() then
    Add(counts.users, Market.Mine())
  end

  return counts
end

-- Every offer: { id, by, name, style, class, at, layout, code, likes, users, liked, mine, worn }. style: only those, or nil. order: "likes", "users" or "new".
function Market.List(style, order)
  local store, tally, list = Store(), Count(), {}
  local worn = Market.Mine()

  local function Put(one)
    if not style or one.style == style then
      one.likes, one.users, one.liked, one.worn = tally.likes[one.id] or 0, tally.users[one.id] or 0, store.likes[one.id] and true or false, worn == one.id
      list[#list + 1] = one
    end
  end

  for index, one in ipairs(Market.BUILT) do
    Put({ id = one.id, by = "Moophisto", name = My.STYLE[one.style].title, style = one.style, at = 0, layout = My.Fresh(one.style), built = index })
  end

  for id, one in pairs(store.offers) do
    local layout = type(one) == "table" and not one.gone and My.Read(one.code)

    if layout then
      Put({ id = id, by = one.by, name = one.name, style = layout.style, class = one.class, at = tonumber(one.at) or 0, layout = layout, mine = one.account == store.account })
    end
  end

  table.sort(list, function(one, other)
    -- new ones first means that, and otherwise the three that everybody begins with come first as long as nobody has said anything
    local a, b = order == "new" and one.at or one[order or "likes"], order == "new" and other.at or other[order or "likes"]

    if a ~= b then
      return a > b
    elseif (one.built or 9) ~= (other.built or 9) then
      return (one.built or 9) < (other.built or 9)
    end

    return lower(one.name) < lower(other.name) or lower(one.name) == lower(other.name) and one.id < other.id
  end)

  return list
end

-- Offering

-- the time of an offer that takes the place of another one: later than that in any case
local function Later(old)
  return max(Now(), old and (tonumber(old.at) or 0) + 1 or 0)
end

-- so many of yours are out there
function Market.Yours()
  local store, count, same = Store(), 0, {}

  for id, one in pairs(store.offers) do
    if type(one) == "table" and one.account == store.account and not one.gone then
      count = count + 1
      same[lower(one.name)] = id
    end
  end

  return count, same
end

-- Offers what you see right now. With the name of one of yours it takes its place. Returns true, or false and why not.
function Market.Share(name)
  name = Market.Clean(name)

  if not name then
    return false, "Give it a name first."
  end

  local store = Store()
  local count, same = Market.Yours()
  local id = same[lower(name)]

  if not id and count >= YOURS then
    return false, format("You have %d out there, and that's the most. Take one back first.", YOURS)
  end

  if not id then
    repeat
      id = Word(5)
    until not store.offers[id] and not Built(id)
  end

  store.offers[id] = { by = BN.name, account = store.account, at = Later(store.offers[id]), class = BN.class, name = name, code = My.Code(My.Layout(), true) }
  saidAt[id], lineAt = nil, 0
  -- now that's the one that you play with
  My.Save(name, id)
  Changed()

  return true
end

function Market.TakeBack(id)
  local store = Store()
  local one = store.offers[id]

  if one and one.account == store.account then
    store.offers[id] = { by = BN.name, account = store.account, at = Later(one), gone = true }
    saidAt[id], lineAt = nil, 0
    Changed()
  end
end

-- likes one, or doesn't any more. Returns false when there are too many already.
function Market.Like(id)
  local store, count = Store(), 0

  if store.likes[id] then
    store.likes[id] = nil
  else
    for _ in pairs(store.likes) do
      count = count + 1
    end

    if count >= LIKES then
      return false
    end

    store.likes[id] = true
  end

  saidAt[store.account], lineAt = nil, min(lineAt, GetTime() + 4)
  Changed()

  return true
end

-- Listening

-- one more, and the ones that nobody needs any more go
local function Prune(list, most, old, worth)
  local keys = {}

  for key, one in pairs(list) do
    if type(one) ~= "table" or old(one) then
      list[key] = nil
    else
      keys[#keys + 1] = key
    end
  end

  if #keys > most then
    table.sort(keys, function(one, other)
      local a, b = worth(one, list[one]), worth(other, list[other])

      return a > b or a == b and one < other
    end)

    for index = most + 1, #keys do
      list[keys[index]] = nil
    end
  end
end

local function Take(id, account, at, text, sender)
  local store = Store()
  local old = store.offers[id]

  saidAt[id] = GetTime()

  if account == store.account or Built(id) or at > Now() + DAY or old and (old.account ~= account or (tonumber(old.at) or 0) >= at) then
    return
  end

  local letter, by, name, code = match(text, "^(%l)([^,|%c]+),([^,|%c]+),(MU1[%w_%-%.]+)$")
  local gone = match(text, "^x([^,|%c]+)$")

  if gone then
    store.offers[id] = { by = gone, account = account, at = at, gone = true }
  elseif letter and CLASSES[letter] and #by <= 48 and Market.Clean(name) == name and My.Read(code) then
    store.offers[id] = { by = by, account = account, at = at, class = CLASSES[letter], name = name, code = code, told = sender ~= by and sender or nil }
  else
    return
  end

  local tally, now = Count(), Now()

  Prune(store.offers, MOST, function(one) return one.gone and one.account ~= store.account and now - (tonumber(one.at) or 0) > GONE end, function(key, one)
    return one.account == store.account and 1e9 or (tally.likes[key] or 0) * 1e4 + (tally.users[key] or 0) * 1e4 + (tonumber(one.at) or 0) / 1e6
  end)
  Changed()
end

BN.Channel.On("lay", function(rest, sender)
  local id, account, at, part, of, text = match(BN.Channel.Unsober(rest), "^(%w%w%w%w%w);(%w%w%w%w%w%w)(%d+);(%d)(%d);([^;]*);")

  part, of, at = tonumber(part), tonumber(of), tonumber(at)

  if not id or part < 1 or part > of then
    return
  end

  if of == 1 then
    Take(id, account, at, text, sender)

    return
  end

  local key = sender .. id .. at
  local parts = coming[key] or { of = of, since = GetTime() }

  coming[key], parts[part] = parts, text

  for index = 1, of do
    if not parts[index] then
      return
    end
  end

  coming[key] = nil
  Take(id, account, at, concat(parts), sender)
end)

BN.Channel.On("fan", function(rest)
  local account, at, uses, likes = match(BN.Channel.Unsober(rest), "^(%w%w%w%w%w%w);(%d+);([%w%-]+);(%w*);")

  at = tonumber(at)

  if not account or #likes % 5 ~= 0 or #likes > LIKES * 5 or not (uses == "-" or #uses == 5) or at > Now() + DAY then
    return
  end

  local store = Store()
  local old = store.fans[account]

  saidAt[account] = GetTime()

  if account ~= store.account and (type(old) ~= "table" or (tonumber(old[1]) or 0) < at) then
    store.fans[account] = { at, uses ~= "-" and uses or nil, likes }
    Prune(store.fans, FANS, function() return false end, function(_, one) return tonumber(one[1]) or 0 end)
    Changed()
  end
end)

BN.Channel.On("lays", function()
  hurryAt = GetTime()
  lineAt = min(lineAt, GetTime() + 1 + random() * 14)
end)

-- Talking

local function Fan()
  local store = Store()
  local likes = {}

  for id in pairs(store.likes) do
    likes[#likes + 1] = id
  end

  table.sort(likes)

  local uses = Market.Mine()

  if not uses and not likes[1] and not store.told then
    return nil
  end

  -- Whoever has said something once also says when that's over. Each of these lines is newer than the one before it, because the others only take a newer one.
  store.told = max(Now(), (tonumber(store.told) or 0) + 1)

  return format("fan;%s;%d;%s;%s;?", store.account, store.told, uses or "-", concat(likes))
end

-- somebody else's, as he has said it
local function Other(account, fan)
  return format("fan;%s;%d;%s;%s;?", account, fan[1], fan[2] or "-", fan[3] or "")
end

local function Offer(id, one)
  local text = one.gone and "x" .. one.by or format("%s%s,%s,%s", LETTERS[one.class] or "w", one.by, one.name, one.code)
  local lines, of = {}, max(1, math.ceil(#text / ROOM))

  for part = 1, min(9, of) do
    lines[part] = format("lay;%s;%s%d;%d%d;%s;?", id, one.account, one.at, part, of, BN.Channel.Sober(sub(text, (part - 1) * ROOM + 1, part * ROOM)))
  end

  return lines
end

-- What nobody has said for a while: yours first, and then any of the others
local function Pick()
  local store, now, list = Store(), GetTime(), {}
  local quiet = hurryAt and now - hurryAt < OPEN and ASKED or QUIET

  local function Due(key, wait)
    return now - (saidAt[key] or -QUIET) >= (wait or quiet)
  end

  if Due(store.account) then
    saidAt[store.account] = now

    local line = Fan()

    if line then
      return { line }
    end
  end

  for id, one in pairs(store.offers) do
    if type(one) == "table" and one.by and one.account and one.at and Due(id) then
      if one.account == store.account then
        saidAt[id] = now

        return Offer(id, one)
      end

      list[#list + 1] = { id, one }
    end
  end

  for account, fan in pairs(store.fans) do
    if type(fan) == "table" and account ~= store.account and Now() - (tonumber(fan[1]) or 0) < LIVE and Due(account) then
      list[#list + 1] = { account, fan, true }
    end
  end

  local one = list[1] and list[random(#list)]

  if one then
    saidAt[one[1]] = now

    return one[3] and { Other(one[1], one[2]) } or Offer(one[1], one[2])
  end
end

local function Work()
  if UnitIsAFK("player") or not BN.Switch.On("mooui") then
    return
  end

  local now = GetTime()

  -- before the first line is due there's no reason to be in the channel
  if now >= lineAt then
    BN.Channel.Want()
  end

  local state = BN.Channel.State()

  if (state == "in" or state == "asked") and not waiting and now >= lineAt then
    waiting = true
    lineAt = now + (hurryAt and now - hurryAt < OPEN and 4 + random() * 10 or PAUSE + EACH * BN.Channel.Others())
    BN.Channel.Say(function()
      waiting = false

      local lines = Pick()

      for index = 2, #(lines or {}) do
        BN.Channel.Say(lines[index])
      end

      return lines and lines[1]
    end)
  end

  for key, parts in pairs(coming) do
    if now - parts.since > 120 then
      coming[key] = nil
    end
  end
end

-- the market has been opened: whoever hardly knows any asks for them
function Market.Ask()
  if GetTime() - askedAt >= AGAIN then
    askedAt = GetTime()
    BN.Channel.Want()
    BN.Channel.Say("lays;?")
  end
end

-- is it still on its way? For somebody who has just asked for the first time.
function Market.Asking()
  return GetTime() - askedAt < 40
end

My.OnLayout(function()
  counts = nil

  -- the others hear of it when you play with another one, but not each time that you've moved something
  local store = BN.db and Store()

  if store and store.uses ~= Market.Mine() then
    store.uses = Market.Mine()
    saidAt[store.account] = nil
  end
end)

BN.Start(function()
  lineAt = GetTime() + AFTER + random() * 30
  BN.Every(1, Work)
end)
