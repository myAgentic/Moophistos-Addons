-- Affixes: which ones there are, what you wear, and what you've learned. A build says which ones it wants. Each of them is one of five kinds, and that
-- decides where on your body it can be, see Gear.lua. The same one twice does nothing.

local _, BN = ...

local format, gsub, match = string.format, string.gsub, string.match

local FIRST = 10000                     -- affixes have numbers from here up. Smaller ones are the game's own endings.
local TOP = 5
local ROMAN = { "I", "II", "III", "IV", "V" }
local SORTS = { "Offense", "Defense", "Resource", "Utility", "Movement" }
-- the color of each kind. The word is always there, too, for people who can't tell them apart.
-- none of them is ember, gold or green, because those already say something here: missing, brings you on, and done
local COLORS = { "|cffff6680", "|cff74b4ff", "|cff4fd6c8", "|cffcf9cff", "|cfff3b0e0" }
local BITS = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256,
  DRUID = 1024 }
local SLOTS = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Ring", "Ring", "Trinket", "Trinket", "Back",
  "Main hand", "Off hand", "Ranged", "Tabard" }

BN.ROMAN, BN.SORTS = ROMAN, SORTS

-- words in the color of a kind of affix
function BN.Kind(sort, text)
  return (COLORS[sort] or "|cffffffff") .. (text or SORTS[sort] or "?") .. "|r"
end

-- the kinds for a dropdown
function BN.Kinds()
  local list = { { 0, "All kinds" } }

  for sort in ipairs(SORTS) do
    list[#list + 1] = { sort, BN.Kind(sort) }
  end

  return list
end

local all, byFamily, from
local learned, learnedFrom

local function Data()
  local data = BN.Part("AffixDatabase")

  return type(data) == "table" and type(data.families) == "table" and type(data.byEnchant) == "table" and data or nil
end

-- "Increases your total Strength by 10% (Does not stack)"
local function Plain(text)
  text = gsub(gsub(tostring(text or ""), "@value@(.-)@value@", "%1"), " ?@range@.-@range@", "")

  return strtrim((gsub(gsub(text, " ?%(Does not stack%)", ""), "|", "")))
end

-- All of them: { family, name, icon, what = at rank V, sort, classes }, sorted by name
function BN.Affixes()
  local data = Data()

  if not data or from == data then
    return all or {}
  end

  all, byFamily, from = {}, {}, data

  for family, one in pairs(data.families) do
    local top = type(one) == "table" and type(one.ranks) == "table" and one.ranks[TOP]

    if type(top) == "table" then
      local affix = { family = family, name = tostring(one.name), icon = one.icon, what = Plain(top.text), sort = tonumber(one.category) or 1, classes =
        tonumber(one.classMask) or 0, ranks = one.ranks }

      all[#all + 1], byFamily[family] = affix, affix
    end
  end

  table.sort(all, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.family < b.family
  end)

  return all
end

function BN.Affix(family)
  BN.Affixes()

  return byFamily and byFamily[family]
end

-- what it does at a rank. Without one: at the highest.
function BN.AffixWords(affix, rank)
  local one = rank and affix.ranks[rank]

  return type(one) == "table" and one.text and Plain(one.text) or affix.what
end

function BN.AffixFits(affix, class)
  return affix.classes == 0 or bit.band(affix.classes, BITS[class] or 0) > 0
end

-- what you wear: family -> { rank, slot }
function BN.WornAffixes()
  local data, worn = Data(), {}

  for slot = 1, 19 do
    local link = data and GetInventoryItemLink("player", slot)
    local number = link and tonumber(match(link, "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)"))
    local one = number and number >= FIRST and data.byEnchant[number]

    if type(one) == "table" and one.familyId and (not worn[one.familyId] or one.rank > worn[one.familyId].rank) then
      worn[one.familyId] = { rank = one.rank, slot = SLOTS[slot] }
    end
  end

  return worn
end

-- the best rank that you've learned from the anvil, or nil
function BN.LearnedAffix(family)
  local service = _G.ExtractionService
  local list = type(service) == "table" and service.learnedAffixes

  if type(list) ~= "table" then
    return nil
  elseif learnedFrom ~= list then
    learned, learnedFrom = {}, list

    for _, one in ipairs(list) do
      if type(one) == "table" and one.learned and one.familyId then
        learned[one.familyId] = math.max(learned[one.familyId] or 0, tonumber(one.rank) or 0)
      end
    end
  end

  return learned[family]
end

-- how a wanted one stands: a word, whether it's as good as it gets, and what it is
function BN.AffixState(family, worn)
  local one, known = worn[family], BN.LearnedAffix(family)

  if one and one.rank >= TOP then
    return format("%s, on your %s", ROMAN[one.rank], string.lower(one.slot)), true
  elseif known and known > (one and one.rank or 0) then
    return BN.UI.GOLD .. BN.Tongue(format("%s learned, put it on", ROMAN[known] or known)) .. "|r", false
  elseif one then
    return format("%s, on your %s", ROMAN[one.rank] or one.rank, string.lower(one.slot)), false
  end

  return "not worn", false
end
