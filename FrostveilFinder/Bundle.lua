-- The export code: many finds in one short piece of text that fits into a Discord message.
--
--   FVC1;<finds>;<checksum>
--
-- It has the same fields as the share code in Code.lua, packed. Only letters, digits, + and /, so nothing changes it on
-- its way. Every find takes 8 characters of 6 bits each: zone number (7 bits), type (1), x and y in hundredths (14 each),
-- height in yards plus 1024, or 0 when it isn't known (12). The checksum shows when a part got lost while copying.

local _, FF = ...

local find, floor, gsub, match, sub = string.find, math.floor, string.gsub, string.match, string.sub

local TAG = "FVC1;"
local DIGITS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local PLACE, HEIGHT = 6, 2              -- characters for zone, type, x and y, and for the height
local SIZE = PLACE + HEIGHT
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

local function PackOne(spot)
  local kind, px, py = FF.Unfields(spot.code)
  local x, y = floor(px * 100 + 0.5), floor(py * 100 + 0.5)
  local height = spot.z and floor(spot.z + 0.5) + 1024 or 0

  if height < 1 or height > 4095 then
    height = 0
  end

  return Write((spot.zone[1] * 2 + (kind == "g" and 1 or 0)) * 2 ^ 28 + x * 2 ^ 14 + y, PLACE) .. Write(height, HEIGHT)
end

-- zone, kind, x, y, height, or nothing when it makes no sense
local function UnpackOne(text, from)
  local number, height = Number(text, from, PLACE), Number(text, from + PLACE, HEIGHT)
  local y = number % 2 ^ 14
  local x = floor(number / 2 ^ 14) % 2 ^ 14
  local kind = floor(number / 2 ^ 28) % 2 == 1 and "g" or "p"
  local zone = FF.zones[floor(number / 2 ^ 29)]

  if zone and x <= 10000 and y <= 10000 then
    return zone, kind, x / 100, y / 100, height > 0 and height - 1024 or nil
  end

  return nil
end

-- the finds of a list as codes, as many as it takes: { text, count }
function FF.Pack(list)
  local codes = {}

  for first = 1, #list, PER_CODE do
    local finds, count = {}, 0

    for index = first, math.min(first + PER_CODE - 1, #list) do
      count = count + 1
      finds[count] = PackOne(list[index])
    end

    local body = table.concat(finds)

    codes[#codes + 1] = { TAG .. body .. ";" .. Write(FF.Hash(body), 3), count }
  end

  return codes
end

-- every code in a text, whatever stands around them. take gets each find; returns how many codes were good, how many
-- were damaged, and the text without the codes.
function FF.Unpack(text, take)
  local good, bad, rest, from = 0, 0, "", 1

  while true do
    local first, last = find(text, TAG, from, true)

    if not first then
      break
    end

    -- line breaks may have got in
    local body, sum = match(text, "^([%w+/%s]+);%s*([%w+/][%w+/][%w+/])", last + 1)
    local packed = body and gsub(body, "%s+", "")

    rest = rest .. sub(text, from, first - 1)
    from = last + 1

    if packed and #packed % SIZE == 0 and Write(FF.Hash(packed), 3) == sum then
      good = good + 1

      for index = 1, #packed, SIZE do
        take(UnpackOne(packed, index))
      end

      from = select(2, find(text, "^[%w+/%s]+;%s*...", from)) + 1
    else
      bad = bad + 1
    end
  end

  return good, bad, rest .. sub(text, from)
end
