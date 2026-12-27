-- Glyphs: three major and three minor ones. A build can say which, and this knows whether you have them in, in your bags, or not at all. A glyph and
-- the item that brings it have the same name, so no list of them is needed.

local _, BN = ...

local floor = math.floor

local SOCKETS, MAJOR = 6, 1

local Glyphs = {}

BN.Glyphs = Glyphs

local function Group()
  return GetActiveTalentGroup and GetActiveTalentGroup(false, false) or 1
end

-- the spells in your sockets, the three major ones first: { 54824, 0, ... }, 0 for an empty place. nil without any.
function Glyphs.Mine()
  local kinds, any = { {}, {} }, false

  for socket = 1, GetGlyphSocketInfo and SOCKETS or 0 do
    local on, kind, spell = GetGlyphSocketInfo(socket, Group())
    local list = on and kinds[kind == MAJOR and 1 or 2]

    if list and spell then
      list[#list + 1], any = spell, true
    end
  end

  if not any then
    return nil
  end

  local list = {}

  for half = 1, 2 do
    table.sort(kinds[half])

    for place = 1, 3 do
      list[#list + 1] = kinds[half][place] or 0
    end
  end

  return list
end

-- six numbers from anywhere in order, or nil when there's no glyph among them
function Glyphs.Mend(list)
  local mended, any = {}, false

  for place = 1, SOCKETS do
    local spell = floor(tonumber(type(list) == "table" and list[place]) or 0)

    spell = spell > 0 and spell < 2 ^ 24 and spell or 0
    mended[place], any = spell, any or spell > 0
  end

  return any and mended or nil
end

function Glyphs.Name(spell)
  return GetSpellInfo(spell) or "Glyph " .. spell
end

-- What players of Wrath usually have, for each of the three talent trees: three major and three minor ones. It's only shown while nobody has told what he has on Ebonhold, and it says so.
local USUAL = {
  WARRIOR = { { 58385, 58368, 58367, 58095, 58096, 58097 }, { 58370, 58357, 58367, 58095, 58096, 58097 }, { 58375, 63326, 58388, 58096, 58097, 58098 } },
  PALADIN = { { 54937, 54940, 63218, 57937, 57947, 57955 }, { 54929, 56416, 63223, 57937, 57947, 57955 }, { 54922, 54934, 56416, 57937, 57947, 57955 } },
  HUNTER = { { 56826, 56830, 56832, 57866, 57870, 57903 }, { 56826, 56832, 63067, 57866, 57870, 57903 }, { 56832, 63067, 63068, 57866, 57870, 57903 } },
  ROGUE = { { 63249, 63256, 63268, 58033, 58038, 58039 }, { 56801, 63252, 63256, 58033, 58038, 58039 }, { 56801, 56802, 63256, 58033, 58038, 58039 } },
  PRIEST = { { 55672, 55679, 63235, 57985, 58009, 58228 }, { 55674, 55675, 55680, 57985, 58009, 58228 }, { 55687, 55689, 63229, 58009, 58015, 58228 } },
  DEATHKNIGHT = { { 59336, 63330, 63334, 58680, 59309, 60200 }, { 58647, 58671, 63334, 58680, 59309, 60200 }, { 58629, 58631, 58686, 58680, 59309, 60200 } },
  SHAMAN = { { 55451, 55453, 63280, 58063, 59289, 62132 }, { 55450, 55451, 63271, 58063, 59289, 62132 }, { 55437, 55439, 63279, 58059, 58063, 59289 } },
  MAGE = { { 56363, 56382, 62210, 57925, 57927, 62126 }, { 56368, 56382, 63091, 57925, 57927, 62126 }, { 56370, 56382, 70937, 57925, 57927, 62126 } },
  WARLOCK = { { 63302, 63320, 70947, 58070, 58094, 58107 }, { 56246, 63320, 70947, 58070, 58094, 58107 }, { 56235, 56242, 63320, 58070, 58094, 58107 } },
  DRUID = { { 54828, 54830, 54845, 57855, 57857, 62135 }, { 54815, 54818, 63055, 57855, 57857, 59219 }, { 54824, 62970, 62971, 57855, 57857, 59219 } },
}
-- the two trees that can also hold the front line, and what's usual for that
local TANKS = { DEATHKNIGHT = { 58613, 58669, 63334, 58640, 58680, 60200 }, DRUID = { 54810, 54811, 65243, 57857, 57858, 57862 } }
-- without talents: the tree for a role
local TREES = { tank = { WARRIOR = 3, PALADIN = 2, DEATHKNIGHT = 1, DRUID = 2 }, healer = { PALADIN = 1, PRIEST = 2, SHAMAN = 3, DRUID = 3 }, dps = { WARRIOR = 2, PALADIN = 3, HUNTER = 2, ROGUE = 2, PRIEST = 3, DEATHKNIGHT =
  2, SHAMAN = 1, MAGE = 2, WARLOCK = 1, DRUID = 1 } }

-- the tree with the most points in it. Talents are three rows of digits with a dash between them.
local function Tree(build, role)
  local best, most, tree = nil, 0, 0

  for digits in string.gmatch((build.talents or "") .. "-", "(%d*)%-") do
    local points = 0

    tree = tree + 1

    for digit in string.gmatch(digits, "%d") do
      points = points + digit
    end

    if points > most then
      best, most = tree, points
    end
  end

  return best and best <= 3 and best or TREES[role][build.class] or 1
end

-- Glyphs for a build that doesn't say any, and a sentence on where they're from: what most players of this class and role have, or the usual ones of the game. The first one is nil when there are none.
function Glyphs.Guess(build)
  local role = BN.Api.Role(build.role)
  local _, theirs = BN.Heard.Usual(build.class, role)

  if theirs and theirs.glyphs then
    return theirs.glyphs, theirs.n > 1 and BN.Speak("Not known. The most used ones for this role: %d of %d have these.", theirs.n, theirs.of) or BN.Tongue("Not known. These are from another player of this role.")
  end

  local list = role == "tank" and TANKS[build.class] or USUAL[build.class] and USUAL[build.class][Tree(build, role)]

  return list, list and BN.Tongue("Nobody has told yet. These are the usual ones of the game, Ebonhold's own ones aren't among them.")
end

-- the glyphs to show for any build, and that sentence, or nil when they're its own
function Glyphs.Of(build)
  if build.glyphs then
    return build.glyphs, build.from and build.from.glyphs
  end

  return Glyphs.Guess(build)
end

-- "in" when it's in one of your sockets, "bag" when you have it with you, or nil
function Glyphs.State(spell)
  for socket = 1, GetGlyphSocketInfo and SOCKETS or 0 do
    if select(3, GetGlyphSocketInfo(socket, Group())) == spell then
      return "in"
    end
  end

  return (GetItemCount(Glyphs.Name(spell)) or 0) > 0 and "bag" or nil
end

-- the socket for the glyph at this place of a list: an empty one of its kind, or else one with a glyph that isn't on the list
function Glyphs.Socket(place, list)
  local wanted, best = {}, nil

  for _, spell in ipairs(list) do
    wanted[spell] = true
  end

  for socket = 1, GetGlyphSocketInfo and SOCKETS or 0 do
    local on, kind, spell = GetGlyphSocketInfo(socket, Group())

    if on and (kind == MAJOR) == (place <= 3) then
      if not spell then
        return socket
      elseif not wanted[spell] then
        best = best or socket
      end
    end
  end

  return best
end

-- What a click on a glyph in the bags does. Using an item takes a click of yours, so this belongs to a button of the game's own kind.
function Glyphs.Macro(place, list)
  local socket = Glyphs.Socket(place, list)

  return socket and "/use " .. Glyphs.Name(list[place]) .. "\n/click GlyphFrameGlyph" .. socket or nil
end

for _, event in ipairs({ "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED" }) do
  BN.On(event, function() BN.Changed() end)
end
