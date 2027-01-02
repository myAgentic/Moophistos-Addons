-- The page Moo's Map: at the left the search, the list of what's on the map and a card for the place that you've picked, at the right the map itself. The wheel makes it bigger right where the mouse is, and one can pull
-- it around. What's on it comes from Atlas.lua. Nothing of this runs while the window is closed, and everything that's many is put together a bit at a time, so that no picture of the game has to wait for it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Atlas = BN.UI, BN.Atlas
local ceil, floor, max, min, sqrt = math.ceil, math.floor, math.max, math.min, math.sqrt
local format = string.format

local WIDE, HIGH = 1002, 668            -- the game's pictures, in their own dots
local RAIL, GAP = 196, 10               -- how wide the left side is
local MAPW = 708                        -- and the map
local MAPH = MAPW / 1.5
local HEAD = 28                         -- what's above it
local ROW = 20                          -- a line of the list
local DEEP = HEAD + MAPH                -- all of it
local MOST = 6                          -- so much bigger at most
local STEP = 1.25                       -- with each turn of the wheel
local SHEETS = 24                       -- so many frames the signs lie on, see Sign
local AHEAD = 260                       -- how much is done in one picture while it's put together
local CLOSE = 12                        -- so close to the middle of a sign the mouse is on it
local TWICE = 0.35                      -- seconds between two clicks
local AGAIN = 5                         -- seconds until what's on it is looked up again: portals and herbs change
local NAMES = 1.9                       -- from here on waystones and doors have their names beside them
local LINE = { { 7, 0.1, 0.045, 0.02, 0.8 }, { 3.5, 1, 0.78, 0.3, 1 } }        -- the way: a dark line below a golden one
local PARTS = 60                        -- so many pieces of the way at most
local TOUCH = 0.72                      -- signs closer than this part of their size are in each other's way
local ASIDE = 12                        -- so far at most one moves aside for another
local DIM, PALE = 0.4, 0.5              -- how strong everything else is while a way is shown, and while something is picked
local TABS, TOPS = 22, 20               -- what the left side shows, and the line above the list, with All and None
-- what lies on top of what. Your own pins are never covered.
local RANK = { pins = 11, bosses = 10, contracts = 10, doors = 9, stones = 8, quests = 7, portals = 6, gifts = 5, boards = 4, rares = 3, healers = 2, nodes = 1 }
-- a single one of each kind, for the card
local ONE = { stones = "Waystone", contracts = "Contract", quests = "Quest", portals = "Demonic Portal", boards = "Call board", rares = "Rare creature", healers = "Spirit Healer", pins = "My pin", bosses = "Boss" }
local GROUND = { 0.045, 0.05, 0.062 }
local DARK = { 0.055, 0.06, 0.078 }

local page = { name = "atlas", title = "Moo's Map", plain = "the world, and what's where", moo = 1, hat = "HatRoutes", big = { RAIL + GAP + MAPW + 28, DEEP + 58 },
  tip = "A world map with waystones, contracts, portals, herbs and your own pins on it, a search for all of them, and folders for your bookmarks." }

local part = {}
local view, level                       -- the map that's shown, and its floor or 0
local zoom, offX, offY = 1, 0, 0        -- how big it is, and how far it's pulled
local seen                              -- what the game says about this zone, see Atlas.Read
local pins, count = {}, {}              -- what's on it, and how many of each
local picked, over                      -- the pin that you've picked, and the one that the mouse is on
local wanted                            -- a place that gets picked as soon as the pins are there
local words, found = "", nil            -- the search
local job, due, drawn = nil, false, nil -- what's being put together
local finding
local since, spent = 0, 0
local ahead = AHEAD                     -- with fewer pictures a second it's more in each, or the signs would take too long
local laidAt                            -- for which zoom the pins lie where they do
local bunches, bunchsigns = {}, {}      -- three or more signs in one place are one with their number, and what those look like
local leads = false                     -- is a way shown on this map?
local way = {}                          -- where the way goes: { from, x, y, points }

-- its pieces
local hole, board, ground, over_, layer, hit
local tiles, extras, fogs, signs, lines, mates = {}, {}, {}, {}, {}, {}

local function Pause(cost)
  spent = spent + cost

  if spent >= ahead then
    spent = 0
    coroutine.yield()
  end
end

-- From a place on the picture, 0 to 1, to dots from the board's upper left corner, and back from the mouse
local function Dots(px, py)
  return px * MAPW * zoom, -py * MAPH * zoom
end

local function Mouse()
  local x, y = GetCursorPosition()
  local scale = hole:GetEffectiveScale()
  local left, top = hole:GetLeft(), hole:GetTop()

  if not left then
    return -1, -1, 0, 0
  end

  x, y = x / scale - left, top - y / scale

  return (x - offX) / (MAPW * zoom), (y - offY) / (MAPH * zoom), x, y
end

-- it can't be pulled out of its frame
local function Seat()
  offX = max(MAPW - MAPW * zoom, min(0, offX))
  offY = max(MAPH - MAPH * zoom, min(0, offY))
  board:ClearAllPoints()
  board:SetPoint("TOPLEFT", hole, "TOPLEFT", offX, -offY)
end

-- The pictures

local function Piece(pool, index, frame, where)
  local piece = pool[index]

  if not piece then
    piece = frame:CreateTexture(nil, where)
    pool[index] = piece
  end

  piece:Show()

  return piece
end

local function HideFrom(pool, index)
  for at = index, #pool do
    pool[at]:Hide()
  end
end

local function Tiles()
  local name = Atlas.File(view, level)

  for row = 0, 2 do
    for column = 0, 3 do
      local number = row * 4 + column + 1
      local tile = Piece(tiles, number, ground, "BACKGROUND")
      local wide, high = min(256, WIDE - column * 256), min(256, HIGH - row * 256)

      tile:SetTexture(name .. number)
      tile:SetTexCoord(0, wide / 256, 0, high / 256)
      tile:SetWidth(wide)
      tile:SetHeight(high)
      tile:SetPoint("TOPLEFT", column * 256, -row * 256)
    end
  end
end

-- what lies on a zone's picture: the parts that you've discovered, and in gray those that you haven't
local function Extras(pool, list, where, gray)
  local used = 0

  for _, one in ipairs(list or {}) do
    local across = ceil(one[2] / 256)

    for row = 0, ceil(one[3] / 256) - 1 do
      for column = 0, across - 1 do
        used = used + 1

        local piece = Piece(pool, used, ground, where)
        local wide, high = min(256, one[2] - column * 256), min(256, one[3] - row * 256)
        local fullW, fullH = 16, 16     -- their pictures are as big as the next power of two

        while fullW < wide do fullW = fullW * 2 end
        while fullH < high do fullH = fullH * 2 end

        piece:SetTexture(one[1] .. (row * across + column + 1))
        piece:SetTexCoord(0, wide / fullW, 0, high / fullH)
        piece:SetWidth(wide)
        piece:SetHeight(high)
        piece:SetPoint("TOPLEFT", one[4] + column * 256, -one[5] - row * 256)

        if gray then
          piece:SetVertexColor(0.5, 0.52, 0.58)
        end
      end
    end
  end

  HideFrom(pool, used + 1)
end

-- The signs

local function Cell(art, place)
  local column, row = (place - 1) % 4, floor((place - 1) / 4)

  art:SetTexCoord(column / 4, (column + 1) / 4, row / 4, (row + 1) / 4)
end

-- The signs lie on sheets, one above the other: two for each kind. On a single one the white of the lower sign would shine through the one on top of it.
local sheets, used = {}, {}

local function Sign(which)
  local sheet = sheets[which]

  if not sheet then
    sheet = CreateFrame("Frame", nil, layer)
    sheet:SetAllPoints(layer)
    sheet:SetFrameLevel(layer:GetFrameLevel() + which)
    sheet.signs = {}
    sheets[which] = sheet
  end

  used[which] = (used[which] or 0) + 1

  local sign = sheet.signs[used[which]]

  if not sign then
    sign = { on = sheet, back = sheet:CreateTexture(nil, "BORDER"), rim = sheet:CreateTexture(nil, "ARTWORK"), art = sheet:CreateTexture(nil, "OVERLAY") }
    sign.back:SetTexture(BN.ART .. "Dot")
    sign.rim:SetTexture(BN.ART .. "Ring")
    sign.art:SetTexture(BN.ART .. "Places")
    sheet.signs[used[which]] = sign
  end

  return sign
end

local function Words(sign, pin)
  local on = pin and not pin.small and (pin.layer == "stones" or pin.layer == "doors" or pin.layer == "pins") and zoom >= NAMES or pin and pin.number

  if on and not sign.name then
    sign.name = BN.Reads(MooSize.Text(sign.on, "GameFontHighlightSmall"))
    sign.name:SetPoint("TOP", sign.back, "BOTTOM", 0, -1)
    sign.name:SetShadowColor(0, 0, 0, 1)
    sign.name:SetShadowOffset(1, -1)
  end

  if sign.name then
    if on then
      BN.Verbatim(sign.name, pin.number and tostring(pin.number) or pin.short or pin.name)
      sign.name:SetTextColor(0.95, 0.93, 0.88)
    end

    UI.Show(sign.name, on)
  end
end

local function Size(pin)
  return pin.small and 8 or pin.layer == "nodes" and 18 or view.kind == "land" and not pin.number and 16 or 22
end

-- A small one has the shape of its kind, because not everybody can tell the colors apart. The signs are used again and again, so it's only changed when it's another one.
local function Shape(sign, mark)
  if sign.mark == mark then
    return
  end

  sign.mark = mark
  sign.back:SetTexture(BN.ART .. (mark and "Marks" or "Dot"))
  sign.rim:SetTexture(BN.ART .. (mark and "Marks" or "Ring"))

  if mark then
    sign.back:SetTexCoord((mark - 1) / 4, mark / 4, 0, 0.5)
    sign.rim:SetTexCoord((mark - 1) / 4, mark / 4, 0.5, 1)
  else
    sign.back:SetTexCoord(0, 1, 0, 1)
    sign.rim:SetTexCoord(0, 1, 0, 1)
  end
end

local function Look(sign, pin)
  local size, tint = Size(pin), pin.faded and { 0.56, 0.58, 0.62 } or pin.tint
  local lit = pin == picked or pin == over

  size = lit and size * 1.25 or size
  Shape(sign, pin.small and (pin.mark or 1) or nil)
  sign.back:SetWidth(size)
  sign.back:SetHeight(size)
  sign.rim:SetWidth(size)
  sign.rim:SetHeight(size)
  sign.art:SetWidth(size * 0.62)
  sign.art:SetHeight(size * 0.62)

  if pin.small then
    sign.back:SetVertexColor(tint[1], tint[2], tint[3], pin.faded and 0.5 or 0.7)
  else
    sign.back:SetVertexColor(DARK[1], DARK[2], DARK[3], 0.94)
    sign.art:SetVertexColor(tint[1], tint[2], tint[3])
    Cell(sign.art, pin.sign)
  end

  if pin == picked then
    sign.rim:SetVertexColor(1, 1, 1)
  elseif pin.small then
    sign.rim:SetVertexColor(0, 0, 0, 0.6)
  else
    sign.rim:SetVertexColor(tint[1], tint[2], tint[3], pin.faded and 0.6 or 1)
  end

  UI.Show(sign.art, not pin.small)
end

local function Put(sign, pin)
  local x, y = Dots(pin.x, pin.y)

  sign.back:ClearAllPoints()
  sign.back:SetPoint("CENTER", layer, "TOPLEFT", x + (pin.dx or 0), y - (pin.dy or 0))
  sign.rim:SetPoint("CENTER", sign.back)
  sign.art:SetPoint("CENTER", sign.back)
end

local function Seen(sign, pin)
  local on = not pin.bunch

  UI.Show(sign.back, on)
  UI.Show(sign.rim, on)
  UI.Show(sign.art, on and not pin.small)

  if sign.name and not on then
    sign.name:Hide()
  end
end

-- Signs that lie on each other: three or more become one with their number, and two move apart. Only worked out when the signs or the zoom have changed.
local function Untangle()
  local wide, high = MAPW * zoom, MAPH * zoom
  local all, heaps = {}, {}

  for _, pin in ipairs(pins) do
    pin.dx, pin.dy, pin.bunch = nil, nil, nil

    if not pin.small then
      all[#all + 1] = pin
    end
  end

  table.sort(all, function(a, b)
    local one, other = RANK[a.layer] or 0, RANK[b.layer] or 0

    if one ~= other then
      return one > other
    elseif a.y ~= b.y then
      return a.y < b.y
    end

    return a.x < b.x
  end)

  bunches = {}

  for _, pin in ipairs(all) do
    -- your own pins, what's picked, and the sign with the contracts of a whole zone always stand for themselves
    if pin.layer ~= "pins" and pin ~= picked and not pin.number then
      local mine

      for _, heap in ipairs(heaps) do
        if not mine and ((heap.x - pin.x) * wide) ^ 2 + ((heap.y - pin.y) * high) ^ 2 < (TOUCH * Size(pin)) ^ 2 then
          mine = heap
        end
      end

      if not mine then
        mine = { x = pin.x, y = pin.y }
        heaps[#heaps + 1] = mine
      end

      mine[#mine + 1] = pin
    end
  end

  local stand = {}

  for _, heap in ipairs(heaps) do
    if #heap > 2 then
      local first, x, y = heap[1], 0, 0
      local bunch = { heap = heap, layer = first.layer, sign = first.sign, tint = first.tint, name = BN.Speak("%d places", #heap) }
      local names = {}

      for index, pin in ipairs(heap) do
        x, y, pin.bunch = x + pin.x, y + pin.y, bunch

        if index <= 8 then
          names[index] = pin.translate and BN.Tongue(pin.name) or pin.short or pin.name
        end
      end

      if #heap > 8 then
        names[#names + 1] = "..."
      end

      bunch.x, bunch.y, bunch.line = x / #heap, y / #heap, table.concat(names, "\n")
      bunches[#bunches + 1] = bunch
      stand[#stand + 1] = bunch
    end
  end

  for _, pin in ipairs(all) do
    if not pin.bunch then
      stand[#stand + 1] = pin
    end
  end

  -- whoever comes later gives way, but never so far that it isn't clear any more where it belongs
  for _ = 1, 3 do
    for index = 2, #stand do
      local pin = stand[index]

      for before = 1, index - 1 do
        local other = stand[before]
        local dx = (pin.x - other.x) * wide + (pin.dx or 0) - (other.dx or 0)
        local dy = (pin.y - other.y) * high + (pin.dy or 0) - (other.dy or 0)
        local room = (Size(pin) + Size(other)) / 2
        local away = dx * dx + dy * dy

        if away < room * room then
          away = sqrt(away)

          if away < 0.5 then
            dx, dy, away = 1, 0, 1
          end

          local push = room - away
          local toX, toY = (pin.dx or 0) + dx / away * push, (pin.dy or 0) + dy / away * push
          local far = sqrt(toX * toX + toY * toY)

          if far > ASIDE then
            toX, toY = toX / far * ASIDE, toY / far * ASIDE
          end

          pin.dx, pin.dy = toX, toY
        end
      end
    end
  end
end

local function Bunches()
  for index, bunch in ipairs(bunches) do
    local sign = bunchsigns[index]

    if not sign then
      sign = { on = part.bunch, back = part.bunch:CreateTexture(nil, "BORDER"), rim = part.bunch:CreateTexture(nil, "ARTWORK"), number = BN.Reads(MooSize.Text(part.bunch, "GameFontHighlightSmall")) }
      sign.back:SetTexture(BN.ART .. "Dot")
      sign.rim:SetTexture(BN.ART .. "Ring")
      sign.back:SetVertexColor(DARK[1], DARK[2], DARK[3], 0.94)
      sign.rim:SetPoint("CENTER", sign.back)
      sign.number:SetPoint("CENTER", sign.back, 0.5, 0)
      bunchsigns[index] = sign
    end

    local lit = bunch == picked or bunch == over
    local size = Size(bunch) * (lit and 1.25 or 1)
    local x, y = Dots(bunch.x, bunch.y)

    sign.pin = bunch
    sign.back:ClearAllPoints()
    sign.back:SetPoint("CENTER", layer, "TOPLEFT", x + (bunch.dx or 0), y - (bunch.dy or 0))

    for _, piece in ipairs({ sign.back, sign.rim }) do
      piece:SetWidth(size)
      piece:SetHeight(size)
      piece:Show()
    end

    if lit then
      sign.rim:SetVertexColor(1, 1, 1)
    else
      sign.rim:SetVertexColor(0.85, 0.87, 0.92)
    end

    BN.Verbatim(sign.number, tostring(#bunch.heap))
    sign.number:SetTextColor(1, 1, 1)
    sign.number:Show()
  end

  for index = #bunches + 1, #bunchsigns do
    local sign = bunchsigns[index]

    sign.pin = nil
    sign.back:Hide()
    sign.rim:Hide()
    sign.number:Hide()
  end
end

-- While a way is shown or something is picked everything else is pale
local function Dim()
  local strong = leads and DIM or picked and PALE or 1

  for _, sheet in pairs(sheets) do
    sheet:SetAlpha(strong)
  end

  part.bunch:SetAlpha(picked and picked.heap and not leads and 1 or strong)
end

-- What's picked has a second sign on top of everything, so that it's never covered and never pale
local function Crown()
  local on = picked and not picked.heap

  if on then
    part.crown.back:ClearAllPoints()
    Put(part.crown, picked)
    Look(part.crown, picked)
  end

  UI.Show(part.crown.back, on)
  UI.Show(part.crown.rim, on)
  UI.Show(part.crown.art, on and not picked.small)
  Dim()
end

-- where they lie for another zoom, or when another one is picked
local function Lay()
  local kept, choice = picked and picked.heap and picked.heap[1], picked and picked.choice

  Untangle()

  -- the same bunch again, if it's still one
  if kept then
    picked = kept.bunch or nil

    if picked then
      picked.choice = choice and choice.bunch == picked and choice or kept
    end
  end

  for index, pin in ipairs(pins) do
    local sign = signs[index]

    if sign and sign.pin == pin then
      Put(sign, pin)
      Words(sign, pin)
      Seen(sign, pin)
    end
  end

  Bunches()
  Crown()
  laidAt = zoom
end

local function Fresh(pin)
  if pin and pin.heap then
    Bunches()
    return
  end

  for _, sign in ipairs(signs) do
    if pin and sign.pin == pin then
      Look(sign, pin)
      return
    end
  end
end

local function Same(one, other)
  return one and other and one.layer == other.layer and one.name == other.name and math.abs(one.x - other.x) < 0.0005 and math.abs(one.y - other.y) < 0.0005
end

local function Zoom(to, px, py, x, y)
  to = max(1, min(MOST, to))
  -- what's below the mouse stays there
  offX, offY = x - px * MAPW * to, y - py * MAPH * to
  zoom = to
  ground:SetScale(MAPW / WIDE * zoom)
  Seat()
  Lay()
  way.from = nil
end

local function Center(px, py, to)
  Zoom(to or zoom, px, py, MAPW / 2, MAPH / 2)
end

-- Puts the signs together. Those of the map before stay hidden meanwhile, and the same map again keeps its old ones until the new ones are there.
local function Once(quick)
  local mine, how = view, level
  local list, many = Atlas.Pins(view, level, seen, Pause, quick)
  if mine ~= view or how ~= level then
    return
  end

  -- what matters more lies on top, and what's further down on the picture lies before what's behind it
  table.sort(list, function(a, b)
    local one, other = RANK[a.layer] or 0, RANK[b.layer] or 0

    if one ~= other then
      return one < other
    end

    return a.y < b.y
  end)

  local now

  for _, pin in ipairs(list) do
    if Same(pin, picked) or wanted and wanted.boss == pin.name and wanted.boss or wanted and wanted.spot and pin.spot and not now and pin.layer == wanted.layer and BN.Yards(pin.spot.x, pin.spot.y, wanted.spot.x, wanted.spot.y) < 3 then
      now = pin
    end
  end

  local heap, choice = picked and picked.heap, picked and picked.choice

  if now or picked and not picked.ground and not heap then
    picked = now
  end

  -- a bookmark of something that isn't there any more, or isn't shown: then it's the place itself that's picked
  if wanted and wanted.instead and not now then
    picked = wanted.instead
  end

  wanted, over = nil, nil
  pins, count, signs = {}, many, {}

  for which in pairs(used) do
    used[which] = 0
  end

  for index, pin in ipairs(list) do
    local sign = Sign(min(SHEETS, (RANK[pin.layer] or 0) * 2 + index % 2 + 1))

    pins[index], signs[index], sign.pin = pin, sign, pin
    Put(sign, pin)
    Look(sign, pin)
    Words(sign, pin)
    Seen(sign, pin)
    -- as long as it's being made it's in front of nobody
    Pause(drawn and 6 or 4)
  end

  for which, sheet in pairs(sheets) do
    for index = (used[which] or 0) + 1, #sheet.signs do
      local sign = sheet.signs[index]

      if sign.pin then
        sign.pin = nil
        sign.back:Hide()
        sign.rim:Hide()
        sign.art:Hide()

        if sign.name then
          sign.name:Hide()
        end

        Pause(3)
      end
    end
  end

  -- a bunch that's picked: the one with the same first sign
  if heap then
    picked = nil

    for _, pin in ipairs(pins) do
      picked = picked or Same(pin, heap[1]) and { heap = { pin } } or nil
    end

    for _, pin in ipairs(picked and choice and pins or {}) do
      picked.choice = Same(pin, choice) and pin or picked.choice
    end
  end

  Lay()
  drawn = view
  layer:Show()
  BN.Changed()
end

-- on a map that's just been opened everything else comes before the herbs and ore
local function Work()
  if not drawn and Atlas.On("nodes") and view.kind == "zone" then
    Once(true)
  end

  Once()
end

local function GoOn(which)
  local ok, problem = coroutine.resume(which)

  if not ok then
    geterrorhandler()(problem)
  end

  return ok and coroutine.status(which) ~= "dead" and which or nil
end

local function Draw()
  due, since, spent = false, 0, 0
  job = coroutine.create(Work)
end

local function Again()
  due = true
end

-- another map, or another floor
local function Show(what, floor_, spot, key, boss)
  if not what then
    return
  end

  local other = what ~= view

  view, level = what, floor_ or what.first or what.floors and what.floors[1] or 0
  wanted = spot and { spot = spot, layer = key } or boss and { boss = boss } or nil
  picked = nil

  if other or not seen then
    seen = Atlas.Read(view)
  end

  drawn, pins, bunches, over, way = nil, {}, {}, nil, {}
  layer:Hide()
  over_.zone = nil
  over_:Hide()
  Tiles()
  Extras(extras, seen.extras, "ARTWORK")
  Extras(fogs, BN.opt.atlasfog and Atlas.Fog(view, seen), "BORDER", true)

  if spot and view.left then
    local px, py = Atlas.Spot(view, spot.x, spot.y)

    Center(px, py, view.kind == "zone" and 2 or 1)
  else
    Center(0.5, 0.5, 1)
  end

  Draw()
  BN.Changed()
end

local function Up()
  local above = Atlas.Above(view)

  if above then
    Show(above)
  end
end

local function Home()
  local here, floor_ = Atlas.Here()

  Show(here, floor_)
end

local function Pick(pin)
  local before = picked

  picked = pin
  Fresh(before)
  Fresh(pin)

  -- out of a bunch, or back into one
  Lay()

  BN.Changed()
end

-- What one can do with a place

-- which one the buttons are for: of several in one place it's the one that's chosen in their list
local function Chosen()
  return picked and (picked.heap and picked.choice or picked) or nil
end

local function Lead(pin)
  if pin.portal then
    BN.Portals.Begin(pin.portal)
  elseif pin.node then
    BN.Nodes.Trip.Begin(pin.node)
  elseif pin.spot then
    BN.Lead.Begin(pin.spot, pin.translate and BN.Tongue(pin.name) or pin.name)
  end

  way.from = nil
end

-- which waystone brings you closer to it
local function Stone(pin)
  if not pin or not pin.spot then
    return nil
  elseif pin.stone then
    return pin.stone.open and pin.stone or nil
  end

  return (BN.Trip(pin.spot))
end

-- Does it bring you there? On another continent only when a waystone goes there.
local function Reached(pin)
  local _, _, _, map = BN.Here()

  return pin and pin.spot and (pin.spot.map == map or Stone(pin) ~= nil) or false
end

-- a bookmark that's been clicked. read: what Folders.lua knows about it
local function Reach(read)
  local spot, px, py = read.spot, nil, nil

  if spot and not Atlas.On(read.layer) and (read.layer == "stones" or read.layer == "doors" or read.layer == "pins") then
    Atlas.Set(read.layer, true)
  end

  Show(read.view, nil, spot, read.layer)

  if spot and read.view.left then
    px, py = Atlas.Spot(read.view, spot.x, spot.y)
    wanted.instead = { ground = true, layer = read.layer, sign = Atlas.BY[read.layer][3], tint = Atlas.BY[read.layer][4], x = px, y = py, name = read.name, spot = spot }
  end
end

-- is he on the way there right now?
local function Leading(pin)
  local goal = pin and pin.spot and not pin.zone and BN.Target()

  return goal and goal.map == pin.spot.map and BN.Yards(goal.x, goal.y, pin.spot.x, pin.spot.y) < 40 or false
end

local function Inside(pin)
  return pin and pin.hall and Atlas.Hall(pin.hall) or nil
end

local function Click(px, py, button, twice)
  if button == "RightButton" then
    Up()
  elseif over then
    if twice and picked == over then
      if over.zone then
        Show(Atlas.Zone(over.zone))
      elseif over.spot then
        Lead(over)
      end
    else
      Pick(over)
    end
  elseif view.kind == "land" then
    local under = Atlas.Under(view, px, py)

    if under then
      Show(Atlas.Zone(under.zone))
    end
  elseif view.kind == "zone" and px >= 0 and px <= 1 and py >= 0 and py <= 1 and not (view.floors and level > 1) then
    local x, y = Atlas.Yards(view, px, py)

    Pick({ ground = true, layer = "pins", sign = 14, tint = Atlas.BY.pins[4], x = px, y = py, name = format("%s %.1f, %.1f", view.name, px * 100, py * 100), spot = { map = view.map, x = x, y = y, zone = view.zone } })
  end
end

-- the one that the mouse is on: the one on top, if several lie on each other
local function Nearest(px, py)
  local best, far
  local wide, high = MAPW * zoom, MAPH * zoom

  for index = #pins + #bunches, 1, -1 do
    local pin = pins[index] or bunches[index - #pins]
    local away = pin.bunch and 9999 or ((pin.x - px) * wide + (pin.dx or 0)) ^ 2 + ((pin.y - py) * high + (pin.dy or 0)) ^ 2

    if away < (pin.small and CLOSE * 0.6 or CLOSE) ^ 2 and (not best or away < far - 9) then
      best, far = pin, away
    end
  end

  return best
end

local function Tell(pin)
  GameTooltip:SetOwner(hit, "ANCHOR_CURSOR")
  GameTooltip:SetText(pin.translate and BN.Tongue(pin.name) or pin.name, 1, 0.82, 0.4, 1, 1)

  if pin.line then
    GameTooltip:AddLine(pin.line, 1, 1, 1, 1)
  end

  GameTooltip:Show()
end

local function Hover(px, py, x, y)
  local now = x >= 0 and x <= MAPW and y >= 0 and y <= MAPH and not hit.from and drawn and Nearest(px, py) or nil

  if now ~= over then
    local before = over

    over = now
    Fresh(before)
    Fresh(now)

    if now then
      Tell(now)
    else
      GameTooltip:Hide()
    end
  end

  -- the zone below the mouse on a continent
  local under = not now and not hit.from and MouseIsOver(hole) and Atlas.Under(view, px, py) or nil
  local zone = under and under.zone

  if over_.zone ~= zone then
    over_.zone = zone

    if zone then
      local low = BN.ZoneLevel(zone)

      BN.Verbatim(part.label, zone.name .. (low and "  " .. UI.GREY .. BN.Speak("from level %d on", low) .. "|r" or ""))
    end

    UI.Show(part.label, zone)
    UI.Show(part.labelback, zone)

    if zone and under.texture and under.wide > 0 then
      over_.art:SetTexture(under.texture)
      over_.art:SetTexCoord(0, under.u, 0, under.v)
      over_.art:SetWidth(under.wide * WIDE)
      over_.art:SetHeight(under.high * HIGH)
      over_.art:ClearAllPoints()
      over_.art:SetPoint("TOPLEFT", ground, "TOPLEFT", under.left * WIDE, -under.top * HIGH)
      over_:Show()
    else
      over_:Hide()
    end
  end

  if view.kind ~= "zone" or px < 0 or px > 1 or py < 0 or py > 1 then
    part.at:SetText("")
  else
    BN.Verbatim(part.at, format("%.1f, %.1f", px * 100, py * 100))
  end
end

-- You, your group and the way

local function Place(unit)
  if view.kind == "hall" then
    if not IsInInstance() or GetMapInfo() ~= view.key or BN.Over.Floor() ~= level then
      return nil
    end

    local x, y = GetPlayerMapPosition(unit)

    return x and (x > 0 or y > 0) and x or nil, y
  end

  if view.floors and level > 1 then
    return nil
  end

  local x, y, map

  if unit == "player" then
    x, y, _, map = BN.Here()
  else
    -- the game says it for the map that it shows
    local zone = BN.ZoneOnMap()
    local px, py = GetPlayerMapPosition(unit)

    if zone and px and (px > 0 or py > 0) then
      x, y = BN.World(zone, px * 100, py * 100)
      map = zone.map
    end
  end

  if x and map == view.map then
    local px, py = Atlas.Spot(view, x, y)

    if px >= 0 and px <= 1 and py >= 0 and py <= 1 then
      return px, py
    end
  end
end

local function People()
  local px, py = Place("player")

  UI.Show(part.me, px)

  if px then
    part.me:ClearAllPoints()
    part.me:SetPoint("CENTER", layer, "TOPLEFT", Dots(px, py))
    BN.Turn(part.me, GetPlayerFacing and GetPlayerFacing() or 0)
  end

  local used = 0

  BN.Mates.Others(function(unit)
    local x, y = Place(unit)

    if x then
      used = used + 1

      local mate = mates[used]

      if not mate then
        mate = { dot = part.top:CreateTexture(nil, "ARTWORK"), name = BN.Reads(MooSize.Text(part.top, "GameFontHighlightSmall")) }
        mate.dot:SetTexture(BN.ART .. "Dot")
        mate.dot:SetWidth(9)
        mate.dot:SetHeight(9)
        mate.name:SetPoint("LEFT", mate.dot, "RIGHT", 2, 0)
        mates[used] = mate
      end

      local _, class = UnitClass(unit)
      local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""] or { r = 0.4, g = 0.9, b = 1 }

      mate.dot:SetVertexColor(color.r, color.g, color.b)
      mate.dot:ClearAllPoints()
      mate.dot:SetPoint("CENTER", layer, "TOPLEFT", Dots(x, y))
      BN.Verbatim(mate.name, GetNumRaidMembers() > 5 and "" or UnitName(unit) or "")
      mate.dot:Show()
      mate.name:Show()
    end
  end)

  for index = used + 1, #mates do
    mates[index].dot:Hide()
    mates[index].name:Hide()
  end
end

local function Way()
  local goal = BN.Target()
  local x, y, z, map = BN.Here()
  local on = goal and view.kind ~= "hall" and goal.map == view.map and not (view.floors and level > 1)

  if not on then
    HideFrom(lines, 1)
    part.goal:Hide()

    if leads then
      leads = false
      Dim()
    end
    way.from = nil
    return
  end

  local px, py = Atlas.Spot(view, goal.x, goal.y)

  part.goal:ClearAllPoints()
  part.goal:SetPoint("CENTER", layer, "TOPLEFT", Dots(px, py))
  part.goal:Show()

  if not leads then
    leads = true
    Dim()
  end

  local from = x and map == view.map and format("%d %d %d %d", x / 15, y / 15, goal.x, goal.y) or "none"

  if way.from == from then
    return
  end

  way.from = from

  local list = from ~= "none" and (BN.Ways.Line(x, y, z, map, goal) or { x, y }) or {}

  if list[1] then
    list[#list + 1], list[#list + 2] = goal.x, goal.y
  end

  local points, used = #list / 2, 0
  local skip = max(1, ceil((points - 1) / PARTS))
  local beforeX, beforeY

  for index = 1, points do
    if index == 1 or index == points or index % skip == 0 then
      local atX, atY = Dots(Atlas.Spot(view, list[index * 2 - 1], list[index * 2]))

      -- from the middle of the piece that the lines are measured from
      atX, atY = atX - MAPW / 2, atY + MAPH / 2

      if beforeX then
        for number, look in ipairs(LINE) do
          used = used + 1

          local line = Piece(lines, used, part.middle, number == 1 and "BACKGROUND" or "BORDER")

          line:SetTexture(BN.ART .. "Path")
          line:SetVertexColor(look[2], look[3], look[4], look[5])
          UI.Stretch(line, part.middle, beforeX, beforeY, atX, atY, look[1] * 2)
        end
      end

      beforeX, beforeY = atX, atY
    end
  end

  HideFrom(lines, used + 1)
end

-- With each picture, as long as it's open

local clock, slow = 0, 0
local news = {}                         -- what the server had said when it was looked up last

local function Run(elapsed)
  clock, slow, since = clock + elapsed, slow + elapsed, since + elapsed

  ahead = AHEAD * max(1, min(3, elapsed * 60))

  if job then
    job = GoOn(job)
  elseif due or since > AGAIN then
    Draw()
  elseif finding then
    spent = 0
    finding = GoOn(finding)
  end

  local px, py, x, y = Mouse()

  if hit.from then
    local dx, dy = x - hit.from[1], y - hit.from[2]

    if hit.moved or dx * dx + dy * dy > 16 then
      hit.moved = true
      offX, offY = hit.from[3] + dx, hit.from[4] + dy
      Seat()
    end
  end

  if clock > 0.05 then
    clock = 0
    Hover(px, py, x, y)
    People()
  end

  if slow > 0.5 then
    slow = 0
    Way()

    -- the call board, the waystones and the portals come from the server, and sometimes only after the map has been opened
    local board, stones, state = BN.Board(), BN.Stones(), BN.Portals.State()

    if board ~= news.board or stones ~= news.stones or state ~= news.state then
      due = due or news.stones ~= nil
      news.board, news.stones, news.state = board, stones, state
    end
  end
end

-- The left side

local function Rows(row)
  -- the same sign as on the map, with its dark ground, in both looks. Herbs and ore have two: round, and a diamond.
  row.dot = CreateFrame("Frame", nil, row)
  MooSkin.Keep(row.dot)
  row.dot:SetPoint("LEFT", 4, 0)
  row.dot:SetWidth(17)
  row.dot:SetHeight(17)
  row.back = UI.Art(row.dot, "Dot", 0, 0, 17, 17, "BACKGROUND")
  row.back:SetVertexColor(DARK[1], DARK[2], DARK[3], 1)
  row.rim = UI.Art(row.dot, "Ring", 0, 0, 17, 17, "BORDER")
  row.sign = UI.Art(row.dot, "Places", 3, -3, 11, 11, "ARTWORK")
  row.marks = {}

  for index, tint in ipairs({ BN.Nodes.TINT.h, BN.Nodes.TINT.o }) do
    for half = 0, 1 do
      local mark = UI.Art(row.dot, "Marks", (index - 1) * 8 - 1, -4, 10, 10, half == 0 and "BORDER" or "ARTWORK")

      mark:SetTexCoord((index - 1) / 4, index / 4, half / 2, half / 2 + 0.5)

      if half == 0 then
        mark:SetVertexColor(tint[1], tint[2], tint[3])
      else
        mark:SetVertexColor(0, 0, 0, 0.8)
      end

      row.marks[#row.marks + 1] = mark
    end
  end

  row.name = UI.Line(row, "GameFontHighlightSmall", 27, -5, RAIL - 78)
  row.many = UI.Line(row, "GameFontHighlightSmall", RAIL - 54, -5, 26, "RIGHT")
  row.empty = MooSkin.Fill(UI.Art(row, "Box", RAIL - 21, -4, 13, 13), "faint")
  row.mark = MooSkin.Fill(UI.Art(row, "Tick", RAIL - 20, -5, 11, 11, "OVERLAY"), "ink")
  UI.Tip(row, function(self) return self.item and self.item[2] end, function(self) return self.item and self.item[5] end)
end

local function PaintRow(row, one)
  local on = Atlas.On(one[1])

  Cell(row.sign, one[3])
  MooSkin.Ink(row.name, on and "ink" or "faint")
  row.sign:SetVertexColor(one[4][1], one[4][2], one[4][3])
  row.rim:SetVertexColor(one[4][1], one[4][2], one[4][3])
  row.dot:SetAlpha(on and 1 or 0.45)

  for _, piece in ipairs({ row.back, row.rim, row.sign }) do
    UI.Show(piece, one[1] ~= "nodes")
  end

  for _, piece in ipairs(row.marks) do
    UI.Show(piece, one[1] == "nodes")
  end

  row.name:SetText(one[2])
  BN.Verbatim(row.many, (count[one[1]] or 0) > 0 and tostring(count[one[1]]) or "")
  MooSkin.Ink(row.many, "faint")
  UI.Show(row.mark, on)
end

-- the map that's shown, or the place that's picked on it, for a bookmark
local function Marked()
  local pin = Chosen()

  if picked then
    return Atlas.Folders.Of(pin)
  end

  return view and Atlas.Folders.Of(view) or nil
end

local function Mark(button)
  Atlas.Folders.Menu(button, Marked(), function() BN.opt.atlasmarks = true end)
end

local function FoundRow(row)
  row.sign = row:CreateTexture(nil, "ARTWORK")
  row.sign:SetPoint("LEFT", 6, 0)
  row.sign:SetWidth(13)
  row.sign:SetHeight(13)
  row.sign:SetTexture(BN.ART .. "Places")
  row.name = UI.Line(row, "GameFontHighlightSmall", 25, -3, RAIL - 42)
  row.where = UI.Line(row, "GameFontHighlightSmall", 25, -16, RAIL - 42)
end

local function PaintFound(row, one)
  Cell(row.sign, one.layer == "zone" and 15 or Atlas.BY[one.layer][3])
  row.sign:SetVertexColor(MooSkin.Tone(one.faded and "faint" or "soft"))
  BN.Verbatim(row.name, one.name)
  MooSkin.Ink(row.name, "ink")
  BN.Verbatim(row.where, one.where)
  MooSkin.Ink(row.where, "faint")
end

-- All bosses of a dungeon, on all its floors, for the list at the left. Gives back how many they are, too.
local function Bosses()
  local list = {}
  local here = IsInInstance() and Atlas.Here() == view

  for _, boss in ipairs(BN.Over.Bosses(view.key)) do
    local dead = here and BN.Over.Dead(boss)
    local where = { view.floors and BN.Speak("Floor %d", boss.floor) or nil }

    if dead then
      where[#where + 1] = BN.Tongue("Defeated")
    end

    list[#list + 1] = { name = boss.name, where = table.concat(where, ", "), layer = "bosses", faded = dead, boss = boss }
  end

  return list
end

local function ToBoss(one)
  if view.floors and one.boss.floor ~= level then
    Show(view, one.boss.floor, nil, nil, one.name)
    return
  end

  for _, pin in ipairs(pins) do
    if pin.boss and pin.name == one.name then
      Pick(pin)
    end
  end
end

local function HeapRow(row)
  row.back = UI.Picked(row, "BACKGROUND", 20)
  row.sign = UI.Art(row, "Places", 6, -4, 12, 12)
  row.name = UI.Line(row, "GameFontHighlightSmall", 23, -5, RAIL - 48)
  UI.Tip(row, function(self) return self.item and (self.item.translate and BN.Tongue(self.item.name) or self.item.name) end, function(self) return self.item and self.item.line end)
end

local function PaintHeap(row, pin)
  UI.Show(row.back, pin == Chosen())
  Cell(row.sign, pin.sign)
  row.sign:SetVertexColor(MooSkin.Tone("soft"))
  BN.Verbatim(row.name, pin.translate and BN.Tongue(pin.name) or pin.short or pin.name)
  MooSkin.Ink(row.name, "ink")
end

local function Seek(text)
  words = text

  if #BN.Plain(text) < 2 then
    finding, found = nil, nil
    return
  end

  finding = coroutine.create(function()
    local list = Atlas.Find(text, Pause)

    found = list
    part.found.first = 1
    BN.Changed()
  end)
end

local function Lands()
  local list = {}

  for index, key in ipairs(Atlas.ORDER) do
    list[index] = { key, Atlas.Land(key).name }
  end

  if Atlas.Halls()[1] then
    list[#list + 1] = { "halls", "Dungeons and raids" }
  end

  return list
end

local function Maps()
  local list = {}

  if view.kind == "hall" then
    for _, hall in ipairs(Atlas.Halls()) do
      list[#list + 1] = { hall.key, hall.name }
    end

    return list
  end

  list[1] = { 0, "The whole continent" }

  for _, zone in ipairs(Atlas.Zones(view.map)) do
    list[#list + 1] = { zone.id, zone.name }
  end

  return list
end

local function Floors()
  local list = {}

  for _, number in ipairs(view.floors or {}) do
    list[#list + 1] = { number, BN.Speak("Floor %d", number) }
  end

  return list
end

local function Turn(way_)
  -- with the buttons it's the middle that stays where it is
  Zoom(zoom * way_, (MAPW / 2 - offX) / (MAPW * zoom), (MAPH / 2 - offY) / (MAPH * zoom), MAPW / 2, MAPH / 2)
end

local function BuildMap(frame)
  hole = CreateFrame("ScrollFrame", nil, frame)
  -- pictures, and signs on top of them: they keep their colors in the light look, too
  MooSkin.Keep(hole)
  hole:SetPoint("TOPLEFT", RAIL + GAP, -HEAD)
  hole:SetWidth(MAPW)
  hole:SetHeight(MAPH)
  part.map = hole

  local back = hole:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(GROUND[1], GROUND[2], GROUND[3], 1)
  back:SetAllPoints()

  local sheet = CreateFrame("Frame", nil, hole)

  sheet:SetWidth(MAPW)
  sheet:SetHeight(MAPH)
  hole:SetScrollChild(sheet)

  board = CreateFrame("Frame", nil, sheet)
  board:SetWidth(MAPW)
  board:SetHeight(MAPH)

  ground = CreateFrame("Frame", nil, board)
  ground:SetPoint("TOPLEFT")
  ground:SetWidth(WIDE)
  ground:SetHeight(HIGH)

  over_ = CreateFrame("Frame", nil, ground)
  over_:SetAllPoints()
  over_.art = over_:CreateTexture(nil, "OVERLAY")
  over_.art:SetBlendMode("ADD")

  layer = CreateFrame("Frame", nil, board)
  layer:SetAllPoints(board)
  layer:SetFrameLevel(ground:GetFrameLevel() + 3)
  part.middle = CreateFrame("Frame", nil, layer)
  part.middle:SetAllPoints(board)
  part.middle:SetFrameLevel(layer:GetFrameLevel() + SHEETS + 2)
  part.bunch = CreateFrame("Frame", nil, layer)
  part.bunch:SetAllPoints(layer)
  part.bunch:SetFrameLevel(layer:GetFrameLevel() + SHEETS + 1)

  part.top = CreateFrame("Frame", nil, board)
  part.top:SetAllPoints(board)
  part.top:SetFrameLevel(layer:GetFrameLevel() + SHEETS + 3)
  part.crown = { on = part.top, back = part.top:CreateTexture(nil, "BACKGROUND"), rim = part.top:CreateTexture(nil, "BORDER"), art = part.top:CreateTexture(nil, "ARTWORK") }
  part.crown.back:SetTexture(BN.ART .. "Dot")
  part.crown.rim:SetTexture(BN.ART .. "Ring")
  part.crown.art:SetTexture(BN.ART .. "Places")
  part.goal = part.top:CreateTexture(nil, "ARTWORK")
  part.goal:SetTexture(BN.ART .. "Here")
  part.goal:SetWidth(30)
  part.goal:SetHeight(30)
  part.me = part.top:CreateTexture(nil, "OVERLAY")
  part.me:SetTexture(BN.ART .. "You")
  part.me:SetWidth(30)
  part.me:SetHeight(30)

  -- one frame for the mouse. Hundreds of buttons would be hundreds of frames.
  hit = CreateFrame("Frame", nil, hole)
  hit:SetAllPoints(hole)
  hit:SetFrameLevel(part.top:GetFrameLevel() + 4)
  hit:EnableMouse(true)
  hit:EnableMouseWheel(true)
  part.hit = hit
  part.labelback = hit:CreateTexture(nil, "ARTWORK")
  part.label = BN.Reads(MooSize.Text(hit, "GameFontNormalLarge"))
  part.label:SetPoint("TOP", hole, "TOP", 0, -8)
  part.label:SetTextColor(1, 0.9, 0.66)
  part.labelback:SetTexture(0, 0, 0, 0.55)
  part.labelback:SetPoint("TOPLEFT", part.label, -12, 5)
  part.labelback:SetPoint("BOTTOMRIGHT", part.label, 12, -5)
  part.label:Hide()
  part.labelback:Hide()

  hit:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then
      self.from, self.moved = { select(3, Mouse()) }, false
      self.from[3], self.from[4] = offX, offY
    end
  end)
  hit:SetScript("OnMouseUp", function(self, button)
    local px, py = Mouse()
    local moved, now = self.moved, GetTime()

    self.from, self.moved = nil, false

    if not moved then
      local twice = button == "LeftButton" and now - (self.at or -9) < TWICE

      self.at = now
      BN.Safe(Click, px, py, button, twice)
    end
  end)
  hit:SetScript("OnMouseWheel", function(_, turn)
    local px, py, x, y = Mouse()

    if turn < 0 and zoom <= 1 then
      Up()
    elseif turn > 0 and view.kind == "land" then
      -- on a continent the wheel leads into the zone below the mouse, like on the game's map with a click
      local under = Atlas.Under(view, px, py)

      if under then
        Show(Atlas.Zone(under.zone))
      end
    else
      Zoom(zoom * (turn > 0 and STEP or 1 / STEP), px, py, x, y)
    end
  end)
  hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  hit:SetScript("OnHide", function(self)
    self.from, self.moved = nil, false
    job, finding = nil, nil
    Atlas.tells = nil
  end)
  hit:SetScript("OnUpdate", function(_, elapsed)
    if view then
      BN.Safe(Run, elapsed)
    end
  end)
end

function page.build(frame)
  part.search = UI.Input(frame, 0, -2, RAIL, 40, "Search all maps", Seek)
  part.tabs = UI.Choice(frame, 0, -HEAD, { { false, "On the map", (RAIL - 3) / 2, "What's on the map, and what isn't." }, { true, "Bookmarks", (RAIL - 3) / 2, "Your own folders, and the World Tour with the waystones of all open raids." } },
    function() return BN.opt.atlasmarks and true or false end, function(on)
      BN.opt.atlasmarks = on
      BN.Changed()
    end, 20)
  part.marks = part.tabs.buttons[2]     -- for the walkthrough

  for index, one in ipairs({ { "all", "All", true }, { "none", "None", false } }) do
    part[one[1]] = UI.Button(frame, one[2], (index - 1) * 50, -HEAD - TABS - 1, 47, function()
      for _, kind in ipairs(Atlas.LAYERS) do
        Atlas.Set(kind[1], one[3])
      end

      Again()
    end, "quiet", 17)
  end

  part.layers = UI.List(frame, 0, -HEAD - TABS - TOPS, RAIL, #Atlas.LAYERS, ROW, Rows, PaintRow, function(one)
    Atlas.Set(one[1], not Atlas.On(one[1]))
    Again()
  end)
  part.found = UI.List(frame, 0, -HEAD, RAIL, floor((TABS + TOPS + #Atlas.LAYERS * ROW) / 30), 30, FoundRow, PaintFound, function(one)
    Show(one.view, nil, one.spot, one.layer)
  end)
  -- inside of a dungeon the bosses are the only thing there is, so their names stand here
  part.bosshead = UI.Line(frame, "GameFontHighlightSmall", 6, -HEAD - TABS - 5, RAIL - 12)
  MooSkin.Ink(part.bosshead, "soft")
  part.bosses = UI.List(frame, 0, -HEAD - TABS - ROW, RAIL, floor((TOPS + (#Atlas.LAYERS - 1) * ROW) / 30), 30, FoundRow, PaintFound, ToBoss)

  Atlas.Folders.Build(frame, part, { Show = Reach, Cell = Cell, Lead = function(stone)
    BN.Lead.Begin({ map = stone.map, x = stone.x, y = stone.y, zone = stone.zone }, stone.short)
    way.from = nil
  end, Leading = function(stone) return Leading({ spot = stone }) end }, RAIL, HEAD + TABS, 10)

  local top = HEAD + TABS + TOPS + #Atlas.LAYERS * ROW + 6
  local card = UI.Box(frame, 0, -top, RAIL, DEEP - top)
  local low = DEEP - top

  part.card = card
  part.name = UI.Label(card, "GameFontHighlight", 10, -9, RAIL - 20)
  part.name:SetHeight(28)
  part.name:SetJustifyV("TOP")
  part.kind = UI.Line(card, "GameFontHighlightSmall", 10, -40, RAIL - 20)
  part.line = UI.Label(card, "GameFontHighlightSmall", 10, -56, RAIL - 20)
  part.line:SetHeight(low - 56 - 84)
  part.line:SetJustifyV("TOP")
  part.heap = UI.List(card, 4, -40, RAIL - 8, floor((low - 40 - 84) / 20), 20, HeapRow, PaintHeap, function(pin)
    picked.choice = pin
    BN.Changed()
  end)
  -- a longer window is for the lists above, this one has its buttons below it
  part.heap.still = true
  part.lead = UI.Button(card, "Lead me there", 8, -low + 82, RAIL - 16, function()
    local picked = Chosen()

    if Leading(picked) then
      BN.SetMode(nil)
      way.from = nil
    elseif picked and picked.zone then
      Show(Atlas.Zone(picked.zone))
    elseif picked then
      Lead(picked)
    end
  end, "main", 24)
  local HALF = (RAIL - 20) / 2

  part.trip = UI.Button(card, "Teleport", 12 + HALF, -low + 54, HALF, function()
    local picked = Chosen()
    local stone = Stone(picked)

    if stone then
      BN.Go(stone)
    end
  end, "quiet", 22)
  UI.Tip(part.trip, "Teleport", function()
    local picked = Chosen()
    local stone = Stone(picked)

    return stone and (picked.stone and BN.Speak("To %s.", stone.name) or BN.StoneWords(picked.spot)) or "No waystone that you've found brings you closer to it."
  end)
  part.share = UI.Button(card, "Link in chat", 12 + HALF, -low + 28, HALF, function()
    local picked = Chosen()
    local text = picked and picked.spot and BN.Coords.Text(picked.spot)

    if text then
      BN.Links.Put(text)
    end
  end, "quiet", 22)
  UI.Tip(part.share, "Link in chat", "Puts the place into the line that you're writing. Whoever has this addon clicks on it, and Moophisto points the way.")
  part.pin = UI.Button(card, "Pin on map", 8, -low + 28, HALF, function()
    local pin = Chosen()

    if pin and pin.pin then
      Atlas.Unpin(pin.pin)
      picked = nil
    elseif pin and pin.spot and Atlas.Pin(pin.spot, pin.translate and BN.Tongue(pin.name) or pin.name) then
      Atlas.Set("pins", true)
      -- it's the pin now that's picked
      picked, wanted = nil, { spot = { x = BN.Round(pin.spot.x), y = BN.Round(pin.spot.y) }, layer = "pins" }
    end

    Again()
  end, "quiet", 22)
  part.inside = UI.Button(card, "Look inside", 8, -low + 28, HALF, function() Show(Inside(Chosen())) end, "quiet", 22)
  UI.Tip(part.pin, function()
    local pin = Chosen()

    return pin and pin.pin and "Remove the pin" or "Pin on map"
  end, "A sign of your own stays on the map at this place. Bookmarks are in the list at the left instead.")
  UI.Tip(part.inside, "Look inside", "The map of this dungeon, with its bosses.")

  -- its star is gold when the place is in one of the folders
  part.star = UI.Button(card, "Bookmark", 8, -low + 54, HALF, function() Mark(part.star) end, "quiet", 22)
  part.star.art = UI.Art(part.star, "Star", 6, -5, 12)
  part.star.label:ClearAllPoints()
  part.star.label:SetPoint("TOPLEFT", 20, -5.5)
  part.star.label:SetWidth(HALF - 24)
  UI.Tip(part.star, function() return Atlas.Folders.Has(Marked()) and "Bookmarked" or "Bookmark" end, "Puts this place into one of your folders, or takes it out.")
  part.keep = UI.Button(card, "Bookmark this map", 8, -low + 28, RAIL - 16, function() Mark(part.keep) end, "quiet", 22)
  UI.Tip(part.keep, "Bookmark this map", "Puts the map that you see into one of your folders, or takes it out.")

  part.help = UI.Label(card, "GameFontHighlightSmall", 10, -10, RAIL - 20)
  MooSkin.Ink(part.help, "soft")
  part.help:SetText("Click a sign to see it. Scroll to zoom, drag to move, right-click to go back.")

  local x = RAIL + GAP

  part.land = UI.Drop(frame, x, -1, 132, Lands, function() return view and (view.kind == "hall" and "halls" or view.kind == "land" and view.key or Atlas.LandOf(view.map).key) end, function(key)
    Show(key == "halls" and (view.kind == "hall" and view or Atlas.Halls()[1]) or Atlas.Land(key))
  end, 22)
  part.zone = UI.Drop(frame, x + 136, -1, 134, Maps, function() return view and (view.kind == "hall" and view.key or view.kind == "land" and 0 or view.zone.id) end, function(key)
    Show(view.kind == "hall" and Atlas.Hall(key) or key == 0 and Atlas.LandOf(view.map) or Atlas.Zone(BN.ZONES[key]))
  end, 22)
  part.floor = UI.Drop(frame, x + 274, -1, 76, Floors, function() return level end, function(number) Show(view, number) end, 22)
  part.home = UI.Button(frame, "Center on me", x + 354, -1, 92, Home, "quiet", 22)
  part.at = UI.Line(frame, "GameFontHighlightSmall", x + 448, -6, 64, "CENTER")
  MooSkin.Ink(part.at, "soft")
  part.less = UI.Button(frame, "", x + 514, -1, 24, function() Turn(1 / STEP ^ 2) end, "quiet", 22)
  part.more = UI.Button(frame, "", x + 541, -1, 24, function() Turn(STEP ^ 2) end, "quiet", 22)
  MooSkin.Fill(UI.Art(part.less, "Minus", 7, -6, 10), "ink")
  MooSkin.Fill(UI.Art(part.more, "Minus", 7, -6, 10), "ink")
  BN.Turn(MooSkin.Fill(UI.Art(part.more, "Minus", 7, -6, 10), "ink"), math.pi / 2)
  UI.Tip(part.less, "Smaller", "The wheel does the same, right where the mouse is.")
  UI.Tip(part.more, "Bigger", "The wheel does the same, right where the mouse is.")
  part.game = UI.Button(frame, "Open the game's map", x + 572, -1, MAPW - 572, Atlas.Game, "quiet", 22)
  UI.Tip(part.game, "Open the game's map", "It's still there, just as it was.")

  BuildMap(frame)

  -- only once, when the map key has opened it for the first time
  local tells = CreateFrame("Frame", nil, frame)

  tells:SetPoint("BOTTOMLEFT", hole, "BOTTOMLEFT", 8, 8)
  tells:SetWidth(MAPW - 16)
  tells:SetHeight(34)
  tells:SetFrameLevel(hit:GetFrameLevel() + 4)
  tells:EnableMouse(true)
  MooSkin.Fill(UI.Soft(tells, nil, 6), "card")
  UI.Edge(tells, 0.9)
  UI.Line(tells, "GameFontHighlightSmall", 12, -11, MAPW - 16 - 12 - 252):SetText("Your map key opens Moo's Map now. The settings have a tick for it, too.")
  part.back = UI.Button(tells, "Use the game's map", MAPW - 16 - 244, -6, 150, function()
    Atlas.Key(false)
    BN.ClosePage("atlas")
    Atlas.Game()
  end, "quiet", 22)
  UI.Tip(part.back, "Use the game's map", "The key opens the game's map again, as before. Moo's Map is still there with /bull atlas.")
  part.fine = UI.Button(tells, "Got it", MAPW - 16 - 88, -6, 80, function()
    Atlas.tells = nil
    BN.Changed()
  end, "quiet", 22)
  part.tells = tells
end

-- more: the name of a zone's pictures, or words to look for
function page.show(more)
  local zone

  words, found, finding = "", nil, nil
  part.search:Write("")

  for _, one in pairs(BN.ZONES) do
    zone = type(more) == "string" and (one.key == more or BN.Plain(one.name) == BN.Plain(more)) and one or zone
  end

  if zone then
    Show(Atlas.Zone(zone))
  elseif type(more) == "string" and (Atlas.Land(more) or Atlas.Hall(more)) then
    Show(Atlas.Land(more) or Atlas.Hall(more))
  else
    Home()

    if type(more) == "string" and more ~= "" then
      part.search:Write(more)
      Seek(more)
    end
  end
end

function page.refresh()
  local looks = #BN.Plain(words) >= 2
  local pin = picked

  local marks = BN.opt.atlasmarks and not looks
  local hall = view and view.kind == "hall" and not marks

  UI.Show(part.tells, Atlas.tells)
  part.tabs:Show(not looks)
  part.tabs:Refresh()
  Atlas.Folders.Refresh(marks)

  for _, name in ipairs({ "all", "none", "layers" }) do
    UI.Show(part[name], not looks and not hall and not marks)
  end

  UI.Show(part.bosshead, not looks and hall)
  UI.Show(part.bosses, not looks and hall)

  if hall then
    local list = Bosses()

    BN.Verbatim(part.bosshead, BN.Tongue("Bosses") .. ": " .. #list)
    part.bosses:Set(list, "Nobody knows yet where its bosses are.")
  end

  UI.Show(part.found, looks)
  part.layers:Set(Atlas.LAYERS)

  if looks then
    part.found:Set(found or {}, found and "Nothing found. Try other words." or "Looking...")
  end

  part.land:Refresh()
  part.zone:Refresh()
  UI.Show(part.floor, view and view.floors)

  if view and view.floors then
    part.floor:Refresh()
  end

  local heap = pin and pin.heap

  UI.Show(part.help, not pin)
  UI.Show(part.keep, not pin)
  UI.Show(part.heap, heap)

  for _, name in ipairs({ "name", "kind", "line" }) do
    UI.Show(part[name], pin and (name ~= "line" or not heap))
  end

  if heap then
    BN.Verbatim(part.name, pin.name)
    part.name:SetHeight(14)
    part.kind:ClearAllPoints()
    part.kind:SetPoint("TOPLEFT", 10, -24)
    part.kind:SetText("Click one to pick it.")
    MooSkin.Ink(part.kind, "soft")
    part.heap:Set(heap)
    -- and the buttons below are for the one that's chosen
    pin = Chosen()
  end

  local place = pin and pin.spot and not pin.zone

  UI.Show(part.lead, place or pin and pin.zone)
  UI.Show(part.trip, place and not (pin.stone and not pin.stone.open))
  UI.Show(part.share, place)
  -- a door is on the map anyway, so instead of a pin one can look inside
  UI.Show(part.pin, place and not Inside(pin))
  UI.Show(part.inside, Inside(pin))

  UI.Show(part.star, pin and Marked())

  if not pin then
    return
  end

  local kept = Atlas.Folders.Has(Marked())

  MooSkin.Fill(part.star.art, kept and "gold" or "faint")
  part.star:Words(kept and "Bookmarked" or "Bookmark")
  part.trip:Words(pin.stone and "Teleport there" or "Teleport")
  part.trip:Usable(pin.spot and Stone(pin) ~= nil)
  part.pin:Words(pin.pin and "Remove the pin" or "Pin on map")

  if pin.zone then
    part.lead:Look("plain")
    part.lead:Words("Open this zone")
  else
    UI.Go(part.lead, Leading(pin), Reached(pin))
  end

  if heap then
    return
  end

  if pin.translate then
    part.name:SetText(pin.name)
  else
    BN.Verbatim(part.name, pin.name)
  end

  -- A short name needs one line, and then the rest moves up. Measured with room for all of it, not as it's broken into lines.
  part.name:SetWidth(600)

  local long = (part.name:GetStringWidth() or 0) > RAIL - 22

  part.name:SetWidth(RAIL - 20)

  part.name:SetHeight(long and 28 or 14)
  part.kind:ClearAllPoints()
  part.kind:SetPoint("TOPLEFT", 10, long and -41 or -27)
  part.line:ClearAllPoints()
  part.line:SetPoint("TOPLEFT", 10, long and -57 or -43)

  -- what one of them is. A door says more about itself in its first line.
  local kind, line = ONE[pin.layer] or Atlas.BY[pin.layer][2], pin.line

  if pin.layer == "doors" and line then
    local first, rest = string.match(line, "^([^\n]*)\n?(.*)$")

    BN.Verbatim(part.kind, first)
    line = rest ~= "" and rest or nil
  else
    part.kind:SetText(pin.ground and "A place on the map" or kind)
    line = line ~= BN.Tongue(kind) and line or nil
  end

  MooSkin.Ink(part.kind, "soft")

  local far = pin.spot and not pin.zone and BN.Far(pin.spot)
  local lines = { line }

  lines[#lines + 1] = far and BN.Speak("%s yards from you", BN.Number(BN.Round(far))) or nil

  BN.Verbatim(part.line, table.concat(lines, "\n"))
  MooSkin.Ink(part.line, "soft")
end

-- "Show what I haven't discovered" in the settings
function Atlas.Foggy()
  if view and seen then
    Extras(fogs, BN.opt.atlasfog and Atlas.Fog(view, seen), "BORDER", true)
  end
end

function page.parts()
  return part
end

-- for tests: what's on the map, where it is, and the same things that the mouse does
function page.state()
  return { view = view, level = level, zoom = zoom, x = offX, y = offY, pins = pins, count = count, picked = picked, bunches = bunches, busy = job ~= nil, found = found, over = over, signs = signs }
end

page.Go, page.Pick = Show, Pick

BN.Page(page)
