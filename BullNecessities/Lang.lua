-- Languages. This addon is written in English for English players, and that's how it comes. Whoever would rather read it in French, German or Spanish picks that on
-- the first card or in the settings: the same four that Ebonhold's world chat has. The names of Echoes, creatures, zones and items stay the way the game says them.
--
-- The rest of the code only knows English. A label gets English words and shows them in the language that's picked: Data\Words.lua has all of them, one line for
-- each text, and "%s" and "%d" in it stand for whatever is in that place. What isn't in there stays English.

local _, BN = ...

local byte, char, find, format, gmatch, gsub, match, sub = string.byte, string.char, string.find, string.format, string.gmatch, string.gsub, string.match, string.sub
local floor, max, min = math.floor, math.max, math.min

local MOST = 4000                       -- texts that are remembered with their translation
local NUMBERS = 8                       -- numbers in one text, see Mark
local FEW = 9                           -- fixed letters, see Fill
local SMALLEST = 0.76                   -- words that are too long for their place get smaller, down to this part of their size
local SMALLER = 0.85                    -- the same for English, which was written for its places. There it's names and big numbers.

-- the languages, in the order of Ebonhold's world chat, by their own names, and the column in Data\Words.lua
BN.LANGUAGES = { { "en", "English" }, { "fr", "Fran\195\167ais", 1 }, { "de", "Deutsch", 2 }, { "es", "Espa\195\177ol", 3 } }

local words                             -- English -> the other language, for texts without a gap
local gaps                              -- the first letters -> { pattern, the other language, how many letters are fixed, gaps in quotation marks, a link?, anchor }
                                        -- anchor: its longest fixed part. Looking for that first is a lot faster than the pattern.
local forms                             -- English -> the other language, for texts with gaps the way they are, see BN.Speak
local known, count = {}, 0
local pieces                            -- parts of texts that have been looked up already -> their words, or false
local NONE = {}
local labels = setmetatable({}, { __mode = "k" })       -- every label that has words of this addon. label.says is the English text.

-- Numbers and colors change all the time, so for a look into the list there's a sign in their place: 1 to 8 for the numbers, 14 where a color begins, 15 where
-- it ends, 16 for a picture and 17 for a link. Returns the text with the signs, and what they stand for.
local function Mark(text)
  local numbers, codes = {}, {}

  if find(text, "|", 1, true) then
    text = gsub(text, "|H.-|h.-|h", function(link)
      codes[#codes + 1] = link
      return "\17"
    end)
    text = gsub(text, "|T.-|t", function(picture)
      codes[#codes + 1] = picture
      return "\16"
    end)
    text = gsub(text, "|c%x%x%x%x%x%x%x%x", function(color)
      codes[#codes + 1] = color
      return "\14"
    end)
    text = gsub(text, "|r", "\15")
  end

  text = gsub(text, "%d[%d,%.]*", function(number)
    local rest = match(number, "[,%.]+$") or ""

    if #numbers == NUMBERS then
      return nil
    end

    numbers[#numbers + 1] = sub(number, 1, #number - #rest)

    return char(#numbers) .. rest
  end)

  return text, numbers, codes
end

-- puts back what the signs stand for. Links, pictures and colors were taken out one kind after the other.
local function Unmark(text, numbers, codes)
  text = gsub(text, "[\1-\8]", function(sign) return numbers[byte(sign)] end)

  if codes[1] then
    local at = {}

    for _, sign in ipairs({ "\17", "\16", "\14" }) do
      for index, code in ipairs(codes) do
        local kind = sub(code, 1, 2) == "|H" and "\17" or sub(code, 1, 2) == "|T" and "\16" or "\14"

        if kind == sign then
          at[sign] = at[sign] or {}
          at[sign][#at[sign] + 1] = codes[index]
        end
      end
    end

    text = gsub(text, "[\14\16\17]", function(sign) return at[sign] and table.remove(at[sign], 1) or "" end)
  end

  return (gsub(text, "\15", "|r"))
end

-- A text like "%s of %s" is in a lot of names, too: "Boots of Persuasion". It's only for numbers, and for words with a
-- number that are on the list themselves.
local LINKS = { ["and"] = true, of = true, ["in"] = true, ["for"] = true, to = true, ["or"] = true, at = true, by = true, on = true, from = true, with = true }

-- One line of the list. "%s" fits anything, "%d" a number, and a number that's always the same one, too, because those have a sign by then.
local ANY, NUMBER = "(.-)", "([%+%-]?[%d\1-\8,%.]+)"

local function Learn(english, other)
  -- a color around the whole text doesn't count, Find takes it off, too
  english = gsub(gsub(english, "^|c%x%x%x%x%x%x%x%x", ""), "|r$", "")
  other = gsub(gsub(other, "^|c%x%x%x%x%x%x%x%x", ""), "|r$", "")

  if not find(gsub(english, "%%%%", ""), "%%[%d%.%+%-]*[sdf]") then
    local plain, numbers = Mark(gsub(english, "%%%%", "%%"))

    -- the same numbers get the same signs, wherever they are in the other language's words
    other = gsub(gsub(gsub(other, "%%%%", "%%"), "|c%x%x%x%x%x%x%x%x", "\14"), "|r", "\15")
    words[plain] = gsub(other, "%d[%d,%.]*", function(number)
      local rest = match(number, "[,%.]+$") or ""

      number = sub(number, 1, #number - #rest)

      for index = 1, #numbers do
        if numbers[index] == number then
          return char(index) .. rest
        end
      end
    end)

    return
  end

  local pattern, letters, at, quoted, holes, anchor, run = {}, 0, 1, {}, 0, "", ""
  local gapAt, fixed = {}, {}           -- which catch belongs to which gap, and to a number that's always the same: " of 6"
  local plain = gsub(gsub(english, "|c%x%x%x%x%x%x%x%x", "\14"), "|r", "\15")

  while at <= #plain do
    local gap = match(plain, "^%%[%d%.%+%-]*[sdf]", at)
    local number = not gap and match(plain, "^%d[%d,%.]*", at)

    if gap or number then
      run = ""
    end

    if gap then
      holes = holes + 1
      gapAt[#gapAt + 1] = holes
      quoted[holes] = sub(plain, at - 1, at - 1) == '"' or nil
      pattern[#pattern + 1] = sub(gap, -1) == "s" and ANY or NUMBER
      at = at + #gap
    elseif number then
      number = gsub(number, "[,%.]+$", "")
      holes = holes + 1
      fixed[#fixed + 1] = { number, holes }
      pattern[#pattern + 1] = NUMBER
      at = at + #number
    elseif sub(plain, at, at + 1) == "%%" then
      pattern[#pattern + 1] = "%%"
      run = ""
      at = at + 2
    else
      local sign = sub(plain, at, at)

      pattern[#pattern + 1] = find(sign, "%w") and sign or find(sign, "[\14\15%s\128-\255]") and sign or "%" .. sign
      letters = letters + (find(sign, "%a") and 1 or 0)
      run = run .. sign
      anchor = #run > #anchor and run or anchor
      at = at + 1
    end
  end

  -- BN.Speak gets it the way it was written, without what comes below. "%s?" is only for that, it would fit too much.
  forms[english] = other

  if letters < 2 then
    return
  end

  -- The same line can stand for another number, "of 8" for "of 6". So what's caught goes back in, wherever that number is in the other language's words.
  if fixed[1] then
    local turn = 0

    other = gsub(other, "%%(%d?)(%$?)([%d%.%+%-]*)([sdf%%])", function(which, dollar, _, kind)
      if kind == "%" then
        return "%%"
      end

      turn = turn + 1

      return "\18" .. char(64 + (gapAt[dollar == "$" and tonumber(which) or turn] or 1)) .. kind
    end)

    for _, one in ipairs(fixed) do
      other = gsub(other, "%f[%d]" .. gsub(one[1], "%p", "%%%0") .. "%f[%D]", "\18" .. char(64 + one[2]) .. "s", 1)
    end

    other = gsub(other, "\18(.)", function(sign) return "%" .. byte(sign) - 64 .. "$" end)
  end

  local key = match(plain, "^[%a']+") or ""

  key = #key >= 2 and sub(key, 1, 2) or ""

  gaps[key] = gaps[key] or {}
  gaps[key][#gaps[key] + 1] = { "^" .. table.concat(pattern) .. "$", other, letters, quoted, find(plain, "^%%s") and LINKS[gsub(gsub(plain, "%%[sd]", ""), "%A", "")] or false, anchor }
end

local function Load(column)
  local own = {}                        -- texts that are a whole one by themselves

  words, gaps, forms = {}, {}, {}

  for line in gmatch(BN.WORDS, "[^\n]+") do
    local english, one, two, three = match(line, "^(.-)\t(.-)\t(.-)\t(.*)$")
    local other = column == 1 and one or column == 2 and two or three

    if other and other ~= "" then
      english, other = gsub(english, "\\n", "\n"), gsub(other, "\\n", "\n")

      -- a piece of a text, like " is done": by itself, and with whatever is in front of it or after it
      local before, after = match(english, "^%s") and "%s" or "", match(english, "%s$") and "%s" or ""

      if before ~= "" or after ~= "" then
        local piece = match(english, "^%s*(.-)%s*$")

        -- "Clear" on a button isn't the "Clear " in front of a dungeon
        if not own[piece] then
          Learn(piece, match(other, "^%s*(.-)%s*$"))
        end

        english, other = before .. english .. after, before .. other .. after
      else
        own[english] = true
      end

      Learn(english, other)
    end
  end

  -- names that stay
  for _, name in ipairs({ BN.TITLE, "Moophisto's Tradesman Panel", "Frostveil Finder", "By the Tomes", "Ring of Blood", "Keep Swinging", "Freezing Ghoul" }) do
    words[name] = name
  end

  -- the one with the most fixed letters says the most
  for _, list in pairs(gaps) do
    table.sort(list, function(a, b)
      if a[3] ~= b[3] then
        return a[3] > b[3]
      end

      return a[1] < b[1]
    end)
  end
end

local Find, IsSentence

-- Puts what was in the gaps into the other language's words: one after the other, or where "%1$s" says so. few: there are only a few fixed letters, like in
-- "%s in %s", so it's only for names and for words that are on the list, too. nil when something else is in a gap, except between quotation marks (quoted).
local function Fill(other, caught, few, quoted, link)
  if few then
    local number = false

    for index, one in ipairs(caught) do
      local mine = Find(one, true)

      number = number or find(one, "[\1-\8]") ~= nil

      if link and not mine and not find(one, "^[\1-\8\14\15%s%%%+%-%.,]+$") then
        -- "Scion of Storm 0/8" is a name with a number behind it, and "of" belongs to the name
        return nil
      elseif link and find(one, "\n", 1, true) then
        return nil
      elseif not quoted[index] and not mine and IsSentence(one) then
        return nil
      end
    end

    -- "Ring of Spell Power": both of them are on the list, and it's a name all the same
    if link and not number then
      return nil
    end
  end

  local at = 0

  other = gsub(gsub(other, "|c%x%x%x%x%x%x%x%x", "\14"), "|r", "\15")

  return (gsub(other, "%%(%d?)(%$?)([%d%.%+%-]*)([sdf%%])", function(which, dollar, _, kind)
    if kind == "%" then
      return "%"
    end

    at = at + 1

    local one = caught[dollar == "$" and tonumber(which) or at] or ""

    return kind == "s" and Find(one) or one
  end))
end

local function Whole(text)
  if words[text] then
    return words[text]
  end

  local head = match(text, "^[%a']+") or ""

  for _, key in ipairs({ #head >= 2 and sub(head, 1, 2) or "", "" }) do
    for _, gap in ipairs(gaps[key] or {}) do
      local caught = find(text, gap[6], 1, true) and { match(text, gap[1]) } or NONE

      local other = caught[1] and Fill(gap[2], caught, gap[3] < FEW, gap[4], gap[5])

      if other then
        return other
      end
    end
  end
end

-- a name may stay the way it is, half of a sentence may not
function IsSentence(text)
  local _, small = gsub(" " .. text, "[%s\14\15]%l%l%l%l", "")

  return find(text, "^[%s\14\15]*%l%l") ~= nil or small >= 2
end

-- Cuts a text at a sign and puts the parts together again, each in the other language. nil when none of them is on the list. whole: also when a part that isn't
-- on it reads like a piece of a sentence, because a sentence in two languages is worse than an English one.
local function Parts(text, cut, whole)
  local out, at, some = {}, 1, false

  while true do
    local from, to = find(text, cut, at)
    local part = sub(text, at, from and from - 1 or nil)
    local other = part ~= "" and Find(part, true) or nil

    if whole and not other and IsSentence(part) then
      return nil
    end

    some = some or other ~= nil
    out[#out + 1] = other or part

    if not from then
      break
    end

    out[#out + 1] = sub(text, from, to)
    at = to + 1
  end

  return some and table.concat(out) or nil
end

-- The words for a text with signs in it. strict: nil when there are none, otherwise it comes back the way it was.
function Find(text, strict)
  if not find(text, "%a%a") then
    return not strict and text or nil
  end

  local head, body, tail = match(text, "^([%s\14\15\16\17]*)(.-)([%s\14\15\16\17]*)$")
  local other = pieces[body]

  if other ~= nil then
    return other and head .. other .. tail or not strict and text or nil
  end

  other = Whole(body)

  if not other and find(body, "\n", 1, true) then
    other = Parts(body, "\n+")
  end

  if not other and find(body, "[\14\15\16\17]") then
    other = Parts(body, "[\14\15\16\17]+", true)
  end

  -- two texts next to each other have two spaces between them
  if not other and find(body, "  ", 1, true) then
    other = Parts(body, "%s%s+")
  end

  if not other and find(body, "[%.!%?] ") then
    -- sentence by sentence, each one with its full stop
    local from = find(body, "[%.!%?] ")
    local one, two = Find(sub(body, 1, from), true), Find(sub(body, from + 2), true)

    if (one or not IsSentence(sub(body, 1, from))) and (two or not IsSentence(sub(body, from + 2))) and (one or two) then
      other = (one or sub(body, 1, from)) .. " " .. (two or sub(body, from + 2))
    end
  end

  if not other and find(body, ": ", 1, true) then
    other = Parts(body, ": ", true)
  end

  if not other and find(body, ", ", 1, true) then
    other = Parts(body, ", ", true)
  end

  -- the same words without the full stop at the end, or with one
  if not other and find(body, "[%.:]$") then
    other = Find(sub(body, 1, -2), true)
    other = other and other .. sub(body, -1)
  end

  pieces[body] = other or false

  if other then
    return head .. other .. tail
  end

  return not strict and text or nil
end

-- in the language that's picked
function BN.Tongue(text)
  if not words or type(text) ~= "string" or text == "" then
    return text
  end

  local plain, numbers, codes = Mark(text)
  local other = known[plain]

  if other == nil then
    if count >= MOST then
      known, count, pieces = {}, 0, {}
    end

    other = Find(plain, true) or false
    known[plain], count = other, count + 1

    if not other and BN.Missing then
      BN.Missing(text)
    end
  end

  return other and Unmark(other, numbers, codes) or text
end

-- format() with the words of the language that's picked, for two names that belong together: BN.Speak("%s in %s", boss, dungeon)
function BN.Speak(text, ...)
  return format(forms and forms[text] or text, ...)
end

-- Labels

-- How wide its words would like to be. For that it has no width for a moment, because the game may only count what it shows.
local function Natural(label)
  if label.room > 0 then
    label:Wider(0)
  end

  local wide = label:GetStringWidth()

  if label.room > 0 then
    label:Wider(label.room)
  end

  return wide
end

-- Another size for its letters. Should the game not take that, the label has no letters at all, and then it refuses every word. So it gets back the ones that it came with, and keeps them.
local function Shape(label, font, size, flags)
  label:SetFont(font, size, flags or "")

  if label:GetFont() then
    return true
  end

  label.stiff = true
  label:SetFontObject(label.base or MooSize.Font("GameFontHighlightSmall"))

  return false
end

-- longer words in the same place: smaller letters, instead of three dots at the end
local function Fit(label)
  local font, now, flags = label:GetFont()

  if not font or label.stiff then
    return
  end

  local full = label.full or now
  local wide = label.room > 0 and label.room or label:GetWidth()

  label.full, label.shrunk = full, 1

  if now ~= full and not Shape(label, font, full, flags) then
    return
  end

  if not wide or wide < 8 or not words and not label.one then
    return
  end

  local lines = label.one and 1 or label.high and max(1, floor(label.high / (full + 1.5))) or nil

  if not lines then
    return
  end

  -- where a line breaks something is left over
  local room = lines == 1 and wide - 1 or wide * lines * 0.93
  local size = full

  while size > full * (words and SMALLEST or SMALLER) and Natural(label) > room do
    size = size - 0.5

    if not Shape(label, font, size, flags) then
      return
    end
  end

  label.shrunk = size / full
end

-- how wide the words of a label are in full size
function BN.FullWidth(label)
  return Natural(label) / (label.shrunk or 1)
end

-- Runs something that must not stop what comes after it. "Ideas or bugs?" gets to know about it. Returns whether it went well, and what it returns.
local function Try(run, ...)
  local ok, result = pcall(run, ...)

  if not ok then
    BN.Trouble(result)
  end

  return ok, result
end

-- Whatever goes wrong with the words of one label: the page around it still has to come up, at worst with the English ones.
local function SetText(self, text)
  -- a page that shows the same as a moment ago has nothing to do: told is what the last call has said, in which language and in what room
  if text ~= nil and self.told == text and self.toldIn == words and self.toldAt == self.room and labels[self] then
    return
  end

  local said = text

  labels[self], self.says = true, text or ""
  self.told, self.toldIn, self.toldAt = text, words, self.room

  if words then
    local ok, other = Try(BN.Tongue, text)

    said = ok and other or text
  end

  if not Try(self.Write, self, said) then
    self:SetFontObject(self.base or MooSize.Font("GameFontHighlightSmall"))
    Try(self.Write, self, text)
  end

  if words or self.full or self.one then
    Try(Fit, self)
  end
end

local function SetHeight(self, high)
  self.told = high == self.high and self.told or nil
  self.high = high
  self:High(high)
end

-- other letters need another look at the room
local function SetFontObject(self, font)
  self.told = nil
  self:Letters(font)
end

local function SetWidth(self, wide)
  self.room = wide
  self:Wider(wide)
end

-- Makes a label that knows the languages. one: it never has more than one line. room: its width, or 0 when it's as wide as its words.
function BN.Reads(label, one)
  label.room = label:GetWidth() or 0
  label.Write, label.High, label.Wider, label.one = label.SetText, label.SetHeight, label.SetWidth, one
  label.SetText, label.SetHeight, label.SetWidth = SetText, SetHeight, SetWidth
  label.Letters, label.SetFontObject = label.SetFontObject, SetFontObject

  return label
end

-- what somebody has said or typed stays the way it is
function BN.Verbatim(label, text)
  labels[label], label.says, label.told = nil, nil, nil

  if label.Write then
    label:Write(text)

    if label.one or label.full then
      Try(Fit, label)
    end
  else
    label:SetText(text)
  end
end

-- "Dec 24", or "Thursday, December 24" for a long one, the way each language writes it
-- D is the day of the week, M the month and N the number.
local DAYS = { en = { "M N", "D, M N" }, fr = { "N M", "D N M" }, de = { "N. M", "D, N. M" }, es = { "N M", "D, N de M" } }

function BN.Day(at, long)
  local form = DAYS[BN.opt.lang] or DAYS.en

  return (gsub(form[long and 2 or 1], "%u", { D = BN.Tongue(date("%A", at)), M = BN.Tongue(date(long and "%B" or "%b", at)), N = tostring(tonumber(date("%d", at))) }))
end

-- name: "en", "fr", "de" or "es"
function BN.SetLanguage(name)
  for _, one in ipairs(BN.LANGUAGES) do
    if one[1] == name then
      BN.opt.lang = name
      known, count, pieces = {}, 0, {}

      if one[3] and BN.WORDS then
        Load(one[3])
      else
        words, gaps, forms = nil, nil, nil
      end

      for label in pairs(labels) do
        label.told = nil
        label:SetText(label.says)
      end

      BN.NameKeys()
      BN.Changed()
    end
  end
end

BN.Start(function()
  -- the line at the bottom of the window and its two small windows, too
  if MooHerd then
    MooHerd.Tongue = BN.Tongue
  end

  if BN.opt.lang ~= "en" then
    BN.SetLanguage(BN.opt.lang)
  end
end)
