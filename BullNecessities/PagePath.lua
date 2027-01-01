-- The page Step by step: at the left all professions with how good you are, at the right what to do now for the one that you've picked, with the button that lets Moophisto lead you through all of it, and below
-- the whole way from 1 to 450. What's next is worked out in Path.lua.

local _, BN = ...

local UI, Path = BN.UI, BN.Path
local format, match = string.format, string.match
local max, min = math.max, math.min

local LEFT, AT, RIGHT = 196, 206, 446   -- how wide the list is, where the right side begins, and how wide that is
local HIGH = 26                         -- of a profession in the list
local CARD = 150                        -- what to do now
local ROWS, ROW = 8, 20                 -- the steps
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

  return text .. "\n" .. BN.Tongue(SOURCE[recipe.learn.kind]) .. (recipe.learn.skill > 1 and ", " .. BN.Speak("from skill %d on", recipe.learn.skill) or "")
end

-- the whole way, with the ranks of the trainers in between
local function Steps(trade)
  local rank, top = Path.Rank(trade)
  local list, tier = {}, 1
  local ranks = BN.CRAFTS.ranks[trade]

  local function Rank(number)
    local row = ranks[number]
    local real = BN.Under(BN.db, "trainers")[row[5]]

    list[#list + 1] = { train = number, from = max(1, (number - 1) * 75), level = real and real[1] or row[2], cost = real and real[2] or row[3], done = top ~= nil and top >= number * 75,
      here = top == nil and number == 1 or top == (number - 1) * 75 and rank >= top }
  end

  Rank(1)

  for _, one in ipairs(Path.Way(trade)) do
    while tier < 6 and one.from >= tier * 75 do
      tier = tier + 1
      Rank(tier)
    end

    local recipe = one.spell and Path.Recipe(one.spell)
    local item = { from = one.from, to = one.to, spell = one.spell, item = one.item, fish = one.fish, recipe = recipe, done = rank ~= nil and rank >= one.to, here = rank ~= nil and rank >= one.from and rank < one.to }

    item.count = recipe and Path.Tries(recipe, one.from, one.to)
    item.tipTitle, item.tip = recipe and Path.Name(recipe) or nil, Tip(one)
    list[#list + 1] = item
  end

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
  local box = UI.Box(frame, 0, 0, LEFT, #items * HIGH + 6)

  part.box = box
  part.list = UI.List(box, 1, -3, LEFT - 2, #items, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -4, 18, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 32, -8, 106)
    row.rank = UI.Line(row, "GameFontHighlightSmall", LEFT - 62, -8, 52, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(BN.Trades.Icon(item.name))
    row.icon:SetAlpha(item.rank and 1 or 0.45)
    BN.Verbatim(row.name, Path.Title(item.name))
    row.name:SetTextColor(item.rank and 0.98 or 0.66, item.rank and 0.94 or 0.6, item.rank and 0.86 or 0.68)
    row.rank:SetText(item.rank and format("%d/%d", item.rank, item.top) or "")
    row.rank:SetTextColor(0.55, 0.85, 0.6)
  end, function(item)
    chosen, jump = item, true

    if Path.On() and Path.Trade() ~= item.name then
      -- a look at another one doesn't stop what's on
      BN.Changed()
    end
  end)

  local card = UI.Box(frame, AT, 0, RIGHT, CARD, 0.85, 0.4)

  part.card = card
  part.icon = UI.Icon(card, 14, -14, 38)
  part.head = UI.Line(card, "GameFontHighlightSmall", 62, -12, RIGHT - 76)
  part.head:SetTextColor(0.66, 0.6, 0.68)
  part.title = UI.Line(card, "GameFontNormalLarge", 62, -27, RIGHT - 76)
  part.line = UI.Line(card, "GameFontHighlight", 14, -60, RIGHT - 28)
  part.note = UI.Line(card, "GameFontHighlightSmall", 14, -79, RIGHT - 28)
  part.note:SetTextColor(0.86, 0.76, 0.56)
  part.bar = UI.Bar(card, 14, -98, RIGHT - 28, 12, 0.36, 0.62, 0.4)
  part.go = UI.Button(card, "", 14, -116, 180, function()
    if Path.On() and Path.Trade() == chosen.name then
      Path.Stop()
    else
      Path.Begin(chosen.name)
    end
  end, "main", 26)
  UI.Tip(part.go, function() return Path.On() and Path.Trade() == chosen.name and "Stop" or "Lead me" end, "Moophisto leads you from one step to the next, and the pointer says what to do. It goes on after the next login.")
  part.act = UI.Button(card, "", 202, -116, 150, function(self)
    if self.action then
      self.action[2]()
    end
  end, "plain", 26)
  UI.Tip(part.act, function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
  UI.Cover(part.act, function() return part.act.action and part.act.action.macro end, function() end)

  part.from = UI.Line(frame, "GameFontHighlightSmall", AT + 2, -CARD - 12, 70)
  part.from:SetText("Materials")
  part.sources = UI.Choice(frame, AT + 74, -CARD - 7, SOURCES, function() return Path.Buys() and "buy" or "own" end, function(key) Path.Set("buy", key == "buy") end, 21)
  part.food = UI.Choice(frame, AT + RIGHT - 136, -CARD - 7, FOOD, function() return Path.Kind("cooking") end, function(key)
    jump = true
    Path.Set("cooking", key)
  end, 21)
  part.about = UI.Line(frame, "GameFontHighlightSmall", AT + 2, -CARD - 12, RIGHT - 4)
  part.about:SetTextColor(0.78, 0.72, 0.8)

  local way = UI.Box(frame, AT, -CARD - 33, RIGHT, ROWS * ROW + 6)

  part.way = way
  part.steps = UI.List(way, 1, -3, RIGHT - 2, ROWS, ROW, function(row)
    row.tick = UI.Art(row, "Tick", 5, -2, 15, 15, "OVERLAY")
    row.dot = UI.Art(row, "Dot", 9, -6, 8, 8, "OVERLAY")
    row.dot:SetVertexColor(1, 0.72, 0.25)
    row.from = UI.Line(row, "GameFontHighlightSmall", 24, -5, 56)
    row.icon = UI.Icon(row, 84, -2, 16, "ARTWORK")
    row.name = UI.Line(row, "GameFontHighlightSmall", 106, -5, 222)
    row.more = UI.Line(row, "GameFontHighlightSmall", RIGHT - 116, -5, 98, "RIGHT")
    row.more:SetTextColor(0.66, 0.6, 0.68)
  end, function(row, item)
    local light = item.here and 1 or item.done and 0.6 or 0.86

    UI.Show(row.tick, item.done)
    UI.Show(row.dot, item.here)
    row.from:SetText(item.train and format("%d", item.from) or format("%d - %d", item.from, item.to))
    row.from:SetTextColor(light, light * 0.9, light * 0.8)
    row.name:SetTextColor(light, item.train and light * 0.82 or light * 0.95, item.train and light * 0.5 or light * 0.88)
    row.icon:SetTexture(item.train and "Interface\\Icons\\INV_Misc_Book_09" or item.fish and BN.Trades.Icon("fishing") or item.spell and select(3, GetSpellInfo(item.spell)) or item.item and GetItemIcon(item.item)
      or BN.Trades.Icon(chosen.name))

    if item.train then
      row.name:SetText(BN.Speak("Trainer: %s", BN.Tongue(Path.RANKS[item.train])))
      row.more:SetText(item.level > 1 and BN.Speak("level %d", item.level) or "")
    elseif item.fish then
      row.name:SetText("Fish in any water")
      row.more:SetText("")
    elseif item.recipe then
      BN.Verbatim(row.name, Path.Name(item.recipe))
      row.more:SetText(BN.Speak("about %d", item.count))
    else
      BN.Verbatim(row.name, chosen.name == "skinning" and BN.Tongue("Beasts of the right level") or Path.Item(item.item))
      row.more:SetText("")
    end
  end, function(item)
    if item.recipe and IsModifiedClick and IsModifiedClick("CHATLINK") and GetSpellLink then
      ChatEdit_InsertLink(GetSpellLink(item.spell))
    end
  end)

  part.foot = UI.Line(frame, "GameFontHighlightSmall", AT + 2, -CARD - 33 - ROWS * ROW - 11, RIGHT - 4)
  part.foot:SetTextColor(0.62, 0.56, 0.64)
  part.foot:SetText("Worked out from the original game. What your trainers and recipes say here goes first.")
end

function page.refresh()
  if not chosen then
    page.show()
  end

  local name = chosen.name
  local rank, top = Path.Rank(name)
  local step = Path.Now(name)
  local on = Path.On() and Path.Trade() == name
  local crafts = BN.CRAFTS.ways[name] ~= nil

  Sorted()
  part.list.selected = chosen
  part.list:Set(items)
  part.icon:SetTexture(BN.Trades.Icon(name))
  part.head:SetText(rank and BN.Speak("%s, now", Path.Title(name)) or Path.Title(name))
  part.title:SetText(step.title)

  local line, note = step.line, step.note

  if step.kind == "farm" then
    local thing, place = Path.Spot(step)

    if place then
      local low, high = place.low or 1, place.high or place.low or 1

      line = (high > low and BN.Speak("%s, level %d to %d", place.zone and place.zone.name or "", low, high) or BN.Speak("%s, level %d", place.zone and place.zone.name or "", low)) .. (step.goal and "  -  " .. BN.Speak("you have %d", (Path.Count(thing.id))) or "")
      note = BN.Farm.TooHard(place) and BN.Speak("That's above you, level %d. Level first, or buy it", UnitLevel("player")) or step.note or step.goal and step.for_ and BN.Speak("for %s", Path.Name(step.for_)) or step.line or note
    end
  elseif step.spot then
    note = note or BN.Where(step.spot)
  end

  part.line:SetText(line or "")
  part.note:SetText(note or "")
  part.bar:Set(rank and rank / 450 or 0, rank and format("%d / 450", rank) or "")
  part.go:Words(on and "Stop" or Path.Trade() == name and rank and "Go on" or "Lead me")
  part.go:Look(on and "quiet" or "main")
  UI.Show(part.go, step.kind ~= "done")

  -- what the step itself has: open the recipes, make them, learn it
  local action = step.kind ~= "done" and not (step.kind == "farm") and Path.Buttons(step) or nil

  action = action and action[1] ~= "Stop" and action or nil
  part.act.action = action
  UI.Show(part.act, action)

  if action then
    part.act:Words(action[1])
  end

  UI.Show(part.from, rank and crafts)
  part.sources:Show(rank ~= nil and crafts)
  part.food:Show(rank ~= nil and name == "cooking")
  UI.Show(part.about, not (rank and crafts))
  part.about:SetText(ABOUT[name])
  part.sources:Refresh()
  part.food:Refresh()

  local steps = Steps(name)

  for index, one in ipairs(steps) do
    if one.here and jump then
      part.steps:To(max(1, min(index - 1, #steps - ROWS + 1)))
      jump = false
    end
  end

  if jump then
    part.steps:To(1)
    jump = false
  end

  part.steps:Set(steps)
  BN.HeadLine(rank and BN.Speak("%s %d/%d", Path.Title(name), rank, top) or "")
end

-- what a walkthrough can point at
page.parts = function() return part end

BN.Page(page)

-- /bull path tailoring
function Path.Command(rest)
  BN.OpenPage("path", rest and match(rest, "%S") and rest or nil)
end
