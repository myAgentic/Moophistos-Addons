-- The window: a menu at the left with a door for every part of Bull Necessities, the settings behind the wheel, and Moophisto on top. The pages
-- are in the files that start with "Page". It's exactly as big as the window of Moophisto's Tradesman Panel, because that one takes its place
-- when its door is clicked, see Panel.lua.

local _, BN = ...

local UI = BN.UI
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local WIDTH, HEIGHT = 832, 434
local LEFT, TOP = 166, 44               -- where a page begins
local FOLDED, BAR = 372, 42             -- its size when it's folded up
local MENU, DOOR, NEXT = 146, 27, 29    -- how wide the menu is, how high a door, and how far it is to the next one: that's enough room for thirteen

BN.WIDE, BN.HIGH = 652, HEIGHT - TOP - 14

local window, wheel
local pages, order = {}, {}
local current = "routes"

-- A page: { name, title, plain = what that is, second = the title goes on in the second line, moo = the place of its picture in Moos.tga, hat = what
-- Moophisto wears there, build(frame), refresh(), show(), running() = is something of it on right now, go() = its door leads
-- out of this window, and it returns false when it can't, open() = does the window that it leads to show it right now, shut() closes that one }
function BN.Page(page)
  pages[page.name] = page

  if page.title then
    order[#order + 1] = page
  end
end

-- all that have a door in the menu, in their order
function BN.Pages()
  return order
end

function BN.PageOpen(name)
  if not window or not window:IsShown() or window.folded then
    return false
  end

  return current == name or name == "shared" and current == "tomes" and BN.TomesView and BN.TomesView() == "shared" or false
end

local function Draw()
  if not window or not window:IsShown() or window.folded then
    return
  end

  local page = pages[current]

  for _, one in ipairs(order) do
    local open = one.name == current
    local on = one.running and one.running()

    one.tab.back:SetTexture(open and 0.27 or 0.105, open and 0.19 or 0.08, open and 0.33 or 0.14, 1)
    one.tab.label:SetTextColor(open and 1 or 0.93, open and 0.87 or 0.84, open and 0.6 or 0.86)
    UI.Show(one.tab.line, open)
    UI.Show(one.tab.on, on)

    -- something new: a number instead of the dot
    local count = one.badge and one.badge() or 0

    UI.Show(one.tab.badge, count > 0)
    one.tab.count:SetText(count > 0 and (count > 99 and "99" or count) or "")
  end

  if window.beta then
    window.beta:SetPoint("TOPLEFT", 56 + window.title:GetStringWidth(), -17)
  end

  window.face:Wear(page.hat)
  window.footer:Refresh()
  wheel:Look(current == "settings" and "on" or "quiet")

  if page.refresh then
    page.refresh()
  end
end

local function Open(name, more)
  if not window then
    return
  end

  current = pages[name] and name or current

  for _, page in pairs(pages) do
    if page.frame then
      UI.Show(page.frame, page.name == current)
    end
  end

  local page = pages[current]

  if not page.frame then
    page.frame = CreateFrame("Frame", nil, window.body)
    page.frame:SetPoint("TOPLEFT", LEFT, -TOP)
    page.frame:SetWidth(BN.WIDE)
    page.frame:SetHeight(BN.HIGH)
    page.build(page.frame)
  end

  if page.show then
    page.show(more)
  end

  BN.Changed()
end

function BN.OpenPage(name, more)
  BN.CloseGuide()

  if window and not (pages[name] and pages[name].go and pages[name].go(more)) then
    window:Show()
    window:Fold(false)
    Open(name, more)
  end
end

-- something has moved above the window: does Moophisto still have room there?
function BN.FitWindow()
  if window and window:IsShown() and not window.folded then
    window.face:Fit()
  end
end

-- the page that you've been on
function BN.LastPage()
  return current
end

-- where the window is: its middle, in the units of the screen. BN.PlaceWindow(x, y) puts it there.
function BN.WindowPlace()
  if window then
    return UI.Middle(window)
  end
end

function BN.PlaceWindow(x, y)
  if window and x and y then
    window:Fold(false)
    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
    window.face:Fit()
  end
end

function BN.CloseWindow()
  if window then
    window:Hide()
  end
end

function BN.Toggle()
  if window and window:IsShown() and not window.folded then
    window:Hide()
  else
    BN.OpenPage(BN.Mode() or current)
  end
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesWindow", UIParent)
  window:SetWidth(WIDTH)
  window:SetHeight(HEIGHT)
  -- folded up right here it doesn't touch the pointer
  UI.Place(window, "window", 0, 16)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  UI.Drag(window, "window", function(self) self.face:Fit() end)
  -- the bar hangs below the window as long as that's open
  window:SetScript("OnShow", function(self)
    self.face:Fit()
    BN.Changed()
  end)
  window:SetScript("OnHide", BN.Changed)
  UI.Fill(window, 0.085, 0.065, 0.115, 0.985)

  -- contour lines like on a map, the only decoration that there is
  local map = UI.Art(window, "Contours", 0, 0, WIDTH, HEIGHT, "BACKGROUND")

  map:SetTexCoord(0, WIDTH / 1024, 0, HEIGHT / 512)
  map:SetVertexColor(1, 1, 1)
  UI.Edge(window, 0.75)
  tinsert(UISpecialFrames, "BullNecessitiesWindow")
  UI.Art(window, "Icon", 11, -6, 30)

  local body = UI.Body(window)

  local title = UI.Line(window, "GameFontNormalLarge", 50, -12, 262)

  title:SetText(BN.TITLE)

  if BN.BETA then
    local beta = CreateFrame("Frame", nil, window)

    window.beta, window.title = beta, title
    beta:SetWidth(30)
    beta:SetHeight(12)
    beta:EnableMouse(true)
    UI.Line(beta, "GameFontHighlightSmall", 0, 0, 34):SetText(UI.EMBER .. BN.BETA .. "|r")
    UI.Tip(beta, "This is a beta", "It's new, and not many players have tried all of it. Does something go wrong? \"Ideas or bugs?\" at the bottom of this window has a text for Moophisto.")
  end

  window.face = UI.Face(window, 320, 8, "Click me, and I explain how everything works.", function() BN.ShowGuide() end)
  window.note = UI.Line(body, "GameFontHighlightSmall", 552, -14, 180, "RIGHT")
  window.note:SetTextColor(0.8, 0.74, 0.8)

  -- how many use this, and how to reach Moophisto
  window.footer = MooHerd:Footer(body, "B")
  window.footer:SetPoint("TOPLEFT", WIDTH - BN.WIDE - 14, 15 - HEIGHT)
  window.footer:SetWidth(BN.WIDE)

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -14, -9)
  UI.Tip(close, "Close")
  local cross = UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY")

  cross:SetVertexColor(0.95, 0.88, 0.8)

  UI.Fold(window, FOLDED, BAR, -40, -9, 22, function(folded)
    UI.Show(window.face, not folded)
    map:SetWidth(window:GetWidth())
    map:SetHeight(window:GetHeight())
    map:SetTexCoord(0, window:GetWidth() / 1024, 0, window:GetHeight() / 512)

    if not folded then
      window.face:Fit()
    end
  end)

  wheel = UI.Button(body, "", WIDTH - 88, -9, 22, function() Open(current == "settings" and "routes" or "settings") end, "quiet", 22)

  UI.Art(wheel, "Wheel", 3, -3, 16, 16, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(wheel, "Settings")

  for index, page in ipairs(order) do
    local tab = CreateFrame("Button", nil, body)

    tab:SetPoint("TOPLEFT", 10, -TOP - (index - 1) * NEXT)
    tab:SetWidth(MENU)
    tab:SetHeight(DOOR)
    tab.back = UI.Fill(tab, 0.105, 0.08, 0.14, 1)
    UI.Edge(tab, 0.3)
    tab.icon = UI.Moo(tab, page.moo, 5, -1, 25)
    tab.label = UI.Line(tab, "GameFontNormal", 37, -2, MENU - 39)
    tab.plain = UI.Line(tab, page.second and "GameFontNormalSmall" or "GameFontHighlightSmall", 37, -14, MENU - 39)
    tab.plain:SetText(page.second or page.plain or "")

    if not page.second then
      tab.plain:SetTextColor(0.7, 0.64, 0.72)
    end

    tab.label:SetText(page.title)
    -- the door that's open: a golden line at its left
    tab.line = tab:CreateTexture(nil, "OVERLAY")
    tab.line:SetTexture(0.93, 0.68, 0.24, 1)
    tab.line:SetPoint("TOPLEFT")
    tab.line:SetPoint("BOTTOMLEFT")
    tab.line:SetWidth(3)
    tab.line:SetHeight(1)
    -- a green dot: this one is running
    tab.on = UI.Art(tab, "Dot", MENU - 13, -5, 8, 8, "OVERLAY")
    tab.on:SetVertexColor(0.5, 0.85, 0.58)
    tab.badge = UI.Fill(tab, 0.85, 0.42, 0.16, 1, "ARTWORK")
    tab.badge:ClearAllPoints()
    tab.badge:SetPoint("TOPLEFT", MENU - 24, -4)
    tab.badge:SetWidth(18)
    tab.badge:SetHeight(13)
    tab.count = UI.Line(tab, "GameFontHighlightSmall", MENU - 24, -5, 18, "CENTER")

    local lit = tab:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(1, 0.9, 0.7, 0.07)
    lit:SetAllPoints()
    tab:SetScript("OnClick", function()
      PlaySound("igCharacterInfoTab")

      BN.OpenPage(page.name)
    end)
    UI.Tip(tab, page.title .. (page.second and " " .. page.second or ""), page.tip)
    page.tab = tab
  end

  window:Hide()
end

-- The button at the minimap

local button

local function Seat()
  local angle = math.rad(BN.opt.angle or 205)

  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(angle), 80 * math.sin(angle))
end

function BN.LayoutButton()
  if BN.opt.button and not button then
    button = CreateFrame("Button", "BullNecessitiesButton", Minimap)
    button:SetWidth(31)
    button:SetHeight(31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local face = button:CreateTexture(nil, "BACKGROUND")

    face:SetTexture(BN.ART .. "Icon")
    face:SetWidth(20)
    face:SetHeight(20)
    face:SetPoint("TOPLEFT", 7, -6)

    local ring = button:CreateTexture(nil, "OVERLAY")

    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetWidth(53)
    ring:SetHeight(53)
    ring:SetPoint("TOPLEFT")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnClick", function(_, which)
      if which == "RightButton" then
        BN.opt.strip = not BN.opt.strip
        BN.Changed()
      else
        BN.Toggle()
      end
    end)
    button:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local scale = Minimap:GetEffectiveScale()
        local mx, my = Minimap:GetCenter()
        local x, y = GetCursorPosition()

        BN.opt.angle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
        Seat()
      end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText(BN.TITLE, 1, 0.82, 0.4)
      GameTooltip:AddLine(BN.Tongue("Click: the window"), 1, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Right-click: " .. (BN.opt.strip and "hide" or "show") .. " the pointer"), 1, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Drag: move this button"), 1, 1, 1)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  if button then
    Seat()
    UI.Show(button, BN.opt.button)
  end
end

-- Commands

local HELP = {
  { "", "opens and closes the window" },
  { "route", "begins Moo's Routes here, or ends it" },
  { "level", "begins Moovelong, or ends it" },
  { "next", "goes on to the next place" },
  { "stop", "stops everything that it does for you" },
  { "where", "says where you are and where Moophisto points" },
  { "farm", "shows where to get cloth, ore, herbs and tomes. /bull farm silk looks for silk" },
  { "frost", "leads you to Frostveil Gifts and Presents, or stops that" },
  { "portal", "leads you to the nearest open Demonic Portal, or stops that" },
  { "map", "shows the map over the screen in dungeons and raids, or hides it. /bull map reset puts it back into the middle" },
  { "ranks", "opens MooRanks, for guild leaders and officers" },
  { "artisan", "shows how to become a Tormented Artisan" },
  { "cooldowns", "shows what can only be made once a day, for all of your characters, and what can be taken apart" },
  { "tools", "shows or hides the bar with all tools of the Toolbelt" },
  { "modules", "shows or hides the bar with all modules" },
  { "swap", "forgets Echoes that aren't in your build with orbs, and takes what it wants instead" },
  { "ask", "asks your target what it plays: Echoes, talents, gear. /bull ask Moobert asks Moobert" },
  { "web", "shows all Echoes of this life, and your past lives" },
  { "chat", "opens Moo Chat. /bull chat Moobert writes to Moobert" },
  { "debug", "shows what addons say to each other in hidden channels" },
  { "show", "brings the pointer back, or hides it" },
  { "arrow", "takes a simple arrow instead of Moophisto, or brings him back" },
  { "reset", "puts the pointer back into the middle" },
  { "settings", "opens the settings" },
  { "help", "shows how everything works, and this list" },
}

local COMMANDS = {
  [""] = BN.Toggle,
  route = function()
    if BN.Routes.On() then
      BN.SetMode(nil)
    else
      BN.Routes.Begin()
    end
  end,
  level = function()
    if BN.Level.On() then
      BN.SetMode(nil)
    else
      BN.Level.Begin()
    end
  end,
  next = function() BN.SkipNow() end,
  chat = function(name) BN.ToggleChat(name ~= "" and name or nil) end,
  debug = function() BN.ToggleDebug() end,
  -- everything that this addon does by itself, not only what the pointer shows
  stop = function()
    local off, lasting = {}, false

    if BN.Mode() then
      off[#off + 1] = BN.Mode() == "routes" and "Moo's Routes" or BN.Mode() == "farm" and "Moo's Farm" or BN.Mode() == "frost" and "Frostveil Finder" or BN.Mode() == "portal" and "Moo's Portals" or BN.Mode() == "lead" and "the way" or "Moovelong"
    end

    if BN.Swap.On() then
      off[#off + 1] = "swapping Echoes"
      BN.Swap.Stop(false)
    end

    if BN.opt.swap and BN.Build() then
      off[#off + 1], lasting = "swapping by itself at level 80", true
      BN.Swap.Switch(false)
    end

    if BN.opt.echoes and BN.Build() then
      off[#off + 1], lasting = "taking Echoes", true
      BN.opt.echoes = false
    end

    if BN.opt.talents and BN.Build() then
      off[#off + 1], lasting = "learning talents", true
      BN.opt.talents = false
    end

    if BN.opt.claim and #BN.Finished() > 0 then
      off[#off + 1], lasting = "turning in finished contracts", true
      BN.opt.claim = false
      BN.StopBoard()
    end

    if BN.Tree.Buys() then
      off[#off + 1], lasting = "buying the skill tree", true
      BN.Tree.Switch(false)
    end

    if BN.Mode() then
      BN.SetMode(nil)
    end

    -- what's unfinished in the dungeon that you've left stays in your quest log
    if BN.HasSoon("leave") then
      off[#off + 1] = "giving up contracts"
      BN.me.visited = {}
      BN.StopSoon("leave")
    end

    BN.StopSoon("echo")
    BN.StopSoon("swap")
    BN.StopSoon("talents")
    BN.StopSoon("tree")
    BN.Say(off[1] and "Stopped: %s." or "Nothing is on.", table.concat(off, ", "))

    if lasting then
      BN.Say("That stays off. The settings have the ticks for it.")
    end
  end,
  -- for checking the hand: everything that it's made of
  where = function()
    local x, y, _, map = BN.Here()
    local target = BN.Target()

    BN.Say(x and format("You: %s, %d %d on map %d.", BN.Where({ map = map, x = x, y = y }), x, y, map) or "I can't tell where you are.")
    BN.Say(target and format("Target: %s, %d %d on map %d, %s.", BN.Where(target), target.x, target.y, target.map, BN.Far(target) and BN.Plural(BN.Round(BN.Far(target)), "yard")
      or "another continent") or "No target.")
  end,
  show = function() BN.opt.strip = not BN.opt.strip end,
  arrow = function() BN.SwapGuide() end,
  reset = function() BN.ResetPointer() end,
  tomes = function() BN.OpenPage("tomes") end,
  swap = function()
    BN.OpenPage("tomes", "swap")

    if not BN.Build() then
      BN.Say("Follow a build first.")
    end
  end,
  tree = function() BN.OpenPage("tree") end,
  tool = function() BN.Tools.SetBar(not BN.Tools.BarIsOn()) end,
  module = function() BN.Modules.Set(not BN.opt.modules) end,
  web = function() BN.OpenPage("web", "web") end,
  live = function() BN.OpenPage("web", "web") end,
  farm = function(rest) BN.OpenPage("farm", rest ~= "" and rest or nil) end,
  frost = function()
    if BN.Frost.On() then
      BN.SetMode(nil)
    else
      BN.Frost.Begin()
    end
  end,
  portal = function()
    if BN.Portals.On() then
      BN.SetMode(nil)
    else
      BN.Portals.Begin()
    end
  end,
  rift = function() BN.OpenPage("portal") end,
  gift = function() BN.OpenPage("frost") end,
  present = function() BN.OpenPage("frost") end,
  ask = function(rest) BN.Live.Open(rest) end,
  look = function(rest) BN.Live.Open(rest) end,
  board = function() BN.Tools.OpenView("board") end,
  belt = function() BN.OpenPage("belt") end,
  toolbelt = function() BN.OpenPage("belt") end,
  vendor = function() BN.OpenPage("belt", "vendor") end,
  loot = function() BN.OpenPage("belt", "loot") end,
  salvage = function() BN.OpenPage("belt", "salvage") end,
  panel = function() BN.OpenPage("panel") end,
  crafts = function() BN.OpenPage("crafts") end,
  professions = function() BN.OpenPage("crafts") end,
  artisan = function() BN.OpenArtisan() end,
  rank = function() BN.OpenPage("ranks") end,
  cooldown = function()
    if not BN.OpenPanel("cooldowns") then
      BN.OpenPage("crafts")
    end
  end,
  map = function(word)
    if lower(word or "") == "reset" then
      BN.Over.Reset()
    else
      BN.Over.Switch(not BN.opt.over)
    end
  end,
  overlay = function() BN.Over.Switch(not BN.opt.over) end,
  options = function() BN.OpenPage("settings") end,
  setting = function() BN.OpenPage("settings") end,
}

local function List()
  for _, line in ipairs(HELP) do
    BN.Say("|cffffd166/bull %s|r %s", line[1], line[2])
  end
end

COMMANDS.help = function()
  List()
  BN.ShowGuide()
end

-- what a word does, or nil
local function Known(word)
  word = lower(word or "")

  return word ~= "" and (COMMANDS[word] or COMMANDS[(gsub(word, "s$", ""))]) or nil
end

local function Command(text)
  local word, rest = match(text or "", "^%s*(%S*)%s*(.-)%s*$")
  local run = Known(word) or word == "" and COMMANDS[""]

  if not BN.ready then
    return
  elseif run then
    run(rest or "")
    BN.Changed()
  else
    List()
  end
end

BN.Start(function()
  Build()
  BN.LayoutButton()
  BN.View(Draw)
  SLASH_BULLNECESSITIES1 = "/bull"
  SLASH_BULLNECESSITIES2 = "/bullnecessities"
  SlashCmdList.BULLNECESSITIES = function(text) BN.Safe(Command, text) end
  -- /moo is one of the game's own emotes, so it still moos. Only with a word that belongs here, like /moo debug, it's a command.
  SLASH_BULLNECESSITIESMOO1 = "/moo"
  SlashCmdList.BULLNECESSITIESMOO = function(text)
    if Known(match(text or "", "^%s*(%S*)")) then
      BN.Safe(Command, text)
    else
      DoEmote("MOO", text)
    end
  end
end)

-- for the key bindings
BINDING_HEADER_BULLNECESSITIES = "Bull Necessities by Moophisto"

local KEYS = { WINDOW = "Open and close the window", POINTER = "Show and hide the pointer", NEXT = "Next place", NO = "Say no to what's about to happen", YES = "Say yes to it",
  CHAT = "Moo Chat: answer the last whisper", MAP = "Map over the screen" }

function BN.NameKeys()
  for key, text in pairs(KEYS) do
    _G["BINDING_NAME_BULLNECESSITIES_" .. key] = BN.Tongue(text)
  end
end

BN.NameKeys()

function BullNecessities_Key(what)
  if BN.ready then
    BN.Safe(function()
      if what == "window" then
        BN.Toggle()
      elseif what == "pointer" then
        BN.opt.strip = not BN.opt.strip
      elseif what == "next" then
        BN.SkipNow()
      elseif what == "yes" then
        BN.SayYes(true)
      elseif what == "map" then
        BN.Over.Switch(not BN.opt.over)
      elseif what == "chat" then
        BN.AnswerChat(BN.KeyLetters("BULLNECESSITIES_CHAT"))
      else
        BN.SayNo()
      end

      BN.Changed()
    end)
  end
end

-- the line at the top right: what the server says about your run
function BN.HeadLine(text)
  if window then
    window.note:SetText(text)
  end
end
