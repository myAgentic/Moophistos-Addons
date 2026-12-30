-- Moo's Stable: the mounts and the companions that you have, and all others that there are. The game says which ones are yours. Ebonhold's own addon has a list of every one with the place where it comes
-- from, and that's only read here, while you play. Without that list there are the ones that you have, and nothing else is missing.

local _, BN = ...

local band = bit.band
local random = math.random
local find, gsub, lower = string.find, string.gsub, string.lower

local KINDS = { mounts = "MOUNT", pets = "CRITTER" }
local FLIES, WALKS, BOTH = 1, 2, 4      -- a mount in Ebonhold's list
local GONE = { mounts = 64, pets = 32 } -- nobody can get this one any more
local HORDE, ALLIANCE = 256, 512        -- a companion for one side only
local WAIT, AGAIN = 8, 20               -- seconds of calm until a companion comes along by itself, and until the next try
local FOOD = { 433, 430 }               -- eating and drinking: a companion would end that

local Stable = {}

BN.Stable = Stable

local lists = {}                        -- kind -> the list, until something changes
local last = {}                         -- kind -> the one that chance has picked last
local calmSince, triedAt = 0, -99
local sent = false                      -- you've sent your companion away, so nobody comes by itself until the next loading screen

-- the ones that you like best, for all of your characters: number of the spell -> true
local function Likes(kind)
  return BN.Under(BN.Under(BN.db, "stable"), kind)
end

local function Catalog(kind)
  local theirs = _G.ezCollections
  local list = type(theirs) == "table" and theirs[kind == "mounts" and "Mounts" or "Pets"]

  return type(list) == "table" and list or {}
end

local function Has(flags, bit_)
  return band(flags, bit_) ~= 0
end

-- could this character still get it?
local function Open(kind, id, info)
  local flags, side = tonumber(info[3]), UnitFactionGroup("player")

  if not flags or Has(flags, GONE[kind]) then
    return false
  elseif kind == "pets" then
    return info[6] ~= -1 and not (Has(flags, HORDE) and side ~= "Horde") and not (Has(flags, ALLIANCE) and side ~= "Alliance")
  end

  local own = info[8]

  if type(info[4]) ~= "string" or own and own ~= (side == "Horde" and 0 or 1) then
    return false
  end

  -- some are only for one class or one profession
  return type(info[9]) ~= "function" or BN.Call(info[9]) and true or false
end

-- "Vendor: Unger Statforth" and so on, in lines
local function Words(text)
  return type(text) == "string" and text ~= "" and gsub(BN.Theirs(text), "|n", "\n") or nil
end

local function Entry(kind, id, info)
  local type_ = kind == "mounts" and tonumber(info[2]) or 0

  return { kind = kind, id = id, creature = tonumber(info[1]), source = Words(info[7]), about = Words(info[5]), flies = Has(type_, FLIES) or Has(type_, BOTH), walks = Has(type_, WALKS) or Has(type_, BOTH)
    or type_ == 0 }
end

-- how the game's four languages write about a mount that flies, like "Increases flight speed by 280%."
local AIRY = { "flight speed", "flying speed", "fluggeschwindigkeit", "vitesse de vol", "vitesse en vol", "velocidad de vuelo" }

-- is there a bonus for flying in what the game writes about a buff of yours?
local function Airy(index)
  local text = string.lower(table.concat((BN.TipLines(function(tip) tip:SetUnitBuff("player", index) end)), " "))

  for _, words in ipairs(AIRY) do
    if string.find(text, words, 1, true) then
      return true
    end
  end

  return false
end

-- Does the mount fly that you sit on? true or false, or nil when you sit on none, or when nobody knows it.
function Stable.Flies()
  if IsFlying() then
    return true
  elseif not IsMounted() then
    return nil
  end

  local all, mine = Catalog("mounts"), nil

  for index = 1, GetNumCompanions(KINDS.mounts) or 0 do
    local _, _, id, _, on = GetCompanionInfo(KINDS.mounts, index)

    if on and id then
      local type_ = type(all[id]) == "table" and tonumber(all[id][2]) or 0

      if type_ > 0 then
        return Has(type_, FLIES) or Has(type_, BOTH)
      end

      mine = GetSpellInfo(id)
    end
  end

  -- Ebonhold's list doesn't have it, so it's what the game writes about the buff
  for index = 1, 40 do
    local name = UnitBuff("player", index)

    if not name then
      break
    elseif name == mine then
      return Airy(index)
    elseif not mine and Airy(index) then
      return true
    end
  end
end

-- Every mount or companion, yours first: { id = its spell, name, icon, creature, index = yours, by the game's number, on = it's here right now, flies, walks, source, about }
function Stable.List(kind)
  if lists[kind] then
    return lists[kind]
  end

  local list, there, all = {}, {}, Catalog(kind)

  for index = 1, GetNumCompanions(KINDS[kind]) or 0 do
    local creature, name, id, icon, on = GetCompanionInfo(KINDS[kind], index)

    if id and name then
      local one = Entry(kind, id, type(all[id]) == "table" and all[id] or {})

      there[id] = true
      one.name, one.icon, one.index, one.on, one.creature = name, icon, index, on and true or false, creature or one.creature
      list[#list + 1] = one
    end
  end

  for id, info in pairs(all) do
    if type(id) == "number" and type(info) == "table" and not there[id] and Open(kind, id, info) then
      local name, _, icon = GetSpellInfo(id)

      name = name or type(info[4]) == "string" and info[4] or nil

      if name then
        local one = Entry(kind, id, info)

        one.name, one.icon = name, icon
        list[#list + 1] = one
      end
    end
  end

  table.sort(list, function(a, b)
    if (a.index ~= nil) ~= (b.index ~= nil) then
      return a.index ~= nil
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  lists[kind] = list

  return list
end

-- how many of them are yours, and how many there are
function Stable.Count(kind)
  local have, all = 0, 0

  for _, one in ipairs(Stable.List(kind)) do
    have, all = have + (one.index and 1 or 0), all + 1
  end

  return have, all
end

function Stable.Likes(one)
  return Likes(one.kind)[one.id] or false
end

function Stable.Like(one)
  Likes(one.kind)[one.id] = not Likes(one.kind)[one.id] or nil
  BN.Changed()
end

-- The ones to show. which: "mine", "missing" or "all". way: "all", "fly" or "walk", only for mounts. Those that you like come first.
function Stable.Find(kind, which, way, text)
  local list, likes = {}, Likes(kind)

  text = lower(text or "")

  for _, one in ipairs(Stable.List(kind)) do
    if (which == "all" or (which == "mine") == (one.index ~= nil)) and (kind ~= "mounts" or way == "all" or way == "fly" and one.flies or way == "walk" and one.walks)
      and (text == "" or find(lower(one.name), text, 1, true) or one.source and find(lower(one.source), text, 1, true)) then
      list[#list + 1] = one
    end
  end

  local place = {}

  for index, one in ipairs(list) do
    place[one] = index
  end

  table.sort(list, function(a, b)
    local first, second = likes[a.id] and a.index and 0 or 1, likes[b.id] and b.index and 0 or 1

    if first ~= second then
      return first < second
    end

    return place[a] < place[b]
  end)

  return list
end

-- The game's own number of one, which changes with every new one that you learn
local function Index(kind, id)
  for index = 1, GetNumCompanions(KINDS[kind]) or 0 do
    local _, _, other, _, on = GetCompanionInfo(KINDS[kind], index)

    if other == id then
      return index, on and true or false
    end
  end
end

-- Mounts it, or calls the companion. The one that's here already goes away.
function Stable.Call(one)
  local index, on = Index(one.kind, one.id)

  if not index then
    return
  elseif UnitAffectingCombat("player") then
    BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
  elseif on then
    sent = one.kind == "pets" or sent
    DismissCompanion(KINDS[one.kind])
  else
    sent = one.kind ~= "pets" and sent
    CallCompanion(KINDS[one.kind], index)
  end
end

-- onto the cursor, for an action bar
function Stable.Take(one)
  local index = Index(one.kind, one.id)

  if index and not UnitAffectingCombat("player") then
    PickupCompanion(KINDS[one.kind], index)
  end
end

-- One of those that you like, or any of yours when you haven't said which. Where one can fly it's one that flies.
function Stable.Random(kind)
  local likes, own, liked = Likes(kind), {}, {}

  for _, one in ipairs(Stable.List(kind)) do
    if one.index then
      own[#own + 1] = one
      liked[#liked + 1] = likes[one.id] and one or nil
    end
  end

  local pool = liked[1] and liked or own

  if kind == "mounts" and IsFlyableArea() then
    local high = {}

    for _, one in ipairs(pool) do
      high[#high + 1] = one.flies and one or nil
    end

    pool = high[1] and high or pool
  end

  -- not the same one twice in a row
  if #pool > 1 then
    local others = {}

    for _, one in ipairs(pool) do
      others[#others + 1] = one.id ~= last[kind] and one or nil
    end

    pool = others
  end

  local one = pool[1] and pool[random(#pool)]

  last[kind] = one and one.id

  return one
end

-- Up on a mount, or down from it. For a key: /bull mount
function Stable.Ride()
  if IsMounted() then
    Dismount()
    return
  end

  local one = Stable.Random("mounts")

  if one then
    Stable.Call(one)
  else
    BN.Say("You don't have a mount yet.")
  end
end

-- the same for a companion: /bull pet
function Stable.Pet()
  local one = Stable.Random("pets")

  if one then
    if not one.on then
      Stable.Call(one)
    end
  else
    BN.Say("You don't have a companion yet.")
  end
end

-- A macro for that, onto the cursor. It's made once.
local MACROS = { mounts = { "Moo Mount", "/bull mount", "ability_mount_ridinghorse" }, pets = { "Moo Pet", "/bull pet", "ability_hunter_beastcall" } }
local ROOM = 36                         -- macros for all characters

function Stable.Macro(kind)
  local name, body, icon = unpack(MACROS[kind])

  if UnitAffectingCombat("player") then
    BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
    return
  end

  local index = GetMacroIndexByName(name)

  if index == 0 then
    local all, own = GetNumMacros()

    if all >= ROOM and own >= 18 then
      BN.Say("There's no room for another macro. Delete one with /macro, and try again.")
      return
    end

    local picture = 1

    for number = 1, GetNumMacroIcons() or 0 do
      if find(lower(GetMacroIconInfo(number) or ""), icon, 1, true) then
        picture = number
        break
      end
    end

    index = CreateMacro(name, picture, body, all >= ROOM and 1 or nil)
  end

  if index and index ~= 0 then
    PickupMacro(index)
  end
end

-- A companion that comes along by itself

local function Busy()
  if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or IsMounted() or UnitOnTaxi("player") or IsStealthed() or UnitCastingInfo("player") or UnitChannelInfo("player") or UnitInVehicle("player")
    or IsFalling() then
    return true
  end

  for _, id in ipairs(FOOD) do
    local name = GetSpellInfo(id)

    if name and UnitBuff("player", name) then
      return true
    end
  end

  return false
end

local function Along()
  local now = GetTime()

  if not BN.Does("petalong") or sent or Busy() then
    calmSince = now
    return
  elseif now - calmSince < WAIT or now - triedAt < AGAIN then
    return
  end

  for index = 1, GetNumCompanions("CRITTER") or 0 do
    if select(5, GetCompanionInfo("CRITTER", index)) then
      return
    end
  end

  local one = Stable.Random("pets")

  if one then
    triedAt = now
    CallCompanion("CRITTER", (Index("pets", one.id)))
  end
end

for _, event in ipairs({ "COMPANION_LEARNED", "COMPANION_UNLEARNED", "COMPANION_UPDATE" }) do
  BN.On(event, function()
    lists = {}
    BN.Changed()
  end)
end

BN.On("PLAYER_ENTERING_WORLD", function()
  lists, sent, calmSince = {}, false, GetTime()
end)

BN.Start(function()
  BN.Every(1, function()
    if BN.opt.petalong then
      BN.Safe(Along)
    end
  end)
end)
