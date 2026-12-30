-- Many players have another addon with a window for updates. It tells them when somebody else has a newer version of Frostveil Finder, with a
-- button for the download. It does all of that itself, it only has to know our version and where to get the new one. Without it nothing
-- happens here, and Channel.lua has a line in chat for that.

local ADDON, FF = ...
local CreateFrame = MooSize.Frame

local format, match = string.format, string.match

local OTHER = "EbonAPI"                 -- the name that it has in the game
local PAGE = "https://github.com/myAgentic/Moophistos-Addons/blob/main/DOWNLOAD.md"

local linked                            -- what it gives us for that

-- it wants three numbers, so 2.0 is 2.0.0 there
local function Three(version)
  local major, minor, patch = match(version or "", "^(%d+)%.(%d+)%.?(%d*)$")

  return major and format("%s.%s.%s", major, minor, patch ~= "" and patch or "0")
end

local function Connect()
  -- a version that isn't out yet says what the one is that you can download
  local api, version = _G[OTHER], Three(GetAddOnMetadata(ADDON, "X-Public") or FF.VERSION)

  if type(api) == "table" and type(api.NewAddon) == "function" and version then
    linked = api:NewAddon(ADDON, nil, nil, { icon = "Interface\\AddOns\\" .. ADDON .. "\\Present", url = PAGE, updates = true,
      version = version })
    -- one window about a new version is enough
    MooHerd:Elsewhere("F", FF.Told)
  end
end

-- has it already told you about a newer version?
function FF.Told()
  return linked and linked.AvailableUpdate and linked:AvailableUpdate() ~= nil or false
end

local frame = CreateFrame("Frame")

frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self)
  self:UnregisterEvent("PLAYER_LOGIN")
  pcall(Connect)                        -- a very old one doesn't know all of this, then there is no notice
end)
