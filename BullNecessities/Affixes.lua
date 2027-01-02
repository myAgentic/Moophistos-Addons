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

-- The same as a dot in front of a name that's in plain letters: a red name next to a green tick read like an error. Its word is in the tooltip. No kind: no dot.
function BN.KindDot(dot, sort)
  local red, green, blue = match(COLORS[sort] or "", "|c%x%x(%x%x)(%x%x)(%x%x)")

  if red then
    dot:SetVertexColor(tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255)
    dot:Show()
  else
    dot:Hide()
  end
end

-- "Iron Will V"
function BN.AffixRank(name, rank)
  return rank and name .. " " .. (ROMAN[rank] or rank) or name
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

-- All of them: { family, key, name, icon, what = at rank V, sort, classes, spec }, sorted by name
function BN.Affixes()
  local data = Data()

  if not data or from == data then
    return all or {}
  end

  all, byFamily, from = {}, {}, data

  for family, one in pairs(data.families) do
    local top = type(one) == "table" and type(one.ranks) == "table" and one.ranks[TOP]

    if type(top) == "table" then
      local affix = { family = family, key = one.key, spec = tostring(one.spec or ""), name = tostring(one.name), icon = one.icon, what = Plain(top.text), sort = tonumber(one.category) or 1, classes =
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

-- the class that an affix is for, or nil for one that everyone can use
function BN.AffixClass(affix)
  for class, one in pairs(BITS) do
    if affix.classes == one then
      return class
    end
  end
end

-- what you wear: family -> { rank, slot, at } for the best one of each, and slot -> family for all of them
function BN.WornAffixes()
  local data, worn, all = Data(), {}, {}

  for slot = 1, 19 do
    local link = data and GetInventoryItemLink("player", slot)
    local number = link and tonumber(match(link, "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)"))
    local one = number and number >= FIRST and data.byEnchant[number]

    if type(one) == "table" and one.familyId then
      all[slot] = one.familyId

      if not worn[one.familyId] or one.rank > worn[one.familyId].rank then
        worn[one.familyId] = { rank = one.rank, slot = SLOTS[slot], at = slot }
      end
    end
  end

  return worn, all
end

-- Where on the body a build has its affixes, as far as somebody has seen that: build.spots = { [slot] = family, ... }, and the same one can be in several places. As a text it's one sign for each
-- affix, in the order of the list: the number of its slot, or 0 when nobody knows it. Behind those come two signs for each further place: which one of the list, and the slot.
local SIGNS = "0123456789abcdefghijklmnopqrstuvwxyz"
local LAST = 18                         -- the highest slot, that's the ranged weapon

local function Sign(number)
  return string.sub(SIGNS, number + 1, number + 1)
end

function BN.WriteSpots(affixes, spots)
  local places, signs, more, any = {}, {}, {}, false

  for slot = 1, LAST do
    local family = type(spots) == "table" and spots[slot]

    if family then
      places[family] = places[family] or {}
      places[family][#places[family] + 1] = slot
    end
  end

  for index, family in ipairs(affixes) do
    local at = places[family] or {}

    signs[index], any = Sign(at[1] or 0), any or at[1] ~= nil

    for place = 2, index < #SIGNS and #at or 0 do
      more[#more + 1] = Sign(index) .. Sign(at[place])
    end
  end

  return any and table.concat(signs) .. table.concat(more) or ""
end

function BN.ReadSpots(affixes, text)
  local spots = {}

  text = tostring(text or "")

  -- the number that a sign stands for
  local function Number(at)
    local sign = match(string.sub(text, at, at), "^[%d%l]$")

    return sign and string.find(SIGNS, sign, 1, true) - 1 or 0
  end

  local function Add(family, slot)
    if family and slot > 0 and slot <= LAST then
      spots[slot] = spots[slot] or family
    end
  end

  for index, family in ipairs(affixes) do
    Add(family, Number(index))
  end

  for at = #affixes + 1, #text - 1, 2 do
    Add(affixes[Number(at)], Number(at + 1))
  end

  return next(spots) and spots or nil
end

-- the same for what you wear right now
function BN.WornSpots()
  local _, spots = BN.WornAffixes()

  return next(spots) and spots or nil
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

    -- your other characters want to know that, too
    local best = {}

    for number, rank in pairs(learned) do
      best[#best + 1] = rank >= TOP and number or nil
    end

    table.sort(best)

    if BN.me then
      BN.me.knows = best[1] and table.concat(best, ",") or nil
    end
  end

  return learned[family]
end

local others                            -- the number of an affix -> the names of your other characters that know it at rank V

function BN.KnownBy(family)
  if not others and BN.db then
    others = {}

    for who, one in pairs(BN.db.characters) do
      for number in string.gmatch(type(one) == "table" and one ~= BN.me and type(one.knows) == "string" and one.knows or "", "%d+") do
        number = tonumber(number)
        others[number] = others[number] or {}
        others[number][#others[number] + 1] = match(who, "^[^-]+") or who
      end
    end

    for _, list in pairs(others) do
      table.sort(list)
    end
  end

  return others and others[family] or {}
end

-- Ebonhold's own popup "Unknown affix", for everything that you pick up. Only the highest rank is worth taking a piece of gear apart for, so it only comes for that one, and for the others not even its sound
-- (Moophisto's wish, December 31, 2026).

local highest, highestFrom = {}, nil    -- the number of an affix -> its highest rank in Ebonhold's list, and the list that this comes from

local function Highest(family)
  local list = _G.ExtractionService.learnedAffixes

  if highestFrom ~= list then
    highest, highestFrom = {}, list

    for _, one in ipairs(type(list) == "table" and list or {}) do
      if type(one) == "table" and one.familyId then
        highest[one.familyId] = math.max(highest[one.familyId] or 0, tonumber(one.rank) or 0)
      end
    end
  end

  return math.min(TOP, highest[family] or TOP)
end

-- is this the line about something that you've picked up, with an affix of a lower rank?
local function Lesser(line)
  local ending = tonumber(match(line, "|Hitem:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)") or 0) or 0
  local affix = ending > 0 and _G.ExtractionService.affixByEnchant[ending]

  return type(affix) == "table" and tonumber(affix.rank) and affix.rank < Highest(affix.familyId) or false
end

BN.Start(function()
  local frame = _G.EbonholdAffixToastFrame
  local before = type(frame) == "table" and frame.GetScript and frame:GetScript("OnEvent")

  if not before then
    return
  end

  frame:SetScript("OnEvent", function(self, event, line, ...)
    if event == "CHAT_MSG_LOOT" and BN.opt.affixpop and type(line) == "string" then
      local ok, lesser = pcall(Lesser, line)

      if ok and lesser then
        return
      end
    end

    return before(self, event, line, ...)
  end)
end)
