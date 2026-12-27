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
