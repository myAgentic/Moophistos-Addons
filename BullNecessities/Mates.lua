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
