-- The skill tree the way that everybody knows from Ebonhold's own window: the same places, round pictures in rings with the same colors, the well of Soul Ashes in the middle, what you have
-- left at the bottom, and the same clicks. All of it is drawn by ourselves; PageAsh.lua puts it into its window, and the picking is in Chosen.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree = BN.UI, BN.Tree
local cos, floor, format, max, min, pi, sin = math.cos, math.floor, string.format, math.max, math.min, math.pi, math.sin

local STEP, ENDLESS, WELL, HUB = 40, 48, 78, 64 -- how large they are on the map
local WELLX, WELLY = -30, -37           -- where the well is, in the numbers of Ebonhold's tree
local NEAR = 175                        -- the endless ones that are this close to the well hang on it
local CELL = 84                         -- how wide one of your purses is

local AshMap = { BACK = { 25 / 255, 24 / 255, 33 / 255 } } -- the color behind it, the same as in the corners of the rings, see art/treering.py

BN.AshMap = AshMap

-- where the class pictures lie in the game's sheet: how far to the right, and how far down
local FACES = { WARRIOR = { 0, 0 }, MAGE = { 1, 0 }, ROGUE = { 2, 0 }, DRUID = { 3, 0 }, HUNTER = { 0, 1 }, SHAMAN = { 1, 1 }, PRIEST = { 2, 1 }, WARLOCK = { 3, 1 }, PALADIN = { 0, 2 },
  DEATHKNIGHT = { 1, 2 } }

local GOLD, GREEN, GRAY = { 1, 0.72, 0.28 }, { 0.36, 0.92, 0.38 }, { 0.5, 0.48, 0.55 }

-- The well: how many Soul Ashes all of your lives have earned, and which of its milestones they've reached: { earned, list = { { ashes, spell } }, reached }. nil when Ebonhold doesn't say.
function AshMap.Well()
  local game = _G.ProjectEbonhold
  local list = {}

  for _, one in ipairs(type(game) == "table" and type(game.SoulAshesMilestones) == "table" and game.SoulAshesMilestones or {}) do
    if type(one) == "table" and tonumber(one.soulAshes) then
      list[#list + 1] = { tonumber(one.soulAshes), tonumber(one.spellID) }
    elseif tonumber(one) then
      list[#list + 1] = { tonumber(one) }
    end
  end

  if not list[1] then
    return nil
  end

  local well = { list = list, reached = 0, earned = max(tonumber((BN.Part("SkillTree", "InfiniteTiers", "lifetimeAshes"))) or 0, tonumber(game.totalCommittedSoulAshes) or 0) }

  for _, one in ipairs(list) do
    if well.earned >= one[1] then
      well.reached = well.reached + 1
    end
  end

  return well
end

function AshMap.WellTip(tip, well)
  tip:SetText(BN.Tongue("Soul Ash Well"), 1, 0.82, 0.4)
  tip:AddLine(BN.Speak("%s Soul Ashes in all of your lives", BN.Number(well.earned)), 0.85, 0.8, 0.88, 1)

  for index, one in ipairs(well.list) do
    local name = one[2] and GetSpellInfo(one[2])
    local done = index <= well.reached

    tip:AddDoubleLine(BN.Number(one[1]), name or "", done and 0.56 or 0.6, done and 0.88 or 0.56, done and 0.63 or 0.64, done and 0.56 or 0.85, done and 0.88 or 0.8, done and 0.63 or 0.88)
  end

  tip:AddLine(BN.Tongue(well.reached >= #well.list and "It's full: the endless ones around it are open." or "When it's full, the endless ones around it open."), 0.85, 0.8, 0.88, 1)
end

-- where the stars of a class have their middle: x, y
local function Hub(class)
  local tree = type(_G.TalentDatabase) == "table" and _G.TalentDatabase[0]
  local hub = type(tree) == "table" and type(tree.classHubs) == "table" and tree.classHubs[class]

  if type(hub) == "table" and tonumber(hub.x) and tonumber(hub.y) then
    return tonumber(hub.x), tonumber(hub.y)
  end
end

local function DrawWell(canvas, endless)
  local well = AshMap.Well()

  if not well then
    return
  end

  local full = well.reached >= #well.list
  local color = full and GOLD or GRAY

  for _, node in ipairs(endless) do
    if (node.x - WELLX) ^ 2 + (node.y - WELLY) ^ 2 < NEAR ^ 2 then
      canvas:Line(WELLX, WELLY, node.x, node.y, 4, color[1], color[2], color[3], full and 0.7 or 0.35)
    end
  end

  canvas:Medal(WELLX, WELLY, WELL, "Interface\\Icons\\inv_soulash", full and "have" or "none", { well = well }, nil, nil, well.reached == 0)

  -- one bead for each milestone, from the top around the well
  for index = 1, #well.list do
    local turn = pi / 2 - (index - 1) * 2 * pi / #well.list
    local on = index <= well.reached and GOLD or GRAY

    canvas:Bead(WELLX + cos(turn) * WELL * 0.52, WELLY + sin(turn) * WELL * 0.52, 18, on[1], on[2], on[3])
  end
end

-- Draws all of it. state: from Tree.ChosenState(). found: node -> does it fit what's looked for, nil when nothing is. class: the number of your class.
function AshMap.Draw(canvas, state, found, class)
  local nodes, by, endless = Tree.Nodes(), {}, {}
  local applied, bridge = Tree.Applied() or {}, Tree.Bridge()
  local after, left, stars = Tree.ChosenAfter(), Tree.ChosenLeft(), BN.Part("ClassTree", "Has")
  local looks = {}

  canvas:Clear()

  -- first how each of them stands
  for _, node in ipairs(nodes) do
    if node.x and node.y and (not node.classId or node.classId == class) then
      local id = node.id
      local button = BN.Call(bridge.NodeButton, id)
      local top = button and tonumber((BN.Call(bridge.MaxRank, id))) or 1
      local rank, place = applied[id] or node.classId and BN.Call(stars, id) and 1 or 0, state.place[id]
      local now = max(rank, place and place[3] or 0)
      local look = { rank = now, top = top, place = place, state = "none", dull = true }

      if place then
        look.state, look.dull = "pick", false
      elseif rank >= top then
        look.state, look.dull = "have", false
      else
        local open = not node.classId and Tree.Allowed(bridge, id, after) and not Tree.Locked(button or {}, id, now + 1, after)
        local cost, currency = tonumber((BN.Call(bridge.Cost, button, now + 1))) or 0, BN.Call(bridge.Currency, button) or "ash"

        if open and cost <= (left[currency] or 0) then
          look.state, look.dull = "can", false
        elseif rank > 0 then
          look.state, look.dull = "have", false
        elseif open and node.infinite then
          look.dull = false             -- the endless ones cost so much that they'd look closed for ever
        end
      end

      by[id], looks[id] = node, look

      if node.infinite then
        endless[#endless + 1] = node
      end
    end
  end

  for id, node in pairs(by) do
    for _, parent in ipairs(Tree.Parents(id)) do
      local from, a, b = by[parent], looks[parent], looks[id]

      if from then
        local mine, had = b.state ~= "pick" and b.rank > 0, a.rank > 0

        if mine and had and a.state ~= "pick" then
          canvas:Line(from.x, from.y, node.x, node.y, 5, GOLD[1], GOLD[2], GOLD[3], 0.95)
        elseif b.state == "pick" and had or a.state == "pick" and mine then
          canvas:Line(from.x, from.y, node.x, node.y, 6, 1, 1, 1, 0.9)
        elseif had and b.state == "can" then
          canvas:Line(from.x, from.y, node.x, node.y, 5, GREEN[1], GREEN[2], GREEN[3], 0.85)
        else
          canvas:Line(from.x, from.y, node.x, node.y, 3.5, GRAY[1], GRAY[2], GRAY[3], 0.45)
        end
      end
    end
  end

  DrawWell(canvas, endless)

  local hubX, hubY = Hub(class)

  if hubX then
    local face, across = FACES[BN.class] or FACES.WARRIOR, 0.2475

    canvas:Medal(hubX, hubY, HUB, "Interface\\TargetingFrame\\UI-Classes-Circles", "have", { hub = true }).icon:SetTexCoord(face[1] * across + 0.012, (face[1] + 1) * across - 0.012,
      face[2] * 0.25 + 0.012, (face[2] + 1) * 0.25 - 0.012)
  end

  for id, node in pairs(by) do
    local look, size = looks[id], node.infinite and ENDLESS or STEP
    local _, icon = Tree.Node(id, max(1, look.rank))
    local place = look.place

    canvas:Medal(node.x, node.y, size, icon, look.state, node, node.permanent, node.infinite and (look.rank > 0 and tostring(look.rank) or "") or look.rank .. "/" .. look.top, look.dull or
      found and not found[id])

    if found and found[id] then
      canvas:Halo(node.x, node.y, size * 2.1, 1, 0.86, 0.3, 1)
    end

    if place then
      canvas:Badge(node.x + size * 0.55, node.y + size * 0.55, tostring(place[1]), place[4])
    end
  end
end

-- What you have left at the lower left, like in Ebonhold's window: each kind with its picture. What you've picked is taken off already.
local MONEY = {
  { "ash", "inv_soulash", "Soul Ashes" },
  { "shard", "inv_10_jewelcrafting3_soulcage_frost", "Soul Shards" },
  { "essence", "inv_misc_supersoulash", "Soul Essence" },
  { "artisan", "ability_argus_soulbombdebufflarge", "Artisan Souls" },
}

function AshMap.Bar(parent, x, y)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetPoint("TOPLEFT", x, y)
  bar:SetWidth(CELL * #MONEY)
  bar:SetHeight(30)
  bar.cells = {}

  for index, one in ipairs(MONEY) do
    local cell, color = CreateFrame("Frame", nil, bar), Tree.MONEY[one[1]]

    cell:SetPoint("TOPLEFT", (index - 1) * CELL, 0)
    cell:SetWidth(CELL - 4)
    cell:SetHeight(30)
    cell:EnableMouse(true)
    cell.icon = UI.Icon(cell, 0, -5, 20)
    cell.icon:SetTexture("Interface\\Icons\\" .. one[2])
    cell.words = UI.Line(cell, "GameFontHighlight", 25, -8, CELL - 30)
    cell.words:SetTextColor(color[1], color[2], color[3])
    UI.Tip(cell, one[3], function()
      local have, rest = tonumber((BN.Call(Tree.Bridge() and Tree.Bridge().Pool, one[1]))) or 0, bar.left and bar.left[one[1]] or 0

      return rest < have and BN.Speak("You have %s. What you've picked costs %s.", BN.Number(have), BN.Number(have - rest)) or BN.Speak("You have %s.", BN.Number(have))
    end)
    bar.cells[index] = cell
  end

  function bar:Refresh()
    self.left = Tree.Ready() and Tree.ChosenLeft() or {}

    for index, one in ipairs(MONEY) do
      local rest = self.left[one[1]] or 0

      self.cells[index].words:SetText(rest < 0 and UI.EMBER .. "-" .. BN.Number(-rest) .. "|r" or BN.Number(floor(rest)))
    end
  end

  return bar
end
