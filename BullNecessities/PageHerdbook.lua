-- The page Moo's Herdbook: at the left a search and what it finds, at the right the entry that you've picked. Everything in an entry that has one of its own leads there with a click, and the two arrows go back and
-- forth like in a browser. Creatures, zones, materials and doors have a map, too. What an entry says is in Herdbook.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Book = BN.UI, BN.Herdbook
local format, match = string.format, string.match

local LEFT, AT, RIGHT = 226, 236, 416   -- the left side, where the right one begins, and how wide that is
local ROWS, HIGH = 14, 21
local LINES = 11                        -- the rows of an entry
local TEXT = 50                         -- so high may the words above them get
local WIDE, TALL = 1002, 668            -- what one sees of the game's map of a zone, in its own units. It's four by three pictures of 256.
local ZOOM = 0.34
local DOTS = 260                        -- so many points on a map at the most
local TRAIL = 40                        -- so many entries back

local page = { name = "herdbook", title = "Moo's Herdbook", plain = "Ebonhold's database", moo = 23, hat = "HatTomes", tip =
  "Look anything up: Echoes, affixes, items, bosses and their loot, dungeons, zones, creatures, herbs and ore. Each has a page, the pages lead to each other, and Moophisto leads you to the place." }

local text, kind, filter = "", nil, "all"
local trail, here = {}, 0               -- the entries that you've been at, and which one of them shows
local torment                           -- nil: the one that you play on
local home                              -- the zone that the map shows, when there are several
local mapped = false                    -- the map instead of the list
local part, view = {}, nil
local found, count = {}, 0
local stale = true                      -- the list at the left has to be made again
local top = false                       -- and begins at its first line

local function Now()
  return trail[here]
end

local function Stage()
  return torment or math.min(#Book.STAGES - 1, BN.Healer.Torment() or 0)
end

local function Look(entry)
  home, view = nil, nil
  part.top = true

  return entry
end

-- opens an entry. What was ahead of it is gone then, like in a browser.
local function Open(entry)
  if not entry or entry == Now() then
    return
  end

  for index = #trail, here + 1, -1 do
    trail[index] = nil
  end

  trail[#trail + 1] = Look(entry)

  if #trail > TRAIL then
    table.remove(trail, 1)
  end

  here = #trail
end

local function Step(by)
  if trail[here + by] then
    here = here + by
    Look(Now())
  end
end

local function Search()
  stale, top = true, true
end

local function Pick(value)
  kind, filter = value ~= "all" and value or nil, "all"
  Search()
end

-- what a row of either list needs so that the game's own tooltip comes, and a link with Shift
local function Dress(item, entry)
  if entry and (entry.kind == "item" or entry.kind == "thing") then
    item.link = select(2, GetItemInfo(entry.key))
    item.hover = function(tooltip) UI.ItemTip(tooltip, entry.key) end
  elseif entry and entry.echo then
    item.spell = entry.echo.ids[entry.echo.best]
    item.echoid, item.quality = item.spell, entry.echo.best
  elseif entry and entry.affix then
    item.tipTitle, item.tip = entry.name, entry.affix.what
  end

  return item
end

-- the left side: what the search has found, or without words and a kind all kinds
local function Items()
  local list = {}

  if not kind and strtrim(text) == "" then
    for _, one in ipairs(Book.KINDS) do
      list[#list + 1] = { door = one }
    end

    return list, 0
  end

  local all, many = Book.Find(kind, text, filter)

  for index, entry in ipairs(all) do
    list[index] = { entry = entry }
  end

  return list, many
end

local function Kinds()
  local list = { { "all", "Everything" } }

  for _, one in ipairs(Book.KINDS) do
    list[#list + 1] = { one[1], one[2] }
  end

  return list
end

local function Stages()
  local list = {}

  for index, name in ipairs(Book.STAGES) do
    list[index] = { index - 1, name }
  end

  return list
end

local function Homes()
  local list = {}

  for index, one in ipairs(view and view.homes or {}) do
    list[index] = { index, one.zone.name }
  end

  return list
end

-- the one of these places that the map shows
local function Home()
  return view and view.homes and (view.homes[home or 0] or view.home) or nil
end

local function HomeIndex()
  for index, one in ipairs(view and view.homes or {}) do
    if one == Home() then
      return index
    end
  end
end

-- the map

local board

local function MakeMap(frame)
  board = CreateFrame("Frame", nil, frame)
  board:SetPoint("TOPLEFT", AT + (RIGHT - WIDE * ZOOM) / 2, -106)
  board:SetWidth(WIDE * ZOOM)
  board:SetHeight(TALL * ZOOM)
  UI.Fill(board, 0.05, 0.04, 0.07, 0.9)
  UI.Edge(board, 0.45)
  board.tiles, board.dots = {}, {}

  for index = 1, 12 do
    local tile = board:CreateTexture(nil, "BORDER")
    local x, y = (index - 1) % 4 * 256, math.floor((index - 1) / 4) * 256
    -- the last column and the last row reach out of the map, so they're cut
    local wide, high = math.min(256, WIDE - x), math.min(256, TALL - y)

    tile:SetPoint("TOPLEFT", x * ZOOM, -y * ZOOM)
    tile:SetWidth(wide * ZOOM)
    tile:SetHeight(high * ZOOM)
    tile:SetTexCoord(0, wide / 256, 0, high / 256)
    board.tiles[index] = tile
  end

  board.you = UI.Art(board, "You", 0, 0, 14, 14, "OVERLAY")
end

local function DrawMap(zone, spots)
  if board.zone ~= zone then
    board.zone = zone

    -- Dalaran has the sewers below it, so the game numbers its maps
    local file = zone.key == "Dalaran" and "Dalaran1_" or zone.key

    for index, tile in ipairs(board.tiles) do
      tile:SetTexture(format("Interface\\WorldMap\\%s\\%s%d", zone.key, file, index))
    end
  end

  -- too many of them: some are left out everywhere, and not only in one corner
  local step = math.max(1, math.ceil(#spots / DOTS))
  local used = 0

  for index = 1, #spots, step do
    local spot = spots[index]
    local x, y = BN.Percent(zone, spot.x, spot.y)

    if x >= 0 and x <= 100 and y >= 0 and y <= 100 then
      used = used + 1
      board.dots[used] = board.dots[used] or UI.Art(board, "Dot", 0, 0, 8, 8, "ARTWORK")

      local dot = board.dots[used]
      local size = #spots <= 3 and 12 or math.min(11, 6 + (spot.count or 1) / 3)

      dot:SetWidth(size)
      dot:SetHeight(size)
      dot:ClearAllPoints()
      dot:SetPoint("CENTER", board, "TOPLEFT", x / 100 * WIDE * ZOOM, -y / 100 * TALL * ZOOM)
      dot:SetVertexColor(1, 0.72, 0.2)
      dot:Show()
    end
  end

  for index = used + 1, #board.dots do
    board.dots[index]:Hide()
  end

  local x, y, _, map = BN.Here()
  local mine = x and map == zone.map and BN.zone == zone

  UI.Show(board.you, mine)

  if mine then
    local px, py = BN.Percent(zone, x, y)

    board.you:ClearAllPoints()
    board.you:SetPoint("CENTER", board, "TOPLEFT", px / 100 * WIDE * ZOOM, -py / 100 * TALL * ZOOM)
  end
end

function page.build(frame)
  part.search = UI.Input(frame, 0, -2, LEFT, 40, "What do you look for?", function(value)
    text = value
    Search()
  end, function()
    -- Enter opens the first one
    if stale then
      found, count = Items()
      stale = false
    end

    Open(found[1] and found[1].entry)
  end)
  part.kind = UI.Drop(frame, 0, -26, 110, Kinds, function() return kind or "all" end, Pick, 22)
  UI.Tip(part.kind, "What you look for", "One kind of things, or everything at once.")
  part.filter = UI.Drop(frame, 114, -26, LEFT - 114, function() return Book.Filters(kind) or {} end, function() return filter end, function(value)
    filter = value
    Search()
  end, 22)
  UI.Tip(part.filter, "Only some of them", "For a class, a continent, a kind of item or of creature.")

  local box = UI.Box(frame, 0, -52, LEFT, ROWS * HIGH + 6)

  part.list = UI.List(box, 1, -3, LEFT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 5, -2, 17, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 27, -5, LEFT - 104)
    row.side = UI.Line(row, "GameFontHighlightSmall", LEFT - 80, -5, 62, "RIGHT")
    row.side:SetTextColor(0.66, 0.6, 0.68)
  end, function(row, item)
    local one, entry = item.door, item.entry

    if one then
      row.icon:SetTexture(one[4])
      row.name:SetText(one[2])
      row.side:SetText(Book.Ready(one[1]) and BN.Number(Book.Ready(one[1])) or "")
    else
      if not item.dressed then
        item.dressed = true
        Dress(item, entry)
      end

      row.icon:SetTexture(Book.Icon(entry))
      row.name:SetText(Book.Title(entry))
      -- among all kinds it says which one it is
      row.side:SetText(kind and entry.side or Book.What(entry))
    end
  end, function(item)
    if item.door then
      Pick(item.door[1])
    else
      Open(item.entry)
    end
  end)

  -- the right side
  part.back = UI.Button(frame, "", AT, -2, 24, function() Step(-1) end, "quiet", 22)
  UI.Flat(part.back, 47, 4, -3, 16, "OVERLAY")
  UI.Tip(part.back, "Back", function() return trail[here - 1] and trail[here - 1].name or "Nothing there." end)
  part.ahead = UI.Button(frame, "", AT + 27, -2, 24, function() Step(1) end, "quiet", 22)
  UI.Flat(part.ahead, 48, 4, -3, 16, "OVERLAY")
  UI.Tip(part.ahead, "Forward", function() return trail[here + 1] and trail[here + 1].name or "Nothing there." end)

  part.stage = UI.Drop(frame, AT + RIGHT - 128, -2, 128, Stages, Stage, function(value)
    torment, view = value, nil
  end, 22)
  UI.Tip(part.stage, "On which Torment", "What drops and how often is different on each Torment. It begins with yours.")
  part.homes = UI.Drop(frame, AT + RIGHT - 168, -2, 168, Homes, HomeIndex, function(value) home = value end, 22)
  UI.Tip(part.homes, "Which zone", "The zones that have it, the best one first.")
  part.turn = UI.Button(frame, "", AT + 56, -2, 72, function() mapped = not mapped end, "plain", 22)
  UI.Tip(part.turn, function() return mapped and "List" or "Map" end, "The map shows where it is, and the list what's in there.")

  part.face = CreateFrame("Button", nil, frame)
  part.face:SetPoint("TOPLEFT", AT, -28)
  part.face:SetWidth(RIGHT)
  part.face:SetHeight(34)
  UI.Mouse(part.face, function() end)
  part.icon = UI.Icon(part.face, 0, 0, 32, "ARTWORK")
  part.name = UI.Line(part.face, "GameFontNormalLarge", 40, 0, RIGHT - 44)
  part.sub = UI.Line(part.face, "GameFontHighlightSmall", 40, -20, RIGHT - 44)
  part.sub:SetTextColor(0.72, 0.67, 0.74)
  part.text = UI.Label(frame, "GameFontHighlightSmall", AT + 2, -66, RIGHT - 4)

  part.box = UI.Box(frame, AT, -70, RIGHT, LINES * HIGH + 6)
  part.rows = UI.List(part.box, 1, -3, RIGHT - 2, LINES, HIGH, function(row)
    row.icon = UI.Icon(row, 8, -2, 17, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 30, -5, 200)
    row.head = UI.Line(row, "GameFontNormalSmall", 6, -5, RIGHT - 24)
    row.words = UI.Line(row, "GameFontHighlightSmall", 8, -5, RIGHT - 30)
    row.side = UI.Line(row, "GameFontHighlightSmall", RIGHT - 150, -5, 130, "RIGHT")
    row.side:SetTextColor(0.78, 0.73, 0.8)
  end, function(row, item)
    local entry = item.to

    if not item.dressed then
      item.dressed = true
      Dress(item, entry)

      if item.words and not item.spell then
        item.tipTitle, item.tip = item.name or "", item.words
      end
    end

    local icon = item.icon or entry and Book.Icon(entry)
    local from = item.deep and 46 or icon and 30 or 8
    -- a short name and its words next to it: ranks and qualities
    local both = item.name and item.words
    local wide = both and 62 or RIGHT - from - (item.side and 100 or 24)

    UI.Show(row.icon, icon)
    UI.Show(row.head, item.head)
    UI.Show(row.name, not item.head and (item.name or entry))
    UI.Show(row.words, item.words)
    UI.Show(row.side, item.side)

    if icon then
      row.icon:SetTexture(icon)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("TOPLEFT", from - 22, -2)
    end

    row.head:SetText(item.head or "")
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", from, -5)
    row.name:SetWidth(wide)
    row.name:SetText(item.name or entry and Book.Title(entry) or "")
    row.words:ClearAllPoints()
    row.words:SetPoint("TOPLEFT", both and 72 or 8, -5)
    row.words:SetWidth(RIGHT - (both and 94 or 30))
    row.words:SetText(item.words or "")
    row.side:SetText(item.side or "")
  end, function(item)
    if item.to then
      Open(item.to)
    elseif item.stone then
      BN.Go(item.stone)
    elseif item.go then
      BN.Lead.Begin(item.go, item.go.title)
      BN.CloseWindow()
    end
  end)
  MakeMap(frame)

  part.go = UI.Button(frame, "Lead me there", AT, -334, 168, function()
    if view and view.go then
      BN.Lead.Begin(view.go, view.go.title)
      BN.CloseWindow()
    end
  end, "main", 24)
  UI.Tip(part.go, "Lead me there", function()
    local stone = view and view.go and BN.StoneWords(view.go)

    return "Moophisto shows you the way." .. (stone and "\n\n" .. BN.Tongue(stone) or "")
  end)
  part.farm = UI.Button(frame, "In Moo's Farm", AT + 174, -334, 120, function() BN.OpenPage("farm", view.farm) end, "plain", 24)
  UI.Tip(part.farm, "In Moo's Farm", "All of its places with the way there, one after the other, and how many you have.")
  part.hint = UI.Label(frame, "GameFontHighlightSmall", AT + 20, -110, RIGHT - 40, "CENTER")
  part.hint:SetTextColor(0.72, 0.67, 0.74)
  part.hint:SetText("Type a name at the left, or pick one of the kinds. What you find here leads from one page to the next: from a boss to what it drops, from an item to everybody who has it, from a zone to who lives there.")
end

local function Entry(one)
  view = view or Book.View(one, Stage())

  local picked = Home()
  local zone, dots = picked and picked.zone or view.map, picked and picked.spots or view.dots
  local map = mapped and zone ~= nil and dots ~= nil
  local words = view.text or ""

  part.icon:SetTexture(Book.Icon(one))
  part.name:SetText(Book.Title(one))
  part.sub:SetText(BN.Tongue(view.sub or "") .. (view.about and view.about ~= "" and ", " .. view.about or ""))
  part.face.item = Dress({}, one.kind ~= "affix" and one or nil)
  part.text:SetHeight(0)
  part.text:SetText(words)

  -- as many words as there's room for, the whole text is in the tooltip of its rows
  local high = words ~= "" and math.max(12, math.min(TEXT, math.ceil(part.text:GetHeight() or 12))) or 0

  part.text:SetHeight(math.max(1, high))

  local upper = 68 + (high > 0 and high + 6 or 0)
  local rows = math.floor((330 - upper - 6) / HIGH)

  part.box:ClearAllPoints()
  part.box:SetPoint("TOPLEFT", AT, -upper)
  part.box:SetHeight(rows * HIGH + 6)
  part.rows:Rows(rows)
  part.rows:Set(view.rows, "", part.top)
  part.top = false
  UI.Show(part.box, not map)
  UI.Show(part.text, not map)
  UI.Show(board, map)

  if map then
    board:ClearAllPoints()
    board:SetPoint("TOPLEFT", AT + (RIGHT - WIDE * ZOOM) / 2, -92)
    DrawMap(zone, dots)
  end

  UI.Show(part.turn, zone ~= nil and dots ~= nil and dots[1] ~= nil)
  part.turn:Words(mapped and "List" or "Map")
  UI.Show(part.stage, view.stages and not map)
  UI.Show(part.homes, map and #(view.homes or {}) > 1)
  part.stage:Refresh()
  part.homes:Refresh()
  UI.Show(part.go, view.go)
  UI.Show(part.farm, view.farm ~= nil and BN.HasPage("farm"))
  part.farm:ClearAllPoints()
  part.farm:SetPoint("TOPLEFT", part.farm:GetParent(), "TOPLEFT", view.go and AT + 174 or AT, -334)
end

function page.refresh()
  if stale then
    found, count = Items()
    stale = false
    part.list:Set(found, filter == "here" and "Nobody lives here, or you're in a dungeon." or "Nothing has these words.", top)
    top = false
  else
    part.list:Set(found, "Nothing has these words.")
  end

  local one = Now()

  part.list.selected = nil

  for _, item in ipairs(one and found or {}) do
    if item.entry == one then
      part.list.selected = item
      break
    end
  end

  part.list:Set(found, part.list.empty:GetText())
  part.kind:Refresh()
  UI.Show(part.filter, kind)
  part.filter:Refresh()
  part.back:Usable(trail[here - 1] ~= nil)
  part.ahead:Usable(trail[here + 1] ~= nil)
  UI.Show(part.hint, not one)
  UI.Show(part.face, one)

  if one then
    Entry(one)
  else
    for _, name in ipairs({ "box", "text", "turn", "stage", "homes", "go", "farm" }) do
      part[name]:Hide()
    end

    board:Hide()
  end

  BN.HeadLine(count > #found and BN.Speak("The first %d of %s", #found, BN.Number(count)) or count > 0 and BN.Speak("%s found", BN.Tongue(BN.Plural(count, "thing"))) or "")
end

-- more: "item:49623" opens that entry, and everything else is looked for
function page.show(more)
  local which, key = match(tostring(more or ""), "^(%a+):(.+)$")
  local entry = which and Book.Entry(which, key)

  if entry then
    Open(entry)
  elseif more and more ~= "" then
    text, kind, filter = tostring(more), nil, "all"
    part.search:Write(text)
    Search()

    local list = Book.Find(nil, text)

    -- with only one there's nothing to pick
    if list[1] and (not list[2] or list[1].low == string.lower(strtrim(text))) then
      Open(list[1])
    end
  end

  view = nil
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ right = page.frame and { page.frame, AT, 0, RIGHT, 360 } }, { __index = part })
end

BN.Page(page)

BN.Start(function()
  -- the lists are made one after the other while the page is open, and "the zone I'm in" goes along with you
  local zone

  BN.Every(0.3, function()
    if not BN.PageOpen("herdbook") then
      return
    end

    if Book.Warm() then
      BN.Changed()
    elseif filter == "here" and zone ~= BN.zone then
      zone = BN.zone
      Search()
      BN.Changed()
    end
  end)
end)
