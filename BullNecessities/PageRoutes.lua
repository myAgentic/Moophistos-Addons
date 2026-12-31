-- The page Moo's Routes: the contracts of a zone with their tallies, and at the right which zones bring the most.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Routes = BN.UI, BN.Routes
local format, gsub = string.format, string.gsub

local LIST, SIDE = 424, 218
local ROWS, HIGH = 12, 21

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
  if item.fits and not item.wanted and item.state ~= BN.OVER and BN.me.off[one.questId] == nil then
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

function page.build(frame)
  part.zone = UI.Line(frame, "GameFontNormalLarge", 2, -2, 260)
  part.sum = UI.Line(frame, "GameFontHighlightSmall", 2, -23, 400)
  part.sum:SetTextColor(0.72, 0.67, 0.74)
  part.pick = UI.Button(frame, "Pick up local quests", LIST - 172, 0, 146, function() BN.Local.Pick() end, "plain", 21)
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
  UI.Art(part.ways, "Down", 8, -6, 9, 9, "OVERLAY"):SetVertexColor(0.85, 0.72, 0.5)
  UI.Tip(part.ways, "Pick up local quests", "By itself, or with a macro.")

  local box = UI.Box(frame, 0, -42, LIST, ROWS * HIGH + 20)

  for _, head in ipairs({ { "Do", 5, 20, "LEFT" }, { "Contract", 28, 150, "LEFT" }, { "Tally", 265, 44, "LEFT" }, { "Ashes", 309, 60, "RIGHT" },
    { "Now", 371, 38, "RIGHT" } }) do
    local label = UI.Line(box, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    label:SetTextColor(0.66, 0.6, 0.68)
  end

  part.list = UI.List(box, 1, -19, LIST - 2, ROWS, HIGH, function(row)
    row.tick = CreateFrame("Button", nil, row)
    row.tick:SetPoint("TOPLEFT", 4, -3)
    row.tick:SetWidth(15)
    row.tick:SetHeight(15)
    UI.Fill(row.tick, 0.03, 0.02, 0.05, 0.9)
    UI.Edge(row.tick, 0.45)
    row.mark = UI.Art(row.tick, "Tick", -1, 3, 18, 18, "OVERLAY")
    row.tick:SetScript("OnClick", function()
      if row.item then
        PlaySound("igMainMenuOptionCheckBoxOn")
        Routes.Want(row.item.one, not row.item.wanted)
      end
    end)
    row.name = UI.Line(row, "GameFontHighlightSmall", 26, -5, 234)
    row.dots = UI.Dots(row, 264, -7, 7)
    row.count = UI.Line(row, "GameFontHighlightSmall", 265, -5, 44)
    row.ashes = UI.Line(row, "GameFontHighlightSmall", 308, -5, 60, "RIGHT")
    row.state = UI.Line(row, "GameFontHighlightSmall", 330, -5, 78, "RIGHT")
  end, function(row, item)
    local one = item.one
    local all = math.max(1, one.max or 1)
    local dead = item.state == BN.OVER or not item.fits or not item.wanted

    UI.Show(row.mark, item.wanted and item.fits and item.state ~= BN.OVER)
    BN.Verbatim(row.name, (dead and UI.GREY or UI.WHITE) .. one.title .. "|r" .. UI.GREY .. "  " .. (item.zone and BN.Tongue(item.zone.name) or What(one)) .. "|r")
    row.dots:Set(one.done or 0, all, item.state == BN.TAKEN or item.state == BN.DONE)
    UI.Show(row.dots, all <= 7)
    UI.Show(row.count, all > 7)
    row.count:SetText(format("%d/%d", one.done or 0, all))
    row.ashes:SetText(item.why and "" or dead and UI.GREY .. BN.Short(one.ashes or 0) .. "|r" or UI.Pay(one.ashes or 0, BN.Short(one.ashes or 0)))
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
  part.search = UI.Input(frame, LIST + 10, -2, SIDE, 40, "Search all contracts", function(text) words = strtrim(text) end)

  part.best = UI.Line(frame, "GameFontHighlightSmall", LIST + 12, -27, SIDE - 4)
  part.best:SetTextColor(0.7, 0.65, 0.72)

  local side = UI.Box(frame, LIST + 10, -42, SIDE, ROWS * HIGH + 20)

  part.by = UI.Choice(side, 3, -2, { { "ashes", "Ashes", 69, "The zones with the most ashes left first." }, { "shards", "Shards", 69, "The zones with the most shards left first." },
    { "times", "Caches", 69, "The zones with the most turn-ins left first. Every fifth one brings a cache." } }, function() return by end, function(value) by = value end, 16)
  part.zones = UI.List(side, 1, -19, SIDE - 2, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -5, 126)
    row.times = UI.Line(row, "GameFontHighlightSmall", 128, -5, 26, "RIGHT")
    row.times:SetTextColor(0.7, 0.65, 0.72)
    row.ashes = UI.Line(row, "GameFontHighlightSmall", 156, -5, 48, "RIGHT")
  end, function(row, item)
    row.name:SetText((item.zone == BN.zone and UI.GREEN or UI.WHITE) .. item.zone.name .. "|r")
    row.times:SetText(item.times .. "x")

    local many = by == "times" and math.floor(item.times / (BN.Prizes() or { full = 5 }).full) or item[by]

    row.ashes:SetText(UI.Pay(many, many < 100000 and BN.Number(many) or BN.Short(many)))
    item.tipTitle = item.zone.name
    item.tip = format("%s, %s left.\n%s ashes%s altogether.\n\nClick to see them.", BN.Plural(item.count, "contract"), BN.Plural(item.times, "turn-in"), BN.Number(
      item.ashes), item.shards > 0 and " and " .. BN.Number(item.shards) .. " shards" or "")
  end, function(item)
    picked, words = item.zone ~= BN.zone and item.zone or nil, ""
    part.search:Write("")
  end)

  -- below: how it goes, and the one button
  part.week = UI.Bar(frame, 0, -324, 252, 13, 0.5, 0.36, 0.62)
  part.cache = UI.Bar(frame, 0, -341, 252, 13, 0.36, 0.45, 0.68)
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
  UI.Tip(part.go, function() return part.level and BN.Level.StartWord() or Routes.On() and Routes.Run().zone == Zone() and "Stop the route" or "Start the route" end, function()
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
  part.hint = UI.Line(frame, "GameFontHighlightSmall", 2, -361, BN.WIDE - 4)
  part.hint:SetTextColor(0.7, 0.65, 0.72)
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
    part.week:Set(0, "")
    part.cache:Set(0, "")
    return
  end

  part.week:Set(prizes.need and prizes.have / prizes.need or 1, prizes.need and format("Next elixir: %d of %d turn-ins this week", prizes.have, prizes.need)
    or format("All elixirs earned, %d turn-ins this week", prizes.have))
  part.cache:Set(prizes.cache / prizes.full, format("Next cache: %d of %d turn-ins", prizes.cache, prizes.full))
end

function page.refresh()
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
    part.sum:SetText(BN.Speak("%s with \"%s\"", BN.Tongue(BN.Plural(#list, "contract")), words) .. (list[1] and BN.Tongue(". Click one to open its zone.") or ""))
    part.list.selected = nil
    part.list:Set(list, "Nothing on the board has these words.")
  else
    local list = zone and Routes.List(zone) or {}
    local count = zone and Routes.Count(zone)

    part.zone:SetText(zone and zone.name or "Unknown place")
    part.sum:SetText(count and count.left > 0 and format("%s left, %s, %s ashes%s", BN.Plural(count.left, "contract"), BN.Plural(count.times, "turn-in"), BN.Number(
      count.ashes), daily > 0 and ", daily reset in " .. BN.Long(daily) or "") or "")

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

  part.best:SetText(by == "times" and "Best zones: turn-ins and caches left" or by == "shards" and "Best zones: turn-ins and shards left" or "Best zones: turn-ins and ashes left")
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

  part.go:Look(mine and "on" or "main")
  part.go:Words(part.level and BN.Level.StartWord() or mine and "Stop the route" or "Start the route")
  part.go:Usable(mine or some or part.level)
  part.travel:Usable(zone and zone ~= BN.zone and not searching)
  part.back:Usable(picked ~= nil or searching)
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
  return setmetatable({ week = { part.week, part.cache } }, { __index = part })
end

BN.Page(page)
