-- Moophisto's seal under a message: only he can put it there, and everybody can check it. The two numbers in here are for checking, the third one, which makes the seal, is only his. It's
-- RSA with 1024 bits over SHA-256, written for this from the public descriptions of both (FIPS 180-4, RFC 8017).
--
-- Seal.Check(text, seal) = is this his seal for this text? Seal.Make(key, text, done) makes one, piece by piece, so that the game goes on meanwhile, and calls done(seal). Seal.Key(what he has
-- pasted) = the key, or nil when it's none. Seal.Pack(bytes) and Seal.Unpack(letters) are for the way through the chat.

local _, BN = ...
local CreateFrame = MooSize.Frame

local byte, char, concat, find, gsub, match, rep, sub = string.byte, string.char, table.concat, string.find, string.gsub, string.match, string.rep, string.sub
local band, bxor = bit.band, bit.bxor
local tonumber = tonumber

local WORD = 4294967296                 -- 2 ^ 32
local PIECE, PIECES = 16777216, 43      -- a big number is 43 pieces of 24 bits, the lowest one first
local BYTES = 128
local AHEAD = 14                        -- so many steps of the big sum in one picture of the game
-- Without s: a drunken character makes sh out of it
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"

local NUMBER =                          -- the public one
  "b205b13dd67ede2904606040f53870156a7a20185da0732d158adbecbed5cde1"
  .. "b8721ae46b6990e8e0b80a87ac5f6e1b767861c55afa06bd698212ff1e671052"
  .. "5d69fc83f0c9d16ba52dbca531d6376fe90b912fe4cdc9f66f4b1e07566a6e46"
  .. "e6ab60cde968f7bbf88a94cf015cd41412ce59457fd03e279e72366a81b2fadb"
local SQUARE =                          -- (2 ^ 1032) ^ 2, what's left of that behind the public one
  "4710b9fa7884ce4d3b14d07b18b8f50fde01df7bdda83f869c3b1f9c7bdef64b"
  .. "bc7d0eb91947b09cf27ebe16815767b20a203a3c0b94088ace34e219e47b80c1"
  .. "3a211f8e9c036a84cdfb4236759669bb6e9d87ff03adfd8f1ac2696754442ba1"
  .. "ac43364d6fe3d16a6ccf269a22de3c1f39e45aa4fa37ed122339afd1a4b87025"
local INVERSE = 15044269
local OPEN = "10000000000000001"        -- 65537, bit by bit

local ROUNDS = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2 }
local START = { 0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19 }

local Seal = {}

BN.Seal = Seal

-- SHA-256. The game's bit functions can give back negative numbers, so what comes out of them is brought back above zero.

local function Turn(x, down, up)
  local low = x % down

  return (x - low) / down + low * up
end

-- down and up are 2 ^ n and 2 ^ (32 - n)
local function Three(x, a, b, c, d, e, f)
  return bxor(bxor(Turn(x, a, b), Turn(x, c, d)) % WORD, e and Turn(x, e, f) or 0) % WORD
end

function Seal.Hash(text)
  local state, w = { unpack(START) }, {}
  local long = #text

  text = text .. "\128" .. rep("\0", (55 - long) % 64)

  -- how many bits it has, in eight bytes
  local bits, tail = long * 8, {}

  for index = 8, 1, -1 do
    tail[index] = char(bits % 256)
    bits = (bits - bits % 256) / 256
  end

  text = text .. concat(tail)

  for at = 1, #text, 64 do
    for index = 1, 16 do
      local a, b, c, d = byte(text, at + index * 4 - 4, at + index * 4 - 1)

      w[index] = ((a * 256 + b) * 256 + c) * 256 + d
    end

    for index = 17, 64 do
      local one, two = w[index - 15], w[index - 2]
      local first = bxor(Three(one, 128, 33554432, 262144, 16384), (one - one % 8) / 8) % WORD
      local second = bxor(Three(two, 131072, 32768, 524288, 8192), (two - two % 1024) / 1024) % WORD

      w[index] = (w[index - 16] + first + w[index - 7] + second) % WORD
    end

    local a, b, c, d, e, f, g, h = unpack(state)

    for index = 1, 64 do
      local choice = bxor(g, band(e, bxor(f, g) % WORD) % WORD) % WORD
      local most = bxor(band(a, b) % WORD, band(c, bxor(a, b) % WORD) % WORD) % WORD
      local first = h + Three(e, 64, 67108864, 2048, 2097152, 33554432, 128) + choice + ROUNDS[index] + w[index]
      local second = Three(a, 4, 1073741824, 8192, 524288, 4194304, 1024) + most

      h, g, f, e, d, c, b, a = g, f, e, (d + first) % WORD, c, b, a, (first + second) % WORD
    end

    for index, value in ipairs({ a, b, c, d, e, f, g, h }) do
      state[index] = (state[index] + value) % WORD
    end
  end

  local out = {}

  for index, value in ipairs(state) do
    local d = value % 256
    local c = (value - d) / 256 % 256
    local b = (value - c * 256 - d) / 65536 % 256

    out[index] = char((value - b * 65536 - c * 256 - d) / 16777216, b, c, d)
  end

  return concat(out)
end

-- Big numbers

local function Read(bytes)
  local list = {}

  bytes = rep("\0", PIECES * 3 - #bytes) .. bytes

  for index = 1, PIECES do
    local a, b, c = byte(bytes, (PIECES - index) * 3 + 1, (PIECES - index) * 3 + 3)

    list[index] = (a * 256 + b) * 256 + c
  end

  return list
end

local function Bytes(list)
  local out = {}

  for index = 1, PIECES do
    local value = list[PIECES + 1 - index]
    local c = value % 256
    local b = (value - c) / 256 % 256

    out[index] = char((value - b * 256 - c) / 65536, b, c)
  end

  return sub(concat(out), -BYTES)
end

local function Hex(text)
  return Read((gsub(text, "%x%x", function(two) return char(tonumber(two, 16)) end)))
end

local number, square, one

-- a times b, what's left of it behind the public number. Both, and what comes out, are 2 ^ 1032 times as big as they mean, that's Montgomery's way, and it spares the long division.
local function Times(a, b)
  local sum, n, first = {}, number, number[1]

  for index = 1, PIECES + 1 do
    sum[index] = 0
  end

  for index = 1, PIECES do
    local by = b[index]
    local value = sum[1] + a[1] * by
    local fit = value % PIECE * INVERSE % PIECE
    local over = (value + fit * first) / PIECE

    for at = 2, PIECES do
      value = sum[at] + a[at] * by + fit * n[at] + over

      local low = value % PIECE

      sum[at - 1] = low
      over = (value - low) / PIECE
    end

    value = sum[PIECES + 1] + over

    local low = value % PIECE

    sum[PIECES] = low
    sum[PIECES + 1] = (value - low) / PIECE
  end

  -- once more than it should be?
  local more = sum[PIECES + 1] > 0

  if not more then
    more = true

    for index = PIECES, 1, -1 do
      if sum[index] ~= n[index] then
        more = sum[index] > n[index]
        break
      end
    end
  end

  if more then
    local lent = 0

    for index = 1, PIECES do
      local value = sum[index] - n[index] - lent

      lent = value < 0 and 1 or 0
      sum[index] = value + lent * PIECE
    end
  end

  sum[PIECES + 1] = nil

  return sum
end

-- base to the power of bits, a text of 0 and 1. rest(): called after every step.
local function Power(base, bits, rest)
  if not number then
    number, square, one = Hex(NUMBER), Hex(SQUARE), Read("\1")
  end

  local by = Times(base, square)
  local value = Times(one, square)

  for index = 1, #bits do
    value = Times(value, value)

    if byte(bits, index) == 49 then
      value = Times(value, by)
    end

    if rest then
      rest()
    end
  end

  return Times(value, one)
end

-- what the seal stands for: the text's hash, and in front of it always the same up to the full length
local function Mark(text)
  local mark = "MooBell1" .. Seal.Hash(text)

  return "\0\1" .. rep("\255", BYTES - 3 - #mark) .. "\0" .. mark
end

function Seal.Check(text, seal)
  return type(text) == "string" and type(seal) == "string" and #seal == BYTES and byte(seal) < tonumber(sub(NUMBER, 1, 2), 16) and Bytes(Power(Read(seal), OPEN)) == Mark(text)
end

local worker
local waiting = {}                      -- the seals that come after the one that's being made: { key, text, done }

function Seal.Make(key, text, done)
  if worker and worker.busy then
    waiting[#waiting + 1] = { key, text, done }
    return
  end

  local bits = {}

  for index = 1, #key do
    local value = byte(key, index)

    for at = 7, 0, -1 do
      bits[#bits + 1] = value % 2 ^ (at + 1) >= 2 ^ at and "1" or "0"
    end
  end

  bits = gsub(concat(bits), "^0+", "")

  local steps = 0
  local run = coroutine.create(function()
    return Bytes(Power(Read(Mark(text)), bits, function()
      steps = steps + 1

      if steps % AHEAD == 0 then
        coroutine.yield()
      end
    end))
  end)

  worker = worker or CreateFrame("Frame")
  worker.busy = true
  worker:SetScript("OnUpdate", function(self)
    local ok, seal = coroutine.resume(run)

    if not ok or coroutine.status(run) == "dead" then
      self:SetScript("OnUpdate", nil)
      self.busy = nil
      BN.Safe(done, ok and Seal.Check(text, seal) and seal or nil)

      -- done can have begun with one of its own already
      local next = not self.busy and table.remove(waiting, 1)

      if next then
        Seal.Make(unpack(next))
      end
    end
  end)
end

-- Letters for the chat: three bytes are four of them

local places

function Seal.Pack(bytes)
  local out = {}

  for at = 1, #bytes, 3 do
    local a, b, c = byte(bytes, at, at + 2)
    local value = ((a * 256) + (b or 0)) * 256 + (c or 0)

    for index = 3, 0, -1 do
      if index >= (c and 0 or b and 1 or 2) then
        local place = value % 64 ^ (index + 1)

        place = (place - place % 64 ^ index) / 64 ^ index + 1
        out[#out + 1] = sub(ABC, place, place)
      end
    end
  end

  return concat(out)
end

function Seal.Unpack(text)
  local out = {}

  if not places then
    places = {}

    for index = 1, #ABC do
      places[byte(ABC, index)] = index - 1
    end
  end

  for at = 1, #text, 4 do
    local value, count = 0, 0

    for index = at, at + 3 do
      local place = index <= #text and places[byte(text, index)]

      if index <= #text and not place then
        return nil
      end

      value, count = value * 64 + (place or 0), count + (place and 1 or 0)
    end

    if count < 2 then
      return nil
    end

    local c = value % 256
    local b = (value - c) / 256 % 256

    out[#out + 1] = sub(char((value - b * 256 - c) / 65536, b, c), 1, count - 1)
  end

  return concat(out)
end

-- What he pastes is his number and four letters of its hash, so that a slip shows
function Seal.Key(text)
  local bytes = Seal.Unpack(match(gsub(text or "", "%s", ""), "^MOO%-(.+)$") or "") or ""
  local key = sub(bytes, 1, BYTES)

  return #bytes == BYTES + 4 and sub(Seal.Hash(key), 1, 4) == sub(bytes, -4) and key or nil
end
