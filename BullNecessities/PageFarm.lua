-- The page Moo's Farm: at the left what you can farm, with what your contracts need on top, at the right its places, and the one button that sends the
-- hand there.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Farm, Skin = BN.UI, BN.Farm, MooSkin
local format, gsub = string.format, string.gsub

local LEFT, RIGHT = 236, 404            -- how wide the two sides are
local AT = 248                          -- where the right one begins
local ROWS, HIGH = 15, 20
local PLACES, TALL = 9, 24
local SIDE = 59                         -- how far down the names of the columns are, below what the thing is
local FOOT = 340                        -- how far down the buttons are
local OWN = 108                         -- how wide the number of what you have is, at the right of the name
local BOSSES = 5                        -- bosses below the places of a material

local page = { name = "farm", title = "Moo's Farm", plain = "where to get what", moo = 10, hat = "HatFarm", tip =
  "Cloth, leather, ore, herbs, enchanting materials, tomes, affixes: who has it, how often, and where. Moophisto leads you there, and from one group of creatures to the next." }

local text = ""                         -- what's in the search
local open                              -- the group whose things are shown
local chosen, place                     -- the thing, and the place of it that you've picked
local clicked                           -- which part of the list it was picked from: the head's title, or the key of a group
local jump = false                      -- the list should show the marked row
local part = {}

page.running = Farm.On

-- what the list at the left shows: { head }, { group } or { thing, need, have }
local function Items()
  local list = {}

  if text ~= "" then
    for _, thing in ipairs(Farm.Search(text)) do
      list[#list + 1] = { thing = thing }
    end

    return list
  end

  local needs = Farm.Needs()

  if needs[1] then
    list[1] = { head = "What you need now" }

    for _, one in ipairs(needs) do
      list[#list + 1] = { thing = one.thing, need = one.need, have = one.have, from = one.from, part = "needs" }
    end
  end

  for _, group in ipairs(Farm.Groups()) do
    list[#list + 1] = { group = group }

    if open == group.key then
      for _, thing in ipairs(group.things) do
        list[#list + 1] = { thing = thing, part = group.key }
      end
    end
  end

  return list
end

local function Levels(one)
  return one.low == one.high and tostring(one.low) or format("%d-%d", one.low, one.high)
end

-- the rank that you know, or else which specialization it's for
local function Knows(affix)
  local rank = BN.LearnedAffix(affix.family)

  return rank and (rank >= 5 and UI.GREEN or UI.WHITE) .. (BN.ROMAN[rank] or rank) .. "|r" or affix.spec ~= "" and UI.GREY .. (string.match(affix.spec, "^(%a+) ") or affix.spec) .. "|r" or ""
end

-- has this character learned the tome of an Echo? Nothing when nobody knows, or when it's for another class.
local function Learned(echo)
  local open, sure = false, false

  if echo then
    open, sure = BN.Echoes.Unlocked(echo)
  end

  return open and sure and UI.GREEN .. "known|r" or UI.GREY .. "tome|r"
end

local function Percent(chance)
  return gsub(format("%.1f", chance), "%.0$", "") .. "%"
end

local function Names(names, most)
  local list = {}

  for index = 1, math.min(#names, most) do
    list[index] = names[index]
  end

  return table.concat(list, ", ") .. (#names > most and format(" and %d more", #names - most) or "")
end

local function PlaceTip(one)
  local late, now = Farm.Locked(one)

  if late then
    return one.boss, format("%s isn't open yet: it comes with release %d, and the realm is at %d.", one.place, late, now)
  elseif one.boss then
    return one.boss, format("%s in %s. %s, that's %s.%s", one.raid and "A raid boss" or "A dungeon boss", one.place, Farm.Percent(one), Farm.Runs(one), one.dungeon and
      "\n\nMoophisto leads you to the door." or "\n\nI don't know where the door is, so Moophisto stays home.")
  elseif one.stops then
    return one.zone.name, format("A round of %d stops. The zone has %d places where it can be, and only some of them have one at a time.", #one.stops, one.many)
  end

  if chosen.gear then
    return one.zone.name, format("%s.\n\nLevel %s, about %d of them close together. %s of them drop gear for it.", Names(one.names, 9), Levels(one), one.many, Percent(one.chance))
  end

  return one.zone.name, format("%s.\n\nLevel %s, about %d of them close together. %s of them have it.", Names(one.names, 9), Levels(one), one.many, one.chance > 0 and Percent(one.chance) or "Nobody knows how many")
end

-- small and quiet: a heading above a column, or a second line
local function Quiet(parent, x, y, width, justify)
  return Skin.Ink(UI.Line(parent, "GameFontHighlightSmall", x, y, width, justify), "soft")
end

function page.build(frame)
  part.search = UI.Input(frame, 0, 0, LEFT, 40, "Search, tomes and affixes too", function(value) text = strtrim(value) end)

  local box = UI.Box(frame, 0, -28, LEFT, ROWS * HIGH + 4)

  part.nodes = UI.Button(frame, "Herbs, ore and chests around me", 0, -FOOT, LEFT, function() BN.OpenPage("nodes") end, "quiet", 30)
  UI.Tip(part.nodes, "Herbs, ore, chests and pools", "What's around you, which ones have been gathered and when the next one is due. They're on the map over the screen and on the world map, too.")
  part.list = UI.List(box, 1, -2, LEFT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 24, -2, 16, "ARTWORK")
    -- what an affix is good for has a color of its own
    row.kind = UI.Art(row, "Dot", 12, -7, 6, 6)
    row.name = UI.Line(row, "GameFontHighlightSmall", 46, -4, 126)
    -- folded up it points to the right, and open it points down
    row.shut = Skin.Fill(UI.Art(row, "Chevron", 8, -5, 9, 9), "faint")
    row.open = Skin.Fill(UI.Art(row, "Down", 8, -5, 9, 9), "ink")
    row.head = UI.Line(row, "GameFontHighlightSmall", 24, -4, 150)
    row.count = Quiet(row, 156, -4, 62, "RIGHT")
  end, function(row, item)
    local thing = item.thing

    UI.Show(row.icon, thing ~= nil)
    BN.KindDot(row.kind, thing and thing.affix and thing.affix.sort)
    UI.Show(row.name, thing ~= nil)
    UI.Show(row.head, thing == nil)
    UI.Show(row.shut, item.group ~= nil and open ~= item.group.key)
    UI.Show(row.open, item.group ~= nil and open == item.group.key)

    if thing then
      local short = gsub(thing.name, "^Tome of Echo: ", "")
      local tome = short ~= thing.name

      row.icon:SetTexture(thing.icon or GetItemIcon(thing.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
      -- every one of them begins like that, and then there's no room for the word that you look for
      row.name:SetText(short)
      row.count:SetText(thing.affix and Knows(thing.affix) or tome and Learned(thing.echo) or item.need and (item.need > 0 and format("%s%d/%d|r", item.have >= item.need and UI.GREEN or UI.WHITE, item.have, item.need) or tostring(item.have)) or "")
      item.tipTitle = thing.name
      item.tip = thing.affix and format("%s, for %s.\n\n%s.\n\n%s", BN.Kind(thing.affix.sort), BN.Drops.Who(thing.affix), thing.affix.what, BN.Drops.Line(thing.affix) or "") or item.from == "track" and format("You track it in Moophisto's Tradesman Panel, and you have %d.", item.have) or item.need and format("%s wants %d, and you have %d.", item.from == "contract" and "The call board" or item.from == "wishlist" and "Your wishlist" or
        "Your queue", item.need, item.have) or nil
    else
      local group = item.group

      row.head:SetText(item.head or group.title)
      Skin.Ink(row.head, item.head and "soft" or "ink")
      row.head:ClearAllPoints()
      row.head:SetPoint("TOPLEFT", group and 24 or 8, -4)
      row.count:SetText(group and #group.things or "")
      item.tipTitle, item.tip = nil, nil
    end
  end, function(item)
    if item.group then
      open = open ~= item.group.key and item.group.key or nil
    elseif item.thing then
      chosen, place, clicked = Farm.Thing(item.thing.id), nil, item.part
      chosen.echo = chosen.echo or item.thing.echo
      part.goal = item.need and item.need > 0 and item.need or nil
      part.want:Write(part.goal and tostring(part.goal) or "")
    end
  end)

  -- the right side: one for things, and one for affixes (ViewDrops.lua)
  part.drops = BN.DropsView(frame, AT, RIGHT)
  part.plain = CreateFrame("Frame", nil, frame)
  part.plain:SetAllPoints()

  local side = UI.Box(part.plain, AT, 0, RIGHT, SIDE + 17 + PLACES * TALL + 2)

  part.icon = UI.Icon(side, 10, -11, 34, "ARTWORK")
  part.name = UI.Line(side, "GameFontNormalLarge", 54, -11, RIGHT - 64)
  part.sum = Quiet(side, 54, -32, RIGHT - 64)
  -- what you have stands large at the right, and below it what that number is
  part.own = UI.Line(side, "GameFontNormalLarge", RIGHT - OWN - 12, -11, OWN, "RIGHT")
  part.ownWord = Quiet(side, RIGHT - OWN - 12, -32, OWN, "RIGHT")

  part.heads = {}

  for index, head in ipairs({ { 10, 120, "LEFT" }, { 134, 44, "LEFT" }, { 182, 130, "LEFT" }, { 316, 72, "RIGHT" } }) do
    part.heads[index] = Quiet(side, head[1], -SIDE, head[2], head[3])
  end

  part.places = UI.List(side, 1, -SIDE - 17, RIGHT - 2, PLACES, TALL, function(row)
    row.where = UI.Line(row, "GameFontHighlightSmall", 9, -6, 120)
    row.level = UI.Line(row, "GameFontHighlightSmall", 133, -6, 44)
    row.who = Quiet(row, 181, -6, 146)
    row.chance = UI.Line(row, "GameFontHighlightSmall", 315, -6, 72, "RIGHT")
  end, function(row, one)
    -- gray: you can't get there yet
    local off = one.boss and Farm.Locked(one) or not one.boss and not Farm.TooHard(one) and not Farm.Reaches(one)
    local late = one.boss and Farm.Locked(one)

    row.where:SetText(one.boss and one.place or one.zone.name)
    Skin.Ink(row.where, off and "faint" or "ink")
    row.level:SetText(one.boss and (one.raid and "raid" or "boss") or Levels(one))
    row.who:SetText(one.boss and one.boss or one.stops and tostring(#one.stops) or Names(one.names, 1))
    Skin.Ink(row.who, off and "faint" or "soft")
    -- a column in which nobody knows anything only takes the room from those who have it
    row.who:SetWidth(part.known and 138 or 206)

    local unknown = not one.stops and not one.boss and (one.chance >= 100 and chosen.hint or one.chance <= 0) and true or false

    Skin.Ink(row.chance, unknown and "faint" or "ink")
    row.chance:SetText(not part.known and "" or unknown and "-" or late and UI.EMBER .. format("release %d", late) .. "|r" or one.stops and tostring(one.many) or one.boss and (one.normal <= 0 and one.best > 0 and UI.EMBER .. "Torment|r " or "") ..
      (gsub(Farm.Percent(one), " on Torment", "")) or (Percent(one.chance)))

    -- orange is too hard, and what the game has in gray brings no experience any more
    local hue = not one.boss and GetQuestDifficultyColor(one.high)

    Skin.Ink(row.level, not one.boss and Farm.TooHard(one) and "warn" or (not hue or hue.r == hue.g and hue.g == hue.b) and "soft" or "ink")
    one.tipTitle, one.tip = PlaceTip(one)

    if off and not one.boss then
      one.tip = one.tip .. (one.map == BN.map and "\n\nThis is one of the other side's home zones, and guards kill beginners there." or "\n\nYou have no waystone on that continent yet.")
    end
  end, function(one) place = one end)

  -- why one with a small chance can stand on top
  part.order = Quiet(part.plain, AT + 2, -300, RIGHT - 4)
  part.about = UI.Label(part.plain, "GameFontHighlightSmall", AT + 2, -300, RIGHT - 4)
  Skin.Ink(part.about, "soft")
  part.wantWord = Quiet(part.plain, AT + 2, -FOOT - 9, 62)
  part.wantWord:SetText("How many")
  part.want = UI.Input(part.plain, AT + 66, -FOOT - 5, 52, 5, "any", function(value) part.goal = tonumber(value) end)
  -- nobody needs more than one of a tome, so there's room for the other way to get it
  part.buy = UI.Button(part.plain, "Buy it", AT, -FOOT, 118, function() BN.BuyNamed(chosen.name) end, "plain", 30)
  UI.Tip(part.buy, "Buy it", function()
    local binds = chosen.echo and BN.BindsTome(chosen.echo)

    return binds and "This one binds when it's picked up, so nobody can sell it." or "Looks for it at the auction house, in Moophisto's Tradesman Panel. The page Echo tomes there has a lasso, too: it waits until somebody sells it for your price."
  end)
  -- what comes first when you can't gather it yet
  part.learn = UI.Button(part.plain, "", AT, -FOOT, 118, function() BN.OpenPage("path", part.skill) end, "main", 30)
  UI.Tip(part.learn, function() return part.skill and BN.Speak("Learn %s", BN.Tongue(part.skill)) end, "Opens Step by step for it: the trainer comes first, and then what to do from skill to skill.")
  part.go = UI.Button(part.plain, "", AT + 126, -FOOT, 172, function()
    if part.on then
      Farm.End()
      BN.SetMode(nil)
    elseif chosen and place then
      Farm.Begin(chosen, place, part.goal)
      BN.CloseWindow()
    end
  end, "main", 30)
  UI.Tip(part.go, function() return part.on and "Stop" or "Lead me there" end, function()
    return part.on and "Moophisto is free again." or "Moophisto goes to the nearest group of them. When you've been there it goes on to the next one, and it comes back when they do." .. ((BN.Mode() == "routes" or
      BN.Mode() == "level") and "\n\nWhat's on right now waits, and one click brings it back when you have enough." or "")
  end)
  part.travel = UI.Button(part.plain, "Teleport", AT + 306, -FOOT, 98, function()
    local spot = place and (place.dungeon or place)
    local stone = spot and spot.x and BN.StoneNear(spot)

    if stone then
      BN.Go(stone)
    end
  end, "plain", 30)
  UI.Tip(part.travel, "Teleport", function()
    local spot = place and (place.dungeon or place)

    return BN.StoneWords(spot and spot.x and spot)
  end)
end

function page.refresh()
  -- something to begin with: what you need, or else the best cloth for your level
  if not chosen then
    local first = Farm.Needs()[1]

    chosen, clicked = first and first.thing or Farm.First(), first and "needs" or nil
    open = not first and chosen.group and chosen.group.key or open
    jump = true
    part.goal = first and first.need > 0 and first.need or nil
    part.want:Write(part.goal and tostring(part.goal) or "")
  end

  -- the row that you've clicked, and not the first one with the same thing
  local list, mark = Items(), nil

  for index, item in ipairs(list) do
    if item.thing and item.thing.id == chosen.id and (not mark or item.part == clicked and list[mark].part ~= clicked) then
      mark = index
    end
  end

  part.list.selected = mark and list[mark] or nil

  if jump and mark then
    part.list:To(mark - 5)
  end

  jump = false
  part.list:Set(list, text ~= "" and "Nothing found. Try other words." or "")
  UI.Show(part.drops, chosen.affix ~= nil)
  UI.Show(part.plain, chosen.affix == nil)

  if chosen.affix then
    BN.HeadLine(Farm.On() and Farm.Run().thing.id ~= chosen.id and format("Farming: %s", Farm.Run().thing.name) or "")
    return part.drops:Refresh(chosen)
  end

  local bags, banks = BN.Have(chosen.id)
  local places = {}

  part.icon:SetTexture(GetItemIcon(chosen.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
  part.name:SetText(chosen.name)

  local skill, has = Farm.Skill(chosen)

  -- a tome is learned and not piled up
  local own = not chosen.tome or bags > 0
  local goal = part.goal and part.goal > 0 and part.goal
  local learned, sure = false, false

  if chosen.tome and chosen.echo then
    learned, sure = BN.Echoes.Unlocked(chosen.echo)
  end

  UI.Show(part.own, own)
  UI.Show(part.ownWord, own)
  part.name:SetWidth(own and RIGHT - 72 - OWN or RIGHT - 64)
  part.sum:SetWidth(own and RIGHT - 72 - OWN or RIGHT - 64)
  part.own:SetText(goal and BN.Speak("%d of %d", bags, goal) or BN.Number(bags))
  part.ownWord:SetText("in your bags")
  Skin.Ink(part.sum, skill and not has and "warn" or "soft")
  part.sum:SetText(skill and not has and format("You need %s for it.", skill) or banks > 0 and format("%d more in your banks", banks) or sure and (learned and "You've learned it."
    or "You haven't learned it yet.") or chosen.group and chosen.group.title or chosen.tome and "Echo tome" or "")

  -- what's out in the world comes first for a material, and the bosses for everything else
  local world = chosen.texts ~= nil and chosen.places[1] ~= nil

  for _, one in ipairs(world and Farm.Best(chosen) or {}) do
    places[#places + 1] = one
  end

  for index, boss in ipairs(Farm.Bosses(chosen)) do
    if not world or index <= BOSSES then
      places[#places + 1] = boss
    end
  end

  for _, one in ipairs(world and {} or Farm.Best(chosen)) do
    places[#places + 1] = one
  end

  local there = false

  for _, one in ipairs(places) do
    there = there or one == place
  end

  if not there then
    place = places[1]
  end

  part.places.selected = place
  part.known = places[1] == nil

  for _, one in ipairs(places) do
    part.known = part.known or one.stops ~= nil or one.boss ~= nil or one.chance > 0 and not (one.chance >= 100 and chosen.hint)
  end

  part.places:Set(places, "Nobody has written down yet where to get it.")

  local round = places[1] and places[1].stops

  part.heads[1]:SetText("Zone")
  part.heads[2]:SetText("Level")
  part.heads[3]:SetText(round and "Stops" or "Who has it")
  part.heads[4]:SetText(round and "Spots" or part.known and "Chance" or "")

  -- only creatures have both, how many there are and how often they have it
  local both = world and not round and places[2] ~= nil and part.known

  part.order:SetText(both and "The best ones first: many creatures count more than a high chance." or "")
  part.about:SetPoint("TOPLEFT", AT + 2, both and -314 or -300)

  local late, now = nil, nil

  if place then
    late, now = Farm.Locked(place)
  end

  -- the names are what you look for, so they're white
  local hard = place and not place.boss and Farm.TooHard(place)
  local torment = chosen.group and chosen.group.key == "torment"
  local why = hard and format("%sLevel %s, that's %d above you.|r ", UI.EMBER, Levels(place), place.low - UnitLevel("player")) or ""

  if not place then
    part.about:SetText(chosen.words or chosen.hint and format("Ebonhold says it can be found %s.", chosen.hint) or "")
  elseif late then
    part.about:SetText(format("%s%s isn't open yet.|r It comes with release %d, and the realm is at %d.", UI.EMBER, place.place, late, now))
  elseif chosen.words then
    part.about:SetText(why .. chosen.words)
  elseif torment then
    part.about:SetText(why .. "Only while a Torment is on. The higher it is, the more often.")
  elseif place.boss then
    part.about:SetText(format("The chance with %s is %s, that's %s.%s", place.boss, Farm.Percent(place), Farm.Runs(place), chosen.hint and not string.find(chosen.hint, place.boss, 1, true) and
      format(" It can also be found %s.", chosen.hint) or ""))
  elseif chosen.hint then
    part.about:SetText(why .. format("Ebonhold says it can be found %s, not how often. These places are my guess by their names.", chosen.hint))
  elseif place.stops then
    part.about:SetText(why .. format("Moophisto leads you around the zone from stop to stop. Only some of the places have one at a time, so ride past and go on.%s", skill and skill ~= "Skinning" and
      (skill == "Mining" and " Turn on \"Find Minerals\" at your minimap." or " Turn on \"Find Herbs\" at your minimap.") or ""))
  else
    part.about:SetText(why .. UI.WHITE .. Names(place.names, 4) .. ".|r Chances from the original game.")
  end

  local on = Farm.On() and Farm.Run().thing.id == chosen.id and Farm.Run().place == place

  part.on = on
  part.skill = skill and not has and skill or nil
  UI.Show(part.learn, part.skill)
  part.learn:Words(part.skill and BN.Speak("Learn %s", BN.Tongue(part.skill)) or "")
  UI.Go(part.go, on, not hard and not late and not part.skill, place and place.boss and not place.dungeon and "Keep it in view" or nil)
  part.go:Usable(place ~= nil and not late)

  local spot = place and (place.dungeon or place)

  part.travel:Usable(spot ~= nil and spot.x ~= nil and BN.StoneNear(spot) ~= nil)
  UI.Show(part.want, not chosen.tome and not part.skill)
  UI.Show(part.wantWord, not chosen.tome and not part.skill)
  UI.Show(part.buy, chosen.tome and not part.skill)
  BN.HeadLine(Farm.On() and not on and format("Farming: %s", Farm.Run().thing.name) or "")
end

-- more: the number of an item that something else has asked for, or words to look for
function page.show(more)
  local group = more and Farm.Group(more)
  local thing = more and not group and (Farm.Thing(more) or not tonumber(more) and Farm.Named(more))

  local before = chosen

  if thing then
    chosen, place, clicked = thing, nil, thing.group and thing.group.key or thing.affix and (thing.affix.classes == 0 and "affixes" or "affixclass") or nil
    open = clicked or open
    -- a tome is only in the list when somebody looks for it
    text = thing.tome and gsub(thing.name, "^Tome of Echo: ", "") or ""
    part.search:Write(text)
  elseif group then
    -- one of the groups in the list, unfolded, with its first thing
    open, clicked, text = more, more, ""
    chosen, place = Farm.Thing(group.things[1].id), nil
    part.search:Write("")
  elseif more and not tonumber(more) then
    text = more
    part.search:Write(more)
    chosen, place = Farm.Thing((Farm.Search(more)[1] or {}).id) or chosen, nil
  end

  jump = more ~= nil

  -- how many you wanted of something else doesn't count for this one
  if chosen ~= before and before then
    part.goal = nil
    part.want:Write("")
  end

  BN.AskBoard()
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ right = page.frame and { page.frame, AT, 0, RIGHT, 334 }, gobutton = part.drops and part.drops:IsShown() and part.drops.go or part.go }, { __index = part })
end

BN.Page(page)
