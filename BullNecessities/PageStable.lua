-- The page Moo's Stable: mounts and companions, each with a picture that turns and the place where it comes from, and the third tab is the prestige. What it knows is in Stable.lua and PagePrestige.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Stable = BN.UI, BN.Stable
local floor, min = math.floor, math.min
local format = string.format

local WIDE, HIGH = BN.WIDE, 422
local TOP = 34                          -- where the page below the tabs begins
local LEFT, CARD = 410, 232             -- how wide the tiles and the card are, the same as in the Moodex
local AT = LEFT + 10
local COLUMNS, ROWS, TILE = 4, 3, 106   -- the tiles: how many, and how high one is
local HERD = 28                         -- where they begin
local DEEP = HERD + ROWS * TILE         -- the card ends where they do
local GAP = 4                           -- around the stage on a tile
local PAD = 12                          -- around what's in the card
local PIC = 136                         -- how high the big stage is
local ROUND = math.pi * 2               -- it turns around once, and then it stands still
local TRIES, EVERY = 6, 0.8             -- so often it asks for a picture that the game doesn't have yet, and seconds in between
local SHOE = 27                         -- the horseshoe among the simple icons: that's how one marks those that one likes
local TABS = { { "mounts", "Mounts", 138 }, { "pets", "Companions", 138 }, { "prestige", "Prestige", 116 } }
local WHICH = { { "mine", "Mine", 50 }, { "missing", "Missing", 60 }, { "all", "All", 36 } }
local WAYS = { { "fly", "Flying", 56 }, { "walk", "Ground", 56 } }

local tab = "mounts"
local which, way, words = { mounts = "mine", pets = "mine" }, "all", ""
local picked = {}                       -- kind -> the one that's shown at the right
local part = {}
local top                               -- another list: it begins with its first line

local function Pets()
  return tab == "pets"
end

-- the one at the right: the one that was clicked, or the one that's here, or the first one of the list
local function Shown(list)
  local first

  for _, one in ipairs(list) do
    if one.id == picked[tab] then
      return one
    end

    first = not first and one.on and one or first
  end

  return first or list[1]
end

local knows = false                      -- has the game ever said that there is a picture? Otherwise it can't say that there's none.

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

    ok = ok and type(file) == "string" and file ~= ""
    knows = knows or ok

    return ok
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
          UI.Show(none, knows and tries == TRIES)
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

-- where one stands: bright enough for a black one, dark enough for a white one
local function Ground(parent, x, y, wide, high)
  local stage = CreateFrame("Frame", nil, parent)

  stage:SetPoint("TOPLEFT", x, y)
  stage:SetWidth(wide)
  stage:SetHeight(high)
  MooSkin.Fill(UI.Soft(stage, "BORDER", 6), "raised")

  return stage
end

-- The big stage at the top of a card, with its model and a soft pool under it. Moo's Zoo has the same one. stage.none is what it says without a picture.
function Stable.Stage(card, wide, high)
  local stage = Ground(card, 8, -8, wide - 16, high)
  local pool = stage:CreateTexture(nil, "ARTWORK")

  pool:SetPoint("TOPLEFT", 12, -high + 62)
  pool:SetWidth(wide - 40)
  pool:SetHeight(56)
  MooSkin.Fill(MooSkin.Flat(pool, BN.ART .. "Pool"), "high")

  -- the words lie on the stage, and not on the model: one of both is there
  stage.none = UI.Label(stage, "GameFontHighlightSmall", 16, -54, wide - 48, "CENTER")
  MooSkin.Ink(stage.none, "soft")
  stage.none:SetText("The game has no picture of it yet. It comes when you've seen one.")
  stage.none:Hide()
  stage.model = Model(stage, 4, -6, wide - 24, high - 10, stage.none, true)

  return stage
end

-- a thin line across a card
function Stable.Hair(card, y, wide)
  local hair = card:CreateTexture(nil, "ARTWORK")

  hair:SetPoint("TOPLEFT", PAD, y)
  hair:SetWidth(wide)
  hair:SetHeight(1)
  MooSkin.Hair(hair, true)

  return MooSkin.Fill(hair, "line")
end

-- One of your herd, or one that's missing. What it does stands in its corner, and only yours have the horseshoe.
local function Tile(tile)
  local wide = tile:GetWidth() - 2 * GAP
  local stage = Ground(tile, GAP, -GAP, wide, 72)

  -- behind the whole tile, and the stage lies on it. The grid only shows and hides it.
  tile.chosen = UI.Picked(tile, "BACKGROUND", TILE, true)
  tile.chosen:Hide()
  tile.icon = UI.Icon(stage, (wide - 28) / 2, -28, 28)
  tile.icon:Hide()
  tile.model = Model(stage, 2, -17, wide - 4, 53, tile.icon)
  tile.state = UI.Line(stage, "GameFontHighlightSmall", 6, -5, wide - 12)
  tile.name = UI.Label(tile, "GameFontHighlightSmall", GAP, -78, wide, "CENTER")
  tile.name:SetHeight(26)
  tile.name:SetJustifyV("MIDDLE")
  tile.like = CreateFrame("Button", nil, stage)
  tile.like:SetPoint("TOPLEFT", wide - 24, 0)
  tile.like:SetWidth(24)
  tile.like:SetHeight(24)
  tile.like:SetFrameLevel(tile.model:GetFrameLevel() + 2)
  tile.like.art = UI.Flat(tile.like, SHOE, 4, -3, 15, "ARTWORK")
  MooSkin.Fill(UI.Soft(tile.like, "HIGHLIGHT", 5), "veil")
  tile.like:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    Stable.Like(tile.item)
  end)
  UI.Tip(tile.like, "I like this one", "The random button and the macro only take those that have a horseshoe. Without any they take all that you have.")
  tile:RegisterForDrag("LeftButton")
  tile:SetScript("OnDragStart", function(self)
    if self.item and self.item.index then
      Stable.Take(self.item)
    end
  end)
end

local function Paint(tile, item)
  local like, mounts = Stable.Likes(item), item.kind == "mounts"

  tile.icon:SetTexture(item.icon)
  BN.Verbatim(tile.name, item.name)
  MooSkin.Ink(tile.name, (item.index or item == part.one) and "ink" or "soft")
  MooSkin.Ink(tile.state, item.on and "good" or "soft")
  tile.state:SetWidth(tile:GetWidth() - 2 * GAP - (item.index and 28 or 12))
  tile.state:SetText(item.on and (mounts and "you're on it" or "with you") or mounts and (Stable.Airs(item) and "flies" or "ground") or not item.index and "not yours yet" or "")
  UI.Show(tile.like, item.index)
  MooSkin.Fill(tile.like.art, like and "goldink" or "faint", like and 1 or 0.45)
  tile.model:Put(item.creature)
end

-- the card at the right: a stage, its name, what it can do, and under a thin line where it comes from
local function Card(box)
  local wide = CARD - 2 * PAD

  part.stage = Stable.Stage(box, CARD, PIC)
  part.model = part.stage.model
  part.name = UI.Line(box, "GameFontNormalLarge", PAD, -PIC - 14, wide)
  part.wing = UI.Line(box, "GameFontHighlightSmall", PAD, -PIC - 33, wide)
  MooSkin.Ink(part.wing, "soft")
  part.hair = Stable.Hair(box, -PIC - 54, wide)
  part.source = UI.Label(box, "GameFontHighlightSmall", PAD, -PIC - 62, wide)
  part.about = UI.Label(box, "GameFontHighlightSmall", PAD, -PIC - 62, wide)
  MooSkin.Ink(part.about, "soft")
  part.about:ClearAllPoints()
  part.about:SetPoint("TOPLEFT", part.source, "BOTTOMLEFT", 0, -8)
  part.go = UI.Button(box, "", PAD, -DEEP + 36, wide, function()
    if part.one then
      Stable.Call(part.one)
    end
  end, "plain", 26)
  UI.Tip(part.go, function() return part.one and not part.one.index and "Not yours yet" end)
  part.empty = UI.Label(box, "GameFontHighlightSmall", 16, -150, CARD - 32, "CENTER")
  MooSkin.Ink(part.empty, "soft")
end

-- Up already: another one of yours. Getting down is in the card, and on the macro.
local function Another()
  for _ = 1, 8 do
    local one = Stable.Random("mounts", way ~= "all" and way or nil)

    if one and not one.on then
      return Stable.Call(one)
    end
  end
end

local function Build(frame)
  part.tabs = UI.Choice(frame, 0, 0, TABS, function() return tab end, function(value)
    tab, top = value, true
    BN.opt.stabletab = value

    if value == "prestige" then
      BN.Prestige.Show(part.prestige)
    end
  end, 24, true)

  part.herd = CreateFrame("Frame", nil, frame)
  part.herd:SetPoint("TOPLEFT", 0, -TOP)
  part.herd:SetWidth(WIDE)
  part.herd:SetHeight(HIGH - TOP)
  part.prestige = CreateFrame("Frame", nil, frame)
  part.prestige:SetPoint("TOPLEFT", 0, -TOP)
  part.prestige:SetWidth(WIDE)
  part.prestige:SetHeight(HIGH - TOP)

  part.theirs = UI.Button(frame, "Ebonhold's window", WIDE - 130, 0, 130, function() BN.Switch.Theirs("stable") end, "quiet", 24)
  part.dex = UI.Button(frame, "Moodex", WIDE - 236, 0, 100, function() BN.OpenPage("moodex") end, "quiet", 24)
  UI.Tip(part.dex, "Moodex", "Every mount that there is with its picture, and how to get it.")

  local herd = part.herd

  part.search = UI.Input(herd, 0, -1, 116, 30, "Search", function(text)
    words, top = text, true
    BN.Changed()
  end)
  part.which = UI.Choice(herd, 124, 0, WHICH, function() return which[tab] end, function(value) which[tab], top = value, true end, 22)
  -- a second click on the same one shows both again
  part.ways = UI.Choice(herd, 287, 0, WAYS, function() return way end, function(value) way, top = way ~= value and value or "all", true end, 22)

  for index, button in ipairs(part.ways.buttons) do
    UI.Tip(button, index == 1 and "Only those that fly" or "Only those that run", "\"Any mount\" takes one of them, too. A second click shows all of them again.")
  end

  -- the stages begin where the field above them does
  part.list = UI.Grid(herd, -GAP, -HERD + GAP, LEFT + GAP, COLUMNS, ROWS, TILE, Tile, Paint, function(item, button)
    -- a second click on the same one calls it
    if item.index and (button == "RightButton" or picked[tab] == item.id and GetTime() - (part.clicked or -9) < 0.5) then
      Stable.Call(item)
    end

    picked[tab], part.clicked = item.id, GetTime()
  end)
  MooSkin.Ink(part.list.empty, "soft")

  -- A longer window leaves a list with so few lines alone, see Long.lua. So this one says that it has twice as many, each half as high.
  local More = part.list.More

  part.list.base, part.list.high = ROWS * 2, TILE / 2

  function part.list:More(halves)
    self.base = ROWS
    More(self, floor(halves / 2))
    self.base = ROWS * 2
  end

  local y = -DEEP - 8

  part.random = UI.Button(herd, "", 0, y, 200, function()
    if Pets() then
      Stable.Pet()
    elseif IsMounted() then
      Another()
    else
      Stable.Ride(way ~= "all" and way or nil)
    end
  end, "main", 28)
  UI.Tip(part.random, function() return Pets() and "Any companion" or "Any mount" end, function()
    return Pets() and "One of those with a horseshoe, or any of yours when none has one." or way == "all" and "One of those with a horseshoe, or any of yours when none has one. Where you can fly it's always one that "
      .. "flies, and everywhere else one that runs." or way == "fly" and "Only one that flies, because that's what you've picked above." or "Only one that runs, because that's what you've picked above."
  end)
  part.macro = UI.Button(herd, "As a macro", 208, y, 104, function() Stable.Macro(tab) end, "plain", 28)
  UI.Tip(part.macro, "As a macro", function()
    return BN.Speak("Puts it on your cursor: drop it on an action bar. %s does the same.", Pets() and "/bull pet" or "/bull mount") .. (Pets() and "" or " " .. BN.Tongue("Where you can fly it's always one that flies."))
  end)
  part.along = UI.Tick(herd, "One comes along by itself", AT, y - 5, CARD, function(on) BN.opt.petalong = on end)
  UI.Tip(part.along, "One comes along by itself", "When no companion is with you, one of those with a horseshoe comes after a few seconds. Never in a fight, on a mount, while you eat or while you're hidden.")
  part.down = UI.Tick(herd, "Skills dismount me in the air, too", AT, y - 5, CARD, function(on) Stable.GetDown(on) end)
  UI.Tip(part.down, "Skills dismount me in the air, too", "Press a skill or click it on a bar: you're off your mount, and it's done at once. You fall from where you are then, so stay close to the ground with it. On the ground it's always like that.")
  part.box = UI.Box(herd, AT, 0, CARD, DEEP)
  Card(part.box)
  -- none at all: nothing to look at, and the one thing to do
  part.void = UI.Empty(herd, WIDE, DEEP - HERD, 18)
  part.void:SetPoint("TOPLEFT", 0, -HERD)
end

local EMPTY = { mine = { mounts = "You don't have a mount yet.", pets = "You don't have a companion yet." }, missing = { mounts = "Nothing is missing here.", pets = "Nothing is missing here." },
  all = { mounts = "Nothing here.", pets = "Nothing here." } }

local function Refresh()
  part.tabs:Refresh()

  for index, one in ipairs(TABS) do
    if one[1] ~= "prestige" then
      local have, all = Stable.Count(one[1])

      part.tabs.buttons[index]:Words(all > have and BN.Speak("%s: %d of %d", BN.Tongue(one[2]), have, all) or format("%s: %d", BN.Tongue(one[2]), have))
    end
  end

  UI.Show(part.herd, tab ~= "prestige")
  UI.Show(part.prestige, tab == "prestige")
  UI.Show(part.theirs, tab ~= "prestige")
  UI.Show(part.dex, tab == "mounts" and BN.HasPage("moodex"))

  if tab == "prestige" then
    -- it can be in Moo's Goals meanwhile, and comes back when that one is closed
    if not BN.Prestige.In(part.prestige) and not (BN.PageOpen("goals") and BN.Today.Side() == "prestige") then
      BN.Prestige.Show(part.prestige)
    end

    BN.Prestige.Refresh()
    return
  end

  local list = Stable.Find(tab, which[tab], way, words)
  local one = Shown(list)

  part.which:Refresh()
  part.ways:Refresh()
  part.ways:Show(not Pets())
  part.one, part.list.selected = one, one
  part.list:Set(list, words ~= "" and "Nothing found. Try other words." or EMPTY[which[tab]][tab], top)
  top = false

  local none = Stable.Count(tab) == 0
  local void = none and which[tab] == "mine" and words == ""

  part.void:Set(void and (Pets() and "No companions yet." or "No mounts yet.") or nil, "Show what's missing", function() which[tab], top = "missing", true end)
  UI.Show(part.list, not void)
  UI.Show(part.box, not void)
  part.random:Words(Pets() and "Any companion" or "Any mount")
  -- golden is what comes next. Once you're up, that isn't another one.
  part.random:Look((none or not Pets() and IsMounted()) and "plain" or "main")
  part.random:Usable(not none)
  part.macro:Usable(not none)
  UI.Show(part.along, Pets())
  part.along:Set(BN.opt.petalong)
  UI.Show(part.down, tab == "mounts")
  part.down:Set(Stable.GetsDown())

  for _, name in ipairs({ "stage", "hair", "go" }) do
    UI.Show(part[name], one)
  end

  part.model:Put(one and one.creature)

  if one then
    BN.Verbatim(part.name, one.name)
  else
    part.name:SetText("")
  end

  part.wing:SetText(one and (Pets() and "Companion" or Stable.Grounded(one) and UI.EMBER .. BN.Tongue("Doesn't fly on this continent") .. "|r" or Stable.Airs(one) and (one.walks and "Flies, and runs where one can't" or "Flies")
    or "Ground mount") or "")
  -- Ebonhold writes what kind of source it is in gold
  part.source:SetText(one and string.gsub(one.source or one.about or "", "|c[fF][fF][fF][fF][dD]200", UI.GREY) or "")
  part.about:SetText(one and one.source and one.about or "")
  part.empty:SetText(one and "" or "Pick one at the left.")

  if one then
    part.go:Words(one.index and one.on and (Pets() and "Send it away" or "Dismount") or Pets() and "Call it" or "Ride it")
    part.go:Usable(one.index)
  end

  BN.HeadLine(BN.Speak("%d shown", #list))
end

function Stable.Tab()
  return tab
end

-- opens it with something typed into the search already. kind: "mounts" or "pets"
function BN.SeekStable(kind, name)
  which[kind], way, top = "all", "all", true
  BN.OpenPage("stable", kind)

  if part.search then
    part.search:Write(name)
    words = name
    BN.Changed()
  end
end

BN.Page({ name = "stable", title = "Moo's Stable", plain = "mounts, pets, prestige", moo = 18, hat = "stable", big = { WIDE + 28, HIGH + 58 },
  tip = "Your mounts and companions with a picture of each, where the missing ones come from, one button for any of those that you like, and your prestige.", build = Build, refresh = Refresh, at = function() return tab end,
  show = function(more)
    tab = (more == "mounts" or more == "pets" or more == "prestige") and more or part.opened and tab or BN.opt.stabletab or "mounts"
    part.opened = true

    if tab == "prestige" then
      BN.Prestige.Show(part.prestige)
    end
  end,
  parts = function()
    local herd = tab ~= "prestige"
    local parts = { tabs = part.tabs and part.tabs.buttons, list = herd and part.list or nil, which = herd and part.which and part.which.buttons or nil, ways = herd and not Pets() and part.ways and part.ways.buttons or nil, box = herd and part.box or nil, stage = herd and part.stage or nil, random = herd and
      part.random and { part.random, part.macro } or nil, along = Pets() and part.along or nil, like = herd and part.list and part.list.tiles[1].like or nil }

    -- with no mounts there's one thing to look at
    if herd and part.void and part.void:IsShown() then
      parts.list, parts.like, parts.box, parts.stage = part.void, part.void, part.void, part.void
    end

    return herd and parts or setmetatable(parts, { __index = BN.Prestige.Parts() })
  end })
