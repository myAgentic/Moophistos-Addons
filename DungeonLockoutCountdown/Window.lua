-- The two windows: the Cowsino, and the settings. They look like those of Bull Necessities by Moophisto, only without its other modules.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local lower, match = string.lower, string.match

local TOP, SIDE = 44, 14                -- where a page begins in its window
local WALK = 80                         -- how wide the button for the walkthrough is
local FOLDED, BAR = 372, 42             -- a window's size when it's folded up

BN.WIDE, BN.HIGH = 520, 330

BN.TEXTSIZES = { 90, 130, 10 }          -- the smallest and the largest, and one step, in percent

local pages, drawing = {}, nil

-- how large the words are, without the windows around them
function BN.TextSize(percent)
  BN.opt.textsize = BN.Clamp(math.floor((tonumber(percent) or 100) + 0.5), BN.TEXTSIZES[1], BN.TEXTSIZES[2])
  BN.Refit()
  BN.Changed()
end

-- the light look or the dark one. on: true or false, without it the other one
function BN.Light(on)
  if on == nil then
    on = not BN.opt.light
  end

  BN.opt.light = on
  MooSkin.Set(on and "light" or "dark")
  BN.Changed()
end

-- { name, title, moo = its picture, big = { width, height }, build(frame), refresh(), show(more), parts() }
function BN.Page(page)
  pages[page.name] = page
end

function BN.HasPage(name)
  return pages[name] ~= nil
end

local function Open(window)
  return window ~= nil and window:IsShown() and not window.folded and true or false
end

function BN.WindowOf(name)
  local window = pages[name] and pages[name].window

  return Open(window) and window or nil
end

function BN.PageOpen(name)
  return BN.WindowOf(name) ~= nil
end

function BN.ClosePage(name)
  if BN.WindowOf(name) then
    BN.WindowOf(name):Hide()
  end
end

-- the line at the bottom, in the middle: what a page says about itself
function BN.HeadLine(text)
  if drawing then
    drawing.note:SetText(text)
  end
end

local function Draw()
  for _, page in pairs(pages) do
    if Open(page.window) then
      drawing = page.window
      drawing.footer:Refresh()

      local broken = page.refresh and not BN.Safe(page.refresh)

      if page.failed or broken then
        drawing.note:SetText(UI.EMBER .. BN.Tongue("Something is missing here. \"Ideas or bugs?\" says what.") .. "|r")
      end
    end
  end

  drawing = nil
end

local function Make(page)
  local wide, high = page.big and page.big[1] or BN.WIDE + 2 * SIDE, page.big and page.big[2] or BN.HIGH + TOP + 20
  local name, place = "DungeonLockoutCountdownPage" .. page.name, "page_" .. page.name
  local window = CreateFrame("Frame", name, UIParent)

  window.page = page.name
  window:SetWidth(wide)
  window:SetHeight(high)
  -- a small screen gets a smaller one
  UI.Sizable(window, place, false, math.min(1, (UIParent:GetWidth() - 16) / wide, (UIParent:GetHeight() - 16) / high))
  UI.Place(window, place, 0, page.big and 0 or 60)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  UI.Drag(window, place)
  window:SetScript("OnShow", BN.Changed)
  window:SetScript("OnHide", BN.Changed)
  UI.Fill(window, 0.085, 0.065, 0.115, 0.985)

  local map = UI.Art(window, "Contours", 0, 0, wide, high, "BACKGROUND")

  map:SetTexCoord(0, math.min(1, wide / 1024), 0, math.min(1, high / 512))
  MooSkin.Fill(map, "paper")
  UI.Edge(window)
  tinsert(UISpecialFrames, name)

  local body = UI.Body(window)

  MooSize.Corner(window, body, UI.Grip(body, 13))
  UI.Moo(window, page.moo or 17, 11, -7, 29)
  UI.Line(window, "GameFontNormalLarge", 49, -5, 280):SetText(page.title)

  local small = UI.Line(window, "GameFontHighlightSmall", 49, -26, 260)

  MooSkin.Ink(small, "soft"):SetText(BN.TITLE)

  local at = wide - 88

  window.wheel = UI.Button(body, "", at, -9, 22, function(_, button)
    if button == "RightButton" then
      BN.Light()
    elseif page.name == "settings" then
      window:Hide()
    else
      BN.OpenPage("settings")
    end
  end, "quiet", 22)
  MooSkin.Fill(UI.Art(window.wheel, "Wheel", 3, -3, 16, 16, "OVERLAY"), "ink")
  window.wheel:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(window.wheel, "Settings", "Right-click: bright windows, or dark ones again.")

  if page.name ~= "settings" then
    window.walk = UI.Button(body, "Walkthrough", at - 6 - WALK, -9, WALK, function() BN.Tour:Menu(page.name) end, "plain", 22)
    UI.Tip(window.walk, function(self) return BN.Tour:IsNew(self) and "New here? Moophisto shows you around." or "Walkthrough" end, "Moophisto shows you this page step by step, or any other one.")
  end

  window.footer = MooHerd:Footer(body, BN.LETTER)
  window.footer:SetPoint("TOPLEFT", SIDE, 15 - high)
  window.footer:SetWidth(wide - 2 * SIDE - 9)
  window.note = UI.Line(body, "GameFontHighlightSmall", SIDE + 150, 14 - high, wide - 2 * SIDE - 310, "CENTER")
  MooSkin.Ink(window.note, "soft")

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -14, -9)
  UI.Tip(close, "Close")
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"), "ink")
  UI.Fold(window, FOLDED, BAR, -40, -9, 22, function()
    map:SetWidth(window:GetWidth())
    map:SetHeight(window:GetHeight())
    map:SetTexCoord(0, math.min(1, window:GetWidth() / 1024), 0, math.min(1, window:GetHeight() / 512))
  end)
  window:Hide()

  return window
end

function BN.OpenPage(name, more)
  local page = pages[name]

  if not BN.ready or not page then
    return
  elseif not BN.Switch.On(name) then
    UI.Ask("The Cowsino is switched off", "Only the timer is on. Should the Cowsino For Moogenerates come back?", "Switch it on", function()
      BN.Switch.Set(name, true)
      BN.OpenPage(name, more)
    end, "Leave it off")

    return
  end

  if not page.window then
    page.window = Make(page)
    page.frame = CreateFrame("Frame", nil, page.window.body)
    page.frame:SetWidth(page.window:GetWidth() - 2 * SIDE)
    page.frame:SetHeight(page.window:GetHeight() - TOP - 14)
    page.frame:SetPoint("TOPLEFT", SIDE, -TOP)
    page.failed = not BN.Safe(page.build, page.frame) or nil
  end

  page.window:Show()
  page.window:Fold(false)
  page.window:Raise()

  if page.show then
    BN.Safe(page.show, more)
  end

  BN.Changed()
  BN.After(1.5, function()
    if Open(page.window) and page.window.walk then
      BN.Tour:Offer(name, page.window.walk)
    end
  end)
end

-- what a walkthrough can point at
function BN.Parts(name)
  local page = pages[name]
  local window = page and page.window

  return setmetatable({ page = page and page.frame, wheel = window and window.wheel, foot = window and window.footer, walk = window and window.walk }, { __index = page and page.parts and page.parts() or nil })
end

BN.Tour = BN.NewWalk({ name = "DungeonLockoutCountdown", art = BN.ART, hand = "Point", window = BN.WindowOf, top = TOP, shows = BN.PageOpen, go = function(name) BN.OpenPage(name) end, title = function(name)
  return pages[name] and pages[name].title
end, parts = BN.Parts, tours = BN.TOURS, seen = function()
  return BN.Under(BN.db, "walked")
end, speak = function(text) return BN.Tongue(text) end, done = function() end })

local GAMES = { floor = true, roulette = true, blackjack = true, craps = true, slots = true, poker = true, shop = true, wardrobe = true, tab = true, riches = true }

SLASH_DUNGEONLOCKOUT1, SLASH_DUNGEONLOCKOUTPLAY1 = "/lockout", "/cowsino"

SlashCmdList.DUNGEONLOCKOUTPLAY = function(text)
  local word = lower(match(text or "", "^%s*(%S*)"))

  BN.OpenPage("casino", GAMES[word] and word or nil)
end

SlashCmdList.DUNGEONLOCKOUT = function(text)
  local word = lower(match(text or "", "^%s*(%S*)"))

  if word == "settings" or word == "options" then
    BN.OpenPage("settings")
  elseif word == "light" then
    BN.Light()
  elseif word == "dark" then
    BN.Light(false)
  elseif word == "text" then
    BN.TextSize(match(text, "%d+"))
  elseif word == "raids" or word == "raid" then
    BN.OpenPage("raids")
  elseif word == "cowsino" or word == "casino" or GAMES[word] then
    BN.OpenPage("casino", GAMES[word] and word or nil)
  elseif word == "bell" then
    BN.Bell.Open("")
  elseif word == "walk" then
    BN.Tour:Menu("casino")
  elseif word == "" or word == "timer" then
    BN.Countdown.Switch()
  else
    BN.Say("/lockout shows or hides the timer, /lockout raids has the raids of all characters, /cowsino opens the Cowsino, and /lockout settings the settings.")
  end
end

BN.View(Draw)
