-- The page Step by step: at the left all professions with how good you are, at the right what to do now for the one that you've picked, with the button that lets Moophisto lead you through all of it, and below
-- the whole way from 1 to 450, as a road with signs like the one of Moovelong. What's next is worked out in Path.lua.

local _, BN = ...

local UI, Path = BN.UI, BN.Path
local format, match = string.format, string.match
local floor, max, min = math.floor, math.max, math.min

local Skin = MooSkin
local LEFT, RIGHT = 196, 448            -- how wide the list is, and what to do now
local GAP, PAD = 8, 12                  -- between two cards, and from the edge of one to what's in it
local AT = LEFT + GAP
local DEEP = 372                        -- so far down the cards go
local HIGH = 24                         -- of a profession in the list
local CARD, CHOICE = 125, 22            -- what to do now, and the choices below it
local ROWS, ROW = 8, 22                 -- the steps
local LESS = 32                         -- so much lower is the card when there's nothing left to do
local SIGN = 42                         -- the middle of their signs
local LAST, TIER = 450, 75
local ORIGIN = "Worked out from the original game. What your trainers and recipes say here goes first."
local SOURCES = {
  { "own", "Get it myself", 104, "Moophisto leads you to where the materials are: creatures, ore, herbs. Only what a vendor sells is bought." },
  { "buy", "Auction house", 104, "What you don't have yet is bought from other players. That's quicker and costs more." },
}
local FOOD = {
  { "meat", "Meat", 66, "You cook what creatures drop, and get a skill point from nearly each of them." },
  { "fish", "Fish", 66, "You cook what you catch. That's for somebody who fishes anyway." },
}
-- what each of them is good for, in one line
local ABOUT = {
  alchemy = "Potions, elixirs and flasks. Needs herbs, so Herbalism goes well with it.",
  blacksmithing = "Plate armor and weapons. Needs a lot of ore, so Mining goes well with it.",
  enchanting = "Makes gear better, and takes green gear apart for that. Needs no other profession.",
  engineering = "Bombs, gadgets and ammunition. Needs a lot of ore, so Mining goes well with it.",
  inscription = "Glyphs and scrolls. Needs herbs, so Herbalism goes well with it.",
  jewelcrafting = "Cuts gems and makes rings. Needs ore to prospect, so Mining goes well with it.",
  leatherworking = "Leather and mail armor. Needs leather, so Skinning goes well with it.",
  tailoring = "Cloth armor and bags. Needs cloth, which humanoids drop, and no other profession.",
  herbalism = "Herbs for Alchemy and Inscription. You learn it while you walk through the world.",
  mining = "Ore for Blacksmithing, Engineering and Jewelcrafting.",
  skinning = "Leather from beasts that somebody has killed.",
  cooking = "Food that makes you stronger for a while. Everybody can learn it, besides the others.",
  firstaid = "Bandages out of cloth. Everybody can learn it, besides the others.",
  fishing = "Fish for the cook, and now and then something better. Everybody can learn it, besides the others.",
}
local SOURCE = { a = "It comes with the profession", t = "A trainer teaches it", b = "A vendor has the recipe", w = "For awards of Dalaran's daily cooking quest", d = "Creatures drop the recipe" }

local page = { name = "path", title = "Step by step", plain = "from 1 to 450", moo = 5, hat = "HatCrafts", behind = "crafts", tip =
  "Every profession from 1 to 450, one step at a time: which trainer, what to get and where, what to buy, and how many to make. Moophisto leads you through all of it." }

local part = {}
local items = {}                        -- the professions
local chosen                            -- the one that shows
local jump = true                       -- the steps should show the one you're on

page.running = Path.On

for index, name in ipairs(Path.LIST) do
  items[index] = { name = name }
end

local function Pick(name)
  for _, item in ipairs(items) do
    if item.name == name then
      chosen, jump = item, true
      return true
    end
  end
end

-- "blacksm", or its name in the game's language
local function Called(text)
  text = string.lower(text or "")

  if text == "" then
    return nil
  end

  for _, item in ipairs(items) do
    if string.find(item.name, text:gsub(" ", ""), 1, true) == 1 or string.find(string.lower(Path.Title(item.name)), text, 1, true) then
      return item.name
    end
  end
end

-- those that you have first
local function Sorted()
  for index, item in ipairs(items) do
    item.at = item.at or index
    item.rank, item.top = Path.Rank(item.name)
    item.tipTitle, item.tip = Path.Title(item.name), ABOUT[item.name]
  end

  table.sort(items, function(a, b)
    if (a.rank ~= nil) ~= (b.rank ~= nil) then
      return a.rank ~= nil
    end

    return a.at < b.at
  end)
end

-- What the tooltip of a step says
local function Tip(one)
  if not one.spell then
    return nil
  end

  local recipe = Path.Recipe(one.spell)
  local text = ""

  for _, bit in ipairs(recipe.parts) do
    text = text .. bit[2] .. " x " .. Path.Item(bit[1]) .. "\n"
  end

  return text .. "\n" .. BN.Tongue(SOURCE[recipe.learn.kind]) .. (recipe.learn.skill > 1 and ", " .. BN.Speak("from skill %d on", recipe.learn.skill) or "") .. "\n\n" .. BN.Tongue(ORIGIN)
end

-- how high the beasts are that bring these skill points: from the lowest to the highest place for them
local function Beasts(one)
  if one.texts and not one.beasts then
    local low, high

    for _, place in ipairs(BN.Farm.Places(one.texts)) do
      low, high = min(low or place.low, place.low), max(high or place.high, place.high)
    end

    one.beasts = { low, high }
  end

  return unpack(one.beasts or {})
end

-- the whole way, with the ranks of the trainers in between
local function Steps(trade)
  local rank, top = Path.Rank(trade)
  local list, tier = {}, 1
  local ranks = BN.CRAFTS.ranks[trade]

  local function Rank(number)
    local row = ranks[number]
    local real = BN.Under(BN.db, "trainers")[row[5]]

    list[#list + 1] = { train = number, from = max(1, (number - 1) * TIER), level = real and real[1] or row[2], cost = real and real[2] or row[3], done = top ~= nil and top >= number * TIER,
      here = top == nil and number == 1 or top == (number - 1) * TIER and rank >= top }
  end

  Rank(1)

  for _, one in ipairs(Path.Way(trade)) do
    while tier < 6 and one.from >= tier * TIER do
      tier = tier + 1
      Rank(tier)
    end

    local recipe = one.spell and Path.Recipe(one.spell)
    local item = { from = one.from, to = one.to, spell = one.spell, item = one.item, fish = one.fish, recipe = recipe, done = rank ~= nil and rank >= one.to, here = rank ~= nil and rank >= one.from and rank < one.to and rank < top }

    item.count = recipe and Path.Tries(recipe, one.from, one.to)
    item.tipTitle, item.tip = recipe and Path.Name(recipe) or nil, Tip(one)

    if trade == "skinning" then
      item.low, item.high = Beasts(one)
    end

    list[#list + 1] = item
  end

  list[#list + 1] = { from = LAST, finish = true, done = rank ~= nil and rank >= LAST }

  return list
end

function page.show(more)
  local name = more and (BN.CRAFTS.ranks[more] and more or Called(more))

  if name then
    Pick(name)
  elseif not chosen or more == nil and Path.On() then
    Sorted()
    Pick(Path.Trade() or items[1].rank and items[1].name or "cooking")
  end

  jump = true
end

function page.build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, DEEP)

  part.box = box
  UI.Line(box, "GameFontHighlight", PAD, -11, LEFT - 2 * PAD):SetText("Professions")
  part.list = UI.List(box, 1, -32, LEFT - 2, #items, HIGH, function(row)
    -- he leads you through this one
    row.dot = Skin.Fill(UI.Art(row, "Chevron", 2, -8, 8, 8, "OVERLAY"), "ink")
    row.icon = UI.Icon(row, PAD - 1, -4, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 34, -6, 104)
    row.rank = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", LEFT - 2 - PAD - 52, -6, 52, "RIGHT"), "soft")
  end, function(row, item)
    UI.Show(row.dot, Path.On() and Path.Trade() == item.name)
    row.icon:SetTexture(BN.Trades.Icon(item.name))
    row.icon:SetAlpha(item.rank and 1 or 0.55)
    BN.Verbatim(row.name, Path.Title(item.name))
    Skin.Ink(row.name, item.rank and "ink" or "soft")
    row.rank:SetText(item.rank and format("%d/%d", item.rank, item.top) or "")
  end, function(item)
    chosen, jump = item, true

    if Path.On() and Path.Trade() ~= item.name then
      -- a look at another one doesn't stop what's on
      BN.Changed()
    end
  end)

  local card = UI.Box(frame, AT, 0, RIGHT, CARD)

  part.card = card
  part.icon = UI.Icon(card, PAD, -PAD, 32)
  part.title = UI.Line(card, "GameFontNormalLarge", 54, -10, RIGHT - 54 - 88)
  part.line = UI.Line(card, "GameFontHighlight", 54, -31, RIGHT - 54 - 88)
  part.note = UI.Line(card, "GameFontHighlightSmall", 54, -50, RIGHT - 54 - PAD)
  part.rank = UI.Line(card, "GameFontNormalLarge", RIGHT - PAD - 70, -10, 70, "RIGHT")
  part.of = Skin.Ink(UI.Line(card, "GameFontHighlightSmall", RIGHT - PAD - 70, -31, 70, "RIGHT"), "soft")
  part.of:SetText(BN.Speak("of %d", LAST))
  part.bar = UI.Bar(card, PAD, -72, RIGHT - 2 * PAD, 5)
  -- one piece for each of the six ranks that a trainer teaches
  for tier = 1, LAST / TIER - 1 do
    local notch = Skin.Fill(part.bar:CreateTexture(nil, "OVERLAY"), "card")

    notch:SetPoint("TOPLEFT", floor((RIGHT - 2 * PAD) * tier * TIER / LAST) - 1, 0)
    notch:SetWidth(2)
    notch:SetHeight(5)
  end

  part.go = UI.Button(card, "", PAD, -87, 180, function()
    if Path.On() and Path.Trade() == chosen.name then
      Path.Stop()
    else
      Path.Begin(chosen.name)
    end
  end, "main", 26)
  UI.Tip(part.go, function() return Path.On() and Path.Trade() == chosen.name and "Stop" or "Lead me there" end, "Moophisto leads you from one step to the next, and the pointer says what to do. It goes on after the next login.")
  part.act = UI.Button(card, "", PAD + 188, -87, 150, function(self)
    if self.action then
      self.action[2]()
    end
  end, "plain", 26)
  UI.Tip(part.act, function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
  UI.Cover(part.act, function() return part.act.action and part.act.action.macro end, function() end)

  local y = -CARD - GAP

  part.from = Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", AT, y - 5, 66), "soft")
  part.from:SetText("Materials")
  part.sources = UI.Choice(frame, AT + 70, y, SOURCES, function() return Path.Buys() and "buy" or "own" end, function(key) Path.Set("buy", key == "buy") end, CHOICE)
  part.food = UI.Choice(frame, AT + RIGHT - 135, y, FOOD, function() return Path.Kind("cooking") end, function(key)
    jump = true
    Path.Set("cooking", key)
  end, CHOICE)
  part.about = Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", AT, y - 5, RIGHT), "soft")
  y = y - CHOICE - GAP

  local way = UI.Box(frame, AT, y, RIGHT, DEEP + y)

  part.way = way
  UI.Line(way, "GameFontHighlight", PAD, -8, 200):SetText("The whole way")
  part.next = Skin.Ink(UI.Line(way, "GameFontHighlightSmall", RIGHT - PAD - 210, -9, 210, "RIGHT"), "soft")
  part.steps = UI.List(way, 1, -29, RIGHT - 2, ROWS + 1, ROW, function(row)
    row.now = UI.Row(row, "BORDER", ROW, "raised", 0.7)
    row.from = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", 2, -5, 28, "RIGHT"), "soft")
    row.sign = UI.Art(row, "Dot", SIGN - 5, -6, 10, 10, "OVERLAY")
    row.icon = UI.Icon(row, 58, -3, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 82, -5, 250)
    row.more = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", RIGHT - 116, -5, 98, "RIGHT"), "soft")

    -- from one sign to the next one
    for name, at in pairs({ above = 0, below = -17 }) do
      local thread = Skin.Fill(row:CreateTexture(nil, "ARTWORK"), "high")

      thread:SetPoint("TOP", row, "TOPLEFT", SIGN, at)
      thread:SetHeight(5)
      Skin.Hair(thread)
      row[name] = thread
    end
  end, function(row, item)
    row.hair:Hide()
    UI.Show(row.now, item.here)
    UI.Show(row.above, not item.train or item.train > 1)
    UI.Show(row.below, not item.finish)

    -- each one has a sign of its own, so nobody has to tell colors apart
    row.sign:SetTexture(BN.ART .. (item.here and "Dot" or item.done and "Tick" or "Ring"))
    Skin.Fill(row.sign, item.here and "ink" or item.done and "good" or "faint")
    row.from:SetText(item.from)
    Skin.Ink(row.name, (item.here or item.train) and "ink" or "soft")
    row.icon:SetAlpha(item.done and 0.55 or 1)
    row.icon:SetTexture(item.train and "Interface\\Icons\\INV_Misc_Book_09" or item.fish and BN.Trades.Icon("fishing") or item.spell and select(3, GetSpellInfo(item.spell)) or item.item and GetItemIcon(item.item)
      or BN.Trades.Icon(chosen.name))

    if item.train then
      row.name:SetText(BN.Speak("Trainer: %s", BN.Tongue(Path.RANKS[item.train])))
      row.more:SetText(item.level > 1 and BN.Speak("level %d", item.level) or "")
    elseif item.finish then
      row.name:SetText("As high as it goes")
      row.more:SetText("")
    elseif item.fish then
      row.name:SetText("Fish in any water")
      row.more:SetText("")
    elseif item.recipe then
      BN.Verbatim(row.name, Path.Name(item.recipe))
      row.more:SetText(BN.Speak("about %d", item.count))
    else
      BN.Verbatim(row.name, chosen.name == "skinning" and (item.low and BN.Speak("Beasts of level %d to %d", item.low, item.high) or BN.Tongue("Beasts of the right level")) or Path.Item(item.item))
      row.more:SetText("")
    end
  end, function(item)
    if item.recipe and IsModifiedClick and IsModifiedClick("CHATLINK") and GetSpellLink then
      ChatEdit_InsertLink(GetSpellLink(item.spell))
    end
  end)
end

function page.refresh()
  if not chosen then
    page.show()
  end

  local name = chosen.name
  local rank, top = Path.Rank(name)
  local step = Path.Now(name)
  local on = Path.On() and Path.Trade() == name
  -- at the end nothing is needed anymore
  local crafts = BN.CRAFTS.ways[name] ~= nil and step.kind ~= "done"

  Sorted()
  part.list.selected = chosen
  part.list:Set(items)
  part.icon:SetTexture(BN.Trades.Icon(name))
  part.title:SetText(step.title)

  local line, note, hard = step.line, step.note, nil

  -- how high you are stands large at the right already
  if step.kind == "done" then
    line = "As high as it goes"
  elseif step.kind == "make" and step.until_ then
    line = BN.Speak("until %d", step.until_)
  elseif step.kind == "farm" and step.skill or step.kind == "fish" and not step.item then
    line, note = note, nil
  end

  if step.kind == "farm" then
    local thing, place = Path.Spot(step)

    if place then
      local low, high = place.low or 1, place.high or place.low or 1

      line = (high > low and BN.Speak("%s, level %d to %d", place.zone and place.zone.name or "", low, high) or BN.Speak("%s, level %d", place.zone and place.zone.name or "", low)) .. (step.goal and ", " .. BN.Speak("you have %d", (Path.Count(thing.id))) or "")
      hard = BN.Farm.TooHard(place)
      note = hard and BN.Speak("That's above you, level %d. Level first, or buy it", UnitLevel("player")) or step.note or step.goal and step.for_ and BN.Speak("for %s", Path.Name(step.for_)) or not step.skill and step.line or note
    end
  elseif step.spot then
    note = note or BN.Where(step.spot)
  end

  part.line:SetText(line or "")
  part.note:SetText(note or "")
  Skin.Ink(part.note, hard and "warn" or "soft")
  part.rank:SetText(rank or "")
  UI.Show(part.of, rank)
  part.bar:Set(rank and rank / LAST or 0)
  Skin.Fill(part.bar.full, rank == LAST and "good" or "faint")

  local done = step.kind == "done"

  -- at the end there are no buttons, so the road gets their room
  part.card:SetHeight(done and CARD - LESS or CARD)
  part.about:SetPoint("TOPLEFT", AT, -CARD - GAP - 5 + (done and LESS or 0))
  part.way:SetPoint("TOPLEFT", AT, -CARD - 2 * GAP - CHOICE + (done and LESS or 0))
  part.way:SetHeight(DEEP - CARD - 2 * GAP - CHOICE + (done and LESS or 0))
  part.steps:Rows(done and ROWS + 1 or ROWS)

  -- what the step itself has: open the recipes, make them, learn it
  local action = step.kind ~= "done" and not (step.kind == "farm") and Path.Buttons(step) or nil

  action = action and action[1] ~= "Stop" and action or nil
  part.act.action = action
  UI.Show(part.act, action)

  -- While he leads you, what the step has is next: it's the golden one at the left, and "Stop" is a small one at the right.
  local next = on and action

  UI.Show(part.go, not done)
  part.go:Wide(next and 80 or 180, 26)
  part.go:SetPoint("TOPLEFT", next and RIGHT - PAD - 80 or PAD, -87)
  UI.Go(part.go, on, not hard, Path.Trade() == name and rank and "Go on" or nil)

  if action then
    part.act:Look(on and "main" or "plain")
    part.act:Words(action[1])
    part.act:SetPoint("TOPLEFT", next and PAD or PAD + 188, -87)
  end

  UI.Show(part.from, rank and crafts)
  part.sources:Show(rank ~= nil and crafts)
  part.food:Show(rank ~= nil and crafts and name == "cooking")
  UI.Show(part.about, not (rank and crafts))
  part.about:SetText(ABOUT[name])
  part.sources:Refresh()
  part.food:Refresh()

  -- too hard for you: what brings you on is to buy it
  if hard and crafts then
    part.sources.buttons[2]:Look("main")
  end

  local steps = Steps(name)

  for index, one in ipairs(steps) do
    if one.here and jump then
      part.steps:To(max(1, min(index - 1, #steps - part.steps.count + 1)))
      jump = false
    end
  end

  if jump then
    part.steps:To(1)
    jump = false
  end

  part.steps:Set(steps)
  part.next:SetText(rank and top < LAST and rank < top and BN.Speak("next trainer at %d", top) or "")
  BN.HeadLine(rank and BN.Speak("%s %d/%d", Path.Title(name), rank, top) or "")
end

-- what a walkthrough can point at
page.parts = function() return part end

BN.Page(page)

-- /bull path tailoring
function Path.Command(rest)
  BN.OpenPage("path", rest and match(rest, "%S") and rest or nil)
end
