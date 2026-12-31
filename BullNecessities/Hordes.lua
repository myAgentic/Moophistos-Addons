-- Who comes out of a Demonic Portal. "The horde of the land pours through", says Ebonhold, so it's whoever lives around it, and Data/Hordes.lua has that from the original game's database. That's a guess,
-- and it's marked as one. What really comes is counted at each fight, and players with this addon tell the others. It matters because humanoids carry about ten times the gold of all others (Moophisto's
-- order, December 30, 2026).

local _, BN = ...

local Portals = BN.Portals
local band = bit.band
local concat, floor, format, gmatch, gsub, match, min, random, sub = table.concat, math.floor, string.format, string.gmatch, string.gsub, string.match, math.min, math.random, string.sub

local HUMAN = { deDE = "Humanoid", frFR = "Humanoïde", esES = "Humanoide", esMX = "Humanoide", ruRU = "Гуманоид", koKR = "인간형", zhCN = "人型生物", zhTW = "人型生物" }
local ENOUGH = 5                        -- so many creatures have to be known before a fight says something
local MANY = 240                        -- creatures after which the older ones count less
local CAP = 60                          -- one message counts for so many at most
local RICH = 50                         -- percent of humanoids from which a portal is worth going to for the gold
local SAME = 150                        -- seconds in which two messages about one portal are about the same fight
local EACH = 480                        -- seconds between two fights of the same player: he's drained in between
local LETTERS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local HOSTILE, OURS = 0x40, 0x7         -- of the flags in the combat log: an enemy, and you or somebody of your group
local WHO = { "target", "mouseover", "focus", "pettarget", "targettarget", "party1target", "party2target", "party3target", "party4target" }

local names, human, known               -- the names of the creatures, name -> whether it's a humanoid, and number of the portal -> { of ten, letters for the names }
local kinds = {}                        -- number of a creature -> whether it's a humanoid, as the game has said it
local watch                             -- the fight that you're in: { id, foes = guid -> number of the creature, names = number -> name }
local heard = {}                        -- number of a portal -> when somebody has told about a fight there
local mine = {}                         -- number of a portal -> when your own last fight there was counted
local told = {}                         -- player -> when he has told about one
local turn = 0

local function Load()
  local id = 0

  names, human, known = {}, {}, {}

  for name in gmatch(BN.HORDES.names, "[^|]+") do
    local plain = gsub(name, "%+$", "")

    names[#names + 1], human[plain] = plain, plain ~= name
  end

  for step, share, rest in gmatch(BN.HORDES.places, "(%w+)%.(%w)(%S*)") do
    id = id + tonumber(step, 36)
    known[id] = { tonumber(share, 36), rest }
  end
end

local function Saved()
  return BN.Under(BN.db, "hordes")
end

-- What's known about one: { share = percent of humanoids, names = the most frequent ones, fights = how many players have told about, nil for a guess }. nil when nothing is known.
function Portals.Horde(one)
  if not one then
    return nil
  elseif one.horde and one.hordeturn == turn then
    return one.horde
  elseif not known then
    Load()
  end

  local guess, seen, list = known[one.id], Saved()[one.id], {}

  for a, b in gmatch(guess and guess[2] or "", "(.)(.)") do
    list[#list + 1] = names[(string.find(LETTERS, a, 1, true) - 1) * 64 + string.find(LETTERS, b, 1, true)]
  end

  if type(seen) == "table" and (seen[2] or 0) >= ENOUGH then
    one.horde = { share = floor(100 * seen[1] / seen[2] + 0.5), fights = seen[3] or 1, names = seen[4] and { strsplit("|", seen[4]) } or list }
  elseif guess then
    one.horde = { share = guess[1] * 10, names = list }
  else
    one.horde = nil
  end

  one.hordeturn = turn

  return one.horde
end

-- is it worth going to for the gold?
function Portals.Rich(one)
  local horde = Portals.Horde(one)

  return horde ~= nil and horde.share >= RICH
end

-- Counting them

local function Npc(guid)
  return type(guid) == "string" and match(guid, "^0[xX]F1[35]") and tonumber(sub(guid, 7, 12), 16) or nil
end

local function Meet(guid, name)
  local npc = Npc(guid)

  if npc and not watch.foes[guid] then
    watch.foes[guid] = npc
    watch.names[npc] = name
  end
end

local function Look(unit)
  if UnitExists(unit) and not UnitIsPlayer(unit) and UnitCanAttack("player", unit) then
    local guid, kind = UnitGUID(unit), UnitCreatureType(unit)

    if kind and Npc(guid) then
      kinds[Npc(guid)] = kind == (HUMAN[GetLocale()] or "Humanoid")
      Meet(guid, UnitName(unit))
    end
  end
end

-- Everything that hits somebody or gets hit. Only while there's a horde.
local function Hit(_, _, from, fromName, fromFlags, to, toName, toFlags)
  if band(fromFlags or 0, HOSTILE) > 0 and band(toFlags or 0, OURS) > 0 then
    Meet(from, fromName)
  elseif band(toFlags or 0, HOSTILE) > 0 and band(fromFlags or 0, OURS) > 0 then
    Meet(to, toName)
  end
end

-- hum of all were humanoids: puts it to what's known about this portal
local function Note(id, hum, all, words)
  local one = Saved()[id]

  if type(one) ~= "table" then
    one = { 0, 0, 0 }
    Saved()[id] = one
  end

  if one[2] > MANY then
    one[1], one[2] = one[1] / 2, one[2] / 2
  end

  one[1], one[2], one[3], one[4], one[5] = one[1] + hum, one[2] + all, one[3] + 1, words or one[4], time()
  heard[id] = GetTime()
  turn = turn + 1
  BN.Changed()
end

-- what a fight has shown: humanoids, all whose kind is known, and the names of the most frequent ones
local function Sum()
  local hum, all, count, list = 0, 0, {}, {}

  if not known then
    Load()
  end

  for _, npc in pairs(watch.foes) do
    local kind = kinds[npc]

    if kind == nil then
      kind = human[watch.names[npc] or ""]
    end

    if kind ~= nil then
      hum, all = hum + (kind and 1 or 0), all + 1
    end

    -- several kinds can have the same name
    local name = watch.names[npc]

    if name then
      if not count[name] then
        list[#list + 1] = name
      end

      count[name] = (count[name] or 0) + 1
    end
  end

  table.sort(list, function(a, b) return count[a] ~= count[b] and count[a] > count[b] or count[a] == count[b] and a < b end)

  for index = #list, 4, -1 do
    list[index] = nil
  end

  return hum, all, list
end

local function Finish()
  local id, hum, all, list = watch.id, Sum()

  watch = nil
  BN.LogOff(Hit)

  -- somebody of your group could have told about it already
  if all < ENOUGH or GetTime() - (heard[id] or -999) < SAME then
    return
  end

  if all > CAP then
    hum, all = floor(hum * CAP / all + 0.5), CAP
  end

  Note(id, hum, all, concat(list, "|"))
  heard[id], mine[id] = nil, GetTime()

  local words = {}

  for index, name in ipairs(list) do
    words[index] = gsub(name, "[;,|?%c]", "")
  end

  -- in a group only one of you has to say it
  BN.After(random() * 6, function()
    if not heard[id] then
      MooHerd:Tell(sub(format("horde;%d;%d;%d;%s", id, hum, all, concat(words, ",")), 1, 200) .. ";?")
    end
  end)
end

local function Heard(rest, sender)
  local id, hum, all, words = match(rest or "", "^(%d+);(%d+);(%d+);([^;]*);%?$")

  id, hum, all = tonumber(id), tonumber(hum), tonumber(all)

  if not known then
    Load()
  end

  if not id or sender == BN.name or not known[id] and not Portals.Place(id) or all < ENOUGH or all > CAP or hum > all or GetTime() - (told[sender] or -EACH) < EACH or GetTime() - (heard[id] or -999) < SAME then
    return
  end

  told[sender] = GetTime()

  -- somebody of your group has seen the same fight as you, so it's counted already
  if GetTime() - (mine[id] or -999) < SAME then
    heard[id] = GetTime()
    return
  end

  words = #words <= 130 and gsub(gsub(words, "[|%c]", ""), ",", "|") or ""
  Note(id, hum, all, words ~= "" and words or nil)
end

-- for tests
function Portals.HordeInside()
  return { heard = Heard, watching = function() return watch end, saved = Saved, load = Load, all = function() Load() return known, names, human end }
end

BN.Start(function()
  MooHerd:Listen("horde", Heard)

  -- what isn't right any more: a table that isn't one
  for id, one in pairs(Saved()) do
    if type(id) ~= "number" or type(one) ~= "table" or type(one[1]) ~= "number" or type(one[2]) ~= "number" or type(one[3]) ~= "number" or type(one[4] or "") ~= "string" then
      Saved()[id] = nil
    end
  end

  BN.Every(0.4, function()
    local fight = Portals.Fight()

    if fight and fight.spot and fight.hot and not fight.over then
      if not watch or watch.id ~= fight.spot.id then
        watch = { id = fight.spot.id, foes = {}, names = {} }
        BN.LogOff(Hit)
        BN.Log(Hit)
      end

      for _, unit in ipairs(WHO) do
        Look(unit)
      end
    elseif watch then
      Finish()
    end
  end)
end)
