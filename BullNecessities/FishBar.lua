-- The small window while you fish: what to do next, how long the line is still out, and what you've caught. It's there from the first cast on, and goes away a minute after the last one.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Fishing = BN.UI, BN.Fishing
local max, min = math.max, math.min

local BOX, TALL = 264, 62
local HOME = -190                       -- so far below the middle of the screen it is at first
local REST = 60                         -- seconds that it stays after a line
local SMALLEST, BIGGEST, STEP = 60, 250, 10

local Bar = {}

BN.FishBar = Bar

local bar
local seen = -999                       -- when a line was out

local function Tip(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(BN.Tongue("Moo's Fishing"), 1, 0.82, 0.4)
  GameTooltip:AddLine(BN.Tongue("How long the line is still out, and what you've caught since you began."), 0.8, 0.78, 0.74, true)
  GameTooltip:AddLine(BN.Tongue("Click: all counters"), 0.56, 0.86, 0.6)
  GameTooltip:AddLine(BN.Tongue("Right-click: what it can do. Drag it anywhere."), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

local function Picked(value)
  if value == "hide" then
    BN.opt.fishbar = false
  elseif value == "lock" then
    BN.opt.fishlock = not BN.opt.fishlock
  else
    BN.SetPlace("big_fishbar", max(SMALLEST, min(BIGGEST, (tonumber(BN.Place("big_fishbar")) or BN.opt.winsize) + (value == "bigger" and STEP or -STEP))))
    MooSize.Refresh()
    UI.Place(bar, "fishbar", 0, HOME)
  end

  Bar.Look()
  BN.Changed()
end

local function Make()
  bar = CreateFrame("Button", "BullNecessitiesFishBar", UIParent)
  bar:Hide()
  bar:SetWidth(BOX)
  bar:SetHeight(TALL)
  bar:SetFrameStrata("MEDIUM")
  UI.Sizable(bar, "fishbar", false)
  UI.Place(bar, "fishbar", 0, HOME)
  UI.Drag(bar, "fishbar")
  bar:SetScript("OnDragStart", function(self)
    if not BN.opt.fishlock then
      self:StartMoving()
    end
  end)
  UI.Fill(bar, 0.055, 0.042, 0.065, 0.9)
  UI.Edge(bar, 0.8)
  bar.title = UI.Line(bar, "GameFontNormalSmall", 10, -7, BOX - 20)
  bar.strip = UI.Bar(bar, 10, -24, BOX - 20, 6, 0.24, 0.56, 0.86)
  bar.count = UI.Line(bar, "GameFontHighlightSmall", 10, -38, 150)
  bar.icon = UI.Icon(bar, 164, -35, 18, "ARTWORK")
  bar.name = UI.Line(bar, "GameFontHighlightSmall", 186, -38, BOX - 194)
  bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  bar:SetScript("OnClick", function(_, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      UI.Menu(bar, {
        { "lock", "Lock it where it is", nil, BN.opt.fishlock },
        { "bigger", "Bigger", nil, false },
        { "smaller", "Smaller", nil, false },
        { "hide", "Hide this window", "The tick on the page Moo's Fishing brings it back.", false },
      })
    elseif BN.PageOpen("fishing") then
      BN.ClosePage("fishing")
    else
      BN.OpenPage("fishing")
    end
  end)
  bar:SetScript("OnEnter", Tip)
  bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
  bar.set = Picked
end

-- what to do next: words, red, green, blue
local function Words(from)
  local key = Fishing.Key()

  if not from then
    return key and BN.Speak("%s: throw out the line", key) or "Throw out the line again", 1, 0.82, 0.4
  elseif Fishing.Over() then
    return key and BN.Speak("On the bobber. When it splashes: %s", key) or "On the bobber. When it splashes: right-click", 0.42, 0.95, 0.5
  end

  return "Put the mouse on the bobber", 1, 0.62, 0.2
end

local function Draw(from, till)
  local words, red, green, blue = Words(from)
  local one, caught = Fishing.Count(), Fishing.Last()

  bar.title:SetText(words)
  bar.title:SetTextColor(red, green, blue)
  bar.strip:Set(from and till > from and (till - GetTime()) / (till - from) or 0)
  bar.count:SetText(BN.Speak("%s caught, %s got away", BN.Number(one.caught), BN.Number(one.away)))
  UI.Show(bar.icon, caught and caught.icon)
  UI.Show(bar.name, caught)

  if caught then
    bar.icon:SetTexture(caught.icon)
    BN.Verbatim(bar.name, (string.match(caught.link, "(|c%x+)") or "") .. (string.match(caught.link, "|h%[(.-)%]|h") or "?") .. "|r")
  end
end

function Bar.Frame()
  return bar
end

function Bar.Look()
  local from, till = Fishing.Line()

  seen = from and GetTime() or seen

  local on = BN.Does("fishbar") and GetTime() - seen < REST and not (UnitAffectingCombat("player") and not from)

  if on and not bar then
    Make()
  end

  if bar then
    UI.Show(bar, on)

    if on then
      Draw(from, till)
    end
  end
end

BN.Start(function()
  BN.Every(0.2, function() BN.Safe(Bar.Look) end)
end)
