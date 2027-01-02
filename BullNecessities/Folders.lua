-- Bookmarks on Moo's Map: zones, waystones, doors and any other place, in folders that everybody makes for themselves (Moophisto's wish, January 2, 2027). The first folder is there from the start: the World Tour, with a waystone
-- for each raid that's open on the realm. It's not a list that somebody has to keep up: a raid is in it as soon as the server opens its release. Waystones that this character hasn't found yet are gray, and a click on one lets
-- Moophisto lead there. Folders are the same for the whole account, and what's gray isn't.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Atlas = BN.UI, BN.Atlas
local gsub, sub = string.gsub, string.sub
local insert, remove = table.insert, table.remove

local FOLDERS, PLACES, LETTERS = 30, 100, 30    -- so many folders, places in each, and letters in a name
local LINE, SIDE = 22, 54               -- how high a row is, and how wide the button in it
local TOUR = "World Tour"

local Folders = {}

Atlas.Folders = Folders

-- What's saved: { { name, closed, tour, without = { [raid] = true }, places = { place, ... } }, ... }
-- A place is one of: { stone = number }, { door = number of the dungeon's or raid's map }, { zone = name of its pictures }, { hall = the same }, { land = the same }, { map, x, y, name, layer }

local function Tour()
  return { tour = true, places = {} }
end

function Folders.List()
  if type(BN.db.atlasfolders) ~= "table" then
    BN.db.atlasfolders = { Tour() }
  end

  return BN.db.atlasfolders
end

function Folders.Name(folder)
  return folder.name or folder.tour and BN.Tongue(TOUR) or BN.Tongue("New folder")
end

-- How far the raids of this realm are open. Until the server has said it, it's what it said last time, and at the very first login the raids that are open everywhere.
function Folders.Release()
  local now = BN.Week.Release()

  if now and BN.db.atlasrelease ~= now then
    BN.db.atlasrelease = now
  end

  return now or BN.db.atlasrelease or 1
end

-- the raids of the tour, in the order in which they open
local function Raids(folder)
  local list, release = {}, Folders.Release()

  for index, raids in ipairs(BN.Drops.RAIDS) do
    for _, id in ipairs(index <= release and raids or {}) do
      if BN.RAIDS[id] and not (folder.without and folder.without[id]) then
        list[#list + 1] = id
      end
    end
  end

  return list
end

-- What a place of the map is as a bookmark, or nil when it can't be one
function Folders.Of(pin)
  if not pin then
    return nil
  elseif pin.kind then
    return { [pin.kind] = pin.key }     -- a whole map
  elseif pin.stone then
    return { stone = pin.stone.id }
  elseif pin.zone then
    return { zone = pin.zone.key }
  elseif pin.hall then
    return { door = pin.hall }
  elseif pin.spot then
    return { map = pin.spot.map, x = BN.Round(pin.spot.x), y = BN.Round(pin.spot.y), name = pin.translate and BN.Tongue(pin.name) or pin.name, layer = pin.layer }
  end
end

local KINDS = { "stone", "door", "zone", "hall", "land", "map", "x", "y" }

local function Same(one, other)
  for _, kind in ipairs(KINDS) do
    if one[kind] ~= other[kind] then
      return false
    end
  end

  return true
end

local function ZoneBy(key)
  for _, zone in pairs(BN.ZONES) do
    if zone.key == key then
      return zone
    end
  end
end

-- The waystone for a door: its own one, or the nearest that you have, or the nearest at all
local function StoneAt(id, spot)
  local own = BN.GATES[id] and BN.StoneById(BN.GATES[id])

  if own then
    return own
  end

  local best, _, other = BN.StoneNear(spot)

  return best or other
end

-- Everything about a bookmark: { name, layer, view, spot, stone, pin = what it is on the map when nothing else is there }. nil for what this version doesn't know.
function Folders.Read(place)
  if place.stone then
    local stone = BN.StoneById(place.stone)

    return stone and { name = stone.short, layer = "stones", view = Atlas.Zone(stone.zone), spot = stone, stone = stone }
  elseif place.door then
    local raid, dungeon = BN.RAIDS[place.door], BN.DUNGEONS[place.door]
    local one = raid or dungeon

    if not one then
      return nil
    end

    local from = raid and 2 or 3
    local spot = { map = one[from], x = one[from + 1], y = one[from + 2] }
    local zone = BN.ZoneAt(spot.map, spot.x, spot.y)

    spot.zone = zone

    return { name = one[1], layer = "doors", view = Atlas.Zone(zone) or Atlas.LandOf(spot.map), spot = spot, stone = StoneAt(place.door, spot), raid = raid ~= nil }
  elseif place.zone then
    local zone = ZoneBy(place.zone)

    return zone and { name = zone.name, view = Atlas.Zone(zone) }
  elseif place.hall or place.land then
    local view = place.hall and Atlas.Hall(place.hall) or place.land and Atlas.Land(place.land)

    return view and { name = view.name, view = view }
  elseif place.map and place.x and place.y then
    local zone = BN.ZoneAt(place.map, place.x, place.y)

    return { name = place.name or "", layer = Atlas.BY[place.layer] and place.layer or "pins", view = Atlas.Zone(zone) or Atlas.LandOf(place.map), spot = { map = place.map, x = place.x, y = place.y, zone = zone }, own = true }
  end
end

-- the place of a bookmark in a folder, or nil. In the tour a raid's waystone is there, too.
local function At(folder, place)
  for index, one in ipairs(folder.places) do
    if Same(one, place) then
      return index
    end
  end
end

local function Toured(folder, place)
  for _, id in ipairs(folder.tour and (place.stone or place.door) and Raids(folder) or {}) do
    if id == place.door or place.stone and BN.GATES[id] == place.stone then
      return id
    end
  end
end

-- is it in this folder, or without one in any of them?
function Folders.Has(place, folder)
  for _, one in ipairs(place and (folder and { folder } or Folders.List()) or {}) do
    if At(one, place) or Toured(one, place) then
      return true
    end
  end

  return false
end

-- Puts a place into a folder. Gives back whether it's in there now.
function Folders.Add(folder, place)
  -- a raid that somebody had taken out of the tour comes back to where it was
  if folder.tour and folder.without and place.door and folder.without[place.door] then
    folder.without[place.door] = nil
  end

  if not Folders.Has(place, folder) then
    if #folder.places >= PLACES then
      BN.Say("There's room for %d places in a folder. Take one out first.", PLACES)
      return false
    end

    folder.places[#folder.places + 1] = place
  end

  BN.Changed()

  return true
end

function Folders.Remove(folder, place)
  local index, raid = At(folder, place), Toured(folder, place)

  if index then
    remove(folder.places, index)
  end

  while raid do
    folder.without = folder.without or {}
    folder.without[raid] = true
    raid = Toured(folder, place)
  end

  BN.Changed()
end

-- a name without what the game would take for a color or a picture
local function Clean(text)
  text = strtrim((gsub(gsub(text or "", "[|\r\n]", ""), "%s+", " ")))

  return text ~= "" and text or nil
end

function Folders.Make(name)
  local list = Folders.List()

  name = Clean(name)

  if not name then
    return nil
  elseif #list >= FOLDERS then
    BN.Say("That's %d folders already. Delete one first.", FOLDERS)
    return nil
  end

  local folder = { name = name, places = {} }

  list[#list + 1] = folder
  BN.Changed()

  return folder
end

-- of a folder, or of a place with a name of its own
function Folders.Rename(one, name)
  name = Clean(name)

  if name then
    one.name = name
    BN.Changed()
  end
end

function Folders.Delete(folder)
  for index, one in ipairs(Folders.List()) do
    if one == folder then
      remove(BN.db.atlasfolders, index)
      BN.Changed()
      return
    end
  end
end

local function Toured_()
  for _, folder in ipairs(Folders.List()) do
    if folder.tour then
      return folder
    end
  end
end

-- the World Tour as it comes, for whoever has deleted it
function Folders.Back()
  if not Toured_() then
    insert(Folders.List(), 1, Tour())
    BN.Changed()
  end
end

-- The rows: each folder, and below it what's in it. order = those that can be moved, and each of them knows its place there.
function Folders.Rows()
  local rows, order = {}, {}

  local function Row(row, moves)
    rows[#rows + 1] = row

    if moves then
      order[#order + 1] = row
      row.place_ = #order
    end
  end

  for _, folder in ipairs(Folders.List()) do
    local head = { folder = folder, head = true, name = Folders.Name(folder), many = 0 }

    Row(head, true)

    for _, id in ipairs(folder.tour and Raids(folder) or {}) do
      head.many = head.many + 1

      if not folder.closed then
        Row({ folder = folder, place = { door = id }, fixed = true })
      end
    end

    for _, place in ipairs(folder.places) do
      head.many = head.many + 1

      if not folder.closed then
        Row({ folder = folder, place = place }, true)
      end
    end
  end

  if not Toured_() then
    rows[#rows + 1] = { back = true }
  end

  return rows, order
end

-- One of them goes to where another one is: a folder among the folders, or a place, also into another folder
function Folders.Move(from, to)
  local _, order = Folders.Rows()
  local one = remove(order, from)

  if not one then
    return
  end

  insert(order, to, one)

  if one.head then
    local list = {}

    for _, row in ipairs(order) do
      if row.head then
        list[#list + 1] = row.folder
      end
    end

    BN.db.atlasfolders = list
    BN.Changed()
    return
  end

  -- the folder that it's in now, and what's right above it there
  local folder, above

  for index = to - 1, 1, -1 do
    local row = order[index]

    above = above or not row.head and row.place or nil

    if row.head then
      folder = row.folder
      break
    end
  end

  folder = folder or order[2] and order[2].head and order[2].folder or one.folder

  if folder ~= one.folder and (At(folder, one.place) or #folder.places >= PLACES) then
    return
  end

  remove(one.folder.places, At(one.folder, one.place))
  insert(folder.places, above and At(folder, above) + 1 or folder.closed and #folder.places + 1 or 1, one.place)
  BN.Changed()
end

-- The left side of the map, while "Bookmarks" is chosen there. page: what the map does for it, { Show(read), Lead(read), Leading(spot) }

local part, page, list
local asks                              -- what the line for a name is for: { folder } or { place } for another name, or { put = place } for a new folder with that in it
local fresh                             -- a folder that has just been made: the list goes to where it is
local chosen                            -- the bookmark that's been clicked last

local KINDWORDS = { waystone = true, raid = true, dungeon = true, map = true }

local function Ask(what, name)
  asks = what
  part.newname:Write(name or "")
  part.newname:SetFocus()
  BN.Changed()
end

local function Answer(text)
  local what = asks

  asks = nil

  if what and what.rename then
    Folders.Rename(what.rename, text)
  else
    local folder = Folders.Make(text)

    fresh = folder

    if folder and what and what.put then
      Folders.Add(folder, what.put)
    end
  end

  part.newname:Write("")
  part.newname:ClearFocus()
  BN.Changed()
end

local function Delete(folder)
  if #folder.places == 0 then
    Folders.Delete(folder)
    return
  end

  UI.Ask({ false, "Delete this folder?" }, BN.Speak("%s and its bookmarks are deleted. The places stay on the map.", Folders.Name(folder)), "Delete it", function() Folders.Delete(folder) end, "Keep it", true)
end

local function Lead(row)
  if page.Leading(row.read.stone) then
    BN.SetMode(nil)
  else
    page.Lead(row.read.stone)
  end
end

local function Menu(owner, row)
  local lines = {}

  local function Line(key, words, tip, apart)
    lines[#lines + 1] = { key, words, tip, apart = apart }
  end

  if row.head then
    Line("rename", "Rename")

    if row.folder.tour and next(row.folder.without or {}) then
      Line("all", "All open raids again", "Those that you've taken out of it come back.")
    end

    Line("delete", "Delete", nil, true)
  else
    if row.read.own then
      Line("rename", "Rename")
    end

    Line("out", "Take it out of this folder")
  end

  function owner.set(key)
    if key == "rename" then
      Ask({ rename = row.head and row.folder or row.place }, row.head and Folders.Name(row.folder) or row.read.name)
    elseif key == "all" then
      row.folder.without = nil
    elseif key == "delete" then
      Delete(row.folder)
    else
      Folders.Remove(row.folder, row.place)
    end

    BN.Changed()
  end

  UI.Menu(owner, lines)
end

local function Click(row, which, owner)
  if row.back then
    Folders.Back()
  elseif which == "RightButton" then
    Menu(owner, row)
  elseif row.head then
    row.folder.closed = not row.folder.closed or nil
  else
    local read = row.read

    chosen = row.place

    -- one that you don't have yet: there's nothing better to do with it than to go and get it
    if read.stone and not read.stone.open then
      page.Show({ view = Atlas.Zone(read.stone.zone), layer = "stones", spot = read.stone, name = read.stone.short })

      if not page.Leading(read.stone) then
        page.Lead(read.stone)
      end
    else
      page.Show(read)
    end
  end
end

-- what a bookmark says when the mouse is on it
local function Tip(row)
  if row.back then
    return "World Tour", "The folder with all open raids comes back."
  elseif row.head then
    return row.name, (row.folder.tour and BN.Tongue("The waystones for all raids that are open on your realm. When the next ones open, they're in here by themselves.") .. "\n\n" or "")
      .. BN.Tongue("Click: open or close. Right-click: rename or delete. Hold the mouse button down to move it.")
  end

  local read = row.read
  local stone = read.stone

  if stone and not stone.open then
    return row.name or read.name, (read.layer == "doors" and BN.Speak("Waystone: %s", stone.name) .. "\n" or "") .. BN.Tongue("You haven't found this waystone yet.") .. "\n\n" .. BN.Tongue("Click: Moophisto leads you there, and then you have it.")
  end

  return row.name or read.name, (stone and read.layer == "doors" and BN.Speak("Waystone: %s", stone.name) .. "\n\n" or "") .. BN.Tongue("Click: shows it on the map. Right-click: more.")
end

local function Build(row)
  row.shut = MooSkin.Fill(UI.Art(row, "Chevron", 5, -6, 9, 9), "faint")
  row.open = MooSkin.Fill(UI.Art(row, "Down", 5, -6, 9, 9), "ink")
  row.sign = UI.Art(row, "Places", 9, -5, 12, 12)
  row.name = UI.Line(row, "GameFontHighlightSmall", 18, -5, 140)
  row.many = UI.Line(row, "GameFontHighlightSmall", 140, -5, 26, "RIGHT")
  row.go = UI.Button(row, "Go", 130, -2, SIDE, function()
    local item = row.item
    local stone = item and item.read and item.read.stone

    if stone and stone.open then
      BN.Go(stone)
    elseif stone then
      if page.Leading(stone) then
        Lead(item)
      else
        Click(item, "LeftButton", row)
      end
    end

    BN.Changed()
  end, "quiet", LINE - 4)
  UI.Tip(row.go, function()
    local stone = row.item and row.item.read and row.item.read.stone

    return stone and (stone.open and "Teleport there" or page.Leading(stone) and "Stop" or "Lead me there")
  end, function()
    local stone = row.item and row.item.read and row.item.read.stone

    return stone and (stone.open and BN.Speak("To %s.", stone.name) or not page.Leading(stone) and "You haven't found this waystone yet. Click, and Moophisto leads you there.") or nil
  end)
end

local function Paint(row, item)
  local wide = row:GetWidth()
  local head = item.head or item.back
  local stone = item.read and item.read.stone
  local gray = stone and not stone.open

  UI.Show(row.shut, item.head and item.folder.closed)
  UI.Show(row.open, item.head and not item.folder.closed)
  UI.Show(row.sign, not head)
  UI.Show(row.many, item.head)
  UI.Show(row.go, stone)
  row.name:ClearAllPoints()
  row.name:SetPoint("TOPLEFT", head and 18 or 26, -5)
  row.name:SetWidth(wide - (head and 18 + 32 or 26 + (stone and SIDE + 6 or 6)))

  if item.back then
    row.name:SetText("Bring World Tour back")
  else
    BN.Verbatim(row.name, item.name or item.read.name)
  end

  MooSkin.Ink(row.name, (gray or item.back) and "faint" or "ink")

  if item.head then
    row.many:ClearAllPoints()
    row.many:SetPoint("TOPLEFT", wide - 32, -5)
    BN.Verbatim(row.many, tostring(item.many))
    MooSkin.Ink(row.many, "faint")
  elseif item.read then
    local place = (Atlas.BY[item.read.layer] or {})[3] or 15

    page.Cell(row.sign, place)
    row.sign:SetVertexColor(MooSkin.Tone(gray and "faint" or "soft"))
    row.sign:SetAlpha(gray and 0.6 or 1)
  end

  if stone then
    row.go:ClearAllPoints()
    row.go:SetPoint("TOPLEFT", wide - SIDE - 3, -2)
    row.go:Words(stone.open and "Go" or page.Leading(stone) and "Stop" or "Lead me")
  end
end

-- frame: the page. wide: the left side. high: where it begins. rows: so many lines
function Folders.Build(frame, its, hands, wide, high, rows)
  part, page = its, hands
  part.newname = UI.Input(frame, 0, -high, wide - 27, LETTERS, "Name of a new folder", nil, Answer)
  part.newname:HookScript("OnEscapePressed", function(self)
    asks = nil
    self:Write("")
    BN.Changed()
  end)
  part.newadd = UI.Button(frame, "", wide - 24, -high, 24, function() Answer(part.newname:GetText()) end, "quiet", 20)
  MooSkin.Fill(UI.Art(part.newadd, "Plus", 7, -5, 10), "ink")
  UI.Tip(part.newadd, function() return asks and asks.rename and "Rename" or "New folder" end, "Write a name at the left first. Enter does the same.")
  list = UI.List(frame, 0, -high - LINE, wide, rows, LINE, Build, Paint, Click)
  part.folders = list
  UI.Sortable(list, function(item) return item.place_ end, Folders.Move)
end

-- Two places with the same name in one folder: the kind of each behind it, or the zone when that's the same, too
local function Kind(read)
  return read.stone and read.layer == "stones" and "waystone" or read.raid and "raid" or read.layer == "doors" and "dungeon" or read.layer == nil and "map" or read.layer
end

local function Twins(rows)
  local names, kinds = {}, {}

  for _, row in ipairs(rows) do
    if row.read then
      local key = tostring(row.folder) .. row.read.name
      local more = key .. Kind(row.read)

      names[key], kinds[more] = (names[key] or 0) + 1, (kinds[more] or 0) + 1
    end
  end

  for _, row in ipairs(rows) do
    local read = row.read
    local key = read and tostring(row.folder) .. read.name

    if read and names[key] > 1 then
      local kind = Kind(read)
      local view = read.view

      if kinds[key .. kind] == 1 and (KINDWORDS[kind]) then
        row.name = read.name .. ", " .. BN.Tongue(kind)
      elseif view and view.name ~= read.name then
        row.name = read.name .. ", " .. view.name
      end
    end
  end
end

function Folders.Refresh(on)
  for _, name in ipairs({ "newname", "newadd", "folders" }) do
    UI.Show(part[name], on)
  end

  if not on then
    asks = nil
    return
  end

  part.newname.hint:SetText(asks and asks.rename and "The new name" or "Name of a new folder")
  Folders.Release()

  if not BN.Week.Release() then
    BN.Week.Ask()
  end

  local rows, shown = Folders.Rows(), {}

  list.selected = nil

  for _, row in ipairs(rows) do
    row.read = row.place and Folders.Read(row.place)
  end

  Twins(rows)

  for _, row in ipairs(rows) do
    if row.read or not row.place then
      row.tipTitle, row.tip = Tip(row)
      shown[#shown + 1] = row

      if row.place and chosen and (row.place == chosen or row.fixed and Same(row.place, chosen)) then
        list.selected = row
      end
    end
  end

  for index, row in ipairs(fresh and shown or {}) do
    if row.head and row.folder == fresh and (index < list.first or index > list.first + list.count - 2) then
      list:To(index - 1)
    end
  end

  fresh = nil
  list:Set(shown, "No folders yet.")
end

-- The folders for a place, each with a tick when it's in there. A click puts it in or takes it out. owner: the button
function Folders.Menu(owner, place, open)
  if not place then
    return
  end

  local lines = {}

  for index, folder in ipairs(Folders.List()) do
    lines[index] = { index, Folders.Name(folder), nil, Folders.Has(place, folder) }
  end

  lines[#lines + 1] = { "new", "New folder", "Write its name at the left, and this is the first thing in it.", false, apart = lines[1] ~= nil }

  function owner.set(key)
    local folder = Folders.List()[key]

    if folder then
      (Folders.Has(place, folder) and Folders.Remove or Folders.Add)(folder, place)
    else
      open()
      Ask({ put = place })
    end
  end

  UI.Menu(owner, lines)
end
