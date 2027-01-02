-- The small window for the map over the screen (Moophisto's order, December 30, 2026): it stays open next to it, so that everybody can switch the map off again with one click, and make it as see-through as he likes it
-- while he looks at it. It comes the first time together with the map. Its x closes it for good, and a click on the bar at the top of the map or /bull map look brings it back.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Over, Skin = BN.UI, BN.Over, MooSkin

local WIDE, HIGH = 218, 310
local window
local kept = false                      -- its own tick has switched the map off, so it stays, or nobody could switch it on again

local SLIDERS = {
  { "overalpha", "How solid it is", 5, 100, 5, "The further to the left, the more you see of the game behind it." },
  { "oversize", "How big it is", 40, 250, 10, "You can also pull at the lower right corner of the map." },
  { "overzoom", "How close it is", 30, 400, 10, "The mouse wheel does the same on the bar at the top of the map." },
}

-- would the scan for bosses run in here, if this was chosen for it?
local function Scans(where)
  local was = BN.opt.scanwhere

  BN.opt.scanwhere = where

  local here = BN.Aim.Here("scanwhere")

  BN.opt.scanwhere = was

  return here
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesOverSet", UIParent)
  window:Hide()
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("MEDIUM")
  UI.Sizable(window, "overset", false)
  UI.Place(window, "overset", UIParent:GetWidth() / 2 - WIDE / 2 - 24, 150)
  window:SetClampedToScreen(true)
  UI.Drag(window, "overset")
  Skin.Fill(UI.Soft(window, nil, 8), "ground", 1)
  UI.Edge(window)
  window.on = UI.Tick(window, "Map over the screen (beta)", 10, -8, WIDE - 42, function(on)
    kept = not on
    Over.Switch(on)
  end)
  UI.Tip(window.on, "Map over the screen", "One click and it's gone, another one and it's back.")
  window.close = UI.Button(window, "x", WIDE - 25, -7, 18, function()
    BN.opt.overset, kept = false, false
    Over.ShowSet()
    BN.Say("A click on the bar at the top of the map brings the small window back, or /bull map look.")
  end, "quiet", 18)
  window.sliders = {}

  for index, one in ipairs(SLIDERS) do
    local slider = UI.Slider(window, 10, -34 - (index - 1) * 36, WIDE - 20, one[2], one[3], one[4], one[5], function() return BN.opt[one[1]] end, function(value)
      BN.opt[one[1]] = value

      -- how clear it is doesn't need a new picture
      if one[1] == "overalpha" then
        Over.Fade()
      else
        Over.Look()
      end

      BN.Changed()
    end)

    UI.Tip(slider, one[2], one[6])
    window.sliders[index] = slider
  end

  -- the other thing in dungeons that takes the game some time, for whoever has a slow computer (Moophisto's order)
  window.scan = UI.Tick(window, "Boss scan", 10, -142, WIDE - 20, function(on)
    BN.opt.scanwhere = on and (Scans("level") and "level" or "dungeons") or "off"
    BN.Changed()
  end)
  UI.Tip(window.scan, "Boss scan", "A note when a boss is within 30 yards, once for each of them. Without the tick nothing of it runs any more. The settings have a list for where it should be.")

  -- What the minimap would show, because that one is gone: herbs and ore, and what the game looks for. A player has asked where that button is now.
  window.nodes = UI.Tick(window, "Herbs, ore, chests, pools", 10, -162, WIDE - 46, function(on)
    BN.opt.overnodes = on
    BN.Changed()
  end)
  UI.Tip(window.nodes, "Herbs, ore, chests and fishing pools", "Small dots: places where one can come up. Green for herbs, orange for ore, blue for pools, gold for chests. A picture: somebody has seen it there. Gray with a clock: it's been gathered, "
    .. "and that's when the next one is due.")
  window.more = UI.Button(window, "", WIDE - 34, -162, 24, function() BN.OpenPage("nodes") end, "quiet", 18)
  Skin.Fill(UI.Art(window.more, "Wheel", 6, -3, 12, 12, "OVERLAY"), "soft")
  UI.Tip(window.more, "More about them", "Which ones are shown, a list of all around you, and Moophisto leads you from one to the next.")
  window.track = UI.Button(window, "", 10, -184, WIDE - 20, function(self)
    local list = BN.Tracks.Menu()

    UI.Menu(self, list, nil, WIDE - 20)
  end, "quiet", 20)
  window.track.set = function(index) BN.Tracks.Chosen(index) end
  window.track.icon = UI.Icon(window.track, 3, -3, 14, "OVERLAY")
  UI.Tip(window.track, "Game tracking", "The same list that the button at the minimap has. The game only finds one kind of thing at a time, so those that you know can take turns by themselves.")
  window.turns = UI.Tick(window, "Switch the tracking by itself", 10, -208, WIDE - 20, function(on)
    BN.opt.trackturns = on
    BN.Changed()
  end)
  UI.Tip(window.turns, "Switch the tracking by itself", "Find Herbs, Find Minerals and Find Fish, whichever of them you know: every few seconds the next one, the more often the faster you move. Not in a fight, while you cast or eat, or with an enemy in front of you.")

  -- it's a beta, and says so
  window.beta = UI.Label(window, "GameFontHighlightSmall", 10, -236, WIDE - 20)
  window.beta:SetText("Still a beta: Ebonhold has changed some dungeons, so a way can be wrong. One click tells Moophisto:")
  Skin.Ink(window.beta, "soft")
  window.wrong = UI.Button(window, "Wrong way", 10, -282, WIDE / 2 - 12, function() BN.MapBug.Send("w") end, "quiet", 20)
  UI.Tip(window.wrong, "The way is wrong here", "Click it right where the way goes wrong. Moophisto gets the dungeon, your place, the way and your last steps from this character, and nothing else.")
  window.stutters = UI.Button(window, "It stutters", WIDE / 2 + 2, -282, WIDE / 2 - 12, function() BN.MapBug.Send("s") end, "quiet", 20)
  UI.Tip(window.stutters, "The game stutters with the map", "Moophisto gets how fast your game ran in the last seconds, the dungeon and how the map is set.")
end

-- should it be there?
local function Wanted()
  return BN.opt.overset and (Over.Shown() or kept and Over.Inside()) and true or false
end

function Over.ShowSet()
  local on = Wanted()

  if on and not window then
    Build()
  end

  if window then
    UI.Show(window, on)
  end

  if on then
    window.on:Set(BN.opt.over)
    window.scan:Set(BN.Aim.Here("scanwhere"))
    window.nodes:Set(BN.opt.overnodes)

    local name, icon = BN.Tracks.Now()
    local _, all = BN.Tracks.Mine()

    BN.Verbatim(window.track.label, name and BN.Speak("Looks for: %s", name) or BN.Tongue("The game looks for nothing"))
    window.track.icon:SetTexture(icon or "Interface\\Minimap\\Tracking\\None")
    window.turns:Set(BN.opt.trackturns and not BN.Tracks.Paused())
    window.turns:Usable(#all > 1)

    for _, slider in ipairs(window.sliders) do
      slider:Refresh()
    end
  end
end

-- a click on the map's own bar, and /bull map look
function Over.ToggleSet(on)
  if on == nil then
    on = not (window and window:IsShown())
  end

  BN.opt.overset = on
  Over.ShowSet()
end

function Over.SetWindow()
  return window
end

BN.Start(function()
  -- whoever has said no to the map before doesn't get a window for it
  if BN.db.oversetasked == nil then
    BN.db.oversetasked = true

    if BN.db.askedOver and not BN.opt.over then
      BN.opt.overset = false
    end
  end

  BN.View(Over.ShowSet)
  BN.Every(0.5, function()
    if (window and window:IsShown() or false) ~= Wanted() then
      Over.ShowSet()
    end
  end)
end)

BN.On("PLAYER_ENTERING_WORLD", function() kept = false end)
