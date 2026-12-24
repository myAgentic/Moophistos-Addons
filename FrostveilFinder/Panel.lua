-- The window (what's near you, the latest finds, buttons, who you're connected to), the pop-up for a live find,
-- and the button at the minimap.

local _, FF = ...

local atan2, cos, floor, rad, sin = math.atan2, math.cos, math.floor, math.rad, math.sin
local format = string.format

local WIDTH, PAD, ROW, ROWS = 364, 12, 15, 5
local RIGHT = 104                       -- width of the right column in the lists
local POPUP_TIME, FADE = 9, 1           -- seconds

local LOGO = "Interface\\Icons\\INV_Holiday_Christmas_Present_01"
local GREY = "|cff8a8a8a"

local panel, popup, button
local addUntil, flagUntil = { g = 0, p = 0 }, 0

local function Edge(frame, r, g, b, a)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" },
    { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetTexture(r, g, b, a)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
  end
end

local function Background(frame, alpha)
  local back = frame:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.03, 0.06, 0.11, alpha)
  back:SetAllPoints()
  Edge(frame, 0.45, 0.78, 0.95, 0.8)
end

function FF.Text(parent, font, x, y, width, justify)
  local text = parent:CreateFontString(nil, "OVERLAY", font)

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetHeight(font == "GameFontHighlightLarge" and 18 or 13)
  text:SetJustifyH(justify or "LEFT")

  return text
end

local function Ago(seconds)
  if seconds < 60 then
    return "now"
  elseif seconds < 3600 then
    return format("%d min", floor(seconds / 60))
  elseif seconds < 86400 then
    return format("%d h", floor(seconds / 3600))
  end

  return format("%d d", floor(seconds / 86400))
end

FF.CLICKS = "Click for the arrow, right-click if you already opened it, Shift+right-click if nothing is there."

-- a click on a spot in the window or on the map
function FF.Pick(spot, which)
  if which == "RightButton" and IsShiftKeyDown() then
    FF.Flag(spot)
  elseif which == "RightButton" then
    FF.Mark(spot)
  else
    FF.Choose(spot)
  end
end

-- width: of both columns; right: of the right one
function FF.Row(parent, y, width, right)
  local row = CreateFrame("Button", nil, parent)

  row:SetPoint("TOPLEFT", PAD - 4, y)
  row:SetWidth(width + 8)
  row:SetHeight(ROW)
  row.left = FF.Text(row, "GameFontHighlightSmall", 4, -1, width - right - 4)
  row.right = FF.Text(row, "GameFontDisableSmall", width - right + 4, -1, right, "RIGHT")

  local lit = row:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(0.45, 0.78, 0.95, 0.15)
  lit:SetAllPoints()
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, which)
    if self.spot then
      FF.Pick(self.spot, which)
      FF.Refresh()
    end
  end)
  row:SetScript("OnEnter", function(self)
    if self.spot then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(FF.NAMES[self.spot.kind])
      GameTooltip:AddLine(FF.Where(self.spot), 1, 1, 1)
      FF.TipStatus(GameTooltip, self.spot)
      GameTooltip:AddLine(FF.CLICKS, 0.5, 0.84, 1)
      GameTooltip:Show()
    end
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function Fill(row, spot, left, right)
  row.spot = spot
  row.left:SetText(left or "")
  row.right:SetText(right or "")
  row:EnableMouse(spot and true or false)
end

-- "Gift" in red, "Present" in green
local function Word(kind)
  return FF.COLORS[kind] .. FF.WORDS[kind] .. "|r"
end

function FF.Describe(entry)
  local spot = entry.spot

  if spot.source == "seen" then
    return Word(spot.kind) .. " in sight of here"
  end

  local px, py = FF.Percent(spot.zone, spot.x, spot.y)
  local what = entry.count > 1 and FF.COLORS[spot.kind] .. entry.count .. " " .. FF.WORDS[spot.kind] .. "s|r"
    or Word(spot.kind)

  return format("%s%s at %.1f, %.1f", FF.Sure(spot) and "" or "Possible ", what, px, py)
end

function FF.Refresh()
  local x, y, _, m = FF.Here()
  local zone = FF.zone
  local entries = x and zone and FF.List(m, x, y, zone) or {}
  local known = 0

  for _, entry in ipairs(entries) do
    known = known + entry.count
  end

  panel.zone:SetText(zone and zone[2] or "Unknown")
  panel.detail:SetText(x and format("%d known here that you haven't opened", known) or "no position here, step outside")

  for index = 1, ROWS do
    local entry = entries[index]

    if entry then
      Fill(panel.near[index], entry.spot, FF.Describe(entry), format("%d yd", floor(entry.yards + 0.5)))
    else
      Fill(panel.near[index], nil, index == 1 and GREY .. "none, new finds show up here live|r" or "")
    end
  end

  local feed = FF.db.feed

  for index = 1, ROWS do
    local find = feed[index]
    local spot = find and FF.Find(find[1], find[2])

    if spot then
      local what = FF.db.done[spot.key] and GREY .. FF.WORDS[spot.kind] or Word(spot.kind)

      Fill(panel.finds[index], spot, what .. ", " .. FF.Where(spot), (find[3] or "") .. ", " .. Ago(time() - find[4]))
    else
      Fill(panel.finds[index], nil, index == 1 and not find and GREY .. "none yet, they show up here live|r" or "")
    end
  end

  local state, live = FF.SharingState()
  local opened, all, sure = FF.CountOpened()

  panel.arrow:SetText(FF.db.arrow and "Stop the arrow" or "Start the arrow")

  for kind, add in pairs(panel.add) do
    add:SetText(GetTime() < addUntil[kind] and "Click again to share" or "Add a " .. FF.WORDS[kind] .. " here")
  end

  panel.flag:SetText(GetTime() < flagUntil and "Click again to report" or "Nothing here, report it")
  panel.possible:SetText(FF.db.possible and "Hide possible ones" or "Show possible ones")
  panel.state:SetText((live and "|cff60e070" or "|cffffb040") .. state .. "|r")
  panel.total:SetText(format("%d spots, %d not confirmed yet, you opened %d", all, all - sure, opened.p + opened.g))
end

local function Button(text, x, y, onClick)
  local made = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")

  made:SetWidth((WIDTH - 2 * PAD - 6) / 2)
  made:SetHeight(22)
  made:SetPoint("TOPLEFT", x, y)
  made:SetText(text)
  made:SetScript("OnClick", function()
    onClick()
    FF.Refresh()
  end)

  return made
end

-- goes out to everyone, so it takes a second click
local function AddButton(kind, x, y)
  panel.add[kind] = Button("Add a " .. FF.WORDS[kind] .. " here", x, y, function()
    if GetTime() < addUntil[kind] then
      addUntil[kind] = 0
      FF.AddHere(kind)
    else
      addUntil[kind] = GetTime() + 4
    end
  end)
end

-- a window that can be moved and remembers under key where it was; x and y are for the first time
function FF.Window(name, key, title, width, x, y)
  local window = CreateFrame("Frame", name, UIParent)

  window:SetWidth(width)
  window:SetFrameStrata("MEDIUM")
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", function()
    window:StopMovingOrSizing()

    local point, _, relative, left, up = window:GetPoint()

    FF.db[key] = { point, relative, left, up }
  end)
  Background(window, 0.92)

  local at = FF.db[key]

  if at then
    window:SetPoint(at[1], UIParent, at[2], at[3], at[4])
  else
    window:SetPoint("CENTER", UIParent, "CENTER", x, y)
  end

  CreateFrame("Button", nil, window, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 2, 2)

  local icon = window:CreateTexture(nil, "ARTWORK")

  icon:SetTexture(LOGO)
  icon:SetPoint("TOPLEFT", PAD, -9)
  icon:SetWidth(16)
  icon:SetHeight(16)
  FF.Text(window, "GameFontNormal", PAD + 21, -10, width - 2 * PAD - 50):SetText(title)
  tinsert(UISpecialFrames, name)
  window:Hide()

  return window
end

local function Build()
  panel = FF.Window("FrostveilFinderPanel", "panel", "Frostveil Finder " .. FF.VERSION, WIDTH, 320, 100)

  local inner = WIDTH - 2 * PAD

  FF.Text(panel, "GameFontDisableSmall", PAD, -34, inner):SetText("YOUR ZONE")
  panel.zone = FF.Text(panel, "GameFontHighlightLarge", PAD, -47, inner)
  panel.detail = FF.Text(panel, "GameFontHighlightSmall", PAD, -66, inner)

  local y = -87

  FF.Text(panel, "GameFontDisableSmall", PAD, y, inner):SetText("NEAREST TO YOU")
  panel.near, panel.finds = {}, {}

  for index = 1, ROWS do
    panel.near[index] = FF.Row(panel, y - 14 - (index - 1) * ROW, inner, RIGHT)
  end

  y = y - 14 - ROWS * ROW - 8
  FF.Text(panel, "GameFontDisableSmall", PAD, y, inner):SetText("LATEST FINDS")

  for index = 1, ROWS do
    panel.finds[index] = FF.Row(panel, y - 14 - (index - 1) * ROW, inner, RIGHT)
  end

  y = y - 14 - ROWS * ROW - 10

  local right = PAD + (inner - 6) / 2 + 6

  panel.arrow = Button("Start the arrow", PAD, y, function() FF.ShowArrow(not FF.db.arrow) end)
  Button("Skip this one", right, y, FF.Skip)
  panel.add = {}
  AddButton("g", PAD, y - 25)
  AddButton("p", right, y - 25)
  -- counts for everyone, so this takes a second click, too
  panel.flag = Button("Nothing here, report it", PAD, y - 50, function()
    if GetTime() < flagUntil then
      flagUntil = 0
      FF.FlagHere()
    else
      flagUntil = GetTime() + 4
    end
  end)
  panel.possible = Button("Hide possible ones", right, y - 50, function() FF.SetPossible(not FF.db.possible) end)
  Button("Export a code", PAD, y - 75, function() FF.OpenExport() end)
  Button("Import a code", right, y - 75, function() FF.OpenImport() end)
  Button("All zones", PAD, y - 100, FF.ToggleOverview):SetWidth(inner)

  y = y - 131
  panel.state = FF.Text(panel, "GameFontHighlightSmall", PAD, y, inner)
  panel.total = FF.Text(panel, "GameFontDisableSmall", PAD, y - 14, inner)
  panel:SetHeight(-y + 36)

  local since = 0

  panel:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since >= 1 then
      since = 0
      FF.Refresh()
    end
  end)
  panel:SetScript("OnShow", function()
    FF.UpdateZone()
    FF.Census()
    FF.Refresh()
  end)
end

function FF.TogglePanel()
  if panel:IsShown() then
    panel:Hide()
  else
    panel:Show()
  end
end

-- a live find on screen

function FF.ShowFind(spot, finder, mine)
  if not mine and (spot.zone ~= FF.zone or not FF.Left(spot)) then
    return
  end

  if FF.db.sound then
    PlaySound("MapPing")
  end

  if not FF.db.popup then
    return
  end

  local x, y, _, m = FF.Here()
  local yards = x and m == spot.m and format(", %d yd away", floor(FF.Yards(spot, x, y) + 0.5)) or ""

  popup.spot, popup.left = not mine and spot or nil, POPUP_TIME
  popup.icon:SetTexture(FF.ICONS[spot.kind])
  popup.head:SetText(mine and "You found a new " .. Word(spot.kind)
    or format("%s found a %s", finder or "Someone", Word(spot.kind)))
  popup.body:SetText(mine and FF.Where(spot) .. ", shared live" or FF.Where(spot) .. yards)
  popup:SetAlpha(1)
  popup:Show()
end

local function BuildPopup()
  popup = CreateFrame("Button", nil, UIParent)
  popup:SetWidth(270)
  popup:SetHeight(44)
  popup:SetPoint("TOP", UIParent, "TOP", 0, -90)
  popup:SetFrameStrata("HIGH")
  popup:Hide()
  Background(popup, 0.9)
  popup.icon = popup:CreateTexture(nil, "ARTWORK")
  popup.icon:SetPoint("LEFT", 8, 0)
  popup.icon:SetWidth(28)
  popup.icon:SetHeight(28)
  popup.head = FF.Text(popup, "GameFontNormal", 44, -8, 218)
  popup.body = FF.Text(popup, "GameFontHighlightSmall", 44, -24, 218)
  popup:SetScript("OnClick", function()
    if popup.spot then
      FF.Choose(popup.spot)
    end

    popup:Hide()
  end)
  popup:SetScript("OnUpdate", function(_, elapsed)
    popup.left = popup.left - elapsed

    if popup.left <= 0 then
      popup:Hide()
    elseif popup.left < FADE then
      popup:SetAlpha(popup.left / FADE)
    end
  end)
end

function FF.StartPanel()
  Build()
  BuildPopup()
end

-- the minimap button

local menuFrame

local function Switch(text, key, set)
  return {
    text = text,
    checked = FF.db[key] and true or false,
    func = function()
      if set then
        set(not FF.db[key])
      else
        FF.db[key] = not FF.db[key]
      end
    end,
  }
end

local function OpenMenu()
  menuFrame = menuFrame or CreateFrame("Frame", "FrostveilFinderMenu", UIParent, "UIDropDownMenuTemplate")
  EasyMenu({
    { text = "Frostveil Finder", isTitle = true, notCheckable = true },
    Switch("Arrow", "arrow", FF.ShowArrow),
    Switch("Chat tab with live finds", "tab", FF.ShowTab),
    Switch("Pop-up for finds in your zone", "popup"),
    Switch("Sound for finds in your zone", "sound"),
    Switch("Pins on the world map", "map", FF.SetMap),
    Switch("Icons on the minimap", "minimap", FF.SetMinimap),
    Switch("Show possible finds, not confirmed yet", "possible", FF.SetPossible),
    { text = "All zones", notCheckable = true, func = FF.ToggleOverview },
    { text = "Export a code", notCheckable = true, func = function() FF.OpenExport() end },
    { text = "Import a code", notCheckable = true, func = function() FF.OpenImport() end },
    { text = "Hide this button (/fv button brings it back)", notCheckable = true, func = function() FF.SetButton(false) end },
  }, menuFrame, "cursor", 0, 0, "MENU")
end

local function Place()
  local angle = rad(FF.db.angle or 205)

  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", 80 * cos(angle), 80 * sin(angle))
end

local function Follow()
  local x, y = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  local middleX, middleY = Minimap:GetCenter()

  FF.db.angle = math.deg(atan2(y / scale - middleY, x / scale - middleX))
  Place()
end

function FF.SetButton(on)
  FF.db.button = on

  if on then
    button:Show()
  else
    button:Hide()
  end
end

function FF.StartButton()
  button = CreateFrame("Button", "FrostveilFinderButton", Minimap)
  button:SetWidth(31)
  button:SetHeight(31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local icon = button:CreateTexture(nil, "BACKGROUND")

  icon:SetTexture(LOGO)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetWidth(20)
  icon:SetHeight(20)
  icon:SetPoint("CENTER", 0, 1)

  local ring = button:CreateTexture(nil, "OVERLAY")

  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetWidth(53)
  ring:SetHeight(53)
  ring:SetPoint("TOPLEFT")

  button:SetScript("OnClick", function(_, which)
    if which == "RightButton" then
      OpenMenu()
    else
      FF.TogglePanel()
    end
  end)
  button:SetScript("OnDragStart", function() button:SetScript("OnUpdate", Follow) end)
  button:SetScript("OnDragStop", function() button:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", function()
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText("Frostveil Finder " .. FF.VERSION)
    GameTooltip:AddLine((FF.SharingState()), 1, 1, 1)
    GameTooltip:AddLine("Click for the window, right-click for settings.", 0.5, 0.84, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  Place()
  FF.SetButton(FF.db.button)
end
