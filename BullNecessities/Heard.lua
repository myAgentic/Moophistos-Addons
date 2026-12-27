-- Who plays which talents and glyphs. The game shows no talents of others on Ebonhold. But since version 3.3.0 every player of level 80 whose EbonAPI has its part EbonSpecs on tells
-- them to all others: once a day, and a few minutes after a change. This listens along at EbonAPI's own door to its hidden channel, sends nothing, and keeps by name what it hears.
-- Nobody can be asked for it, so it fills up while one plays.
--
-- What's new to the one who says it comes as a whole, everything else as a short sign. EbonAPI knows what the signs mean for your own class. For the other classes only those can be read
-- that have been heard as a whole once.

local _, BN = ...

local floor = math.floor
local byte, format, lower, match, sub = string.byte, string.format, string.lower, string.match, string.sub

local THEIRS, WORD = "EbonAPI", "T"     -- who says it in the channel, and its word for talents
local LIST = "Talents"                  -- its list of whole trees and glyphs has this name, and the letter of the class
local TREE, GLYPHS = "T", "G"
local DAY = 86400
local HALF = 15                         -- EbonAPI itself only remembers in which half of a month it heard something
local OLD = 45                          -- days until somebody's talents are forgotten
local KEPT, OTHERS = 250, 80            -- players at most, of your class and of each other one
local SIGN = 6                          -- so long is a short sign
local PAIR = ",([%w_%-]*),([%w_%-]*)"   -- talents and glyphs next to each other. A sign may have those two characters, too.
local FULL = 115                        -- points of a whole tree at level 80. Only those are told.
local ROW = 5                           -- points above it that each further row needs
local GLYPH = 2 ^ 24                    -- a glyph's spell has a lower number

local CLASSES = { w = "WARRIOR", p = "PALADIN", h = "HUNTER", r = "ROGUE", i = "PRIEST", k = "DEATHKNIGHT", s = "SHAMAN", m = "MAGE", l = "WARLOCK", d = "DRUID" }
local ROLES = { t = "tank", h = "healer", d = "dps" }
local LETTERS = {}

for letter, class in pairs(CLASSES) do
  LETTERS[class] = letter
end

-- 62 signs for the numbers 0 to 61
local value = {}

for _, range in ipairs({ { "0", 10, 0 }, { "A", 26, 10 }, { "a", 26, 36 } }) do
  for step = 0, range[2] - 1 do
    value[byte(range[1]) + step] = range[3] + step
  end
end

local Heard = {}

BN.Heard = Heard

local ready = {}                        -- a code -> what's in it, false when it makes no sense

local function Today()
  return floor(time() / DAY)
end

-- class -> "Name:d" -> "day,talents,glyphs", and class -> sign -> the whole one
local function Store(class)
  return BN.Under(BN.Under(BN.db, "heard"), class), BN.Under(BN.Under(BN.db, "signs"), class)
end

local function Keys()
  local theirs = _G.EbonAPI

  return type(theirs) == "table" and type(theirs.Keys) == "table" and theirs.Keys or {}
end

-- One long number that holds many small ones: each in a system of its own size, the last one lowest. sizes: how many values each of them can have.
-- Returns them, or nil when the text isn't such a number.
local function Unfold(code, sizes)
  local digits, list = {}, {}

  for place = 1, #code do
    digits[place] = value[byte(code, place)]

    if not digits[place] then
      return nil
    end
  end

  for index = #sizes, 1, -1 do
    local rest = 0

    -- the first sign of the text is the lowest digit
    for place = #digits, 1, -1 do
      local all = rest * 62 + digits[place]

      digits[place] = floor(all / sizes[index])
      rest = all - digits[place] * sizes[index]
    end

    list[index] = rest
  end

  for _, digit in ipairs(digits) do
    if digit > 0 then
      return nil
    end
  end

  return list
end

-- How many ranks each talent of a class has, tree by tree and row by row: { { { row, most }, ... }, ... }. The game knows the ones of your class, and those of whom you inspect.
local function Layout(class)
  local layout = {}

  if class == BN.class then
    for tab, tree in ipairs(BN.Talents.Trees()) do
      layout[tab] = {}

      for place, talent in ipairs(tree) do
        layout[tab][place] = { talent.row, talent.most }
      end
    end
  else
    for tree in string.gmatch(tostring(BN.Under(BN.db, "layouts")[class] or ""), "[^%-]+") do
      local list = {}

      for row, most in string.gmatch(tree, "(%w)(%d)") do
        list[#list + 1] = { tonumber(row, 16), tonumber(most) }
      end

      layout[#layout + 1] = list
    end
  end

  return #layout == 3 and layout or nil
end

-- while somebody is inspected the game knows the trees of that class, only without the points
function Heard.Learn(class)
  local layouts, trees = BN.Under(BN.db, "layouts"), {}

  if class == BN.class or not LETTERS[class] or layouts[class] then
    return
  end

  for tab = 1, 3 do
    local list = {}

    for index = 1, GetNumTalents(tab, true, false) or 0 do
      local name, _, row, column, _, most = GetTalentInfo(tab, index, true, false)

      if name and row and column and most then
        list[#list + 1] = { row * 10 + column, format("%X%d", row, most) }
      end
    end

    if #list < 15 then
      return
    end

    table.sort(list, function(a, b) return a[1] < b[1] end)

    for index, one in ipairs(list) do
      list[index] = one[2]
    end

    trees[tab] = table.concat(list)
  end

  layouts[class] = table.concat(trees, "-")
end

-- the talents in a code, written like in a build. Whatever isn't a tree that one can really have isn't one.
local function Talents(class, code)
  local layout, sizes = Layout(class), {}

  for _, tree in ipairs(layout or {}) do
    for _, talent in ipairs(tree) do
      sizes[#sizes + 1] = talent[2] + 1
    end
  end

  local ranks = layout and Unfold(code, sizes)

  if not ranks then
    return nil
  end

  local parts, at, points = {}, 0, 0

  for tab, tree in ipairs(layout) do
    local digits, above, row, here = {}, 0, 1, 0

    for place, talent in ipairs(tree) do
      local rank = ranks[at + place]

      if talent[1] ~= row then
        above, row, here = above + here, talent[1], 0
      end

      if rank > 0 and above < (row - 1) * ROW then
        return nil
      end

      digits[place], here = rank, here + rank
    end

    parts[tab], at, points = table.concat(digits), at + #tree, points + above + here
  end

  return points == FULL and BN.Talents.Mend(table.concat(parts, "-")) or nil
end

local function Glyphs(code)
  local spells = Unfold(code, { GLYPH, GLYPH, GLYPH, GLYPH, GLYPH, GLYPH })

  for _, spell in ipairs(spells or {}) do
    if not GetSpellInfo(spell) then
      return nil
    end
  end

  return spells and BN.Glyphs.Mend(spells)
end

-- what a sign or a whole code says, or nil
local function Read(letter, role, kind, text)
  local class = CLASSES[letter]

  if text == "" then
    return nil
  elseif #text == SIGN then
    local _, signs = Store(class)
    local whole = signs[text]

    if type(whole) ~= "string" then
      -- the whole one has the kind, the class and the role in front
      local name = BN.Call(Keys().named, LIST .. letter, text)

      whole = type(name) == "string" and sub(name, 1, 3) == kind .. letter .. role and sub(name, 4) or nil
    end

    text = whole
  end

  if not text then
    return nil
  end

  local key = kind .. letter .. text

  if ready[key] == nil then
    -- without the trees of that class nobody can say yet
    if kind == TREE and not Layout(class) then
      return nil
    end

    ready[key] = (kind == TREE and Talents(class, text) or kind == GLYPHS and Glyphs(text)) or false
  end

  return ready[key] or nil
end

-- a whole one gets its sign, so that it's known when somebody says only that
local function Shorten(letter, role, kind, text)
  local sign = #text > SIGN and BN.Call(Keys().ref, kind .. letter .. role .. text)

  if type(sign) == "string" and #sign == SIGN then
    local _, signs = Store(CLASSES[letter])

    signs[sign] = text
    text = sign
  end

  return text
end

-- What's too old goes, then the oldest of too many, and at last the signs that nobody uses any more
local function Clean(class)
  local store, signs = Store(class)
  local list, used = {}, {}

  for key, text in pairs(store) do
    local day, tree, glyphs = match(type(text) == "string" and text or "", "^(%d+)" .. PAIR .. "$")

    if not day or Today() - tonumber(day) > OLD then
      store[key] = nil
    else
      list[#list + 1] = { key, tonumber(day), tree, glyphs }
    end
  end

  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  for index, one in ipairs(list) do
    if index > (class == BN.class and KEPT or OTHERS) then
      store[one[1]] = nil
    else
      used[one[3]], used[one[4]] = true, true
    end
  end

  for sign in pairs(signs) do
    signs[sign] = used[sign] and signs[sign] or nil
  end
end

-- One line of the channel: the letters of class and role, the talents and the glyphs
local function Listen(sender, text)
  local letter, role, tree, glyphs = match(type(text) == "string" and text or "", "^(%l)(%l):([%w_%-]*),([%w_%-]*)$")
  local class = letter and CLASSES[letter]

  if class and ROLES[role] and type(sender) == "string" and sender ~= "" then
    (Store(class))[sender .. ":" .. role] = format("%d,%s,%s", Today(), Shorten(letter, role, TREE, tree), Shorten(letter, role, GLYPHS, glyphs))
  end
end

-- what EbonAPI itself remembers of the players of your class, from before this addon was listening
local function Theirs(letter)
  local list = _G.EbonAPIDB

  for _, step in ipairs({ "addons", THEIRS, "account", "voices", letter }) do
    list = type(list) == "table" and list[step] or nil
  end

  return type(list) == "table" and list or {}
end

-- What somebody plays, as far as it's known: { name, class, role = "tank", "healer" or "dps", day = number of the day, or nil, talents = like in a build, glyphs = { six spells } }, or nil.
-- class: when it isn't known, all of them are looked through. role: this one, or the one that was heard last.
function Heard.Of(name, class, role)
  local best

  if not name or name == "" then
    return nil
  end

  for letter, other in pairs(CLASSES) do
    if not class or other == class then
      for sign, word in pairs(ROLES) do
        local key = name .. ":" .. sign
        local own, theirs = (Store(other))[key], other == BN.class and Theirs(letter)[key]
        local day, tree, glyphs = match(type(own) == "string" and own or "", "^(%d+)" .. PAIR .. "$")

        if not day then
          tree, glyphs, day = match(type(theirs) == "string" and "," .. theirs or "", "^" .. PAIR .. ",(%d+)$")
          own, day = nil, day and tonumber(day) * HALF
        end

        if day and (not role or role == word) then
          local one = { name = name, class = other, role = word, day = own and tonumber(day) or nil, talents = Read(letter, sign, TREE, tree), glyphs = Read(letter, sign, GLYPHS, glyphs), at =
            tonumber(day) }

          if (one.talents or one.glyphs) and (not best or one.at > best.at) then
            best = one
          end
        end
      end
    end
  end

  return best
end

-- "talents 0/13/58 and glyphs"
function Heard.Words(one)
  return one.talents and format(one.glyphs and "talents %s and glyphs" or "talents %s", (BN.Talents.Short(one.talents))) or "glyphs"
end

BN.On("PLAYER_LOGIN", function()
  local theirs = _G.EbonAPI
  local channel = type(theirs) == "table" and type(theirs.Channel) == "table" and theirs.Channel or {}

  -- An older EbonAPI has no such word, then nothing ever comes
  if type(channel.on) == "function" then
    pcall(channel.on, THEIRS, WORD, function(sender, text) BN.Safe(Listen, sender, text) end)
  end
end)

BN.Start(function()
  for _, class in pairs(CLASSES) do
    Clean(class)
  end
end)
