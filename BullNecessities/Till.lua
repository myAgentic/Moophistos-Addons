-- The purse of the Cowsino: cowpies, debts, clothes and records. While one plays it's only in here, so nothing that somebody types into the chat can reach it. It gets saved as one text with a check number
-- below it. When that text was changed by hand the number doesn't fit any more, and the purse begins again.
--
-- It's a lock for honest people. This code is open, so whoever can write such a thing can also cheat himself, and nothing in an addon can change that. Others only believe what he says about himself for the
-- leaderboard, and Moophisto can take him off that, see Riches.lua. It's one more reason why cowpies never have anything to do with gold.

local _, BN = ...

local Seal = BN.Seal
local floor, max, min = math.floor, math.max, math.min
local concat, format, match, sub = table.concat, string.format, string.match, string.sub

local SALT = "Moodiste counts every cowpie twice, and then once more. "
local OPEN = { rich = true, owes = true, asks = true, gave = true }     -- what others have told stays as it is
local MOST, UNTIL = 25000, 1801440000   -- a purse out of version 1.4, which had no check number yet: so much of it counts, until February 2027

local Till = {}

BN.Till = Till

local files                             -- what the game saves

-- A table as text, and back: {..} for a table, s5:words, n12; and t or f

local WRITES = { table = true, string = true, number = true, boolean = true }

local function Write(value, out)
  local kind = type(value)

  if kind == "table" then
    out[#out + 1] = "{"

    for key, one in pairs(value) do
      if (type(key) == "string" or type(key) == "number") and WRITES[type(one)] then
        Write(key, out)
        Write(one, out)
      end
    end

    out[#out + 1] = "}"
  elseif kind == "string" then
    out[#out + 1] = "s" .. #value .. ":" .. value
  elseif kind == "number" then
    out[#out + 1] = format("n%.14g;", value)
  else
    out[#out + 1] = value and "t" or "f"
  end
end

-- returns what's there, and where it goes on
local function Read(text, at)
  local kind = sub(text, at, at)

  if kind == "{" then
    local list = {}

    at = at + 1

    while sub(text, at, at) ~= "}" do
      local key, value

      key, at = Read(text, at)
      value, at = Read(text, at)
      list[key] = value
    end

    return list, at + 1
  elseif kind == "s" then
    local size, from = match(text, "^(%d+):()", at + 1)

    return sub(text, from, from + size - 1), from + size
  elseif kind == "n" then
    local number, from = match(text, "^([^;]+);()", at + 1)

    return tonumber(number), from
  end

  return kind == "t", at + 1
end

local function Number(book)
  return sub(Seal.Pack(Seal.Hash(SALT .. book .. SALT)), 1, 24)
end

-- the way it gets saved
function Till.Sealed(store)
  local own, saved, parts = {}, {}, {}

  for name, value in pairs(store) do
    if OPEN[name] then
      saved[name] = value
    else
      own[name] = value
    end
  end

  Write(own, parts)
  saved.book = Seal.Pack(concat(parts))
  saved.sign = Number(saved.book)

  return saved
end

-- the purse out of what was saved, or nil when it's none, or when the number doesn't fit
function Till.Read(saved)
  if type(saved) ~= "table" or type(saved.book) ~= "string" or saved.sign ~= Number(saved.book) then
    return nil
  end

  local fine, store = pcall(Read, Seal.Unpack(saved.book) or "", 1)

  if not fine or type(store) ~= "table" then
    return nil
  end

  for name in pairs(OPEN) do
    store[name] = type(saved[name]) == "table" and saved[name] or nil
  end

  return store
end

-- one out of version 1.4: chips and nothing else
local function Old(saved)
  local chips = tonumber(saved.chips)

  if not chips or time() > UNTIL then
    return {}
  end

  for _, amount in pairs(type(saved.owed) == "table" and saved.owed or {}) do
    chips = chips + (tonumber(amount) or 0)
  end

  chips = max(0, min(MOST, floor(chips)))

  return { chips = chips, peak = chips, tenth = tonumber(saved.tenth), asked = tonumber(saved.asked), no = tonumber(saved.no) }
end

-- Comes before anything else has a look at what was saved. From here on BN.db.casino is the purse in here, and all the rest of BN.db is still what the game saves.
function Till.Open()
  files = BN.db

  local saved = files.casino
  local store = Till.Read(saved)

  if not store and (files.till or type(saved) == "table" and saved.book) then
    -- somebody was in there
    store = { broken = true, launch = time() }
  elseif not store then
    store = type(saved) == "table" and Old(saved) or {}
  end

  BN.db = setmetatable({ casino = store }, {
    __index = function(_, name)
      if name ~= "casino" then
        return files[name]
      end
    end,
    __newindex = function(self, name, value)
      if name == "casino" then
        rawset(self, name, value)
      else
        files[name] = value
      end
    end,
  })
end

function Till.Save()
  if files and type(BN.db.casino) == "table" then
    files.casino, files.till = Till.Sealed(BN.db.casino), 1
  end
end

BN.On("PLAYER_LOGOUT", Till.Save)
