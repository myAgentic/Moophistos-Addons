-- The page Moo's Herdbook: at the left a search and what it finds, at the right the entry that you've picked. Everything in an entry that has one of its own leads there with a click, and the two arrows go back and
-- forth like in a browser. Creatures, zones, materials and doors have a map, too. What an entry says is in Herdbook.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Book = BN.UI, BN.Herdbook
local format, match = string.format, string.match

local LEFT, AT, RIGHT = 226, 236, 416   -- the left side, where the right one begins, and how wide that is
local ROWS, HIGH = 14, 22
local LINES = 13                        -- the rows of an entry
local TOP, LOW = 54, 370                -- where both lists may begin, and where both end
local FOOT = 346                        -- where the buttons below an entry are
local TEXT = 64                         -- so high may the words above them get
local SEEN = 5                          -- so many of the last entries stand below the kinds
local WIDE, TALL = 1002, 668            -- what one sees of the game's map of a zone, in its own units. It's four by three pictures of 256.
local ZOOM = 0.4
local SIDE = (RIGHT - WIDE * ZOOM) / 2    -- the dark ground left and right of it
local DOTS = 260                        -- so many points on a map at the most
local TRAIL = 40                        -- so many entries back

local page = { name = "herdbook", title = "Moo's Herdbook", plain = "Ebonhold's database", moo = 23, hat = "HatTomes", tip =
  "Look anything up: Echoes, affixes, items, bosses and their loot, dungeons, zones, creatures, herbs and ore. Each has a page, the pages lead to each other, and Moophisto leads you to the place." }

local text, kind, filter = "", nil, "all"
local trail, here = {}, 0               -- the entries that you've been at, and which one of them shows
local torment                           -- nil: the one that you play on
local home                              -- the zone that the map shows, when there are several
local seen = {}                         -- the last entries, the newest one first
local mapped = false                    -- the map instead of the list
local listed                            -- the entry whose list you want, though its map would say more
local led                               -- the entry that Moophisto leads to
local part, view = {}, nil
local longer, ends = 0, nil             -- how much longer the window is, and whether the right list ends above buttons
local found, count = {}, 0
local stale = true                      -- the list at the left has to be made again
local nothing = ""                      -- what it says when it's empty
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

  -- One that's in there already stays where it is, so that nothing jumps away under the mouse.
  local known = false

  for _, one in ipairs(seen) do
    known = known or one == entry
  end

  if not known then
    table.insert(seen, 1, entry)
    seen[SEEN + 1] = nil

    -- they stand in the list only as long as nothing is looked for
    stale = stale or not kind and strtrim(text) == ""
  end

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

local function Pick(value, sort)
  kind, filter = value ~= "all" and value or nil, sort or "all"
  Search()
end

-- with nothing typed, and everything of this kind and sort
local function Browse(value, sort)
  text = ""
  part.search:Write("")
  Pick(value, sort)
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

    if seen[1] then
      list[#list + 1] = { head = "Seen last" }
    end

    for _, entry in ipairs(seen) do
      list[#list + 1] = { entry = entry }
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

-- One or two zones and nothing else: then the map says more than the list does.
local function Small(one)
  return (one.kind == "creature" or one.kind == "thing") and view.homes and #view.homes <= 2 and #view.rows <= 1 + #view.homes
end

local function Mapped()
  local one = Now()

  return mapped or one and view and one ~= listed and Small(one) or false
end

local function Leading()
  return led ~= nil and led == Now() and BN.Lead.On() and BN.Mode() == "lead"
end

-- What the right side says before you've picked anything. It's made like an entry: a few ways into the lists.
local function Welcome()
  local rows = {}
  local _, class = UnitClass("player")
  local zone = BN.zone and Book.Ready("zone") and Book.Entry("zone", BN.zone.id)

  local function Way(words, value, sort)
    if Book.Ready(value) then
      for _, one in ipairs(Book.KINDS) do
        if one[1] == value then
          rows[#rows + 1] = { name = words, icon = one[4], run = function() Browse(value, sort) end }
        end
      end
    end
  end

  if zone then
    rows[1] = { head = "Where you are" }
    rows[2] = { to = zone }
    Way("Who lives here", "creature", "here")
  end

  rows[#rows + 1] = { head = "For your class" }
  Way("Echoes of your class", "echo", class)
  Way("Affixes of your class", "affix", class)
  rows[#rows + 1] = { head = "Worth a look" }
  Way("Rare creatures", "creature", "rare")
  Way("Raids", "place", "raids")
  Way("Recipes", "item", 9)

  return rows
end

-- the map

local board

local function MakeMap(frame)
  -- It's a picture of the game, so it stays dark in both looks, and the points on it stay golden.
  board = MooSkin.Night(CreateFrame("Frame", nil, frame))
  board:SetPoint("TOPLEFT", AT, -68)
  board:SetWidth(RIGHT)
  board:SetHeight(TALL * ZOOM)
  MooSkin.Fill(board:CreateTexture(nil, "BACKGROUND"), "sunk"):SetAllPoints()
  UI.Edge(board, 0.45)
  board.tiles, board.dots, board.rims, board.names = {}, {}, {}, {}

  for index = 1, 12 do
    local tile = board:CreateTexture(nil, "BORDER")
    local x, y = (index - 1) % 4 * 256, math.floor((index - 1) / 4) * 256
    -- the last column and the last row reach out of the map, so they're cut
    local wide, high = math.min(256, WIDE - x), math.min(256, TALL - y)

    tile:SetPoint("TOPLEFT", SIDE + x * ZOOM, -y * ZOOM)
    tile:SetWidth(wide * ZOOM)
    tile:SetHeight(high * ZOOM)
    tile:SetTexCoord(0, wide / 256, 0, high / 256)
    board.tiles[index] = tile
  end

  -- white between the golden points
  board.you = MooSkin.Fill(UI.Art(board, "Way", 0, 0, 12, 12, "OVERLAY"), "ink")
end

-- The names at the doors. Several doors can be next to each other, so a name goes up until it has a line of its own, and that always ends inside of the map.
local function DrawNames(zone, spots)
  local used, taken = 0, {}

  for _, spot in ipairs(spots) do
    local x, y = BN.Percent(zone, spot.x, spot.y)

    if spot.name and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
      used = used + 1

      local line = board.names[used] or UI.Line(board, "GameFontHighlightSmall", 0, 0, 150)
      local left = x > 60
      local px, py = SIDE + x / 100 * WIDE * ZOOM, math.min(TALL * ZOOM - 16, math.max(2, y / 100 * TALL * ZOOM - 6))
      local way, moved = py > TALL * ZOOM / 3 and -12 or 12, true

      while moved do
        moved = false

        for _, other in ipairs(taken) do
          if math.abs(other[1] - px) < 130 and math.abs(other[2] - py) < 12 then
            py, moved = other[2] + way, true
          end
        end
      end

      board.names[used] = line
      taken[used] = { px, py }
      MooSkin.Ink(line, "ink")
      line:SetJustifyH(left and "RIGHT" or "LEFT")
      line:ClearAllPoints()
      line:SetPoint(left and "TOPRIGHT" or "TOPLEFT", board, "TOPLEFT", px + (left and -9 or 9), -py)
      line:SetText(spot.name)
      line:Show()
    end
  end

  for index = used + 1, #board.names do
    board.names[index]:Hide()
  end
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
      board.dots[used] = board.dots[used] or UI.Art(board, "Dot", 0, 0, 8, 8, "OVERLAY")
      board.rims[used] = board.rims[used] or UI.Art(board, "Dot", 0, 0, 8, 8, "ARTWORK")

      local dot, rim = board.dots[used], board.rims[used]
      local size = #spots <= 3 and 12 or math.min(11, 6 + (spot.count or 1) / 3)

      dot:SetWidth(size)
      dot:SetHeight(size)
      dot:ClearAllPoints()
      dot:SetPoint("CENTER", board, "TOPLEFT", SIDE + x / 100 * WIDE * ZOOM, -y / 100 * TALL * ZOOM)
      MooSkin.Fill(dot, "gold")
      dot:Show()
      -- a dark one behind it, or it gets lost on sand and snow
      rim:SetWidth(size + 3)
      rim:SetHeight(size + 3)
      rim:ClearAllPoints()
      rim:SetPoint("CENTER", dot)
      MooSkin.Fill(rim, "ongold", 0.8)
      rim:Show()
    end
  end

  for index = used + 1, #board.dots do
    board.dots[index]:Hide()
    board.rims[index]:Hide()
  end

  DrawNames(zone, spots)

  local x, y, _, map = BN.Here()
  local mine = x and map == zone.map and BN.zone == zone

  UI.Show(board.you, mine)

  if mine then
    local px, py = BN.Percent(zone, x, y)

    board.you:ClearAllPoints()
    board.you:SetPoint("CENTER", board, "TOPLEFT", SIDE + px / 100 * WIDE * ZOOM, -py / 100 * TALL * ZOOM)
  end
end

-- a row that only says what comes below it: soft words, and neither a line under it nor a shape at the mouse
local function Heading(row, words)
  UI.Show(row.head, words)
  row.head:SetText(words or "")
  UI.Show(row.lit, not words)

  if words then
    row.hair:Hide()
  end
end

function page.build(frame)
  part.search = UI.Input(frame, 0, 0, LEFT, 40, "What do you look for?", function(value)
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
  part.search:SetHeight(22)
  part.search:SetTextInsets(24, 24, 0, 0)
  part.search.hint:ClearAllPoints()
  part.search.hint:SetPoint("TOPLEFT", 25, -6)
  part.search.hint:SetWidth(LEFT - 50)
  MooSkin.Fill(UI.Art(part.search, "Lens", 7, -5, 12, 12, "OVERLAY"), "faint")
  part.clear = UI.Button(part.search, "x", LEFT - 21, -2, 18, function()
    text = ""
    part.search:Write("")
    Search()
  end, "quiet", 18)
  UI.Tip(part.clear, "Clear")
  part.kind = UI.Drop(frame, 0, -27, 110, Kinds, function() return kind or "all" end, Pick, 22)
  UI.Tip(part.kind, "What you look for", "One kind of things, or everything at once.")
  part.filter = UI.Drop(frame, 114, -27, LEFT - 114, function() return Book.Filters(kind) or {} end, function() return filter end, function(value)
    filter = value
    Search()
  end, 22)
  UI.Tip(part.filter, "Only some of them", "For a class, a continent, a kind of item or of creature.")

  local box = UI.Box(frame, 0, -TOP, LEFT, LOW - TOP)

  part.list = UI.List(box, 1, -4, LEFT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 8, -3, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 31, -5, LEFT - 110)
    row.side = UI.Line(row, "GameFontHighlightSmall", LEFT - 78, -5, 60, "RIGHT")
    row.head = UI.Line(row, "GameFontHighlightSmall", 8, -7, LEFT - 30)
    MooSkin.Ink(row.side, "soft")
    MooSkin.Ink(row.head, "soft")
  end, function(row, item)
    local one, entry = item.door, item.entry

    UI.Show(row.icon, not item.head)
    Heading(row, item.head)

    if item.head then
      row.name:SetText("")
      row.side:SetText("")
    elseif one then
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
      row.side:SetText(kind and entry.side or Book.What(entry) or "")
    end
  end, function(item)
    if item.door then
      Pick(item.door[1])
    elseif item.entry then
      Open(item.entry)
    end
  end)

  -- the right side
  part.back = UI.Button(frame, "<", AT, 0, 24, function() Step(-1) end, "quiet", 22)
  UI.Tip(part.back, "The page before", function() return trail[here - 1] and trail[here - 1].name or "Nothing there." end)
  part.ahead = UI.Button(frame, ">", AT + 28, 0, 24, function() Step(1) end, "quiet", 22)
  UI.Tip(part.ahead, "The page after", function() return trail[here + 1] and trail[here + 1].name or "Nothing there." end)

  part.stage = UI.Drop(frame, AT + RIGHT - 128, 0, 128, Stages, Stage, function(value)
    torment, view = value, nil
  end, 22)
  UI.Tip(part.stage, "On which Torment", "What drops and how often is different on each Torment. It begins with yours.")
  part.homes = UI.Drop(frame, AT + RIGHT - 168, 0, 168, Homes, HomeIndex, function(value) home = value end, 22)
  UI.Tip(part.homes, "Which zone", "The zones that have it, the best one first.")
  part.turn = UI.Choice(frame, AT + 64, 0, { { false, "List", 64, "What's in there, and where it leads." }, { true, "Map", 64, "Where it is." } }, Mapped,
    function(value) mapped, listed = value, not value and Now() or nil end, 22)

  part.face = CreateFrame("Button", nil, frame)
  part.face:SetPoint("TOPLEFT", AT, -29)
  part.face:SetWidth(RIGHT)
  part.face:SetHeight(34)
  UI.Mouse(part.face, function() end)
  part.icon = UI.Icon(part.face, 0, 0, 32, "ARTWORK")
  part.moo = UI.Moo(part.face, page.moo, 0, 0, 32)
  part.name = UI.Line(part.face, "GameFontNormalLarge", 42, 0, RIGHT - 44)
  part.sub = UI.Line(part.face, "GameFontHighlightSmall", 42, -20, RIGHT - 44)
  MooSkin.Ink(part.sub, "soft")
  part.text = UI.Label(frame, "GameFontHighlightSmall", AT, -69, RIGHT)
  part.text.airy = true

  part.box = UI.Box(frame, AT, -70, RIGHT, LINES * HIGH + 8)
  part.rows = UI.List(part.box, 1, -4, RIGHT - 2, LINES, HIGH, function(row)
    row.icon = UI.Icon(row, 8, -3, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 31, -5, 200)
    row.head = UI.Line(row, "GameFontHighlightSmall", 8, -7, RIGHT - 30)
    row.words = UI.Line(row, "GameFontHighlightSmall", 8, -5, RIGHT - 30)
    row.side = UI.Line(row, "GameFontHighlightSmall", RIGHT - 166, -5, 132, "RIGHT")
    row.leads = UI.Art(row, "Chevron", RIGHT - 26, -7, 8, 8, "ARTWORK")
    MooSkin.Ink(row.head, "soft")
    MooSkin.Ink(row.side, "soft")
    MooSkin.Fill(row.leads, "faint")
  end, function(row, item)
    local entry = item.to

    if not item.dressed then
      item.dressed = true
      Dress(item, entry)

      if item.words and not item.spell then
        item.tipTitle, item.tip = item.name or "", item.full or item.words
      end
    end

    local icon = item.icon or entry and Book.Icon(entry)
    local from = item.deep and 47 or icon and 31 or 8
    -- a short name and its words next to it: ranks and qualities
    local both = item.name and item.words
    -- where those words begin: a rank is short, and a quality needs more room
    local after = both and (#item.name <= 3 and 34 or 72)
    local wide = both and after - 10 or RIGHT - from - (item.side and 110 or 36)

    UI.Show(row.icon, icon)
    UI.Show(row.leads, entry or item.stone or item.go or item.run)
    Heading(row, item.head)
    UI.Show(row.name, not item.head and (item.name or entry))
    UI.Show(row.words, item.words)
    UI.Show(row.side, item.side)

    if icon then
      row.icon:SetTexture(icon)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("TOPLEFT", from - 23, -3)
    end

    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", from, -5)
    row.name:SetWidth(wide)
    row.name:SetText(item.name or entry and Book.Title(entry) or "")
    row.words:ClearAllPoints()
    row.words:SetPoint("TOPLEFT", after or 8, -5)
    row.words:SetWidth(RIGHT - (after or 8) - 22)
    row.words:SetText(item.words or "")
    row.side:SetText(item.side or "")
  end, function(item)
    if item.to then
      Open(item.to)
    elseif item.run then
      item.run()
    elseif item.stone then
      BN.Go(item.stone)
    elseif item.go then
      BN.Lead.Begin(item.go, item.go.title)
      BN.CloseWindow()
    end
  end)
  part.stage:SetFrameLevel(part.box:GetFrameLevel() + 12)
  MakeMap(frame)

  part.go = UI.Button(frame, "Lead me there", AT, -FOOT, 168, function()
    if Leading() then
      led = nil
      BN.SetMode(nil)
      BN.Changed()
    elseif view and view.go then
      led = Now()
      BN.Lead.Begin(view.go, view.go.title)
      BN.CloseWindow()
    end
  end, "main", 24)
  UI.Tip(part.go, function() return Leading() and "Stop" or "Lead me there" end, function()
    if Leading() then
      return "Moophisto stops leading you."
    end

    local stone = view and view.go and BN.StoneWords(view.go)

    return "Moophisto shows you the way." .. (stone and "\n\n" .. BN.Tongue(stone) or "")
  end)
  part.farm = UI.Button(frame, "In Moo's Farm", AT + 176, -FOOT, 120, function() BN.OpenPage("farm", view.farm) end, "plain", 24)
  UI.Tip(part.farm, "In Moo's Farm", "All of its places with the way there, one after the other, and how many you have.")
end

-- the words above the rows, and the rows from there down to the buttons, or to where the left list ends. Returns whether all of the words had room.
local function Fill(words, rows, buttons)
  part.text:SetHeight(0)
  part.text.high = nil                  -- no height yet, so the words keep their size
  part.text:SetText(words)

  local all = words ~= "" and math.max(12, math.ceil(part.text:GetHeight() or 12) + 2) or 0
  local high = math.min(TEXT, all)
  local upper = 68 + (high > 0 and high + 6 or 0)
  local room = (buttons and FOOT - 8 or LOW) - upper

  part.text:SetHeight(math.max(1, high))

  -- too many for that place: now they know how high it is, and get smaller
  if all > TEXT then
    part.text:SetText(words)
  end

  part.box:ClearAllPoints()
  part.box:SetPoint("TOPLEFT", AT, -upper)
  part.box:SetHeight(room)
  part.rows:Rows(math.floor((room - 6) / HIGH))
  part.rows:Set(rows, "", part.top)
  part.top = false

  -- In a longer window the buttons hang below the list, so they have to be placed again when that ends somewhere else.
  if ends ~= (buttons and true or false) then
    ends = buttons and true or false

    if longer > 0 then
      MooLong.Set(page.frame, longer)
    end
  end

  return all <= TEXT
end

local function Entry(one)
  view = view or Book.View(one, Stage())

  local picked = Home()
  local zone, dots = picked and picked.zone or view.map, picked and picked.spots or view.dots
  local map = Mapped() and zone ~= nil and dots ~= nil
  local words = view.text or ""

  local farm = view.farm ~= nil and BN.HasPage("farm")
  local about = BN.Tongue(view.sub or "") .. (view.about and view.about ~= "" and ", " .. view.about or "")

  -- over a map it says what's on it: for a zone what the points are, and for everything else which zone that is
  if map and one.kind == "zone" then
    about = words
  elseif map and #(view.homes or {}) < 2 then
    about = about .. ", " .. zone.name
  end

  part.icon:SetTexture(Book.Icon(one))
  part.name:SetText(Book.Title(one))
  part.sub:SetText(about)

  -- the whole text is in the tooltip when there was no room for it
  local fits = Fill(words, view.rows, view.go or farm)

  part.face.item = Dress({}, (one.kind ~= "affix" or not fits) and one or nil)
  UI.Show(part.box, not map)
  UI.Show(part.text, not map)
  UI.Show(board, map)

  if map then
    DrawMap(zone, dots)
  end

  part.turn:Show(zone ~= nil and dots ~= nil and dots[1] ~= nil)
  part.turn:Refresh()
  UI.Show(part.stage, view.stages and not map)
  UI.Show(part.homes, map and #(view.homes or {}) > 1)

  -- It drops on another Torment only: the choice stands right beside that sentence, as long as the list doesn't scroll.
  local other = view.rows[1] and view.rows[1].head == "Not on this Torment, but on another one" and #view.rows <= 10

  part.stage:ClearAllPoints()
  part.stage:SetPoint("TOPRIGHT", other and part.box or part.stage:GetParent(), other and "TOPRIGHT" or "TOPLEFT", other and -10 or AT + RIGHT, other and -4 or 0)
  part.stage:Refresh()
  part.homes:Refresh()
  UI.Show(part.go, view.go)
  -- what you've looked for isn't this one, so it's no longer what you want next
  UI.Go(part.go, Leading(), #found > 0)
  UI.Show(part.farm, farm)
  part.farm:ClearAllPoints()
  part.farm:SetPoint("TOPLEFT", part.farm:GetParent(), "TOPLEFT", view.go and AT + 176 or AT, -FOOT)
end

function page.refresh()
  if stale then
    found, count = Items()
    stale = false
    nothing = filter == "here" and "Nobody lives here, or you're in a dungeon." or kind and "Nothing has these words. Pick \"Everything\" above to look everywhere." or "Nothing found. Try other words."
    part.list:Set(found, nothing, top)
    top = false
  end

  local one = Now()

  part.list.selected = nil

  for _, item in ipairs(one and found or {}) do
    if item.entry == one then
      part.list.selected = item
      break
    end
  end

  part.list:Set(found, nothing)
  UI.Show(part.clear, text ~= "")
  part.kind:Refresh()
  part.kind:Wide(kind and 110 or LEFT)
  UI.Show(part.filter, kind)
  part.filter:Refresh()
  part.back:Usable(trail[here - 1] ~= nil)
  part.ahead:Usable(trail[here + 1] ~= nil)
  UI.Show(part.icon, one)
  UI.Show(part.moo, not one)

  if one then
    Entry(one)
  else
    for _, name in ipairs({ "turn", "stage", "homes", "go", "farm" }) do
      part[name][name == "turn" and "Show" or "Hide"](part[name], false)
    end

    board:Hide()
    part.face.item = nil
    part.name:SetText("Look anything up")
    part.sub:SetText("Type a name at the left, or start with one of these.")
    Fill("Bosses lead to their loot, items to who has them, zones to who lives there.", Welcome(), false)
    part.box:Show()
    part.text:Show()
  end

  BN.HeadLine(count > #found and BN.Speak("The first %d of %s", #found, BN.Number(count)) or count > 0 and BN.Speak("%s found", BN.Tongue(BN.Plural(count, "thing"))) or "")
end

function page.long(extra)
  longer = extra or 0

  return MooLong.Set(page.frame, longer)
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
