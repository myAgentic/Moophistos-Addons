-- Where your group is, when the game's map doesn't say it: that only knows about places on its own picture, and the way in of the Violet Hold for example lies just outside of it. So
-- whoever has this addon tells his group where he stands, and only while the game doesn't. Over.lua shows them.

local _, BN = ...

local abs, floor = math.abs, math.floor
local format, match = string.format, string.match

local PREFIX = "BULLN"                  -- like the whispers of Share.lua, but these go to the group
local GAP, AGAIN = 1.5, 8               -- seconds between two times that you say it: while you walk, and while you stand
local STEP = 0.008                      -- so far you have to have gone for the first of these, as a part of the map
local OLD = 14                          -- after so many seconds nobody knows it any more

local Mates = {}

BN.Mates = Mates

local places = {}                       -- name -> { file, level, x, y, at }
local said = { at = -99, x = 0, y = 0 }

-- You're there, and the game doesn't tell the others. x and y: from 0 to 1 on the picture, less or more beside it.
function Mates.Tell(file, level, x, y)
  local raid = GetNumRaidMembers() > 0

  if not raid and GetNumPartyMembers() == 0 then
    return
  end

  local gone = said.file ~= file or said.level ~= level or abs(x - said.x) + abs(y - said.y) > STEP

  if GetTime() - said.at < (gone and GAP or AGAIN) then
    return
  end

  said.file, said.level, said.x, said.y, said.at = file, level, x, y, GetTime()
  SendAddonMessage(PREFIX, format("at;%s;%d;%d;%d", file, level, floor(x * 10000 + 0.5), floor(y * 10000 + 0.5)), raid and "RAID" or "PARTY")
end

-- where somebody has said that he is on this map, or nil
function Mates.Of(name, file, level)
  local place = name and places[name]

  if place and place.file == file and place.level == level and GetTime() - place.at < OLD then
    return place.x, place.y
  end
end

-- run(unit, index) for everybody in your group but you
local function Others(run)
  local raid = GetNumRaidMembers()

  for index = 1, raid > 0 and raid or GetNumPartyMembers() do
    local unit = (raid > 0 and "raid" or "party") .. index

    if UnitName(unit) and not UnitIsUnit(unit, "player") then
      run(unit, index)
    end
  end
end

Mates.Others = Others

-- Who of your group is at one of these places? { name, ... }. places: name of a zone -> true. The game tells the zone of everybody in a raid. In a party it only stands in the tooltip, and only of those who are
-- out of sight. Whoever is close by is where you are.
function Mates.At(places)
  local list = {}
  local raid = GetNumRaidMembers() > 0

  Others(function(unit, index)
    local there = false

    if UnitIsVisible(unit) then
      return
    elseif raid then
      there = places[select(7, GetRaidRosterInfo(index)) or ""]
    else
      for row, text in ipairs((BN.TipLines(function(tip) tip:SetUnit(unit) end))) do
        there = there or row > 1 and places[text]
      end
    end

    if there then
      list[#list + 1] = UnitName(unit)
    end
  end)

  return list
end

-- who of your group is offline
function Mates.Away()
  local list = {}

  Others(function(unit)
    if not UnitIsConnected(unit) then
      list[#list + 1] = UnitName(unit)
    end
  end)

  return list
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "PARTY" and way ~= "RAID" or type(text) ~= "string" or type(sender) ~= "string" or sender == BN.name then
    return
  end

  local file, level, x, y = match(text, "^at;([%w_]+);(%d+);(%-?%d+);(%-?%d+)$")

  if file then
    places[sender] = { file = file, level = tonumber(level), x = tonumber(x) / 10000, y = tonumber(y) / 10000, at = GetTime() }
  end
end)

BN.On("PLAYER_ENTERING_WORLD", function()
  places = {}
  said.at = -99
end)
