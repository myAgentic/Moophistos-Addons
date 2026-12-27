-- Feats: what your build has really done, and what you press for it. Two things say how good a build is: the highest Torment where you've killed a boss,
-- and how much of the damage was yours, because somebody who carries a raid does nearly all of it. And how many creatures you've killed in your best ten
-- minutes. Both go into your setup, see Setups.lua, and from there into the ratings of others.

local _, BN = ...

local band = bit.band
local max, min = math.max, math.min

local MINE, PARTY, RAID = 0x1, 0x2, 0x4 -- whose damage a line of the combat log is about. Your pets count as you.
local SPAN = 600                        -- the ten minutes for farming
local MANY = 2000                       -- so many casts are counted, then the old ones count half
local KEPT = 14                         -- different skills that are kept
local HARD, LAST = 30, 254              -- Torment XXX, up to where each one has to be earned, and CCLIV, the last one of all
local FAR = 0.9                         -- what the first of them is worth. The rest is for those who go beyond it.
local PACE = 220                        -- so many creatures in ten minutes are as good as it gets

local Feats = {}

BN.Feats = Feats

local bosses = {}                       -- guid -> name, of the bosses in this fight
local fight                             -- { since, mine, all, boss }
local kills, first, last = {}, 1, 0     -- when you've killed something. The places are counted here, because # may stop at any gap.
local names, namesFor                   -- the bosses of the dungeon that you're in

local function Store()
  local feats = BN.me and BN.Under(BN.me, "feats")

  if feats then
    feats.casts = type(feats.casts) == "table" and feats.casts or { {}, {} }
  end

  return feats
end

local function Torment()
  return BN.Setups and BN.Setups.Torment() or 0
end

-- how hard a Torment is, from 0 to 1: it climbs fast up to XXX, and from there slowly up to the last one
function Feats.Hard(torment)
  if torment <= HARD then
    return FAR * (max(0, torment) / HARD) ^ 0.7
  end

  return min(1, FAR + (1 - FAR) * math.log(torment / HARD) / math.log(LAST / HARD))
end

-- how good a feat is, from 0 to 1
function Feats.Push(feat)
  if type(feat) ~= "table" or (feat.torment or 0) <= 0 then
    return 0
  end

  -- killing a raid's boss while others look on is worth more than a fifth of the damage there
  local share = (feat.players or 1) > 1 and 0.55 + 0.45 * min(1, (feat.share or 0) / 0.8) or 1

  return Feats.Hard(feat.torment) * (feat.raid and 1 or 0.85) * share
end

function Feats.Farm(feat)
  return type(feat) == "table" and min(1, (feat.kills or 0) / PACE) * (0.6 + 0.4 * min(1, (feat.torment or 0) / 10)) or 0
end

-- Is this unit a boss? The game says so for the big ones, and Ebonhold's journal has the names of all others.
local function IsBoss(unit)
  if not UnitExists(unit) or UnitIsPlayer(unit) then
    return false
  elseif UnitClassification(unit) == "worldboss" or UnitLevel(unit) == -1 then
    return true
  end

  local place = GetInstanceInfo and GetInstanceInfo() or nil

  if namesFor ~= place then
    names, namesFor = {}, place

    local journal = BN.Part("Journal")

    for _, instance in pairs(type(journal) == "table" and type(journal.INSTANCES) == "table" and journal.INSTANCES or {}) do
      if type(instance) == "table" and instance.name == place then
        for _, boss in ipairs(type(instance.bosses) == "table" and instance.bosses or {}) do
          names[boss.name or ""] = true
        end
      end
    end
  end

  return names ~= nil and names[UnitName(unit) or ""] == true
end

local function Look()
  if not fight then
    return
  end

  for _, unit in ipairs({ "target", "boss1", "boss2", "boss3", "boss4", "targettarget" }) do
    local guid = UnitExists(unit) and UnitGUID(unit)

    if guid and not bosses[guid] and IsBoss(unit) then
      bosses[guid], fight.boss = UnitName(unit), true
    end
  end
end

-- the numbers of your spells by their names, because the game only tells the name of what you've cast
local numbers = {}

BN.On("SPELLS_CHANGED", function() numbers = {} end)

BN.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, name, rank)
  local feats = unit == "player" and fight and Store()
  local casts = feats and feats.casts[fight.boss and 1 or 2]

  if not casts or not name then
    return
  end

  local key = name .. (rank or "")

  if numbers[key] == nil then
    -- only what's in your spellbook, and not what something else casts for you
    local link = GetSpellInfo(name) and GetSpellLink(name, rank)

    numbers[key] = link and tonumber(string.match(link, "spell:(%d+)")) or false
  end

  local id = numbers[key]

  if not id then
    return
  end

  casts[id] = (casts[id] or 0) + 1
  casts.all = (casts.all or 0) + 1

  -- what somebody pressed long ago fades away
  if casts.all > MANY then
    casts.all = 0

    for key, count in pairs(casts) do
      if key ~= "all" then
        casts[key] = count > 1 and count / 2 or nil
        casts.all = casts.all + (casts[key] or 0)
      end
    end
  end
end)

local function Killed()
  local now = GetTime()

  last = last + 1
  kills[last] = now

  while kills[first] and now - kills[first] > SPAN do
    kills[first], first = nil, first + 1
  end

  local count, feats = last - first + 1, Store()

  if feats and count >= 20 and Feats.Farm({ kills = count, torment = Torment() }) > Feats.Farm(feats.farm) then
    feats.farm = { kills = count, torment = Torment(), at = time() }
  end
end

local function Fell(name)
  local feats = Store()
  local raid = GetNumRaidMembers() or 0
  local place, kind = nil, nil

  if GetInstanceInfo then
    place, kind = GetInstanceInfo()
  end

  if not feats or not fight or fight.all <= 0 then
    return
  end

  local feat = { torment = Torment(), raid = kind == "raid", players = raid > 0 and raid or (GetNumPartyMembers() or 0) + 1, share = fight.mine / fight.all, name = name, place = place, at = time() }

  if Feats.Push(feat) > Feats.Push(feats.push) then
    feats.push = feat
  end
end

BN.On("COMBAT_LOG_EVENT_UNFILTERED", function(_, event, _, _, flags, to, name, _, spell, _, _, amount)
  if not fight and event ~= "PARTY_KILL" and event ~= "UNIT_DIED" then
    return
  end

  if event == "UNIT_DIED" then
    if bosses[to] then
      bosses[to] = nil
      Fell(name)
    end

    return
  end

  flags = flags or 0

  local mine = band(flags, MINE) > 0

  if event == "PARTY_KILL" then
    if mine then
      Killed()
    end
  elseif event == "SWING_DAMAGE" or event == "SPELL_DAMAGE" or event == "RANGE_DAMAGE" or event == "SPELL_PERIODIC_DAMAGE" then
    if mine or band(flags, PARTY + RAID) > 0 then
      -- a blow has its number where the others have the number of their spell
      local damage = tonumber(event == "SWING_DAMAGE" and spell or amount) or 0

      fight.all = fight.all + damage
      fight.mine = fight.mine + (mine and damage or 0)
    end
  end
end)

local function Begin()
  fight = { since = GetTime(), mine = 0, all = 0 }
  Look()
end

BN.On("PLAYER_REGEN_DISABLED", Begin)
BN.On("PLAYER_TARGET_CHANGED", Look)
BN.On("PLAYER_REGEN_ENABLED", function() fight, bosses = nil, {} end)

-- What you press most, against bosses (1) or everything else (2): { { number of the spell, how often }, ... }
function Feats.Casts(how)
  local feats, list = Store(), {}

  for id, count in pairs(feats and feats.casts[how] or {}) do
    if type(id) == "number" and count >= 3 then
      list[#list + 1] = { id, math.floor(count + 0.5) }
    end
  end

  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  for index = KEPT + 1, #list do
    list[index] = nil
  end

  return list
end

-- the spells on your first bar, place by place: 0 for an empty one or something else
function Feats.Bar()
  local bar, any = {}, false

  for slot = 1, GetActionInfo and 12 or 0 do
    local kind, id, _, spell = GetActionInfo(slot)

    if kind == "macro" and GetMacroSpell then
      local name, rank = GetMacroSpell(id)
      local link = name and GetSpellLink(name, rank)

      spell = link and tonumber(string.match(link, "spell:(%d+)"))
    elseif kind ~= "spell" then
      spell = nil
    end

    bar[slot] = tonumber(spell) or 0
    any = any or bar[slot] > 0
  end

  return any and bar or nil
end

function Feats.Mine()
  local feats = Store() or {}

  return feats.push, feats.farm
end
