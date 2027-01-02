-- The small window while you fish: what to do next, how long the line is still out, and what you've caught. It's there from the first cast on, and goes away a minute after the last one.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Fishing = BN.UI, BN.Fishing
local max, min = math.max, math.min

local BOX, TALL, PAD = 288, 68, 12
local HOME = -190                       -- so far below the middle of the screen it is at first
local REST = 60                         -- seconds that it stays after a line
local SMALLEST, BIGGEST, STEP = 60, 250, 10

local Bar = {}

BN.FishBar = Bar

local bar
local fresh                             -- the catch that's shown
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

-- a thin strip with round ends
local function Strip(above)
  local strip = CreateFrame("Frame", nil, bar)

  strip:SetPoint("TOPLEFT", PAD, -31)
  strip:SetWidth(BOX - 2 * PAD)
  strip:SetHeight(4)
  strip:SetFrameLevel(bar:GetFrameLevel() + above)
  strip.back = UI.Soft(strip)

  if strip.back.Bend then
    strip.back:Bend(4)
  end

  return strip
end

local function Make()
  bar = MooSkin.Night(CreateFrame("Button", "BullNecessitiesFishBar", UIParent))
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
  MooSkin.Fill(UI.Soft(bar, nil, 8), "ground", 0.88)
  UI.Edge(bar)
  bar.title = UI.Line(bar, "GameFontNormal", PAD, -9, BOX - 2 * PAD - 26)
  -- the mouse is where it should be: somebody who looks at the water sees that without reading
  bar.sign = MooSkin.Fill(UI.Art(bar, "Tick", PAD, -9, 13, 13, "OVERLAY"), "good")
  bar.left = UI.Line(bar, "GameFontHighlightSmall", BOX - PAD - 24, -10, 24, "RIGHT")
  MooSkin.Ink(bar.left, "soft")
  bar.empty, bar.full = Strip(1), Strip(2)
  MooSkin.Fill(bar.empty.back, "raised")
  bar.icon = UI.Icon(bar, PAD, -42, 16, "ARTWORK")
  bar.name = UI.Line(bar, "GameFontHighlightSmall", PAD + 22, -44, 116)
  bar.count = UI.Line(bar, "GameFontHighlightSmall", BOX - PAD - 124, -44, 124, "RIGHT")
  MooSkin.Ink(bar.count, "soft")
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

-- what to do next: the words, and the tone of them and of the strip
local function Words(from)
  local key = Fishing.Key()

  if not from then
    return key and BN.Speak("%s: throw out the line", key) or "Throw out the line again", "ink"
  elseif Fishing.Over() then
    -- the key must always be readable, and the sign in front of it says the rest
    if key and #key > 10 then
      return BN.Speak("When it splashes: %s", key), "good"
    end

    return key and BN.Speak("On the bobber. When it splashes: %s", key) or "On the bobber. When it splashes: right-click", "good"
  end

  return "Put the mouse on the bobber", "goldink"
end

local function Draw(from, till)
  local words, tone = Words(from)
  local one, caught = Fishing.Count(), Fishing.Last()
  local left = from and till > from and max(0, till - GetTime()) or 0

  bar.title:SetText(words)
  MooSkin.Ink(bar.title, tone)

  if bar.over ~= (tone == "good") then
    bar.over = tone == "good"
    UI.Show(bar.sign, bar.over)
    bar.title:SetPoint("TOPLEFT", bar.over and PAD + 18 or PAD, -9)
    bar.title:SetWidth(BOX - 2 * PAD - (bar.over and 44 or 26))
  end
  bar.left:SetText(left > 0 and math.ceil(left) or "")
  UI.Show(bar.full, left > 0)

  if left > 0 then
    bar.full:SetWidth(max(4, (BOX - 2 * PAD) * min(1, left / (till - from))))
    MooSkin.Fill(bar.full.back, tone == "good" and "good" or "gold")
  end

  bar.count:SetText(BN.Speak("%s caught, %s got away", BN.Number(one.caught), BN.Number(one.away)))
  UI.Show(bar.icon, caught and caught.icon)
  UI.Show(bar.name, caught)

  if caught and caught ~= fresh then
    fresh = caught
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
