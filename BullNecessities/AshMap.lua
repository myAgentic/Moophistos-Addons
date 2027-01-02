-- The skill tree the way that everybody knows from Ebonhold's own window: the same places, round pictures in rings with the same colors, the well of Soul Ashes in the middle, what you have
-- left at the bottom, and the same clicks. All of it is drawn by ourselves; PageAsh.lua puts it into its window, and the picking is in Chosen.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree = BN.UI, BN.Tree
local ceil, cos, floor, format, max, min, pi, sin, sqrt = math.ceil, math.cos, math.floor, string.format, math.max, math.min, math.pi, math.sin, math.sqrt

local STEP, ENDLESS, WELL, HUB = 40, 48, 78, 64 -- how large they are on the map
local WELLX, WELLY = -30, -37           -- where the well is, in the numbers of Ebonhold's tree
local NEAR = 175                        -- the endless ones that are this close to the well hang on it
local CELL, GAP = 25, 16               -- the picture of one of your purses, and the room between two of them
local INSET = 0.115                     -- how far the icon lies inside of its ring, see art/treering.py
local THIN = 1.5                        -- no line gets thinner than so many pixels, also from far away
local DASHES = 90                       -- how long a line with the six dashes of its picture is
local BULGE = 0.85                      -- from which zoom on a number stays as large on the screen as it is

local Skin = MooSkin
local AshMap = {}

BN.AshMap = AshMap

-- where the class pictures lie in the game's sheet: how far to the right, and how far down
local FACES = { WARRIOR = { 0, 0 }, MAGE = { 1, 0 }, ROGUE = { 2, 0 }, DRUID = { 3, 0 }, HUNTER = { 0, 1 }, SHAMAN = { 1, 1 }, PRIEST = { 2, 1 }, WARLOCK = { 3, 1 }, PALADIN = { 0, 2 },
  DEATHKNIGHT = { 1, 2 } }

-- The pen: what only this map has on its canvas. Lines that stay crisp, and small signs, all of them in the tones of the look, so that another look needs no new drawing. The canvas empties it, too.
local function Pen(canvas)
  if canvas.pen then
    return canvas.pen
  end

  local pen, pools = {}, {}
  local board = canvas:Picture(0, 0, 1, nil):GetParent()
  local least = 0                       -- how thick a line is at least, in the units of the map

  local function Next(name, make)
    local pool = pools[name] or { used = 0 }

    pools[name], pool.used = pool, pool.used + 1
    pool[pool.used] = pool[pool.used] or make()
    pool[pool.used]:Show()

    return pool[pool.used]
  end

  local function Stretch(line)
    local at = line.at

    line.thick = max(at[5], least)
    -- only a quarter of the picture's height is the line itself
    UI.Stretch(line, board, at[1], at[2], at[3], at[4], line.thick * 4)
  end

  -- after another zoom
  function pen:Fresh()
    local zoom = canvas:Zoom()

    least = THIN * Skin.Pixel(canvas) / zoom

    for _, name in ipairs({ "TreeLine", "TreeDash" }) do
      local pool = pools[name] or { used = 0 }

      for index = 1, pool.used do
        if pool[index].thick ~= max(pool[index].at[5], least) then
          Stretch(pool[index])
        end
      end
    end

    for index = 1, pools.badge and pools.badge.used or 0 do
      pools.badge[index]:Seat(zoom)
    end
  end

  -- tone: one of Skin.lua. dashes: for what isn't yours yet, but could be
  function pen:Line(x1, y1, x2, y2, wide, tone, alpha, dashes)
    local parts = dashes == true and floor(sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / DASHES + 0.5) or 1

    -- a long one is made of several, so that its dashes are as long as all others
    if parts > 1 then
      local dx, dy = (x2 - x1) / parts, (y2 - y1) / parts

      for index = 1, parts do
        self:Line(x1 + dx * (index - 1), y1 + dy * (index - 1), x1 + dx * index, y1 + dy * index, wide, tone, alpha, "one")
      end

      return
    end

    local picture = dashes and "TreeDash" or "TreeLine"
    local line = Next(picture, function() return Skin.Flat(board:CreateTexture(nil, "BACKGROUND"), BN.ART .. picture) end)

    line.at = { x1, y1, x2, y2, wide }
    Skin.Fill(line, tone, alpha)
    Stretch(line)
  end

  -- a small round sign on the rim of something
  function pen:Bead(px, py, size, tone)
    local bead = Next("bead", function()
      local over = CreateFrame("Frame", nil, board)

      over:SetFrameLevel(board:GetFrameLevel() + 4)

      local back = over:CreateTexture(nil, "ARTWORK")

      over.fill = over:CreateTexture(nil, "OVERLAY")
      back:SetTexture(BN.ART .. "Dot")
      back:SetAllPoints()
      Skin.Fill(back, "card")
      over.fill:SetPoint("TOPLEFT", 3, -3)
      over.fill:SetPoint("BOTTOMRIGHT", -3, 3)

      return over
    end)

    -- a milestone that isn't reached yet is an open ring
    bead.fill:SetTexture(BN.ART .. (tone == "gold" and "Dot" or "Ring"))
    Skin.Fill(bead.fill, tone)
    bead:SetWidth(size)
    bead:SetHeight(size)
    bead:ClearAllPoints()
    bead:SetPoint("CENTER", board, "CENTER", px, py)
  end

  -- the number of something that's picked. It stays readable from far away. on: it can be paid
  function pen:Badge(px, py, words, on)
    local badge = Next("badge", function()
      local one = CreateFrame("Frame", nil, board)

      one:SetFrameLevel(board:GetFrameLevel() + 3)
      one:SetHeight(18)
      one.back = UI.Soft(one, nil, 8)
      one.text = MooSize.Text(one, "GameFontNormalSmall")
      one.text:SetPoint("CENTER", 0, 0)

      function one:Seat(zoom)
        local k = max(1, BULGE / zoom)

        self:SetScale(k)
        self:ClearAllPoints()
        self:SetPoint("CENTER", board, "CENTER", self.x / k, self.y / k)
      end

      return one
    end)

    badge.x, badge.y = px, py
    Skin.Fill(badge.back, on and "gold" or "high")
    Skin.Ink(badge.text, on and "ongold" or "ink")
    badge.text:SetText(words)
    badge:SetWidth(max(18, badge.text:GetStringWidth() + 9))
    badge:Seat((canvas:Zoom()))
  end

  -- a ring of light around what the search has found. On white, light can't be seen, so there it's a color.
  function pen:Halo(px, py, size)
    local halo = Next("halo", function()
      if not pen.over then
        pen.over = CreateFrame("Frame", nil, board)
        pen.over:SetAllPoints()
        pen.over:SetFrameLevel(board:GetFrameLevel() + 4)
      end

      return Skin.Flat(pen.over:CreateTexture(nil, "OVERLAY"), BN.ART .. "TreeGlow")
    end)

    halo:SetBlendMode(Skin.Mode() == "light" and "BLEND" or "ADD")
    Skin.Fill(halo, "gold")
    halo:SetWidth(size)
    halo:SetHeight(size)
    halo:ClearAllPoints()
    halo:SetPoint("CENTER", board, "CENTER", px, py)
  end

  for name, run in pairs({ Clear = function()
    for _, pool in pairs(pools) do
      for index = 1, pool.used do
        pool[index]:Hide()
      end

      pool.used = 0
    end
  end, Fit = pen.Fresh, Look = pen.Fresh }) do
    local own = canvas[name]

    canvas[name] = function(self, ...)
      own(self, ...)
      run()
    end
  end

  canvas:HookScript("OnMouseWheel", pen.Fresh)
  canvas.pen = pen
  pen:Fresh()

  return pen
end

AshMap.Pen = Pen

-- the rings are a picture for each look, because their corners have the color of the card behind them
function AshMap.Rings()
  return BN.ART .. (Skin.Mode() == "light" and "TreeRingLight" or "TreeRing")
end

-- A step in its ring. The state is in the ring's shape and not only in its color: a thick one is yours, one of dashes can be taken now, a thin one not yet, and two rings are picked.
local function Medal(canvas, x, y, size, icon, state, item, eight, words, dull)
  local medal = canvas:Medal(x, y, size, icon, state, item, eight, words, dull)
  local light = Skin.Mode() == "light"

  medal.ring:SetTexture(AshMap.Rings())
  medal.icon:SetPoint("TOPLEFT", size * INSET, -size * INSET)
  medal.icon:SetPoint("BOTTOMRIGHT", -size * INSET, size * INSET)
  medal.lit:SetBlendMode(light and "BLEND" or "ADD")
  medal.lit:SetVertexColor(1, light and 0.75 or 1, light and 0.25 or 1)

  -- On white a pale step is pale, not black. The card behind it keeps the lines out.
  if light and not medal.under then
    medal.under = medal:CreateTexture(nil, "BACKGROUND")
    medal.under:SetPoint("TOPLEFT", medal.icon)
    medal.under:SetPoint("BOTTOMRIGHT", medal.icon)
    Skin.Fill(medal.under, "card")
  end

  medal.icon:SetAlpha(light and dull and 0.5 or 1)

  Skin.Ink(medal.rank, "ink")

  return medal
end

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
  local pen = Pen(canvas)

  for _, node in ipairs(endless) do
    if (node.x - WELLX) ^ 2 + (node.y - WELLY) ^ 2 < NEAR ^ 2 then
      pen:Line(WELLX, WELLY, node.x, node.y, full and 4 or 2.5, full and "goldink" or "faint", full and 0.8 or 0.5)
    end
  end

  Medal(canvas, WELLX, WELLY, WELL, "Interface\\Icons\\inv_soulash", full and "have" or "none", { well = well }, nil, nil, well.reached == 0)

  -- one bead for each milestone, from the top around the well
  for index = 1, #well.list do
    local turn = pi / 2 - (index - 1) * 2 * pi / #well.list

    pen:Bead(WELLX + cos(turn) * WELL * 0.5, WELLY + sin(turn) * WELL * 0.5, 18, index <= well.reached and "gold" or "faint")
  end
end

-- Draws all of it. state: from Tree.ChosenState(). found: node -> does it fit what's looked for, nil when nothing is. class: the number of your class.
function AshMap.Draw(canvas, state, found, class)
  local nodes, by, endless = Tree.Nodes(), {}, {}
  local applied, bridge = Tree.Applied() or {}, Tree.Bridge()
  local after, left, stars = Tree.ChosenAfter(), Tree.ChosenLeft(), BN.Part("ClassTree", "Has")
  local looks, pen = {}, Pen(canvas)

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
          pen:Line(from.x, from.y, node.x, node.y, 5, "goldink", 1)
        elseif b.state == "pick" and had or a.state == "pick" and mine then
          pen:Line(from.x, from.y, node.x, node.y, 6, "ink", 1)
        elseif had and b.state == "can" then
          pen:Line(from.x, from.y, node.x, node.y, 4, "good", 1, true)
        else
          pen:Line(from.x, from.y, node.x, node.y, 2.5, "faint", 0.5)
        end
      end
    end
  end

  DrawWell(canvas, endless)

  local hubX, hubY = Hub(class)

  if hubX then
    local face, across = FACES[BN.class] or FACES.WARRIOR, 0.2475

    Medal(canvas, hubX, hubY, HUB, "Interface\\TargetingFrame\\UI-Classes-Circles", "have", { hub = true }).icon:SetTexCoord(face[1] * across + 0.012, (face[1] + 1) * across - 0.012,
      face[2] * 0.25 + 0.012, (face[2] + 1) * 0.25 - 0.012)
  end

  for id, node in pairs(by) do
    local look, size = looks[id], node.infinite and ENDLESS or STEP
    local _, icon = Tree.Node(id, max(1, look.rank))
    local place = look.place

    -- of a step with one rank the ring says it all
    Medal(canvas, node.x, node.y, size, icon, look.state, node, node.permanent, node.infinite and (look.rank > 0 and tostring(look.rank) or "") or look.top > 1 and look.rank .. "/" .. look.top or "",
      look.dull or found and not found[id])

    if found and found[id] then
      pen:Halo(node.x, node.y, size * 2.1)
    end

    if place then
      pen:Badge(node.x + size * 0.55, node.y + size * 0.55, tostring(place[1]), place[4])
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
  bar:SetWidth(1)
  bar:SetHeight(30)
  bar.cells = {}

  for index, one in ipairs(MONEY) do
    local cell, color = CreateFrame("Frame", nil, bar), Tree.MONEY[one[1]]

    cell:SetHeight(30)
    cell:EnableMouse(true)
    cell.icon = UI.Icon(cell, 0, -5, 20)
    cell.icon:SetTexture("Interface\\Icons\\" .. one[2])
    cell.words = UI.Line(cell, "GameFontHighlight", CELL, -8, 120)
    cell.words:SetTextColor(color[1], color[2], color[3])
    UI.Tip(cell, one[3], function()
      local have, rest = tonumber((BN.Call(Tree.Bridge() and Tree.Bridge().Pool, one[1]))) or 0, bar.left and bar.left[one[1]] or 0

      return rest < have and BN.Speak("You have %s. What you've picked costs %s.", BN.Number(have), BN.Number(have - rest)) or BN.Speak("You have %s.", BN.Number(have))
    end)
    bar.cells[index] = cell
  end

  -- each one is as wide as its number, and the next one comes after it
  function bar:Refresh()
    local x = 0

    self.left = Tree.Ready() and Tree.ChosenLeft() or {}

    for index, one in ipairs(MONEY) do
      local cell, rest = self.cells[index], self.left[one[1]] or 0

      cell.words:SetText(rest < 0 and UI.EMBER .. "-" .. BN.Number(-rest) .. "|r" or BN.Number(floor(rest)))
      cell:SetPoint("TOPLEFT", x, 0)
      cell:SetWidth(CELL + ceil(cell.words:GetStringWidth()))
      x = x + cell:GetWidth() + GAP
    end

    self:SetWidth(x)
  end

  return bar
end

-- What the signs on the map mean, on the lower left corner of the map. It keeps the mouse, so that nobody clicks a step behind it.
local KEY = { { 0, "Yours" }, { 1, "Ready" }, { false, "Picked" }, { 2, "Not yet" } }

function AshMap.Key(parent, level)
  local key = CreateFrame("Frame", nil, parent)

  key:SetPoint("BOTTOMLEFT", 8, 8)
  key:SetHeight(24)
  key:SetFrameLevel(level)
  key:EnableMouse(true)
  Skin.Fill(UI.Soft(key, nil, 6), "card", 1)
  UI.Edge(key)
  key.parts = {}

  for index, one in ipairs(KEY) do
    local ring, words = key:CreateTexture(nil, "ARTWORK"), UI.Line(key, "GameFontHighlightSmall", 0, 0, 120)

    ring:SetWidth(18)
    ring:SetHeight(18)

    -- what's picked has its number on the map
    if one[2] == "Picked" then
      local number = UI.Line(key, "GameFontNormalSmall", 0, 0, 18, "CENTER")

      ring:SetTexture(BN.ART .. "Dot")
      Skin.Fill(ring, "gold")
      Skin.Ink(number, "ongold")
      number:SetPoint("TOPLEFT", ring, "TOPLEFT", 0, -3)
      number:SetText("1")
    end

    Skin.Ink(words, "soft")
    key.parts[index] = { ring, words, one[1], one[2] }
  end

  function key:Refresh()
    local x = 8

    for _, one in ipairs(self.parts) do
      if one[3] then
        one[1]:SetTexture(AshMap.Rings())
        one[1]:SetTexCoord(one[3] / 4, (one[3] + 1) / 4, 0, 0.5)
      end

      one[1]:SetPoint("TOPLEFT", x, -3)
      one[2]:SetText(one[4])
      one[2]:SetPoint("TOPLEFT", x + 21, -6)
      one[2]:SetWidth(ceil(one[2]:GetStringWidth()) + 4)
      x = x + 21 + one[2]:GetWidth() + 10
    end

    self:SetWidth(x - 4)
  end

  return key
end
