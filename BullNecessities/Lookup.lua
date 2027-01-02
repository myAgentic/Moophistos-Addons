-- Looking up players: a tester asks somebody's addon what its owner has sold, which other characters there are, how the last fights went (Moophisto's wish, January 1, 2027).
--
-- All of that belongs to the player who's asked. So nothing goes out before that player has switched it on himself, in the settings under Echoes and tree. It's off from the start, the question there says everything that's in
-- it, and a list shows who has asked (ViewLookup.lua). Without the tick the answer is only "off". Whispers, keys and passwords are in no answer, whatever the settings say.
--
-- Not everybody may ask, either. Moophisto gives a tester a pass for one character. It's sealed like his badge (Seal.lua), so nobody can make one or use somebody else's, because the server says who has sent a whisper.
-- His own key stays with him: whoever had that could write in his name. Where a pass is shown around doesn't matter, and after four weeks it's worth nothing. But what a tester does with an answer nobody can know,
-- so the question in the settings says that one should only share what everybody may see.
--
-- In whispers behind the prefix that Share.lua has, so they wait for their turn with all the others. Older versions don't know these words and stay quiet:
--   lkg;<pass>                            Moophisto gives a pass
--   lkp;<pass>   lkq;<number>             a tester shows his pass, and asks
--   lkn;<number>;<off, busy or fight>     no answer, and why
--   lka;<number>;<piece><pieces>;<text>   the answer

local _, BN = ...

local Seal = BN.Seal
local floor, max, min, random = math.floor, math.max, math.min, math.random
local concat, find, format, gmatch, gsub, lower, match, sub, upper = table.concat, string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub, string.upper

local PREFIX = "BULLN"
local BETWEEN, KIND, SEAL = "\1", "LOOK", 128
local DAY, GOOD, SLACK = 86400, 28, 2   -- so many days a pass is good for, and the clocks of two computers are never the same
local WRONG = 3                         -- whoever has shown so many false ones isn't listened to any more
local PIECE, PIECES = 190, 6            -- letters in one whisper, and so many at most
local EACH, HOUR, MOST = 300, 3600, 30  -- the same tester gets an answer that often, and so many answers go out in an hour
local SOON = 2                          -- seconds between two questions of the same one that count
local KEPT = 50                         -- so many questions stay on the list
local ALTS, FIGHTS, SOLD, BUILDS = 20, 5, 12, 8
local STEP, WAIT = 4, 20                -- a tester's side: seconds between two players, and for an answer
local AGAIN = 300                       -- what's younger than that isn't asked again
local ATONCE = 40                       -- so many players for one question

local Lookup = { MOST = ATONCE }

BN.Lookup = Lookup

local passes = {}                       -- small name -> the last day of the pass that he has shown
local wrong = {}                        -- small name -> how many false ones
local gave, refused = {}, {}            -- small name -> when he got the last answer, and the last no
local heard = {}                        -- small name -> when he has asked last
local hour, given = -HOUR, 0            -- since when it's counted, and how many answers went out
local found, order = {}, {}             -- small name -> { name, state, at, id, parts, all, told }, and the names in their order. Only until the next logout.
local queue = {}                        -- small names that wait for their turn
local askedAt = -99
local making

local function Today()
  return floor(time() / DAY)
end

local function Realm()
  return sub(Seal.Pack(Seal.Hash("realm " .. lower(GetRealmName() or ""))), 1, 5)
end

-- without the signs that mean something in an answer, and no letter gets cut into halves
local function Plain(text, letters)
  text = strtrim((gsub(gsub(tostring(text or ""), "[%c|~;{}%^]", " "), " +", " ")))

  if #text > letters then
    text = gsub(sub(text, 1, letters), "[\192-\255][\128-\191]*$", "")
  end

  return text
end

-- Passes

-- For whom it is, and until which day, or nil
local function Read(raw)
  local bytes = type(raw) == "string" and #raw < 240 and Seal.Unpack(raw) or ""
  local body = #bytes > SEAL and sub(bytes, 1, -SEAL - 1) or ""
  local realm, name, day = match(body, "^" .. KIND .. BETWEEN .. "(.-)" .. BETWEEN .. "(.-)" .. BETWEEN .. "(%d+)$")

  day = tonumber(day)

  if not day or realm ~= Realm() or day < Today() or day > Today() + GOOD + SLACK or not Seal.Check(body, sub(bytes, -SEAL)) then
    return nil
  end

  return lower(name), day
end

local function Store()
  return BN.Under(BN.db, "lookpass")
end

local function Key()
  return lower(BN.name or "") .. "-" .. Realm()
end

local checked = {}                      -- a pass -> its last day, so that it's only looked at once

-- the pass of this character, and its last day
local function Mine()
  local raw = Store()[Key()]

  if not raw then
    return nil
  elseif checked[raw] == nil then
    local name, day = Read(raw)

    checked[raw] = name == lower(BN.name) and day or 0
  end

  return checked[raw] >= Today() and raw or nil, checked[raw]
end

-- may this character ask?
function Lookup.May()
  return BN.ready and (Mine() ~= nil or BN.Bell.CanRing()) and true or false
end

-- a pass that somebody has sent, or that was pasted
local function Keep(raw)
  local name, day = Read(raw)

  if name ~= lower(BN.name) then
    return false
  end

  Store()[Key()], checked[raw] = raw, day

  return true
end

function Lookup.Take(text)
  return Keep((gsub(text or "", "%s", "")))
end

local function Make(name, done)
  local body = concat({ KIND, Realm(), lower(name), Today() + GOOD }, BETWEEN)

  Seal.Make(Seal.Key(BN.db.bellkey), body, function(seal) done(seal and Seal.Pack(body .. seal) or nil) end)
end

-- Moophisto gives one. done(pass) when it's ready, and it's sent, too, for somebody who's online.
function Lookup.Give(name, done)
  name = strtrim(name or "")

  if not BN.Bell.CanRing() or not find(name, "^[%a\128-\255]+$") or #name > 24 then
    return false
  end

  Make(name, function(raw)
    if raw then
      BN.Share.Whisper(name, "lkg;" .. raw)
    end

    done(raw)
  end)

  return true
end

-- The side that's asked

function Lookup.Log()
  return BN.Under(BN.db, "lookups")
end

local function Note(name, got)
  local list = Lookup.Log()

  table.insert(list, 1, { at = time(), name = name, got = got })

  while #list > KEPT do
    table.remove(list)
  end

  BN.Changed()
end

function Lookup.Set(on)
  BN.opt.lookup = on and true or false
  BN.Changed()
end

-- the other characters on this realm
local function Alts()
  local list, realm = {}, "-" .. (GetRealmName() or "")

  for key, one in pairs(BN.db.characters) do
    local name = sub(key, -#realm) == realm and sub(key, 1, -#realm - 1) or ""

    if name ~= "" and name ~= BN.name and type(one) == "table" then
      list[#list + 1] = format("%s^%s^%d", Plain(name, 24), Plain(one.class, 12), tonumber(one.level) or 0)
    end
  end

  table.sort(list)

  return list
end

local function Ago(at)
  return max(0, floor((time() - (tonumber(at) or 0)) / 3600))
end

local function Fights()
  local list = {}

  for _, one in ipairs((BN.Logs.List("all"))) do
    if #list < FIGHTS then
      list[#list + 1] = format("%s^%.0f^%.0f^%d^%d", Plain(one.name, 40), tonumber(one.dps) or 0, tonumber(one.seconds) or 0, tonumber(one.torment) or 0, Ago(one.at))
    end
  end

  return list
end

-- what was sold at the auction house, from the Tradesman Panel's own history
local function Sold()
  local panel, list = _G.MoophistosTradesmanPanel, {}
  local sales = type(panel) == "table" and type(panel.LastSales) == "function" and BN.Call(panel.LastSales, SOLD)

  for _, one in ipairs(type(sales) == "table" and sales or {}) do
    list[#list + 1] = format("%s^%d^%.0f^%d", Plain(one.name, 50), tonumber(one.count) or 0, tonumber(one.copper) or 0, Ago(one.when))
  end

  return list
end

local function Builds()
  local list, followed = {}, BN.Build()

  for _, build in ipairs(BN.db.builds) do
    if #list < BUILDS then
      list[#list + 1] = Plain(build.name, 28) .. "^" .. (build == followed and 1 or 0)
    end
  end

  return list
end

-- Everything that goes out, and nothing else does: who you are, other characters, fights, builds, sales. What doesn't fit any more is left out from the end.
function Lookup.Answer()
  local panel = _G.MoophistosTradesmanPanel
  local text = concat({ "me", Plain((GetGuildInfo("player")) or "", 30), BN.class or "", UnitLevel("player") or 0, BN.Gear.Level() or 0, BN.Setups.Torment(), Plain(BN.Meet.Mine(), 10), Plain(type(panel) == "table" and panel.version or "", 10) }, "^")
  local room = PIECE * PIECES

  for _, part in ipairs({ { "alt", Alts(), ALTS }, { "fight", Fights(), FIGHTS }, { "build", Builds(), BUILDS }, { "sold", Sold(), SOLD } }) do
    for index = 1, min(part[3], #part[2]) do
      local line = "{" .. part[1] .. "^" .. part[2][index]

      if #text + #line <= room - 20 then
        text = text .. line
      end
    end
  end

  return text
end

local function Pieces(text)
  local list, at = {}, 1

  while at <= #text do
    local til = min(#text, at + PIECE - 1)

    while til < #text and find(sub(text, til + 1, til + 1), "[\128-\191]") do
      til = til - 1
    end

    list[#list + 1], at = sub(text, at, til), til + 1
  end

  return list
end

local function Asked(sender, id)
  local key, now = lower(sender), GetTime()

  -- without a pass there's no answer at all, and no line on the list
  if (passes[key] or 0) < Today() then
    return
  end

  -- not as fast as somebody can press a key
  if now - (heard[key] or -SOON) < SOON then
    return
  end

  heard[key] = now

  if not BN.opt.lookup then
    if now - (refused[key] or -EACH) >= EACH then
      refused[key] = now
      Note(sender, false)
    end

    return BN.Share.Whisper(sender, format("lkn;%s;off", id))
  elseif now - hour >= HOUR then
    hour, given = now, 0
  end

  if now - (gave[key] or -EACH) < EACH or given >= MOST then
    return BN.Share.Whisper(sender, format("lkn;%s;busy", id))
  elseif UnitAffectingCombat("player") then
    return BN.Share.Whisper(sender, format("lkn;%s;fight", id))
  end

  gave[key], given = now, given + 1

  local pieces = Pieces(Lookup.Answer())

  Note(sender, true)

  for index, piece in ipairs(pieces) do
    if index <= 9 then
      BN.Share.Whisper(sender, format("lka;%s;%d%d;%s", id, index, min(9, #pieces), piece))
    end
  end
end

local function Shown(sender, raw)
  local key = lower(sender)

  if (wrong[key] or 0) >= WRONG or (passes[key] or 0) >= Today() then
    return
  end

  local name, day = Read(raw)

  if name == key then
    passes[key] = day
  else
    wrong[key] = (wrong[key] or 0) + 1
  end
end

-- A tester's side

local function Nice(name)
  name = strtrim(name or "")

  return find(name, "^[%a\128-\255]+$") and #name <= 24 and (gsub(lower(name), "^%l", upper)) or nil
end

local function Ends(one, state)
  one.state, one.at, one.id, one.parts = state, GetTime(), nil, nil
  BN.Changed()
end

-- names: a list. Returns how many of them are asked now, and how many were too many.
function Lookup.Ask(names)
  local seen, count, over = {}, 0, 0

  found, order, queue = Lookup.May() and found or {}, {}, {}

  for _, text in ipairs(Lookup.May() and names or {}) do
    local name = Nice(text)
    local key = name and lower(name)

    if key and not seen[key] then
      seen[key] = true

      if #order >= ATONCE then
        over = over + 1
      else
        local one = found[key]

        order[#order + 1] = key

        if key == lower(BN.name) then
          found[key] = { name = name, state = "here", at = GetTime(), told = Lookup.Read(Lookup.Answer()) }
        elseif not one or one.state == "turn" or one.state == "asked" and not one.id or one.state ~= "asked" and GetTime() - one.at > AGAIN or one.state == "gone" or one.state == "fight" then
          found[key], queue[#queue + 1], count = { name = name, state = "turn", at = GetTime() }, key, count + 1
        end
      end
    end
  end

  BN.Changed()

  return count, over
end

-- the players of a kind: "group", "guild", or "here" = those who are online and have told their build
function Lookup.Names(kind)
  local list = {}

  if kind == "group" then
    for index = 1, GetNumRaidMembers() do
      list[#list + 1] = (GetRaidRosterInfo(index))
    end

    for index = 1, list[1] and 0 or GetNumPartyMembers() do
      list[#list + 1] = (UnitName("party" .. index))
    end
  elseif kind == "guild" then
    BN.Folk.Ask("guild")

    for _, one in ipairs(BN.Folk.Guild()) do
      list[#list + 1] = one.on and BN.Meet.Knows(one.name) and one.name or nil
    end
  else
    for _, one in ipairs(BN.Setups.Everybody()) do
      list[#list + 1] = BN.Setups.Here(one.by) and one.by or nil
    end
  end

  for index = #list, 1, -1 do
    if lower(list[index]) == lower(BN.name) then
      table.remove(list, index)
    end
  end

  table.sort(list)

  return list
end

-- An answer as a table, or nil when it isn't one. It comes from another player, so nothing in it is believed to be what it says.
function Lookup.Read(text)
  local told = { alts = {}, fights = {}, builds = {}, sold = {} }

  for part in gmatch(text .. "{", "([^{]*){") do
    local field = {}

    for one in gmatch(part .. "^", "([^%^]*)%^") do
      field[#field + 1] = Plain(one, 60)
    end

    local function Number(index)
      return min(1e12, max(0, tonumber(match(field[index] or "", "^%d+$")) or 0))
    end

    if field[1] == "me" then
      told.guild, told.class, told.level, told.gear, told.torment, told.version, told.panel = field[2], field[3], Number(4), Number(5), Number(6), field[7] or "", field[8] or ""
    elseif field[1] == "alt" and #told.alts < ALTS then
      told.alts[#told.alts + 1] = { name = field[2] or "", class = field[3] or "", level = Number(4) }
    elseif field[1] == "fight" and #told.fights < FIGHTS then
      told.fights[#told.fights + 1] = { name = field[2] or "", dps = Number(3), seconds = Number(4), torment = Number(5), ago = Number(6) }
    elseif field[1] == "build" and #told.builds < BUILDS then
      told.builds[#told.builds + 1] = { name = field[2] or "", on = field[3] == "1" }
    elseif field[1] == "sold" and #told.sold < SOLD then
      told.sold[#told.sold + 1] = { name = field[2] or "", count = Number(3), copper = Number(4), ago = Number(5) }
    end
  end

  return told.class and told or nil
end

-- What everybody with this addon hears anyway, without a question: the version, the guild when the game shows it, the setup, and builds that are shared
function Lookup.Open(name)
  local open, has = { builds = {} }, BN.Meet.Has(name)
  local code, at = BN.Setups.Told(name)
  local setup, mate = code and BN.Setups.Read(code), BN.Folk.Of(name, "guild")

  open.version = type(has) == "string" and has or nil
  open.has = has and true or has
  open.guild = mate and mate.kind == "guild" and (GetGuildInfo("player")) or nil

  for index = 1, max(GetNumRaidMembers(), GetNumPartyMembers()) do
    local unit = (GetNumRaidMembers() > 0 and "raid" or "party") .. index

    if lower(UnitName(unit) or "") == lower(name) then
      open.guild = (GetGuildInfo(unit)) or open.guild
    end
  end

  if setup then
    open.setup = { class = setup.build.class, level = setup.char, gear = setup.level, torment = setup.torment, prestige = setup.prestige, ago = Ago(at) }
  end

  for _, offer in ipairs(BN.Share.List()) do
    if lower(offer.by) == lower(name) then
      open.builds[#open.builds + 1] = offer.name
    end
  end

  return open
end

-- { name, state, told, open }, in the order of the question. state: "turn", "asked", "here", "off", "busy", "fight", "gone", "none"
function Lookup.List()
  local list = {}

  for index, key in ipairs(order) do
    local one = found[key]

    list[index] = { name = one.name, state = one.state, told = one.told, open = Lookup.Open(one.name) }
  end

  return list
end

function Lookup.Left()
  return #queue
end

local function Answered(sender, id, index, all, piece)
  local one = found[lower(sender)]

  index, all = tonumber(index), tonumber(all)

  -- only what was asked for
  if not one or one.id ~= id or index < 1 or index > all or one.all and one.all ~= all then
    return
  end

  one.parts, one.all = one.parts or {}, all
  one.parts[index] = piece

  for part = 1, all do
    if not one.parts[part] then
      return
    end
  end

  one.told = Lookup.Read(concat(one.parts))
  Ends(one, one.told and "here" or "none")
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "WHISPER" or type(text) ~= "string" or sub(text, 1, 2) ~= "lk" or not BN.ready or type(sender) ~= "string" or sender == "" or sender == BN.name then
    return
  end

  local word, rest = match(text, "^(lk%a);(.*)$")

  if word == "lkp" then
    Shown(sender, rest)
  elseif word == "lkq" and match(rest, "^%d+$") and #rest < 7 then
    Asked(sender, rest)
  elseif word == "lkg" then
    -- the seal says that it's from Moophisto, whoever brings it
    if (wrong[lower(sender)] or 0) < WRONG and Store()[Key()] ~= rest then
      if Keep(rest) then
        BN.Say("Moophisto has given this character a pass for testers, for four weeks. /bull lookup opens it.")
      else
        wrong[lower(sender)] = (wrong[lower(sender)] or 0) + 1
      end
    end
  elseif word == "lkn" then
    local id, why = match(rest, "^(%d+);(%l+)$")
    local one = found[lower(sender)]

    if one and id and one.id == id and (why == "off" or why == "busy" or why == "fight") then
      Ends(one, why)
    end
  elseif word == "lka" then
    local id, index, all, piece = match(rest, "^(%d+);(%d)(%d);(.*)$")

    if id then
      Answered(sender, id, index, all, piece)
    end
  end
end)

BN.Channel.OnLeft(function(name)
  local one = found[lower(name)]

  if one and one.state == "asked" then
    Ends(one, "gone")
  end
end)

-- one player after the other
local function Work()
  local now = GetTime()

  for _, one in pairs(found) do
    if one.state == "asked" and now - one.at > WAIT then
      Ends(one, "none")
    end
  end

  if not queue[1] or now - askedAt < STEP then
    return
  end

  local raw = Mine()

  -- Moophisto's own characters get theirs by themselves
  if not raw then
    if BN.Bell.CanRing() and not making then
      making = true
      Make(BN.name, function(pass)
        making = nil

        if not pass or not Keep(pass) then
          queue = {}
        end
      end)
    elseif not making then
      queue = {}
    end

    return
  end

  local one = found[table.remove(queue, 1)]

  askedAt = now
  one.state, one.at, one.id = "asked", now, tostring(random(1000, 999999))
  BN.Share.Whisper(one.name, "lkp;" .. raw)
  BN.Share.Whisper(one.name, "lkq;" .. one.id)
  BN.Changed()
end

BN.Start(function()
  BN.Every(0.5, Work)
end)
