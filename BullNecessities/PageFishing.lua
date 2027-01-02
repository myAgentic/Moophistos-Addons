-- Moo's Fishing: at the left the one key that throws out the line and reels in, at the right what has come out of the water

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Fishing = BN.UI, BN.Fishing
local format, find = string.format, string.find

local LEFT, RIGHT = 236, 396            -- how wide the two sides are
local ROWS, HIGH = 8, 22
local BELOW = -338                      -- where the line of buttons at the bottom begins
local PAD, EACH = 12, 94                -- of the counters: the room at the edge, and from one to the next
local WHERE = 180                       -- how wide the choice of the zone is
local ALL = "*"                         -- all zones

local page = { name = "fishing", title = "Moo's Fishing", plain = "one key, all counters", moo = 26, hat = "HatFarm", tip =
  "One key throws out your line and reels in the fish. And it counts what you've caught, what got away and what it's worth, for each zone." }

-- "%s" is your key
local STEPS = { "Press %s: out goes the line.", "Put the mouse on the bobber and leave it there.", "When it splashes, press %s once more." }

-- The counters: what matters stands large with its name below, the rest follows in one quiet line
local LARGE = { "Caught", "In an hour", "Worth", "Skill" }
local SMALL = { "Got away", "Too early", "Junk", "Time" }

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
  UI.Line(frame, "GameFontNormalLarge", 0, -2, LEFT):SetText("Fish with one key")

  local y = -30

  for index in ipairs(STEPS) do
    local number = UI.Line(frame, "GameFontHighlightSmall", 0, y, 14)

    number:SetText(index)
    MooSkin.Ink(number, "faint")
    part[index] = UI.Line(frame, "GameFontHighlightSmall", 16, y, LEFT - 16)
    y = y - 20
  end

  part.go = UI.Button(frame, "", 0, -96, LEFT, function()
    -- the game only takes the cast itself from a button of its own kind, and that one lies on top then
    if not Fishing.Known() then
      return BN.OpenPage("path", "fishing")
    end

    local kind, what = Fishing.Next()

    if kind == "pole" then
      Fishing.Pressed(kind, what)
    end
  end, "main", 32)
  UI.Cover(part.go, function()
    if not Fishing.Known() then
      part.next = nil
      return nil
    end

    local kind, what, lure = Fishing.Next(true)

    part.next = kind and { kind, what, lure } or nil

    return kind and kind ~= "pole" and what or nil
  end, function()
    if part.next then
      Fishing.Pressed(unpack(part.next))
    end
  end)
  UI.Tip(part.go, function() return Fishing.Known() and "Throw out the line" or "Learn Fishing" end, function()
    return Fishing.Known() and "The same as your key. To reel in, right-click the bobber, or press your key with the mouse on it." or "Opens Step by step for it: who teaches it, and how to get from your first line to the highest skill."
  end)

  part.key = UI.Button(frame, "", 0, -136, LEFT, function(_, which)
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

  local why = UI.Label(frame, "GameFontHighlightSmall", 0, -170, LEFT)

  why:SetText("The game only reels in while your mouse is on the bobber. Listen for the splash yourself: nothing here fishes for you.")
  why.airy = true
  MooSkin.Ink(why, "soft")

  UI.Line(frame, "GameFontNormal", 0, -222, LEFT):SetText("While you fish")
  part.ticks = {}

  for index, one in ipairs({
    { "fishpole", "Put on my fishing pole", "When you don't hold one, the first press takes the best one out of your bags. Your weapons come back with the button below." },
    { "fishlure", "Put lures on automatically", "When there's no lure on your pole, a press puts the best one of your bags on it, as far as your skill is enough for it." },
    { "fishloot", "Loot the catch automatically", "What your key has caught goes into your bags, also without the game's own auto loot." },
    { "fishbar", "Small window while I fish", "What to do next, how long the line is still out, and what you've caught. Drag it anywhere, and right-click it for more." },
  }) do
    part.ticks[one[1]] = UI.Tick(frame, one[2], 0, -222 - index * 22, LEFT, function(on)
      BN.opt[one[1]] = on
      BN.Changed()
    end)
    UI.Tip(part.ticks[one[1]], one[2], one[3])
  end

  part.back = UI.Button(frame, "Weapons back", 0, BELOW, 114, Fishing.Back, "plain", 30)
  UI.Tip(part.back, "Weapons back", "Puts what you had in your hands before the fishing pole back on.")
  part.steps = UI.Button(frame, "Level up Fishing", 122, BELOW, 114, function() BN.OpenPage("path", "fishing") end, "plain", 30)
  UI.Tip(part.steps, "Level up Fishing", "How to get from your first line to the highest skill: which trainer, and where to fish.")

  -- at the right: the counters
  local x = LEFT + 20

  part.which = UI.Choice(frame, x, 0, { { false, "This session", 96 }, { true, "All time", 78 } }, function() return always end, function(value)
    always, zone = value, ALL
    BN.Changed()
  end, 22)
  part.zone = UI.Drop(frame, x + RIGHT - WHERE, 0, WHERE, Zones, function() return zone end, function(value)
    zone = value
    BN.Changed()
  end, 22)

  part.box = UI.Box(frame, x, -32, RIGHT, 88)
  part.numbers, part.names = {}, {}

  for index, name in ipairs(LARGE) do
    local left = PAD + (index - 1) * EACH
    local head = UI.Line(part.box, "GameFontHighlightSmall", left, -31, EACH - 6)

    head:SetText(name)
    MooSkin.Ink(head, "soft")
    part.names[index] = head
    part.numbers[index] = UI.Line(part.box, "GameFontNormalLarge", left, -9, EACH - 6)
  end

  local hair = part.box:CreateTexture(nil, "ARTWORK")

  hair:SetPoint("TOPLEFT", PAD, -53)
  hair:SetPoint("TOPRIGHT", -PAD, -53)
  hair:SetHeight(1)
  MooSkin.Hair(hair, true)
  MooSkin.Fill(hair, "line")

  for index in ipairs(SMALL) do
    part.numbers[#LARGE + index] = UI.Line(part.box, "GameFontHighlightSmall", PAD + (index - 1) * EACH, -64, EACH - 6)
  end

  local box = UI.Box(frame, x, -128, RIGHT, 28 + ROWS * HIGH)

  part.heads = {}

  for _, one in ipairs({ { "Your catch", PAD, 180 }, { "How many", 176, 74, "RIGHT" }, { "Worth", 296, 84, "RIGHT" } }) do
    local head = UI.Line(box, "GameFontHighlightSmall", one[2], -8, one[3], one[4])

    head:SetText(one[1])
    MooSkin.Ink(head, "soft")
    part.heads[#part.heads + 1] = head
  end

  part.list = UI.List(box, 1, -26, RIGHT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, PAD - 1, -2, 18)
    row.name = UI.Line(row, "GameFontHighlightSmall", 36, -5, 166)
    row.count = UI.Line(row, "GameFontHighlightSmall", 205, -5, 44, "RIGHT")
    row.share = UI.Line(row, "GameFontHighlightSmall", 252, -5, 42, "RIGHT")
    row.worth = UI.Line(row, "GameFontHighlightSmall", 295, -5, 84, "RIGHT")
    MooSkin.Ink(row.share, "soft")
  end, function(row, one)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[one.quality]

    row.icon:SetTexture(one.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    BN.Verbatim(row.name, (color and color.hex or "") .. one.name .. "|r")
    row.count:SetText(BN.Number(one.count))
    row.share:SetText(format("%.0f%%", one.share * 100))
    row.worth:SetText(one.worth > 0 and BN.Money(one.worth) or "")
    one.hover = one.link and function(tip) tip:SetHyperlink(one.link) end or nil
  end)
  -- as long as nothing has come out of the water
  part.empty = UI.Empty(box, RIGHT, 28 + ROWS * HIGH, page.moo)

  part.casts = UI.Line(frame, "GameFontHighlightSmall", x, BELOW - 9, 236)
  MooSkin.Ink(part.casts, "soft")
  part.anew = UI.Button(frame, "Begin a new session", x + RIGHT - 150, BELOW, 150, Fishing.Anew, "plain", 30)
  UI.Tip(part.anew, "Begin a new session", "Sets the counters of this session back to zero. \"All time\" stays.")
end

-- a quiet counter: its name and its number in one line
local function Small(index, number)
  part.numbers[#LARGE + index]:SetText(UI.GREY .. BN.Tongue(SMALL[index]) .. "|r  " .. number)
end

function page.refresh()
  local key = Fishing.Key()
  local one = Fishing.Count(always, zone ~= ALL and zone or nil)
  local list, all, junk, worth = Fishing.Things(one)
  local hourly, rank, more, top = Fishing.Hourly(one), Fishing.Skill()
  local known, from = Fishing.Known(), Fishing.Line()
  local numbers = part.numbers

  for index, step in ipairs(STEPS) do
    part[index]:SetText(index == 2 and step or index == 1 and known and not key and "Choose a key below." or BN.Speak(step, key or BN.Tongue("your key")))
  end

  part.key:Words(waits and "Press a key now, or Escape to cancel" or key and BN.Speak("Your key: %s", key) or "Choose a key")
  -- gold is the next step: first a key, then the line, and the trainer for those who can't fish yet
  part.key:Look(waits and "on" or known and not key and "main" or "plain")
  part.go:Look((key or not known) and "main" or "plain")
  part.go:Words(not known and "Learn Fishing" or from and "The line is out" or "Throw out the line")
  part.go:Usable(not from)
  -- what comes first stands on top
  part.key:SetPoint("TOPLEFT", 0, key and -136 or -96)
  part.go:SetPoint("TOPLEFT", 0, (key or not known) and -96 or -128)
  UI.Show(part.key, known)

  for name, tick in pairs(part.ticks) do
    tick:Set(BN.opt[name])
  end

  part.back:Usable(Fishing.Weapons() ~= nil)
  UI.Show(part.steps, known and BN.HasPage("path"))
  part.which:Refresh()
  part.zone:Refresh()

  for _, item in ipairs(list) do
    item.share = all > 0 and item.count / all or 0
  end

  -- before the first cast there's nothing to count, and a row of zeros would look like bad luck
  local some = one.casts > 0 or one.caught > 0

  numbers[1]:SetText(some and BN.Number(one.caught) or "-")
  numbers[2]:SetText(hourly and BN.Number(BN.Round(hourly)) or some and "0" or "-")
  numbers[3]:SetText(worth > 0 and BN.Money(worth) or some and "0" or "-")
  numbers[4]:SetText(rank and format("%d/%d", rank, top) or "-")
  part.names[4]:SetText(rank and more > 0 and format("%s +%d", BN.Tongue(LARGE[4]), more) or LARGE[4])
  Small(1, some and BN.Number(one.away) or "-")
  Small(2, some and BN.Number(one.early) or "-")
  Small(3, all > 0 and format("%.0f%%", junk * 100 / all) or "-")
  Small(4, some and BN.Clock(one.time) or "-")
  part.empty:Set(#list == 0 and (always and "Nothing caught yet." or "Nothing caught yet in this session.") or nil)
  part.list:Set(list, "")

  for _, head in ipairs(part.heads) do
    UI.Show(head, #list > 0)
  end

  part.casts:SetText(one.casts == 0 and "" or one.points > 0 and BN.Speak("%s, and %s of skill", BN.Tongue(BN.Plural(one.casts, "cast")), BN.Tongue(BN.Plural(one.points, "point"))) or BN.Plural(one.casts, "cast"))
  BN.HeadLine(from and "The line is out" or "")
end

-- what a walkthrough can point at. Before you've learned it there's no key to choose, only the button that leads to a teacher.
page.parts = function()
  return setmetatable({ how = page.frame and { page.frame, 0, 0, LEFT, 88 }, key = Fishing.Known() and part.key or part.go }, { __index = part })
end

BN.Page(page)
