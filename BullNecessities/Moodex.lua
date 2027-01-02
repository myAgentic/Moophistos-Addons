-- The Moodex: every mount that there is, with a number, and how to get it. Which ones are yours comes from the game, see Stable.lua. The rest comes from Data\Mounts.lua, which has the original game's mounts.
-- Ebonhold can have changed some of it, so next to it stands what Ebonhold's own list says, and a mount that only that list or only you have gets its place at the end. PageMoodex.lua shows it.
--
-- A mount: { id = its spell, spell, creature, name, no = its number, how = "g", "f", "b" or "s", speed, side, class, level, items, from = its sources, own = only Ebonhold has it, source = that list's words }
-- A source: { kind, who, spots = { { map, x, y, side, who, zone } }, dungeon, side, price, rep, chance, mode, note }

local _, BN = ...

local Stable = BN.Stable
local find, format, gmatch, gsub, lower, match = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match
local insert, sort = table.insert, table.sort

local ELSEWHERE = 1000000               -- yards: that's what another continent counts
local DALARAN = { 571, 5513, 6067, 222, 1053 } -- map, and where the city in the air is. Below it is a forest, and BN.ZoneAt means that one.

-- two raids that BN.RAIDS doesn't have, in the same way: name, map, x, y
local RAIDS = { [624] = { "Vault of Archavon", 571, 5495, 2840 }, [649] = { "Trial of the Crusader", 571, 8515, 744 } }

local Moodex = {}

BN.Moodex = Moodex

-- where they come from, in the order of the menu: letter, word
Moodex.KINDS = { { "V", "Vendor" }, { "D", "Bosses and creatures" }, { "Q", "Quest" }, { "A", "Achievement" }, { "C", "Profession" }, { "E", "Event" }, { "P", "Player against player" }, { "K", "Class" },
  { "T", "Cards and presents" }, { "G", "No longer obtainable" }, { "X", "Only on Ebonhold" } }

local MODES = { h = "On heroic", ["10"] = "With 10 players", ["25"] = "With 25 players", ["10h"] = "With 10 players, on heroic", ["25h"] = "With 25 players, on heroic" }

local mounts, byId, byName
local whole, made                       -- all of them with Ebonhold's own, and the list of Stable.lua that it was made from
local mine                              -- number of the spell -> the one in Stable.lua

local function Blank(text)
  return text ~= "" and text or nil
end

local function Spot(text)
  local map, x, y, side, who = strsplit(",", text)
  local spot = { map = tonumber(map), x = tonumber(x), y = tonumber(y), side = Blank(side or ""), who = Blank(who or "") }

  if spot.map == DALARAN[1] and spot.x > DALARAN[2] and spot.x < DALARAN[3] and spot.y > DALARAN[4] and spot.y < DALARAN[5] then
    spot.zone = BN.ZoneNamed("Dalaran")
  end

  return spot
end

local function Source(text)
  local kind, who, at, price, rep, chance, mode, note = strsplit("^", text)
  local one = { kind = kind, who = Blank(who), price = Blank(price), rep = Blank(rep), chance = Blank(chance), mode = MODES[mode], note = BN.MOUNT_NOTES[(tonumber(note) or -1) + 1], spots = {} }
  local dungeon = match(at, "^D(%d+)$")

  if dungeon then
    one.dungeon = tonumber(dungeon)
  elseif at == "A" or at == "H" then
    one.side = at
  else
    for spot in gmatch(at, "[^;]+") do
      insert(one.spots, Spot(spot))
    end
  end

  return one
end

-- read once, when somebody looks for the first time
local function Read()
  if mounts then
    return
  end

  mounts, byId, byName = {}, {}, {}

  for line in gmatch(BN.MOUNTS, "[^\n]+") do
    local id, creature, name, how, speed, side, class, level, items, from = strsplit("|", line)
    local one = { id = tonumber(id), spell = tonumber(id), creature = tonumber(creature), english = name, no = #mounts + 1, how = how, speed = tonumber(speed), side = Blank(side), class = Blank(class), level = tonumber(level),
      item = tonumber(match(items, "^%d+") or ""), from = {} }
    local own, _, icon = GetSpellInfo(one.id)

    one.name, one.icon = own or name, icon

    for source in gmatch(from, "[^~]+") do
      insert(one.from, Source(source))
    end

    insert(mounts, one)
    byId[one.id] = one
    byName[one.name] = byName[one.name] or {}
    insert(byName[one.name], one)
  end
end

local function Side()
  return string.sub(UnitFactionGroup("player") or "", 1, 1)
end

-- can this character have it at all?
function Moodex.Fits(one)
  return (not one.side or one.side == Side()) and (not one.class or one.class == select(2, UnitClass("player")))
end

-- Another spell for the same mount: the game has some of them once for each side or race, all with one name. It's the one for this character then.
local function Same(name)
  local list = byName[name]

  for _, one in ipairs(list or {}) do
    if Moodex.Fits(one) then
      return one
    end
  end

  return list and list[1]
end

-- All of them in the order of their numbers, those of Ebonhold last
function Moodex.All()
  Read()

  local theirs = Stable.List("mounts")

  if theirs ~= made then
    whole, made, mine = {}, theirs, {}

    for index, one in ipairs(mounts) do
      whole[index] = one
    end

    local more = {}

    for _, other in ipairs(theirs) do
      local one = byId[other.id] or Same(other.name)

      if one then
        mine[one.id] = mine[one.id] or other.index and other or nil
      elseif other.index or other.source then
        one = { id = other.id, spell = other.id, creature = other.creature, name = other.name, english = other.name, icon = other.icon, how = other.flies and (other.walks and "b" or "f") or "g", from = {}, own = true, source = other.source }
        mine[one.id] = other.index and other or nil
        insert(more, one)
      end
    end

    sort(more, function(a, b) return a.id < b.id end)

    for _, one in ipairs(more) do
      insert(whole, one)
      one.no = #whole
    end
  end

  return whole
end

-- yours: the one in Stable.lua, or nil
function Moodex.Mine(one)
  Moodex.All()

  return mine[one.id]
end

-- nobody gets it any more the way it was, as far as the original game goes
function Moodex.Gone(one)
  for _, source in ipairs(one.from) do
    if source.kind ~= "G" and source.kind ~= "T" and not (source.kind == "P" and source.who) then
      return false
    end
  end

  return not one.own
end

-- how many of those that this character can have are yours, and how many there are. Those that nobody gets any more only count when they're yours.
function Moodex.Count()
  local have, all = 0, 0

  for _, one in ipairs(Moodex.All()) do
    local yours = mine[one.id] ~= nil

    if yours or Moodex.Fits(one) and not Moodex.Gone(one) then
      have, all = have + (yours and 1 or 0), all + 1
    end
  end

  return have, all
end

-- the spots for this character's side, or all of them when there's none
local function Spots(source)
  local list, side = {}, Side()

  for _, spot in ipairs(source.spots) do
    if not spot.side or spot.side == side then
      insert(list, spot)
    end
  end

  return list[1] and list or source.spots
end

-- the sources that count for this character: nobody has to read what only the other side can do
function Moodex.Sources(one)
  local list, side = {}, Side()

  for _, source in ipairs(one.from) do
    local near = not source.spots[1]

    for _, spot in ipairs(source.spots) do
      near = near or not spot.side or spot.side == side
    end

    if near and (not source.side or source.side == side) then
      insert(list, source)
    end
  end

  return list[1] and list or one.from
end

-- the door of a dungeon, as something that the pointer can lead to
local function Door(map)
  local raid = BN.RAIDS[map] or RAIDS[map]

  return raid and { map = raid[2], x = raid[3], y = raid[4], name = raid[1], stone = BN.GATES[map] } or BN.Dungeon(map)
end

-- The places of a source, the nearest one first: { map, x, y, who, name = what stands for it }
function Moodex.Places(source)
  if source.dungeon then
    local door = Door(source.dungeon)

    return door and door.x and { { map = door.map, x = door.x, y = door.y, stone = door.stone, name = door.name } } or {}
  end

  local list, far = {}, {}

  for index, spot in ipairs(Spots(source)) do
    spot.name = BN.Where(spot)
    list[index], far[spot] = spot, (BN.Far(spot) or ELSEWHERE) + index
  end

  sort(list, function(a, b) return far[a] < far[b] end)

  return list
end

function Moodex.DungeonName(source)
  local door = source.dungeon and Door(source.dungeon)

  return door and door.name or nil
end

-- "g500 i44990x5xChampion's_Seal" in words
function Moodex.Price(source)
  local list = {}

  for kind, rest in gmatch(source.price or "", "(%a)(%S+)") do
    if kind == "g" then
      insert(list, BN.Money(tonumber(rest) * 10000))
    elseif kind == "h" then
      insert(list, BN.Speak("%s honor", BN.Number(tonumber(rest))))
    elseif kind == "i" then
      local id, count, name = match(rest, "^(%d+)x(%d+)x(.+)$")

      insert(list, count .. " " .. (GetItemInfo(tonumber(id)) or gsub(name, "_", " ")))
    end
  end

  return list[1] and table.concat(list, ", ") or nil
end

-- what an achievement is called: the source has "2136:Glory of the Hero"
function Moodex.Feat(source)
  local id, name = match(source.who or "", "^(%d+):(.+)$")

  if id then
    local _, own, _, done = GetAchievementInfo(tonumber(id))

    return own or name, tonumber(id), done and true or false
  end
end

-- What one has to do, in lines. place: the one that's picked. bare: without the chance, which the page shows by itself.
function Moodex.Words(source, place, bare)
  local lines = {}
  local kind, who = source.kind, source.who

  local function Add(text, ...)
    insert(lines, select("#", ...) > 0 and BN.Speak(text, ...) or BN.Tongue(text))
  end

  if kind == "V" or kind == "P" and source.spots[1] then
    Add("Sold by %s", place and place.who or "?")
  elseif kind == "A" then
    Add("For the achievement %s", (Moodex.Feat(source)))
  elseif kind == "C" then
    Add("%s, from skill %d on", BN.Tongue(who), tonumber(source.rep) or 1)
  elseif kind == "Q" then
    Add(source.chance and "From the quests of %s" or "For the quest %s", who)
  elseif kind == "D" and who then
    Add("Dropped by %s", who)
  elseif kind == "E" then
    Add("Dropped by %s", who)
    Add("Only during %s", BN.Tongue(source.rep))
  elseif who then
    Add(who)
  end

  local where = Moodex.DungeonName(source)

  if where then
    insert(lines, where)
  end

  if source.mode then
    Add(source.mode)
  end

  local price = Moodex.Price(source)

  if price then
    Add("Price: %s", price)
  end

  if kind == "V" and source.rep then
    local name, rank = match(source.rep, "^(.+):(%d)$")

    Add(rank == "7" and "You have to be exalted with %s." or "You have to be revered with %s.", name)
  end

  if source.chance and not bare then
    Add("Chance: about %s%%", source.chance)
  end

  if source.note then
    Add(source.note)
  end

  return table.concat(lines, "\n")
end

local function Named(one, words)
  if words == "" or find(lower(one.name), words, 1, true) or find(lower(one.english), words, 1, true) or tostring(one.no) == words or one.source and find(lower(one.source), words, 1, true) then
    return true
  end

  for _, source in ipairs(Moodex.Sources(one)) do
    if source.who and find(lower(source.who), words, 1, true) or find(lower(Moodex.DungeonName(source) or ""), words, 1, true) or source.rep and find(lower(source.rep), words, 1, true) then
      return true
    end

    for _, spot in ipairs(Spots(source)) do
      if spot.who and find(lower(spot.who), words, 1, true) or find(lower(BN.Where(spot) or ""), words, 1, true) then
        return true
      end
    end
  end

  return false
end

local function From(one, kind)
  if kind == "X" then
    return one.own
  end

  for _, source in ipairs(one.from) do
    if source.kind == kind then
      return true
    end
  end

  return false
end

-- Enough of what a source costs? One without a price costs nothing but time.
local function Pays(source)
  for kind, rest in gmatch(source.price or "", "(%a)(%S+)") do
    local id, count = match(rest, "^(%d+)x(%d+)x")

    if kind == "g" and not BN.CanPay(tonumber(rest) * 10000) or kind == "h" and (GetHonorCurrency and GetHonorCurrency() or 0) < tonumber(rest) or kind == "i" and id and
      GetItemCount(tonumber(id), true) < tonumber(count) then
      return false
    end
  end

  return true
end

-- can this character go and get it now? Its level, its side and a price fit, and it can be had on Ebonhold, as far as anybody knows.
local function Now(one)
  if one.own or not Moodex.Fits(one) or Moodex.Gone(one) or (one.level or 0) > UnitLevel("player") then
    return false
  end

  local there, _, gone = Stable.Listed("mounts", one.id)

  if there == false or gone then
    return false
  end

  for _, source in ipairs(Moodex.Sources(one)) do
    if source.kind ~= "G" and Pays(source) then
      return true
    end
  end

  return false
end

-- want: { words, which = "all", "mine" or "missing", kind = a letter, way = "fly" or "walk", me = only those that this character can have }. Yours are always there, whoever can have them.
function Moodex.Find(want)
  local list, words = {}, lower(strtrim(want.words or ""))

  for _, one in ipairs(Moodex.All()) do
    local yours = mine[one.id] ~= nil
    local flies = one.how == "f" or one.how == "b"

    if (want.which == "mine" and yours or want.which == "missing" and not yours or (want.which or "all") == "all") and (not want.me or yours or Moodex.Fits(one)) and (not want.kind or From(one, want.kind))
      and (not want.way or (want.way == "fly") == flies) and Named(one, words) then
      insert(list, one)
    end
  end

  -- of those that are missing, what you can get now comes first. Both halves stay in the order of their numbers.
  if want.which == "missing" then
    local now, later = {}, {}

    for _, one in ipairs(list) do
      insert(Now(one) and now or later, one)
    end

    for _, one in ipairs(later) do
      insert(now, one)
    end

    return now
  end

  return list
end

-- /bull moodex: the page. /bull moodex raven: those with that word, or the one with that number.
function Moodex.Command(words)
  BN.OpenPage("moodex", words ~= "" and words or nil)
end

-- A new one is caught

local had                               -- number of the spell -> true, as of the last look

local function Look()
  local now, new, count = {}, nil, 0

  for index = 1, GetNumCompanions("MOUNT") or 0 do
    local _, name, id = GetCompanionInfo("MOUNT", index)

    if id then
      now[id] = true

      if had and not had[id] then
        new, count = name, count + 1
      end
    end
  end

  had = now

  return count == 1 and new or nil
end

BN.On("PLAYER_ENTERING_WORLD", function()
  had = nil
  BN.After(3, Look)
end)

BN.On("COMPANION_LEARNED", function()
  BN.After(0.5, function()
    local new = Look()

    if new and BN.HasPage("moodex") then
      BN.Say("Caught: %s! That's %d of %d in your Moodex.", new, Moodex.Count())
      BN.Cheer()
    end
  end)
end)
