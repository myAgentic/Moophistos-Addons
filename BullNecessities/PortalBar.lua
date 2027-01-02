-- The countdown for Demonic Portals, a small bar on the screen like the one for the dungeon lockout: how long the horde of a portal still has to be survived, and after that how long it takes until you can open
-- the next one. It's there at every portal that you fight at, also when Moophisto doesn't lead you.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Portals = BN.UI, BN.Portals
local format = string.format
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min

local BOX, TALL = 250, 44               -- the bar
local SIDE = 14                         -- what stays free at its left and right
local LONG, THICK = 148, 4              -- the strip in it that gets shorter
local BIG = 1.4                         -- the time has words of the largest kind, and so much larger than that
local HOME = 296                        -- so far above the middle of the screen it is at first, under the one for the dungeons
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent
local EDGE = 80                         -- yards from the portal from which it warns you
local FAR = 100                         -- and from there on there's nothing for you any more
local REST = 900                        -- seconds that one is drained after a portal, until the game has said more

local Bar = {}

BN.PortalBar = Bar

-- what it looks like for each thing that there is to count: the words, and the tone of the strip
local LOOKS = { horde = { "Survive the horde", "gold" }, soon = { "Any moment now, hold on", "gold" }, cache = { "Survived! Open your cache", "good" }, wait = { "Next portal in", "soft" } }

local bar
local most = REST                       -- the longest that the game has said so far

-- What there is to count: { kind, left, all, far }. "horde" = survive it, "soon" = the time is up, but the game hasn't shown yet that it's over, "cache" = survived, "wait" = no other portal until then. nil when there's nothing.
function Bar.Now()
  local fight = Portals.Fight()

  if not BN.Does("portalbar") or IsInInstance() then
    return nil
  elseif fight and fight.over then
    return { kind = "cache", left = 0, all = 1 }
  elseif fight then
    local all = Portals.Seconds()
    local left = max(0, all - (GetTime() - fight.at))

    return { kind = left > 0 and "horde" or "soon", left = left, all = all, far = fight.spot and BN.Far(fight.spot) or nil }
  end

  local left = BN.opt.portalwait and Portals.Drained() or nil

  if left then
    most = max(most, left)
  end

  return left and { kind = "wait", left = left, all = most } or nil
end

-- A thin line with round ends that fills up or runs out. strip:Set(part, tone), strip:Wide(width). The page of Moo's Portals has one, too.
function Bar.Strip(parent, x, y, width, high)
  local strip = CreateFrame("Frame", nil, parent)

  strip:SetPoint("TOPLEFT", x, y)
  strip:SetWidth(width)
  strip:SetHeight(high)
  strip.full = CreateFrame("Frame", nil, strip)
  strip.full:SetPoint("TOPLEFT")
  strip.full:SetHeight(high)

  for _, one in ipairs({ strip, strip.full }) do
    one.back = UI.Soft(one)

    if rawget(one.back, "Bend") then
      one.back:Bend(high)
    end
  end

  MooSkin.Fill(strip.back, "high")

  -- it's asked four times a second, and only draws what has changed
  function strip:Set(part, tone)
    local long = max(high, floor(width * max(0, min(1, part)) * 2 + 0.5) / 2)

    if self.long ~= long then
      self.long = long
      self.full:SetWidth(long)
    end

    if self.tone ~= tone then
      self.tone = tone
      MooSkin.Fill(self.full.back, tone)
    end
  end

  function strip:Wide(wide)
    if wide ~= width then
      width = wide
      self:SetWidth(wide)
    end
  end

  return strip
end

local function Tip(self)
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:SetText(BN.Tongue("Demonic Portals"), 1, 0.82, 0.4)
  GameTooltip:AddLine(BN.Tongue("Until the portal ends, and after that until you can open the next one."), 0.8, 0.78, 0.74, true)

  if Portals.Last() then
    GameTooltip:AddLine(BN.Speak("Your last cache came after %d seconds.", Portals.Last()), 0.8, 0.78, 0.74, true)
  end

  GameTooltip:AddLine(BN.Tongue("Click: all open portals"), 0.56, 0.86, 0.6)
  GameTooltip:AddLine(BN.Tongue("Right-click: what it can do. Drag it anywhere."), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

local function Menu()
  UI.Menu(bar, {
    { "portalwait", "Also until the next portal", nil, BN.opt.portalwait },
    { "portallock", "Lock it where it is", nil, BN.opt.portallock },
    { "bigger", "Bigger", nil, false },
    { "smaller", "Smaller", nil, false },
    { "hide", "Hide the countdown", "The tick on the page of Moo's Portals brings it back.", false },
  })
end

local function Picked(value)
  if value == "hide" then
    BN.opt.portalbar = false
  elseif value == "bigger" or value == "smaller" then
    BN.SetPlace("big_portalbar", max(SMALLEST, min(BIGGEST, (tonumber(BN.Place("big_portalbar")) or BN.opt.winsize) + (value == "bigger" and STEP or -STEP))))
    MooSize.Refresh()
    UI.Place(bar, "portalbar", 0, HOME)
  else
    BN.opt[value] = not BN.opt[value]
  end

  Bar.Look()
  BN.Changed()
end

local function Make()
  bar = MooSkin.Night(CreateFrame("Button", "BullNecessitiesPortalBar", UIParent))
  bar:Hide()
  bar:SetWidth(BOX)
  bar:SetHeight(TALL)
  bar:SetFrameStrata("MEDIUM")
  UI.Sizable(bar, "portalbar", false)
  UI.Place(bar, "portalbar", 0, HOME)
  UI.Drag(bar, "portalbar")
  bar:SetScript("OnDragStart", function(self)
    if not BN.opt.portallock then
      self:StartMoving()
    end
  end)
  MooSkin.Fill(UI.Soft(bar, nil, 8), "ground", 0.88)
  UI.Edge(bar)
  bar.title = UI.Line(bar, "GameFontHighlightSmall", SIDE, -10, LONG)
  bar.strip = Bar.Strip(bar, SIDE, -29, LONG, THICK)
  bar.sign = UI.Art(bar, "Tick", BOX - SIDE - 16, -14, 16, 16, "OVERLAY")

  -- The time in large and plain numbers. They're on a frame that's larger by itself: so they're drawn in that size, and stay sharp.
  local large = CreateFrame("Frame", nil, bar)

  large:SetScale(BIG)
  large:SetPoint("TOPRIGHT")
  large:SetWidth(60)
  large:SetHeight(TALL / BIG)
  bar.time = UI.Line(large, "GameFontNormalLarge", -SIDE / BIG, -(TALL / BIG - 17) / 2, 60, "RIGHT")
  bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  bar:SetScript("OnClick", function(_, button)
    GameTooltip:Hide()

    if button == "RightButton" then
      Menu()
    elseif BN.PageOpen("portal") then
      BN.ClosePage("portal")
    else
      BN.OpenPage("portal")
    end
  end)
  bar:SetScript("OnEnter", Tip)
  bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
  bar.set = Picked
end

local function Draw(now)
  local one = LOOKS[now.kind]
  local away = now.far and now.far > EDGE and floor(now.far) or nil
  local runs = now.kind == "horde" or now.kind == "wait"
  local words = away and BN.Speak(away > FAR and "Too far away: %d yards" or "Go back: %d of %d yards", away, FAR) or one[1]
  local tone = away and "warn" or one[2]
  local left = runs and ceil(now.left) or nil

  if bar.says ~= words then
    bar.says = words
    bar.title:SetText(words)
    MooSkin.Ink(bar.title, away and "warn" or "ink")
  end

  if bar.kind ~= now.kind then
    bar.kind = now.kind

    -- without a time the words have all of the room
    local wide = runs and LONG or BOX - 2 * SIDE - (now.kind == "cache" and 28 or 0)

    bar.title:SetWidth(wide)
    bar.strip:Wide(wide)
    UI.Show(bar.time, runs)
    UI.Show(bar.sign, now.kind == "cache")
  end

  bar.strip:Set(runs and now.left / now.all or 1, tone)

  if left and bar.left ~= left then
    bar.left = left
    bar.time:SetText(format("%d:%02d", floor(left / 60), left % 60))
  end
end

function Bar.Frame()
  return bar
end

function Bar.Look()
  local now = Bar.Now()

  if now and not bar then
    Make()
  end

  if bar then
    UI.Show(bar, now)

    if now then
      Draw(now)
    end
  end
end

BN.Start(function()
  BN.Every(0.25, function() BN.Safe(Bar.Look) end)
end)
