-- Stats: their names on Ebonhold, how much you have of each, and where a text talks about one. And the type of armor that a build wears.

local _, BN = ...
local CreateFrame = MooSize.Frame

local find, floor, format, gmatch, gsub, lower, match = string.find, math.floor, string.format, string.gmatch, string.gsub, string.lower, string.match

local function Rating(index)
  return function() return BN.Number(GetCombatRating(index) or 0) end
end

local function Base(index)
  return function() return BN.Number((select(2, UnitStat("player", index)))) end
end

local function Percent(get)
  return function() return format("%.1f%%", get() or 0) end
end

local function SpellPower()
  local best = 0

  for school = 2, 7 do
    best = math.max(best, GetSpellBonusDamage(school) or 0)
  end

  return best
end

local function SpellCrit()
  local best = 0

  for school = 2, 7 do
    best = math.max(best, GetSpellCritChance(school) or 0)
  end

  return best
end

local function IsCaster()
  return SpellPower() > (UnitAttackPower("player") or 0)
end

-- key, name, how much you have, and the words for it in the texts of items and Echoes. On Ebonhold resilience is Mastery, and defense rating
-- is Versatility.
local LIST = {
  { "str", "Strength", Base(1), { "strength" } },
  { "agi", "Agility", Base(2), { "agility" } },
  { "sta", "Stamina", Base(3), { "stamina" } },
  { "int", "Intellect", Base(4), { "intellect" } },
  { "spi", "Spirit", Base(5), { " spirit" } },
  { "ap", "Attack Power", function()
    local base, plus, minus = UnitAttackPower("player")

    return BN.Number((base or 0) + (plus or 0) + (minus or 0))
  end, { "attack power" } },
  { "sp", "Spell Power", function() return BN.Number(SpellPower()) end, { "spell power", "spell damage" } },
  { "crit", "Crit", Percent(function() return IsCaster() and SpellCrit() or GetCritChance() end), { "critical" } },
  { "haste", "Haste", Percent(function() return GetCombatRatingBonus(IsCaster() and 20 or 18) end), { "haste", "attack speed", "casting speed" } },
  { "hit", "Hit", Percent(function() return GetCombatRatingBonus(IsCaster() and 8 or 6) end), { "hit rating", "chance to hit" } },
  { "exp", "Expertise", function() return BN.Number((GetExpertise())) end, { "expertise" } },
  { "arp", "Armor Penetration", Percent(function() return GetArmorPenetration and GetArmorPenetration() or 0 end), { "armor penetration" } },
  { "mastery", "Mastery", Rating(17), { "mastery", "resilience" } },
  { "vers", "Versatility", Rating(2), { "versatility", "defense rating" } },
  { "spen", "Spell Penetration", function() return BN.Number(GetSpellPenetration and GetSpellPenetration() or 0) end, { "spell penetration" } },
  { "armor", "Armor", function() return BN.Number((select(2, UnitArmor("player")))) end, { " armor", "^armor" } },
  { "dodge", "Dodge", Percent(function() return GetDodgeChance() end), { "dodge" } },
  { "parry", "Parry", Percent(function() return GetParryChance() end), { "parry" } },
  { "block", "Block", Percent(function() return GetBlockChance() end), { "block" } },
  { "mp5", "Mana Regeneration", function() return BN.Number(floor((select(2, GetManaRegen()) or 0) * 5)) end, { "mana per", "mana regen",
    "mana every" } },
}

local byKey = {}

for index, stat in ipairs(LIST) do
  stat.key, stat.name, stat.order = stat[1], stat[2], index
  byKey[stat.key] = stat
end

BN.STATS = LIST

function BN.Stat(key)
  return byKey[key]
end

function BN.StatNow(key)
  local ok, text = pcall(byKey[key][3])

  return ok and text or "?"
end

-- does a text talk about a stat? "armor penetration" isn't about armor
function BN.TalksOf(text, key)
  text = lower(text or "")

  if key == "armor" then
    text = string.gsub(text, "armor penetration", "")
  elseif key == "sta" or key == "spi" then
    text = " " .. text
  end

  for _, word in ipairs(byKey[key][4]) do
    if find(text, word) then
      return true
    end
  end

  return false
end

-- a tooltip that nobody sees, for what the game only tells in a tooltip
local reader
local texts = {}

-- What a tooltip says, line by line, and whether one of them is red, as for something that you can't use. fill(tooltip) puts something into it.
function BN.TipLines(fill)
  if not reader then
    reader = CreateFrame("GameTooltip", "BullNecessitiesReader", nil, "GameTooltipTemplate")
  end

  reader:SetOwner(UIParent, "ANCHOR_NONE")
  reader:ClearLines()
  fill(reader)

  local lines, red = {}, false

  for index = 1, reader:NumLines() do
    for _, side in ipairs({ "Left", "Right" }) do
      local line = _G["BullNecessitiesReaderText" .. side .. index]
      local text = line and (side == "Left" or line:IsShown()) and line:GetText()

      if text and text ~= "" then
        local r, g, b = line:GetTextColor()

        lines[#lines + (side == "Left" and 1 or 0)] = side == "Left" and text or lines[#lines]
        red = red or r > 0.95 and g < 0.2 and b < 0.2
      end
    end
  end

  reader:Hide()

  return lines, red
end

-- Numbers in Ebonhold's texts

-- Where a number depends on you Ebonhold's texts only have the sum: "@flat24@" is 24 for each one that you have, "@sp0.1+ap0.05@" a tenth of your spell power and a twentieth of your attack power, "@base15+sp0.04@"
-- never less than 15, "@armor0.05LOWERintellect1.5@" the smaller one of the two, and "@ppm3@" only says how often it happens. Its own windows work that out. The game's tooltips show it as it is.
local function Fighting(which)
  local base, more, less = UnitAttackPower("player")

  if which == "power" then
    return base + more + less
  end

  -- the average of a hit: main hand, off hand, or ranged
  local low, high, lowOff, highOff = UnitDamage("player")

  if which == "off" then
    low, high = lowOff, highOff
  elseif which == "ranged" then
    low, high = select(2, UnitRangedDamage("player"))
  end

  return ((low or 0) + (high or 0)) / 2
end

local function Attribute(index)
  return function() return (select(2, UnitStat("player", index))) end
end

local SOURCES = {
  sp = function() return GetSpellBonusDamage(2) end,
  ap = function() return Fighting("power") end,
  str = Attribute(1), agi = Attribute(2), stamina = Attribute(3), int = Attribute(4), spi = Attribute(5),
  armor = function() return (select(2, UnitArmor("player"))) end,
  lvl = function() return UnitLevel("player") end,
  critrating = function() return math.max(GetCombatRating(9) or 0, GetCombatRating(10) or 0, GetCombatRating(11) or 0) end,
  wep = function() return Fighting("main") end,
  owep = function() return Fighting("off") end,
  rwep = function() return Fighting("ranged") end,
}
local ALSO = { strength = "str", agility = "agi", stam = "stamina", intellect = "int", spirit = "spi", spellpower = "sp", attackpower = "ap", level = "lvl", crit = "critrating" }
local FORMULA = "@([%a%d%.%+ ]-)@"
local NUMBER = "|cff7df08a"
local WHOLE = 10                        -- from here on nobody needs what comes after the point

-- one part of a sum, for so many of it. nil when nobody knows what it means.
local function Part(word, much, count)
  word, much = ALSO[word] or word, tonumber(much)

  if not much then
    return nil
  elseif word == "flat" then
    return much * count
  elseif not SOURCES[word] then
    return nil
  end

  local yours = SOURCES[word]() or 0

  if match(word, "wep$") then
    return floor(yours * much / 100 * count + 0.5)
  elseif word == "critrating" then
    -- only whole steps count: 0.0066 is one for every 150
    local step = much > 0 and floor(1 / much / 5 + 0.5) * 5 or 0

    return step > 0 and floor(yours / step) * count or 0
  end

  return yours * much * count
end

local function Sum(formula, count)
  local sum, least = 0, nil

  for part in gmatch(gsub(lower(formula), "%s", ""), "[^+]+") do
    local word, much = match(part, "^(%a+)([%d%.]+)$")
    local one, first, other, second = match(part, "^(%a+)([%d%.]+)lower(%a+)([%d%.]+)$")
    local this

    if word == "base" then
      this, least = 0, math.max(least or 0, tonumber(much) or 0)
    elseif word then
      this = Part(word, much, count)
    elseif one then
      local a, b = Part(one, first, count), Part(other, second, count)

      this = a and b and math.min(a, b)
    else
      this = tonumber(part)
    end

    if not this then
      return nil
    end

    sum = sum + this
  end

  return least and math.max(least, sum) or sum
end

local function Shown(sum)
  return sum >= WHOLE and tostring(floor(sum)) or (gsub(gsub(format("%.2f", sum), "0+$", ""), "%.$", ""))
end

-- A text with its numbers, for so many of it that you have. plain: without a color
function BN.Numbers(text, count, plain)
  if type(text) ~= "string" or not find(text, "@", 1, true) then
    return text
  end

  local gone = false

  text = gsub(text, FORMULA, function(formula)
    if match(lower(formula), "^%s*ppm") then
      gone = true
      return ""
    end

    local sum = Sum(formula, count or 1)

    return sum and (plain and Shown(sum) or NUMBER .. Shown(sum) .. "|r") or nil
  end)

  -- "a chance @ppm3@ to" would have two blanks now
  return gone and gsub(gsub(text, "  +", " "), " ([,%.;:])", "%1") .. "" or text
end

local function Raw(id)
  if not texts[id] then
    local all = table.concat(BN.TipLines(function(tip) tip:SetHyperlink("spell:" .. id) end), " ", 2)

    -- the game may not know the text yet
    if all == "" then
      return all
    end

    texts[id] = all
  end

  return texts[id]
end

-- what a spell does, in the game's own words. count: for so many of it
function BN.SpellText(id, count)
  return BN.Numbers(Raw(id), count, true)
end

-- What all that you have of it come to together: "96%", "120 and 30", or nil when it's the same as for one
function BN.Together(id, count)
  local list, more = {}, false

  for formula, percent in gmatch(Raw(id), FORMULA .. "(%%?)") do
    local one, all = Sum(formula, 1), Sum(formula, count)

    if one and all then
      list[#list + 1], more = Shown(all) .. percent, more or all ~= one
    end
  end

  return more and table.concat(list, BN.Tongue(" and ")) or nil
end

-- The same in a tooltip that the game has filled
function BN.TipNumbers(tooltip)
  local name, changed = tooltip:GetName(), false

  for index = 2, name and tooltip:NumLines() or 0 do
    local line = _G[name .. "TextLeft" .. index]
    local text = line and line:GetText()
    local now = text and BN.Numbers(text)

    if now ~= text then
      line:SetText(now)
      changed = true
    end
  end

  if changed then
    tooltip:Show()
  end
end

-- Armor: key, name, and its place in the game's own list, which is in the game's language
local ARMORS = { { "cloth", "Cloth", 2 }, { "leather", "Leather", 3 }, { "mail", "Mail", 4 }, { "plate", "Plate", 5 } }
local ARMOR = 2                         -- armor among the game's kinds of items
local PIECES = { { 1, "Head" }, { 3, "Shoulders" }, { 5, "Chest" }, { 9, "Wrists" }, { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" } }
local sorts

BN.ARMORS = ARMORS

function BN.Armor(key)
  for _, one in ipairs(ARMORS) do
    if one[1] == key then
      return one
    end
  end
end

-- is a type of armor at least as heavy as another one? At level 40 warriors go from mail to plate, and hunters from leather to mail.
function BN.Heavier(key, other)
  local at = {}

  for index, one in ipairs(ARMORS) do
    at[one[1]] = index
  end

  return (at[key] or 0) >= (at[other] or 0)
end

-- which type an item is, or nil. Cloaks are cloth for everybody, so they don't count.
function BN.ArmorOf(link)
  local sort, _, place = select(7, GetItemInfo(link))

  if not sort or place == "INVTYPE_CLOAK" then
    return nil
  end

  sorts = sorts and sorts[1] and sorts or { GetAuctionItemSubClasses(ARMOR) }

  for _, one in ipairs(ARMORS) do
    if sorts[one[3]] == sort then
      return one[1]
    end
  end
end

-- What you wear of a type: how many of the eight pieces, and the names of the others. Without a type: the one that you wear most.
function BN.WornArmor(key)
  local counts, others = {}, {}

  for _, piece in ipairs(PIECES) do
    local link = GetInventoryItemLink("player", piece[1])
    local type = link and BN.ArmorOf(link)

    if type then
      counts[type] = (counts[type] or 0) + 1
    end

    if type ~= key then
      others[#others + 1] = piece[2]
    end
  end

  if key then
    return counts[key] or 0, others
  end

  for _, one in ipairs(ARMORS) do
    if (counts[one[1]] or 0) > (counts[key or ""] or 0) then
      key = one[1]
    end
  end

  return key
end

-- Tooltips

local SIGN = "|T" .. BN.ART .. "Icon:14|t "     -- so that the eye finds this addon's line
local PLACES = { "1st", "2nd", "3rd", "4th", "5th" }
local EACH = 3                          -- so many stats in one line
local NEARLY = 4                        -- a difference of fewer percent isn't one
local FAR = 12                          -- more units than this between two lines, and the lower one is lost
local moved = {}                        -- line -> where the game had it

-- Ebonhold's own addon cuts the mark out of the tooltip of Torment gear ("@Torment X@") and leaves an empty line where it was. Next to an empty line the game doesn't know where to
-- put the next one, so everything after it ends up somewhere else on the screen, next to the box. With a blank in it the line has a place again. Returns whether there was one.
local function Mend(tooltip)
  local name, mended = tooltip:GetName(), false

  for index = 2, name and tooltip:NumLines() or 0 do
    local line = _G[name .. "TextLeft" .. index]

    if line and (line:GetText() or "") == "" then
      line:SetText(" ")
      line:Show()
      mended = true
    end
  end

  return mended
end

-- Is a line lost after all? Then it goes below the one before it, until the tooltip shows something else.
local function Gather(tooltip)
  local name, low, above = tooltip:GetName(), nil, nil

  for index = 1, tooltip:NumLines() do
    local line = _G[name .. "TextLeft" .. index]
    local top = line and line:GetTop()

    if above and top and math.abs(low - top) > FAR then
      moved[line] = moved[line] or { line:GetPoint(1) }
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -2)
    end

    if line and line:GetBottom() then
      above, low = line, line:GetBottom()
    end
  end
end

local function Scatter()
  for line, at in pairs(moved) do
    line:ClearAllPoints()
    line:SetPoint(unpack(at))
    moved[line] = nil
  end
end

-- What an item has of what your build wants, the most important first, and whether it's another type of armor. Returns whether there was something to say.
local function Tell(tooltip)
  local build, lines = BN.Build and BN.opt and BN.opt.tips ~= false and BN.Build(), tooltip:NumLines()

  if not build or #build.stats == 0 and not build.armor then
    return
  end

  local _, link = tooltip:GetItem()

  if not link or not IsEquippableItem(link) then
    return
  end

  local found, name, has = {}, tooltip:GetName(), BN.Gear.Has(link)

  for place = 1, math.min(5, #build.stats) do
    local key = build.stats[place]
    local words = byKey[key] and format("%s (%s)", BN.Tongue(byKey[key].name), BN.Tongue(PLACES[place]))

    if has[key] and words then
      found[#found + 1] = words
    end

    for index = 2, has[key] and 0 or lines do
      local line = _G[name .. "TextLeft" .. index]
      local text = line and line:GetText()

      if words and text and find(text, "%d") and BN.TalksOf(text, key) then
        found[#found + 1] = words
        break
      end
    end
  end

  local type = build.armor and BN.ArmorOf(link)

  if type == build.armor and type then
    table.insert(found, 1, BN.Tongue(BN.Armor(type)[2]))
  end

  for index = 1, #found, EACH do
    tooltip:AddDoubleLine(index == 1 and SIGN .. BN.Tongue("Your build wants") or " ", table.concat(found, ", ", index, math.min(#found, index + EACH - 1)), 1, 0.82, 0.4, 0.45, 0.95, 0.55)
  end

  if not found[1] and #build.stats > 0 and next(has) then
    tooltip:AddDoubleLine(SIGN .. BN.Tongue("Your build wants"), BN.Tongue("none of its stats"), 1, 0.82, 0.4, 0.7, 0.65, 0.72)
  end

  local more, sockets, mine = BN.Gear.Compare(link, build)

  if more then
    local words = more >= NEARLY and BN.Speak("%d%% better", more) or more <= -NEARLY and BN.Speak("%d%% worse", -more) or BN.Tongue("about the same")

    if sockets > 0 or mine > 0 then
      words = BN.Speak("%s, %s against %d in yours", words, BN.Tongue(BN.Plural(sockets, "socket")), mine)
    end

    tooltip:AddDoubleLine(SIGN .. BN.Tongue("Against what you wear"), words, 1, 0.82, 0.4, more >= NEARLY and 0.45 or 0.7, more >= NEARLY and 0.95 or 0.65, more >= NEARLY and 0.55 or 0.72)
  end

  if type and type ~= build.armor then
    tooltip:AddDoubleLine(SIGN .. BN.Tongue("Your build wears"), BN.Speak("%s, not %s", BN.Tongue(BN.Armor(build.armor)[2]), BN.Tongue(BN.Armor(type)[2])), 1, 0.82, 0.4, 1, 0.6, 0.3)
  end

  return tooltip:NumLines() > lines
end

local function OnItem(tooltip)
  local mended, told = Mend(tooltip), Tell(tooltip)

  -- the box grows with its lines
  if mended or told then
    tooltip:Show()
  end
end

-- Right now, and not when everything is ready: then this comes before what other addons have to say about an item, and right after what the game says.
local after = CreateFrame("Frame")

after:Hide()

for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
  tooltip:HookScript("OnTooltipSetSpell", function(self) BN.Safe(BN.TipNumbers, self) end)
  tooltip:HookScript("OnTooltipSetItem", function(self)
    BN.Safe(BN.TipNumbers, self)
    BN.Safe(OnItem, self)
    after:Show()
  end)
  tooltip:HookScript("OnTooltipCleared", Scatter)
end

-- a moment later, when the game knows where everything is
after:SetScript("OnUpdate", function(self)
  self:Hide()

  for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
    if tooltip:IsShown() then
      BN.Safe(Gather, tooltip)
    end
  end
end)
