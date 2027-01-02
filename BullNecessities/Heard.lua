-- Who plays which talents and glyphs. The game shows no talents of others on Ebonhold. But many players of level 80 have another addon that tells them to all others: once a day, and a few
-- minutes after a change. This listens along, at that addon's own door to its hidden channel when you have it, too, or else in the channel itself, see Ear.lua, and keeps by name what it
-- hears. Nobody can be asked for it, so it fills up while one plays, and players with this addon pass on what they have heard, see Relay.lua.
--
-- What's new to the one who says it comes as a whole, everything else as a short sign. The other addon knows what the signs mean for your own class. For the other classes only those can be
-- read that have been heard as a whole once.

local _, BN = ...

local floor, max = math.floor, math.max
local byte, find, format, lower, match, sub = string.byte, string.find, string.format, string.lower, string.match, string.sub

local THEIRS, WORD = BN.OTHER, "T"      -- who says it in the channel, and its word for talents
local LIST = "Talents"                  -- its list of whole trees and glyphs has this name, and the letter of the class
local TREE, GLYPHS = "T", "G"
local DAY = 86400
local HALF = 15                         -- that addon itself only remembers in which half of a month it heard something
local OLD = 45                          -- days until somebody's talents are forgotten
local KEPT, OTHERS = 250, 150           -- players at most, of your class and of each other one
local LONGEST = 32                      -- signs of a whole code at most
local TIDY = 60                         -- after so many new ones the oldest of too many go
local SIGN = 6                          -- so long is a short sign
local PAIR = ",([%w_%-]*),([%w_%-]*)"   -- talents and glyphs next to each other. A sign may have those two characters, too.
local FULL = 115                        -- points of a whole tree at level 80. Only those are told.
local LEAST = 15                        -- a tree has more talents than that. With fewer the game hasn't told all of them yet.
local ROW = 5                           -- points above it that each further row needs
local GLYPH = 2 ^ 24                    -- a glyph's spell has a lower number
local FRESH = 20                        -- seconds until it's counted anew what most of a class have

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
local usual = {}                        -- class and role -> { at, talents, glyphs }: what most of them have

local function Today()
  return floor(time() / DAY)
end

-- class -> "Name:d" -> "day,talents,glyphs", and class -> sign -> the whole one
local function Store(class)
  return BN.Under(BN.Under(BN.db, "heard"), class), BN.Under(BN.Under(BN.db, "signs"), class)
end

local function Keys()
  local theirs = _G[THEIRS]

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

-- the other way around: many small numbers in one long one
local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

local function Fold(list, sizes)
  local digits = {}

  for index, number in ipairs(list) do
    local rest = number

    for place = 1, #digits do
      local all = digits[place] * sizes[index] + rest

      digits[place], rest = all % 62, floor(all / 62)
    end

    while rest > 0 do
      digits[#digits + 1], rest = rest % 62, floor(rest / 62)
    end
  end

  for place, digit in ipairs(digits) do
    digits[place] = sub(DIGITS, digit + 1, digit + 1)
  end

  return table.concat(digits)
end

-- A whole one's sign: FNV-1a, a well-known sum of a text, as six signs. It has 64 bits, but the lowest 36 are enough for that, and those don't depend on the others.
local START, FACTOR, BITS = 19396698917, 435, 2 ^ 36
local ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"

local function Sign(text)
  local sum, sign = START, ""

  for place = 1, #text do
    local low = sum % 256

    sum = (sum - low + bit.bxor(low, byte(text, place))) * FACTOR % BITS
  end

  for _ = 1, SIGN do
    local digit = sum % 64

    sign, sum = sub(ALPHABET, digit + 1, digit + 1) .. sign, (sum - digit) / 64
  end

  return sign
end

-- The game's trees aren't always the ones of the website's calculator. Only players of that class can see that, so those who find a difference tell all others how a tree of theirs looks:
-- BN.db.shapes: class -> tree -> { [what it looks like] = { [name] = day } }. The one that most of them say counts.
local function Told(class, tab)
  local shapes = type(BN.db.shapes) == "table" and BN.db.shapes[class]
  local best, most, last

  for text, names in pairs(type(shapes) == "table" and type(shapes[tab]) == "table" and shapes[tab] or {}) do
    local count, day = 0, 0

    for _, at in pairs(names) do
      count, day = count + 1, max(day, tonumber(at) or 0)
    end

    if not best or count > most or count == most and (day > last or day == last and text < best) then
      best, most, last = text, count, day
    end
  end

  return best
end

-- Until somebody has said it: the trees of Hunters have more in them than the website knows. Worked out from what two of them have said. sure: so many talents are the same as there. Then
-- comes one that has the same place in the game but not on the website, then the website's next one, and rest is everything behind that, as one number. Nobody knows what's in there, so a
-- tree with points in that can't be read.
local ODD = { HUNTER = { [2] = { sure = 19, { rest = 55296 } }, [3] = { sure = 18, { most = 4 }, true, { rest = 18432 } } } }

-- How many ranks each talent of a class has, tree by tree and row by row: { { { row, most, place in a build's text, empty = nobody may have points there }, ... }, ... }, or nil as long as
-- the game hasn't told the ones of your class
local function Layout(class)
  local layout = {}

  for tab, tree in ipairs(BN.Talents.TreesOf(class)) do
    local list, own, told, odd, more = {}, class == BN.class, nil, nil, #tree

    if #tree < LEAST then
      return nil
    end

    told = not own and Told(class, tab)
    odd = not own and not told and ODD[class] and ODD[class][tab] or nil

    if told then
      local places = {}

      for place, talent in ipairs(tree) do
        places[talent.row .. "." .. talent.column] = place
      end

      for row, column, most in string.gmatch(told, "(%w)(%d)(%d)") do
        local place = places[tonumber(row, 36) .. "." .. column]

        -- what the website doesn't have comes behind the others, like in Talents.lua
        if not place then
          more = more + 1
          place = more
        end

        list[#list + 1] = { tonumber(row, 36), tonumber(most), place }
      end
    else
      for place, talent in ipairs(tree) do
        if not odd or place <= odd.sure then
          list[#list + 1] = { talent.row, talent.most, place }
        end
      end

      -- in the order of the game, and not in the one of the builds
      if own then
        table.sort(list, function(a, b)
          local one, two = tree[a[3]], tree[b[3]]

          if one.row ~= two.row then
            return one.row < two.row
          end

          return one.column < two.column
        end)
      end

      local place = odd and odd.sure or 0

      for _, one in ipairs(odd or {}) do
        if one == true then
          place = place + 1
          list[#list + 1] = { tree[place].row, tree[place].most, place }
        elseif one.rest then
          list[#list + 1] = { tree[#tree].row, one.rest - 1, nil, empty = true }
        else
          more = more + 1
          list[#list + 1] = { tree[place + 1].row, one.most, more }
        end
      end
    end

    list.long = more
    layout[tab] = list
  end

  return #layout == 3 and layout or nil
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

    for place = 1, tree.long do
      digits[place] = 0
    end

    for place, talent in ipairs(tree) do
      local rank = ranks[at + place]

      if talent.empty and rank > 0 then
        return nil
      end

      if talent[1] ~= row then
        above, row, here = above + here, talent[1], 0
      end

      if rank > 0 and above < (row - 1) * ROW then
        return nil
      end

      if talent[3] then
        digits[talent[3]] = rank
      end

      here = here + rank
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

-- the whole code that a sign stands for, or nil when nobody has said that one yet
local function Whole(letter, role, kind, text)
  if #text ~= SIGN then
    return text ~= "" and text or nil
  end

  local _, signs = Store(CLASSES[letter])
  local whole = signs[text]

  if type(whole) ~= "string" then
    -- the whole one has the kind, the class and the role in front
    local name = BN.Call(Keys().named, LIST .. letter, text)

    whole = type(name) == "string" and sub(name, 1, 3) == kind .. letter .. role and sub(name, 4) or nil
  end

  return whole
end

-- what a sign or a whole code says, or nil
local function Read(letter, role, kind, text)
  local class = CLASSES[letter]

  text = Whole(letter, role, kind, text)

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
  if #text > SIGN then
    local _, signs = Store(CLASSES[letter])
    local sign = Sign(kind .. letter .. role .. text)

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
function Heard.Listen(sender, text)
  local letter, role, tree, glyphs = match(type(text) == "string" and text or "", "^(%l)(%l):([%w_%-]*),([%w_%-]*)$")
  local class = letter and CLASSES[letter]

  if class and ROLES[role] and type(sender) == "string" and sender ~= "" then
    (Store(class))[sender .. ":" .. role] = format("%d,%s,%s", Today(), Shorten(letter, role, TREE, tree), Shorten(letter, role, GLYPHS, glyphs))
  end
end

-- Everybody whose talents or glyphs can be told as a whole: run(name, letter of the class, letter of the role, day, talents, glyphs), "" for what isn't known
function Heard.Each(run)
  for letter, class in pairs(CLASSES) do
    for key, text in pairs((Store(class))) do
      local name, role = match(key, "^(.+):(%l)$")
      local day, tree, glyphs = match(type(text) == "string" and text or "", "^(%d+)" .. PAIR .. "$")

      if name and day then
        tree, glyphs = Whole(letter, role, TREE, tree) or "", Whole(letter, role, GLYPHS, glyphs) or ""

        if tree ~= "" or glyphs ~= "" then
          run(name, letter, role, tonumber(day), tree, glyphs)
        end
      end
    end
  end
end

-- One of those from somebody else. Only what makes sense is taken, and only when it's newer than what's here. Returns whether it was.
local taken = {}                        -- class -> how many new ones since the last time that it was tidied up

function Heard.Take(name, letter, role, day, tree, glyphs)
  local class, today = CLASSES[letter], Today()

  if not class or not ROLES[role] or not day or day > today + 1 or today - day > OLD then
    return false
  end

  tree = #tree > SIGN and #tree <= LONGEST and Read(letter, role, TREE, tree) and tree or ""
  glyphs = #glyphs > SIGN and #glyphs <= LONGEST and Read(letter, role, GLYPHS, glyphs) and glyphs or ""

  if tree == "" and glyphs == "" then
    return false
  end

  local store, key = (Store(class)), name .. ":" .. role
  -- that also teaches what a sign stands for
  local line = format("%d,%s,%s", day, Shorten(letter, role, TREE, tree), Shorten(letter, role, GLYPHS, glyphs))
  local known = tonumber(match(type(store[key]) == "string" and store[key] or "", "^(%d+),"))

  if known and known >= day then
    return false
  end

  store[key], taken[class] = line, (taken[class] or 0) + 1

  if taken[class] >= TIDY then
    taken[class] = 0
    Clean(class)
  end

  return true
end

-- Your own ones as such an entry: letter of the class, letter of the role, talents, glyphs. nil below level 80 or while points are missing.
function Heard.Own()
  local layout, text = UnitLevel("player") >= 80 and Layout(BN.class), BN.Talents.Mine()
  local ranks, sizes, points = {}, {}, 0

  if not layout or not text then
    return nil
  end

  for tab, tree in ipairs(BN.Talents.Ranks(text, BN.class)) do
    for _, talent in ipairs(layout[tab]) do
      ranks[#ranks + 1], sizes[#sizes + 1] = tree[talent[3]] or 0, talent[2] + 1
      points = points + (tree[talent[3]] or 0)
    end
  end

  local role, glyphs = BN.Know.MyRole(), BN.Glyphs.Mine()

  if points ~= FULL or not role then
    return nil
  end

  return LETTERS[BN.class], sub(BN.Api.Role(role), 1, 1), Fold(ranks, sizes), glyphs and Fold(glyphs, { GLYPH, GLYPH, GLYPH, GLYPH, GLYPH, GLYPH }) or ""
end

-- The trees of your class that look different in the game than on the website: { { letter of the class, tree, what it looks like }, ... }
function Heard.Shapes()
  local list = {}

  for tab = 1, #BN.Talents.Trees() do
    local here, there = BN.Talents.Shape(BN.class, tab), BN.Talents.Shape(BN.class, tab, true)

    if here and there and here ~= there then
      list[#list + 1] = { LETTERS[BN.class], tab, here }
    end
  end

  return list
end

-- Somebody says how a tree of his class looks. Returns whether that needs no saying again: it's something that a tree can look like, and for your own class it's what you see, too.
local SHAPES, VOICES = 4, 12            -- so many different ones, and so many names for each

function Heard.TakeShape(name, letter, tab, text)
  local class, last, count = CLASSES[letter], 0, 0

  if class == BN.class then
    return text == BN.Talents.Shape(class, tab)
  elseif not class or #text % 3 ~= 0 then
    return false
  end

  for row, column, most in string.gmatch(text, "(.)(.)(.)") do
    local now = tonumber(row, 36)

    if not now or now < 1 or now > 13 or not find(column, "[1-4]") or not find(most, "[1-5]") or now * 10 + column <= last then
      return false
    end

    last, count = now * 10 + column, count + 1
  end

  if count < LEAST or count > 40 then
    return false
  end

  local shapes = BN.Under(BN.Under(BN.Under(BN.db, "shapes"), class), tab)
  local before, others, voices = Told(class, tab), 0, 0

  for _ in pairs(shapes) do
    others = others + 1
  end

  if not shapes[text] and others >= SHAPES then
    return false
  end

  shapes[text] = shapes[text] or {}

  for _ in pairs(shapes[text]) do
    voices = voices + 1
  end

  if shapes[text][name] or voices < VOICES then
    shapes[text][name] = Today()
  end

  -- what couldn't be read before may be readable now
  if Told(class, tab) ~= before then
    ready, usual = {}, {}
    BN.Changed()
  end

  return true
end

-- what the other addon itself remembers of the players of your class, from before this one was listening
local function Theirs(letter)
  local list = _G[THEIRS .. "DB"]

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

-- how far two trees are from each other, in points
local function Far(a, b)
  local others, far, tab = {}, 0, 0

  for tree in string.gmatch(b .. "-", "([^-]*)%-") do
    others[#others + 1] = tree
  end

  for tree in string.gmatch(a .. "-", "([^-]*)%-") do
    tab = tab + 1

    for place = 1, math.max(#tree, #(others[tab] or "")) do
      far = far + math.abs((tonumber(sub(tree, place, place)) or 0) - (tonumber(sub(others[tab] or "", place, place)) or 0))
    end
  end

  return far
end

-- What most players of a class with a role have: { talents, n = so many have exactly these, of = so many have told theirs }. When no two of them are the same it's the one that's closest to all
-- others. And the glyphs that they have in: { glyphs = the three major and three minor ones that most of them have, 0 where there's none, counts = how many of them have each one, of = so many have told
-- theirs, every = all major ones and all minor ones, with how many have each: { { [spell] = count }, { ... } } }. Either is nil as long as nobody has told any that can be read. role: "tank", "healer" or "dps"
function Heard.Usual(class, role)
  local letter, key = LETTERS[class], tostring(class) .. tostring(role)

  if usual[key] and GetTime() - usual[key].at < FRESH then
    return usual[key].talents, usual[key].glyphs
  end

  local counts, all, singles = { {}, {} }, { 0, 0 }, { {}, {} }

  local function Add(which, one, n)
    for place, spell in ipairs(which == 2 and one or {}) do
      local kind = singles[place <= 3 and 1 or 2]

      kind[spell] = spell > 0 and (kind[spell] or 0) + n or nil
    end

    if one then
      local name = which == 1 and one or table.concat(one, ".")

      counts[which][name] = counts[which][name] or { one, 0 }
      counts[which][name][2], all[which] = counts[which][name][2] + n, all[which] + n
    end
  end

  local store = letter and (Store(class)) or {}

  for sign, word in pairs(letter and ROLES or {}) do
    for name, text in pairs(word == role and store or {}) do
      local others = sub(name, -2) == ":" .. sign and sub(name, 1, -3) ~= BN.name
      local _, tree, glyphs = match(others and type(text) == "string" and text or "", "^(%d+)" .. PAIR .. "$")

      if tree then
        Add(1, Read(letter, sign, TREE, tree), 1)
        Add(2, Read(letter, sign, GLYPHS, glyphs), 1)
      end
    end
  end

  local best = { at = GetTime() }

  for which, field in ipairs({ "talents", "glyphs" }) do
    -- the other addon has counted for your own class, too, and it may have been there for longer
    local theirs, told = class == BN.class and BN.Api[which == 1 and "Trees" or "GlyphSets"]() or {}, 0

    for _, one in ipairs(theirs) do
      told = told + (one.role == role and one.n or 0)
    end

    if told > all[which] then
      counts[which], all[which], singles = {}, 0, which == 2 and { {}, {} } or singles

      for _, one in ipairs(theirs) do
        Add(which, one.role == role and one[field] or nil, one.n)
      end
    end

    -- nobody yet: a few were known when this addon was made
    local kept = all[which] == 0 and BN.PLAYED and BN.PLAYED[class] and BN.PLAYED[class][role]

    for _, one in ipairs(kept and kept[field] or {}) do
      Add(which, which == 1 and BN.Talents.Mend(one) or which == 2 and one, 1)
    end

    for name, one in pairs(which == 1 and counts[1] or {}) do
      local now, far = best[field], 0

      if not now or one[2] >= now.n then
        for _, other in pairs(one[2] == 1 and counts[1] or {}) do
          far = far + Far(one[1], other[1])
        end

        if not now or one[2] > now.n or far < now.far or far == now.far and name < now.name then
          best[field] = { [field] = one[1], n = one[2], of = all[1], name = name, far = far }
        end
      end
    end
  end

  -- glyphs are counted one by one, because hardly two players have all six the same
  best.glyphs = all[2] > 0 and { glyphs = {}, counts = {}, of = all[2], every = singles } or nil

  for half = 1, best.glyphs and 2 or 0 do
    local order = {}

    for spell in pairs(singles[half]) do
      order[#order + 1] = spell
    end

    table.sort(order, function(a, b)
      if singles[half][a] ~= singles[half][b] then
        return singles[half][a] > singles[half][b]
      end

      return a < b
    end)

    for place = half * 3 - 2, half * 3 do
      local spell = order[place - half * 3 + 3]

      best.glyphs.glyphs[place], best.glyphs.counts[place] = spell or 0, spell and singles[half][spell] or 0
    end
  end

  usual[key] = best

  return best.talents, best.glyphs
end

-- "talents 0/13/58 and glyphs"
function Heard.Words(one)
  return one.talents and format(one.glyphs and "talents %s and glyphs" or "talents %s", (BN.Talents.Short(one.talents))) or "glyphs"
end

BN.On("PLAYER_LOGIN", function()
  local theirs = _G[THEIRS]
  local channel = type(theirs) == "table" and type(theirs.Channel) == "table" and theirs.Channel or {}

  -- an older one has no such word, then nothing ever comes
  if type(channel.on) == "function" then
    pcall(channel.on, THEIRS, WORD, function(sender, text) BN.Safe(Heard.Listen, sender, text) end)
  end
end)

BN.Start(function()
  for _, class in pairs(CLASSES) do
    Clean(class)
  end

  -- What some players had said when this addon was made. The game needs a moment until it tells the trees of your own class.
  BN.After(8, function()
    for _, text in ipairs(BN.TOLD or {}) do
      local name, letter, role, day, tree, glyphs = match(text, "^([^,]+),(%l),(%l),(%d+),(%w*),(%w*)$")

      if name and name ~= BN.name then
        Heard.Take(name, letter, role, tonumber(day), tree, glyphs)
      end
    end
  end)
end)
