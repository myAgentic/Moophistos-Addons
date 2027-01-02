-- The page Moodex: every mount as a tile with its picture, and at the right the one that you've picked, bigger, with all ways to get it. What it knows is in Moodex.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Moodex, Stable = BN.UI, BN.Moodex, BN.Stable
local format, min = string.format, math.min

local LEFT, CARD = 410, 232             -- how wide the tiles and the card are
local AT = LEFT + 10
local COLUMNS, ROWS, TILE = 4, 3, 106   -- the tiles: how many, and how high one is
local TOP = 56                          -- where they begin
local HIGH = TOP + ROWS * TILE          -- the card ends where they do
local GAP = 4                           -- around the stage on a tile
local PAD = 12                          -- around what's in the card
local PIC = 136                         -- how high the big stage is
local WAY = PIC + 72                    -- where the card says how to get it
local WIDE = CARD - 2 * PAD             -- how wide the words in the card are
local ODDS = 58                         -- and the number at the right of them, how often it drops
local ROUND = math.pi * 2               -- it turns around once, and then it stands still
local SHOE = 27                         -- the horseshoe among the simple icons: it means that a mount is yours
local TRIES, EVERY = 6, 0.8             -- so often it asks for a picture that the game doesn't have yet, and seconds in between
local WHICH = { { "all", "All", 36 }, { "mine", "Caught 'em", 70 }, { "missing", "Missing", 66 } }
local WAYS = { { "all", "All kinds" }, { "fly", "Flying" }, { "walk", "Ground" } }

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

-- A picture. The game has to ask the server first for a creature that it has never seen, so it tries again a few times. none: shows up when there's still nothing. turns: it turns around once, and after that with the mouse.
local function Model(parent, x, y, wide, high, none, turns)
  local model = CreateFrame("PlayerModel", nil, parent)
  local since, tries, left = 0, 0, 0

  model:SetPoint("TOPLEFT", x, y)
  model:SetWidth(wide)
  model:SetHeight(high)
  model.facing = 0.6
  model:EnableMouse(turns and true or false)

  local function There(self)
    local ok, file = pcall(self.GetModel, self)

    return ok and type(file) == "string" and file ~= ""
  end

  local function Turn(self, elapsed)
    if self.from then
      local now = GetCursorPosition()

      self.facing, self.from, left = self.facing + (now - self.from) * 0.012, now, 0
      self:SetFacing(self.facing)
    elseif left > 0 then
      local by = min(left, elapsed * 0.35)

      self.facing, left = self.facing + by, left - by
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

    -- it's there and stands still: nothing more to do in every picture that the game draws
    if not self.from and left <= 0 and (tries >= TRIES or not self.creature) then
      self:SetScript("OnUpdate", nil)
    end
  end

  if turns then
    model:SetScript("OnMouseDown", function(self)
      self.from = GetCursorPosition()
      self:SetScript("OnUpdate", Turn)
    end)
    model:SetScript("OnMouseUp", function(self) self.from = nil end)
  end

  function model:Put(creature)
    if self.creature ~= creature then
      self.creature, since, tries, left = creature, 0, 0, turns and ROUND or 0
      none:Hide()
      self:ClearModel()

      if creature then
        self:SetCreature(creature)
        self:SetFacing(self.facing)
        self:SetScript("OnUpdate", Turn)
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

-- the horseshoe of one that's yours. The others have none.
local function Shoe(parent, x, y, size)
  return MooSkin.Fill(UI.Flat(parent, SHOE, x, y, size, "ARTWORK"), "goldink")
end

-- where a mount stands: bright enough for a black one, dark enough for a white one
local function Stage(frame)
  return MooSkin.Fill(UI.Soft(frame, "BORDER", 6), "raised")
end

local function Tile(tile)
  local wide = tile:GetWidth()
  local stage = CreateFrame("Frame", nil, tile)

  -- Behind the whole tile, and the stage lies on it. The grid only shows and hides it.
  tile.chosen = UI.Picked(tile, "BACKGROUND", TILE, true)
  tile.chosen:Hide()
  stage:SetPoint("TOPLEFT", GAP, -GAP)
  stage:SetWidth(wide - 2 * GAP)
  stage:SetHeight(72)
  Stage(stage)
  tile.no = UI.Line(stage, "GameFontHighlightSmall", 6, -4, 40)
  MooSkin.Ink(tile.no, "soft")
  tile.shoe = Shoe(stage, wide - 2 * GAP - 20, -3, 15)
  tile.icon = UI.Icon(stage, (wide - 2 * GAP - 28) / 2, -28, 28)
  tile.icon:Hide()
  tile.model = Model(stage, 2, -17, wide - 2 * GAP - 4, 53, tile.icon)
  tile.name = UI.Label(tile, "GameFontHighlightSmall", GAP, -78, wide - 2 * GAP, "CENTER")
  tile.name:SetHeight(26)
  tile.name:SetJustifyV("MIDDLE")
end

local function Paint(tile, one)
  local mine = Moodex.Mine(one)

  tile.no:SetText(Number(one))
  UI.Show(tile.shoe, mine)
  BN.Verbatim(tile.name, one.name)
  MooSkin.Ink(tile.name, (mine or one == mount) and "ink" or "soft")
  tile.icon:SetTexture(one.icon)
  tile.model:Put(one.creature)
end

local function Kinds()
  local list = { { "all", "All sources" } }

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

-- does he lead to this place right now?
local leads                             -- where he was sent from here

local function Leads()
  return leads ~= nil and leads == place and BN.Mode() == "lead"
end

-- the card at the right: a stage, its name, what it can do, and under a thin line how to get it
local function Card(card)
  local stage = CreateFrame("Frame", nil, card)

  stage:SetPoint("TOPLEFT", 8, -8)
  stage:SetWidth(CARD - 16)
  stage:SetHeight(PIC)
  Stage(stage)

  local pool = stage:CreateTexture(nil, "ARTWORK")

  pool:SetPoint("TOPLEFT", 12, -PIC + 62)
  pool:SetWidth(CARD - 40)
  pool:SetHeight(56)
  MooSkin.Fill(MooSkin.Flat(pool, BN.ART .. "Pool"), "high")
  part.stage = stage
  part.model = Model(stage, 4, -6, CARD - 24, PIC - 10, { Hide = function() part.none:Hide() end, Show = function() part.none:Show() end }, true)

  -- what has to lie in front of the mount
  local front = CreateFrame("Frame", nil, stage)

  front:SetAllPoints()
  front:SetFrameLevel(part.model:GetFrameLevel() + 2)
  part.no = UI.Line(front, "GameFontHighlightSmall", 8, -7, 60)
  MooSkin.Ink(part.no, "soft")
  part.shoe = Shoe(front, CARD - 16 - 27, -6, 20)
  part.none = UI.Label(front, "GameFontHighlightSmall", 16, -54, CARD - 48, "CENTER")
  MooSkin.Ink(part.none, "soft")
  part.none:SetText("The game has no picture of it yet. It comes when you've seen one.")
  part.none:Hide()

  part.name = UI.Line(card, "GameFontNormalLarge", PAD, -PIC - 14, WIDE)
  part.facts = UI.Label(card, "GameFontHighlightSmall", PAD, -PIC - 33, WIDE)
  MooSkin.Ink(part.facts, "soft")
  part.hair = card:CreateTexture(nil, "ARTWORK")
  part.hair:SetPoint("TOPLEFT", PAD, -PIC - 67)
  part.hair:SetWidth(WIDE)
  part.hair:SetHeight(1)
  MooSkin.Hair(part.hair, true)
  MooSkin.Fill(part.hair, "line")

  part.ways = UI.Drop(card, PAD, -WAY, WIDE, Ways, function() return Index(mount and Moodex.Sources(mount) or {}, source) end, function(value)
    source = Moodex.Sources(mount)[value]
    place = Moodex.Places(source)[1]
  end, 20)
  UI.Tip(part.ways, "How to get it", "There's more than one way to this one.")
  part.kindof = UI.Line(card, "GameFontNormal", PAD, -WAY - 2, WIDE)
  part.words = UI.Label(card, "GameFontHighlightSmall", PAD, -WAY - 20, WIDE)
  MooSkin.Ink(part.words, "soft")
  part.odds = UI.Line(card, "GameFontNormalLarge", CARD - PAD - ODDS, -WAY, ODDS, "RIGHT")
  part.chance = UI.Line(card, "GameFontHighlightSmall", CARD - PAD - ODDS, -WAY - 18, ODDS, "RIGHT")
  part.chance:SetText("Chance")
  MooSkin.Ink(part.chance, "soft")
  part.places = UI.Drop(card, PAD, -HIGH + 76, WIDE, Places, function() return Index(source and Moodex.Places(source) or {}, place) end, function(value) place = Moodex.Places(source)[value] end, 20)
  UI.Tip(part.places, "Where", function() return (place and (place.who and place.who .. "\n" or "") .. place.name .. "\n\n" or "") .. BN.Tongue("The nearest one is on top.") end)
  part.said = UI.Line(card, "GameFontHighlightSmall", PAD, -HIGH + 53, WIDE)
  part.hover = CreateFrame("Frame", nil, card)
  part.hover:SetPoint("TOPLEFT", PAD, -HIGH + 55)
  part.hover:SetWidth(WIDE)
  part.hover:SetHeight(16)
  part.hover:EnableMouse(true)
  UI.Tip(part.hover, "Is it like that on Ebonhold?", function() return part.more end)
  part.go = UI.Button(card, "Lead me there", PAD, -HIGH + 36, 120, function()
    if Leads() then
      BN.SetMode(nil)
    elseif place then
      BN.Lead.Begin({ map = place.map, x = place.x, y = place.y, zone = place.zone, stone = place.stone }, mount.name)
      leads = place
      BN.CloseWindow()
    end
  end, "main", 26)
  UI.Tip(part.go, "Lead me there", "Moophisto leads you to whoever has it, or to the door of the dungeon.")
  part.ride = UI.Button(card, "Ride it", PAD + 126, -HIGH + 36, WIDE - 126, function()
    local mine = mount and Moodex.Mine(mount)

    if mine then
      Stable.Call(mine)
    end
  end, "plain", 26)
end

function page.build(frame)
  part.search = UI.Input(frame, 0, -1, 112, 30, "Name or place", function(text)
    want.words = text
    Anew()
    BN.Changed()
  end)
  part.which = UI.Choice(frame, 118, 0, WHICH, function() return want.which end, function(value)
    want.which = value
    Anew()
  end, 22)
  -- it ends where the last stage does
  part.bar = UI.Meter(frame, LEFT - 108, 1, 108)
  part.bar:EnableMouse(true)
  UI.Tip(part.bar, "Your Moodex", "Yours, out of all that this character can have. Those that nobody gets any more only count when they're yours.")
  part.kind = UI.Drop(frame, 0, -28, 130, Kinds, function() return want.kind or "all" end, function(value)
    want.kind = value ~= "all" and value or nil
    Anew()
  end, 22)
  part.way = UI.Drop(frame, 138, -28, 96, WAYS, function() return want.way or "all" end, function(value)
    want.way = value ~= "all" and value or nil
    Anew()
  end, 22)
  part.me = UI.Tick(frame, "Only those for me", 246, -30, LEFT - 246, function(on)
    want.me = on
    Anew()
  end)
  UI.Tip(part.me, "Only those for me", "Leaves out those that only the other side or another class can have.")

  -- the stages begin where the field above them does
  part.grid = UI.Grid(frame, -GAP, -TOP + GAP, LEFT + GAP, COLUMNS, ROWS, TILE, Tile, Paint, function(one, button)
    Pick(one)

    if button == "RightButton" and Moodex.Mine(one) then
      Stable.Call(Moodex.Mine(one))
    end
  end)
  MooSkin.Ink(part.grid.empty, "soft")
  part.card = UI.Box(frame, AT, 0, CARD, HIGH)
  Card(part.card)
  part.void = UI.Empty(frame, AT + CARD, HIGH - TOP, 18)
  part.void:SetPoint("TOPLEFT", 0, -TOP)
end

local HOW = { g = "Ground mount", f = "Flies", b = "Flies, and runs where one can't", s = "Faster in the water" }

local function Facts(one)
  local list = { BN.Tongue(HOW[one.how]) }

  if (one.speed or 0) > 0 then
    list[1] = list[1] .. ", +" .. one.speed .. "%"
  end

  -- from which level on doesn't matter to somebody who can't have it at all
  if not Moodex.Fits(one) then
    list[2] = UI.EMBER .. BN.Tongue(one.side == "A" and "Only for the Alliance" or one.side == "H" and "Only for the Horde" or "Only for another class") .. "|r"
  elseif (one.level or 0) > 1 then
    list[2] = BN.Speak("From level %d on", one.level)
  end

  return table.concat(list, "\n")
end

-- what Ebonhold's own list says: in a few words, the whole of it for the tooltip, and its color
local function Said(one)
  if one.own then
    return "The original game doesn't have it", "It's in Ebonhold's list or in yours, and the original game doesn't have it.", "ink"
  end

  local there, words, gone = Stable.Listed("mounts", one.id)

  if there == nil then
    return "From the original game, may be different here", "All of this is how it was in the original game. Ebonhold can have changed it, and its own list isn't there right now.", "soft"
  elseif not there then
    return "Maybe not on Ebonhold", "All of this is how it was in the original game. Ebonhold's own list doesn't have this mount, so maybe nobody can get it here.", "warn"
  end

  local text = words and BN.Tongue("Ebonhold's own list says:") .. "\n" .. words or BN.Tongue("It's in Ebonhold's own list, which doesn't say where it comes from.")

  return gone and "Gone, says Ebonhold's list" or "In Ebonhold's list, too", text .. "\n\n" .. BN.Tongue("Prices and chances are those of the original game."), gone and "warn" or "soft"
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
  part.bar:Set(all > 0 and have / all or 0, BN.Speak("%d of %d caught", have, all))
  part.grid.selected = mount
  part.grid:Set(list, "", top)
  top = false

  -- with nothing to show there's no card either
  local first = want.which == "mine" and want.words == ""

  part.void:Set(not list[1] and (first and "You haven't caught one like that yet." or "Nothing found. Try other words.") or nil, first and "Show what's missing", first and function()
    want.which = "missing"
    Anew()
  end)
  UI.Show(part.grid, list[1])
  UI.Show(part.card, list[1])

  for _, name in ipairs({ "stage", "name", "facts", "hair", "words", "said", "hover", "go" }) do
    UI.Show(part[name], mount)
  end

  local ways = Ways()
  local places = source and Moodex.Places(source) or {}

  -- how often it drops stands large at the right, and the line next to it gets narrower
  local chance = source and source.chance
  local room = WIDE - (chance and ODDS + 8 or 0)

  UI.Show(part.ways, ways[2])
  UI.Show(part.kindof, mount and not ways[2])
  UI.Show(part.places, places[2] or places[1] and source.spots[1])
  UI.Show(part.odds, chance)
  UI.Show(part.chance, chance)
  part.ways:Wide(room)
  part.kindof:SetWidth(room)
  part.words:SetPoint("TOPLEFT", PAD, -WAY - (chance and 31 or 20))
  UI.Show(part.ride, mount and Moodex.Mine(mount))
  part.model:Put(mount and mount.creature)

  if mount then
    local mine = Moodex.Mine(mount)

    part.no:SetText(Number(mount))
    UI.Show(part.shoe, mine)
    BN.Verbatim(part.name, mount.name)
    part.facts:SetText(Facts(mount))
    part.ways:Refresh()
    part.places:Refresh()
    part.kindof:SetText(source and Word(source.kind) or Word("X"))
    part.words:SetText(source and Moodex.Words(source, place, true) or mount.source or BN.Tongue("Nobody has written down where it comes from."))

    local said, more, tone = Said(mount)

    part.said:SetText(said)
    MooSkin.Ink(part.said, tone)
    part.more = more
    -- one that's yours can be had here, whatever a list says
    UI.Show(part.said, not mine)
    UI.Show(part.hover, not mine)
    part.odds:SetText(chance and chance .. "%" or "")
    part.go:Wide(mine and 120 or WIDE, 26)
    -- golden is what comes next: the way there when you can get it, or the saddle once it's yours
    part.go:Usable(place ~= nil)
    UI.Go(part.go, Leads(), not mine and Moodex.Fits(mount) and tone ~= "warn")

    if mine then
      part.ride:Look(mine.on and "plain" or "main")
      part.ride:Words(mine.on and "Dismount" or "Ride it")
    end
  else
    part.none:Hide()
  end

  local gone = 0

  for _, one in ipairs(list) do
    gone = gone + (Moodex.Gone(one) and not Moodex.Mine(one) and 1 or 0)
  end

  BN.HeadLine(gone > 0 and BN.Speak("%d shown, %d no longer obtainable", #list, gone) or BN.Speak("%d shown", #list))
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
