-- Glyphs: three major and three minor ones. A build can say which, and this knows whether you have them in, in your bags, in the bank, or not at all. What there is for a class stands in Data/Glyphs.lua.
-- What a build says comes from players who have them in, or from a click of yours: nothing is made up here.

local _, BN = ...

local floor, max = math.floor, math.max

local SOCKETS, MAJOR = 6, 1
local THEIRS = 9500000                  -- Ebonhold has changed some of them. Those have the old number with this on top.
local WHEEL = "Trade_Engineering"       -- the picture that the game has for every glyph

local Glyphs = {}

BN.Glyphs = Glyphs

local function Group()
  return GetActiveTalentGroup and GetActiveTalentGroup(false, false) or 1
end

local every = {}                        -- class -> { list, by = { [spell] = the same ones } }

-- All glyphs of a class: { { spell, item, kind = 1 major, 2 minor, level, icon }, ... }, and the same ones by their spell
function Glyphs.All(class)
  if not every[class] then
    local list, by = {}, {}

    for spell, item, kind, level, icon in string.gmatch(BN.GLYPHS[class] or "", "(%d+),(%d+),(%d),(%d+),([^;]*)") do
      local one = { spell = tonumber(spell), item = tonumber(item), kind = tonumber(kind), level = tonumber(level), icon = "Interface\\Icons\\" .. icon }

      list[#list + 1], by[one.spell] = one, one
    end

    every[class] = { list = list, by = by }
  end

  return every[class].list, every[class].by
end

-- what's known of a glyph, or nil
function Glyphs.Info(spell, class)
  local _, by = Glyphs.All(class)

  return by[spell] or by[spell - THEIRS]
end

-- the picture of what it's about
function Glyphs.Icon(spell, class)
  local info, icon = Glyphs.Info(spell, class), select(3, GetSpellInfo(spell))

  return info and info.icon or icon and not string.find(icon, WHEEL, 1, true) and icon or "Interface\\Icons\\INV_Inscription_Tradeskill01"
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

  return Glyphs.Own(list)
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

-- Somebody can really want six that an older version had filled in, and they'd be gone again. In another order they stay, for everybody who gets this build, too.
function Glyphs.Own(list)
  if Glyphs.Filled(list) then
    list[1], list[2] = list[2], list[1]
  end

  return list
end

function Glyphs.Name(spell)
  return GetSpellInfo(spell) or "Glyph " .. spell
end

-- without the words that all of them begin with, as far as the language has them in front
function Glyphs.Short(spell)
  local name = Glyphs.Name(spell)

  return (string.gsub(string.match(name, "^Glyph of (.+)$") or name, "^the (%u)", "%1"))
end

-- the same glyph? Ebonhold's own one has another number, but the same name.
function Glyphs.Same(one, other)
  return one == other or one > 0 and other > 0 and Glyphs.Name(one) == Glyphs.Name(other)
end

-- where it is in a list, or nil
function Glyphs.Place(list, spell)
  for place = 1, list and spell > 0 and SOCKETS or 0 do
    if Glyphs.Same(list[place] or 0, spell) then
      return place
    end
  end

  return nil
end

-- Puts a glyph at a place of a build, 0 leaves that one open. One that's at another place already changes places with what was here.
function Glyphs.Pick(build, place, spell)
  local list = {}

  for index = 1, SOCKETS do
    list[index] = build.glyphs and build.glyphs[index] or 0
  end

  local before = Glyphs.Place(list, spell)

  if before then
    list[before] = list[place]
  end

  list[place] = spell
  Glyphs.Take(build, list)
end

-- these six are the ones of a build of yours from now on
function Glyphs.Take(build, list)
  list = Glyphs.Mend(list)
  build.glyphs = list and Glyphs.Own(list)

  if type(build.from) == "table" then
    build.from.glyphs = nil
  end

  BN.Touch(build)
end

-- What others of the same class and role really have in, for a build that doesn't say any glyphs: { glyphs = six spells, the most used first, 0 where there's none, counts = how many of them have each one,
-- of = how many have told theirs }, or nil when nobody has. It's only to look at and never goes into the build.
function Glyphs.Others(build)
  local _, theirs = BN.Heard.Usual(build.class, BN.Api.Role(build.role))

  return theirs
end

-- how many you have of it, and whether that's with the bank
local function Having(spell, bank)
  local info = Glyphs.Info(spell, BN.class)

  return max(GetItemCount(Glyphs.Name(spell), bank) or 0, info and GetItemCount(info.item, bank) or 0)
end

-- "in" when it's in one of your sockets, "bag" when you have it with you, "bank" when it lies there, or nil
function Glyphs.State(spell)
  for socket = 1, GetGlyphSocketInfo and SOCKETS or 0 do
    if Glyphs.Same(select(3, GetGlyphSocketInfo(socket, Group())) or 0, spell) then
      return "in"
    end
  end

  return Having(spell) > 0 and "bag" or Having(spell, true) > 0 and "bank" or nil
end

-- the name of the item, for the auction house
function Glyphs.Item(spell)
  local info = Glyphs.Info(spell, BN.class)

  return info and GetItemInfo(info.item) or Glyphs.Name(spell)
end

-- the socket for the glyph at this place of a list: an empty one of its kind, or else one with a glyph that isn't on the list
function Glyphs.Socket(place, list)
  local best

  for socket = 1, GetGlyphSocketInfo and SOCKETS or 0 do
    local on, kind, spell = GetGlyphSocketInfo(socket, Group())

    if on and (kind == MAJOR) == (place <= 3) then
      if not spell then
        return socket
      elseif not Glyphs.Place(list, spell) then
        best = best or socket
      end
    end
  end

  return best
end

-- What a click on a glyph in the bags does. Using an item takes a click of yours, so this belongs to a button of the game's own kind. Its second line clicks on the game's own socket, and that one is only
-- there once the game has loaded its glyph window.
function Glyphs.Macro(place, list)
  local socket, spell = Glyphs.Socket(place, list), list[place]
  local info = Glyphs.Info(spell, BN.class)

  if socket and not _G["GlyphFrameGlyph" .. socket] and not InCombatLockdown() then
    for _, load in ipairs({ "TalentFrame_LoadUI", "GlyphFrame_LoadUI" }) do
      if _G[load] then
        BN.Call(_G[load])
      end
    end
  end

  return socket and "/use " .. (info and (GetItemCount(info.item) or 0) > 0 and "item:" .. info.item or Glyphs.Name(spell)) .. "\n/click GlyphFrameGlyph" .. socket or nil
end

for _, event in ipairs({ "GLYPH_ADDED", "GLYPH_REMOVED", "GLYPH_UPDATED" }) do
  BN.On(event, function() BN.Changed() end)
end
