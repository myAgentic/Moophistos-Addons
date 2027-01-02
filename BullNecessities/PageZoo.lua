-- The page Moo's Zoo: at the left the families, in the middle their beasts, and at the right the one that you've picked, with a picture that turns. What it knows is in Zoo.lua. Only hunters have it.

local _, BN = ...
local CreateFrame = MooSize.Frame

if select(2, UnitClass("player")) ~= "HUNTER" then
  return
end

local UI, Zoo = BN.UI, BN.Zoo
local format, gsub, upper = string.format, string.gsub, string.upper

local KINDS, LIST, CARD = 168, 228, 232 -- how wide the three columns are
local X, AT = KINDS + 12, 420
local ROW = 22
local HIGH = 17 * ROW                   -- all three end there
local BEASTS = 4 * ROW                  -- where the beasts begin, below what one can ask for
local PAD = 12                          -- around what's in the card
local PIC = 136                         -- how high the stage is
local LEVEL = 74                        -- the number at the right of the name
local WIDE = CARD - 2 * PAD             -- how wide the words in the card are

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

local function Looks()
  local list = { { "all", "Any skin" } }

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

-- the card at the right: a stage, its name and its level, what it is, and under a thin line where it lives
local function Card(card)
  part.stage = BN.Stable.Stage(card, CARD, PIC)
  part.model = part.stage.model
  part.name = UI.Line(card, "GameFontNormalLarge", PAD, -PIC - 14, WIDE - LEVEL - 4)
  part.level = UI.Line(card, "GameFontNormalLarge", CARD - PAD - LEVEL, -PIC - 14, LEVEL, "RIGHT")
  part.step = UI.Line(card, "GameFontHighlightSmall", CARD - PAD - LEVEL, -PIC - 33, LEVEL, "RIGHT")
  part.step:SetText("Level")
  MooSkin.Ink(part.step, "soft")
  part.facts = UI.Label(card, "GameFontHighlightSmall", PAD, -PIC - 33, WIDE - LEVEL - 4)
  part.food = UI.Label(card, "GameFontHighlightSmall", PAD, -PIC - 33, WIDE)
  MooSkin.Ink(part.facts, "soft")
  MooSkin.Ink(part.food, "soft")
  part.food:ClearAllPoints()
  part.food:SetPoint("TOPLEFT", part.facts, "BOTTOMLEFT", 0, 0)
  part.skill = UI.Button(card, "", PAD, -HIGH + 136, WIDE, function() end, "quiet", 20)
  part.skill:SetScript("OnEnter", function(self)
    if pet then
      UI.SpellTip(self, pet.family.spell, "Only this family has it.")
    end
  end)
  part.skill:SetScript("OnLeave", function() GameTooltip:Hide() end)
  part.hair = BN.Stable.Hair(card, -HIGH + 112, WIDE)
  part.why = UI.Label(card, "GameFontHighlightSmall", PAD, -HIGH + 104, WIDE)
  part.lives = MooSkin.Ink(UI.Line(card, "GameFontHighlightSmall", PAD, -HIGH + 80, WIDE), "soft")
  part.lives:SetText("Where it lives")
  part.homes = UI.Drop(card, PAD, -HIGH + 66, WIDE, Homes, HomeIndex, function(value) place = Zoo.Places(pet)[value] end, 22)
  UI.Tip(part.homes, "Where it lives", "The number says how many of them there are, or in how many places a rare one can turn up.")
  part.go = UI.Button(card, "Lead me there", PAD, -HIGH + 36, 120, function()
    if BN.Mode() == "zoo" and Zoo.Run().pet == pet and Zoo.Run().place == place then
      BN.SetMode(nil)
    elseif pet and place then
      Zoo.Begin(pet, place)
      BN.CloseWindow()
    end
  end, "main", 26)
  UI.Tip(part.go, "Lead me there", "Moophisto leads you from one of its places to the next. When one is close there's a sound and a note, and a click on that targets it.")
  part.book = UI.Button(card, "On the map", PAD + 126, -HIGH + 36, WIDE - 126, function()
    if pet then
      BN.OpenPage("herdbook", "creature:" .. pet.name)
    end
  end, "plain", 26)
  UI.Tip(part.book, "On the map", "Its page in Moo's Herdbook, with a map of its places.")
  part.empty = UI.Label(card, "GameFontHighlightSmall", 16, -150, CARD - 32, "CENTER")
  MooSkin.Ink(part.empty, "soft")
end

function page.build(frame)
  part.kinds = UI.List(frame, 0, 0, KINDS, 17, ROW, function(row)
    row.icon = UI.Icon(row, 5, -3, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 27, -5, 98)
    row.exotic = UI.Line(row, "GameFontHighlightSmall", 86, -5, 40, "RIGHT")
    row.exotic:SetText("exotic")
    row.side = UI.Line(row, "GameFontHighlightSmall", 128, -5, 24, "RIGHT")
    MooSkin.Ink(row.exotic, "faint")
    MooSkin.Ink(row.side, "soft")
  end, function(row, item)
    local one = item.family
    local count = one and counted[one] or not one and all or 0

    row.icon:SetTexture(one and one.icon or "Interface\\Icons\\Ability_Hunter_BeastTaming")
    row.icon:SetDesaturated(count == 0)
    row.icon:SetAlpha(count == 0 and 0.5 or 1)
    MooSkin.Ink(row.name, count == 0 and "soft" or "ink")
    row.name:SetWidth(one and one.exotic and 66 or 98)
    UI.Show(row.exotic, one and one.exotic)
    row.name:SetText(one and one.name or "All pets")
    row.side:SetText(tostring(count))
  end, function(item)
    family, want.look, top = item.family, nil, true
    Pick(nil)
  end)

  part.search = UI.Input(frame, X, -1, LIST, 30, "Name or zone", function(text)
    want.words = text
    Anew()
  end)
  part.look = UI.Drop(frame, X, -28, 112, Looks, function() return want.look or "all" end, function(value)
    want.look = value ~= "all" and value or nil
    Anew()
  end, 22)
  UI.Tip(part.look, "Its looks", "Only beasts that look like that. The words come from the names of the game's own pictures, so a color can be a little different from what you see.")
  part.here = UI.Drop(frame, X + 116, -28, LIST - 116, { { false, "Everywhere" }, { true, "The zone I'm in" } }, function() return want.here or false end, function(value)
    want.here = value or nil
    Anew()
  end, 22)
  part.mine = UI.Tick(frame, "Only those that I can tame now", X, -58, LIST, function(on)
    want.mine = on
    Anew()
  end)
  UI.Tip(part.mine, "Only those that I can tame now", "Leaves out those above your level, and the exotic ones as long as you don't have the last talent of the tree Beast Mastery.")
  part.list = UI.List(frame, X, -BEASTS, LIST, 13, ROW, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -5, 128)
    row.side = UI.Line(row, "GameFontHighlightSmall", 138, -5, 76, "RIGHT")
  end, function(row, one)
    local why = Zoo.Why(one)

    MooSkin.Ink(row.name, why and "soft" or "ink")
    row.name:SetText((not why and Zoo.RARE[one.rank] and "|cff9fc8ff" or "") .. one.name .. (not why and Zoo.RARE[one.rank] and "|r" or ""))
    MooSkin.Ink(row.side, why and "faint" or "soft")
    row.side:SetText(Zoo.Levels(one) .. (Zoo.ELITE[one.rank] and " " .. BN.Tongue("elite") or ""))
  end, Pick)
  part.card = UI.Box(frame, AT, 0, CARD, HIGH)
  Card(part.card)
end

-- its family and its tree, and below that what it looks like
local function Facts(one)
  local kind = Kind(one)
  local looks = {}

  if kind then
    looks[1] = Look(kind)
  end

  for _, look in ipairs(one.looks) do
    looks[#looks + 1] = looks[1] and BN.Tongue(look) or Look(look)
  end

  local line = BN.Tongue(one.family.name) .. ", " .. BN.Tongue(one.family.tree) .. (one.family.exotic and ", " .. BN.Tongue("exotic") or "")

  return line .. (looks[1] and "\n" .. table.concat(looks, ", ") or "")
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
  part.list:Set(list, "Nothing found. Try other words.", top)
  top = false
  part.look:Refresh()
  part.here:Refresh()
  part.mine:Set(want.mine)
  part.empty:SetText(pet and "" or "Pick one at the left.")

  for _, name in ipairs({ "stage", "name", "level", "step", "facts", "food", "skill", "hair", "why", "homes", "go" }) do
    UI.Show(part[name], pet)
  end

  UI.Show(part.lives, false)
  UI.Show(part.book, pet and place and place.zone and BN.HasPage("herdbook"))
  part.model:Put(pet and pet.id)

  if pet then
    local why = Zoo.Why(pet)
    local run = BN.Mode() == "zoo" and Zoo.Run()

    BN.Verbatim(part.name, pet.name)
    part.level:SetText(Zoo.Levels(pet))
    part.name:SetWidth(WIDE - 4 - (pet.low == pet.high and 32 or LEVEL))
    part.facts:SetText(Facts(pet))
    part.food:SetText(BN.Speak("Eats %s", Zoo.Food(pet.family)))
    part.skill:Words(GetSpellInfo(pet.family.spell) or "")
    part.why:SetText(why and UI.EMBER .. BN.Tongue(why) .. "|r" or place and place.phase and "Only there in a phase of this zone." or Zoo.RARE[pet.rank] and "You can tame this one. It's rare, so it isn't always there." or
      "You can tame this one.")
    -- with two lines above it there's no room for a name, and the list speaks for itself
    UI.Show(part.lives, part.why:GetHeight() < 18)
    part.homes:Refresh()
    part.go:Wide(place and place.zone and BN.HasPage("herdbook") and 120 or WIDE, 26)
    -- golden only when you could tame it there
    UI.Go(part.go, run and run.pet == pet and run.place == place, not why)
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
