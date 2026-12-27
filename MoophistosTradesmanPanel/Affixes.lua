-- Affixes. On Ebonhold most worn things have one, and it stands at the end of their names: "Bracers of Sizzling Heat of Stalwart V". There
-- are five ranks. What people want is rank V, because the anvil can take it out of a thing, and then it can go onto better ones. So a V has
-- a price of its own, whatever it is on. Ranks I to IV don't matter to anybody, and neither do the game's own endings like "of the Bear": a
-- thing with one of those is just that thing.
--
-- A thing with a V is worth what its V is worth. From item level 200 on it can be good enough to be worth more by itself, so then the
-- higher one of the two counts.

local _, TP = ...

local format, gsub, match = string.format, string.gsub, string.match

local TOP = 5                           -- the rank that counts
local FIRST = 10000                     -- affixes have numbers from here up. Smaller ones are the game's own endings.
local STRONG = 200                      -- the item level from which on a thing itself can be worth more than the V on it
local ROMAN = { I = 1, II = 2, III = 3, IV = 4, V = 5 }
local CLASSES = { { "WARRIOR", 1, "Warrior" }, { "PALADIN", 2, "Paladin" }, { "HUNTER", 4, "Hunter" }, { "ROGUE", 8, "Rogue" },
  { "PRIEST", 16, "Priest" }, { "DEATHKNIGHT", 32, "DK" }, { "SHAMAN", 64, "Shaman" }, { "MAGE", 128, "Mage" }, { "WARLOCK", 256, "Warlock" },
  { "DRUID", 1024, "Druid" } }

local read = {}                         -- number of an affix -> its key if it's a V, false if it's a lower rank
local all, byKey                        -- every V that there is
local known, knownFrom                  -- which of them this character has learned, and the list that says so

-- Ebonhold's own list of them, or nil
local function Data()
  local data = type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.AffixDatabase

  return type(data) == "table" and type(data.families) == "table" and type(data.byEnchant) == "table" and data or nil
end

-- The key for the price of an affix: "V44". nil for the lower ranks. Without Ebonhold's own addon the rank comes from the name in the link.
function TP.ReadAffix(number, link)
  if not number or number < FIRST then
    return nil
  elseif read[number] == nil then
    local data = Data()
    local one = data and data.byEnchant[number]
    local rank, family = type(one) == "table" and one.rank, type(one) == "table" and one.familyId

    if not rank then
      local name, roman = match(link or "", ".+ of (.-) ([IV]+)%]|h")

      rank, family = ROMAN[roman or ""], name
    end

    if not rank then
      return nil                        -- a link without a name says nothing
    end

    read[number] = rank == TOP and "V" .. tostring(family) or false
  end

  return read[number] or nil
end

-- is it the number of one of Ebonhold's affixes, and not of an ending that the game gives by chance?
function TP.IsAffix(number)
  return number >= FIRST
end

-- is the number of an ending one that doesn't matter?
function TP.LowAffix(number, link)
  return number ~= nil and not TP.ReadAffix(number, link)
end

-- the key for the price of the V on a thing, or nil when there's none on it
function TP.AffixKey(key)
  if type(key) ~= "string" then
    return nil
  elseif match(key, "^V") then
    return key
  end

  return TP.ReadAffix(tonumber(match(key, ":(%d+)$")))
end

-- the same thing without its affix: "9010:10444" is "9010"
function TP.Base(key)
  return match(key, "^(%d+):") or key
end

-- the name of a thing without its affix
function TP.BareName(key, name)
  local base = tonumber(TP.Base(key))

  return base and GetItemInfo(base) or name
end

-- Its name for a list, in color. What counts on a thing with a V is the V, so that comes first. The lower ranks aren't worth a word.
function TP.ListName(key, name, quality)
  local top = TP.Affix(key)

  return (top and TP.AffixName(top) .. "  " or "") .. TP.Colored(TP.BareName(key, name), quality)
end

-- can the thing itself be worth more than the V on it?
function TP.IsStrong(key)
  return (select(4, GetItemInfo(TP.Link(key))) or 0) >= STRONG
end

-- "Increases your total Strength by 10% (Does not stack)"
local function Plain(text)
  text = gsub(gsub(tostring(text or ""), "@value@(.-)@value@", "%1"), " ?@range@.-@range@", "")

  return strtrim((gsub(text, "|", "")))
end

-- All of them: { key, family: its number, name: "Stalwart V", icon, what: what it does, sort: 1 offensive, 2 defensive, 3 resource, 4 utility,
-- 5 mobility, classes, out: what the anvil wants for taking it out of a thing, on: and for putting it onto one }, sorted by name
function TP.Affixes()
  local data = Data()

  if all and all.source == data or not data then
    return all or {}
  end

  all, byKey = { source = data }, {}

  for family, one in pairs(data.families) do
    local top = type(one) == "table" and type(one.ranks) == "table" and one.ranks[TOP]

    if type(top) == "table" then
      local affix = { key = "V" .. tostring(family), family = family, name = tostring(one.name) .. " V", icon = one.icon,
        what = Plain(top.text), sort = tonumber(one.category) or 0, classes = tonumber(one.classMask) or 0, out = tonumber(top.extractCost),
        on = tonumber(top.applyCost) }

      byKey[affix.key] = affix
      all[#all + 1] = affix
    end
  end

  table.sort(all, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return all
end

-- the V on a thing, or the one with this key
function TP.Affix(key)
  key = TP.AffixKey(key)

  if not key then
    return nil
  end

  TP.Affixes()

  -- without the list there's only its name
  return byKey and byKey[key] or { key = key, name = match(key, "^V(.*)$") .. " V", what = "", sort = 0, classes = 0 }
end

-- has this character learned it already? Then the anvil won't take it out again. nil when that can't be told
function TP.KnowsAffix(key)
  local service = _G.ExtractionService
  local list = type(service) == "table" and service.learnedAffixes

  if type(list) ~= "table" or #list == 0 then
    return nil
  elseif knownFrom ~= list then
    known, knownFrom = {}, list

    for _, one in ipairs(list) do
      if type(one) == "table" and one.learned and one.rank == TOP then
        known["V" .. tostring(one.familyId)] = true
      end
    end
  end

  return known[key] or false
end

-- Your build. Bull Necessities by Moophisto knows which affixes it wants: that's the one that you follow there.
local ASK = 1                           -- seconds between two times that it's asked
local build = { at = -ASK, list = {}, has = {} }
local buildSign = "nil"                 -- which one it was the last time

local function Build()
  if GetTime() - build.at >= ASK then
    local suite, families, name = _G.BullNecessities, nil, nil

    if type(suite) == "table" and type(suite.BuildAffixes) == "function" then
      families, name = TP.Call(suite.BuildAffixes)
    end

    build = { at = GetTime(), name = type(families) == "table" and tostring(name or "") or nil, list = {}, has = {} }
    TP.Affixes()

    for _, family in ipairs(build.name and families or {}) do
      local affix = byKey and byKey["V" .. tostring(family)]

      if affix and not build.has[affix.key] then
        build.has[affix.key], build.list[#build.list + 1] = true, affix
      end
    end

    -- another build, or another list in it: what's sorted by it gets made anew
    local sign = tostring(build.name)

    for _, affix in ipairs(build.list) do
      sign = sign .. " " .. affix.key
    end

    if sign ~= buildSign then
      buildSign = sign
      TP.Turn()
    end
  end

  return build
end

-- Does your build want the V on this? "new": yes, and you don't know it yet. "known": yes, and you know it already. nil: no, or there's no build.
function TP.BuildWants(key)
  local affix = TP.AffixKey(key)

  return affix and Build().has[affix] and (TP.KnowsAffix(affix) and "known" or "new") or nil
end

-- the name of your build, how many of its affixes you know, and how many it has. Without a build that has some: nil, and whether there's an addon for builds
function TP.BuildAffixes()
  local one, known = Build(), 0

  for _, affix in ipairs(one.list) do
    known = known + (TP.KnowsAffix(affix.key) and 1 or 0)
  end

  if not one.list[1] then
    return nil, type(_G.BullNecessities) == "table"
  end

  return one.name, known, #one.list
end

-- The name of a V in color. What your build wants stands out: golden with a "!" as long as you don't know it, and green with a tick when you do.
function TP.AffixName(affix)
  local wants = TP.BuildWants(affix.key)

  return wants == "new" and "|TInterface\\GossipFrame\\AvailableQuestIcon:13|t|cffffd100" .. affix.name .. "|r"
    or wants == "known" and "|TInterface\\RaidFrame\\ReadyCheck-Ready:13|t|cff60e070" .. affix.name .. "|r" or "|cffc27bff" .. affix.name .. "|r"
end

-- the color of each kind, the same as in Bull Necessities by Moophisto: offensive, defensive, resource, utility, mobility
TP.SORT_COLORS = { { 1, 0.4, 0.5 }, { 0.455, 0.706, 1 }, { 0.31, 0.84, 0.784 }, { 0.81, 0.61, 1 }, { 0.953, 0.69, 0.878 } }

-- Most of them are only for one class. The name of that class, or nil when it's for everybody. many: "Druids", with an S.
function TP.AffixClass(affix, many)
  local names = {}

  for _, one in ipairs(affix.classes > 0 and CLASSES or {}) do
    if bit.band(affix.classes, one[2]) > 0 then
      names[#names + 1] = one[3] .. (many and "s" or "")
    end
  end

  return names[1] and table.concat(names, ", ") or nil
end

function TP.AffixSuits(affix, class)
  for _, one in ipairs(affix.classes > 0 and CLASSES or {}) do
    if one[1] == class then
      return bit.band(affix.classes, one[2]) > 0
    end
  end

  return true
end

-- The V affixes that are for sale, as far as the last look goes: how many there are, how many of those this character can still learn, and what
-- the cheapest one of these costs, and what the anvil wants for it. The second one is nil when the game hasn't said yet which ones it knows. Then the same three
-- for those that your build is missing.
function TP.AffixNews()
  local all, new, low, anvil = 0, nil, nil, nil
  local mine, least, work = 0, nil, nil

  for _, affix in ipairs(TP.Affixes()) do
    local price = TP.Price(affix.key)
    local knows = TP.KnowsAffix(affix.key)

    if knows ~= nil then
      new = new or 0
    end

    if price and price.count > 0 then
      all = all + 1

      if knows == false and TP.AffixSuits(affix, TP.me.class) then
        new = new + 1

        if not low or price.low < low then
          low, anvil = price.low, affix.out and affix.out + (affix.on or 0) or nil
        end

        if TP.BuildWants(affix.key) then
          mine = mine + 1

          if not least or price.low < least then
            least, work = price.low, affix.out and affix.out + (affix.on or 0) or nil
          end
        end
      end
    end
  end

  return all, new, low, anvil, mine, least, work
end

-- what it does, who can use it, and what the anvil wants
function TP.AffixWords(affix)
  local class = TP.AffixClass(affix)

  return format("%s%s%s", affix.what, class and format("\n\nOnly for this class: %s.", class) or "", affix.out
    and format("\n\nThe anvil takes %s to get it out of a thing, and %s to put it onto one.", TP.Coins(affix.out), TP.Coins(affix.on or 0)) or "")
end

-- Everything that competes with a thing of yours, so what its price depends on: done(rows, why, basis). basis: the key that the price comes
-- from, the one of the thing or the one of its V.
function TP.Market(key, done, slow)
  local id, affix = tostring(TP.Id(key)), TP.Affix(key)
  local name = GetItemInfo(TP.Id(key)) or "?"

  if not affix then
    return TP.FindAuctions(name, key, function(rows, why) done(rows, why, key) end, nil, slow)
  end

  return TP.FindAuctions(affix.name, affix.key, function(rows, why)
    if why or not TP.IsStrong(key) then
      return done(rows, why, affix.key)
    end

    TP.FindAuctions(name, id, function(plain, problem)
      local first, second = TP.Advice(rows, affix.key), not problem and TP.Advice(plain, id) or nil

      if second and (not first or second > first) then
        done(plain, nil, id)
      else
        done(rows, nil, affix.key)
      end
    end, nil, slow)
  end, nil, slow)
end
