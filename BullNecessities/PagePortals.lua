-- Moo's Portals: how the Demonic Portals work at the left, and at the right all that are open on your continent, the nearest one first

local _, BN = ...

local UI = BN.UI
local format = string.format

local Portals = BN.Portals
local LEFT, RIGHT = 246, 396            -- how wide the two sides are
local ROWS, HIGH = 12, 21
local WHERE = 236                       -- how wide the choice of the zone is

local page = { name = "portal", title = "Moo's Portals", plain = "Demonic Portals", moo = 13, hat = "HatPortal", tip =
  "All Demonic Portals that are open on your continent right now, and Moophisto leads you to the nearest one. Ebonhold's own map only shows those that you've been close to." }

-- what happens at one, step by step
local STEPS = { "Talk to a portal and give half of your life. That opens it, and a horde comes out.",
  "Survive it for about %d seconds, alone or with your group. Don't go further away than 100 yards.",
  "Everybody who survives opens a cache. On a Torment there are Soul Ashes and Soul Shards, too." }

local part = {}

-- who comes out of it, for the tooltip
local function Who(horde)
  local names = {}

  for index, name in ipairs(horde.names) do
    names[index] = name
  end

  return (names[1] and BN.Speak("Who comes: %s and others.", table.concat(names, ", ")) .. " " or "") .. BN.Speak("%d%% of them are humanoids, and those carry about ten times the gold.", horde.share) .. "\n"
    .. UI.GREY .. (horde.fights and BN.Speak("Seen in %s.", BN.Plural(horde.fights, "fight")) or BN.Tongue("That's a guess: it's who lives around there. After a fight, players with this addon tell the others who really came.")) .. "|r"
end

function page.running()
  return Portals.On()
end

function page.build(frame)
  UI.Line(frame, "GameFontNormalLarge", 2, -2, LEFT):SetText("How it works")

  local y = -28

  for index, step in ipairs(STEPS) do
    local number = UI.Line(frame, "GameFontNormal", 4, y, 14)
    local text = UI.Label(frame, "GameFontHighlightSmall", 22, y - 1, LEFT - 26)

    number:SetText(index .. ".")
    part[index] = text
    text:SetHeight(38)
    text:SetJustifyV("TOP")
    y = y - 44
  end

  -- whether you can open one right now
  part.box = UI.Box(frame, 0, y - 2, LEFT, 48)
  part.ready = UI.Line(part.box, "GameFontHighlight", 10, -8, LEFT - 20)
  part.why = UI.Line(part.box, "GameFontHighlightSmall", 10, -27, LEFT - 20)
  part.why:SetTextColor(0.72, 0.67, 0.74)
  y = y - 60

  -- the same as the choice above the list, for those who look for it here
  part.here = UI.Tick(frame, "Only the zone I'm in", 0, y, LEFT, function(value) Portals.Choose(value and "here" or "all") end)
  UI.Tip(part.here, "Only the zone I'm in", "Moophisto only leads you to portals in the zone where you are. When none is open there he waits, and doesn't send you to another zone. It's the same as \"The zone I'm in\" above the list.")
  y = y - 20
  part.fits = UI.Tick(frame, "Only zones for my level", 0, y, LEFT, function(value)
    BN.opt.portalfit = value
    Portals.Think()
    BN.Changed()
  end)
  UI.Tip(part.fits, "Only zones for my level", "Moophisto leaves out zones that are more than five levels above you. They're in the list, but he only goes there when you click on one.")
  part.trip = UI.Tick(frame, "Teleport to the next one by itself", 0, y - 20, LEFT, function(value) BN.opt.portaltrip = value end)
  UI.Tip(part.trip, "Teleport to the next one by itself", "When you've survived one and a waystone brings you closer to the next. It says so first, with a bar and a No.")
  part.map = UI.Tick(frame, "Show them on the world map", 0, y - 40, LEFT, function(value)
    BN.opt.portalmap = value
    BN.Pins()
  end)
  UI.Tip(part.map, "Show them on the world map", "All open ones of the zone that you're looking at, also those that you haven't been close to. A click on one sends Moophisto there.")

  part.rich = UI.Tick(frame, "Only with many humanoids (10x the gold)", 0, y - 60, LEFT, function(value)
    BN.opt.portalrich = value
    Portals.Think()
    BN.Changed()
  end)
  UI.Tip(part.rich, "Only with many humanoids (10x the gold)", "Humanoids carry about ten times the gold of all others. With the tick Moophisto only leads you to portals where at least half of the horde are humanoids. The cache, ashes and shards are the same everywhere.")

  part.count = UI.Tick(frame, "Countdown on the screen", 0, y - 80, LEFT, function(value)
    BN.opt.portalbar = value
    BN.PortalBar.Look()
  end)
  UI.Tip(part.count, "Countdown on the screen", "A bar counts down until the portal ends, and after that until you can open the next one. Drag it anywhere, and right-click it for more.")

  -- at the right: the list
  part.head = UI.Line(frame, "GameFontNormalLarge", LEFT + 12, -2, RIGHT - WHERE - 8)
  part.zone = UI.Drop(frame, LEFT + 10 + RIGHT - WHERE, 0, WHERE, Portals.Zones, Portals.Pick, Portals.Choose, 22)
  UI.Tip(part.zone, "Which zone", "All of this continent, or only one zone. With \"The zone I'm in\" you stay where you are: in Icecrown Moophisto only leads you to those in Icecrown.")

  local box = UI.Box(frame, LEFT + 10, -28, RIGHT, ROWS * HIGH + 22)

  for _, head in ipairs({ { "Zone", 8, 140, "LEFT" }, { "Humanoids", 142, 68, "RIGHT" }, { "Waystone", 220, 110, "LEFT" }, { "Yards", 325, 50, "RIGHT" } }) do
    local label = UI.Line(box, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    label:SetTextColor(0.66, 0.6, 0.68)
  end

  part.list = UI.List(box, 1, -20, RIGHT - 2, ROWS, HIGH, function(row)
    row.zone = UI.Line(row, "GameFontHighlightSmall", 7, -5, 148)
    row.who = UI.Line(row, "GameFontHighlightSmall", 157, -5, 50, "RIGHT")
    row.stone = UI.Line(row, "GameFontHighlightSmall", 219, -5, 102)
    row.far = UI.Line(row, "GameFontHighlightSmall", 320, -5, 54, "RIGHT")
  end, function(row, one)
    local px, py = 0, 0

    if one.zone then
      px, py = BN.Percent(one.zone, one.x, one.y)
    end

    row.zone:SetText((one.careful and UI.EMBER or UI.WHITE) .. (one.zone and one.zone.name or "?") .. "|r" .. (one.zone and UI.GREY .. format("  %.0f, %.0f|r", px, py) or ""))

    local horde = Portals.Horde(one)

    row.who:SetText(horde and (horde.share >= 50 and UI.GOLD or UI.GREY) .. (horde.fights and "" or "~") .. horde.share .. "%|r" or UI.GREY .. "?|r")
    row.stone:SetText(one.trip and one.trip.short or UI.GREY .. BN.Tongue("on foot") .. "|r")
    -- what's left to walk, from here or from the waystone
    row.far:SetText(BN.Number(BN.Round(one.trip and one.from or one.yards or 0)))
    one.tipTitle = "Demonic Portal"
    one.tip = (one.careful and UI.EMBER .. BN.Tongue(format("Careful: level %d and up", one.careful)) .. "|r\n\n" or "") .. (one.trip and format("With the waystone %s it's %d yards.", one.trip.name,
      one.from) or "") .. (one.yards and format(" From here it's %s yards on foot.", BN.Number(BN.Round(one.yards))) or "") .. (horde and "\n\n" .. Who(horde) or "") .. "\n\nA click sends Moophisto there first."
  end, function(one)
    Portals.Begin(one)
    BN.CloseWindow()
  end)

  part.go = UI.Button(frame, "", LEFT + 10, -312, 196, function()
    if Portals.On() then
      BN.SetMode(nil)
    else
      Portals.Begin()
      BN.CloseWindow()
    end
  end, "main", 30)
  UI.Tip(part.go, "Lead me there", "Moophisto goes to the nearest open portal. When it closes before you're there, or when you've survived it, he goes on to the next one.")
  part.other = UI.Button(frame, "Skip it", LEFT + 214, -312, 192, Portals.Next, "plain", 30)
  UI.Tip(part.other, "Skip it", "On to the next one. This one comes again in ten minutes.")
end

function page.refresh()
  local state, all, wait = Portals.State(), Portals.Some(), Portals.Wait()
  local target, count = Portals.Target(), BN.me.portals or 0

  if state == "asking" then
    Portals.Ask()
  end

  for index, step in ipairs(STEPS) do
    part[index]:SetText(index == 2 and format(step, Portals.Seconds()) or step)
  end

  part.ready:SetText(wait and UI.EMBER .. BN.Speak("Drained for %s", BN.Tongue(wait)) .. "|r" or UI.GREEN .. BN.Tongue("You can open one") .. "|r")
  part.why:SetText(wait and "You can't open another one until then" or count > 0 and format("You've survived %s so far", BN.Plural(count, "portal")) or
    "After one you're drained for about 15 minutes")
  part.here:Set(Portals.Pick() == "here")
  part.fits:Set(BN.opt.portalfit)
  -- with one zone it doesn't matter what level that one is
  part.fits:Usable(not Portals.Only())
  part.trip:Set(BN.opt.portaltrip)
  part.map:Set(BN.opt.portalmap)
  part.rich:Set(BN.opt.portalrich)
  part.count:Set(BN.opt.portalbar)
  part.head:SetText(state == "known" and BN.Speak("%d open", #all) or "Open right now")
  UI.Show(part.zone, state == "known" or state == "asking")
  part.zone:Refresh()
  part.list.selected = nil

  for _, one in ipairs(all) do
    part.list.selected = one == target and one or part.list.selected
  end

  part.list:Set(all, state == "none" and "Ebonhold's own addon doesn't know any portals. Is your game up to date?" or state == "inside" and "Not in here. Go outside, then you see them." or state == "asking" and
    "One moment, I'm asking the server which ones are open..." or Portals.Only() and "None is open in this zone right now." or "None is open on this continent right now.")
  part.go:Look(Portals.On() and "on" or "main")
  part.go:Words(Portals.On() and "Stop" or "Lead me there")
  part.go:Usable(Portals.On() or all[1] ~= nil)
  part.other:Usable(target ~= nil)
  BN.HeadLine("Only of the continent that you're on")
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ how = page.frame and { page.frame, 0, 0, LEFT, 172 } }, { __index = part })
end

BN.Page(page)

BN.Start(function()
  -- the distances change while you walk, and portals open and close
  BN.Every(2, function()
    if BN.PageOpen("portal") then
      BN.Changed()
    end
  end)
end)
