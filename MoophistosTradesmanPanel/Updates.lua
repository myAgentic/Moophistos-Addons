-- Many players have another addon with a window for updates. It tells them when somebody else has a newer version of this panel, with a button for
-- the download. It does all of that itself, it only has to know our version and where to get the new one. Without it nothing happens here.

local ADDON, TP = ...

local format, match = string.format, string.match

local PAGE = "https://github.com/myAgentic/Moophistos-Addons/blob/main/DOWNLOAD.md"

-- it wants three numbers, so 1.0 is 1.0.0 there
local function Three(version)
  local major, minor, patch = match(version or "", "^(%d+)%.(%d+)%.?(%d*)$")

  return major and format("%s.%s.%s", major, minor, patch ~= "" and patch or "0")
end

local function Connect()
  -- a version that isn't out yet says what the one is that you can download
  local api, version = _G[TP.OTHER], Three(GetAddOnMetadata(ADDON, "X-Public") or TP.VERSION)

  if type(api) == "table" and type(api.NewAddon) == "function" and version then
    local handle = api:NewAddon(ADDON, nil, nil, { icon = "Interface\\AddOns\\" .. ADDON .. "\\Icon", url = PAGE, updates = true, version = version })

    -- one window about a new version is enough, see Herd.lua
    MooHerd:Elsewhere("T", function() return handle.AvailableUpdate and handle:AvailableUpdate() ~= nil end)
  end
end

TP.On("PLAYER_LOGIN", function()
  pcall(Connect)                        -- a very old one doesn't know all of this, then there is no notice
end)
