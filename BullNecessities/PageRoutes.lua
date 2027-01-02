-- The page Moo's Routes: the contracts of a zone with their tallies, and at the right which zones bring the most.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Routes, Skin = BN.UI, BN.Routes, MooSkin
local format, gsub = string.format, string.gsub

local LIST, SIDE = 424, 218
local ROWS, HIGH = 11, 22
local TOP = 27                          -- how high the headings above the rows are
local METER = 120                       -- how wide one of the two meters is

local page = { name = "routes", title = "Moo's Routes", plain = "call board", moo = 1, hat = "HatRoutes", tip =
  "Call board contracts of the zone where you are. Moophisto goes from one to the next, and what's done gets turned in and taken again." }

local picked                            -- a zone that you've clicked, nil for the one where you are
local words = ""                        -- what you search for
local by = "ashes"                      -- what counts for the best zones: ashes, shards, or times for the caches
local part = {}

page.running = Routes.On

local function Zone()
  return picked or Routes.On() and Routes.Run().zone or BN.zone
end

local STATES = { [BN.FREE] = "not taken yet", [BN.TAKEN] = "in your quest log", [BN.DONE] = "done, ready to turn in", [BN.OVER] = "its tally is full" }

local function RowTip(item)
  local one = item.one
  local text = { one.objectives ~= "" and one.objectives or one.title }

  text[#text + 1] = gsub(BN.Tally(one), "^d", "D") .. "."
  text[#text + 1] = format("%s ashes each time%s%s.", BN.Number(one.ashes), (one.shards or 0) > 0 and ", " .. BN.Number(one.shards) .. " shards" or "", (one.orbs
    or 0) > 0 and ", " .. BN.Plural(one.orbs, "orb") or "")

  if (one.payPct or 100) < 100 then
    text[#text + 1] = format("You're past its level, so it pays %d%%.", one.payPct)
  end

  -- why there's no tick, when it isn't your choice
  if item.fits and not item.wanted and item.state ~= BN.OVER and BN.lists.off[one.questId] == nil then
    text[#text + 1] = one.category == 4 and "No tick, because it wants materials. Click it to do it, too." or "No tick, because it pays so little at your level. Click it to do it, too."
  end

  if item.why then
    text[#text + 1] = format("Not for you now: %s.", item.why)
  elseif BN.Refused(one.questId) then
    text[#text + 1] = BN.Refused(one.questId)
  end

  return table.concat(text, "\n")
end

-- "Kill 8 Scion of Storm in The Storm Peaks." is "8 Scion of Storm" on the page of the Storm Peaks
local function What(one)
  return (gsub(gsub(gsub(one.objectives or "", " in [^%.]+%.?%s*$", ""), "%.%s*$", ""), "^Kill (%d)", "%1"))
end

-- how far you are with one that's in your log
local function Progress(one)
  local quest = BN.Quest(one.questId)

  for _, piece in ipairs(quest and quest.parts or {}) do
    if not piece.done and piece.need then
      return format("%d/%d", piece.have or 0, piece.need)
    end
  end

  return "taken"
end

-- small and quiet: a heading above a column, or a second line
local function Quiet(parent, x, y, width, justify)
  return Skin.Ink(UI.Line(parent, "GameFontHighlightSmall", x, y, width, justify), "soft")
end

-- a thin bar with its name above it at the left and how far it is at the right. meter:Put(part, name, number, tip)
local function Meter(frame, x, y)
  local meter = CreateFrame("Frame", nil, frame)

  meter:SetPoint("TOPLEFT", x, y)
  meter:SetWidth(METER)
  meter:SetHeight(28)
  meter:EnableMouse(true)
  meter.name = Quiet(meter, 2, -2, METER - 2)
  meter.number = UI.Line(meter, "GameFontHighlightSmall", METER - 46, -2, 46, "RIGHT")
  meter.bar = UI.Thin(meter, 0, -20, METER)

  function meter:Put(part, name, number, tip)
    self.bar:Set(part)
    -- a name without a number has all of the room
    self.name:SetWidth(number == "" and METER - 2 or METER - 50)
    self.name:SetText(name)
    self.number:SetText(number)
    self.tip = tip
  end

  UI.Tip(meter, function(self) return self.tip and self.name.says end, function(self) return self.tip end)

  return meter
end

-- The column "Now" is only there while Moophisto goes his rounds. Without it the contract has its room, and the tally and the ashes stand further right.
local NOW = 48

local function Seat(row, on)
  if row.seated ~= on then
    local far = on and 0 or NOW

    row.seated = on
    row.name:SetWidth(229 + far)

    for piece, at in pairs({ [row.count] = { 265, -5 }, [row.ashes] = { 308, -5 } }) do
      piece:ClearAllPoints()
      piece:SetPoint("TOPLEFT", at[1] + far, at[2])
    end

    UI.Show(row.state, on)
  end
end

local function Columns()
  local on = Routes.On()

  if part.columns ~= on then
    part.columns = on

    for index, at in pairs({ [3] = 261, [4] = 309 }) do
      part.heads[index]:ClearAllPoints()
      part.heads[index]:SetPoint("TOPLEFT", at + (on and 0 or NOW), -8)
    end

    UI.Show(part.heads[5], on)
  end
end

-- numbers stand out from the words around them
local function Numbers(words)
  return (gsub(BN.Tongue(words), "%d[%d.,:]*", UI.WHITE .. "%0|r"))
end

function page.build(frame)
  part.zone = UI.Line(frame, "GameFontNormalLarge", 2, 0, 246)
  part.sum = Quiet(frame, 2, -23, LIST - 4)
  part.pick = UI.Button(frame, "Pick up local quests", LIST - 174, 0, 148, function() BN.Local.Pick() end, "plain", 21)
  UI.Tip(part.pick, "Pick up local quests", function()
    local free, taken = BN.Local.Count()

    return format("Everything that the call board has for the place where you are, with one click: %s waiting, %d in your quest log. What has no tick below stays on the board. Works next to a call board, or anywhere with the Toolbelt's.", BN.Plural(
      free, "contract"), taken)
  end)
  part.ways = UI.Button(frame, "", LIST - 24, 0, 24, function(self)
    UI.Menu(self, { { "self", "By itself in every zone", "As soon as you're on the ground in a zone. The settings have the same tick.", BN.opt.localquests }, { "macro", "A macro for my action bar", "It lands on your cursor. There's a "
      .. "key for it, too, in the game's key bindings." } }, nil)
  end, "quiet", 21)
  part.ways.set = function(value)
    if value == "macro" then
      BN.Local.Macro()
    else
      BN.opt.localquests = not BN.opt.localquests
      BN.Say(BN.opt.localquests and "Every zone's contracts get picked up by themselves now, as soon as you're on the ground there." or "Contracts of a zone only get picked up with your click now.")
    end
  end
  Skin.Fill(UI.Art(part.ways, "Down", 7, -6, 10, 10, "OVERLAY"), "soft")
  UI.Tip(part.ways, "Pick up local quests", "By itself, or with a macro.")

  local box = UI.Box(frame, 0, -42, LIST, ROWS * HIGH + TOP + 1)

  part.heads = {}

  for index, head in ipairs({ { "Do", 8, 22, "LEFT" }, { "Contract", 32, 150, "LEFT" }, { "Tally", 261, 44, "RIGHT" }, { "Ashes", 309, 54, "RIGHT" },
    { "Now", 367, 44, "RIGHT" } }) do
    part.heads[index] = Quiet(box, head[2], -8, head[3], head[4])
    part.heads[index]:SetText(head[1])
  end

  part.list = UI.List(box, 1, -TOP, LIST - 2, ROWS, HIGH, function(row)
    row.tick = CreateFrame("Button", nil, row)
    row.tick:SetPoint("TOPLEFT", 7, -4)
    row.tick:SetWidth(14)
    row.tick:SetHeight(14)
    row.hole = Skin.Fill(UI.Art(row.tick, "Box", 0, 0, 14, 14, "BACKGROUND"), "faint")
    row.mark = Skin.Fill(UI.Art(row.tick, "Tick", 1.5, -1.5, 11, 11, "OVERLAY"), "ink")
    row.tick:SetScript("OnClick", function()
      if row.item then
        PlaySound("igMainMenuOptionCheckBoxOn")
        Routes.Want(row.item.one, not row.item.wanted)
      end
    end)
    row.name = UI.Line(row, "GameFontHighlightSmall", 31, -5, 229)
    row.count = Quiet(row, 265, -5, 40, "RIGHT")
    row.ashes = UI.Line(row, "GameFontHighlightSmall", 308, -5, 54, "RIGHT")
    row.state = UI.Line(row, "GameFontHighlightSmall", 332, -5, 78, "RIGHT")
  end, function(row, item)
    local one = item.one
    local all = math.max(1, one.max or 1)
    local on = Routes.On()
    local dead = item.state == BN.OVER or not item.fits or not item.wanted

    Seat(row, on)
    UI.Show(row.mark, item.wanted and item.fits and item.state ~= BN.OVER)
    BN.Verbatim(row.name, (dead and UI.GREY or UI.WHITE) .. one.title .. "|r" .. UI.GREY .. "  " .. (item.zone and BN.Tongue(item.zone.name) or What(one)) .. "|r")
    row.count:SetText(format("%d/%d", one.done or 0, all))
    -- what's in your log right now stands out
    Skin.Ink(row.count, (item.state == BN.TAKEN or item.state == BN.DONE) and "ink" or "soft")
    row.ashes:SetText(item.why and on and "" or BN.Short(one.ashes or 0))
    Skin.Ink(row.ashes, (dead or (one.ashes or 0) == 0) and "soft" or "ink")
    row.state:SetText(item.why and UI.GREY .. item.why .. "|r" or item.state == BN.DONE and UI.GREEN .. "turn in|r" or item.state == BN.TAKEN and Progress(one) or item.state
      == BN.OVER and UI.GREY .. "full|r" or "")
    item.tipTitle, item.tip = one.title .. ", " .. BN.Tongue(STATES[item.state]), RowTip(item)
  end, function(item)
    -- a click gives it a tick or takes it away. One that you've searched for shows its zone.
    if item.zone then
      picked, words = item.zone ~= BN.zone and item.zone or nil, ""
      part.search:Write("")
    elseif item.fits and item.state ~= BN.OVER then
      PlaySound("igMainMenuOptionCheckBoxOn")
      Routes.Want(item.one, not item.wanted)
    end
  end)

  -- at the right: search, and the zones
  part.search = UI.Input(frame, LIST + 10, 0, SIDE, 40, "Search all contracts", function(text) words = strtrim(text) end)

  part.best = Quiet(frame, LIST + 12, -25, SIDE - 4)

  local side = UI.Box(frame, LIST + 10, -42, SIDE, ROWS * HIGH + TOP + 1)

  part.by = UI.Choice(side, 4, -4, { { "ashes", "Ashes", 68, "The zones with the most ashes left first." }, { "shards", "Shards", 68, "The zones with the most shards left first." },
    { "times", "Caches", 68, "The zones with the most turn-ins left first. Every fifth one brings a cache." } }, function() return by end, function(value) by = value end, 19)
  part.zones = UI.List(side, 1, -TOP, SIDE - 2, ROWS, HIGH, function(row)
    -- a dot in front of the zone where you are
    row.here = Skin.Fill(UI.Art(row, "Dot", 7, -9, 5, 5), "good")
    row.name = UI.Line(row, "GameFontHighlightSmall", 17, -5, 113)
    row.times = Quiet(row, 128, -5, 26, "RIGHT")
    row.ashes = UI.Line(row, "GameFontHighlightSmall", 156, -5, 48, "RIGHT")
  end, function(row, item)
    UI.Show(row.here, item.zone == BN.zone)
    row.name:SetText(item.zone.name)
    row.times:SetText(item.times .. "x")

    local many = by == "times" and math.floor(item.times / (BN.Prizes() or { full = 5 }).full) or item[by]

    row.ashes:SetText(many < 100000 and BN.Number(many) or BN.Short(many))
    Skin.Ink(row.ashes, many > 0 and "ink" or "soft")
    item.tipTitle = item.zone.name
    item.tip = (item.zone == BN.zone and "You're here.\n" or "") .. format("%s, %s left.\n%s ashes%s altogether.\n\nClick to see them.", BN.Plural(item.count, "contract"),
      BN.Plural(item.times, "turn-in"), BN.Number(item.ashes), item.shards > 0 and ", " .. BN.Number(item.shards) .. " shards" or "")
  end, function(item)
    picked, words = item.zone ~= BN.zone and item.zone or nil, ""
    part.search:Write("")
  end)

  -- below: how it goes, and the one button
  part.week = Meter(frame, 0, -326)
  part.cache = Meter(frame, METER + 12, -326)
  part.go = UI.Button(frame, "", 262, -324, 162, function()
    local zone = Zone()

    if part.level then
      BN.Level.Begin()
      BN.CloseWindow()
    elseif Routes.On() and Routes.Run().zone == zone then
      BN.SetMode(nil)
    elseif zone then
      picked = nil

      if Routes.Begin(zone) then
        BN.CloseWindow()
      end
    end
  end, "main", 30)
  UI.Tip(part.go, function() return part.level and BN.Level.StartWord() or Routes.On() and Routes.Run().zone == Zone() and "Stop" or "Start the route" end, function()
    return part.level and "Moovelong: one step after the other." or "Moophisto goes to the nearest place that helps, and on to the next one. At a call board, or anywhere with the Toolbelt's, it turns in what's done and takes "
      .. "it again until its tally is full."
  end)
  part.travel = UI.Button(frame, "Teleport there", LIST + 10, -324, 106, function()
    local zone = Zone()
    local spot = zone and { map = zone.map, x = (zone.top + zone.bottom) / 2, y = (zone.left + zone.right) / 2 }
    local stone = spot and BN.StoneNear(spot)

    BN.Go(stone)
  end, "plain", 30)
  UI.Tip(part.travel, "Teleport there", function()
    local zone = Zone()
    local stone = zone and BN.StoneNear({ map = zone.map, x = (zone.top + zone.bottom) / 2, y = (zone.left + zone.right) / 2 })

    return stone and "To " .. stone.name .. "." or "You haven't found a waystone on that continent yet."
  end)
  part.back = UI.Button(frame, "My zone", LIST + 122, -324, 106, function()
    picked, words = nil, ""
    part.search:Write("")
  end, "quiet", 30)
  part.hint = Quiet(frame, 2, -362, BN.WIDE - 4)
end

-- what the call board has brought since the login
local function Session()
  local got = BN.earned

  return got.count > 0 and format("This session: %s turned in, %s ashes%s%s.", BN.Plural(got.count, "contract"), BN.Number(got.ashes), got.shards > 0 and ", " .. BN.Plural(got.shards, "shard") or "",
    got.caches > 0 and ", " .. BN.Plural(got.caches, "cache") or "") or nil
end

local function Prize()
  local prizes = BN.Prizes()

  if not prizes then
    part.week:Put(0, "Next elixir", "")
    part.cache:Put(0, "Next cache", "")
    return
  end

  if prizes.need then
    part.week:Put(prizes.have / prizes.need, "Next elixir", format("%d to go", prizes.need - prizes.have), BN.WeekTip())
  elseif #prizes.steps == 0 then
    part.week:Put(0, "Next elixir", "")
  else
    part.week:Put(1, "All elixirs earned", "", format("%s this week.", BN.Plural(prizes.have, "turn-in")))
  end

  part.cache:Put(prizes.cache / prizes.full, "Next cache", format("%d to go", math.max(0, prizes.full - prizes.cache)), BN.CacheTip())
end

function page.refresh()
  Columns()

  local zone, searching = Zone(), words ~= ""
  local board = BN.Board()
  local daily = BN.Resets()

  BN.KeepBoard()

  local zones = Routes.Zones(by)

  -- nothing on the whole board for this level yet: then leveling is what brings you on
  part.level = board and not zones[1] and not searching and not Routes.On() and UnitLevel("player") < 80 or false

  if searching then
    local list = Routes.Search(words)

    part.zone:SetText("Search")
    part.sum:SetText(Numbers(BN.Speak("%s with \"%s\"", BN.Tongue(BN.Plural(#list, "contract")), words) .. (list[1] and BN.Tongue(". Click one to open its zone.") or "")))
    part.list.selected = nil
    part.list:Set(list, "Nothing on the board has these words.")
  else
    local list = zone and Routes.List(zone) or {}
    local count = zone and Routes.Count(zone)

    part.zone:SetText(zone and zone.name or "Unknown place")
    part.sum:SetText(count and count.left > 0 and Numbers(format("%s left, %s, %s ashes%s", BN.Plural(count.left, "contract"), BN.Plural(count.times, "turn-in"), BN.Number(
      count.ashes), daily > 0 and ", daily reset in " .. BN.Long(daily) or "")) or "")

    -- the one that Moophisto points to
    local target = Routes.On() and Routes.Run().zone == zone and Routes.Run().target

    part.list.selected = nil

    for _, item in ipairs(list) do
      if target and target.item and target.item.one.questId == item.one.questId then
        part.list.selected = item
      end
    end

    part.list:Set(list, not board and (BN.Loaded() and "Asking the call board..." or "Ebonhold's own addon isn't loaded, so I can't see the call board.") or
      zones[1] and "The board has nothing for this zone today.\nPick one at the right." or format("Nothing on the board for level %d right now.%s", UnitLevel("player"), daily > 0
      and " New ones in " .. BN.Long(daily) .. "." or ""))
  end

  part.best:SetText(by == "times" and "Most caches left" or by == "shards" and "Most shards left" or "Most ashes left")
  part.by:Refresh()
  part.zones.selected = nil

  for _, item in ipairs(zones) do
    if item.zone == zone and not searching then
      part.zones.selected = item
    end
  end

  part.zones:Set(zones, board and "Nothing left for your level." or "")

  local mine = Routes.On() and Routes.Run().zone == zone and not searching
  local some = zone and not searching and #Routes.List(zone) > 0

  UI.Go(part.go, mine and not part.level, some or part.level, part.level and BN.Level.StartWord() or "Start the route")
  part.go:Usable(mine or some or part.level)
  -- the way back is only there when you look at something else
  local away = picked ~= nil or searching

  part.travel:Wide(away and 106 or SIDE, 30)
  UI.Show(part.travel, zone and zone ~= BN.zone and not searching)
  UI.Show(part.back, away)
  Prize()

  -- where the next board is
  local spot, stone = BN.NextBoard()

  part.hint:SetText(BN.opt.board and BN.Rival("board") and UI.EMBER ..
    "Another addon takes or turns in contracts by itself, too. If they get in each other's way, switch one of the two off.|r" or Session() or BN.CanBoard() == "belt" and
    "You can turn in anywhere with your Toolbelt's call board." or spot and format("Your next call board: %s%s.", BN.Where(spot), stone and ", close to the waystone "
    .. stone.short or "") or "I don't know a call board yet. Open any one once, and I remember where it stands. Players say there's one in Dalaran, by the bank.")
  BN.HeadLine(BN.opt.board and "" or "You turn in and take yourself")
end

function page.show(more)
  if more == "zones" then
    picked, words = nil, ""
  end

  BN.AskBoard()
end

-- what a walkthrough can point at
page.parts = function()
  -- in your own zone there's nothing to teleport to: then it's the list where one picks another
  return setmetatable({ week = { part.week, part.cache }, travel = part.travel and part.travel:IsShown() and part.travel or part.zones }, { __index = part })
end

BN.Page(page)
