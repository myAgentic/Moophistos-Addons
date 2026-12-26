-- What a thing gives to whoever wears it, in a few words: "+34 Stamina, +14 Crit rating, 1 socket". The game only tells that in a tooltip, so a
-- hidden one is read. Many things get their ending by chance, "of the Eagle" or "of the Bear", and then all of their stats are in it. Two of
-- them only have their name and their armor in common, so the ending of the cheapest one is kept, for the tooltips of the lists.

local _, TP = ...

local gsub, match = string.gsub, string.match
local format = string.format

local MANY = 400                        -- so many things are remembered

-- The game has a sentence and a short word for each stat: ITEM_MOD_CRIT_RATING is "Improves critical strike rating by %d.", and
-- ITEM_MOD_CRIT_RATING_SHORT is "Critical Strike Rating".
local STATS = { "STRENGTH", "AGILITY", "STAMINA", "INTELLECT", "SPIRIT", "HEALTH", "MANA", "CRIT_RATING", "CRIT_MELEE_RATING", "CRIT_RANGED_RATING",
  "CRIT_SPELL_RATING", "HASTE_RATING", "HASTE_MELEE_RATING", "HASTE_RANGED_RATING", "HASTE_SPELL_RATING", "HIT_RATING", "HIT_MELEE_RATING",
  "HIT_RANGED_RATING", "HIT_SPELL_RATING", "EXPERTISE_RATING", "ARMOR_PENETRATION_RATING", "ATTACK_POWER", "RANGED_ATTACK_POWER",
  "FERAL_ATTACK_POWER", "SPELL_POWER", "SPELL_DAMAGE_DONE", "SPELL_HEALING_DONE", "SPELL_PENETRATION", "MANA_REGENERATION",
  "HEALTH_REGENERATION", "DEFENSE_SKILL_RATING", "DODGE_RATING", "PARRY_RATING", "BLOCK_RATING", "BLOCK_VALUE", "RESILIENCE_RATING" }

-- On Ebonhold two ratings have other names.
local OWN = { RESILIENCE_RATING = "Mastery", DEFENSE_SKILL_RATING = "Versatility" }

local SOCKETS = { "RED", "YELLOW", "BLUE", "META", "NO_COLOR" }

local sentences, names                  -- pattern -> words, and the game's word -> ours
local known, count = {}, 0

-- a text of the game as a pattern: what stands for a number in it is caught
local function Pattern(text)
  text = gsub(gsub(tostring(text or "%d"), "%%c", ""), "%%%.?%d*[df]", "\1")
  text = gsub(text, "([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1")

  return "^%+?" .. gsub(text, "\1", "([%%d%%.,]+)") .. "$"
end

-- the game's word, a bit shorter
local function Word(short)
  short = gsub(gsub(gsub(short, "Critical Strike", "Crit"), "Mana Regeneration", "mana per 5 sec"), "Health Regeneration", "health per 5 sec")

  return (gsub(short, " Rating", " rating"))
end

local function Prepare()
  sentences, names = {}, {}

  for _, stat in ipairs(STATS) do
    local text, short = _G["ITEM_MOD_" .. stat], _G["ITEM_MOD_" .. stat .. "_SHORT"]

    if text and short then
      local word = type(_G.ProjectEbonhold) == "table" and OWN[stat] or Word(short)

      sentences[#sentences + 1] = { Pattern(text), word }
      names[short] = word
    end
  end
end

-- "1,240" is 1240
local function Number(text)
  return tonumber((gsub(text or "", ",", "")))
end

-- What a line of a tooltip says: a number and the stat, or nil
local function Stat(text)
  local sum, short = match(text, "^%+([%d,]+) (.+)$")

  if sum then
    return Number(sum), names[short] or Word(short)
  end

  for _, one in ipairs(sentences) do
    sum = match(text, one[1])

    if sum then
      return Number(sum), one[2]
    end
  end
end

-- { stats, sockets, armor, ... } out of the lines of a tooltip, as one text
local function Read(lines)
  local stats, order, list = {}, {}, {}
  local sockets, armor, block, speed, effect = 0, nil, nil, nil, false
  local worn = _G.ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:"

  for index = 2, #lines do
    local text = strtrim((gsub(gsub(lines[index], "|c%x%x%x%x%x%x%x%x", ""), "|r", "")))
    local own = string.sub(text, 1, #worn) == worn
    local sum, word = Stat(own and strtrim(string.sub(text, #worn + 1)) or text)

    if sum then
      order[#order + 1] = not stats[word] and word or nil
      stats[word] = (stats[word] or 0) + sum
    elseif own or match(text, "^" .. (_G.ITEM_SPELL_TRIGGER_ONUSE or "Use:")) or match(text, "^" .. (_G.ITEM_SPELL_TRIGGER_ONPROC or "Chance on hit:")) then
      effect = true
    else
      armor = armor or match(text, Pattern(_G.ARMOR_TEMPLATE))
      block = block or match(text, Pattern(_G.SHIELD_BLOCK_TEMPLATE))
      speed = speed or match(text, Pattern(_G.DPS_TEMPLATE))

      for _, color in ipairs(SOCKETS) do
        sockets = sockets + (text == _G["EMPTY_SOCKET_" .. color] and 1 or 0)
      end
    end
  end

  if speed then
    list[1] = speed .. " dps"
  end

  for _, word in ipairs(order) do
    list[#list + 1] = format("+%s %s", TP.Number(stats[word]), word)
  end

  if sockets > 0 then
    list[#list + 1] = TP.Plural(sockets, "socket")
  end

  if effect then
    list[#list + 1] = "a special effect"
  end

  for _, one in ipairs({ { armor, "Armor" }, { block, "Block" } }) do
    if one[1] then
      list[#list + 1] = format("%s %s", TP.Number(Number(one[1]) or 0), one[2])
    end
  end

  return table.concat(list, ", ")
end

-- the stats of a link, or nil as long as the game doesn't know the thing
function TP.Stats(link)
  local item = match(link or "", "item:[%-%d:]+")

  if not item then
    return nil
  elseif known[item] then
    return known[item]
  elseif not GetItemInfo(item) then
    return nil
  end

  if not sentences then
    Prepare()
  end

  local lines = TP.ReadTip(item)

  if #lines < 2 then
    return nil
  elseif count >= MANY then
    known, count = {}, 0
  end

  known[item], count = Read(lines), count + 1

  return known[item]
end

-- is it something to wear or to fight with?
function TP.IsGear(link)
  local place = select(9, GetItemInfo(link)) or ""

  return place ~= "" and place ~= "INVTYPE_BAG" and place ~= "INVTYPE_AMMO" and place ~= "INVTYPE_BODY" and place ~= "INVTYPE_TABARD"
    and place ~= "INVTYPE_QUIVER"
end

-- The endings that the game gives by chance

TP.CHANCE = "That's the cheapest one right now. Its ending comes by chance, so others can have different stats. A click shows all of them."
TP.ANYSTATS = "Its stats come by chance. A click shows what each one that's for sale has."

-- The ending in a link: "-39:1234", its number and how strong it is. nil when there's none, or one of Ebonhold's affixes.
function TP.Ending(link)
  local ending, power = match(link or "", "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+):(%-?%d+)")

  ending = tonumber(ending)

  return ending and ending ~= 0 and not TP.IsAffix(ending) and ending .. ":" .. power or nil
end

-- the ending of the cheapest one that's for sale
function TP.KeepLook(key, link)
  TP.realm.looks[TP.Base(key)] = TP.Ending(link) or TP.realm.looks[TP.Base(key)]
end

-- The link of a thing for its tooltip: with the ending of the cheapest one, or it would only show its armor. The second return is true then.
function TP.FullLink(key)
  local ending = TP.realm.looks[TP.Base(key)]

  if ending and TP.Base(key) == key then
    return format("item:%d:0:0:0:0:0:%s:80", TP.Id(key), ending), true
  end

  return TP.Link(key), false
end
