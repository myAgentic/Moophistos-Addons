-- The countdown for Demonic Portals, a small bar on the screen like the one for the dungeon lockout: how long the horde of a portal still has to be survived, and after that how long it takes until you can open
-- the next one. It's there at every portal that you fight at, also when Moophisto doesn't lead you.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Portals = BN.UI, BN.Portals
local max, min = math.max, math.min

local BOX, TALL = 250, 44               -- the bar
local LONG, THICK = 150, 8              -- the strip in it that gets shorter
local DIGIT, BIG = 17, 24               -- a number of it
local HOME = 296                        -- so far above the middle of the screen it is at first, under the one for the dungeons
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent
local EDGE = 80                         -- yards from the portal from which it warns you: at 100 there's nothing for you any more
local REST = 900                        -- seconds that one is drained after a portal, until the game has said more

local Bar = {}

BN.PortalBar = Bar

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
  bar = CreateFrame("Button", "BullNecessitiesPortalBar", UIParent)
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
  UI.Fill(bar, 0.055, 0.042, 0.065, 0.9)
  UI.Edge(bar, 0.8)
  bar.title = UI.Line(bar, "GameFontNormalSmall", 10, -7, LONG)

  local back = bar:CreateTexture(nil, "BORDER")

  back:SetTexture(0.17, 0.14, 0.2, 1)
  back:SetPoint("TOPLEFT", 10, -26)
  back:SetWidth(LONG)
  back:SetHeight(THICK)
  bar.strip = bar:CreateTexture(nil, "ARTWORK")
  bar.strip:SetPoint("TOPLEFT", 10, -26)
  bar.strip:SetHeight(THICK)
  bar.time = UI.Clocks(bar, LONG + 16, -10, DIGIT, BIG)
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
  local red, green, blue = 1, 0.62, 0.2
  local words = "Survive the horde"

  if now.kind == "cache" then
    red, green, blue, words = 0.42, 0.95, 0.5, "Survived! Open your cache"
  elseif now.kind == "wait" then
    red, green, blue, words = 0.72, 0.6, 1, "Next portal in"
  elseif now.far and now.far > EDGE then
    red, green, blue, words = 1, 0.3, 0.2, BN.Speak("Too far away: %d yards", now.far)
  elseif now.kind == "soon" then
    words = "Any moment now, hold on"
  end

  bar.title:SetText(words)
  bar.title:SetTextColor(red, green, blue)
  bar.strip:SetTexture(red, green, blue, 1)
  bar.strip:SetWidth(max(1, LONG * ((now.kind == "cache" or now.kind == "soon") and 1 or min(1, now.left / now.all))))
  UI.Show(bar.time, now.kind ~= "cache" and now.kind ~= "soon")
  bar.time:Set(math.ceil(now.left), red, green, blue)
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
