-- The export code: many finds in one short piece of text that fits into a Discord message.
--
--   FVC1;<finds>;<checksum>;<confirmed>
--
-- It has the same fields as the share code in Code.lua, packed. Only letters, digits, + and /, so nothing changes it on
-- its way. Every find takes 8 characters of 6 bits each: zone number (7 bits), type (1), x and y in hundredths (14 each),
-- height in yards plus 1024, or 0 when it isn't known (12). The checksum shows when a part got lost while copying.
-- The last part is new in 1.4, older versions skip it: one bit per find, whether it is confirmed, and one more character
-- to check that.
--
-- What the addons send each other is packed in a similar way, see the end of this file.

local _, FF = ...

local ceil, floor, min = math.ceil, math.floor, math.min
local find, gsub, rep, sub = string.find, string.gsub, string.rep, string.sub

local TAG = "FVC1;"
local DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local PLACE, HEIGHT = 6, 2              -- characters for zone, type, x and y, and for the height
local SIZE = PLACE + HEIGHT
local BITS = 6                          -- of a character
local PER_CODE = 220                    -- finds; a Discord message holds 2000 characters

local value = {}

for index = 1, #DIGITS do
  value[sub(DIGITS, index, index)] = index - 1
end

local function Write(number, length)
  local text = ""

  for _ = 1, length do
    local digit = number % 64

    text = sub(DIGITS, digit + 1, digit + 1) .. text
    number = (number - digit) / 64
  end

  return text
end

local function Number(text, from, length)
  local number = 0

  for index = from, from + length - 1 do
    number = number * 64 + value[sub(text, index, index)]
  end

  return number
end

local function PackPlace(id, code)
  local kind, px, py = FF.Unfields(code)
  local x, y = floor(px * 100 + 0.5), floor(py * 100 + 0.5)

  return Write((id * 2 + (kind == "g" and 1 or 0)) * 2 ^ 28 + x * 2 ^ 14 + y, PLACE)
end

-- zone, kind, x, y, or nothing when it makes no sense
local function UnpackPlace(text, from)
  local number = Number(text, from, PLACE)
  local y = number % 2 ^ 14
  local x = floor(number / 2 ^ 14) % 2 ^ 14
  local kind = floor(number / 2 ^ 28) % 2 == 1 and "g" or "p"
  local zone = FF.zones[floor(number / 2 ^ 29)]

  if zone and x <= 10000 and y <= 10000 then
    return zone, kind, x / 100, y / 100
  end

  return nil
end

local function PackOne(spot)
  local height = spot.z and floor(spot.z + 0.5) + 1024 or 0

  if height < 1 or height > 4095 then
    height = 0
  end

  return PackPlace(spot.zone[1], spot.code) .. Write(height, HEIGHT)
end

-- zone, kind, x, y, height, or nothing when it makes no sense
local function UnpackOne(text, from)
  local zone, kind, x, y = UnpackPlace(text, from)
  local height = Number(text, from + PLACE, HEIGHT)

  if zone then
    return zone, kind, x, y, height > 0 and height - 1024 or nil
  end

  return nil
end

-- which of these finds are confirmed
local function PackSure(list, first, count)
  local text = ""

  for at = 0, count - 1, BITS do
    local number = 0

    for index = at, min(at + BITS, count) - 1 do
      number = number + (list[first + index].state == FF.CONFIRMED and 2 ^ (index - at) or 0)
    end

    text = text .. Write(number, 1)
  end

  return text .. Write(FF.Hash(text) % 64, 1)
end

-- the same back: a table that has true for the confirmed ones, and where the text goes on. Without that part, as in
-- codes from 1.3, none is.
local function UnpackSure(text, from, count)
  local sure, length = {}, ceil(count / BITS)
  local first, last = find(text, "^%s*;" .. rep("%s*[%w+/]", length + 1), from)

  if not first then
    return sure, from
  end

  local digits = gsub(sub(text, first, last), "[%s;]+", "")

  if Write(FF.Hash(sub(digits, 1, length)) % 64, 1) ~= sub(digits, length + 1) then
    return sure, from
  end

  for index = 0, count - 1 do
    sure[index + 1] = floor(Number(digits, floor(index / BITS) + 1, 1) / 2 ^ (index % BITS)) % 2 == 1
  end

  return sure, last + 1
end

-- the finds of a list as codes, as many as it takes: { text, count }
function FF.Pack(list)
  local codes = {}

  for first = 1, #list, PER_CODE do
    local finds, count = {}, 0

    for index = first, min(first + PER_CODE - 1, #list) do
      count = count + 1
      finds[count] = PackOne(list[index])
    end

    local body = table.concat(finds)

    codes[#codes + 1] = { TAG .. body .. ";" .. Write(FF.Hash(body), 3) .. ";" .. PackSure(list, first, count), count }
  end

  return codes
end

-- every code in a text, whatever stands around them. take gets each find: zone, kind, x, y, height, state. Returns how many
-- codes were good, how many were damaged, and the text without the codes.
function FF.Unpack(text, take)
  local good, bad, rest, from = 0, 0, "", 1

  while true do
    local first, last = find(text, TAG, from, true)

    if not first then
      break
    end

    -- line breaks may have got in
    local _, stop, body, one, two, three = find(text, "^([%w+/%s]+);%s*([%w+/])%s*([%w+/])%s*([%w+/])", last + 1)
    local packed = body and gsub(body, "%s+", "")

    rest = rest .. sub(text, from, first - 1)
    from = last + 1

    if packed and #packed % SIZE == 0 and Write(FF.Hash(packed), 3) == one .. two .. three then
      local count, sure = #packed / SIZE, nil

      good = good + 1
      sure, from = UnpackSure(text, stop + 1, count)

      for index = 1, count do
        local zone, kind, x, y, z = UnpackOne(packed, (index - 1) * SIZE + 1)

        take(zone, kind, x, y, z, sure[index] and FF.CONFIRMED or FF.POSSIBLE)
      end
    else
      bad = bad + 1
    end
  end

  return good, bad, rest .. sub(text, from)
end

-- What the addons send each other: a place is 6 characters, a find 8. The last two of those hold the height in steps of 4
-- yards (10 bits, 0 when it isn't known) and the state (2 bits).

local STEP, LOWEST = 4, -1024

FF.PLACE, FF.FIND = PLACE, SIZE
FF.Write, FF.Number = Write, Number
FF.PackPlace, FF.UnpackPlace = PackPlace, UnpackPlace

-- saved is what db.spots has for that code
function FF.PackFind(id, code, saved)
  local height = saved[1] and floor((saved[1] - LOWEST) / STEP + 0.5) or 0

  if height < 1 or height > 1023 then
    height = 0
  end

  return PackPlace(id, code) .. Write(height * 4 + saved[5], HEIGHT)
end

-- zone, kind, x, y, height, state, or nothing when it makes no sense
function FF.UnpackFind(text)
  local zone, kind, x, y = UnpackPlace(text, 1)
  local rest = Number(text, PLACE + 1, HEIGHT)
  local state = rest % 4
  local height = (rest - state) / 4

  if zone then
    return zone, kind, x, y, height > 0 and height * STEP + LOWEST or nil, state
  end

  return nil
end
