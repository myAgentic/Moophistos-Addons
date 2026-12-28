-- Glyphs: three major and three minor ones. A build can say which, and this knows whether you have them in, in your bags, or not at all. A glyph and
-- the item that brings it have the same name, so no list of them is needed. They only ever come from players who have them in: nothing is made up here.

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

-- Up to 1.3.1 a build without glyphs got the usual ones of the plain game, for each class and tree. Nobody on Ebonhold had told those. So whoever still has them in a build of his, or gets such a build
-- from somebody, loses them again.
local FILLED = {
  ["54810.54811.65243.57857.57858.57862"] = true, ["54815.54818.63055.57855.57857.59219"] = true, ["54824.62970.62971.57855.57857.59219"] = true,
  ["54828.54830.54845.57855.57857.62135"] = true, ["54922.54934.56416.57937.57947.57955"] = true, ["54929.56416.63223.57937.57947.57955"] = true,
  ["54937.54940.63218.57937.57947.57955"] = true, ["55437.55439.63279.58059.58063.59289"] = true, ["55450.55451.63271.58063.59289.62132"] = true,
  ["55451.55453.63280.58063.59289.62132"] = true, ["55672.55679.63235.57985.58009.58228"] = true, ["55674.55675.55680.57985.58009.58228"] = true,
  ["55687.55689.63229.58009.58015.58228"] = true, ["56235.56242.63320.58070.58094.58107"] = true, ["56246.63320.70947.58070.58094.58107"] = true,
  ["56363.56382.62210.57925.57927.62126"] = true, ["56368.56382.63091.57925.57927.62126"] = true, ["56370.56382.70937.57925.57927.62126"] = true,
  ["56801.56802.63256.58033.58038.58039"] = true, ["56801.63252.63256.58033.58038.58039"] = true, ["56826.56830.56832.57866.57870.57903"] = true,
  ["56826.56832.63067.57866.57870.57903"] = true, ["56832.63067.63068.57866.57870.57903"] = true, ["58370.58357.58367.58095.58096.58097"] = true,
  ["58375.63326.58388.58096.58097.58098"] = true, ["58385.58368.58367.58095.58096.58097"] = true, ["58613.58669.63334.58640.58680.60200"] = true,
  ["58629.58631.58686.58680.59309.60200"] = true, ["58647.58671.63334.58680.59309.60200"] = true, ["59336.63330.63334.58680.59309.60200"] = true,
  ["63249.63256.63268.58033.58038.58039"] = true, ["63302.63320.70947.58070.58094.58107"] = true,
}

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

-- are these the ones that an older version had filled in?
function Glyphs.Filled(list)
  return list ~= nil and FILLED[table.concat(list, ".")] == true
end

function Glyphs.Name(spell)
  return GetSpellInfo(spell) or "Glyph " .. spell
end

-- What others of the same class and role really have in, for a build that doesn't say any glyphs: { glyphs = six spells, the most used first, 0 where there's none, counts = how many of them have each one,
-- of = how many have told theirs }, or nil when nobody has. It's only to look at and never goes into the build.
function Glyphs.Others(build)
  local _, theirs = BN.Heard.Usual(build.class, BN.Api.Role(build.role))

  return theirs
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
