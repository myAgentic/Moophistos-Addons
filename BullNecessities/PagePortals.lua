-- Moo's Portals: how the Demonic Portals work at the left, and at the right all that are open on your continent, the nearest one first

local _, BN = ...

local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, format = math.ceil, string.format

local Portals = BN.Portals
local LEFT, RIGHT = 246, 396            -- how wide the two sides are
local ROWS, HIGH = 12, 21
local WHERE = 196                       -- how wide the choice of the zone is
local STEP, TEXT = 36, 30               -- the three steps: from one to the next, and how high the words of one are
local HOW, TICKS = 62, 202              -- where they begin, and where the ticks do
local LINE = 20                         -- from one tick to the next
local REST = 900                        -- seconds that one is drained after a portal
local FOLD = 114                        -- so much higher the ticks are while the three steps are folded up

local page = { name = "portal", title = "Moo's Portals", plain = "Demonic Portals", moo = 13, hat = "HatPortal", tip =
  "All Demonic Portals that are open on your continent right now, and Moophisto leads you to the nearest one. Ebonhold's own map only shows those that you've been close to." }

-- what happens at one, step by step
local STEPS = { "Talk to a portal and give half of your life. Then a horde comes out.",
  "Survive for about %d seconds, alone or with others. Stay within 100 yards.",
  "Everybody who survives opens a cache. On a Torment it has Soul Ashes and Soul Shards, too." }

local part = {}
local open = nil                        -- are the three steps there? nil: until you've survived one
local rich = false                      -- the list goes by how many humanoids there are, and not by what's near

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
  -- whether you can open one right now: that's what one looks for first
  part.box = CreateFrame("Frame", nil, frame)
  part.box:SetPoint("TOPLEFT", 0, 0)
  part.box:SetWidth(LEFT)
  part.box:SetHeight(50)
  part.sign = UI.Art(part.box, "Tick", 0, -4, 15, 15, "OVERLAY")
  part.ready = UI.Line(part.box, "GameFontNormalLarge", 0, -2, LEFT - 22)
  part.why = UI.Line(part.box, "GameFontHighlightSmall", 0, -25, LEFT)
  MooSkin.Ink(part.why, "soft")
  part.strip = BN.PortalBar.Strip(part.box, 0, -44, LEFT - 8, 4)

  part.how = CreateFrame("Button", nil, frame)
  part.how:SetPoint("TOPLEFT", 0, 4 - HOW)
  part.how:SetWidth(LEFT - 8)
  part.how:SetHeight(20)
  part.fold = MooSkin.Fill(UI.Art(part.how, "Chevron", 0, -5, 9, 9), "soft")
  UI.Line(part.how, "GameFontNormal", 15, -3, LEFT - 24):SetText("How it works")
  MooSkin.Fill(UI.Soft(part.how, "HIGHLIGHT", 4, 3), "veil")
  part.how:SetScript("OnClick", function()
    open = not part.steps:IsShown()
    BN.Changed()
  end)
  part.steps = CreateFrame("Frame", nil, frame)
  part.steps:SetPoint("TOPLEFT")
  part.steps:SetWidth(LEFT)
  part.steps:SetHeight(TICKS)

  for index, step in ipairs(STEPS) do
    local y = -HOW - 22 - (index - 1) * STEP
    local number = UI.Line(part.steps, "GameFontHighlightSmall", 0, y, 14)
    local text = UI.Label(part.steps, "GameFontHighlightSmall", 18, y, LEFT - 26)

    number:SetText(index)
    MooSkin.Ink(number, "faint")
    MooSkin.Ink(text, "soft")
    part[index] = text
    text:SetHeight(TEXT)
    text:SetJustifyV("TOP")
  end

  -- where he leads you. The first one is the same as the choice above the list, for those who look for it here.
  local ticks = CreateFrame("Frame", nil, frame)

  part.ticks = ticks
  ticks:SetWidth(LEFT)
  ticks:SetHeight(TICKS + 7 * LINE)
  part.here = UI.Tick(ticks, "Only the zone I'm in", 0, -TICKS, LEFT, function(value) Portals.Choose(value and "here" or "all") end)
  UI.Tip(part.here, "Only the zone I'm in", "Moophisto only leads you to portals in the zone where you are. When none is open there he waits, and doesn't send you to another zone. It's the same as \"The zone I'm in\" above the list.")
  part.fits = UI.Tick(ticks, "Only zones for my level", 0, -TICKS - LINE, LEFT, function(value)
    BN.opt.portalfit = value
    Portals.Think()
    BN.Changed()
  end)
  UI.Tip(part.fits, "Only zones for my level", "Zones that are more than five levels above you are left out, here in the list and by Moophisto. The world map still has them.")
  part.rich = UI.Tick(ticks, "Only with many humanoids (10x the gold)", 0, -TICKS - 2 * LINE, LEFT, function(value)
    BN.opt.portalrich = value
    Portals.Think()
    BN.Changed()
  end)
  UI.Tip(part.rich, "Only with many humanoids (10x the gold)", "Humanoids carry about ten times the gold of all others. With the tick Moophisto only leads you to portals where at least half of the horde are humanoids. The cache, ashes and shards are the same everywhere.")

  -- and what else he does, a little apart from those
  local y = -TICKS - 3 * LINE - 12

  part.trip = UI.Tick(ticks, "Teleport to the next one by itself", 0, y, LEFT, function(value) BN.opt.portaltrip = value end)
  UI.Tip(part.trip, "Teleport to the next one by itself", "When you've survived one and a waystone brings you closer to the next. It says so first, with a bar and a No.")
  part.map = UI.Tick(ticks, "Show them on the world map", 0, y - LINE, LEFT, function(value)
    BN.opt.portalmap = value
    BN.Pins()
  end)
  UI.Tip(part.map, "Show them on the world map", "All open ones of the zone that you're looking at, also those that you haven't been close to. A click on one sends Moophisto there.")
  part.count = UI.Tick(ticks, "Countdown on the screen", 0, y - 2 * LINE, LEFT, function(value)
    BN.opt.portalbar = value
    BN.PortalBar.Look()
  end)
  UI.Tip(part.count, "Countdown on the screen", "A bar counts down until the portal ends, and after that until you can open the next one. Drag it anywhere, and right-click it for more.")

  -- at the right: the list
  part.head = UI.Line(frame, "GameFontNormalLarge", LEFT + 10, -2, RIGHT - WHERE - 8)
  part.near = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", 0, -6, 120), "soft")
  part.near:SetText("nearest first")
  part.zone = UI.Drop(frame, LEFT + 10 + RIGHT - WHERE, 0, WHERE, Portals.Zones, Portals.Pick, Portals.Choose, 22)
  UI.Tip(part.zone, "Which zone", "All of this continent, or only one zone. With \"The zone I'm in\" you stay where you are: in Icecrown Moophisto only leads you to those in Icecrown.")

  local box = UI.Box(frame, LEFT + 10, -28, RIGHT, ROWS * HIGH + 22)

  part.heads = {}

  for _, head in ipairs({ { "Zone", 8, 130, "LEFT" }, { "Humanoids", 138, 68, "RIGHT" }, { "Waystone", 220, 112, "LEFT" }, { "Yards", 333, 48, "RIGHT" } }) do
    local label = UI.Line(box, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    MooSkin.Ink(label, "faint")
    part.heads[#part.heads + 1] = label
  end

  -- a click on "Humanoids" sorts by it, and one more goes back
  part.sort = CreateFrame("Button", nil, box)
  part.sort:SetPoint("TOPLEFT", 138, -1)
  part.sort:SetWidth(84)
  part.sort:SetHeight(18)
  part.down = MooSkin.Fill(UI.Art(part.sort, "Down", 72, -5, 9, 9), "ink")
  MooSkin.Fill(UI.Soft(part.sort, "HIGHLIGHT", 4), "veil")
  part.sort:SetScript("OnClick", function()
    rich = not rich
    BN.Changed()
  end)
  UI.Tip(part.sort, "Humanoids", "Click: those with the most humanoids first, because they carry the gold. Another click: the nearest first.")

  part.list = UI.List(box, 1, -20, RIGHT - 2, ROWS, HIGH, function(row)
    row.zone = UI.Line(row, "GameFontHighlightSmall", 7, -5, 148)
    row.who = UI.Line(row, "GameFontHighlightSmall", 155, -5, 50, "RIGHT")
    row.stone = UI.Line(row, "GameFontHighlightSmall", 219, -5, 116)
    row.far = UI.Line(row, "GameFontHighlightSmall", 336, -5, 44, "RIGHT")
  end, function(row, one)
    local px, py = 0, 0

    if one.zone then
      px, py = BN.Percent(one.zone, one.x, one.y)
    end

    row.zone:SetText(UI.WHITE .. (one.zone and one.zone.name or "?") .. "|r" .. 
      -- a zone that's too hard says so in words, and then its place is in the tooltip
      (one.careful and UI.EMBER .. "  " .. BN.Tongue(format("level %d", one.careful)) .. "|r" or one.zone and UI.GREY .. format("  %.0f, %.0f|r", px, py) or ""))

    local horde = Portals.Horde(one)

    row.who:SetText(horde and (horde.share >= 50 and UI.WHITE or UI.GREY) .. (horde.fights and "" or "~") .. horde.share .. "%|r" or UI.GREY .. "-|r")
    row.stone:SetText(one.trip and one.trip.short or UI.GREY .. BN.Tongue("on foot") .. "|r")
    -- what's left to walk, from here or from the waystone
    row.far:SetText(BN.Number(BN.Round(one.trip and one.from or one.yards or 0)))
    one.tipTitle = "Demonic Portal"
    one.tip = (one.careful and UI.EMBER .. BN.Tongue(format("Careful: level %d and up", one.careful)) .. "|r" .. format("  (%.0f, %.0f)\n\n", px, py) or "") .. (one.trip and format("With the waystone %s it's %d yards.", one.trip.name,
      one.from) or "") .. (one.yards and format(" From here it's %s yards on foot.", BN.Number(BN.Round(one.yards))) or "") .. (horde and "\n\n" .. Who(horde) or "") .. "\n\nA click sends Moophisto there first."
  end, function(one)
    Portals.Begin(one)
    BN.CloseWindow()
  end)

  -- nothing in it: Moophisto and why, and all other zones with one click
  part.empty = UI.Empty(box, RIGHT, ROWS * HIGH + 22, page.moo)
  part.guess = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", LEFT + 18, -307, RIGHT - 16), "soft")
  part.guess:SetText("~ is a guess.")

  part.go = UI.Button(frame, "", LEFT + 10, -328, 196, function()
    if Portals.On() then
      BN.SetMode(nil)
    else
      Portals.Begin()
      BN.CloseWindow()
    end
  end, "main", 30)
  UI.Tip(part.go, function() return Portals.On() and "Stop" or "Lead me there" end, "Moophisto goes to the nearest open portal. When it closes before you're there, or when you've survived it, he goes on to the next one.")
  part.other = UI.Button(frame, "Skip it", LEFT + 214, -328, 192, Portals.Next, "plain", 30)
  UI.Tip(part.other, "Skip it", "On to the next one. This one comes again in ten minutes.")
end

function page.refresh()
  local state, some, all, hard = Portals.State(), Portals.Some(), {}, false
  local only = Portals.Only()

  -- what's too hard isn't there with the tick for that. A zone that you've picked yourself may be.
  for _, one in ipairs(some) do
    if only or not one.careful or not BN.opt.portalfit then
      all[#all + 1] = one
    else
      hard = true
    end
  end

  if rich then
    local share, place = {}, {}

    for index, one in ipairs(all) do
      local horde = Portals.Horde(one)

      share[one], place[one] = horde and horde.share or -1, index
    end

    table.sort(all, function(a, b)
      if share[a] ~= share[b] then
        return share[a] > share[b]
      end

      return place[a] < place[b]
    end)
  end

  local target, count = Portals.Target(), BN.me.portals or 0

  if state == "asking" then
    Portals.Ask()
  end

  for index, step in ipairs(STEPS) do
    part[index]:SetText(index == 2 and format(step, Portals.Seconds()) or step)
  end

  local fight, left = Portals.Fight(), Portals.Drained()
  local able = state ~= "none" and (not fight and not left or fight and fight.over)
  local steps = open

  -- whoever has survived one knows how it goes
  if steps == nil then
    steps = count == 0
  end

  UI.Show(part.steps, steps)
  part.fold:SetTexture(BN.ART .. (steps and "Down" or "Chevron"))
  part.ticks:SetPoint("TOPLEFT", 0, steps and 0 or FOLD)

  UI.Show(part.sign, able)
  part.ready:ClearAllPoints()
  part.ready:SetPoint("TOPLEFT", able and 22 or 0, -2)

  if fight then
    part.ready:SetText(fight.over and "Survived!" or "Survive the horde")
    part.why:SetText(fight.over and "Open your cache, then it goes on." or "Stay within 100 yards of the portal.")
  elseif left then
    part.ready:SetText(left > 60 and format("%d min", ceil(left / 60)) or "Less than a minute")
    part.why:SetText("until you can open the next one")
  elseif state == "none" then
    part.ready:SetText("No portals known")
    part.why:SetText("")
  else
    part.ready:SetText("You can open one")
    part.why:SetText(count > 0 and format("You've survived %s so far.", BN.Plural(count, "portal")) or "After one you're drained for about 15 minutes.")
  end

  UI.Show(part.strip, left and not fight)
  part.strip:Set((left or 0) / REST, "soft")
  part.here:Set(Portals.Pick() == "here")
  part.fits:Set(BN.opt.portalfit)
  -- with one zone it doesn't matter what level that one is
  part.fits:Usable(not only)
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

  local why = state == "none" and "Ebonhold hasn't told me any portals yet." or state == "inside" and "Not in here. Go outside, then you see them." or state == "asking" and
    "Waiting for Ebonhold. This takes a moment." or only and "None is open in this zone right now." or hard and "Only zones above your level have one open right now." or "None is open on this continent right now."

  if all[1] then
    why = nil
  end

  local more = state == "known" and (only and Portals.List()[1] and "All zones" or not only and hard and "Show all") or nil

  -- with nothing to widen there's still something to do: contracts pay until the next one opens
  local wait = why and not more and (state == "known" or state == "none")

  part.empty:Set(why, more or wait and "Do contracts meanwhile", function()
    if wait then
      BN.OpenPage("routes")
      return
    end

    if Portals.Only() then
      Portals.Choose("all")
    else
      BN.opt.portalfit = false
      Portals.Think()
    end

    BN.Changed()
  end)
  part.list:Set(all, "")

  local guess = false

  for _, one in ipairs(all) do
    local horde = Portals.Horde(one)

    guess = guess or horde ~= nil and not horde.fights
  end

  UI.Show(part.guess, guess)
  UI.Show(part.sort, all[1])
  UI.Show(part.down, rich)
  UI.Show(part.near, all[1] and not rich)
  part.near:SetPoint("TOPLEFT", LEFT + 20 + ceil(part.head:GetStringWidth()), -6)
  part.near:SetWidth(math.max(10, RIGHT - WHERE - 18 - ceil(part.head:GetStringWidth())))

  for _, label in ipairs(part.heads) do
    UI.Show(label, all[1])
  end

  UI.Go(part.go, Portals.On(), all[1] ~= nil)
  part.go:Usable(Portals.On() or all[1] ~= nil)
  -- with no portal there's nowhere to go and nothing to skip
  UI.Show(part.go, Portals.On() or all[1])
  UI.Show(part.other, Portals.On() or all[1])
  part.other:Usable(target ~= nil)
  BN.HeadLine(state ~= "none" and "Only on this continent" or "")
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({}, { __index = function(_, name)
    if name ~= "how" or not page.frame then
      return part[name]
    elseif not part.steps:IsShown() then
      -- the walkthrough is about the steps, so they have to be there
      open = true
      page.refresh()
    end

    return { page.frame, 0, 4 - HOW, LEFT, 132 }
  end })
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
