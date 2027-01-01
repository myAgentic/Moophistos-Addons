-- The page Moodex: every mount as a tile with its picture, and at the right the one that you've picked, bigger, with all ways to get it. What it knows is in Moodex.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Moodex, Stable = BN.UI, BN.Moodex, BN.Stable
local format = string.format

local LEFT, CARD = 410, 232             -- how wide the tiles and the card are
local AT = LEFT + 10
local COLUMNS, ROWS, TILE = 4, 3, 104   -- the tiles: how many, and how high one is
local TOP = 54                          -- where they begin
local HIGH = TOP + ROWS * TILE + 4
local PIC = 138                         -- how high the big picture is
local SHOE = 27                         -- the horseshoe among the simple icons: gold for a mount that's yours
local TRIES, EVERY = 6, 0.8             -- so often it asks for a picture that the game doesn't have yet, and seconds in between
local WHICH = { { "all", "All", 36 }, { "mine", "Caught 'em", 70 }, { "missing", "Missing", 66 } }
local WAYS = { { "all", "Flying or not" }, { "fly", "Flying" }, { "walk", "Ground" } }

local page = { name = "moodex", title = "Moodex", plain = "gotta mount 'em all", moo = 18, hat = "HatRoutes", tip =
  "Every mount that there is, with its picture and how to get it. Gotta mount 'em all!" }

local part = {}
local want = { words = "", which = "all", me = true }
local mount, source, place              -- what's picked
local top

local function Anew()
  top = true
end

local function Pick(one)
  if one ~= mount then
    mount = one
    source = one and Moodex.Sources(one)[1] or nil
    place = source and Moodex.Places(source)[1] or nil
  end
end

-- A picture. The game has to ask the server first for a creature that it has never seen, so it tries again a few times. none: shows up when there's still nothing. turns: it turns by itself, and with the mouse.
local function Model(parent, x, y, wide, high, none, turns)
  local model = CreateFrame("PlayerModel", nil, parent)
  local since, tries = 0, 0

  model:SetPoint("TOPLEFT", x, y)
  model:SetWidth(wide)
  model:SetHeight(high)
  model.facing = 0.6
  model:EnableMouse(turns and true or false)

  if turns then
    model:SetScript("OnMouseDown", function(self) self.from = GetCursorPosition() end)
    model:SetScript("OnMouseUp", function(self) self.from = nil end)
  end

  local function There(self)
    local ok, file = pcall(self.GetModel, self)

    return ok and type(file) == "string" and file ~= ""
  end

  model:SetScript("OnUpdate", function(self, elapsed)
    if self.from then
      local now = GetCursorPosition()

      self.facing, self.from = self.facing + (now - self.from) * 0.012, now
      self:SetFacing(self.facing)
    elseif turns then
      self.facing = self.facing + elapsed * 0.35
      self:SetFacing(self.facing)
    end

    if tries < TRIES and self.creature then
      since = since + elapsed

      if since >= EVERY then
        since = 0

        if There(self) then
          tries = TRIES
        else
          tries = tries + 1
          self:SetCreature(self.creature)
          UI.Show(none, tries == TRIES)
        end

        self:SetFacing(self.facing)
      end
    end
  end)

  function model:Put(creature)
    if self.creature ~= creature then
      self.creature, since, tries = creature, 0, 0
      none:Hide()
      self:ClearModel()

      if creature then
        self:SetCreature(creature)
        self:SetFacing(self.facing)
      end
    end
  end

  -- a window that was closed forgets what stood in it
  model:SetScript("OnShow", function(self)
    local creature = self.creature

    self.creature = nil
    self:Put(creature)
  end)

  return model
end

local function Number(one)
  return format("#%03d", one.no)
end

local function Shoe(art, one)
  local mine = Moodex.Mine(one)

  art:SetVertexColor(mine and 1 or 0.3, mine and 0.78 or 0.26, mine and 0.3 or 0.33)
end

local function Tile(tile)
  tile.back = UI.Fill(tile, 1, 0.9, 1, 0.035, "BACKGROUND")
  tile.back:ClearAllPoints()
  tile.back:SetPoint("TOPLEFT", 2, -2)
  tile.back:SetPoint("BOTTOMRIGHT", -2, 2)
  tile.no = UI.Line(tile, "GameFontHighlightSmall", 6, -5, 50)
  tile.no:SetTextColor(0.66, 0.6, 0.68)
  tile.shoe = UI.Flat(tile, SHOE, 80, -4, 14, "ARTWORK")
  tile.icon = UI.Icon(tile, 36, -38, 28)
  tile.icon:Hide()
  tile.model = Model(tile, 4, -16, 92, 60, tile.icon)
  tile.name = UI.Label(tile, "GameFontHighlightSmall", 4, -76, 92, "CENTER")
  tile.name:SetHeight(26)
  tile.name:SetJustifyV("MIDDLE")
end

local function Paint(tile, one)
  local mine = Moodex.Mine(one)

  tile.no:SetText(Number(one))
  Shoe(tile.shoe, one)
  BN.Verbatim(tile.name, one.name)
  tile.name:SetTextColor(mine and 1 or 0.72, mine and 0.83 or 0.67, mine and 0.45 or 0.74)
  tile.icon:SetTexture(one.icon)
  tile.model:Put(one.creature)
end

local function Kinds()
  local list = { { "all", "From anywhere" } }

  for _, kind in ipairs(Moodex.KINDS) do
    list[#list + 1] = kind
  end

  return list
end

local function Word(letter)
  for _, kind in ipairs(Moodex.KINDS) do
    if kind[1] == letter then
      return kind[2]
    end
  end
end

-- the ways to get it, for the menu
local function Ways()
  local list = {}

  for index, one in ipairs(mount and Moodex.Sources(mount) or {}) do
    list[index] = { index, Word(one.kind) }
  end

  return list
end

local function Places()
  local list = {}

  for index, one in ipairs(source and Moodex.Places(source) or {}) do
    -- without the coordinates, there's no room for them. They're in the tooltip.
    list[index] = { index, one.who and format("%s, %s", one.who, one.name:match("^(.-) [%d.]+, [%d.]+$") or one.name) or one.name }
  end

  return list
end

local function Index(list, what)
  for index, one in ipairs(list) do
    if one == what then
      return index
    end
  end

  return 1
end

function page.build(frame)
  part.search = UI.Input(frame, 0, -2, 130, 30, "Name or place", function(text)
    want.words = text
    Anew()
    BN.Changed()
  end)
  part.which = UI.Choice(frame, 138, 0, WHICH, function() return want.which end, function(value)
    want.which = value
    Anew()
  end, 22)
  part.bar = UI.Bar(frame, LEFT - 90, -3, 90, 16, 0.78, 0.56, 0.2)
  part.bar:EnableMouse(true)
  UI.Tip(part.bar, "Your Moodex", "Yours, out of all that this character can have. Those that nobody gets any more only count when they're yours.")
  part.kind = UI.Drop(frame, 0, -27, 130, Kinds, function() return want.kind or "all" end, function(value)
    want.kind = value ~= "all" and value or nil
    Anew()
  end, 22)
  part.way = UI.Drop(frame, 138, -27, 96, WAYS, function() return want.way or "all" end, function(value)
    want.way = value ~= "all" and value or nil
    Anew()
  end, 22)
  part.me = UI.Tick(frame, "Only those for me", 244, -28, LEFT - 244, function(on)
    want.me = on
    Anew()
  end)
  UI.Tip(part.me, "Only those for me", "Leaves out those that only the other side or another class can have.")

  local box = UI.Box(frame, 0, -TOP, LEFT, ROWS * TILE + 4)

  part.grid = UI.Grid(box, 2, -2, LEFT - 3, COLUMNS, ROWS, TILE, Tile, Paint, function(one, button)
    Pick(one)

    if button == "RightButton" and Moodex.Mine(one) then
      Stable.Call(Moodex.Mine(one))
    end
  end)

  local card = UI.Box(frame, AT, 0, CARD, HIGH, 0.85, 0.4)

  part.card = card
  part.none = UI.Label(card, "GameFontHighlightSmall", 14, -60, CARD - 28, "CENTER")
  part.none:SetTextColor(0.7, 0.65, 0.72)
  part.none:SetText("The game has no picture of it yet. It comes when you've seen one.")
  part.none:Hide()
  part.model = Model(card, 6, -6, CARD - 12, PIC, part.none, true)
  part.no = UI.Line(card, "GameFontHighlightSmall", 12, -10, 60)
  part.no:SetTextColor(0.66, 0.6, 0.68)
  part.shoe = UI.Flat(card, SHOE, CARD - 30, -8, 18, "ARTWORK")
  part.name = UI.Line(card, "GameFontNormal", 12, -PIC - 8, CARD - 24)
  part.name:SetTextColor(1, 0.83, 0.45)
  part.facts = UI.Label(card, "GameFontHighlightSmall", 12, -PIC - 24, CARD - 24)
  part.facts:SetTextColor(0.72, 0.67, 0.74)
  part.ways = UI.Drop(card, 12, -PIC - 52, CARD - 24, Ways, function() return Index(mount and Moodex.Sources(mount) or {}, source) end, function(value)
    source = Moodex.Sources(mount)[value]
    place = Moodex.Places(source)[1]
  end, 20)
  UI.Tip(part.ways, "How to get it", "There's more than one way to this one.")
  part.kindof = UI.Line(card, "GameFontNormalSmall", 12, -PIC - 56, CARD - 24)
  part.words = UI.Label(card, "GameFontHighlightSmall", 12, -PIC - 75, CARD - 24)
  part.places = UI.Drop(card, 12, -HIGH + 74, CARD - 24, Places, function() return Index(source and Moodex.Places(source) or {}, place) end, function(value) place = Moodex.Places(source)[value] end, 20)
  UI.Tip(part.places, "Where", function() return (place and (place.who and place.who .. "\n" or "") .. place.name .. "\n\n" or "") .. BN.Tongue("The nearest one is on top.") end)
  part.said = UI.Line(card, "GameFontHighlightSmall", 12, -HIGH + 48, CARD - 24)
  part.hover = CreateFrame("Frame", nil, card)
  part.hover:SetPoint("TOPLEFT", 12, -HIGH + 50)
  part.hover:SetWidth(CARD - 24)
  part.hover:SetHeight(16)
  part.hover:EnableMouse(true)
  UI.Tip(part.hover, "Is it like that on Ebonhold?", function() return part.more end)
  part.go = UI.Button(card, "Lead me there", 12, -HIGH + 34, 128, function()
    if place then
      BN.Lead.Begin({ map = place.map, x = place.x, y = place.y, zone = place.zone, stone = place.stone }, mount.name)
      BN.CloseWindow()
    end
  end, "main", 26)
  UI.Tip(part.go, "Lead me there", "Moophisto leads you to whoever has it, or to the door of the dungeon.")
  part.ride = UI.Button(card, "Ride it", 144, -HIGH + 34, CARD - 156, function()
    local mine = mount and Moodex.Mine(mount)

    if mine then
      Stable.Call(mine)
    end
  end, "plain", 26)
  part.empty = UI.Label(card, "GameFontHighlightSmall", 16, -150, CARD - 32, "CENTER")
  part.empty:SetTextColor(0.7, 0.65, 0.72)
end

local HOW = { g = "Ground mount", f = "Flies", b = "Flies, and runs where one can't", s = "Faster in the water" }

local function Facts(one)
  local list = { BN.Tongue(HOW[one.how]) }

  if (one.speed or 0) > 0 then
    list[1] = list[1] .. ", +" .. one.speed .. "%"
  end

  if (one.level or 0) > 1 then
    list[#list + 1] = BN.Speak("From level %d on", one.level)
  end

  if one.side and not Moodex.Fits(one) then
    list[#list + 1] = UI.EMBER .. BN.Tongue(one.side == "A" and "Only for the Alliance" or "Only for the Horde") .. "|r"
  elseif one.class and not Moodex.Fits(one) then
    list[#list + 1] = UI.EMBER .. BN.Tongue("Only for another class") .. "|r"
  end

  return table.concat(list, "\n", 1, math.min(2, #list)) .. (list[3] and ", " .. list[3] or "")
end

-- what Ebonhold's own list says, in a few words, and the whole of it for the tooltip
local function Said(one)
  if one.own then
    return UI.GOLD .. BN.Tongue("The original game doesn't have it") .. "|r", "It's in Ebonhold's list or in yours, and the original game doesn't have it."
  end

  local there, words, gone = Stable.Listed("mounts", one.id)

  if there == nil then
    return UI.GREY .. BN.Tongue("Nobody has checked it on Ebonhold") .. "|r", "All of this is how it was in the original game. Ebonhold can have changed it, and its own list isn't there right now."
  elseif not there then
    return UI.GREY .. BN.Tongue("Not in Ebonhold's list") .. "|r", "All of this is how it was in the original game. Ebonhold's own list doesn't have this mount, so maybe nobody can get it here."
  end

  local text = words and BN.Tongue("Ebonhold's own list says:") .. "\n" .. words or BN.Tongue("It's in Ebonhold's own list, which doesn't say where it comes from.")

  return gone and UI.EMBER .. BN.Tongue("Gone, says Ebonhold's list") .. "|r" or UI.GREEN .. BN.Tongue("In Ebonhold's list, too") .. "|r", text .. "\n\n" .. BN.Tongue("Prices and chances are those of the original game.")
end

function page.refresh()
  local have, all = Moodex.Count()
  local list = Moodex.Find(want)
  local there = false

  -- a new one is caught, and the list was made again: what was picked is another table then
  for _, one in ipairs(list) do
    if mount and one.id == mount.id then
      there = true

      if one ~= mount then
        Pick(one)
      end
    end
  end

  if not there then
    Pick(list[1])
  end

  part.which:Refresh()
  part.kind:Refresh()
  part.way:Refresh()
  part.me:Set(want.me)
  part.bar:Set(all > 0 and have / all or 0, format("%d / %d", have, all))
  part.grid.selected = mount
  part.grid:Set(list, want.which == "mine" and want.words == "" and "You haven't caught one like that yet." or "None like that. Try fewer words, or another choice above.", top)
  top = false

  for _, name in ipairs({ "model", "no", "shoe", "name", "facts", "words", "said", "hover", "go", "ride" }) do
    UI.Show(part[name], mount)
  end

  local ways = Ways()
  local places = source and Moodex.Places(source) or {}

  UI.Show(part.ways, ways[2])
  UI.Show(part.kindof, mount and not ways[2])
  UI.Show(part.places, places[2] or places[1] and source.spots[1])
  part.empty:SetText(mount and "" or "Pick one at the left.")
  part.model:Put(mount and mount.creature)

  if mount then
    local mine = Moodex.Mine(mount)

    part.no:SetText(Number(mount))
    Shoe(part.shoe, mount)
    BN.Verbatim(part.name, mount.name)
    part.facts:SetText(Facts(mount))
    part.ways:Refresh()
    part.places:Refresh()
    part.kindof:SetText(source and Word(source.kind) or Word("X"))
    part.words:SetText(source and Moodex.Words(source, place) or mount.source or BN.Tongue("Nobody has written down where it comes from."))

    local said, more = Said(mount)

    part.said:SetText(said)
    part.more = more
    part.go:Usable(place ~= nil)
    part.ride:Words(not mine and "Not yours yet" or mine.on and "Get down" or "Ride it")
    part.ride:Usable(mine ~= nil)
  else
    part.none:Hide()
  end

  BN.HeadLine(BN.Speak("%d shown", #list))
end

-- more: what's looked for
function page.show(more)
  Anew()

  if more and more ~= "" then
    want.words, want.which, want.kind, want.way, want.me = tostring(more), "all", nil, nil, false
    mount = nil

    if part.search then
      part.search:Write(want.words)
    end
  end
end

-- what a walkthrough can point at
page.parts = function()
  return part
end

BN.Page(page)
