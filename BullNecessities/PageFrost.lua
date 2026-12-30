-- Frostveil Finder as a part of Bull Necessities. It has a folder of its own next to this one, because it also comes alone. Its door shows how far your
-- account is and what's near you, and the hand leads from one Gift or Present to the next. Its own window has the rest: world bosses, groups for them, codes.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format = string.format

local NAME = "FrostveilFinder"
local ROWS, HIGH = 11, 21
local LEFT, RIGHT = 250, 392            -- how wide the two sides are

local page = { name = "frost", title = "Frostveil Finder", plain = "Gifts, Presents", moo = 11, hat = "HatFrost", tip =
  "All Frostveil Gifts and Presents that players have found, what your characters have opened, and Moophisto leads you to the next one." }

local Frost = {}

BN.Frost = Frost

local on = false                        -- does the hand lead to them?
local sure = 0                          -- until when a second click on "Not here" reports it
local ASKED = 4                         -- seconds for that
local CLOSE = 15                        -- yards from which one can say that nothing is there
local HIGHER = 5                        -- levels that a zone may be above yours before the pointer warns you
local part = {}

local function There()
  local finder = _G[NAME]

  return type(finder) == "table" and type(finder.Lead) == "function" and type(finder.Progress) == "function" and finder or nil
end

-- "on", "old" = an earlier version that doesn't know about this window, "off" = switched off, or "missing"
function BN.FrostState()
  if There() then
    return "on"
  elseif IsAddOnLoaded(NAME) then
    return "old"
  end

  local name, _, _, _, _, reason = GetAddOnInfo(NAME)

  return name and reason ~= "MISSING" and "off" or "missing"
end

local function Good(ok, ...)
  if ok then
    return ...
  end
end

local function Ask(what, ...)
  local finder = There()

  if finder and type(finder[what]) == "function" then
    return Good(pcall(finder[what], ...))
  end
end

function Frost.On()
  return on
end

-- how many Gifts and Presents this character has opened
function Frost.Found()
  local gifts, _, presents = Ask("Progress")

  return gifts and gifts + (presents or 0) or nil
end

-- the hand goes from one to the next. spot: begins with this one
function Frost.Begin(spot)
  if BN.Switch.Blocks("frost") then
    return
  elseif not There() then
    return BN.OpenPage("frost")
  end

  on = true
  BN.SetMode("frost")
  Ask("Lead", true)

  if spot then
    Ask("Choose", spot)
  end

  BN.Changed()
end

function Frost.End()
  if on then
    on = false
    Ask("Lead", false)
  end
end

function Frost.Next()
  Ask("Skip")
  BN.Changed()
end

-- why you should think twice about going there: the other side's city, or a zone that's too hard. nil when it's fine
local function Careful(one)
  local level

  for _, zone in pairs(one.zone and BN.ZONES or {}) do
    level = zone.name == one.zone and BN.ZoneLevel(zone) or level
  end

  return one.careful or level and level > UnitLevel("player") + HIGHER and format("level %d and up", level) or nil
end

-- is the event over?
function Frost.Over()
  return Ask("Over") and true or false
end

-- the words for the pointer
function Frost.Show()
  local target = on and Ask("Target")

  if not on then
    return nil
  elseif not target then
    return { title = "Frostveil Finder", line = IsInInstance() and "outside, not in here" or "nothing left on this continent that anybody has found", sign = "Head" }
  end

  local view = { head = target.zone, target = { map = target.map, x = target.x, y = target.y }, title = target.name, line = target.likely and "predicted, 8 out of 10 are right" or target.sure and
    target.where or "possible, opened by one player so far", note = target.note, sign = "Head" }
  local stone, far = BN.Trip(view.target)
  local careful = Careful(target)

  if careful then
    view.note = UI.EMBER .. BN.Tongue("Careful: " .. careful) .. "|r"
  end

  view.other = { "Skip it", Frost.Next, "On to the next one. This one comes again tomorrow, unless you've been there and nothing opened." }

  if stone and (BN.Far(view.target) or 99999) > far + 150 then
    view.button = { "Teleport", function() BN.Go(stone) end, format("To %s, only %d yards from there.", stone.name, far) }
  elseif (target.yards or 99) < CLOSE then
    -- not gold, and never with one click: it takes a real one off your list, and with a second player off everybody's
    local asked = GetTime() < sure

    view.line = target.likely and "predicted, 8 out of 10 are right" or "Open it, then it goes on by itself"
    view.button = { asked and "Really not here?" or "Not here", function()
      if GetTime() < sure then
        sure = 0
        Ask("Report")
      else
        sure = GetTime() + ASKED
        BN.After(ASKED + 0.1, BN.Changed)
      end

      BN.Changed()
    end, "Nothing to open here? A second click reports it, and when a second player does, too, it goes off everybody's list. /fv undo takes it back." }
  end

  return BN.WayOut(view)
end

function page.running()
  return on
end

function page.build(frame)
  -- without the other folder
  local box = UI.Box(frame, 96, -60, BN.WIDE - 192, 190, 0.85, 0.55)

  part.missing = box
  UI.Moo(box, page.moo, 24, -24, 84)
  UI.Line(box, "GameFontNormalLarge", 128, -26, 320):SetText("Frostveil Finder")
  part.why = UI.Label(box, "GameFontHighlightSmall", 128, -54, 310)
  part.enable = UI.Button(box, "Switch it on", 128, -140, 160, function()
    EnableAddOn(NAME)
    ReloadUI()
  end, "main", 26)

  local side = CreateFrame("Frame", nil, frame)

  part.whole = side
  side:SetAllPoints()
  UI.Line(side, "GameFontNormalLarge", 2, -2, 260):SetText("Your whole account")
  part.gifts = UI.Bar(side, 0, -28, LEFT, 16, 0.72, 0.24, 0.2)
  part.presents = UI.Bar(side, 0, -48, LEFT, 16, 0.2, 0.5, 0.27)
  part.note = UI.Label(side, "GameFontHighlightSmall", 2, -70, LEFT - 4)
  part.note:SetTextColor(0.72, 0.67, 0.74)

  local people = UI.Box(side, 0, -112, LEFT, 194)

  for _, head in ipairs({ { "Character", 8, 110, "LEFT" }, { "Gifts", 126, 46, "RIGHT" }, { "Presents", 176, 60, "RIGHT" } }) do
    local label = UI.Line(people, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    label:SetTextColor(0.66, 0.6, 0.68)
  end

  part.people = UI.List(people, 1, -20, LEFT - 2, 8, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 7, -5, 114)
    row.gifts = UI.Line(row, "GameFontHighlightSmall", 125, -5, 46, "RIGHT")
    row.presents = UI.Line(row, "GameFontHighlightSmall", 175, -5, 60, "RIGHT")
  end, function(row, one)
    local color = RAID_CLASS_COLORS[one.class or ""]

    row.name:SetText((color and format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255) or UI.GREY) .. one.name .. "|r")
    row.gifts:SetText(one.g > 0 and one.g or UI.GREY .. "0|r")
    row.presents:SetText(one.p > 0 and one.p or UI.GREY .. "0|r")
  end)

  -- at the right: what's near
  part.near = UI.Line(side, "GameFontNormalLarge", LEFT + 12, -2, 300)

  local list = UI.Box(side, LEFT + 10, -28, RIGHT, ROWS * HIGH + 22)

  for _, head in ipairs({ { "What", 20, 100, "LEFT" }, { "Where", 128, 150, "LEFT" }, { "Yards", 324, 50, "RIGHT" } }) do
    local label = UI.Line(list, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    label:SetTextColor(0.66, 0.6, 0.68)
  end

  part.list = UI.List(list, 1, -20, RIGHT - 2, ROWS, HIGH, function(row)
    row.square = row:CreateTexture(nil, "ARTWORK")
    row.square:SetPoint("TOPLEFT", 7, -7)
    row.square:SetWidth(7)
    row.square:SetHeight(7)
    row.name = UI.Line(row, "GameFontHighlightSmall", 20, -5, 106)
    row.where = UI.Line(row, "GameFontHighlightSmall", 127, -5, 191)
    row.far = UI.Line(row, "GameFontHighlightSmall", 319, -5, 54, "RIGHT")
  end, function(row, one)
    local careful = Careful(one)

    row.name:SetText((one.kind == "g" and "|cffff7a6a" or "|cff60e070") .. (one.kind == "g" and "Gift" or (one.count or 1) > 1 and one.count .. " Presents" or
      "Present") .. "|r" .. (one.likely and UI.GREY .. " predicted|r" or not one.sure and UI.GREY .. " possible|r" or ""))
    -- red and green squares like the icons on the map
    row.square:SetTexture(one.kind == "g" and 0.86 or 0.25, one.kind == "g" and 0.24 or 0.72, one.kind == "g" and 0.2 or 0.33, 1)
    row.where:SetText((careful and UI.EMBER or UI.WHITE) .. (one.where or "") .. "|r")
    row.far:SetText(BN.Number(one.yards or 0))
    one.tipTitle = one.name
    one.tip = (careful and UI.EMBER .. "Careful: " .. careful .. "|r\n\n" or "") .. (one.note and one.note .. "\n\n" or "") .. (one.likely and "Nobody has opened it yet. About 8 in 10 of these are right.\n\n" or
      not one.sure and "Only one player has opened it so far.\n\n" or "") .. "A click sends Moophisto there first."
  end, function(one)
    Frost.Begin(one.spot)
    BN.CloseWindow()
  end)

  part.go = UI.Button(side, "", LEFT + 10, -290, 186, function()
    if on then
      BN.SetMode(nil)
    else
      Frost.Begin()
      BN.CloseWindow()
    end
  end, "main", 30)
  UI.Tip(part.go, "Lead me there", "Moophisto goes to the nearest one that your account hasn't opened, and on to the next one.")

  -- Gifts and Presents come first, the bosses are the extra
  part.mine = UI.Button(side, "My finds", LEFT + 202, -290, 200, function() Frost.Open("mine") end, "plain", 30)
  UI.Tip(part.mine, "My finds", "What all of your characters have opened, zone by zone. A Gift that one of them has opened is gone for the others, too.")
  part.window = UI.Button(side, "Its own window", LEFT + 10, -326, 186, function() Frost.Open("gifts") end, "quiet", 24)
  UI.Tip(part.window, "Its own window", "Add or report one, look out for the NPC next to it, export and import codes, and all of its settings.")

  for index, one in ipairs({ { "World bosses", "event", 97, "The six bosses of the event, when they come back, and the merchant." }, { "Boss groups", "groups", 97,
    "Finds a group for a world boss, or players for yours." } }) do
    local button = UI.Button(side, one[1], LEFT + 202 + (index - 1) * 103, -326, one[3], function() Frost.Open(one[2]) end, "quiet", 24)

    UI.Tip(button, one[1], one[4])
  end

  part.possible = UI.Tick(side, "Possible ones, opened by one player", 0, -313, LEFT, function(value) Ask("SetShows", "possible", value) end)
  UI.Tip(part.possible, "Possible ones", "Only one player has opened them so far. As soon as somebody else does, they aren't only possible any more.")
  part.likely = UI.Tick(side, "AI predicted ones, ~80% hit rate", 0, -332, LEFT, function(value) Ask("SetShows", "likely", value) end)
  UI.Tip(part.likely, "AI predicted ones", "Nearly every Gift lies next to somebody who stands still, and they keep a distance from each other. From that an algorithm says where the ones should be that nobody has "
    .. "opened yet. About 8 out of 10 are right.")
end

-- its own window in the place of this one, with a way back
function Frost.Open(what)
  local x, y = BN.WindowPlace()

  BN.MakeWay()
  Ask("Open", what, x, y)
end

function page.refresh()
  local state = BN.FrostState()

  UI.Show(part.missing, state ~= "on")
  UI.Show(part.whole, state == "on")
  BN.HeadLine("")

  if state ~= "on" then
    UI.Show(part.enable, state == "off")
    part.why:SetText(state == "off" and "It's switched off in the game's list of addons. This switches it on and loads your interface again, which takes a few seconds." or state == "old" and
      "You have an older version of it that can't work together with this window. The new one is in the same download as Bull Necessities by Moophisto: copy the folder FrostveilFinder into Interface\\AddOns "
      .. "over the old one. Your finds stay." or "Its folder isn't there. It's in the same download as Bull Necessities by Moophisto: copy the folder FrostveilFinder into Interface\\AddOns, too, and start the "
      .. "game again.")
    return
  end

  local gifts, allGifts, presents, allPresents, people = Ask("Progress")

  if not gifts then
    part.note:SetText("One moment...")
    return
  end

  local list = {}

  -- everybody, so that you see that it counts all of them. Those without any come last.
  for _, one in ipairs(people or {}) do
    list[#list + 1] = one
  end

  local over = Frost.Over()

  part.gifts:Set(gifts / math.max(1, allGifts), format("%d of %d Gifts", gifts, allGifts))
  part.presents:Set(presents / math.max(1, allPresents), format("%d of %d Presents", presents, allPresents))
  part.note:SetText(over and "Frostveil was meant to end on January 2, and nobody has opened one since. What you've opened stays here." or format(
    "Each one adds 10%% Soul Ashes for all of your characters, for 7 days.%s It shares what you open.", gifts < 100 and format(" %d more Gifts for the title.", 100 - gifts) or ""))
  part.possible:Set(Ask("Shows", "possible"))
  part.likely:Set(Ask("Shows", "likely"))
  part.people:Set(list, "Nobody has opened one yet.")

  local near = Ask("Near", 40) or {}
  local target = on and Ask("Target")

  -- the one that he leads you to
  part.list.selected = nil

  for _, one in ipairs(near) do
    part.list.selected = target and one.spot == target.spot and one or part.list.selected
  end

  part.near:SetText("Nearest to you")
  part.list:Set(near, IsInInstance() and "Not in here, there's no position inside." or "Nothing left on this continent that anybody has found.")
  part.go:Look(on and "on" or over and "plain" or "main")
  part.go:Words(on and "Stop" or "Lead me there")
  part.go:Usable(on or near[1] ~= nil)
  BN.HeadLine("Being updated, some info might be wrong")
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ whole = { part.gifts, part.presents }, window = part.window }, { __index = part })
end

BN.Page(page)

-- the way back from its window. It may only have been loaded later on.
local hosted = false

local function Host()
  local finder = not hosted and There()

  if finder and type(finder.Host) == "function" then
    hosted = true
    BN.Safe(finder.Host, { name = BN.TITLE, picture = BN.ART .. "Icon", open = BN.OpenOverview })
  end
end

-- after a login it goes on where it was
function Frost.Resume()
  if There() and not Frost.Over() then
    Frost.Begin()
  end
end

BN.Start(function()
  Host()

  -- the next one changes by itself while you're on the way
  local shown

  BN.Every(0.5, function()
    Host()

    if on then
      local target = Ask("Target")
      local now = target and target.x .. ":" .. target.y .. ":" .. ((target.yards or 99) < CLOSE and "near" or "far") .. ":" .. (target.note or "") or "none"

      if now ~= shown then
        shown = now
        BN.Changed()
      end
    end
  end)
end)
