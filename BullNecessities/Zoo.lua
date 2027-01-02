-- Moo's Zoo, for hunters: every beast that can be tamed, by family, with its level, its looks and its places, and Moophisto leads from one of its places to the next until you have it. PageZoo.lua shows it.
-- What there is comes from Data\Pets.lua, which has the original game's beasts. Only hunters have this module at all: for everybody else none of its files does anything.
--
-- A beast: { id, name, low, high, rank, looks = { words }, side, back = minutes, family, places = { { zone or dungeon = its map, count, spots = { { map, x, y, count } }, phase } } }

local _, BN = ...

if select(2, UnitClass("player")) ~= "HUNTER" then
  return
end

local byte, find, format, gmatch, lower, match, sub = string.byte, string.find, string.format, string.gmatch, string.lower, string.match, string.sub
local insert, max, min, sort = table.insert, math.max, math.min, table.sort

local TAME, AWAY, FIRST = 1515, 2641, 10 -- Tame Beast, Dismiss Pet, and the level at which the first one comes
local DEEP = 11                         -- the row of the talent Beast Mastery in the first tree
local TREES = { [0] = "Ferocity", "Tenacity", "Cunning" }
local FOOD = { "meat", "fish", "cheese", "bread", "fungus", "fruit" }
local FAVORITES = { Devilsaur = 1, Worm = 2 } -- they come first
local SEES = 150                        -- yards: from there on it asks the game whether the beast is close
local REST = 240                        -- seconds until a place is worth another look
local STAYS = 90                        -- and so long the pointer stays at most where the beast is close, because that can also be a dead one or somebody's pet
local AGAIN = 120                       -- seconds between two notes about the same kind
local FRESH = 5                         -- so many seconds "it's close" counts

local Zoo = { RARE = { [2] = true, [4] = true }, ELITE = { [1] = true, [2] = true, [3] = true } }

BN.Zoo = Zoo

local families, pets, byName

local function Letters(text)
  local list = {}

  for letter in gmatch(text, ".") do
    local at = byte(letter)

    insert(list, BN.PET_LOOKS[at >= 97 and at - 96 or at - 38])
  end

  return list
end

-- "201!387b$3,8_$~D600!1"
local function Places(text)
  local worth, abc, size = {}, BN.CREATURE_ABC, #BN.CREATURE_ABC
  local list = {}

  for index = 1, size do
    worth[byte(abc, index)] = index - 1
  end

  for dungeon, number, phase, groups in gmatch(text, "(D?)(%d+)(P?)!([^~]*)") do
    if dungeon ~= "" then
      insert(list, { dungeon = tonumber(number), count = tonumber(groups), spots = {} })
    else
      local zone = BN.ZONES[tonumber(number)]
      local low, one = zone and BN.CREATURE_LOW[zone.map], { zone = zone, count = 0, spots = {}, phase = phase ~= "" }

      for at = 1, zone and #groups - 4 or 0, 5 do
        local a, b, c, d, n = byte(groups, at, at + 4)

        insert(one.spots, { map = zone.map, x = low[1] + (worth[a] * size + worth[b]) * BN.CREATURE_CELL, y = low[2] + (worth[c] * size + worth[d]) * BN.CREATURE_CELL, count = worth[n], zone = zone })
        one.count = one.count + worth[n]
      end

      if one.spots[1] then
        insert(list, one)
      end
    end
  end

  return list
end

local function Before(one, other)
  local a, b = FAVORITES[one.name] or one.exotic and 3 or 4, FAVORITES[other.name] or other.exotic and 3 or 4

  if a ~= b then
    return a < b
  end

  return one.name < other.name
end

-- read once, when somebody looks for the first time
local function Read()
  if families then
    return
  end

  families, pets, byName = {}, {}, {}

  local family

  for line in gmatch(BN.PETS, "[^\n]+") do
    if sub(line, 1, 1) == "#" then
      local _, name, icon, tree, exotic, spell, food = strsplit("|", line)

      family = { name = name, icon = "Interface\\Icons\\" .. icon, tree = TREES[tonumber(tree)], exotic = exotic == "1", spell = tonumber(spell), food = tonumber(food), pets = {} }
      insert(families, family)
    else
      local id, name, low, high, rank, looks, side, back, places = strsplit("|", line)
      local one = { id = tonumber(id), name = name, low = tonumber(low), high = tonumber(high), rank = tonumber(rank), looks = Letters(looks), side = side ~= "" and side or nil, back = tonumber(back), family = family, places = places }

      one.key = lower(name)
      insert(family.pets, one)
      insert(pets, one)
      byName[one.key] = one
    end
  end

  sort(families, Before)
end

function Zoo.Families()
  Read()

  return families
end

function Zoo.Pet(name)
  Read()

  return byName[lower(name or "")]
end

function Zoo.Places(pet)
  if type(pet.places) == "string" then
    pet.places = Places(pet.places)
  end

  return pet.places
end

-- the door of a dungeon, as something that the pointer can lead to
local function Door(map)
  local raid = BN.RAIDS[map]

  return raid and { map = raid[2], x = raid[3], y = raid[4], name = raid[1], stone = BN.GATES[map] } or BN.Dungeon(map)
end

function Zoo.PlaceName(place)
  if place.zone then
    return place.zone.name
  end

  local door = Door(place.dungeon)

  return door and door.name or "?"
end

-- "54-55"
function Zoo.Levels(pet)
  return pet.low == pet.high and tostring(pet.low) or BN.Speak("%d to %d", pet.low, pet.high)
end

-- what a family eats: "meat, fish"
function Zoo.Food(family)
  local list = {}

  for index, word in ipairs(FOOD) do
    if bit.band(family.food, 2 ^ (index - 1)) > 0 then
      insert(list, BN.Tongue(word))
    end
  end

  return table.concat(list, ", ")
end

-- does this character have the talent for the exotic ones right now?
function Zoo.Masters()
  local group = GetActiveTalentGroup and GetActiveTalentGroup() or 1

  for index = 1, GetNumTalents(1) or 0 do
    local _, _, row, _, rank = GetTalentInfo(1, index, false, false, group)

    if row == DEEP and (rank or 0) > 0 then
      return true
    end
  end

  return false
end

-- why you can't tame it right now, or nil
function Zoo.Why(pet)
  local level = UnitLevel("player")

  if pet.side and sub(UnitFactionGroup("player") or "", 1, 1) == pet.side then
    return "It's on your side, so you can't attack it."
  elseif level < FIRST then
    return "Hunters tame their first beast at level 10."
  elseif pet.low > level then
    return format("You have to be level %d for it.", pet.low)
  elseif pet.family.exotic and not Zoo.Masters() then
    return "It's exotic: that takes the last talent of the tree Beast Mastery."
  end
end

-- the looks that a list of beasts has, in the order of the data
function Zoo.Looks(list)
  local has, looks = {}, {}

  for _, pet in ipairs(list) do
    for _, look in ipairs(pet.looks) do
      has[look] = true
    end
  end

  for _, look in ipairs(BN.PET_LOOKS) do
    if has[look] then
      insert(looks, look)
    end
  end

  return looks
end

local function Lives(pet, zone)
  for _, place in ipairs(Zoo.Places(pet)) do
    if place.zone == zone or not zone and place.dungeon and BN.Dungeon(nil, GetRealZoneText()) == Door(place.dungeon) then
      return true
    end
  end

  return false
end

local function Has(pet, look)
  for _, one in ipairs(pet.looks) do
    if one == look then
      return true
    end
  end

  return false
end

-- its name, its family, or one of its places
local function Named(pet, words)
  if words == "" or find(pet.key, words, 1, true) or find(lower(pet.family.name), words, 1, true) then
    return true
  end

  for _, place in ipairs(Zoo.Places(pet)) do
    if find(lower(Zoo.PlaceName(place)), words, 1, true) then
      return true
    end
  end

  return false
end

-- want: { words, look, here = only where you are, mine = only those that you can tame now }. family: nil for all of them. Those that you can tame come first, and the highest ones before the others.
function Zoo.Find(family, want)
  Read()

  local list, fits = {}, {}
  local words = lower(strtrim(want.words or ""))

  for _, pet in ipairs(family and family.pets or pets) do
    if Named(pet, words) and (not want.look or Has(pet, want.look)) and (not want.here or Lives(pet, not IsInInstance() and BN.zone or nil)) then
      fits[pet] = not Zoo.Why(pet)

      if fits[pet] or not want.mine then
        insert(list, pet)
      end
    end
  end

  sort(list, function(a, b)
    if fits[a] ~= fits[b] then
      return fits[a]
    elseif a.high ~= b.high then
      return a.high > b.high
    end

    return a.name < b.name
  end)

  return list
end

-- The way there

local run                               -- { pet, place, spot = where the pointer leads, seen = spot -> when, stay = see Rounds.Over, near = when it was close last, held = since when, told = when the note came, was = your pet then }

function Zoo.Run()
  return run
end

-- the best place: where you are, then the nearest one on this continent, then the one with most of them, and dungeons last
function Zoo.Best(pet)
  local best, cost

  for index, place in ipairs(Zoo.Places(pet)) do
    local far = 99999

    for _, spot in ipairs(place.spots) do
      far = min(far, BN.Far(spot) or 99999)
    end

    local price = (place.dungeon and 200000 or place.zone == BN.zone and not IsInInstance() and 0 or far) + (place.phase and 50000 or 0) + index

    if not cost or price < cost then
      best, cost = place, price
    end
  end

  return best
end

-- the nearest of its places where you haven't just been, or the one that's longest ago
local function Next()
  local now, best, cost, oldest = GetTime(), nil, nil, nil

  for _, spot in ipairs(run.place.spots) do
    local far = BN.Far(spot) or 0

    if now - (run.seen[spot] or -REST) >= REST and (not cost or far < cost) then
      best, cost = spot, far
    end

    if spot ~= run.spot and (not oldest or (run.seen[spot] or 0) < (run.seen[oldest] or 0)) then
      oldest = spot
    end
  end

  return best or oldest or run.spot
end

function Zoo.Begin(pet, place)
  place = place or Zoo.Best(pet)

  if not place then
    return
  end

  run = { pet = pet, place = place, seen = {}, stay = {}, was = UnitName("pet") }

  if place.dungeon then
    local door = Door(place.dungeon)

    run.spot = door and door.x and { map = door.map, x = door.x, y = door.y, stone = door.stone, id = place.dungeon } or nil
  else
    run.spot = Next()
  end

  BN.me.zoo = { pet.name, place.zone and place.zone.id or -place.dungeon }
  BN.SetMode("zoo")
end

function Zoo.Resume()
  local kept = BN.me.zoo
  local pet = type(kept) == "table" and Zoo.Pet(kept[1])

  for _, place in ipairs(pet and Zoo.Places(pet) or {}) do
    if (place.zone and place.zone.id or -place.dungeon) == kept[2] then
      return Zoo.Begin(pet, place)
    end
  end

  BN.SetMode(nil)
end

function Zoo.End()
  run = nil

  if BN.me then
    BN.me.zoo = nil
  end
end

function Zoo.Skip()
  if run and run.place.spots[2] then
    run.seen[run.spot] = GetTime()
    run.spot, run.held, run.near = Next(), nil, nil
    BN.Changed()
  end
end

local function Close()
  return run.near and GetTime() - run.near <= FRESH or false
end

local function Inside()
  return run.place.dungeon and IsInInstance() and BN.Dungeon(nil, GetRealZoneText()) == Door(run.place.dungeon) or false
end

-- for the pointer
function Zoo.Show()
  if not run then
    return nil
  end

  local pet, inside = run.pet, Inside()
  local view = { title = pet.name, line = run.place.dungeon and Zoo.PlaceName(run.place) or BN.Where(run.spot), target = not inside and run.spot or nil, sign = "Head" }
  local why = Zoo.Why(pet)

  view.other = run.place.spots[2] and { "Another place", Zoo.Skip, "On to the next of its places." } or { "Stop", function() BN.SetMode(nil) end, "Moophisto is free again." }

  if Close() and not why then
    local name = UnitExists("pet") and GetSpellInfo(AWAY) or GetSpellInfo(TAME)

    if UnitExists("pet") then
      view.note = "It's close! Send your pet away first"
      view.button = { "Send it away", function() end, "You can only tame a beast while you have no pet with you.", macro = name and "/cast " .. name or nil }
    else
      view.note = "It's close! Stand still while you tame it"
      view.button = { "Tame it", function() end, "Targets it and begins to tame it. It bites you meanwhile, so be healthy.", macro = name and format("/targetexact %s\n/cast %s", pet.name, name) or nil }
    end

    return view
  end

  view.note = why and BN.UI.EMBER .. BN.Tongue(why) .. "|r" or Close() and "It's close!" or inside and "It's in here, look around" or run.place.dungeon and "It's inside of this dungeon" or run.place.phase and "Only there in a phase of this zone" or nil

  local stone = not inside and run.spot and BN.Trip(run.spot)

  if stone then
    view.button = { "Teleport", function() BN.Go(stone) end, format("To %s, it's close to it.", stone.name) }
  end

  return view
end

local function Look()
  if not run or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
    return
  end

  local now, pet = GetTime(), run.pet
  local x, y, _, map = BN.Here()
  local far = run.spot and x and map == run.spot.map and BN.Yards(x, y, run.spot.x, run.spot.y) or nil
  local was = Close()

  if (far and far <= SEES and not run.place.dungeon or Inside()) and BN.Spotter.IsClose(pet.name) then
    -- gone for a while, so it's another one
    if not run.near or now - run.near > FRESH then
      run.held = now
    end

    run.near = now

    if not run.told or now - run.told > AGAIN then
      run.told = now

      local bar = _G.BullNecessitiesPointer

      -- the big pointer says it itself and has the button that targets it, and the note would lie on top of that one
      if BN.opt.small or not bar or not bar:IsVisible() then
        if lower(UnitName("target") or "") ~= pet.key then
          BN.Spotter.Show(pet.name)
        end
      elseif BN.opt.sound then
        PlaySound("RaidWarning")
      end
    end
  end

  if was ~= Close() then
    BN.Changed()
  end

  -- on to the next place, when it isn't at this one
  local waits = Close() and now - (run.held or now) < STAYS or UnitChannelInfo("player") ~= nil

  if far and run.place.spots[2] and not waits and BN.Rounds.Over(run.stay, run.spot, x, y) then
    Zoo.Skip()

    if BN.opt.sound then
      PlaySound("igMiniMapOpen")
    end
  end
end

-- a beast that has just been tamed still has its own name
local function Got()
  if run and UnitExists("pet") and lower(UnitName("pet") or "") == run.pet.key and run.was ~= run.pet.name then
    BN.Say("It's yours: %s. Give it a name and something to eat.", run.pet.name)
    BN.Cheer()
    BN.SetMode(nil)
  end
end

-- /bull zoo: the page. /bull zoo devilsaur: that family, or whatever else has these words.
function Zoo.Command(words)
  BN.OpenPage("zoo", words ~= "" and words or nil)
end

BN.Start(function()
  BN.Every(1, Look)
  BN.On("UNIT_PET", function(unit)
    if unit == "player" then
      BN.After(0.5, Got)
    end
  end)
end)
