-- A tiny green bull in front of what players with this addon write, in every chat of the game and in Moo Chat. Who that is comes from the hidden channel and from whispers (Meet.lua), and
-- nobody gets asked because of it. It stands in the text, behind the name: that one is a link, and the game makes it itself.

local _, BN = ...

local EVENTS = { "SAY", "YELL", "WHISPER", "WHISPER_INFORM", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL" }
local MARK = "|T" .. BN.ART .. "Bull:11:11:0:0|t "

-- the sign for this player, or ""
function BN.Bull(name)
  return BN.ready and BN.opt.bullmark and type(name) == "string" and name ~= "" and BN.Meet.Knows(name) and MARK or ""
end

local function Filter(_, _, text, name, ...)
  -- Moo Chat asks all filters about its lines, too, and has the bull at another place
  local mark = type(text) == "string" and not BN.Chat.Filtering() and BN.Bull(name) or ""

  if mark ~= "" then
    return false, mark .. text, name, ...
  end

  return false
end

BN.Start(function()
  for _, event in ipairs(EVENTS) do
    ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. event, Filter)
  end
end)
