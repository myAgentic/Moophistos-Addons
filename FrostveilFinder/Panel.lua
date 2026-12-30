-- The window (what's near you, the latest finds, buttons, who you're connected to), the pop-up for a live find,
-- and the button at the minimap. The pages for the bosses and their groups are in Event.lua and GroupPage.lua.

local _, FF = ...
local CreateFrame = MooSize.Frame

local atan2, cos, floor, rad, sin = math.atan2, math.cos, math.floor, math.rad, math.sin
local format = string.format

local WIDTH, PAD, ROW, ROWS = 364, 12, 15, 5
local RIGHT = 104                       -- width of the right column in the lists
local POPUP_TIME, FADE = 9, 1           -- seconds

local LOGO = "Interface\\Icons\\INV_Holiday_Christmas_Present_01"
local GREY = "|cff8a8a8a"

local panel, popup, button
local addUntil, flagUntil = { g = 0, p = 0 }, 0

-- of a button: its color, how bright its edge is, and the font of its words. Gold is only for the one thing that comes next.
local LOOKS = { main = { 0.93, 0.68, 0.24, 1, "FrostveilFinderDark" }, plain = { 0.23, 0.17, 0.28, 0.55, "GameFontHighlightSmall" }, quiet = { 0.14, 0.11, 0.18, 0.28,
  "GameFontHighlightSmall" } }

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

  -- the same colors as in Moophisto's other windows
  back:SetTexture(0.085, 0.065, 0.115, alpha)
  back:SetAllPoints()
  Edge(frame, 0.91, 0.6, 0.29, 0.75)
end

-- dark words for the gold button
local dark = CreateFont("FrostveilFinderDark")

dark:SetFontObject(MooSize.Font("GameFontHighlightSmall"))
dark:SetTextColor(0.13, 0.07, 0.02)
dark:SetShadowColor(0, 0, 0, 0)

-- a flat button. SetText, Enable and Disable are the game's own.
function FF.Flat(parent, look)
  local made = CreateFrame("Button", nil, parent)
  local one = LOOKS[look or "plain"]
  local back = made:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(one[1], one[2], one[3], 1)
  back:SetAllPoints()
  Edge(made, 0.91, 0.6, 0.29, one[4])

  local lit = made:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.9, 0.7, 0.14)
  lit:SetAllPoints()

  local words = MooSize.Text(made, one[5])

  words:SetPoint("CENTER")
  made:SetFontString(words)
  made:SetNormalFontObject(MooSize.Font(one[5]))
  made:SetHighlightFontObject(MooSize.Font(one[5]))
  made:SetDisabledFontObject(MooSize.Font("GameFontDisableSmall"))

  return made
end

-- a title and what it does
function FF.Explain(frame, title, text)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Text(parent, font, x, y, width, justify)
  local text = MooSize.Text(parent, font)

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

FF.Background = Background

function FF.Sound()
  if FF.db.sound then
    PlaySound("MapPing")
  end
end

-- a click on a spot in the window or on the map
function FF.Pick(spot, which)
  if spot.name then
    FF.PickPlace(spot, which)
  elseif which == "RightButton" and IsShiftKeyDown() then
    FF.Flag(spot)
  elseif which == "RightButton" then
    FF.Mark(spot)
  elseif IsControlKeyDown() then
    if FF.TravelNear(spot) then
      FF.Choose(spot, true)
    end
  elseif IsShiftKeyDown() then
    FF.Track(spot)
  else
    FF.Choose(spot)
  end
end

local function Row(parent, y)
  local row = CreateFrame("Button", nil, parent)

  row:SetPoint("TOPLEFT", PAD - 4, y)
  row:SetWidth(WIDTH - 2 * PAD + 8)
  row:SetHeight(ROW)
  row.left = Text(row, "GameFontHighlightSmall", 4, -1, WIDTH - 2 * PAD - RIGHT - 4)
  row.right = Text(row, "GameFontDisableSmall", WIDTH - 2 * PAD - RIGHT + 4, -1, RIGHT, "RIGHT")

  local lit = row:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(0.91, 0.6, 0.29, 0.16)
  lit:SetAllPoints()
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, which)
    if self.spot then
      FF.Pick(self.spot, which)
      FF.Refresh()
    end
  end)
  row:SetScript("OnEnter", function(self)
    if self.spot and self.spot.name then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      FF.TipPlace(GameTooltip, self.spot)
      GameTooltip:Show()
    elseif self.spot then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(FF.Doubts(self.spot) .. FF.NAMES[self.spot.kind])
      GameTooltip:AddLine(FF.Where(self.spot), 1, 1, 1)
      FF.TipStatus(GameTooltip, self.spot)
      FF.TipNearby(GameTooltip, self.spot)
      FF.TipClicks(GameTooltip, self.spot)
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

local function Describe(entry)
  local spot = entry.spot

  if spot.source == "seen" then
    return Word(spot.kind) .. " in sight of here"
  end

  local px, py = FF.Percent(spot.zone, spot.x, spot.y)
  local what = entry.count > 1 and FF.COLORS[spot.kind] .. entry.count .. " " .. FF.WORDS[spot.kind] .. "s|r"
    or Word(spot.kind)

  return format("%s%s at %.1f, %.1f", FF.Doubts(spot), what, px, py)
end

function FF.Refresh()
  if panel.folded then
    return
  elseif panel.event:IsShown() then
    FF.RefreshEvent()
  elseif panel.groups:IsShown() then
    FF.RefreshGroups()
  elseif panel.mine:IsShown() then
    FF.RefreshMine()
  end

  panel.tabs.groups.text:SetText(FF.GroupsTitle())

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
      Fill(panel.near[index], entry.spot, Describe(entry), format("%d yd", floor(entry.yards + 0.5)))
    else
      Fill(panel.near[index], nil, index == 1 and GREY .. "none, new finds show up here live|r" or "")
    end
  end

  local feed = FF.db.feed

  for index = 1, ROWS do
    local find = feed[index]
    local spot = find and FF.Find(find[1], find[2])

    if spot then
      local what = FF.Done(spot.key) and GREY .. FF.WORDS[spot.kind] or Word(spot.kind)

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
  panel.possible:Set(FF.db.possible)
  panel.likely:Set(FF.db.likely)
  panel.npc:SetText(FF.Tracked() and "Stop looking out" or "Look out for the NPC")
  panel.state:SetText((live and "|cff60e070" or "|cffffb040") .. state .. "|r")
  panel.total:SetText(format("%d spots, %d not confirmed yet, you opened %d", all, all - sure, opened.p + opened.g))
end

local function Button(text, x, y, onClick, width, parent, look, tip)
  local made = FF.Flat(parent or panel.gifts, look)

  made:SetWidth(width or (WIDTH - 2 * PAD - 6) / 2)
  made:SetHeight(look == "main" and 26 or 21)
  made:SetPoint("TOPLEFT", x, y)
  made:SetText(text)
  made:SetScript("OnClick", function()
    onClick()
    FF.Refresh()
  end)

  if tip then
    FF.Explain(made, text, tip)
  end

  return made
end

-- something that's on or off
local function Tick(text, x, y, onClick, tip)
  local tick = CreateFrame("Button", nil, panel.gifts)

  tick:SetPoint("TOPLEFT", x, y)
  tick:SetWidth(WIDTH - 2 * PAD)
  tick:SetHeight(18)

  local box = CreateFrame("Frame", nil, tick)

  box:SetPoint("LEFT")
  box:SetWidth(13)
  box:SetHeight(13)
  Edge(box, 0.91, 0.6, 0.29, 0.6)
  tick.mark = box:CreateTexture(nil, "OVERLAY")
  tick.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  tick.mark:SetPoint("CENTER")
  tick.mark:SetWidth(21)
  tick.mark:SetHeight(21)
  tick.text = Text(tick, "GameFontHighlightSmall", 20, -3, WIDTH - 2 * PAD - 20)
  tick.text:SetText(text)

  function tick:Set(on)
    if on then
      self.mark:Show()
    else
      self.mark:Hide()
    end
  end

  tick:SetScript("OnClick", function()
    onClick()
    FF.Refresh()
  end)
  FF.Explain(tick, text, tip)

  return tick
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
  end, nil, nil, "quiet", "You stand in front of one that isn't on the list yet: this adds it for everybody. It takes a second click.")
end

FF.ui = { Text = Text, Row = Row, Button = Button, ROW = ROW, PAD = PAD, INNER = WIDTH - 2 * PAD }

-- the four pages: what is near you, the finds of all your characters, the event with its bosses, and the groups for them

local function ShowPage(name)
  panel:Fold(false)

  for key, tab in pairs(panel.tabs) do
    if key == name then
      panel[key]:Show()
      tab.back:SetTexture(0.23, 0.17, 0.28, 1)
      tab.text:SetTextColor(1, 0.87, 0.6)
      tab.under:Show()
    else
      panel[key]:Hide()
      tab.back:SetTexture(0.12, 0.09, 0.155, 1)
      tab.text:SetTextColor(0.8, 0.74, 0.8)
      tab.under:Hide()
    end
  end

  FF.Refresh()
end

local function Tab(name, text, x, width)
  local tab = CreateFrame("Button", nil, panel)

  tab:SetPoint("TOPLEFT", x, -32)
  tab:SetWidth(width)
  tab:SetHeight(20)
  tab.back = tab:CreateTexture(nil, "BORDER")
  tab.back:SetAllPoints()
  tab.under = tab:CreateTexture(nil, "OVERLAY")
  tab.under:SetTexture(0.93, 0.68, 0.24, 1)
  tab.under:SetPoint("BOTTOMLEFT")
  tab.under:SetPoint("BOTTOMRIGHT")
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
  tab.text = MooSize.Text(tab, "GameFontHighlightSmall")
  tab.text:SetPoint("CENTER")
  tab.text:SetText(text)
  tab:SetScript("OnClick", function() ShowPage(name) end)
  panel.tabs[name] = tab
  panel[name] = CreateFrame("Frame", nil, panel)
  panel[name]:SetAllPoints()
end

function FF.OpenEvent()
  panel:Show()
  ShowPage("event")
end

function FF.OpenGroups()
  panel:Show()
  ShowPage("groups")
end

function FF.PanelFrame()
  return panel
end

-- name: "gifts", "mine", "event" or "groups". x, y: where the middle of the window should be
function FF.OpenPage(name, x, y)
  if x and y then
    local k = MooSize.K(panel)

    panel:ClearAllPoints()
    panel:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k, y / k)
  end

  panel:Show()
  ShowPage(panel.tabs[name] and name or "gifts")
end

-- Another window that this one belongs to, see Door.lua: { name, picture, open(x, y) }. A tab on top leads back to it.
function FF.SetHost(one)
  local back = panel.back

  if not back then
    back = CreateFrame("Button", nil, panel)
    panel.back = back
    back:SetPoint("BOTTOMLEFT", panel, "TOPLEFT", 0, -1)
    back:SetHeight(22)
    Background(back, 0.92)
    back.picture = back:CreateTexture(nil, "ARTWORK")
    back.picture:SetPoint("LEFT", 5, 0)
    back.picture:SetWidth(16)
    back.picture:SetHeight(16)
    back.text = MooSize.Text(back, "GameFontHighlightSmall")
    back.text:SetPoint("LEFT", 26, 0)
    back:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 0.82, 0) end)
    back:SetScript("OnLeave", function(self) self.text:SetTextColor(1, 1, 1) end)
  end

  back.picture:SetTexture(one.picture)
  back.text:SetText("Back to " .. one.name)
  back:SetWidth(back.text:GetStringWidth() + 38)
  back:SetScript("OnClick", function()
    local x, y = panel:Middle()
    local k = MooSize.K(panel)

    panel:Hide()
    one.open(x * k, y * k)
  end)
end

-- whether you are looking at the groups right now
function FF.GroupsOpen()
  return panel:IsShown() and panel.groups:IsShown() and true or false
end

-- in the units of the screen
local function KeepPanel()
  local point, _, relative, x, y = panel:GetPoint()
  local k = MooSize.K(panel)

  -- folded up: where the whole window would be
  if panel.folded then
    point, relative, x, y = "CENTER", "BOTTOMLEFT", panel:Middle()
  end

  if point and x and y then
    FF.db.panel = { point, relative, x * k, y * k }
  end
end

local function Build()
  panel = CreateFrame("Frame", "FrostveilFinderPanel", UIParent)
  panel:SetWidth(WIDTH)
  -- as a part of Bull Necessities it must not lie below its pointer
  panel:SetFrameStrata(_G.BullNecessities and "HIGH" or "MEDIUM")
  panel:SetClampedToScreen(true)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton")
  panel:SetScript("OnDragStart", panel.StartMoving)
  panel:SetScript("OnDragStop", function()
    panel:StopMovingOrSizing()
    KeepPanel()
  end)
  Background(panel, 0.97)

  CreateFrame("Button", nil, panel, "UIPanelCloseButton"):SetPoint("TOPRIGHT", 2, 2)

  local inner = WIDTH - 2 * PAD
  local icon = panel:CreateTexture(nil, "ARTWORK")

  icon:SetTexture(LOGO)
  icon:SetPoint("TOPLEFT", PAD, -9)
  icon:SetWidth(16)
  icon:SetHeight(16)
  Text(panel, "GameFontNormal", PAD + 21, -10, 190):SetText("Frostveil Finder " .. FF.VERSION)
  MooHerd:Fold(panel, 270, 34, -29, -8, function(folded)
    if not folded then
      FF.Refresh()
    end
  end)

  panel.walk = FF.Flat(panel, "quiet")
  panel.walk:SetWidth(82)
  panel.walk:SetHeight(18)
  panel.walk:SetPoint("TOPRIGHT", -53, -8)
  panel.walk:SetText("Walkthrough")
  panel.walk:SetScript("OnClick", FF.Walkthrough)
  FF.Explain(panel.walk, "Walkthrough", "Moophisto shows you this page step by step.")
  panel.tabs = {}
  Tab("gifts", "Gifts, Presents", PAD, 90)
  Tab("mine", "My finds", PAD + 93, 58)
  Tab("event", "Bosses, merchant", PAD + 154, 102)
  Tab("groups", "Boss groups", PAD + 259, 81)

  local gifts = panel.gifts

  Text(gifts, "GameFontDisableSmall", PAD, -62, inner):SetText("Your zone")
  panel.zone = Text(gifts, "GameFontHighlightLarge", PAD, -75, inner)
  panel.detail = Text(gifts, "GameFontHighlightSmall", PAD, -94, inner)

  local y = -115

  Text(gifts, "GameFontDisableSmall", PAD, y, inner):SetText("Nearest to you")
  panel.near, panel.finds = {}, {}

  for index = 1, ROWS do
    panel.near[index] = Row(gifts, y - 14 - (index - 1) * ROW)
  end

  y = y - 14 - ROWS * ROW - 8
  Text(gifts, "GameFontDisableSmall", PAD, y, inner):SetText("Latest finds")

  for index = 1, ROWS do
    panel.finds[index] = Row(gifts, y - 14 - (index - 1) * ROW)
  end

  y = y - 14 - ROWS * ROW - 10

  local right = PAD + (inner - 6) / 2 + 6

  panel.arrow = Button("Start the arrow", PAD, y, function() FF.ShowArrow(not FF.db.arrow) end, inner, nil, "main", "It points to the nearest one that your account hasn't opened, and then to the next.")
  panel.skip = Button("Skip this one", PAD, y - 31, FF.Skip, nil, nil, nil, "On to the next one. This one comes again tomorrow. If you've been there and nothing opened, it stays off your list. /fv undo takes that back.")
  panel.add = {}
  AddButton("g", PAD, y - 55)
  AddButton("p", right, y - 55)
  -- counts for everyone, so this takes a second click, too
  panel.flag = Button("Nothing here, report it", PAD, y - 79, function()
    if GetTime() < flagUntil then
      flagUntil = 0
      FF.FlagHere()
    else
      flagUntil = GetTime() + 4
    end
  end, nil, nil, "quiet", "You stand where one should be, and nothing is there. When a second player says so, too, it goes off everybody's list. It takes a second click, and /fv undo takes it back.")
  panel.npc = Button("Look out for the NPC", right, y - 79, FF.TrackCommand, nil, nil, "quiet", "Nearly every Gift lies next to somebody. This tells you when that one comes into sight.")
  panel.possible = Tick("Possible ones: opened by one player so far", PAD, y - 104, function() FF.SetPossible(not FF.db.possible) end,
    "As soon as somebody else opens one, too, it isn't only possible any more.")

  local travel = Button("TP to nearest waystone", right, y - 31, function() FF.TravelNear(FF.target) end)

  panel.travel = travel

  travel:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Travel to the waystone nearest to the arrow's target")

    if not FF.target then
      GameTooltip:AddLine("The arrow has no target right now. Start it first.", 0.7, 0.7, 0.7)
    else
      GameTooltip:AddLine(FF.target.name or FF.Where(FF.target), 1, 1, 1)
      FF.TipTravel(GameTooltip, FF.target)
    end

    GameTooltip:AddLine("Ctrl+click on anything in the lists or on the map does the same for that one.", 0.5, 0.84, 1, 1)
    GameTooltip:Show()
  end)
  travel:SetScript("OnLeave", function() GameTooltip:Hide() end)
  panel.likely = Tick(FF.PREDICTED, PAD, y - 123, function() FF.SetLikely(not FF.db.likely) end,
    "Gifts that nobody has opened yet, where an algorithm expects them. About 8 out of 10 are right.")

  local third = (inner - 10) / 3

  panel.codes = {}
  panel.codes[1] = Button("Export a code", PAD, y - 146, function() FF.OpenExport() end, third, nil, "quiet", "All of your finds as text, for somebody without this addon's channel.")
  panel.codes[2] = Button("Import a code", PAD + third + 5, y - 146, function() FF.OpenImport() end, third, nil, "quiet", "Takes the finds out of a code that somebody has posted.")
  panel.codes[3] = Button("Settings", PAD + 2 * (third + 5), y - 146, function() FF.OpenMenu() end, third, nil, "quiet", "Sound, pop-ups, the chat tab, the icons on the map, and more. The same menu as with a right-click on the button at the minimap.")
  FF.BuildMine(panel.mine, -62)
  FF.BuildEvent(panel.event, -62)
  FF.BuildGroups(panel.groups, -62)

  y = y - 176
  panel.state = Text(panel, "GameFontHighlightSmall", PAD, y, inner)
  panel.total = Text(panel, "GameFontDisableSmall", PAD, y - 14, inner)
  -- how many use this, and how to reach Moophisto
  panel.footer = MooHerd:Footer(panel, "F")
  panel.footer:SetPoint("TOPLEFT", PAD, y - 31)
  panel.footer:SetWidth(inner - 6)      -- the corner for its size is next to it
  panel:SetHeight(-y + 52)
  FF.Sizable(panel, "panel", KeepPanel)

  local at, k = FF.db.panel, MooSize.K(panel)

  if at then
    panel:SetPoint(at[1], UIParent, at[2], at[3] / k, at[4] / k)
  else
    panel:SetPoint("CENTER", UIParent, "CENTER", 320 / k, 100 / k)
  end

  local since = 0

  panel:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since >= 1 then
      since = 0
      FF.Refresh()

      -- the first time that somebody sees a page
      for page in pairs(panel.tabs) do
        if panel[page]:IsShown() then
          FF.OfferWalk(page)
        end
      end
    end
  end)
  panel:SetScript("OnShow", function()
    FF.UpdateZone()
    FF.Census()
    FF.Refresh()
  end)
  tinsert(UISpecialFrames, "FrostveilFinderPanel")
  panel:Hide()
  ShowPage("gifts")
end

function FF.TogglePanel()
  if panel:IsShown() and panel.folded then
    panel:Fold(false)
  elseif panel:IsShown() then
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

  FF.Sound()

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
  popup.note:SetText(FF.Beside(spot) or "")
  popup:SetHeight(FF.Nearby(spot) and 58 or 44)
  popup:SetAlpha(1)
  popup:Show()
end

local function BuildPopup()
  popup = CreateFrame("Button", nil, UIParent)
  popup:SetWidth(270)
  popup:SetHeight(44)
  FF.Drag(popup, "popup", "TOP", 0, -90)
  popup:SetFrameStrata("HIGH")
  popup:Hide()
  Background(popup, 0.9)
  popup.icon = popup:CreateTexture(nil, "ARTWORK")
  popup.icon:SetPoint("LEFT", 8, 0)
  popup.icon:SetWidth(28)
  popup.icon:SetHeight(28)
  popup.head = Text(popup, "GameFontNormal", 44, -8, 218)
  popup.body = Text(popup, "GameFontHighlightSmall", 44, -24, 218)
  popup.note = Text(popup, "GameFontHighlightSmall", 44, -38, 218)
  popup.note:SetTextColor(1, 0.82, 0.45)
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
    Switch(FF.PREDICTED, "likely", FF.SetLikely),
    Switch("Tell me about world bosses and their groups", "bossnews"),
    { text = "My finds, all characters", notCheckable = true, func = function() FF.OpenPage("mine") end },
    { text = "World bosses and their timers", notCheckable = true, func = FF.OpenEvent },
    { text = "World Boss Group Finder", notCheckable = true, func = FF.OpenGroups },
    { text = "Export a code", notCheckable = true, func = function() FF.OpenExport() end },
    { text = "Import a code", notCheckable = true, func = function() FF.OpenImport() end },
    { text = "Hide this button (/fv button brings it back)", notCheckable = true, func = function() FF.SetButton(false) end },
  }, menuFrame, "cursor", 0, 0, "MENU")
end

FF.OpenMenu = OpenMenu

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
