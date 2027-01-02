-- A tiny green bull in front of what players with this addon write, in every chat of the game and in Moo Chat. Who that is comes from the hidden channel and from whispers (Meet.lua), and
-- nobody gets asked because of it. It stands in the text, behind the name: that one is a link, and the game makes it itself.

local _, BN = ...

local EVENTS = { "SAY", "YELL", "WHISPER", "WHISPER_INFORM", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL" }
local BULL = "|T" .. BN.ART .. "Bull:11:11:0:0|t"
local MARK = BULL .. " "

-- The sign for this player, or "". Moophisto himself has a golden one, see Badge.lua. link: with a tooltip, that only works in Moo Chat.
function BN.Bull(name, link)
  if BN.Badge.Is(name) then
    return BN.Badge.Mark(link)
  end

  if not (BN.ready and BN.opt.bullmark and type(name) == "string" and name ~= "" and BN.Meet.Knows(name)) then
    return ""
  end

  return link and "|Hbnherd:" .. name .. "|h" .. BULL .. "|h " or MARK
end

-- what the mouse says on it
function BN.BullTip(tooltip, name)
  local has = BN.Meet.Has(name)

  tooltip:AddLine(BULL .. " " .. BN.Tongue("Is Part of Moophisto's Herd"), 1, 0.83, 0.45)
  tooltip:AddLine(type(has) == "string" and BN.Speak("Uses Bull Necessities %s", has) or BN.Tongue("Uses Bull Necessities"), 0.85, 0.8, 0.86, true)
end

local function Filter(_, _, text, name, ...)
  -- Moo Chat asks all filters about its lines, too, and has the bull at another place
  local mark = type(text) == "string" and not BN.Chat.Filtering() and BN.Bull(name) or ""

  if mark ~= "" then
    return false, mark .. text, name, ...
  end

  return false
end

-- the lines that /who writes when it has only found a few: "[Bessie]: Level 80 Tauren Druid - Dalaran"
local function Found(_, _, text, ...)
  local name = type(text) == "string" and not BN.Chat.Filtering() and string.match(text, "^|Hplayer:([^|:]+)[^|]*|h%[[^%]]+%]|h: ")
  local mark = name and BN.Bull(name) or ""
  local prestige = name and BN.ready and BN.NameTip.Sign(name) or ""

  if mark ~= "" or prestige ~= "" then
    return false, mark .. text .. (prestige ~= "" and " " .. prestige or ""), ...
  end

  return false
end

BN.Start(function()
  for _, event in ipairs(EVENTS) do
    ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. event, Filter)
  end

  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", Found)
end)
