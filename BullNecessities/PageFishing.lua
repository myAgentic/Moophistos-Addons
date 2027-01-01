-- Moo's Fishing: at the left the one key that throws out the line and reels in, at the right what has come out of the water

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Fishing = BN.UI, BN.Fishing
local format, find = string.format, string.find

local LEFT, RIGHT = 246, 396            -- how wide the two sides are
local ROWS, HIGH = 9, 21
local WHERE = 180                       -- how wide the choice of the zone is
local ALL = "*"                         -- all zones

local page = { name = "fishing", title = "Moo's Fishing", plain = "one key, all counters", moo = 26, hat = "HatFarm", tip =
  "One key throws out your line and reels in the fish. And it counts what you've caught, what got away and what it's worth, for each zone." }

-- "%s" is your key
local STEPS = { "Press %s: out goes the line.", "Put the mouse on the bobber and leave it there.", "When it splashes, press %s once more." }

local part = {}
local always, zone = false, ALL         -- what the right side shows: for good or this session, and which zone
local waits                             -- it waits for a key

-- Which key? The next one that's pressed, with Shift, Ctrl and Alt, or a mouse button that isn't the left or the right one. Escape: it stays as it was.

local ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local function Stop()
  waits = false
  part.catch:Hide()
  BN.Changed()
end

local function Got(key)
  if ONLY[key] then
    return
  elseif key == "ESCAPE" then
    return Stop()
  end

  key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key

  local before = GetBindingAction(key)

  if Fishing.Bind(key) then
    if before and before ~= "" and not find(before, "BullNecessitiesFish", 1, true) then
      BN.Say("%s is your key for fishing from now on. Before that it was the key for \"%s\".", GetBindingText and GetBindingText(key, "KEY_") or key, _G["BINDING_NAME_" .. before] or before)
    end
  else
    BN.Say("The game doesn't let anybody change keys during a fight.")
  end

  Stop()
end

local function Zones()
  local list = { { ALL, "All zones" } }

  for _, name in ipairs(Fishing.Zones(always)) do
    list[#list + 1] = { name, name }
  end

  return list
end

function page.running()
  return Fishing.Line() ~= nil
end

function page.build(frame)
  UI.Line(frame, "GameFontNormalLarge", 2, -2, LEFT):SetText("One key")

  local y = -26

  for index in ipairs(STEPS) do
    UI.Line(frame, "GameFontNormal", 4, y, 14):SetText(index .. ".")
    part[index] = UI.Line(frame, "GameFontHighlightSmall", 22, y - 1, LEFT - 24)
    y = y - 18
  end

  part.key = UI.Button(frame, "", 0, y - 6, LEFT, function(_, which)
    if waits and MOUSE[which or ""] then
      Got(MOUSE[which])
    elseif which == "RightButton" then
      Fishing.Bind()
      Stop()
    elseif not MOUSE[which or ""] then
      waits = true
      part.catch:Show()
      BN.Changed()
    end
  end, "plain", 24)
  part.key:RegisterForClicks("AnyUp")
  UI.Tip(part.key, "Your key for fishing", "Click, then press the key that you want, also with Shift, Ctrl or Alt. For a side button or the wheel of your mouse click with it on here. Right-click: takes the key away again.")
  part.catch = CreateFrame("Frame", nil, frame)
  part.catch:SetAllPoints(part.key)
  part.catch:EnableKeyboard(true)
  part.catch:SetScript("OnKeyDown", function(_, key) Got(key) end)
  part.catch:Hide()
  part.catch:SetScript("OnHide", function() waits = false end)

  part.go = UI.Button(frame, "", 0, y - 34, LEFT, function()
    -- the game only takes the cast itself from a button of its own kind, and that one lies on top then
    local kind, what = Fishing.Next()

    if kind == "pole" then
      Fishing.Pressed(kind, what)
    end
  end, "main", 30)
  UI.Cover(part.go, function()
    local kind, what, lure = Fishing.Next(true)

    part.next = kind and { kind, what, lure } or nil

    return kind and kind ~= "pole" and what or nil
  end, function()
    if part.next then
      Fishing.Pressed(unpack(part.next))
    end
  end)
  UI.Tip(part.go, "Throw out the line", "The same as your key. To reel in, right-click the bobber, or press your key with the mouse on it.")

  local why = UI.Label(frame, "GameFontHighlightSmall", 2, y - 70, LEFT - 4)

  why:SetText("The mouse has to be on the bobber: the game lets no addon reel in without it. And you have to listen for the splash yourself, nothing here fishes for you.")
  why:SetTextColor(0.72, 0.67, 0.74)
  y = y - 124
  part.ticks = {}

  for index, one in ipairs({
    { "fishpole", "Put on my fishing pole", "When you don't hold one, the first press takes the best one out of your bags. Your weapons come back with the button below." },
    { "fishlure", "Use up my lures", "When there's no lure on your pole, a press puts the best one of your bags on it, as far as your skill is enough for it." },
    { "fishloot", "Take the catch by itself", "What your key has caught goes into your bags, also without the game's own auto loot." },
    { "fishbar", "Small window while I fish", "What to do next, how long the line is still out, and what you've caught. Drag it anywhere, and right-click it for more." },
  }) do
    part.ticks[one[1]] = UI.Tick(frame, one[2], 0, y - index * 20 + 20, LEFT, function(on)
      BN.opt[one[1]] = on
      BN.Changed()
    end)
    UI.Tip(part.ticks[one[1]], one[2], one[3])
  end

  part.back = UI.Button(frame, "Weapons back", 0, -312, 120, Fishing.Back, "plain", 30)
  UI.Tip(part.back, "Weapons back", "Puts what you had in your hands before the fishing pole back on.")
  part.steps = UI.Button(frame, "Step by step", 126, -312, 120, function() BN.OpenPage("path", "fishing") end, "plain", 30)
  UI.Tip(part.steps, "Step by step", "How to get from your first line to the highest skill: which trainer, and where to fish.")

  -- at the right: the counters
  local x = LEFT + 10

  part.which = UI.Choice(frame, x, 0, { { false, "This session", 96 }, { true, "All time", 78 } }, function() return always end, function(value)
    always, zone = value, ALL
    BN.Changed()
  end, 22)
  part.zone = UI.Drop(frame, x + RIGHT - WHERE, 0, WHERE, Zones, function() return zone end, function(value)
    zone = value
    BN.Changed()
  end, 22)

  part.box = UI.Box(frame, x, -28, RIGHT, 76)
  part.numbers = {}

  for index, name in ipairs({ "Caught", "Got away", "Too early", "In an hour", "Junk", "Time", "Worth", "Skill" }) do
    local column, row = (index - 1) % 4, math.floor((index - 1) / 4)
    local head = UI.Line(part.box, "GameFontHighlightSmall", 10 + column * 97, -7 - row * 35, 90)

    head:SetText(name)
    head:SetTextColor(0.66, 0.6, 0.68)
    part.numbers[index] = UI.Line(part.box, "GameFontNormal", 10 + column * 97, -20 - row * 35, 92)
  end

  local box = UI.Box(frame, x, -110, RIGHT, ROWS * HIGH + 4)

  part.list = UI.List(box, 1, -2, RIGHT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 29, -5, 176)
    row.count = UI.Line(row, "GameFontHighlightSmall", 206, -5, 44, "RIGHT")
    row.share = UI.Line(row, "GameFontHighlightSmall", 252, -5, 42, "RIGHT")
    row.worth = UI.Line(row, "GameFontHighlightSmall", 296, -5, 84, "RIGHT")
  end, function(row, one)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[one.quality]

    row.icon:SetTexture(one.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    BN.Verbatim(row.name, (color and color.hex or "") .. one.name .. "|r")
    row.count:SetText(BN.Number(one.count))
    row.share:SetText(UI.GREY .. format("%.0f%%", one.share * 100) .. "|r")
    row.worth:SetText(one.worth > 0 and BN.Money(one.worth) or "")
    one.hover = one.link and function(tip) tip:SetHyperlink(one.link) end or nil
  end)

  part.casts = UI.Line(frame, "GameFontHighlightSmall", x + 2, -320, 236)
  part.casts:SetTextColor(0.72, 0.67, 0.74)
  part.anew = UI.Button(frame, "Begin a new session", x + RIGHT - 150, -312, 150, Fishing.Anew, "plain", 30)
  UI.Tip(part.anew, "Begin a new session", "Sets the counters of this session back to zero. \"All time\" stays.")
end

function page.refresh()
  local key = Fishing.Key()
  local one = Fishing.Count(always, zone ~= ALL and zone or nil)
  local list, all, junk, worth = Fishing.Things(one)
  local hourly, rank, more, top = Fishing.Hourly(one), Fishing.Skill()
  local known, from = Fishing.Known(), Fishing.Line()
  local numbers = part.numbers

  for index, step in ipairs(STEPS) do
    part[index]:SetText(index == 2 and step or BN.Speak(step, key or BN.Tongue("your key")))
  end

  part.key:Words(waits and "Press a key now, Escape: none" or key and BN.Speak("Your key: %s", key) or "Choose a key")
  part.key:Look(not key and "on" or "plain")
  part.go:Words(not known and "This character hasn't learned Fishing" or from and "The line is out" or "Throw out the line")
  part.go:Usable(known and not from and true or false)

  for name, tick in pairs(part.ticks) do
    tick:Set(BN.opt[name])
  end

  part.back:Usable(Fishing.Weapons() ~= nil)
  UI.Show(part.steps, BN.HasPage("path"))
  part.which:Refresh()
  part.zone:Refresh()

  for _, item in ipairs(list) do
    item.share = all > 0 and item.count / all or 0
  end

  numbers[1]:SetText(BN.Number(one.caught))
  numbers[2]:SetText(BN.Number(one.away))
  numbers[3]:SetText(BN.Number(one.early))
  numbers[4]:SetText(hourly and BN.Number(BN.Round(hourly)) or "-")
  numbers[5]:SetText(all > 0 and format("%.0f%%", junk * 100 / all) or "-")
  numbers[6]:SetText(BN.Clock(one.time))
  numbers[7]:SetText(worth > 0 and BN.Money(worth) or "-")
  numbers[8]:SetText(rank and format("%d%s / %d", rank, more > 0 and format(" +%d", more) or "", top) or "-")
  part.list:Set(list, always and "Nothing caught yet." or "Nothing caught yet in this session.")
  part.casts:SetText(one.casts == 0 and "" or one.points > 0 and BN.Speak("%s, and %s of skill", BN.Tongue(BN.Plural(one.casts, "cast")), BN.Tongue(BN.Plural(one.points, "point"))) or BN.Plural(one.casts, "cast"))
  BN.HeadLine(from and "The line is out" or "")
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ how = page.frame and { page.frame, 0, 0, LEFT, 82 } }, { __index = part })
end

BN.Page(page)
