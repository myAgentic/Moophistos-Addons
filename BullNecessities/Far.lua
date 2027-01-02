-- Players that a whisper between two addons doesn't reach. The server answers "No player named ... is currently playing" to some of those although the player is there: Moophisto has seen that when one was on
-- Torment XXX and the other one on Torment X. What's said in the hidden channel gets through, so then the question goes in there, and the answer, too. That's a handful of lines, so it only happens when somebody
-- has clicked for it and the direct way has failed. Everybody hears the answer, so for a while nobody has to ask for the same one again.
--
-- An older version of this addon doesn't know the question, and somebody may really have left. Then the others say what that player has told them before.
--   far;<name>;?                                                                          what does he play?
--   farbit;<name>;<when he has told it>;<number of the piece>;<of so many>;<piece>;?

local _, BN = ...

local Channel, Setups = BN.Channel, BN.Setups
local concat, floor, format, gsub, lower, match, max, min, random, sub = table.concat, math.floor, string.format, string.gsub, string.lower, string.match, math.max, math.min, math.random, string.sub

local PIECE, MOST = 170, 12             -- letters of a setup in one line, and so many lines at most
local OTHERS = 7                        -- so many seconds the player himself has for his answer, then the others may
local WAIT, NEXT = 26, 9                -- seconds until the first piece has to be there, and from one to the next
local QUIET = 60                        -- so long nobody says the same setup again
local PATH = "^(SET1~[^~]*~[^~]*~[^~]*~[^~]*~[^~]*~)([^~]*)(~.+)$"

local Far = {}

BN.Beyond = Far

local waits = {}                        -- small name -> { til, run }
local heard = {}                        -- small name -> when somebody has said a piece of it
local gave = {}                         -- small name -> when we've said it
local parts = {}                        -- sender and small name -> { at, count, til, pieces }

-- The code has a sign of its own for S, see Channel.Sober. So the signs that are in the way get others first.
local OUT, BACK = { ["!"] = "!0", ["~"] = "!1", ["^"] = "!2" }, { ["0"] = "!", ["1"] = "~", ["2"] = "^" }

local function Wrap(code)
  return Channel.Sober((gsub(code, "[!~%^]", OUT)))
end

local function Unwrap(text)
  return (gsub(Channel.Unsober(text), "!([012])", BACK))
end

Far.Wrap, Far.Unwrap, Far.PIECE = Wrap, Unwrap, PIECE

-- The path through the skill tree is longer than everything else together, so it stays at home
local function Short(code)
  local front, _, rest = match(code, PATH)

  return front and front .. rest or code
end

-- what has come without a path gets the one that was known before: steps there are never taken back
local function Whole(code, before)
  local front, path, rest = match(code, PATH)
  local known = before and select(2, match(before, PATH)) or ""

  return front and path == "" and front .. known .. rest or code
end

local function Give(name, code, at)
  local key = lower(name)
  local text = Wrap(Short(code))
  local count = floor((#text - 1) / PIECE) + 1

  if count > MOST or GetTime() - (gave[key] or -QUIET) < QUIET then
    return
  end

  gave[key] = GetTime()

  for index = 1, count do
    Channel.Say(format("farbit;%s;%d;%d;%d;%s;?", Channel.Sober(name), at, index, count, sub(text, (index - 1) * PIECE + 1, index * PIECE)))
  end
end

-- can it be asked at all?
function Far.Open()
  local state = Channel.State()

  return state == "in" or state == "asked"
end

-- Asks the hidden channel what somebody plays: run(code, when he has told it, who has said it), or run(nil) when nobody knows
function Far.Ask(name, run)
  local code, at = Setups.Told(name)

  if code and time() - at < 2 * QUIET then
    -- it has just been said
    return run(code, at, name)
  elseif not Far.Open() then
    return run(nil)
  end

  waits[lower(name)] = { til = GetTime() + WAIT, run = run }
  Channel.Say(format("far;%s;?", Channel.Sober(name)))
end

local function Done(key, ...)
  local one = waits[key]

  if one then
    waits[key] = nil
    BN.Safe(one.run, ...)
    BN.Changed()
  end
end

Channel.On("far", function(rest)
  local name = match(rest, "^([^;]+);")

  if not name then
    return
  end

  name = Channel.Unsober(name)

  local key, asked = lower(name), GetTime()

  if key == lower(BN.name) then
    local code = Setups.Answer()

    if code then
      Give(BN.name, code, time())
    end

    return
  end

  BN.After(OTHERS + random() * OTHERS, function()
    local code, at = Setups.Told(name)

    if code and (heard[key] or -1) < asked then
      Give(name, code, at)
    end
  end)
end)

Channel.On("farbit", function(rest, sender)
  local name, at, index, count, piece = match(rest, "^([^;]+);(%d+);(%d+);(%d+);(.*);%?$")

  index, count = tonumber(index), tonumber(count)

  if not name or index < 1 or index > count or count > MOST then
    return
  end

  name = Channel.Unsober(name)

  local key, now = lower(name), GetTime()
  local own = key == lower(sender)

  if key == lower(BN.name) then
    return
  end

  heard[key] = now

  local place = lower(sender) .. "\1" .. key
  local one = parts[place]

  if not one or one.at ~= at or one.count ~= count or now > one.til then
    one = { at = at, count = count, pieces = {} }
    parts[place] = one
  end

  one.pieces[index], one.til = piece, now + NEXT

  if waits[key] then
    waits[key].til = max(waits[key].til, now + NEXT)
  end

  for part = 1, count do
    if not one.pieces[part] then
      return
    end
  end

  parts[place] = nil

  local before, last = Setups.Told(name)
  local code = Whole(Unwrap(concat(one.pieces, "", 1, count)), before)
  local setup = Setups.Read(code)

  -- What a player says himself is right now. What others say about him is only good for somebody who has asked, and when it's newer than what's known here.
  at = own and time() or min(tonumber(at) or 0, time())

  if not setup then
    return
  elseif own or waits[key] and at > (last or 0) then
    Setups.Keep(name, setup.build.class, at, code)
  elseif waits[key] and before then
    code, at = before, last
  end

  Done(key, code, at, own and name or sender)
end)

BN.Start(function()
  BN.Every(0.5, function()
    local now = GetTime()

    for key, one in pairs(waits) do
      if now > one.til then
        Done(key, nil)
        break
      end
    end

    for place, one in pairs(parts) do
      if now > one.til then
        parts[place] = nil
      end
    end
  end)
end)
