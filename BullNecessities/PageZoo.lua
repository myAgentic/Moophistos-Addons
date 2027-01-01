-- The page Moo's Zoo: at the left the families, in the middle their beasts, and at the right the one that you've picked, with a picture that turns. What it knows is in Zoo.lua. Only hunters have it.

local _, BN = ...
local CreateFrame = MooSize.Frame

if select(2, UnitClass("player")) ~= "HUNTER" then
  return
end

local UI, Zoo = BN.UI, BN.Zoo
local format, gsub, upper = string.format, string.gsub, string.upper

local KINDS, LIST, CARD = 158, 246, 232 -- how wide the three columns are
local X, AT = KINDS + 8, KINDS + LIST + 16
local HIGH = 21
local PIC = 142                         -- how high the picture is
local TRIES, EVERY = 6, 0.8             -- so often it asks for a picture that the game doesn't have yet, and seconds in between

local page = { name = "zoo", title = "Moo's Zoo", plain = "find your pet", moo = 18, hat = "HatRoutes", tip =
  "Every beast that a hunter can tame, devilsaurs and worms first: its level, its looks, and where it lives. Moophisto leads you there." }

local part = {}
local family, pet, place                -- what's picked. family: nil is all of them
local want = { words = "", mine = false }
local counted, all                      -- family -> how many of it fit to what's asked for
local top

local function Anew()
  counted, top = nil, true
end

local function Look(words)
  return (gsub(BN.Tongue(words), "^%l", upper))
end

local function Pick(one)
  if one ~= pet then
    pet, place = one, one and Zoo.Best(one) or nil
  end
end

-- the picture: it turns by itself, and the game has to ask the server first for a beast that it has never seen
local function Model(parent, x, y, wide, high)
  local model = CreateFrame("PlayerModel", nil, parent)
  local since, tries = 0, 0
  local knows = false                   -- has the game ever said that there is a picture? Otherwise it can't say that there's none.

  model:SetPoint("TOPLEFT", x, y)
  model:SetWidth(wide)
  model:SetHeight(high)
  model.facing = 0.6
  model:EnableMouse(true)
  model:SetScript("OnMouseDown", function(self) self.from = GetCursorPosition() end)
  model:SetScript("OnMouseUp", function(self) self.from = nil end)

  local function There(self)
    local ok, file = pcall(self.GetModel, self)

    ok = ok and type(file) == "string" and file ~= ""
    knows = knows or ok

    return ok
  end

  model:SetScript("OnUpdate", function(self, elapsed)
    if self.from then
      local now = GetCursorPosition()

      self.facing, self.from = self.facing + (now - self.from) * 0.012, now
    else
      self.facing = self.facing + elapsed * 0.35
    end

    self:SetFacing(self.facing)
    since = since + elapsed

    if since >= EVERY and tries < TRIES and self.creature then
      since = 0

      if There(self) then
        tries = TRIES
        part.none:Hide()
      else
        tries = tries + 1
        self:SetCreature(self.creature)
        UI.Show(part.none, knows and tries == TRIES)
      end
    end
  end)

  function model:Put(creature)
    if self.creature ~= creature then
      self.creature, since, tries = creature, 0, 0
      part.none:Hide()
      self:ClearModel()

      if creature then
        self:SetCreature(creature)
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

local function Looks()
  local list = { { "all", "Any look" } }

  for _, look in ipairs(Zoo.Looks(Zoo.Find(family, { words = want.words, here = want.here, mine = want.mine }))) do
    list[#list + 1] = { look, Look(look) }
  end

  return list
end

local function Homes()
  local list = {}

  for index, one in ipairs(pet and Zoo.Places(pet) or {}) do
    list[index] = { index, format("%s (%d)", BN.Tongue(Zoo.PlaceName(one)), one.count) }
  end

  return list
end

local function HomeIndex()
  for index, one in ipairs(pet and Zoo.Places(pet) or {}) do
    if one == place then
      return index
    end
  end
end

local function Kind(one)
  return one.rank == 4 and "rare" or one.rank == 2 and "rare elite" or one.rank == 3 and "boss" or one.rank == 1 and "elite" or nil
end

function page.running()
  return BN.Mode() == "zoo"
end

function page.build(frame)
  local box = UI.Box(frame, 0, 0, KINDS, 17 * HIGH + 4)

  part.kinds = UI.List(box, 1, -2, KINDS - 2, 17, HIGH, function(row)
    row.icon = UI.Icon(row, 5, -2, 17, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 27, -5, 92)
    row.side = UI.Line(row, "GameFontHighlightSmall", 112, -5, 28, "RIGHT")
    row.side:SetTextColor(0.66, 0.6, 0.68)
  end, function(row, item)
    local one = item.family
    local count = one and counted[one] or not one and all or 0

    row.icon:SetTexture(one and one.icon or "Interface\\Icons\\Ability_Hunter_BeastTaming")
    row.icon:SetDesaturated(count == 0)
    row.name:SetText((count == 0 and UI.GREY or one and one.exotic and UI.GOLD or "|cffffffff") .. BN.Tongue(one and one.name or "All of them") .. "|r")
    row.side:SetText(tostring(count))
  end, function(item)
    family, want.look, top = item.family, nil, true
    Pick(nil)
  end)

  part.search = UI.Input(frame, X, -2, LIST, 30, "Name or zone", function(text)
    want.words = text
    Anew()
  end)
  part.look = UI.Drop(frame, X, -26, 112, Looks, function() return want.look or "all" end, function(value)
    want.look = value ~= "all" and value or nil
    Anew()
  end, 22)
  UI.Tip(part.look, "Its looks", "Only beasts that look like that. The words come from the names of the game's own pictures, so a color can be a little different from what you see.")
  part.here = UI.Drop(frame, X + 116, -26, LIST - 116, { { false, "Everywhere" }, { true, "The zone I'm in" } }, function() return want.here or false end, function(value)
    want.here = value or nil
    Anew()
  end, 22)
  part.mine = UI.Tick(frame, "Only those that I can tame now", X, -52, LIST, function(on)
    want.mine = on
    Anew()
  end)
  UI.Tip(part.mine, "Only those that I can tame now", "Leaves out those above your level, and the exotic ones as long as you don't have the last talent of the tree Beast Mastery.")
  box = UI.Box(frame, X, -74, LIST, 13 * HIGH + 14)
  part.list = UI.List(box, 1, -3, LIST - 2, 13, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -5, 148)
    row.side = UI.Line(row, "GameFontHighlightSmall", 156, -5, 74, "RIGHT")
  end, function(row, one)
    local why = Zoo.Why(one)

    row.name:SetText((why and UI.GREY or Zoo.RARE[one.rank] and "|cff9fc8ff" or "|cffffffff") .. one.name .. "|r")
    row.side:SetText((why and UI.GREY or UI.GREEN) .. Zoo.Levels(one) .. "|r" .. (Zoo.ELITE[one.rank] and "+" or ""))
  end, Pick)

  part.card = UI.Box(frame, AT, 0, CARD, 17 * HIGH + 4, 0.85, 0.4)
  part.none = UI.Label(part.card, "GameFontHighlightSmall", 14, -60, CARD - 28, "CENTER")
  part.none:SetTextColor(0.7, 0.65, 0.72)
  part.none:SetText("The game has no picture of it yet. It comes when you've seen one.")
  part.none:Hide()
  part.model = Model(part.card, 6, -6, CARD - 12, PIC)
  part.name = UI.Line(part.card, "GameFontNormal", 12, -PIC - 10, CARD - 24)
  part.name:SetTextColor(1, 0.83, 0.45)
  part.facts = UI.Label(part.card, "GameFontHighlightSmall", 12, -PIC - 27, CARD - 24)
  part.skill = UI.Button(part.card, "", 12, -PIC - 84, CARD - 24, function() end, "quiet", 20)
  part.skill:SetScript("OnEnter", function(self)
    if pet then
      UI.SpellTip(self, pet.family.spell, "Only this family has it.")
    end
  end)
  part.skill:SetScript("OnLeave", function() GameTooltip:Hide() end)
  part.why = UI.Label(part.card, "GameFontHighlightSmall", 12, -PIC - 108, CARD - 24)
  part.homes = UI.Drop(part.card, 12, -PIC - 156, CARD - 24, Homes, HomeIndex, function(value) place = Zoo.Places(pet)[value] end, 22)
  UI.Tip(part.homes, "Where it lives", "The number says how many of them there are, or in how many places a rare one can turn up.")
  part.go = UI.Button(part.card, "Lead me there", 12, -PIC - 184, 128, function()
    if BN.Mode() == "zoo" and Zoo.Run().pet == pet and Zoo.Run().place == place then
      BN.SetMode(nil)
    elseif pet and place then
      Zoo.Begin(pet, place)
      BN.CloseWindow()
    end
  end, "main", 26)
  UI.Tip(part.go, "Lead me there", "Moophisto leads you from one of its places to the next. When one is close there's a sound and a note, and a click on that targets it.")
  part.book = UI.Button(part.card, "On the map", 144, -PIC - 184, CARD - 156, function()
    if pet then
      BN.OpenPage("herdbook", "creature:" .. pet.name)
    end
  end, "plain", 26)
  UI.Tip(part.book, "On the map", "Its page in Moo's Herdbook, with a map of its places.")
  part.empty = UI.Label(part.card, "GameFontHighlightSmall", 16, -150, CARD - 32, "CENTER")
  part.empty:SetTextColor(0.7, 0.65, 0.72)
end

local function Facts(one)
  local kind = Kind(one)
  local looks = {}

  for index, look in ipairs(one.looks) do
    looks[index] = index == 1 and Look(look) or BN.Tongue(look)
  end

  local lines = { BN.Speak("Level %s", Zoo.Levels(one)) .. (kind and ", " .. BN.Tongue(kind) or ""),
    BN.Tongue(one.family.name) .. ", " .. BN.Tongue(one.family.tree) .. (one.family.exotic and ", " .. UI.GOLD .. BN.Tongue("exotic") .. "|r" or "") }

  lines[#lines + 1] = looks[1] and table.concat(looks, ", ") or nil
  lines[#lines + 1] = BN.Speak("Eats %s", Zoo.Food(one.family))

  return table.concat(lines, "\n")
end

function page.refresh()
  if not counted then
    counted, all = {}, 0

    for _, one in ipairs(Zoo.Families()) do
      counted[one] = #Zoo.Find(one, want)
      all = all + counted[one]
    end
  end

  if not part.families then
    part.families = { {} }

    for _, one in ipairs(Zoo.Families()) do
      part.families[#part.families + 1] = { family = one, tipTitle = one.name, tip = one.exotic and "Exotic: only hunters with the last talent of the tree Beast Mastery can tame it." or nil }
    end
  end

  part.kinds.selected = nil

  for _, item in ipairs(part.families) do
    if item.family == family then
      part.kinds.selected = item
    end
  end

  part.kinds:Set(part.families)

  local list = Zoo.Find(family, want)
  local there = false

  for _, one in ipairs(list) do
    there = there or one == pet
  end

  -- what was picked isn't in the list any more, so it's the first one
  if not there then
    Pick(list[1])
  end

  part.list.selected = pet
  part.list:Set(list, "None like that. Try fewer words, or another look.", top)
  top = false
  part.look:Refresh()
  part.here:Refresh()
  part.mine:Set(want.mine)
  part.empty:SetText(pet and "" or "Pick one at the left.")

  for _, name in ipairs({ "model", "name", "facts", "skill", "why", "homes", "go" }) do
    UI.Show(part[name], pet)
  end

  UI.Show(part.book, pet and place and place.zone and BN.HasPage("herdbook"))
  part.model:Put(pet and pet.id)

  if pet then
    local why = Zoo.Why(pet)
    local run = BN.Mode() == "zoo" and Zoo.Run()

    BN.Verbatim(part.name, pet.name)
    part.facts:SetText(Facts(pet))
    part.skill:Words(GetSpellInfo(pet.family.spell) or "")
    part.why:SetText(why and UI.EMBER .. BN.Tongue(why) .. "|r" or place and place.phase and "Only there in a phase of this zone." or Zoo.RARE[pet.rank] and "Rare: it isn't always there, and other hunters look for it, too." or
      UI.GREEN .. BN.Tongue("You can tame this one.") .. "|r")
    part.homes:Refresh()
    part.go:Words(run and run.pet == pet and run.place == place and "Stop" or "Lead me there")
  else
    part.none:Hide()
  end

  BN.HeadLine(BN.Speak("%d shown", #list))
end

-- more: a family, or anything else is looked for
function page.show(more)
  Anew()

  if more and more ~= "" then
    local word = string.lower(strtrim(tostring(more)))
    local found

    for _, one in ipairs(Zoo.Families()) do
      local name = string.lower(one.name)

      found = (name == word or name .. "s" == word) and one or found
    end

    family, want.look, want.here = found, nil, nil
    want.words = found and "" or tostring(more)
    part.search:Write(want.words)
    pet = nil
  elseif not family and not pet then
    family = Zoo.Families()[1]
  end
end

-- what a walkthrough can point at
page.parts = function()
  return part
end

BN.Page(page)

BN.Start(function()
  local zone, level, master

  -- another zone, a level more, or other talents: then other beasts fit
  BN.Every(1, function()
    if BN.PageOpen("zoo") and (zone ~= BN.zone or level ~= UnitLevel("player") or master ~= Zoo.Masters()) then
      zone, level, master = BN.zone, UnitLevel("player"), Zoo.Masters()
      counted = nil
      BN.Changed()
    end
  end)
end)
