-- What else is worth knowing on the map over the screen while you're out in the world: where Moophisto leads you, open Demonic Portals, Gifts and Presents that you haven't opened, waystones and the doors of
-- dungeons (Moophisto's order, December 30, 2026: "show nodes, herbs and everything else"). All of it is known already, by other parts of this addon.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Over = BN.UI, BN.Over
local abs, max = math.abs, math.max

local REST = 1.5                        -- seconds between two looks
local STEP = 20                         -- yards after which it looks again
local GIFTS = 25                        -- so many Gifts and Presents
local NEAR = 260                        -- yards from which a name is there
-- how big, its picture (without a slash it's one of ours), and the color around it
local LOOKS = {
  goal = { 22, "Here" }, portal = { 20, "Portal" }, gift = { 15, "Interface\\Icons\\INV_Holiday_Christmas_Present_01", 1, 0.25, 0.2 }, present = { 15, "Interface\\Icons\\INV_Holiday_Christmas_Present_02", 0.3, 0.85, 0.3 },
  stone = { 14, "Interface\\Icons\\INV_Misc_Rune_01", 0.4, 0.75, 1 }, shut = { 14, "Interface\\Icons\\INV_Misc_Rune_01", 0.45, 0.45, 0.5 }, door = { 14, "Interface\\Icons\\INV_Misc_Key_14", 0.85, 0.7, 0.4 },
}

local layer
local pins = {}
local drawn = {}
local shown = 0

local function Pin(index)
  local pin = pins[index]

  if not pin then
    pin = { rim = layer:CreateTexture(nil, "ARTWORK"), pic = layer:CreateTexture(nil, "OVERLAY"), name = BN.Reads(MooSize.Text(layer, "GameFontNormalSmall")) }
    pin.rim:SetTexture(BN.ART .. "Dot")
    pin.name:SetTextColor(0.92, 0.86, 0.72)
    pins[index] = pin
  end

  return pin
end

-- everything of this continent: { kind, north, west, name }
local function Places(map)
  local list = {}

  local function Add(kind, north, west, name)
    list[#list + 1] = { kind, north, west, name }
  end

  local goal = BN.Target()

  if goal and goal.map == map then
    Add("goal", goal.x, goal.y)
  end

  for _, one in ipairs(BN.Portals.State() == "known" and BN.Portals.Land() == map and BN.Portals.List() or {}) do
    Add("portal", one.x, one.y)
  end

  local finder = _G.FrostveilFinder
  local near = type(finder) == "table" and type(finder.Near) == "function" and BN.Switch.On("frost") and BN.Call(finder.Near, GIFTS)

  for _, one in ipairs(type(near) == "table" and near or {}) do
    if one.map == map and tonumber(one.x) and tonumber(one.y) then
      Add(one.kind == "p" and "present" or "gift", one.x, one.y)
    end
  end

  for _, stone in ipairs(BN.Stones()) do
    if stone.map == map then
      Add(stone.open and "stone" or "shut", stone.x, stone.y, stone.short)
    end
  end

  for _, one in pairs(BN.DUNGEONS) do
    if one[3] == map then
      Add("door", one[4], one[5], one[1])
    end
  end

  return list
end

local function Paint(board, at)
  if not BN.opt.overplaces or IsInInstance() or not BN.map then
    if shown > 0 then
      shown = 0
      layer:Hide()
    end

    drawn.at = nil

    return
  elseif not layer then
    layer = CreateFrame("Frame", nil, board)
    layer:SetAllPoints(board)
    layer:SetFrameLevel(board:GetFrameLevel() + 2)
  end

  local now = GetTime()

  if drawn.at and now - drawn.at < REST and (at.north - drawn.north) ^ 2 + (at.west - drawn.west) ^ 2 < STEP ^ 2 and drawn.scale == at.scale and drawn.file == at.file then
    return
  end

  drawn.at, drawn.north, drawn.west, drawn.scale, drawn.file = now, at.north, at.west, at.scale, at.file

  local used, clear = 0, max(0.7, at.clear)

  for _, one in ipairs(Places(BN.map)) do
    local right, up = (at.west - one[3]) * at.scale, (one[2] - at.north) * at.scale

    if abs(right) < at.wide / 2 - 8 and abs(up) < at.high / 2 - 8 then
      local look = LOOKS[one[1]]

      used = used + 1

      local pin = Pin(used)
      local ours = not string.find(look[2], "\\", 1, true)
      local close = one[4] and max(abs(right), abs(up)) / at.scale < NEAR

      pin.pic:SetTexture(ours and BN.ART .. look[2] or look[2])

      if ours then
        pin.pic:SetTexCoord(0, 1, 0, 1)
      else
        pin.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
      end

      pin.pic:SetWidth(look[1])
      pin.pic:SetHeight(look[1])
      pin.pic:SetAlpha(one[1] == "shut" and clear * 0.6 or clear)
      pin.pic:ClearAllPoints()
      pin.pic:SetPoint("CENTER", board, "CENTER", at.x + right, at.y + up)
      pin.pic:Show()
      UI.Show(pin.rim, look[3])

      if look[3] then
        pin.rim:SetWidth(look[1] * 1.42)
        pin.rim:SetHeight(look[1] * 1.42)
        pin.rim:SetVertexColor(look[3], look[4], look[5], clear)
        pin.rim:ClearAllPoints()
        pin.rim:SetPoint("CENTER", pin.pic)
      end

      UI.Show(pin.name, close)

      if close then
        BN.Verbatim(pin.name, one[4])
        pin.name:SetAlpha(clear)
        pin.name:ClearAllPoints()
        pin.name:SetPoint("TOP", pin.pic, "BOTTOM", 0, -2)
      end
    end
  end

  for index = used + 1, #pins do
    pins[index].pic:Hide()
    pins[index].rim:Hide()
    pins[index].name:Hide()
  end

  shown = used
  UI.Show(layer, used > 0)
end

-- for tests
function Over.PlacesShown()
  return shown, pins
end

Over.Layer(Paint)
