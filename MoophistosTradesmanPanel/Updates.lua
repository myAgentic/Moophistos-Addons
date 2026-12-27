-- Players who have EbonAPI get a notice when somebody else has a newer version of this panel, with a button for the download. EbonAPI does all
-- of that, it only has to know our version and where to get the new one. Without EbonAPI nothing happens here.

local ADDON, TP = ...

local format, match = string.format, string.match

local PAGE = "https://github.com/myAgentic/Moophistos-Addons/blob/main/DOWNLOAD.md"

-- EbonAPI wants three numbers, so 1.0 is 1.0.0 there
local function Three(version)
  local major, minor, patch = match(version or "", "^(%d+)%.(%d+)%.?(%d*)$")

  return major and format("%s.%s.%s", major, minor, patch ~= "" and patch or "0")
end

local function Connect()
  -- a version that isn't out yet says what the one is that you can download
  local api, version = _G.EbonAPI, Three(GetAddOnMetadata(ADDON, "X-Public") or TP.VERSION)

  if type(api) == "table" and type(api.NewAddon) == "function" and version then
    api:NewAddon(ADDON, nil, nil, { icon = "Interface\\AddOns\\" .. ADDON .. "\\Icon", url = PAGE, updates = true, version = version })
  end
end

TP.On("PLAYER_LOGIN", function()
  pcall(Connect)                        -- a very old EbonAPI doesn't know all of this, then there is no notice
end)
