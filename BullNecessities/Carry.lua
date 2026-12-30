-- When whispers don't get through to somebody although both of you are there, for example because one is on a very high Torment and the other one isn't, a line of Moo Chat goes through the hidden channel.
-- Everybody with this addon hears that channel. So the words are locked with the secret that only the two of you have (see People.lua), and all that others can see is that somebody has said something. It
-- only works between two who have agreed on one talk with all characters, because only they have such a secret.
--   carry;<sign>;<number>;<piece>;<pieces>;<locked words>;?
--   carried;<sign>;<number>;?                                                             it has arrived
--
-- The lock: each letter is crossed with one of a long row that comes out of SHA-256, made from the secret, the sign and the number. No two messages have the same number, so no two have the same row. In front
-- of the words are four letters of a hash over the secret and the words, so nobody can change anything on the way.

local _, BN = ...

local Channel, Seal = BN.Channel, BN.Seal
local bxor = bit.bxor
local byte, char, concat, floor, format, lower, match, sub = string.byte, string.char, table.concat, math.floor, string.format, string.lower, string.match, string.sub

local PIECE, MOST = 160, 4              -- letters of the locked words in one line, and so many lines at most
local PROOF = 4                         -- letters of that hash
local ANSWER, TURNS = 9, 2              -- seconds until the other one has to say that he has it, and so often it's said
local NEXT = 15                         -- seconds for the rest of the pieces
local APART = 600                       -- so long nobody tries a whisper first
local HAD = 1800                        -- and so long a number isn't shown twice

local Carry = {}

BN.Carry = Carry

local on                                -- what's on its way: { key, number, turns, til, lines, done }
local count = 0
local parts = {}                        -- small name of the sender and number -> { count, til, pieces }
local had = {}                          -- the same -> when it was here
local apart = {}                        -- small name of a talk -> until when

-- Locking

local function Row(secret, sign, number, long)
  local out, have, turn = {}, 0, 0

  while have < long do
    turn = turn + 1
    out[turn] = Seal.Hash(concat({ secret, sign, number, turn }, ":"))
    have = have + #out[turn]
  end

  return concat(out)
end

local function Cross(text, row)
  local out = {}

  for index = 1, #text do
    out[index] = char(bxor(byte(text, index), byte(row, index)))
  end

  return concat(out)
end

local function Proof(secret, number, text)
  return sub(Seal.Hash(concat({ secret, number, text }, "|")), 1, PROOF)
end

local function Lock(secret, sign, number, text)
  text = Proof(secret, number, text) .. text

  return Seal.Pack(Cross(text, Row(secret, sign, number, #text)))
end

local function Unlock(secret, sign, number, locked)
  local text = Seal.Unpack(locked)

  if not text or #text <= PROOF then
    return nil
  end

  text = Cross(text, Row(secret, sign, number, #text))

  local words = sub(text, PROOF + 1)

  return sub(text, 1, PROOF) == Proof(secret, number, words) and words or nil
end

-- Sending

-- Does it go that way at all? who: the character of theirs that it's for. One that has left the channel has logged out.
function Carry.Can(key, who)
  local state = Channel.State()

  return BN.People.Own(key) ~= nil and (state == "in" or state == "asked") and not Channel.Gone(who or BN.People.Where(key) or BN.People.Last(key)[1])
end

-- whispers haven't reached him a moment ago, but this has
function Carry.Apart(key)
  return GetTime() < (apart[lower(key or "")] or -1) and Carry.Can(key)
end

-- a whisper has arrived, so they work again
function Carry.Fine(name)
  if name and name ~= "" then
    apart[lower(BN.People.Key(name))] = nil
  end
end

local function Say()
  on.turns, on.til = on.turns + 1, GetTime() + ANSWER + 2 * #on.lines

  for _, line in ipairs(on.lines) do
    Channel.Say(line)
  end
end

local function Done(ok, who)
  local one = on

  on = nil

  if one then
    BN.Safe(one.done, ok, who)
  end
end

-- text: one message, as long as the game allows. done(true, the character that has it) when it has arrived, or done(false).
function Carry.Give(key, text, done)
  if on or not Carry.Can(key) then
    if on and Carry.Can(key) then
      -- one after the other
      BN.After(1, function() Carry.Give(key, text, done) end)
    else
      done(false)
    end

    return
  end

  local secret, sign = BN.People.Own(key)

  count = count + 1

  -- it must never come twice, also not after a new start of the game
  local number = tostring(time() % 1000000 * 100 + count % 100)
  local locked = Lock(secret, sign, number, text)
  local pieces, lines = floor((#locked - 1) / PIECE) + 1, {}

  if pieces > MOST then
    return done(false)
  end

  for index = 1, pieces do
    lines[index] = format("carry;%s;%s;%d;%d;%s;?", sign, number, index, pieces, sub(locked, (index - 1) * PIECE + 1, index * PIECE))
  end

  on = { key = key, number = number, turns = 0, lines = lines, done = done }
  Say()
end

-- Listening

local function Thank(name, number)
  local _, sign = BN.People.Own(name)

  if sign then
    Channel.Say(format("carried;%s;%s;?", sign, number))
  end
end

Channel.On("carry", function(rest, sender)
  local sign, number, index, pieces, piece = match(rest, "^([^;]+);(%d+);(%d+);(%d+);([^;]+);%?$")
  local place, now = lower(sender) .. ":" .. tostring(number), GetTime()

  index, pieces = tonumber(index), tonumber(pieces)

  if not sign or index < 1 or index > pieces or pieces > MOST or not BN.Does("chat") then
    return
  end

  local secret, key = BN.People.Secret(sender, sign)

  if not secret then
    return
  elseif had[place] and now - had[place] < HAD then
    -- he hasn't heard the answer
    if index == pieces then
      Thank(key, number)
    end

    return
  end

  local one = parts[place]

  if not one or one.count ~= pieces or now > one.til then
    one = { count = pieces, pieces = {} }
    parts[place] = one
  end

  one.pieces[index], one.til = piece, now + NEXT

  for part = 1, pieces do
    if not one.pieces[part] then
      return
    end
  end

  parts[place] = nil

  local text = Unlock(secret, sign, number, concat(one.pieces, "", 1, pieces))

  if text then
    had[place], apart[lower(key)] = now, now + APART
    Thank(key, number)
    BN.Chat.Came(key, text, sender)
  end
end)

Channel.On("carried", function(rest, sender)
  local sign, number = match(rest, "^([^;]+);(%d+);%?$")

  if on and sign and number == on.number and select(2, BN.People.Secret(sender, sign)) == on.key then
    apart[lower(on.key)] = GetTime() + APART
    Done(true, sender)
  end
end)

BN.Start(function()
  BN.Every(0.5, function()
    local now = GetTime()

    if on and now > on.til then
      if on.turns < TURNS then
        Say()
      else
        Done(false)
      end
    end

    for place, one in pairs(parts) do
      if now > one.til then
        parts[place] = nil
      end
    end
  end)
end)
