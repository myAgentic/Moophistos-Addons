-- What your figure looks like, and what you have to put on. Every character has a figure of its own, and at first that's one of its race, in the color of its class. The clothes belong to all of your
-- characters. They cost cowpies of the Cowsino, and there's nothing in it for anybody but the looks.
--
-- For others all of it fits into nineteen letters, one for each choice. They go around on the floor and at the poker table.

local _, BN = ...

local Casino, Dolls = BN.Casino, BN.Dolls
local byte, char, floor, gsub, sub = string.byte, string.char, math.floor, string.gsub, string.sub

local ABC = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
-- in this order, and new ones only at the end
local PARTS = { "race", "skin", "hair", "tone", "beard", "hat", "face", "top", "topcolor", "legs", "legscolor", "back", "backcolor", "hand", "handcolor", "neck", "neckcolor", "pet", "aura" }
local RACES = { Human = 1, Orc = 2, Tauren = 3, Dwarf = 5, NightElf = 6, Gnome = 7, Draenei = 8, Scourge = 9, Troll = 10, BloodElf = 11 }
-- the numbers of the cloths that come closest to the colors of the classes
local CLOTH = { WARRIOR = 12, PALADIN = 11, HUNTER = 7, ROGUE = 6, PRIEST = 1, DEATHKNIGHT = 4, SHAMAN = 9, MAGE = 8, WARLOCK = 10, DRUID = 5 }
local GRAY, LONG = 2, 4

local Wardrobe = {}

BN.Wardrobe = Wardrobe

Wardrobe.PARTS = PARTS

-- how many there are to choose from
local function Most(part, look)
  if part == "race" then
    return #Dolls.RACES
  elseif part == "skin" then
    return #Dolls.RACES[look.race].colors
  elseif part == "hair" then
    return #Dolls.HAIRS
  elseif part == "tone" then
    return #Dolls.TONES
  elseif part == "beard" then
    return #Dolls.BEARDS
  elseif Dolls.WARDROBE[part] then
    return #Dolls.WARDROBE[part]
  end

  return #Dolls.CLOTHS
end

-- the letters of it
function Wardrobe.Write(look)
  local text = ""

  for _, part in ipairs(PARTS) do
    local number = look[part] or 0

    text = text .. sub(ABC, number + 1, number + 1)
  end

  return text
end

-- And back. What this version doesn't know stays off. nil when that isn't one.
function Wardrobe.Read(text)
  if type(text) ~= "string" or #text < 2 or string.find(text, "[^%w]") then
    return nil
  end

  local look = {}

  for index, part in ipairs(PARTS) do
    local letter = byte(text, index)
    local number = not letter and 0 or letter < 58 and letter - 48 or letter < 91 and letter - 55 or letter - 61

    if part == "race" then
      if not Dolls.RACES[number] then
        return nil
      end
    elseif number > Most(part, look) then
      number = 0
    end

    look[part] = number
  end

  return look
end

-- a number out of a name, always the same one
local function Sum(name)
  local sum = 7

  for index = 1, #name do
    sum = (sum * 31 + byte(name, index)) % 100003
  end

  return sum
end

-- Somebody in plain clothes: race and class like in the game, "Tauren" and "WARRIOR", or nil when nobody knows. female: with long hair, and without a beard.
function Wardrobe.Plain(name, race, class, female)
  local sum = Sum(name or "?")
  local look = { race = RACES[race or ""] or sum % 11 + 1 }
  local one = Dolls.RACES[look.race]

  look.skin = floor(sum / 11) % #one.colors + 1
  look.hair, look.tone = one.scalp and (female and LONG or one.hair) or 0, one.tone or 0
  look.beard = not female and one.chin or 0
  look.hat, look.face, look.back, look.hand, look.backcolor, look.handcolor = 0, 0, 0, 0, 0, 0
  look.neck, look.neckcolor, look.pet, look.aura = 0, 0, 0, 0
  look.top, look.topcolor = 1, CLOTH[class or ""] or floor(sum / 97) % #Dolls.CLOTHS + 1
  look.legs, look.legscolor = 1, GRAY

  return look
end

-- your own one
function Wardrobe.Mine()
  local look = BN.me and Wardrobe.Read(BN.me.paper)

  if not look then
    local _, race = UnitRace("player")

    look = Wardrobe.Plain(BN.name, race, BN.class, UnitSex("player") == 3)
  end

  return look
end

function Wardrobe.Save(look)
  BN.me.paper = Wardrobe.Write(look)
  Wardrobe.Tell()
end

local tells = {}

-- run() is called whenever you've changed something
function Wardrobe.OnNew(run)
  tells[#tells + 1] = run
end

function Wardrobe.Tell()
  for _, run in ipairs(tells) do
    BN.Safe(run)
  end
end

-- What others look like: small name -> their letters, as long as you play. Whoever has an older version doesn't tell, and then it's somebody in plain clothes, the same one each time.
local others, plain = {}, {}

function Wardrobe.Hear(name, letters)
  if name and name ~= "" and Wardrobe.Read(letters) and others[string.lower(name)] ~= letters then
    others[string.lower(name)] = sub(letters, 1, #PARTS)

    return true
  end

  return false
end

-- the letters of anybody
function Wardrobe.Of(name)
  local small = string.lower(name or "?")

  if small == string.lower(BN.name or "") then
    return Wardrobe.Write(Wardrobe.Mine())
  end

  plain[small] = plain[small] or Wardrobe.Write(Wardrobe.Plain(small))

  return others[small] or plain[small]
end

-- somebody by the names of what he wears: { race = "Tauren", skin = 3, hat = "Straw hat" }
function Wardrobe.Named(names)
  local look = {}

  for _, part in ipairs(PARTS) do
    local list = part == "race" and Dolls.RACES or part == "hair" and Dolls.HAIRS or part == "beard" and Dolls.BEARDS or Dolls.WARDROBE[part]
    local number = tonumber(names[part]) or 0

    for index, one in ipairs(type(names[part]) == "string" and list or {}) do
      number = (type(one) == "table" and (one.name or one[1]) or one) == names[part] and index or number
    end

    look[part] = number
  end

  return look
end

local function Owned()
  return BN.Under(BN.Under(BN.db, "casino"), "wear")
end

-- The offers of the day: three things for less, the same ones for everybody, and others tomorrow
local OFFERS, LESS, DAY = 3, 30, 86400
local offers = {}

-- part .. number -> so many percent less, and all three of them: { part, number }
function Wardrobe.Offers()
  local day = floor(time() / DAY)

  if offers.day ~= day then
    local all, picked, seed = {}, {}, (day * 7919 + 104729) % 233280

    for _, part in ipairs(Wardrobe.SOLD) do
      for number, one in ipairs(Dolls.WARDROBE[part]) do
        if one.price >= 200 then
          all[#all + 1] = { part, number }
        end
      end
    end

    offers = { day = day, less = {} }

    while #picked < OFFERS do
      seed = (seed * 9301 + 49297) % 233280

      local one = all[seed % #all + 1]

      if not offers.less[one[1] .. one[2]] then
        offers.less[one[1] .. one[2]] = LESS
        picked[#picked + 1] = one
      end
    end

    offers.list = picked
  end

  return offers.less, offers.list, (offers.day + 1) * DAY - time()
end

-- the kinds of things that can be bought
Wardrobe.SOLD = { "hat", "face", "neck", "top", "legs", "back", "hand", "pet", "aura" }

-- what it costs today, and what it costs otherwise
function Wardrobe.Price(part, number)
  local one = Dolls.WARDROBE[part] and Dolls.WARDROBE[part][number]
  local price = one and one.price or 0
  local less = price > 0 and Wardrobe.Offers()[part .. number]

  return less and floor(price * (100 - less) / 1000 + 0.5) * 10 or price, price
end

function Wardrobe.Has(part, number)
  return Wardrobe.Price(part, number) == 0 or Owned()[part .. number] ~= nil
end

-- how many things you have, and how many there are, without what's free: all, or those of one kind
function Wardrobe.Count(only)
  local have, all = 0, 0

  for part, list in pairs(Dolls.WARDROBE) do
    for number, one in ipairs(not (only and only ~= part) and list or {}) do
      if one.price > 0 then
        all = all + 1
        have = have + (Owned()[part .. number] and 1 or 0)
      end
    end
  end

  return have, all
end

function Wardrobe.Buy(part, number)
  local price = Wardrobe.Price(part, number)

  if Wardrobe.Has(part, number) then
    return true
  elseif not Casino.Stake(price) then
    return false
  end

  Owned()[part .. number] = time()

  return true
end

-- Something by chance, out of what you have. Whoever has nothing yet still gets another race, hair and colors.
function Wardrobe.Any()
  local random = math.random
  local look = { race = random(#Dolls.RACES) }
  local one = Dolls.RACES[look.race]

  for _, part in ipairs(PARTS) do
    if part ~= "race" then
      look[part] = random(Most(part, look))
    end
  end

  look.beard = random(3) == 1 and look.beard or 0
  look.pet, look.aura = 0, 0
  look.hair = one.scalp and look.hair or 0

  for part, list in pairs(Dolls.WARDROBE) do
    local have = {}

    for number in ipairs(list) do
      if Wardrobe.Has(part, number) then
        have[#have + 1] = number
      end
    end

    look[part] = (part == "top" or part == "legs" or random(3) > (part == "aura" and 2 or 1)) and have[1] and have[random(#have)] or 0
  end

  return look
end
