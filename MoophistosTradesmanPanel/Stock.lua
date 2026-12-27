-- Everything that the last scan has seen for sale, sorted the way people look for things. The game's own auction house has a drawer for
-- one-handed axes, one for one-handed swords and so on. In here all one-handed weapons are together, and so are the two-handed ones and
-- everything that shoots. Weapons and armor are sorted by the place where they are worn, so it works in every language.

local _, TP = ...

local min = math.min
local format, match = string.format, string.match

-- The kinds: { name, title, icon, parts, gear }. A part has a title, the width of its button, and what belongs to it: numbers of the game's own
-- sorts in the order of GetAuctionItemSubClasses(), or names of places. gear: things that are worn, so their item level matters.
TP.KINDS = {
  { "affixes", "V affixes", "Trade_BlackSmithing", { { "In my build", 76, "BUILD" }, { "Not known yet", 90, "NEW" }, { "For my class", 80, "OWN" }, { "Offensive", 64, 1 },
    { "Defensive", 66, 2 }, { "Resource", 62, 3 }, { "Utility", 48, 4 }, { "Mobility", 58, 5 } } },
  { "one", "One-handed weapons", "INV_Sword_04", { { "Axes", 40, 1 }, { "Maces", 48, 5 }, { "Swords", 52, 8 }, { "Daggers", 56, 13 },
    { "Fist weapons", 84, 11 } }, true },
  { "two", "Two-handed weapons", "INV_Axe_09", { { "Axes", 40, 2 }, { "Maces", 48, 6 }, { "Swords", 52, 9 }, { "Polearms", 62, 7 },
    { "Staves", 48, 10 } }, true },
  { "ranged", "Ranged weapons", "INV_Weapon_Bow_07", { { "Bows", 42, 3 }, { "Crossbows", 70, 15 }, { "Guns", 42, 4 }, { "Thrown", 52, 14 },
    { "Wands", 50, 16 }, { "Ammo", 46, "AMMO" } }, true },
  { "off", "Shields, off-hands", "INV_Shield_04", { { "Shields", 54, "SHIELD" }, { "Off-hands", 64, "HOLDABLE" }, { "Relics", 50, "RELIC" } }, true },
  { "armor", "Armor", "INV_Chest_Plate16", { { "Cloth", 44, 2 }, { "Leather", 54, 3 }, { "Mail", 40, 4 }, { "Plate", 44, 5 } }, true },
  { "jewelry", "Jewelry, cloaks", "INV_Jewelry_Ring_03", { { "Rings", 46, "FINGER" }, { "Necklaces", 70, "NECK" }, { "Trinkets", 58, "TRINKET" },
    { "Cloaks", 50, "CLOAK" } }, true },
  { "tomes", "Echo tomes", "INV_Misc_Book_09", { { "Not known yet", 90, "NEW" } } },
  { "gems", "Gems", "INV_Misc_Gem_Ruby_01", { { "Red", 34, 1 }, { "Orange", 50, 6 }, { "Yellow", 48, 3 }, { "Green", 46, 5 }, { "Blue", 38, 2 },
    { "Purple", 50, 4 }, { "Meta", 40, 7 }, { "Other", 44 } } },
  { "glyphs", "Glyphs", "INV_Inscription_Tradeskill01", { { "For my class", 80, "MINE" } } },
  { "potions", "Potions, food", "INV_Potion_54", { { "Potions", 54, 2 }, { "Elixirs, flasks", 90, 3, 4 }, { "Food", 40, 1 },
    { "Enhancements", 90, 6 }, { "Other", 44 } } },
  { "goods", "Materials", "INV_Fabric_Linen_01", { { "Cloth", 44, 2 }, { "Leather", 54, 3 }, { "Metal", 44, 4 }, { "Herbs", 46, 6 },
    { "Elemental", 66, 1 }, { "Enchanting", 72, 7 }, { "Meat", 40, 5 }, { "Other", 44 } } },
  { "recipes", "Recipes", "INV_Scroll_03", { { "Tailoring", 62, 3 }, { "Leatherworking", 98, 2 }, { "Blacksmithing", 88, 5 },
    { "Engineering", 78, 4 }, { "Alchemy", 58, 7 }, { "Enchanting", 72, 9 }, { "Jewelcrafting", 84, 11 }, { "Cooking", 58, 6 }, { "Other", 44 } } },
  { "bags", "Bags", "INV_Misc_Bag_10", {} },
  { "rest", "Everything else", "INV_Misc_Gear_01", { { "Mounts", 52, 6 }, { "Pets", 38, 3 }, { "Quest items", 74, "QUEST" }, { "Other", 44 } } },
}

-- the places on the body, for armor
TP.SLOTS = { { "Head", 40 }, { "Shoulders", 66 }, { "Chest", 44 }, { "Wrists", 46 }, { "Hands", 46 }, { "Waist", 44 }, { "Legs", 40 }, { "Feet", 38 } }

local WORN = { HEAD = 1, SHOULDER = 2, CHEST = 3, ROBE = 3, WRIST = 4, HAND = 5, WAIST = 6, LEGS = 7, FEET = 8 }
local PLACE_KINDS = { WEAPON = "one", WEAPONMAINHAND = "one", WEAPONOFFHAND = "one", ["2HWEAPON"] = "two", RANGED = "ranged", RANGEDRIGHT = "ranged",
  THROWN = "ranged", AMMO = "ranged", SHIELD = "off", HOLDABLE = "off", RELIC = "off", NECK = "jewelry", FINGER = "jewelry", TRINKET = "jewelry",
  CLOAK = "jewelry" }
local WEAPON, FISHING = 1, 17
local CLASS_KINDS = { [3] = "bags", [4] = "potions", [5] = "glyphs", [6] = "goods", [7] = "ranged", [8] = "bags", [9] = "recipes", [10] = "gems" }

-- What a class can use: weapons by the numbers of their sorts, the heaviest armor, shields, and the number of its relics and glyphs
local ABLE = {
  WARRIOR = { { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 14, 15 }, 5, true, 0, 1 },
  PALADIN = { { 1, 2, 5, 6, 7, 8, 9 }, 5, true, 7, 2 },
  HUNTER = { { 1, 2, 3, 4, 7, 8, 9, 10, 11, 13, 14, 15 }, 4, false, 0, 3 },
  ROGUE = { { 1, 3, 4, 5, 8, 11, 13, 14, 15 }, 3, false, 0, 4 },
  PRIEST = { { 5, 10, 13, 16 }, 2, false, 0, 5 },
  DEATHKNIGHT = { { 1, 2, 5, 6, 7, 8, 9 }, 5, false, 10, 6 },
  SHAMAN = { { 1, 2, 5, 6, 10, 11, 13 }, 4, true, 9, 7 },
  MAGE = { { 8, 10, 13, 16 }, 2, false, 0, 8 },
  WARLOCK = { { 8, 10, 13, 16 }, 2, false, 0, 9 },
  DRUID = { { 5, 6, 7, 10, 11, 13 }, 3, false, 8, 10 },
}

local kinds, classes, sorts = {}, nil, {}
local known = {}                        -- key -> what it is, for everything that the game knows by now

for _, kind in ipairs(TP.KINDS) do
  kinds[kind[1]] = kind
end

-- the place of a name in a list, for example of the game's own name for swords
local function Number(list, name)
  for index, one in ipairs(list) do
    if one == name then
      return index
    end
  end
end

local function Has(list, value)
  for index = 1, #list do
    if list[index] == value then
      return true
    end
  end

  return false
end

-- the part of a kind that has this number or place, 0 when there's none
local function Part(kind, sort, place)
  local other = 0

  for index, part in ipairs(kinds[kind][4]) do
    for at = 3, #part do
      if part[at] == sort or part[at] == place then
        return index
      end
    end

    if not part[3] then
      other = index                     -- the one for all the rest
    end
  end

  return other
end

-- what something is: { key, kind, part, slot, name, quality, level, power: its item level, texture, sort, class }, or nil as long as the game
-- doesn't know it
local function Read(key)
  local link = TP.Link(key)
  local name, _, quality, power, level, class, sort, _, place, texture = GetItemInfo(link)

  if not name then
    return nil
  end

  classes = classes or { GetAuctionItemClasses() }

  local number = Number(classes, class) or 11

  sorts[number] = sorts[number] or { GetAuctionItemSubClasses(number) }

  local item = { key = key, link = link, name = name, quality = quality, level = level or 0, power = power or 0, texture = texture,
    class = number, sort = Number(sorts[number], sort) or 0, place = match(place or "", "^INVTYPE_(.+)$") or "" }

  item.slot = WORN[item.place]

  if TP.Tome(TP.Id(key)) then
    item.kind, item.tome = "tomes", TP.Tome(TP.Id(key))
  elseif number == WEAPON and item.sort == FISHING then
    item.kind = "rest"
  else
    item.kind = item.slot and "armor" or PLACE_KINDS[item.place] or CLASS_KINDS[number] or "rest"
  end

  item.part = Part(item.kind, item.sort, number == 7 and "AMMO" or number == 12 and "QUEST" or item.place)

  return item
end

-- can this character use it? Its level and class say so. Things that everybody can use only need the level.
function TP.CanUse(item)
  local _, class = UnitClass("player")
  local able = ABLE[class]

  if item.kind == "affixes" then
    return TP.AffixSuits(item, class) and TP.KnowsAffix(item.key) ~= true
  elseif item.level > UnitLevel("player") then
    return false
  elseif item.tome then
    return TP.Suits(item.tome, class) and TP.Knows(item.tome.item) ~= true
  elseif not able then
    return true
  elseif item.class == WEAPON and item.kind ~= "rest" then
    return item.sort == 12 or Has(able[1], item.sort)
  elseif item.class == 7 then
    return Has(able[1], 3)              -- arrows and bullets, for those who can shoot
  elseif item.place == "SHIELD" then
    return able[3]
  elseif item.place == "RELIC" then
    return item.sort == able[4]
  elseif item.kind == "armor" then
    return item.sort < 2 or item.sort > 5 or item.sort <= able[2]
  elseif item.kind == "glyphs" then
    return item.sort == able[5]
  end

  return true
end

-- does it belong to a part of its kind? Two parts can't be told by what the thing is, but by who is asking.
local function Belongs(item, kind, part)
  local what = kinds[kind][4][part][3]

  if what == "BUILD" then
    return TP.BuildWants(item.key) ~= nil
  elseif kind == "affixes" and (what == "NEW" or what == "OWN") then
    return TP.AffixSuits(item, TP.me.class) and (what == "OWN" or TP.KnowsAffix(item.key) ~= true)
  elseif kind == "affixes" then
    return item.sort == what
  elseif what == "NEW" then
    return TP.Suits(item.tome, TP.me.class) and TP.Knows(item.tome.item) ~= true
  elseif what == "MINE" then
    return ABLE[TP.me.class] ~= nil and item.sort == ABLE[TP.me.class][5]
  end

  return item.part == part
end

local ORDERS = {
  name = function(item) return item.name end,
  level = function(item) return item.level end,
  power = function(item) return item.power end,
  count = function(item) return item.count end,
  low = function(item) return item.low or 0 end,
  usual = function(item) return item.usual or 0 end,
}

-- An affix as something for the list. What it does is in its tooltip. What it is for you takes the place of a level: first those that your build is missing, then
-- the ones of your build that you know, the others that you could learn, those that you know, and at the end the ones for other classes.
local function Dress(affix)
  local wants, knows = TP.BuildWants(affix.key), TP.KnowsAffix(affix.key)

  affix.kind, affix.texture, affix.quality, affix.power = "affixes", affix.icon, 4, 0
  affix.level = wants == "new" and 0 or wants and 1 or not TP.AffixSuits(affix, TP.me.class) and 4 or knows and 3 or 2
  affix.words = affix.words or TP.AffixWords(affix)
  affix.tip = TP.Colored(affix.name, 4) .. (wants and format("\n%s|r", wants == "new" and "|cffffd100Your build wants it, and you don't know it yet." or "|cff60e070Your build wants it, and you know it.") or "")
    .. "\n" .. affix.words

  return affix
end

-- does something belong on the list?
local function Wanted(item, kind, how)
  return item.kind == kind and (not how.part or Belongs(item, kind, how.part)) and (not how.slot or item.slot == how.slot)
    and (not how.mine or TP.CanUse(item)) and (not how.words or TP.HasWord(item.name, how.words))
end

-- What is for sale of a kind, as far as the last look at it goes. how: { part, slot, mine: only what this character can use, words: in the
-- name, all: affixes that nobody sells as well, sort: one of the names above, down: the biggest first }. Things with different affixes are one and the same here. Also returns how many
-- different things there are of every kind.
function TP.Stock(kind, how)
  local list, counts, turn = {}, {}, {}

  for key, text in pairs(TP.realm.prices) do
    local low, count = match(text, "^(%d+):(%d+):")

    if count and count ~= "0" then
      local base = TP.Base(key)
      local item

      if match(key, "^V") then
        item = Dress(TP.Affix(key))
      else
        known[base] = known[base] or Read(base)
        item = known[base]
      end

      low, count = tonumber(low), tonumber(count)

      if item and item.turn ~= turn then
        item.turn, item.low, item.count = turn, low, count
        counts[item.kind] = (counts[item.kind] or 0) + 1

        if Wanted(item, kind, how) then
          list[#list + 1] = item
        end
      elseif item then
        item.low, item.count = min(item.low, low), item.count + count
      end
    end
  end

  -- somebody looks for an affix by name, or for all that the build wants: those that nobody sells show up, too
  for _, affix in ipairs(kind == "affixes" and (how.all or (how.words or "") ~= "" or how.part and kinds[kind][4][how.part][3] == "BUILD") and TP.Affixes() or {}) do
    if affix.turn ~= turn then
      affix.turn, affix.low, affix.count = turn, nil, 0

      if Wanted(Dress(affix), kind, how) then
        list[#list + 1] = affix
      end
    end
  end

  for _, item in ipairs(list) do
    local price = TP.Price(item.key)

    item.usual = price and price.sure and price.usual or nil

    -- the tooltip shows the stats of the cheapest one
    if item.kind ~= "affixes" then
      item.link, item.chance = TP.FullLink(item.key)
      item.note = item.chance and TP.CHANCE or nil
    end
  end

  local Value, down = ORDERS[how.sort] or ORDERS.name, how.down

  table.sort(list, function(a, b)
    local one, two = Value(a), Value(b)

    if one ~= two then
      if down then
        return one > two
      end

      return one < two
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return list, counts
end

function TP.Kind(name)
  return kinds[name]
end

-- Which item has this name? The game only tells that for some, so everything that was ever seen for sale is asked, too. Returns its key or nil.
local names, namesFrom = {}, nil

function TP.FindKey(name)
  local _, link = GetItemInfo(name)
  local from = TP.realm.scan or true

  if link or TP.realm.wares[name] then
    return link and tostring(TP.Id(TP.Key(link))) or TP.realm.wares[name]
  elseif namesFrom ~= from then
    names, namesFrom = {}, from

    for key in pairs(TP.realm.prices) do
      local plain = tonumber(key) and GetItemInfo(tonumber(key))

      if plain then
        names[string.lower(plain)] = key
      end
    end
  end

  return names[string.lower(name)]
end
