-- Many players have another addon with a window for updates. It tells them when somebody else has a newer version of this one, with a button for
-- the download. It does all of that itself, it only has to know our version and where to get the new one. Without it nothing happens here.

local ADDON, BN = ...

local format, match = string.format, string.match

local PAGE = "https://github.com/myAgentic/Moophistos-Addons"

-- it wants three numbers, so 1.0 is 1.0.0 there
local function Three(version)
  local major, minor, patch = match(version or "", "^(%d+)%.(%d+)%.?(%d*)$")

  return major and format("%s.%s.%s", major, minor, patch ~= "" and patch or "0")
end

local function Connect()
  -- a version that isn't out yet says what the one is that you can download
  local api, version = _G[BN.OTHER], Three(GetAddOnMetadata(ADDON, "X-Public") or BN.VERSION)

  if type(api) == "table" and type(api.NewAddon) == "function" and version then
    -- the same handle also opens the door in Api.lua
    BN.EbonHandle = api:NewAddon(ADDON, nil, nil, { icon = BN.ART .. "Icon", url = PAGE, updates = true, version = version })
    -- one window about a new version is enough, see Herd.lua
    MooHerd:Elsewhere("B", function() return BN.EbonHandle.AvailableUpdate and BN.EbonHandle:AvailableUpdate() ~= nil end)
  end
end

BN.On("PLAYER_LOGIN", function()
  pcall(Connect)                        -- a very old one doesn't know all of this, then there is no notice
end)
