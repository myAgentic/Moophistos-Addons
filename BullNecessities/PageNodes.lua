-- The window for herbs, ore, chests and fishing pools: what you want to see of it, the spells that take turns, and a list of what's around you. A click on one and Moophisto leads you there.

local _, BN = ...

local UI, Nodes, Tracks, Skin = BN.UI, BN.Nodes, BN.Tracks, MooSkin
local format = string.format

local WIDE, HIGH = 650, 444
local LEFT, AT = 236, 250               -- how wide the left side is, and where the right one begins
local ROWS, ROW = 14, 24
local TOP = 17                          -- the line above the list with what a column is
local SHAPES = { h = "Dot", o = "Ring", c = "Box", f = "Chevron" }     -- two of the colors are brown, so each kind has a shape, too
local STEP = 20                         -- from one tick to the next
local FAR = 900                         -- yards that the list looks around

local SORTS = {
  { "nodeherb", "Herbs", "h" }, { "nodeore", "Ore", "o" }, { "nodepool", "Fishing pools", "f" }, { "nodechest", "Chests", "c" },
}
local PACE = {
  { "speed", "by how fast you move", "Every 5 seconds while you stand around, and the faster you are the more often, down to every 1.6 seconds. The game's cooldown doesn't allow more." },
  { "2", "every 2 seconds" }, { "3", "every 3 seconds" }, { "5", "every 5 seconds" }, { "10", "every 10 seconds" },
}

local KEY = 84                          -- how wide the button of each one is
-- what you do with what you've gathered, each with a window of its own: name, word, tip, what a click does, and whether this character can do it
local KEYS = {
  { "mill", "Mill", "Tick the herbs that may go, and each press takes the next five.", function() BN.Grind.Open("mill") end, function() return BN.Grind.Can("mill") end },
  { "prospect", "Prospect", "Tick the ores that may go, and each press takes the next five.", function() BN.Grind.Open("prospect") end, function() return BN.Grind.Can("prospect") end },
  { "dust", "Disenchant", "Each press does the next thing in your bags. The list says what goes, what stays, and why.", function() BN.Dusting.Open() end,
    function() return GetSpellInfo(GetSpellInfo(13262) or "") ~= nil end },
}

local part = {}

local function Set(option)
  return function(on)
    BN.opt[option] = on

    -- whoever wants it out in the world wants to see the map, too
    if option == "overworld" and on and not BN.opt.over then
      BN.Over.Switch(true)
    elseif option == "overworld" then
      BN.Over.Look()
    end

    BN.Changed()
  end
end

local function Build(frame)
  local y = -26

  part.ticks = {}

  local function Tick(option, words, tip, x)
    local tick = UI.Tick(frame, words, x or 0, y, LEFT - (x or 0), Set(option))

    UI.Tip(tick, words, tip)
    part.ticks[option] = tick
    y = y - STEP

    return tick
  end

  UI.Line(frame, "GameFontNormal", 0, -4, LEFT):SetText("What you want to see")

  for _, one in ipairs(SORTS) do
    local tick = Tick(one[1], one[2])
    -- the same color that its dots have on the maps, between the box and its name
    local dot, tint = UI.Art(tick, SHAPES[one[3]], 22, -4, 10, 10), Nodes.TINT[one[3]]

    dot:SetVertexColor(tint[1], tint[2], tint[3])
    tick.label:ClearAllPoints()
    tick.label:SetPoint("TOPLEFT", 37, -4)
    tick.label:SetWidth(LEFT - 37)
    part[one[1]] = tick
  end

  Tick("nodemine", "Only what I can gather", "Herbs and ore that your skill is good enough for, and pools when you can fish. Without the tick all of them are there.")
  y = y - 10
  UI.Line(frame, "GameFontNormal", 0, y, LEFT):SetText("Where")
  y = y - 21
  Tick("overnodes", "On the map over the screen", "In dungeons and raids, and out in the world with the tick for that. A small dot is a place where one can come up, a picture has been seen there, and gray with a clock has been gathered.")
  Tick("overworld", "Out in the world, too", "Without the tick that map only comes in dungeons and raids.", 16)
  Tick("nodemini", "On the minimap", "The same dots, small. The game's own dots stay as they are.")
  Tick("nodemap", "On the world map", "The same dots. Put the mouse on one to see what it is.")
  y = y - 10
  UI.Line(frame, "GameFontNormal", 0, y, LEFT):SetText("Game tracking")
  y = y - 21
  part.track = UI.Button(frame, "", 0, y, LEFT - 6, function(self) UI.Menu(self, (Tracks.Menu()), nil, LEFT - 6) end, "quiet", 21)
  part.track.set = function(index) Tracks.Chosen(index) end
  part.icon = UI.Icon(part.track, 3, -3, 15, "OVERLAY")
  UI.Tip(part.track, "Game tracking", "The same list that the button at the minimap has. The game only finds one kind of thing at a time.")
  y = y - 26
  part.turns = UI.Tick(frame, "Switch the tracking by itself", 0, y, LEFT, function(on)
    BN.opt.trackturns = on
    BN.Changed()
  end)
  UI.Tip(part.turns, "Switch the tracking by itself", "Those with a tick below take turns. Never in a fight, while you cast, eat or sneak, or with an enemy in front of you: each turn is a spell with the global cooldown.")
  y = y - 20
  part.finds = {}

  for index = 1, 4 do
    part.finds[index] = UI.Tick(frame, "", 16, y, LEFT - 16, function(on)
      BN.opt[part.finds[index].option] = on
      BN.Changed()
    end)
    y = y - 19
  end

  part.low = y
  part.pace = UI.Drop(frame, 16, y - 2, LEFT - 22, PACE, function() return tostring(BN.opt.trackpace) end, function(value)
    BN.opt.trackpace = value
    BN.Changed()
  end, 19)
  UI.Tip(part.pace, "How often", "The more often, the less you miss while you're fast.")

  part.head = UI.Line(frame, "GameFontNormal", AT, -4, 120)
  part.keys = {}

  for _, one in ipairs(KEYS) do
    part.keys[one[1]] = UI.Button(frame, one[2], 0, 0, KEY, one[4], "quiet", 20)
    UI.Tip(part.keys[one[1]], one[2], one[3])
  end

  local box = UI.Box(frame, AT, -26, WIDE - AT, TOP + ROWS * ROW + 2)

  part.sure = Skin.Ink(UI.Line(box, "GameFontHighlightSmall", 200, -5, WIDE - AT - 215, "RIGHT"), "soft")
  part.sure:SetText("Is it there?")
  part.empty = UI.Empty(box, WIDE - AT, TOP + ROWS * ROW + 2, 26)
  part.list = UI.List(box, 1, -1 - TOP, WIDE - AT - 2, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 22, -4, 16)
    row.dot = UI.Art(row, "Dot", 7, -8, 9, 9)
    row.name = UI.Line(row, "GameFontHighlightSmall", 45, -6, 172)
    row.yards = UI.Line(row, "GameFontHighlightSmall", 218, -6, 52, "RIGHT")
    row.says = UI.Line(row, "GameFontHighlightSmall", 274, -6, WIDE - AT - 290, "RIGHT")
  end, function(row, one)
    local kind = Nodes.Kind(Nodes.What(one.place))[1]
    local tint = Nodes.TINT[kind]

    row.icon:SetTexture(Nodes.Icon(Nodes.What(one.place)))
    row.icon:SetAlpha(one.status == "gone" and 0.4 or 1)
    BN.Verbatim(row.name, Nodes.Names(one.place))
    row.dot:SetTexture(BN.ART .. (SHAPES[kind] or "Dot"))
    row.dot:SetVertexColor(tint[1], tint[2], tint[3])
    row.dot:SetAlpha(one.status == "gone" and 0.4 or 1)
    Skin.Ink(row.name, one.status == "gone" and "faint" or "ink")
    Skin.Ink(row.yards, one.status == "gone" and "faint" or "ink")
    Skin.Ink(row.says, one.status == "there" and "good" or "soft")
    row.yards:SetText(format("%d yd", one.yards))
    row.says:SetText(one.status == "there" and "it's there" or one.status == "gone" and (one.number > Nodes.LONG and "gathered" or BN.Speak("in %s", Nodes.Clock(one.number))) or BN.Speak("%d%% of the time", one.number))
  end, function(one)
    if not IsInInstance() then
      Nodes.Trip.Begin(one.place)
    end
  end)

  local low = -26 - TOP - ROWS * ROW - 12

  part.go = UI.Button(frame, "", AT, low, 218, function()
    if Nodes.Trip.On() then
      BN.SetMode(nil)
    else
      Nodes.Trip.Begin()
    end
  end, "main", 30)
  UI.Tip(part.go, function() return Nodes.Trip.On() and "Stop" or "Lead me there" end, "From one to the next: Moophisto points at the nearest one that should be there, and when you've gathered it, or there was none, at the next.")
  part.count = UI.Label(frame, "GameFontHighlightSmall", AT + 230, low - 2, WIDE - AT - 232)
  Skin.Ink(part.count, "soft")
end

local function Refresh()
  for option, tick in pairs(part.ticks) do
    tick:Set(BN.opt[option] and (option ~= "overworld" or BN.opt.over))
  end

  part.ticks.overworld:Usable(BN.opt.overnodes)

  local name, icon = Tracks.Now()
  local _, all = Tracks.Mine()

  BN.Verbatim(part.track.label, name or BN.Tongue("Off"))
  part.icon:SetTexture(icon or "Interface\\Minimap\\Tracking\\None")
  part.turns:Set(BN.opt.trackturns and not Tracks.Paused())
  part.turns:Usable(#all > 1)

  for index, tick in ipairs(part.finds) do
    local one = #all > 1 and all[index]

    UI.Show(tick, one)

    if one then
      tick.option = one[1]
      tick:Set(BN.opt[one[1]])
      BN.Verbatim(tick.label, one[2])
    end
  end

  UI.Show(part.pace, #all > 1)
  part.pace:SetPoint("TOPLEFT", 16, part.low + (#part.finds - math.min(#all, #part.finds)) * 19 - 4)
  part.pace:Refresh()

  local map, north, west = Nodes.Here()
  local list = map and Nodes.Around(map, north, west, FAR, 60) or {}

  for _, one in ipairs(list) do
    one.tip = Nodes.Says(one.place, one.status, one.number) .. (IsInInstance() and "" or "\n" .. BN.Tongue("Click: Moophisto leads you there."))
  end

  local known, added, hour = Nodes.Count()

  part.head:SetText("Around you")

  local x = WIDE

  for index = #KEYS, 1, -1 do
    local button, can = part.keys[KEYS[index][1]], KEYS[index][5]()

    UI.Show(button, can)

    if can then
      x = x - KEY
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", x, 0)
      x = x - 4
    end
  end

  -- is it only empty because of the tick?
  local hides = false

  if map and not list[1] and BN.opt.nodemine then
    BN.opt.nodemine = false
    hides = BN.Call(Nodes.Around, map, north, west, FAR, 1)
    hides = hides and hides[1] ~= nil or Nodes.Skill("h") + Nodes.Skill("o") + Nodes.Skill("f") == 0
    BN.opt.nodemine = true
  end

  part.empty:Set(hides and "Nothing around here that you can gather yet." or nil, "Show all", function()
    BN.opt.nodemine = false
    BN.Changed()
  end)
  UI.Show(part.sure, list[1])
  part.list:Set(list, hides and "" or map and "Nothing of that around here." or "In here nobody knows where something comes up.")
  UI.Go(part.go, Nodes.Trip.On(), list[1] ~= nil)
  UI.Show(part.go, Nodes.Trip.On() or list[1])
  part.count:SetPoint("TOPLEFT", AT + (part.go:IsShown() and 230 or 0), -26 - TOP - ROWS * ROW - 14)
  part.count:SetWidth(WIDE - AT - (part.go:IsShown() and 232 or 2))
  part.go:Usable(Nodes.Trip.On() or map and not IsInInstance() and list[1] ~= nil)
  part.count:SetText(BN.Speak("%s places are known, %d of them from players. %d gathered in the last hour.", BN.Number(known), added, hour))
  BN.HeadLine("")
end

BN.Page({ name = "nodes", label = "Herbs, ore, chests and pools", head = "Herbs, ore and chests", moo = 26, big = { WIDE + 28, HIGH + 58 }, build = Build, refresh = Refresh,
  parts = function() return { sorts = part.ticks and { part.ticks.nodeherb, part.ticks.nodechest }, track = { part.track, part.pace }, list = part.list, go = part.go and (part.go:IsShown() and part.go or part.list) } end })

BN.Start(function()
  BN.Every(1, function()
    if BN.PageOpen("nodes") then
      BN.Changed()
    end
  end)
end)
