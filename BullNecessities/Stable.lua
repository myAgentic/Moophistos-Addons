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

-- the mount that you sit on, by the number of its spell, or false. It's only looked up when it could be another one.
local sitting

local function Sitting()
  if sitting == nil then
    sitting = false

    for index = 1, GetNumCompanions(KINDS.mounts) or 0 do
      local _, _, id, _, on = GetCompanionInfo(KINDS.mounts, index)

      if on and id then
        sitting = id
        break
      end
    end
  end

  return sitting
end

-- Some mounts fly in one place and only run in another one, whatever the list says: Ebonhold's prestige elemental doesn't fly in Outland. So what you've seen yourself counts first, for each continent:
-- BN.db.mountfly[number of the spell][map] = true or false.
local OUTLAND, NORTHREND = 530, 571     -- the continents where one can fly

local function Seen(id)
  local seen = BN.db.mountfly and BN.db.mountfly[id]

  if not seen then
    return nil
  elseif BN.map == OUTLAND or BN.map == NORTHREND then
    return seen[BN.map]
  elseif seen[OUTLAND] or seen[NORTHREND] then
    return true
  end

  -- where nobody flies it's one that flies, unless it doesn't do that anywhere
  return seen[OUTLAND] == false and seen[NORTHREND] == false and false or nil
end

-- does it fly on this continent, or on the others when nobody can fly here, as far as anybody knows?
function Stable.Airs(one)
  local seen = Seen(one.id)

  if seen ~= nil then
    return seen
  end

  return one.flies
end

-- can one ride it on the ground, where nobody flies? Those that fly mostly can't even be called there.
local function Runs(one)
  local seen = BN.db.mountfly and BN.db.mountfly[one.id]

  return one.walks or not Stable.Airs(one) or seen ~= nil and seen[BN.map or -1] == false
end

-- has it turned out that it doesn't fly here, although the list says that it does?
function Stable.Grounded(one)
  return one.flies and Seen(one.id) == false
end

-- What the mount shows that you sit on: in the air it's clear, and on the ground the game writes about its buff whether it makes you fly faster
local function Learn()
  local id = IsMounted() and BN.map and Sitting()
  local seen = id and BN.db.mountfly and BN.db.mountfly[id]
  local known = seen and seen[BN.map]

  if not id or known then
    return
  elseif IsFlying() then
    BN.Under(BN.Under(BN.db, "mountfly"), id)[BN.map] = true
    BN.Changed()
  elseif known == nil and BN.map ~= OUTLAND and BN.map ~= NORTHREND then
    -- nobody flies here, but one can ride it
    BN.Under(BN.Under(BN.db, "mountfly"), id)[BN.map] = false
  elseif known == nil and IsFlyableArea() then
    local mine = GetSpellInfo(id)

    for index = 1, 40 do
      local name = UnitBuff("player", index)

      if not name then
        break
      elseif name == mine then
        BN.Under(BN.Under(BN.db, "mountfly"), id)[BN.map] = Airy(index)
        BN.Changed()
        break
      end
    end
  end
end

-- Does the mount fly that you sit on? true or false, or nil when you sit on none, or when nobody knows it.
function Stable.Flies()
  if IsFlying() then
    return true
  elseif not IsMounted() then
    return nil
  end

  local all, mine = Catalog("mounts"), nil
  local id = Sitting()

  if id then
    local type_ = type(all[id]) == "table" and tonumber(all[id][2]) or 0

    if Seen(id) ~= nil then
      return Seen(id)
    elseif type_ > 0 then
      return Has(type_, FLIES) or Has(type_, BOTH)
    end

    mine = GetSpellInfo(id)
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

-- What Ebonhold's own list says about one: whether it's in there, where it comes from, and whether nobody gets it any more. nil when there's no such list.
function Stable.Listed(kind, id)
  local all = Catalog(kind)
  local info = all[id]

  if not next(all) then
    return nil
  elseif type(info) ~= "table" then
    return false
  end

  return true, Words(info[7]), Has(tonumber(info[3]) or 0, GONE[kind])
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

-- does it belong to those that fly, or to those that only run?
local function Fits(one, way)
  return way == "all" or (way == "fly") == (Stable.Airs(one) and true or false)
end

-- The ones to show. which: "mine", "missing" or "all". way: "all", "fly" or "walk", only for mounts. Those that you like come first.
function Stable.Find(kind, which, way, text)
  local list, likes = {}, Likes(kind)

  text = lower(text or "")

  for _, one in ipairs(Stable.List(kind)) do
    if (which == "all" or (which == "mine") == (one.index ~= nil)) and (kind ~= "mounts" or Fits(one, way))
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

-- One of those that you like, or any of yours when you haven't said which. way: "fly" or "walk", when it has to be one of those. Without it the place decides: where one can fly it's always one that flies, also when
-- none of those that you like does, and everywhere else one that runs.
function Stable.Random(kind, way)
  local likes, own, liked = Likes(kind), {}, {}
  local best

  for _, one in ipairs(Stable.List(kind)) do
    if one.index then
      own[#own + 1] = one
      liked[#liked + 1] = likes[one.id] and one or nil
    end
  end

  local pool = liked[1] and liked or own

  if kind == "mounts" then
    local fly = way == "fly" or way ~= "walk" and IsFlyableArea()

    for _, list in ipairs({ pool, own }) do
      local fit = {}

      for _, one in ipairs(list) do
        if fly and Stable.Airs(one) or not fly and (way == "walk" and not Stable.Airs(one) or way ~= "walk" and Runs(one)) then
          fit[#fit + 1] = one
        end
      end

      best = best or fit[1] and fit
    end

    pool = best or way and {} or pool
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

-- Up on a mount, or down from it. For a key: /bull mount. way: only one that flies, or only one that runs
function Stable.Ride(way)
  if IsMounted() then
    Dismount()
    return
  end

  local one = Stable.Random("mounts", way)

  if one then
    Stable.Call(one)
  else
    BN.Say(way == "fly" and "You don't have a mount that flies here yet." or way and "You don't have a ground mount yet." or "You don't have a mount yet.")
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

function Stable.Macro(kind)
  BN.PutMacro(unpack(MACROS[kind]))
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

-- A skill gets you down (Moophisto, December 31, 2026: "force auto dismount when clicking a action bar item or pressing a key related to a skill"). On the ground the game does that by itself. In the air it only
-- does it with an option of its own, and then one press is enough: you're off, and the skill is on its way. That option is off for everybody at first, because one falls then, and a fall can end a life here. So it's
-- asked once, at the moment when the game has said no to a skill.
local AIR = "autoDismountFlying"
local askedDown = false

function Stable.GetsDown()
  local fine, now = pcall(GetCVar, AIR)

  return fine and now == "1"
end

function Stable.GetDown(on)
  BN.opt.getdown = on and "yes" or "no"
  pcall(SetCVar, AIR, on and "1" or "0")
  BN.Changed()
end

local function AskDown()
  askedDown = true
  BN.UI.Ask({ false, "Get off when you use a skill?" }, "The game doesn't do a skill while you're in the air on a mount. Shall a skill take you off it from now on, all by itself? You fall from where you are then, so stay close to the ground with it. "
    .. "Moo's Stable has a tick for that, too.", "Yes, in the air, too", function() Stable.GetDown(true) end, "Only on the ground", nil, function() Stable.GetDown(false) end)
end

BN.On("UI_ERROR_MESSAGE", function(text)
  local mounted = text ~= nil and (text == _G.SPELL_FAILED_NOT_MOUNTED or text == _G.ERR_ATTACK_MOUNTED or text == _G.ERR_NOT_WHILE_MOUNTED)

  if not BN.ready or not IsMounted() or UnitOnTaxi("player") or not mounted and text ~= _G.SPELL_FAILED_NOT_FLYING then
    return
  elseif not IsFlying() or BN.opt.getdown == "yes" then
    -- the few things for which the game doesn't do it by itself
    Dismount()
  elseif BN.opt.getdown == "ask" and not askedDown and not Stable.GetsDown() and not UnitAffectingCombat("player") and not BN.UI.Asking() then
    AskDown()
  end
end)

for _, event in ipairs({ "COMPANION_LEARNED", "COMPANION_UNLEARNED", "COMPANION_UPDATE" }) do
  BN.On(event, function()
    lists, sitting = {}, nil
    BN.Changed()
  end)
end

BN.On("PLAYER_ENTERING_WORLD", function()
  lists, sitting, sent, calmSince = {}, nil, false, GetTime()
end)

BN.Start(function()
  -- each character has the game's option for himself
  if BN.opt.getdown == "yes" and not Stable.GetsDown() then
    pcall(SetCVar, AIR, "1")
  end

  BN.Every(1, function()
    BN.Safe(Learn)

    if BN.opt.petalong then
      BN.Safe(Along)
    end
  end)
end)
