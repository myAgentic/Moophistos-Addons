-- The share code: one line, always the same six fields, used for live finds and for syncing. For many finds at once
-- there is the export code, see Bundle.lua.
--
--   FV1;Bloodmyst Isle;Gift;52.70;53.20;14
--    |        |          |    |     |    |
--   tag     zone       type   x     y  height in yards (may be empty)
--
-- Zone names are the English ones. x and y are map coordinates with two decimals.
--
-- While your character is drunk the game turns every s you send into sh and adds "...hic!", in channels too. So names
-- are compared without that h, and anything after the code is ignored.

local _, FF = ...

local byte, find, format, gsub, lower, match = string.byte, string.find, string.format, string.gsub, string.lower,
  string.match
local abs, floor = math.abs, math.floor

local PRIME = 99991                     -- checksums stay below this

local KINDS = { gift = "g", present = "p" }  -- as Plain returns them

FF.TAG = "FV1"
FF.PRIME = PRIME

function FF.Hash(text)
  local sum = 0

  for index = 1, #text do
    sum = (sum * 31 + byte(text, index)) % PRIME
  end

  return sum
end

local function Plain(name)
  return (gsub(gsub(gsub(lower(name), "^the ", ""), "[^%a]", ""), "sh+", "s"))
end

function FF.ZoneNamed(name)
  local wanted = Plain(name)

  for _, zone in pairs(FF.ZONES) do
    if Plain(zone[2]) == wanted then
      return zone
    end
  end

  return nil
end

-- type;x;y: what tells one find from another within a zone
function FF.Fields(kind, px, py)
  return format("%s;%.2f;%.2f", FF.WORDS[kind], px, py)
end

function FF.Unfields(code)
  local word, px, py = match(code, "^(%a+);([%d.]+);([%d.]+)$")

  return KINDS[Plain(word)], tonumber(px), tonumber(py)
end

function FF.Height(z)
  return z and format("%d", floor(z + 0.5)) or ""
end

function FF.Encode(spot)
  return FF.TAG .. ";" .. spot.zone[2] .. ";" .. spot.code .. ";" .. FF.Height(spot.z)
end

local function Coordinates(px, py)
  px, py = tonumber(px), tonumber(py)

  if px and py and px <= 100 and py <= 100 then
    return px, py
  end

  return nil
end

-- the last four fields of a code; returns zone, kind, x, y, height, or nothing when they make no sense
function FF.Item(zone, word, px, py, z)
  local kind = KINDS[Plain(word)]

  px, py = Coordinates(px, py)
  z = tonumber(z)

  if zone and kind and px then
    return zone, kind, px, py, z and abs(z) < 5000 and z or nil
  end

  return nil
end

function FF.Decode(text)
  local name, word, px, py, z = match(text, "^FV1;([^;]+);(%a+);([%d.]+);([%d.]+);(%-?%d*)")

  if not name then
    return nil
  end

  return FF.Item(FF.ZoneNamed(name), word, px, py, z)
end

-- "Elwynn" for Elwynn Forest, "Stormwind" for Stormwind City; too short to be clear for "Dun" or "Loch"
local function Short(name)
  local short = Plain(match(name, "^(.+) %S+$") or "")

  return #short >= 6 and short or nil
end

-- the share code, "/way Bloodmyst Isle 52.7 53.2 Frostveil Gift", or anything a person might type that names a zone
-- and two numbers. The type comes back as nil when the text doesn't say, and the zone when there is nothing in it
-- that could be a place.
function FF.Read(text)
  local zone, kind, px, py, z = FF.Decode(text)

  if zone then
    return zone, kind, px, py, z
  end

  -- "52,7 53,2" is how half of Europe writes it
  text = gsub(text, "(%d+),(%d+)%s+(%d+),(%d+)", "%1.%2 %3.%4")
  px, py = Coordinates(match(text, "(%d+%.?%d*)[%s,;/]+(%d+%.?%d*)"))

  if not px then
    return nil
  end

  local plain, longest = Plain(text), 0

  for _, candidate in pairs(FF.ZONES) do
    for _, name in pairs({ Plain(candidate[2]), Short(candidate[2]) }) do
      if #name > longest and find(plain, name, 1, true) then
        zone, longest = candidate, #name
      end
    end
  end

  kind = find(plain, "present", 1, true) and "p" or find(plain, "gift", 1, true) and "g" or nil

  if not zone then
    for _, word in ipairs({ "frostveil", "present", "gift", "way" }) do
      plain = gsub(plain, word, "")
    end

    if plain ~= "" then
      return nil  -- names a place I don't know
    end
  end

  return zone, kind, px, py
end
