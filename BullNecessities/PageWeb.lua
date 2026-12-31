-- The page Moo's Web: a spider web of all Echoes of a life. It begins in the middle, where Moophisto sits, and goes round and round to level 80. Next
-- to each Echo hang the ones that were passed over, and where one was forgotten for an orb, the new one hangs from it. The skill tree of that
-- life is the other view, and every past life can be looked at, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Lives, Tree = BN.UI, BN.Echoes, BN.Lives, BN.Tree
local abs, cos, floor, max, min, pi, sin = math.abs, math.cos, math.floor, math.max, math.min, math.pi, math.sin
local concat, format, insert = table.concat, string.format, table.insert

local WIDE, SIDE = 444, 198             -- the web, and the column next to it
local HUB, TURN, APART = 122, 104, 50   -- where the spiral begins, how far its turns are apart, and one Echo from the next
local ALL = 79                          -- one Echo for every level from 2 to 80
local MOST = 1000                       -- steps of a skill tree that are drawn, that's all of them
local MIDDLE = 1500                     -- how far the common part of it goes
local MANY = 20                         -- names in one list of a tooltip

local page = { name = "web", title = "Moo's Web", plain = "Echoes, past lives", moo = 9, hat = "HatWeb", tip =
  "A spider web of every Echo that you've picked, with the ones that you passed over. Past lives and their skill trees, too." }

local part = {}
local view = "web"
local chosen                            -- the life that's shown, nil for the one that goes on
local drawn                             -- what's on the canvas: life, view, version

local RGB = { [0] = { 0.72, 0.72, 0.74 }, { 0.3, 0.85, 0.3 }, { 0.32, 0.62, 1 }, { 0.76, 0.5, 0.98 }, { 1, 0.6, 0.2 } }
local MONEY = { ash = { 1, 0.78, 0.35 }, shard = { 0.45, 0.76, 1 }, essence = { 0.82, 0.5, 1 }, artisan = { 0.5, 0.9, 0.55 } }
local WHO = { a = "picked by Bull Necessities by Moophisto", y = "picked by you", e = "picked by Ebonhold's auto accept", o = "picked by another addon", u = "made better with an orb",
  x = "nobody saw how it came" }

local function Life()
  return chosen or BN.me.life
end

-- Where the picks sit: an endless spiral with the same distance from each to the next. ox, oy: the way to the outside.
local places = {}

local function PlaceOf(index)
  for at = #places + 1, index do
    local before = places[at - 1]
    local angle = before and before.angle + APART / before.radius or 0
    local radius = HUB + TURN * angle / (2 * pi)
    local ox, oy = sin(angle), cos(angle)

    places[at] = { x = ox * radius, y = oy * radius, ox = ox, oy = oy, angle = angle, radius = radius }
  end

  return places[index]
end

local function Icon(id)
  local _, _, icon = GetSpellInfo(id)

  return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function Pick(pick, x, y, size, index)
  local color = RGB[Echoes.Quality(pick.id)] or RGB[0]
  local gone = pick.lost > 0

  return part.canvas:Node(x, y, size, Icon(pick.id), gone and 0.4 or color[1], gone and 0.32 or color[2], gone and 0.45 or color[3], { pick = pick, index = index }, gone)
end

-- The ones that lay next to it: small, at its outer side, each on a thread of its own. split: there's a branch in the middle, so they go to both sides of it.
local function Over(pick, place, split)
  local count = min(4, #pick.others)

  for at = 1, count do
    local aside = split and (at % 2 == 0 and 1 or -1) * (21 + 15 * floor((at - 1) / 2)) or (at - (count + 1) / 2) * 16
    local x, y = place.x + place.ox * 28 + place.oy * aside, place.y + place.oy * 28 - place.ox * aside

    part.canvas:Line(place.x + place.ox * 12, place.y + place.oy * 12, x, y, 1.2, 0.86, 0.8, 0.95, 0.5)

    local picture = part.canvas:Picture(x, y, 13, Icon(pick.others[at]), 0.85)

    if picture.SetDesaturated then
      picture:SetDesaturated(true)
    end
  end
end

-- What came after an Echo was forgotten, and maybe that one was forgotten again: a branch to the outside. Only the last one has its full size.
local function Branch(place, chain, picks)
  local fromX, fromY = place.x, place.y
  local shown = #chain > 2 and { chain[1], chain[#chain] } or chain

  for at, index in ipairs(shown) do
    local last = at == #shown
    local far = #shown == 1 and 47 or at == 1 and 38 or 68
    local x, y = place.x + place.ox * far, place.y + place.oy * far

    part.canvas:Line(fromX, fromY, x, y, 2.4, 0.78, 0.42, 1, 0.95)
    Pick(picks[index], x, y, last and 25 or 19, index)
    fromX, fromY = x, y
  end

  if #chain > 2 then
    part.canvas:Text(place.x + place.ox * 53 + place.oy * 13, place.y + place.oy * 53 - place.ox * 13, "x" .. #chain, 0.85, 0.6, 1)
  end
end

local function DrawWeb(one)
  local canvas, picks = part.canvas, Lives.Picks(one)
  local line, child = {}, {}

  for index, pick in ipairs(picks) do
    if pick.parent > 0 and picks[pick.parent] and pick.parent < index then
      child[pick.parent] = index
    else
      line[#line + 1] = index
    end
  end

  -- one place for every level that's still to come
  local ahead = one.ended and 0 or max(0, 80 - (one.level or 1))
  local last = max(ALL, #line + ahead)
  local rim = PlaceOf(last).radius + 44
  local ten = 10

  -- the level that a pick belongs to: at the first one, and then at the first one after every ten
  local function Number(at, level, lit)
    local place = PlaceOf(at)
    local aside = at == 1 and 14 or 0

    canvas:Text(place.x - place.ox * 36 + place.oy * aside, place.y - place.oy * 36 - place.ox * aside, tostring(level), lit and 1 or 0.7, lit and 0.82 or 0.66, lit and 0.45 or 0.78)
  end

  for k = 0, 11 do
    local angle = k * pi / 6

    canvas:Line(sin(angle) * 40, cos(angle) * 40, sin(angle) * rim, cos(angle) * rim, 1.7, 0.82, 0.78, 0.96, 0.3)
  end

  -- a thread in the middle between two turns, from spoke to spoke. It hangs through a bit.
  local ox, oy

  for k = -8, floor(PlaceOf(last).angle * 6 / pi) + 2 do
    local angle = k * pi / 6
    local radius = HUB + TURN * (angle / (2 * pi) + 0.5)
    local x, y = sin(angle) * radius, cos(angle) * radius

    if ox and radius < rim then
      local mx, my = (x + ox) / 2 * 0.955, (y + oy) / 2 * 0.955

      canvas:Line(ox, oy, mx, my, 1.4, 0.82, 0.78, 0.96, 0.22)
      canvas:Line(mx, my, x, y, 1.4, 0.82, 0.78, 0.96, 0.22)
    end

    ox, oy = x, y
  end

  for at = 1, last do
    local place, before = PlaceOf(at), at > 1 and PlaceOf(at - 1) or { x = 0, y = 50 }

    if at <= #line then
      canvas:Line(before.x, before.y, place.x, place.y, 2.6, 1, 0.8, 0.42, 0.8)
    else
      canvas:Line(before.x, before.y, place.x, place.y, 1.7, 0.82, 0.78, 0.96, 0.34)
      canvas:Dot(place.x, place.y, 7, 0.82, 0.78, 0.96, 0.4)
    end

    local level = at <= #line and picks[line[at]].level or at > #line and at <= #line + ahead and one.level + at - #line or 0

    -- those from before the web began have none
    if level > 0 and (at == 1 or level >= ten) then
      Number(at, level, at <= #line)
      ten = max(ten, (floor(level / 10) + 1) * 10)
    end
  end

  for at, index in ipairs(line) do
    local pick, place = picks[index], PlaceOf(at)
    local chain, step = {}, child[index]

    while step and #chain < 200 do
      chain[#chain + 1], step = step, child[step]
    end

    Over(pick, place, #chain > 0)

    if #chain > 0 then
      Branch(place, chain, picks)
    end

    Pick(pick, place.x, place.y, 30, index)
  end

  canvas:Picture(0, 0, 188, BN.ART .. "Spider", 1, true)

  -- the ones that stay for good sit next to him
  local perm = type(one.perm) == "table" and one.perm or {}

  for at, id in ipairs(perm) do
    local angle = (at - (#perm + 1) / 2) * min(0.36, 2 * pi / #perm) + pi

    canvas:Node(sin(angle) * 86, cos(angle) * 86, 21, Icon(id), 1, 0.82, 0.4, { perm = id })
  end

  return rim
end

local function DrawTree(one)
  local canvas, ranks = part.canvas, Lives.Tree(one)
  local nodes, bought, count = {}, {}, 0

  if not ranks then
    return nil, one.ended and "The skill tree of this life wasn't written down." or Tree.Waking() and "One moment, Ebonhold is still building its skill tree." or
      "I don't know this skill tree yet. It's written down as soon as Ebonhold has loaded it, so open its skill tree once."
  end

  for _, node in ipairs(Tree.Nodes()) do
    nodes[node.id] = node

    if (ranks[node.id] or 0) > 0 and not node.classId and node.x and node.y and count < MOST then
      bought[node.id], count = node, count + 1
    end
  end

  if count == 0 then
    return nil, next(nodes) and "The skill tree is still empty." or "Ebonhold's skill tree isn't here yet. Open it once, then come back."
  end

  -- The classes have trees of their own far outside. They're drawn, but the first look is at the middle, if there's anything.
  local inside = 0

  for _, node in pairs(bought) do
    inside = inside + (max(abs(node.x), abs(node.y)) <= MIDDLE and 1 or 0)
  end

  local left, right, bottom, top = 1e9, -1e9, 1e9, -1e9

  for _, node in ipairs(Tree.Nodes()) do
    local parents = not node.classId and node.x and Tree.Parents(node.id) or {}
    local mine, near = bought[node.id], false

    for _, parent in ipairs(parents) do
      local from = bought[parent]

      if from then
        near = true
        canvas:Line(from.x, from.y, node.x, node.y, mine and 5 or 2.5, mine and 1 or 0.8, mine and 0.78 or 0.76, mine and 0.38 or 0.92, mine and 0.85 or 0.25)
      end
    end

    if mine then
      local color = MONEY[node.currency or "ash"] or MONEY.ash
      local name, icon, spell = Tree.Node(node.id, ranks[node.id])

      canvas:Node(node.x, node.y, 38, icon, color[1], color[2], color[3], { step = name, spell = spell, rank = ranks[node.id] })

      if inside == 0 or max(abs(node.x), abs(node.y)) <= MIDDLE then
        left, right, bottom, top = min(left, node.x), max(right, node.x), min(bottom, node.y), max(top, node.y)
      end
    elseif near then
      canvas:Dot(node.x, node.y, 16, 0.8, 0.76, 0.92, 0.35)
    end
  end

  return { left - 70, bottom - 70, right + 70, top + 70 }
end

local function Draw(fresh)
  local one = Life()
  local key = format("%s %s", view, tostring(Lives.IsNow(one) and Lives.version or 0))

  if drawn and drawn[1] == one and drawn[2] == key then
    return
  end

  -- a new Echo doesn't move what you're looking at
  local same = drawn and drawn[1] == one and drawn[3] == view and not fresh
  local fits, why

  drawn = { one, key, view }
  part.canvas:Clear()

  if view == "web" then
    local rim = DrawWeb(one)

    fits = { -rim, -rim, rim, rim }
  else
    fits, why = DrawTree(one)
  end

  part.nothing:SetText(why or "")
  part.hint:SetText(view ~= "web" and "Drag it around, zoom with the wheel, and point at a step to see what it does." or #Lives.Picks(one) == 0 and
    "Your Echoes will hang here from level 2 on, with the ones that you passed over." or "Gray: passed over. Purple: swapped with an orb. Drag, zoom with the wheel, point at one.")

  if fits and not (same and part.fitted) then
    part.canvas:Fit(fits[1], fits[2], fits[3], fits[4])
    part.fitted = true
  end
end

-- what the mouse says

local function Named(id)
  return format("|T%s:14|t %s", Icon(id), Echoes.Color(GetSpellInfo(id) or "Echo", Echoes.Quality(id)))
end

local function Several(title, list)
  if #list > 0 then
    GameTooltip:AddLine(BN.Tongue(title), 0.72, 0.66, 0.75)

    -- the same one can lie there twice
    for at = 1, min(MANY, #list) do
      GameTooltip:AddLine("  " .. Named(list[at]), 1, 1, 1)
    end

    if #list > MANY then
      GameTooltip:AddLine(BN.Tongue(format("  and %d more", #list - MANY)), 0.72, 0.66, 0.75)
    end
  end
end

local function Tip(node)
  local item = node.item
  local pick = item.pick

  GameTooltip:SetOwner(node, "ANCHOR_RIGHT")

  if item.step then
    if item.spell then
      GameTooltip:SetHyperlink("spell:" .. item.spell)
      BN.TipNumbers(GameTooltip)
    else
      GameTooltip:SetText(item.step, 1, 0.82, 0.4)
    end

    GameTooltip:AddLine(BN.Tongue(format("Rank %d", item.rank)), 1, 0.7, 0.28)
    GameTooltip:Show()
    return
  end

  GameTooltip:SetHyperlink("spell:" .. (item.perm or pick.id))
  BN.TipNumbers(GameTooltip)

  if item.perm then
    GameTooltip:AddLine(BN.Tongue("Permanent, it was there before this life."), 1, 0.7, 0.28, 1)
    GameTooltip:Show()
    return
  end

  local picks = Lives.Picks(Life())

  GameTooltip:AddLine(BN.Tongue(pick.level > 0 and format("Level %d, %s", pick.level, WHO[pick.who] or WHO.x) or "From before this web began"), 1, 0.7, 0.28, 1)

  if pick.parent > 0 and picks[pick.parent] then
    GameTooltip:AddLine(BN.Tongue("Came for " .. Named(picks[pick.parent].id) .. ", swapped with an orb"), 1, 1, 1, 1)

    -- and what was there even before that, because the web only shows the first and the last of a long row
    local before, at, steps = {}, picks[pick.parent], 0

    while at.parent > 0 and picks[at.parent] and steps < 50 do
      at, steps = picks[at.parent], steps + 1
      before[#before + 1] = at.id
    end

    Several("Before that:", before)
  end

  Several("Passed over:", pick.others)
  Several("Rerolled before that:", pick.rolled)
  Several("Banished:", pick.banished)

  if pick.lost == Lives.AWAY then
    GameTooltip:AddLine(BN.Tongue("It went away with another loadout."), 0.85, 0.6, 1, 1)
  elseif pick.lost > 0 then
    GameTooltip:AddLine(BN.Tongue(format("Forgotten at level %d.", pick.lost)), 0.85, 0.6, 1, 1)
  end

  GameTooltip:Show()
end

-- The lives

local function Day(when)
  return when and BN.Day(when) or "?"
end

local function LifeItems()
  local list = {}

  for _, who in ipairs(Lives.Who()) do
    list[#list + 1] = { head = who.name .. (who.mine and "" or ", " .. BN.Plural(who.count, "life", "lives")), class = who.class }

    for _, one in ipairs(Lives.Of(who.who)) do
      list[#list + 1] = { life = one, class = who.class, tipTitle = format("Level %d", one.level or 0), tip = format("%s to %s, %s.", Day(one.at), one.ended and Day(one.ended) or "today",
        Lives.End(one)) }
    end
  end

  return list
end

local function Long(seconds)
  local hours = (seconds or 0) / 3600

  return hours >= 48 and format("%.1f days", hours / 24) or hours >= 1 and format("%.1f hours", hours) or BN.Plural(floor((seconds or 0) / 60), "minute")
end

-- what there is to say about one, in short lines
local function Facts(one)
  local picks, lines = Lives.Picks(one), {}
  local taken, orbs, over = 0, 0, 0

  for _, pick in ipairs(picks) do
    taken, orbs, over = taken + (pick.parent == 0 and 1 or 0), orbs + (pick.parent > 0 and 1 or 0), over + #pick.others
  end

  local function Say(text, ...)
    lines[#lines + 1] = select("#", ...) > 0 and format(text, ...) or text
  end

  Say("%s%s|r%s", UI.GOLD, one.ended and format("Level %d, %s", one.level, Lives.End(one)) or format("This life: level %d", one.level), one.ended and one.how == "death" and one.place and
    " in " .. one.place or "")
  Say("%sBegan|r %s%s, %s played", UI.GREY, Day(one.at), (one.from or 1) > 1 and format(" at level %d", one.from) or "", Long(one.played))
  Say("%s%s|r%s", UI.WHITE, BN.Plural(taken, "Echo", "Echoes"), over > 0 and format(", %d passed over", over) or "")

  local before = 0

  for _, pick in ipairs(picks) do
    before = before + (pick.level == 0 and 1 or 0)
  end

  if before > 0 then
    Say("%s%s from before, in no order|r", UI.EMBER, BN.Plural(before, "Echo is", "Echoes are"))
  end

  if orbs > 0 then
    Say("%s swapped with orbs", BN.Plural(orbs, "Echo", "Echoes"))
  end

  if (one.ash or 0) > 0 or (one.shard or 0) > 0 then
    Say("%s%s|r ashes%s", UI.WHITE, BN.Short(one.ash or 0), (one.shard or 0) > 0 and format(", %s", BN.Plural(one.shard, "shard")) or "")
  end

  if (one.bonus or 0) > 0 then
    Say("Contract bonus up to %s%d%%|r%s", UI.WHITE, one.bonus, (one.contracts or 0) > 0 and ", " .. BN.Plural(one.contracts, "contract") or "")
  end

  if (one.deaths or 0) > 0 then
    Say("%s%s", BN.Plural(one.deaths, "death"), one.by and format(", the last by %s", one.by) or "")
  end

  if (one.torment or 0) > 0 then
    Say("Up to %s", BN.TormentName(one.torment))
  end

  if one.build then
    Say("%sBuild|r %s", UI.GREY, one.build)
  end

  if (one.ranks or 0) > 0 then
    Say("%s in the skill tree", BN.Plural(one.ranks, "rank"))
  end

  return concat(lines, "\n")
end

local function Choose(one)
  chosen = not Lives.IsNow(one) and one or nil
  part.fitted = false
  BN.Changed()
end

local function UseBuild()
  local one = Life()
  local build = BN.BuildFromLife(one, part.class or BN.class)

  if build then
    BN.Say("Saved as a build: %s. It's on the page By the Tomes.", build.name)
    BN.OpenPage("tomes")
  else
    BN.Say("There's no Echo in this life yet.")
  end
end

local function UseTree()
  local one = Life()
  local ranks = Lives.Tree(one)
  local steps = ranks and Tree.StepsOf(ranks)

  if not steps or not steps[1] then
    BN.Say(ranks and "Ebonhold's skill tree isn't loaded yet. Open it once, then try again." or "I don't know the skill tree of this life.")
    return
  end

  Tree.Follow(Tree.AddPath(format("Life of %s", Day(one.ended or one.at)), steps))
  BN.OpenPage("tree")
end

local function Drop()
  local one = Life()

  UI.Ask("Delete this record?", format("Level %d, %s. Only what I've written down goes, its web and its skill tree. Your character stays as it is.", one.level or 0, Lives.End(one)), "Delete it", function()
    if Lives.Drop(one) then
      chosen, part.class = nil, nil
    end
  end, "Keep it", true)
end

function page.build(frame)
  part.views = UI.Choice(frame, 0, 0, { { "web", "Echo web", 92, "Every Echo of this life, from the middle to the outside." },
    { "tree", "Skill tree", 104, "The skill tree as it was in this life. It stays when you die, only a prestige empties it." } }, function() return view end, function(name)
    view, part.fitted = name, false
    BN.Changed()
  end, 21, true)
  part.all = UI.Button(frame, "My Echoes", WIDE - 218, 0, 84, function() BN.OpenPage("echoes") end, "quiet", 20)
  UI.Tip(part.all, "My Echoes", "All of them in one list, to lock, swap or look at them.")
  part.whole = UI.Button(frame, "Show the whole web", WIDE - 130, 0, 130, function()
    drawn = nil
    part.fitted = false
    BN.Changed()
  end, "quiet", 21)

  local box = UI.Box(frame, 0, -24, WIDE, BN.HIGH - 24, 0.6)

  part.canvas = UI.Canvas(box, 1, -1, WIDE - 2, BN.HIGH - 44, Tip)

  -- below the canvas, so that it hides nothing
  local front = CreateFrame("Frame", nil, box)

  front:SetFrameLevel(part.canvas:GetFrameLevel() + 20)
  front:SetPoint("BOTTOMLEFT", 1, 1)
  front:SetWidth(WIDE - 2)
  front:SetHeight(17)
  UI.Fill(front, 0.07, 0.055, 0.095, 0.8)
  part.hint = UI.Line(front, "GameFontHighlightSmall", 8, -3, WIDE - 16)
  part.hint:SetTextColor(0.72, 0.66, 0.76)
  part.nothing = UI.Label(box, "GameFontHighlight", 60, -130, WIDE - 120, "CENTER")
  part.nothing:SetTextColor(0.8, 0.74, 0.82)

  local side = UI.Box(frame, WIDE + 10, 0, SIDE, 140)

  UI.Line(side, "GameFontHighlightSmall", 8, -5, SIDE - 16):SetText(UI.GREY .. "Lives: level, how it ended, when|r")
  part.lives = UI.List(side, 1, -20, SIDE - 2, 6, 19, function(row)
    row.head = UI.Line(row, "GameFontNormalSmall", 7, -4, SIDE - 24)
    row.level = UI.Line(row, "GameFontHighlightSmall", 14, -4, 24, "RIGHT")
    row.how = UI.Line(row, "GameFontHighlightSmall", 44, -4, 96)
    row.day = UI.Line(row, "GameFontHighlightSmall", 140, -4, 42, "RIGHT")
    row.day:SetTextColor(0.66, 0.6, 0.68)
  end, function(row, item)
    local one = item.life
    local color = RAID_CLASS_COLORS[item.class or ""] or { r = 1, g = 0.83, b = 0.45 }

    row.head:SetText(item.head or "")
    row.head:SetTextColor(color.r, color.g, color.b)
    row.level:SetText(one and tostring(one.level) or "")
    -- short, because the color says that it was a death
    row.how:SetText(one and (not one.ended and UI.GREEN .. (Lives.IsNow(one) and "this life" or "playing") .. "|r" or one.how == "prestige" and UI.GOLD .. "prestige|r" or one.how == "death" and
      UI.EMBER .. (one.by and "by " .. one.by or "died") .. "|r" or Lives.End(one)) or "")
    row.day:SetText(one and Day(one.ended or one.at) or "")
    row.how:SetTextColor(0.93, 0.88, 0.94)
  end, function(item)
    if item.life then
      part.class = item.class
      Choose(item.life)
    end
  end)

  local facts = UI.Box(frame, WIDE + 10, -146, SIDE, 160)

  part.facts = UI.Label(facts, "GameFontHighlightSmall", 8, -7, SIDE - 16)
  part.facts:SetTextColor(0.84, 0.78, 0.84)
  part.asBuild = UI.Button(frame, "Save it as a build", WIDE + 10, -312, SIDE, UseBuild, "plain", 20)
  UI.Tip(part.asBuild, "Save it as a build", "Makes a build on the page By the Tomes out of the Echoes that this life had, so that the next life can follow it.")
  part.asTree = UI.Button(frame, "Follow its skill tree", WIDE + 10, -335, SIDE, UseTree, "plain", 20)
  UI.Tip(part.asTree, "Follow its skill tree", "Saves it under \"My saved trees\", which can buy it again step by step.")
  part.drop = UI.Button(frame, "Delete this record", WIDE + 10, -358, SIDE, Drop, "quiet", 18)
end

function page.show(more)
  if more == "web" or more == "tree" then
    view = more
  end

  -- so that the skill tree of right now is in it
  Lives.ReadTree()
end

function page.refresh()
  local one = Life()
  local items = LifeItems()

  -- Ebonhold may have built its tree only now
  if view == "tree" and Lives.IsNow(one) then
    Lives.ReadTree()
  end

  part.lives.selected = nil

  for _, item in ipairs(items) do
    if item.life == one then
      part.lives.selected = item
    end
  end

  part.lives:Set(items)
  part.views:Refresh()
  part.facts:SetText(Facts(one))
  UI.Show(part.asBuild, #Lives.Picks(one) > 0)
  UI.Show(part.asTree, (one.ranks or 0) > 0 and Lives.Tree(one))
  -- only a life that has ended: one that another character is playing right now can't be deleted
  UI.Show(part.drop, one.ended)
  part.whole:Words(view == "web" and "Show the whole web" or "Show the whole tree")
  Draw()
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ asBuild = { part.asBuild, part.asTree } }, { __index = part })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
