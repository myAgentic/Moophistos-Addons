-- Typos, fixed while you write in Moo Chat. It knows what everybody gets wrong, and for the rest it looks for a common word that's only one slip of a finger away: two letters swapped, one doubled,
-- one missing, one too many, or the key next to the right one. It leaves alone whatever could be meant: names, links, commands, the talk of the game, and every word that it knows or that has two
-- candidates. Backspace right after it brings your word back, and from then on that one stays.
-- Only in English. The words are in Data/Spelling.lua, made by data/spelling.py.

local _, BN = ...

local floor = math.floor
local byte, find, gmatch, gsub, lower, match, sub, upper = string.byte, string.find, string.gmatch, string.gsub, string.lower, string.match, string.sub, string.upper

local MARKS = "[%s%.,!%?;:%)]"          -- a word is done when one of these comes
local LETTERS = "abcdefghijklmnopqrstuvwxyz"
-- the keys next to each one
local KEYS = { q = "wa", w = "qeas", e = "wrsd", r = "etdf", t = "ryfg", y = "tugh", u = "yihj", i = "uojk", o = "ipkl", p = "ol", a = "qwsz", s = "awedzx", d = "serfxc", f = "drtgcv", g = "ftyhvb", h =
  "gyujbn", j = "huiknm", k = "jiolm", l = "kop", z = "asx", x = "zsdc", c = "xdfv", v = "cfgb", b = "vghn", n = "bhjm", m = "njk" }
local VOWELS = "aeiou"

local Spelling = {}

BN.Spelling = Spelling

local common                            -- word -> 1 for the most common ones, 2 for others
local wrong, two                        -- what everybody gets wrong -> what it should be, and the same for two words
local kept = {}                         -- words that you want the way they are

function Spelling.On()
  return BN.opt.typos and BN.opt.lang == "en" and sub(GetLocale(), 1, 2) == "en"
end

local function Load()
  if common then
    return
  end

  common, wrong, two = {}, {}, {}

  for rank, list in ipairs({ BN.SPELLING.first, BN.SPELLING.second }) do
    for word in gmatch(list, "%S+") do
      common[word] = rank
    end
  end

  for one in gmatch(BN.SPELLING.pairs, "[^|]+") do
    local from, to = match(one, "^(%S+) (.+)$")

    wrong[from] = to
  end

  for one in gmatch(BN.SPELLING.two, "[^|]+") do
    local from, to = match(one, "^([^~]+)~(.+)$")

    two[from] = to
  end
end

-- Is it one of the ninety thousand words? Each of them has set a few bits of a long row. When all of its bits are set it's one, or once in a while it only looks like one, and then a typo stays.
local function Known(word)
  local a, b = 7, 7

  for index = 1, #word do
    a, b = (a * 131 + byte(word, index)) % 4294967291, (b * 257 + byte(word, index)) % 4294967279
  end

  for index = 0, BN.SPELLING.hashes - 1 do
    local spot = (a + index * b) % BN.SPELLING.size
    local sign = byte(BN.SPELLING.filter, floor(spot / 6) + 1)

    -- one sign would mean something to Lua, so another one stands for it
    if floor(((sign == 99 and 92 or sign) - 35) / 2 ^ (spot % 6)) % 2 == 0 then
      return false
    end
  end

  return true
end

-- the only word of these that could be meant: a very common one, or else another one. The second result says whether there was any.
local function Only(list)
  local best, count = { false, false }, { 0, 0 }

  for word in pairs(list) do
    local rank = common[word]

    best[rank], count[rank] = word, count[rank] + 1
  end

  return count[1] == 1 and best[1] or count[1] == 0 and count[2] == 1 and best[2] or nil, count[1] + count[2] > 0
end

local function Near(word)
  local list = {}

  local function Try(one)
    if common[one] then
      list[one] = true
    end
  end

  -- two letters swapped
  for index = 1, #word - 1 do
    Try(sub(word, 1, index - 1) .. sub(word, index + 1, index + 1) .. sub(word, index, index) .. sub(word, index + 2))
  end

  local only, any = Only(list)

  if any or #word < 5 then
    return only
  end

  -- one doubled that shouldn't be, or the other way round
  for index = 1, #word do
    local letter = sub(word, index, index)

    if letter == sub(word, index + 1, index + 1) then
      Try(sub(word, 1, index) .. sub(word, index + 2))
    else
      Try(sub(word, 1, index) .. letter .. sub(word, index + 1))
    end
  end

  only, any = Only(list)

  if any or #word < 6 then
    return only
  end

  for index = 1, #word + 1 do
    local before, letter, after = sub(word, 1, index - 1), sub(word, index, index), sub(word, index + 1)

    -- one missing. The first letter is hardly ever the one.
    for other in gmatch(index > 1 and LETTERS or "", "%a") do
      Try(before .. other .. letter .. after)
    end

    if letter ~= "" and index > 1 then
      -- one too many, or the wrong one: the key beside it, or another vowel
      Try(before .. after)

      for other in gmatch(KEYS[letter] .. (find(VOWELS, letter, 1, true) and VOWELS or ""), "%a") do
        Try(before .. other .. after)
      end
    end
  end

  return (Only(list))
end

-- somebody's name: you've talked to him, or he's in your group or your guild
local function IsName(word)
  for name in pairs(BN.Under(BN.me, "chat")) do
    if lower(name) == word then
      return true
    end
  end

  for _, group in ipairs({ { "raid", GetNumRaidMembers() or 0 }, { "party", GetNumPartyMembers() or 0 } }) do
    for index = 1, group[2] do
      if lower(UnitName(group[1] .. index) or "") == word then
        return true
      end
    end
  end

  for index = 1, IsInGuild() and GetNumGuildMembers and GetNumGuildMembers(true) or 0 do
    if lower(GetGuildRosterInfo(index) or "") == word then
      return true
    end
  end

  return false
end

-- What a word should be, or nil when it's fine. start: it's the first one of a sentence, so a capital letter doesn't make it a name.
function Spelling.Word(word, start)
  Load()

  local small = lower(word)
  local capital, loud = match(word, "^%u") ~= nil, #word > 2 and upper(word) == word
  local right = wrong[small]

  if kept[small] then
    return nil
  elseif right then
    if capital and not start and not loud and not find(right, "'", 1, true) then
      return nil
    end
  elseif #small < 4 or find(small, "[^a-z]") or capital and not start or loud or find(small, "(%a)%1%1") or common[small] or Known(small) then
    return nil
  else
    right = Near(small)
  end

  if not right or right == word or IsName(small) then
    return nil
  elseif loud then
    return upper(right)
  end

  return capital and upper(sub(right, 1, 1)) .. sub(right, 2) or right
end

-- the text with its last word fixed, and what was in front of that word, or nil
local function Last(text, mark)
  local head, word = match(text, "^(.-)([%a']+)$")

  -- a macro stays the way it is
  if not word or sub(text, 1, 1) == "/" or sub(text, 1, 7) == "Macro \"" or not (head == "" or match(head, "[%s%(\"%-]$")) then
    return nil
  end

  Load()

  local first = match(head, "([%a']+)%s$")
  local both = first and two[lower(first .. " " .. word)]

  if both and not kept[lower(word)] then
    head, first = sub(head, 1, #head - #first - 1), sub(head, #head - #first, #head - #first)

    return head .. (match(first, "%u") and upper(sub(both, 1, 1)) .. sub(both, 2) or both) .. mark, head, sub(text, #head + 1), word
  end

  local right = Spelling.Word(word, head == "" or match(head, "[%.!%?]%s*$") ~= nil)

  if right then
    return head .. right .. mark, head, word, word
  end
end

-- "#BN" is this addon with the version that's running: "Bull Necessities 1.6.0 Beta". In every line that somebody writes, whatever the tick for typos says.
function Spelling.Named(text)
  if type(text) ~= "string" or not string.find(text, "#[Bb][Nn]") then
    return text
  end

  local name = "Bull Necessities " .. BN.VERSION .. (BN.BETA and " " .. BN.BETA or "")

  return (string.gsub(string.gsub(" " .. text .. " ", "([%s%p])#[Bb][Nn]([%s%p])", "%1" .. name .. "%2"), "^ (.-) $", "%1"))
end

-- What you're typing, letter by letter. Returns the text that it should be, or nil.
function Spelling.Typed(box, text)
  if not Spelling.On() then
    return nil
  end

  local before, done = box.before or "", box.fixed

  box.before, box.fixed = text, nil

  if done and text == sub(done.text, 1, -2) then
    -- Backspace right after it: you want your own word
    kept[lower(done.word)], box.before = true, done.back

    return done.back
  elseif #text ~= #before + 1 or sub(text, 1, #before) ~= before or not match(text, MARKS .. "$") or box.GetCursorPosition and box:GetCursorPosition() ~= #text then
    return nil
  end

  local new, head, was, word = Last(sub(text, 1, -2), sub(text, -1))

  if new then
    box.before, box.fixed = new, { text = new, back = head .. was, word = word }
  end

  return new
end

-- the same for the last word when it's sent
function Spelling.Line(text)
  return Spelling.On() and Last(text, "") or text
end
