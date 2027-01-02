-- The page Moo's Web: a spider web of all Echoes of a life. It begins in the middle, where Moophisto sits, and goes round and round to level 80. Next
-- to each Echo hang the ones that were passed over, and where one was forgotten for an orb, the new one hangs from it. The skill tree of that
-- life is the other view, and every past life can be looked at, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Lives, Tree = BN.UI, BN.Echoes, BN.Lives, BN.Tree
local abs, ceil, cos, floor, max, min, pi, sin = math.abs, math.ceil, math.cos, math.floor, math.max, math.min, math.pi, math.sin
local format, insert = string.format, table.insert

local WIDE, SIDE = 444, 198             -- the web, and the column next to it
local HUB, TURN, APART = 122, 104, 50   -- where the spiral begins, how far its turns are apart, and one Echo from the next
local ALL = 79                          -- one Echo for every level from 2 to 80
local MOST = 1000                       -- steps of a skill tree that are drawn, that's all of them
local MIDDLE = 1500                     -- how far the common part of it goes
local MOSTLY = 20                       -- from so many steps on a few of them may lie outside of the first look
local MANY = 20                         -- names in one list of a tooltip
local NEAR = 0.66                       -- from this zoom on the ones that were passed over show
local LIVES, LIFE = 5, 19               -- the list of lives: rows, and how high one is
local FACTS, FACT = 10, 15              -- the same for what there is to say about one
local LIST = 24 + LIVES * LIFE          -- how high the two cards at the right are
local CARD = 62 + FACTS * FACT

local page = { name = "web", title = "Moo's Web", plain = "Echoes, past lives", moo = 9, hat = "HatWeb", tip =
  "A spider web of every Echo that you've picked, with the ones that you passed over. Past lives and their skill trees, too." }

local part = {}
local view = "web"
local chosen                            -- the life that's shown, nil for the one that goes on
local whole = false                     -- "Show the whole tree" was clicked
local drawn                             -- what's on the canvas: life, view, version

local RGB = { [0] = { 0.6, 0.62, 0.66 }, { 0.3, 0.76, 0.42 }, { 0.32, 0.6, 0.96 }, { 0.7, 0.48, 0.95 }, { 0.96, 0.58, 0.22 } }
-- what's drawn on the canvas can only be named by numbers. Skin.lua gives these the tones gold, soft and faint, and keeps the last one.
local GOLD, SOFT, FAINT, ORB = { 1, 0.8, 0.42 }, { 0.7, 0.7, 0.7 }, { 0.5, 0.5, 0.5 }, { 0.74, 0.48, 0.98 }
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

local function Thread(x1, y1, x2, y2, wide, color, alpha)
  return part.canvas:Line(x1, y1, x2, y2, wide, color[1], color[2], color[3], alpha)
end

-- One that was forgotten is gray and faint. A plate lies behind all of it, so no thread runs over its picture.
local function Pick(pick, x, y, size, index)
  local gone = pick.lost > 0
  local color = gone and FAINT or RGB[Echoes.Quality(pick.id)] or RGB[0]
  local node = part.canvas:Node(x, y, size, Icon(pick.id), color[1], color[2], color[3], { pick = pick, index = index })

  if gone then
    MooSkin.Fill(node.edge, "raised", 1)
    node.icon:SetAlpha(0.45)
  end

  node.icon:SetDesaturated(gone and 1 or nil)

  return node
end

-- What was passed over only shows close by, with its thread. In the whole web it would be nearly two hundred gray crumbs.
local function Sharpen()
  local near = part.canvas:Zoom() >= NEAR

  if part.near ~= near then
    part.near = near

    for _, picture in ipairs(part.small) do
      UI.Show(picture, near)
    end
  end
end

-- The ones that lay next to it: small, at its outer side, each on a thread of its own. split: there's a branch in the middle, so they go to both sides of it.
local function Over(pick, place, split)
  local count = min(4, #pick.others)

  for at = 1, count do
    local aside = split and (at % 2 == 0 and 1 or -1) * (21 + 15 * floor((at - 1) / 2)) or (at - (count + 1) / 2) * 16
    local x, y = place.x + place.ox * 30 + place.oy * aside, place.y + place.oy * 30 - place.ox * aside

    insert(part.small, Thread(place.x + place.ox * 12, place.y + place.oy * 12, x, y, 1.2, SOFT, 0.4))

    local picture = part.canvas:Picture(x, y, 14, Icon(pick.others[at]), 0.85)

    picture:SetDesaturated(1)
    insert(part.small, picture)
  end
end

-- What came after an Echo was forgotten, and maybe that one was forgotten again: a branch to the outside. Only the last one has its full size.
local function Branch(place, chain, picks)
  local fromX, fromY = place.x, place.y
  local shown = #chain > 2 and { chain[1], chain[#chain] } or chain

  for at, index in ipairs(shown) do
    local last = at == #shown
    local far = #shown == 1 and 50 or at == 1 and 38 or 68
    local x, y = place.x + place.ox * far, place.y + place.oy * far

    Thread(fromX, fromY, x, y, 2.4, ORB, 0.9)
    Pick(picks[index], x, y, last and 27 or 19, index)
    fromX, fromY = x, y
  end

  if #chain > 2 then
    part.canvas:Text(place.x + place.ox * 53 + place.oy * 13, place.y + place.oy * 53 - place.ox * 13, "x" .. #chain, ORB[1], ORB[2], ORB[3])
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
    local aside = at == 1 and 22 or 0
    local color = lit and SOFT or FAINT

    -- between two turns, and the last one outside, where nothing comes any more
    local far = level >= 80 and 58 or -44

    canvas:Text(place.x + place.ox * far + place.oy * aside, place.y + place.oy * far - place.ox * aside, tostring(level), color[1], color[2], color[3])
  end

  for k = 0, 11 do
    local angle = k * pi / 6

    Thread(sin(angle) * 40, cos(angle) * 40, sin(angle) * rim, cos(angle) * rim, 1.6, SOFT, 0.2)
  end

  -- a thread in the middle between two turns, from spoke to spoke. It hangs through a bit.
  local ox, oy

  for k = -8, floor(PlaceOf(last).angle * 6 / pi) + 2 do
    local angle = k * pi / 6
    local radius = HUB + TURN * (angle / (2 * pi) + 0.5)
    local x, y = sin(angle) * radius, cos(angle) * radius

    if ox and radius < rim then
      local mx, my = (x + ox) / 2 * 0.955, (y + oy) / 2 * 0.955

      Thread(ox, oy, mx, my, 1.4, SOFT, 0.16)
      Thread(mx, my, x, y, 1.4, SOFT, 0.16)
    end

    ox, oy = x, y
  end

  for at = 1, last do
    local place, before = PlaceOf(at), at > 1 and PlaceOf(at - 1) or { x = 0, y = 50 }

    if at <= #line then
      Thread(before.x, before.y, place.x, place.y, 2.4, GOLD, 0.6)
    else
      Thread(before.x, before.y, place.x, place.y, 1.6, SOFT, 0.3)
      canvas:Dot(place.x, place.y, 7, SOFT[1], SOFT[2], SOFT[3], 0.45)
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

    Pick(pick, place.x, place.y, 34, index)
  end

  canvas:Picture(0, 0, 188, BN.ART .. "Spider", 1, true)

  -- the ones that stay for good sit next to him
  local perm = type(one.perm) == "table" and one.perm or {}

  for at, id in ipairs(perm) do
    local angle = (at - (#perm + 1) / 2) * min(0.36, 2 * pi / #perm) + pi

    canvas:Node(sin(angle) * 86, cos(angle) * 86, 21, Icon(id), GOLD[1], GOLD[2], GOLD[3], { perm = id }).icon:SetDesaturated(nil)
  end

  return rim + 24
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
  local inside, near_ = {}, {}

  for _, node in pairs(bought) do
    if max(abs(node.x), abs(node.y)) <= MIDDLE then
      inside[#inside + 1] = node
    end
  end

  -- a few steps far away from the rest don't make all of it small: the first look leaves the furthest twentieth out
  if inside[MOSTLY] and not whole then
    local sumX, sumY = 0, 0

    for _, node in ipairs(inside) do
      sumX, sumY = sumX + node.x, sumY + node.y
    end

    local midX, midY = sumX / #inside, sumY / #inside

    table.sort(inside, function(a, b)
      local one, two = (a.x - midX) ^ 2 + (a.y - midY) ^ 2, (b.x - midX) ^ 2 + (b.y - midY) ^ 2

      return one == two and a.id < b.id or one < two
    end)

    for at = #inside, ceil(#inside * 0.95) + 1, -1 do
      inside[at] = nil
    end
  end

  for _, node in ipairs(inside) do
    near_[node.id] = true
  end

  local left, right, bottom, top = 1e9, -1e9, 1e9, -1e9

  for _, node in ipairs(Tree.Nodes()) do
    local parents = not node.classId and node.x and Tree.Parents(node.id) or {}
    local mine, near = bought[node.id], false

    for _, parent in ipairs(parents) do
      local from = bought[parent]

      if from then
        near = true
        Thread(from.x, from.y, node.x, node.y, mine and 5 or 3, mine and GOLD or SOFT, mine and 0.6 or 0.3)
      end
    end

    if mine then
      local color = MONEY[node.currency or "ash"] or MONEY.ash
      local name, icon, spell = Tree.Node(node.id, ranks[node.id])

      canvas:Node(node.x, node.y, 42, icon, color[1], color[2], color[3], { step = name, spell = spell, rank = ranks[node.id] }).icon:SetDesaturated(nil)

      if whole or not inside[1] or near_[node.id] then
        left, right, bottom, top = min(left, node.x), max(right, node.x), min(bottom, node.y), max(top, node.y)
      end
    elseif near then
      canvas:Dot(node.x, node.y, 16, SOFT[1], SOFT[2], SOFT[3], 0.45)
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
  part.small, part.near = {}, true      -- the canvas shows all that it draws

  if view == "web" then
    local rim = DrawWeb(one)

    fits = { -rim, -rim, rim, rim }
  else
    fits, why = DrawTree(one)
  end

  local empty, over = #Lives.Picks(one) == 0, 0

  -- a web without an Echo is one sentence, and nothing to zoom
  if view == "web" and empty then
    part.canvas:Clear()
    fits, why = nil, "Your Echoes will hang here from level 2 on, with the ones that you passed over."
  end

  local shut = why and view == "tree" and #Tree.Nodes() == 0

  part.nothing:Set(why, shut and "Open Ebonhold's skill tree", function() BN.Switch.Theirs("ash") end)

  for _, pick in ipairs(Lives.Picks(one)) do
    over = over + #pick.others
  end

  for _, piece in ipairs(part.legend) do
    UI.Show(piece, view == "web" and not empty)
  end

  part.hint:SetText(why and "" or view ~= "web" and "Point at a step to see what it does." or "")
  part.legend[2]:SetText(format("Not chosen %d", over))
  UI.Show(part.whole, fits)

  if fits and not (same and part.fitted) then
    part.canvas:Fit(fits[1], fits[2], fits[3], fits[4])
    part.fitted = true
  end

  Sharpen()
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

  -- the color of its edge as a word, not everybody can tell them apart
  local quality = Echoes.Quality(pick.id)

  if BN.QUALITY[quality] then
    GameTooltip:AddLine(Echoes.Color(BN.Tongue(BN.QUALITY[quality]), quality))
  end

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

-- how it ended, as a line of its own
local function Ending(one)
  if not one.ended then
    return Lives.IsNow(one) and "This life" or "Still going on"
  elseif one.how == "prestige" then
    return "Ended with a prestige"
  elseif one.how == "death" then
    if one.place then
      return one.by and BN.Speak("Killed by %s in %s", one.by, one.place) or BN.Speak("Died in %s", one.place)
    end

    return one.by and BN.Speak("Killed by %s", one.by) or "Died"
  end

  return "Ended"
end

-- what there is to say about one: { { name, value }, ... }, only what it has
local function Facts(one)
  local list = {}
  local taken, orbs, over, before = 0, 0, 0, 0

  for _, pick in ipairs(Lives.Picks(one)) do
    taken, orbs, over = taken + (pick.parent == 0 and 1 or 0), orbs + (pick.parent > 0 and 1 or 0), over + #pick.others
    before = before + (pick.level == 0 and 1 or 0)
  end

  local function Say(on, name, value)
    if on and #list < FACTS then
      list[#list + 1] = { name, value }
    end
  end

  local ash, shard, bonus, contracts, deaths = one.ash or 0, one.shard or 0, one.bonus or 0, one.contracts or 0, one.deaths or 0

  Say(true, "Echoes", BN.Number(taken))
  Say(before > 0, (one.from or 1) > 1 and format("Before level %d, no order", one.from) or "Before the web, no order", BN.Number(before))
  Say(over > 0, "Not chosen", BN.Number(over))
  Say(orbs > 0, "Swapped with an orb", BN.Number(orbs))
  Say(ash > 0, "Ashes", BN.Short(ash))
  Say(shard > 0, "Shards", BN.Short(shard))
  Say(bonus > 0, contracts > 0 and BN.Plural(contracts, "contract") .. ", up to" or "Contract bonus", bonus .. "%")
  -- the one that ended it is in the line above already
  Say(deaths > (one.ended and one.how == "death" and 1 or 0), "Deaths", BN.Number(deaths) .. (not one.ended and one.by and ", " .. one.by or ""))
  Say((one.torment or 0) > 0, "Highest", BN.TormentWord(one.torment or 0))
  Say((one.ranks or 0) > 0, "Skill tree ranks", BN.Number(one.ranks or 0))
  Say(one.build, "Build", one.build)

  return list
end

local function Choose(one)
  chosen = not Lives.IsNow(one) and one or nil
  whole, part.fitted = false, false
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
    view, whole, part.fitted = name, false, false
    BN.Changed()
  end, 22, true)

  local box = UI.Box(frame, 0, -24, WIDE, BN.HIGH - 24, 0.6)

  part.canvas = UI.Canvas(box, 1, -1, WIDE - 2, BN.HIGH - 46, Tip)
  part.canvas:HookScript("OnMouseWheel", Sharpen)
  part.small = {}

  -- below the canvas, so that it hides nothing: what the signs on it mean
  local front = CreateFrame("Frame", nil, box)

  front:SetFrameLevel(part.canvas:GetFrameLevel() + 20)
  front:SetPoint("BOTTOMLEFT", 1, 1)
  front:SetWidth(WIDE - 2)
  front:SetHeight(20)

  local hair = MooSkin.Fill(front:CreateTexture(nil, "BORDER"), "line")

  hair:SetPoint("TOPLEFT")
  hair:SetPoint("TOPRIGHT")
  MooSkin.Hair(hair, true)
  part.legend = {}

  for index, sign in ipairs({ { "", SOFT, 12, 116 }, { "Swapped with an orb", ORB, 140, 140 } }) do
    local dot = front:CreateTexture(nil, "ARTWORK")

    dot:SetTexture(BN.ART .. "Dot")
    dot:SetVertexColor(sign[2][1], sign[2][2], sign[2][3])
    dot:SetPoint("TOPLEFT", sign[3], -7)
    dot:SetWidth(7)
    dot:SetHeight(7)

    local words = MooSkin.Ink(UI.Line(front, "GameFontHighlightSmall", sign[3] + 12, -4, sign[4] - 12), "soft")

    words:SetText(sign[1])
    part.legend[index * 2 - 1], part.legend[index * 2] = dot, words
  end

  part.whole = UI.Button(front, "Show the whole web", WIDE - 136, -2, 132, function()
    drawn, whole, part.fitted = nil, true, false
    BN.Changed()
  end, "quiet", 17)
  UI.Tip(part.whole, function() return part.whole.label:GetText() end, "Drag it, zoom with the wheel")
  part.hint = MooSkin.Ink(UI.Line(front, "GameFontHighlightSmall", 12, -4, WIDE - 156), "soft")
  part.nothing = UI.Empty(box, WIDE, BN.HIGH - 24, page.moo)
  part.nothing:SetFrameLevel(front:GetFrameLevel() + 5)

  local side = UI.Box(frame, WIDE + 10, 0, SIDE, LIST)

  UI.Line(side, "GameFontNormal", 10, -5, SIDE - 20):SetText("Lives")
  part.lives = UI.List(side, 1, -23, SIDE - 2, LIVES, LIFE, function(row)
    row.head = UI.Line(row, "GameFontNormalSmall", 9, -3, SIDE - 26)
    row.level = UI.Line(row, "GameFontHighlightSmall", 9, -3, 20, "RIGHT")
    row.how = UI.Line(row, "GameFontHighlightSmall", 38, -3, 100)
    row.day = UI.Line(row, "GameFontHighlightSmall", 140, -3, 44, "RIGHT")
    MooSkin.Ink(row.day, "soft")
  end, function(row, item)
    local one = item.life
    local color = RAID_CLASS_COLORS[item.class or ""] or { r = 1, g = 0.83, b = 0.45 }

    row.head:SetText(item.head or "")
    row.head:SetTextColor(color.r, color.g, color.b)
    row.level:SetText(one and tostring(one.level) or "")
    -- short, what it means is in its tooltip and in the card below
    row.how:SetText(one and (not one.ended and (Lives.IsNow(one) and "this life" or "playing") or one.how == "death" and (one.by and BN.Speak("killed by %s", one.by) or "died") or Lives.End(one)) or "")
    MooSkin.Ink(row.how, not (one and one.ended) and "ink" or "soft")
    row.day:SetText(one and Day(one.ended or one.at) or "")
  end, function(item)
    if item.life then
      part.class = item.class
      Choose(item.life)
    end
  end)

  local facts = UI.Box(frame, WIDE + 10, -LIST - 8, SIDE, CARD)

  part.level = UI.Line(facts, "GameFontNormalLarge", 10, -8, SIDE - 20)
  part.ending = UI.Line(facts, "GameFontHighlightSmall", 10, -28, SIDE - 20)
  part.began = MooSkin.Ink(UI.Line(facts, "GameFontHighlightSmall", 10, -42, SIDE - 20), "soft")
  part.facts = {}

  for index = 1, FACTS do
    local y = -60 - (index - 1) * FACT

    part.facts[index] = { name = MooSkin.Ink(UI.Line(facts, "GameFontHighlightSmall", 10, y, 130), "soft"), value = UI.Line(facts, "GameFontHighlightSmall", 140, y, SIDE - 150, "RIGHT") }
    part.facts[index].value:ClearAllPoints()
    part.facts[index].value:SetPoint("TOPRIGHT", -10, y)
  end

  -- what one can do with it: with the web its Echoes, with the tree its steps. Delete is next to that.
  local low = -LIST - CARD - 16

  part.asBuild = UI.Button(frame, "Save it as a build", WIDE + 10, low, SIDE, UseBuild, "plain", 24)
  UI.Tip(part.asBuild, "Save it as a build", "Makes a build on the page By the Tomes out of the Echoes that this life had, so that the next life can follow it.")
  part.asTree = UI.Button(frame, "Follow its skill tree", WIDE + 10, low, SIDE, UseTree, "plain", 24)
  UI.Tip(part.asTree, "Follow its skill tree", "Saves it under \"My saved trees\", which can buy it again step by step.")
  part.all = UI.Button(frame, "My Echoes", WIDE + 10 + SIDE - 82, low, 82, function() BN.OpenPage("echoes") end, "quiet", 24)
  UI.Tip(part.all, "My Echoes", "All of them in one list, to lock, swap or look at them.")
  part.drop = UI.Button(frame, "Delete", WIDE + 10 + SIDE - 62, low, 62, Drop, "quiet", 24)
  UI.Tip(part.drop, "Delete this record", "Only what I've written down goes. Your character stays as it is.")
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
  part.level:SetText(format("Level %d", one.level or 0))
  part.ending:SetText(Ending(one))
  part.began:SetText(BN.Speak("Began %s, %s played", Day(one.at), BN.Tongue(Long(one.played))))

  local list = Facts(one)

  for index, line in ipairs(part.facts) do
    local fact = list[index]
    -- a number leaves room for its name, the name of a build or of who did it needs more itself
    local wide = fact and #fact[2] > 7

    line.name:SetWidth(wide and 74 or 130)
    line.value:SetWidth(wide and SIDE - 98 or 44)
    line.name:SetText(fact and fact[1] or "")
    line.value:SetText(fact and fact[2] or "")
  end

  UI.Show(part.asBuild, view == "web" and #Lives.Picks(one) > 0)
  UI.Show(part.asTree, view == "tree" and (one.ranks or 0) > 0 and Lives.Tree(one))
  part.asBuild:Wide(SIDE - (one.ended and 68 or 88), 24)
  part.asTree:Wide(SIDE - (one.ended and 68 or 88), 24)
  -- what you have right now, so it's next to the life that goes on
  UI.Show(part.all, not one.ended)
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
