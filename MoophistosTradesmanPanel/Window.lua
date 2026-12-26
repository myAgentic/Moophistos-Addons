-- The window: a menu at the left, a page at the right, an evening above the city behind it, and Moophisto on top. At the auction house it
-- lies on top of the game's own window, with three tabs below. The pages themselves are in the files that start with "Page".

local ADDON, TP = ...

local UI = TP.UI
local format, gsub, lower = string.format, string.gsub, string.lower

local WIDTH, HEIGHT = 832, 434          -- as wide as the auction house, and just high enough to leave its tabs free
local ART = "Interface\\AddOns\\" .. ADDON .. "\\"
local MENU = 126
local REACH = 10                        -- the line of the open page goes on up to the page itself

TP.WIDE, TP.HIGH = 676, 372             -- the room that a page has
-- the second line of a door: what's behind it right now. Pages put a function in here, see TP.Lines.
TP.Lines = {}

function TP.Line(name)
  return TP.Lines[name] and TP.Lines[name]() or ""
end

local window, content
local pages, order = {}, {}
local current                           -- the page that shows
local stale, clock = false, 0
local docked = false                    -- lies on top of the auction house
local tabs = {}
local guided = false                    -- the how-to has had its turn in this session

-- A page: { name, title, icon, place in the menu, build(frame), refresh(), show(), hide(), news(), parts(), gold() }. news: a short text for the
-- menu. parts: names for what a walkthrough can point at, see Walk.lua: a frame, several of them, or { frame, x, y, width, height } for a piece
-- of one. And what it wants to know about the page. gold: this one has a big golden button in the menu. Returns the second line on it, and
-- whether that's an alarm: something waits for an answer.
function TP.Page(page)
  pages[page.name] = page
  order[#order + 1] = page
  table.sort(order, function(a, b) return a.place < b.place end)
end

function TP.Shows(name)
  return window and window:IsShown() and current == name or false
end

function TP.Visible()
  return window and window:IsShown() and true or false
end

-- The menu has seven doors, and each one says what's behind it right now. { icon, title, its pages }. A door with several pages shows them as
-- smaller lines below itself as long as it's open, and the first of them is the one that opens. The settings are the wheel at the top.
local DOORS = {
  { "INV_Misc_Map_01", "Home", { "home" } },
  { "*Coin", "DP market", { "market" } },
  { "INV_Misc_Coin_02", "Sell", { "sell", "mine", "clean" } },
  { "INV_Misc_Bag_10_Green", "Buy", { "buy", "quests", "deals" } },
  { "INV_Misc_Book_09", "Echo tomes", { "tomes", "ranks" } },
  { "INV_Letter_15", "Mail and gold", { "mail", "gold" } },
  { "INV_Misc_GroupLooking", "Services", { "services" } },
}
local HIGH, BIGGER, SPACE = 39, 48, 4   -- the height of a door, of the golden one, and what's between two of them
local LOW, NEAR, IN = 19, 2, 14         -- the smaller lines: their height, what's between them, and how far they stand to the right

local function DoorOf(name)
  for _, door in ipairs(DOORS) do
    for _, page in ipairs(door[3]) do
      if page == name then
        return door
      end
    end
  end
end

-- the parts of a page, and those of the window: its menu, the buttons in the menu, and what's at the top
function TP.Parts(name)
  local page, parts = pages[name], {}

  if window and page then
    for part, what in pairs(page.frame and page.parts and page.parts() or {}) do
      parts[part] = what
    end

    local door = DoorOf(name)
    local own = page.button and page.button:IsVisible()

    -- line, title: what to click in the menu to get there. That's the door as long as it's shut.
    parts.page, parts.menu = page.frame, { DOORS[1].button, DOORS[#DOORS].button }
    parts.line, parts.title = own and page.button or door and door.button, (own or not door) and (page.line or page.title) or door[2]
    parts.walk, parts.help, parts.window = window.walk, window.help, window
  end

  return parts
end

-- the page that shows, or nil
function TP.Current()
  return TP.Visible() and current or nil
end

-- What shows right now, or did until something else has pushed it off the screen a moment ago: the page, and whether the auction house was open
local gone                              -- { page, house, at }

function TP.WasUp()
  if TP.Visible() then
    return current, TP.AtAuction()
  elseif gone and GetTime() - gone.at < 0.5 then
    return gone.page, gone.house
  end
end

-- puts the doors where they belong, and the pages of the open one below it
local function Layout(open)
  local top = 44

  for _, door in ipairs(DOORS) do
    door.button:ClearAllPoints()
    door.button:SetPoint("TOPLEFT", 10, -top)
    top = top + door.button:GetHeight()

    for _, name in ipairs(#door[3] > 1 and door[3] or {}) do
      local line = pages[name].button

      UI.Show(line, door == open)

      if door == open then
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", 10 + IN, -top - NEAR)
        top = top + NEAR + LOW
      end
    end

    top = top + SPACE
  end
end

-- the page that shows: a bright line with a white bar that goes on up to the page itself
local function Mark(button, on)
  if button.on ~= on then
    button.on = on
    button.back:ClearAllPoints()
    button.back:SetPoint("TOPLEFT")
    button.back:SetPoint("BOTTOMRIGHT", on and REACH or 0, 0)
    UI.Show(button.mark, on)
  end
end

-- on a bright line all words are white
local function Plain(text)
  return "|cffffffff" .. gsub(gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", "") .. "|r"
end

local laid                              -- the door that was open when the menu was laid out

local function Refresh()
  if not window or not window:IsShown() or not current then
    return
  end

  window.gold:SetText(TP.Money(GetMoney()))

  local open = DoorOf(current)

  if laid ~= (open or DOORS) then
    laid = open or DOORS
    Layout(open)
  end

  for _, door in ipairs(DOORS) do
    local button, on, several = door.button, door == open, #door[3] > 1

    Mark(button, on and not several)

    if button.alarm then
      local news, alarm = pages.market.gold()

      -- the light goes over it when something is new there, not all the time
      if button.said ~= news then
        button.said, button.newAt = news, GetTime()
      end

      button.still = on
      UI.Show(button.chosen, on)
      UI.Show(button.alarm, alarm)
      button.news:SetText(news)
      button.news:SetTextColor(alarm and 1 or 0.16, alarm and 1 or 0.07, alarm and 1 or 0.02)
      button.news:SetShadowColor(alarm and 0 or 1, alarm and 0 or 0.94, alarm and 0 or 0.66, 0.6)
    else
      local shade = on and (several and { 0.36, 0.21, 0.07, 1 } or { 0.6, 0.35, 0.1, 1 }) or { 0.05, 0.045, 0.05, 0.86 }
      local text = TP.Line(door[3][1])

      button.back:SetTexture(unpack(shade))
      button.label:SetTextColor(1, on and 1 or 0.82, on and 1 or 0)
      button.news:SetText(on and Plain(text) or text)
    end

    for _, name in ipairs(several and on and door[3] or {}) do
      local page = pages[name]
      local line, shows = page.button, name == current

      Mark(line, shows)
      line.back:SetTexture(shows and 0.6 or 0.05, shows and 0.35 or 0.045, shows and 0.1 or 0.05, shows and 1 or 0.86)
      line.label:SetTextColor(1, shows and 1 or 0.82, shows and 1 or 0)

      local news = page.news and page.news() or ""

      line.news:SetText(shows and Plain(news) or news)
    end
  end

  local page = pages[current]

  if page.refresh then
    TP.Safe(page.refresh, page.frame)
  end
end

function TP.Changed()
  stale = true
end

-- a line at the bottom of the window: what has just happened, or why something didn't
function TP.Tell(text, bad)
  if window and window:IsShown() then
    window.word:SetText(bad and UI.ORANGE .. text .. "|r" or text)
    window.strip.till = GetTime() + 12
    window.strip:Show()
  elseif text ~= "" then
    TP.Say(text)
  end
end

-- Something good has happened: Moophisto sees gold, and right below him it says in big words what it was
function TP.Cheer(text)
  TP.Happy()

  if window and window:IsShown() then
    window.cheer.text:SetText(text)
    window.cheer.till = GetTime() + 4
    window.cheer:Show()
  end
end

-- the picture behind everything, or just a dark color
function TP.SetSky(on)
  TP.opt.cow = on

  if window then
    UI.Show(window.sky, on)
    UI.Show(window.plain, not on)
  end
end

-- Moophisto on top of the window. There's only one of him: when he sits on something else, he isn't here.
local elsewhere = {}

local function ShowFace()
  if window then
    UI.Show(window.face, TP.opt.face and not next(elsewhere))
  end
end

function TP.SetFace(on)
  TP.opt.face = on
  ShowFace()
end

function TP.FaceIsOn(popup, on)
  elsewhere[popup] = on or nil
  ShowFace()
end

-- to Dalaran, to meet somebody
function TP.Travel()
  local ok, why = TP.GoToDalaran()

  TP.Tell(ok and "On the way to Dalaran. Stand still until the cast is done." or why, not ok)
end

local function Build()
  window = CreateFrame("Frame", "TradesmanPanelWindow", UIParent)
  window:SetWidth(WIDTH)
  window:SetHeight(HEIGHT)
  window:SetPoint("CENTER", 0, 40)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self)
    if not docked then
      self:StartMoving()
    end
  end)
  window:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self.face:Fit()
  end)
  window:Hide()
  tinsert(UISpecialFrames, "TradesmanPanelWindow")

  window.sky = window:CreateTexture(nil, "BACKGROUND")
  window.sky:SetTexture(ART .. "Sky")
  window.sky:SetTexCoord(0, WIDTH / 1024, 0, HEIGHT / 512)
  window.sky:SetAllPoints()
  window.plain = window:CreateTexture(nil, "BACKGROUND")
  window.plain:SetTexture(0.1, 0.085, 0.115, 1)
  window.plain:SetAllPoints()
  UI.Edge(window, 0.95)

  local bar = window:CreateTexture(nil, "BORDER")

  bar:SetTexture(0.03, 0.025, 0.035, 0.72)
  bar:SetPoint("TOPLEFT", 1, -1)
  bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetHeight(35)

  local icon = window:CreateTexture(nil, "ARTWORK")

  icon:SetTexture(ART .. "Icon")
  icon:SetPoint("TOPLEFT", 10, -4)
  icon:SetWidth(29)
  icon:SetHeight(29)

  local title = window:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")

  title:SetPoint("TOPLEFT", 48, -10)
  title:SetText("Moophisto's Tradesman Panel")

  local version = window:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

  version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 1)
  version:SetText(TP.VERSION)

  window.gold = UI.Label(window, "GameFontHighlight", 472, -12, 150, "RIGHT")
  window.walk = UI.Quiet(UI.Push(window, "Walkthrough", 640, -7, 98, function() TP.Walkthrough() end))
  UI.Tip(window.walk, "Walkthrough", "Pick what you want to do, for example sell something, and I take you there step by step and point at every button.")

  window.help = UI.Quiet(UI.Push(window, "?", 742, -7, 24, function() TP.Guide() end))
  UI.Tip(window.help, "What's this page?", "Explains the page that you're on. A click on Moophisto does the same, and /mtp help.")

  window.face = UI.Face(window, 320, 8, "MEDIUM", "Click me, and I explain this page to you.", function() TP.Guide() end)
  TP.SetSky(TP.opt.cow)
  TP.SetFace(TP.opt.face)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", 0, -2)
  close:SetScript("OnClick", function()
    -- at the auction house the cross closes all of it. The game's own window is one tab away.
    if docked then
      HideUIPanel(AuctionFrame)
    end

    TP.Close()
  end)

  -- a line of the menu: a dark back, and a white bar at the left for the page that shows
  local function AddLine(width, height, go, title, about)
    local button = CreateFrame("Button", nil, window)

    button:SetWidth(width)
    button:SetHeight(height)
    button:SetScript("OnClick", go)
    button.back = button:CreateTexture(nil, "BACKGROUND")
    button.back:SetAllPoints()
    button.mark = button:CreateTexture(nil, "OVERLAY")
    button.mark:SetTexture(1, 0.98, 0.9, 1)
    button.mark:SetPoint("TOPLEFT")
    button.mark:SetPoint("BOTTOMLEFT")
    button.mark:SetWidth(3)
    button.lit = button:CreateTexture(nil, "HIGHLIGHT")
    button.lit:SetAllPoints()
    button.lit:SetTexture(0.91, 0.6, 0.27, 0.2)
    button.on = false
    button.mark:Hide()
    UI.Tip(button, title, about)

    return button
  end

  for _, door in ipairs(DOORS) do
    local golden, first = door[1] == "*Coin", pages[door[3][1]]
    local button = AddLine(MENU, golden and BIGGER or HIGH, function() TP.Go(door[3][1]) end, door[2], first.about)

    button.icon = UI.Icon(button, golden and 5 or 7, golden and -8 or -9, golden and 32 or 21)
    button.label = UI.Label(button, "GameFontNormal", golden and 41 or 34, golden and -10 or -6, MENU - 34)
    button.news = UI.Label(button, "GameFontHighlightSmall", golden and 41 or 34, golden and -27 or -22, MENU - 36)
    button.news:SetHeight(12)
    UI.Picture(button.icon, door[1])
    button.label:SetText(door[2])

    if golden then
      UI.Gild(button.back, "gold")
      UI.Shine(button)
      UI.Rim(button)
      button.lit:SetTexture(1, 1, 1, 0.22)
      button.label:SetTextColor(0.16, 0.07, 0.02)
      button.label:SetShadowColor(1, 0.94, 0.66, 0.6)
      button.alarm = button:CreateTexture(nil, "ARTWORK")
      button.alarm:SetTexture(0.55, 0.04, 0.02, 1)
      button.alarm:SetPoint("TOPLEFT", 37, -25)
      button.alarm:SetPoint("BOTTOMRIGHT", -4, 6)
      button.chosen = CreateFrame("Frame", nil, button)
      button.chosen:SetPoint("TOPLEFT", 2, -2)
      button.chosen:SetPoint("BOTTOMRIGHT", -2, 2)
      UI.Edge(button.chosen, 1, 1, 0.98, 0.9)
    else
      UI.Edge(button, 0.4)
    end

    door.button = button

    for _, name in ipairs(door[3]) do
      local page = pages[name]

      if #door[3] == 1 then
        page.button = button
      else
        local line = AddLine(MENU - IN, LOW, function() TP.Go(name) end, page.line or page.title, page.about)

        UI.Edge(line, 0.3)
        line.label = UI.Label(line, "GameFontNormalSmall", 9, -4, MENU - IN - 36)
        line.label:SetText(page.line or page.title)
        line.news = UI.Label(line, "GameFontHighlightSmall", MENU - IN - 36, -4, 30, "RIGHT")
        line:Hide()
        page.button = line
      end
    end
  end

  -- the settings: a wheel at the top
  window.wheel = UI.Quiet(UI.Push(window, "", 770, -7, 26, function() TP.Go("settings") end))
  UI.Picture(UI.Icon(window.wheel, 5, -3, 16), "Trade_Engineering")
  UI.Tip(window.wheel, "Settings", "What the panel does by itself, and how it looks.")
  pages.settings.button = window.wheel

  content = CreateFrame("Frame", nil, window)
  content:SetPoint("TOPLEFT", 146, -44)
  content:SetWidth(TP.WIDE)
  content:SetHeight(TP.HIGH)

  -- the line at the bottom gets something dark behind it, or the grass eats it
  window.strip = CreateFrame("Frame", nil, window)
  window.strip:SetPoint("TOPLEFT", 146, 17 - HEIGHT)
  window.strip:SetWidth(TP.WIDE)
  window.strip:SetHeight(16)
  window.strip:SetFrameLevel(window:GetFrameLevel() + 45)               -- a walkthrough doesn't make it dark
  window.strip:Hide()

  local dark = window.strip:CreateTexture(nil, "BACKGROUND")

  dark:SetTexture(0.03, 0.025, 0.035, 0.85)
  dark:SetAllPoints()
  window.word = UI.Label(window.strip, "GameFontHighlightSmall", 6, -2, TP.WIDE - 12)
  window.word:SetHeight(12)

  -- the good news
  window.cheer = CreateFrame("Frame", nil, window)
  window.cheer:SetPoint("TOP", 0, -42)
  window.cheer:SetWidth(500)
  window.cheer:SetHeight(38)
  window.cheer:SetFrameLevel(window:GetFrameLevel() + 46)
  window.cheer:Hide()

  local face = window.cheer:CreateTexture(nil, "BACKGROUND")

  face:SetAllPoints()
  UI.Gild(face, "gold")
  UI.Rim(window.cheer)
  window.cheer.text = UI.Label(window.cheer, "GameFontNormalLarge", 10, -11, 480, "CENTER")
  window.cheer.text:SetHeight(18)
  window.cheer.text:SetTextColor(0.16, 0.07, 0.02)
  window.cheer.text:SetShadowColor(1, 0.94, 0.66, 0.6)

  -- behind a small window that wants an answer everything goes dark, so that no button of the page looks like one of its own
  window.shade = CreateFrame("Frame", nil, window)
  window.shade:SetPoint("TOPLEFT", 0, -36)
  window.shade:SetPoint("BOTTOMRIGHT")
  window.shade:SetFrameLevel(window:GetFrameLevel() + 44)
  window.shade:Hide()

  local sheet = window.shade:CreateTexture(nil, "BACKGROUND")

  sheet:SetTexture(0.02, 0.015, 0.03, 0.62)
  sheet:SetAllPoints()

  window:SetScript("OnShow", function(self)
    self.face:Fit()
    TP.Changed()
    TP.LassoGo()
  end)
  window:SetScript("OnHide", function()
    GameTooltip:Hide()
    UI.CloseQuestion()
    TP.DropPurchase()

    if pages[current] and pages[current].hide then
      TP.Safe(pages[current].hide)
    end

    gone = { page = current, house = docked, at = GetTime() }

    -- without this panel on top of it, the auction house shows its own first page again
    if docked then
      docked = false
      window:ClearAllPoints()
      window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)

      if TP.AtAuction() and AuctionFrame and AuctionFrame:IsShown() and AuctionFrameTab1 then
        AuctionFrameTab_OnClick(AuctionFrameTab1)
      end
    end
  end)
  window:SetScript("OnUpdate", function(_, elapsed)
    local asked = false

    clock = clock + elapsed

    for _, popup in ipairs(UI.asking) do
      asked = asked or popup:IsShown() and true
    end

    UI.Show(window.shade, asked)

    if window.cheer.till and GetTime() > window.cheer.till then
      window.cheer.till = nil
      window.cheer:Hide()
    end

    if window.strip.till and GetTime() > window.strip.till then
      window.strip.till = nil
      window.strip:Hide()
    end

    if clock >= (stale and 0.1 or 1) then
      clock, stale = 0, false
      Refresh()
    end
  end)
end

-- which of the three tabs at the auction house a page belongs to
local BELONGS = { mine = "sell", clean = "sell", quests = "buy", deals = "buy", ranks = "tomes" }

-- shows a page
function TP.Go(name)
  if not pages[name] then
    return
  end

  if not window then
    Build()
  end

  local page = pages[name]

  if current and current ~= name and pages[current].frame then
    pages[current].frame:Hide()

    if pages[current].hide then
      TP.Safe(pages[current].hide)
    end
  end

  if not page.frame then
    page.frame = CreateFrame("Frame", nil, content)
    page.frame:SetPoint("TOPLEFT", 0, 0)
    page.frame:SetWidth(TP.WIDE)
    page.frame:SetHeight(TP.HIGH)
    TP.Safe(page.build, page.frame)
  end

  current = name
  page.frame:Show()
  window:Show()

  if page.show then
    TP.Safe(page.show)
  end

  -- the tab below the auction house belongs to the page
  if docked then
    for _, tab in ipairs(tabs) do
      if tab.page == (BELONGS[name] or name) then
        PanelTemplates_SetTab(AuctionFrame, tab:GetID())
      end
    end
  end

  stale, clock = false, 0
  Refresh()

  if TP.opt.guide and not guided and not TP.Walking() then
    guided = true
    TP.Welcome()
  end
end

function TP.Close()
  if window then
    window:Hide()
  end
end

function TP.Toggle(name)
  if window and window:IsShown() and (not name or current == name) then
    TP.Close()
  else
    TP.Go(name or current or "home")
  end
end

-- At the auction house

local function Dock(name)
  docked = true
  TP.Go(name)
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", AuctionFrame, "TOPLEFT", 0, -1)
  window.face:Fit()
  stale = true
end

function TP.Docked()
  return docked
end

-- Something else has pushed this panel off the screen: back to its page. house: the auction house was open, too. If that's gone, the Toolbelt
-- opens it again, and it needs a moment between two things.
local coming                            -- { page, at } while the auction house is on its way back

function TP.ComeBack(page, house)
  if house and not TP.AtAuction() and TP.Owns("auction") then
    TP.After(2.7, function()
      if not TP.AtAuction() then
        coming = page and { page = page, at = GetTime() } or nil
        TP.OpenPart("auction")
      end
    end)
  end

  if page and TP.Current() ~= page then
    TP.Go(page)
  end
end

-- three tabs next to the game's own ones
local function AddTabs()
  for _, one in ipairs({ { "sell", "Moo: Sell" }, { "buy", "Moo: Buy" }, { "tomes", "Moo: Tomes" } }) do
    local number = (AuctionFrame.numTabs or 3) + 1
    local tab = CreateFrame("Button", "AuctionFrameTab" .. number, AuctionFrame, "AuctionTabTemplate")

    tab:SetID(number)
    tab:SetText(one[2])
    PanelTemplates_TabResize(tab, 0)    -- a tab only does that by itself when its window opens, and this one is open already
    tab:SetPoint("LEFT", _G["AuctionFrameTab" .. number - 1], "RIGHT", -8, 0)
    tab.page = one[1]
    PanelTemplates_SetNumTabs(AuctionFrame, number)
    PanelTemplates_EnableTab(AuctionFrame, number)
    tabs[#tabs + 1] = tab
  end

  hooksecurefunc("AuctionFrameTab_OnClick", function(self)
    for _, tab in ipairs(tabs) do
      if self == tab or self and self.GetID and self:GetID() == tab:GetID() then
        Dock(tab.page)
        return
      end
    end

    -- one of the others: this panel makes room
    if docked then
      docked = false
      TP.Close()
    end
  end)
end

TP.On("AUCTION_HOUSE_SHOW", function()
  -- the game builds its window with the same event
  TP.After(0, function()
    if not TP.AtAuction() or not AuctionFrame or not AuctionFrame:IsShown() then
      return
    end

    local page = coming and GetTime() - coming.at < 12 and coming.page or nil

    coming = nil

    if #tabs == 0 then
      AddTabs()
    end

    if TP.opt.first or window and window:IsShown() then
      AuctionFrameTab_OnClick(tabs[window and window:IsShown() and current == "tomes" and 3 or current == "buy" and 2 or 1])
    end

    if page and docked then
      TP.Go(page)
    end

    TP.LassoGo()
  end)
end)

TP.On("AUCTION_HOUSE_CLOSED", function()
  if docked and window then
    TP.Close()
  end
end)

-- The button at the minimap

local button

local function Place()
  local angle = math.rad(TP.opt.angle or 200)

  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(angle), 80 * math.sin(angle))
end

function TP.SetButton(on)
  if on and not button then
    button = CreateFrame("Button", "TradesmanPanelButton", Minimap)
    button:SetWidth(31)
    button:SetHeight(31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local icon = button:CreateTexture(nil, "BACKGROUND")

    icon:SetTexture(ART .. "Icon")
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("CENTER", 0, 1)

    local ring = button:CreateTexture(nil, "OVERLAY")

    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetWidth(53)
    ring:SetHeight(53)
    ring:SetPoint("TOPLEFT")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnClick", function(_, which) TP.Toggle(which == "RightButton" and "tomes" or nil) end)
    button:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local x, y = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        local mx, my = Minimap:GetCenter()

        TP.opt.angle = math.deg(math.atan2(y / scale - my, x / scale - mx))
        Place()
      end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    UI.Tip(button, "Moophisto's Tradesman Panel", function()
      local _, sum = TP.Everybody()

      return format("Left-click: open or close it.\nRight-click: TomeSearch.\n\nAll your gold: %s", TP.Money(sum))
    end)
    Place()
  end

  if button then
    UI.Show(button, on)
  end
end

-- Commands

local WORDS = { sell = "sell", buy = "buy", tome = "tomes", tomes = "tomes", tomesearch = "tomes", tomeranks = "ranks", mine = "mine",
  auctions = "mine", mail = "mail", gold = "gold", bank = "gold", clean = "clean", deals = "deals", deal = "deals", settings = "settings",
  options = "settings", home = "home", quests = "quests", quest = "quests", contracts = "quests",
  services = "services", service = "services", market = "market", dp = "market", requests = "market" }

SLASH_TRADESMAN1 = "/mtp"
SLASH_TRADESMAN2 = "/tradesman"
SLASH_TRADESMAN3 = "/tman"

SlashCmdList.TRADESMAN = function(text)
  local word = lower(strtrim(text or ""))

  if word == "dalaran" then
    TP.Travel()
  elseif word == "walkthrough" or word == "walk" or word == "tour" then
    TP.Walkthrough()
  elseif word == "" then
    TP.Toggle()
  elseif word == "help" or word == "guide" or word == "?" then
    TP.Guide()
  elseif word == "orders" or word == "order" then
    TP.GoOrders()
  elseif word == "shopping" or word == "list" then
    TP.ShowShopping()
  elseif WORDS[word] then
    TP.Go(WORDS[word])
  else
    TP.Say("/mtp opens the panel, /mtp help explains the page that you're on, and /mtp walkthrough shows you everything step by step. You can add a page: sell, buy, "
      .. "auctions, tomesearch, tomeranks, quests, mail, gold, clean, deals, dp, orders, services or settings. /mtp dalaran takes you there.")
  end
end

TP.OnStart(function()
  TP.SetButton(TP.opt.button)
end)
