-- A canvas: something bigger than its window that can be dragged around and zoomed with the wheel. The web of Echoes is drawn on it, and the map
-- of a skill tree. Up is up: y grows to the top, and 0, 0 is the middle.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local abs, ceil, floor, max, min, sqrt = math.abs, math.ceil, math.floor, math.max, math.min, math.sqrt

local CLOSE, FAR = 2.2, 0.12            -- how far one can zoom in and out
local STEP = 1.18                       -- one notch of the wheel
local FIRM = 5                          -- a click that moves less than this is no drag
local CAP, ASIDE = 34, 26               -- how large the end of a branch is on the screen, and how far it may move aside for another one
local WORDS, BIG = 10, 24               -- how high the words are on the screen, whatever the zoom, and the highest letters that the game gets for that
local RANK, LARGE, LEAST = 11, 20, 9    -- the ranks on the medals: how high they are close by, the highest letters they get from far away, and how high they have to be on the screen to show at all

-- where the rings lie in their picture, see art/treering.py
local RINGS = { have = 0, can = 1, none = 2, pick = 3 }

local Stretch = UI.Stretch

-- tip(node): shows the tooltip of something on it. click(node): a click on it.
-- canvas:Clear(), canvas:Line(x1, y1, x2, y2, wide, red, green, blue, alpha), canvas:Dot(x, y, size, red, green, blue, alpha),
-- canvas:Picture(x, y, size, texture, alpha), canvas:Text(x, y, words), canvas:Node(x, y, size, icon, red, green, blue, item),
-- canvas:Cap(x, y, icon, red, green, blue, item, words): the end of a branch, as large on the screen as it is, canvas:Glow(x1, y1, x2, y2, ...) and
-- canvas:Unglow(): lines that come and go with the mouse, canvas:Wide(width), and canvas:Fit(left, bottom, right, top): shows all of that part.
-- canvas:Medal(x, y, size, icon, state, item, eight, words, dull): a step of the skill tree in a ring, like in Ebonhold's own window
function UI.Canvas(parent, x, y, width, height, tip, click)
  local canvas = CreateFrame("ScrollFrame", nil, parent)
  local child, board = CreateFrame("Frame", nil, canvas)
  local zoom, atX, atY = 1, 0, 0
  local grabbed, moved, fromX, fromY

  canvas:SetPoint("TOPLEFT", x, y)
  canvas:SetWidth(width)
  canvas:SetHeight(height)
  child:SetWidth(width)
  child:SetHeight(height)
  canvas:SetScrollChild(child)
  canvas.deep = height                  -- its height by itself, a longer window makes it deeper, see Long.lua
  board = CreateFrame("Frame", nil, child)
  board:SetWidth(2)
  board:SetHeight(2)

  -- what's drawn is used again for the next picture, because the game never gives a texture back
  local pools = {}

  local function Next(name, make)
    local pool = pools[name] or { used = 0 }

    pools[name], pool.used = pool, pool.used + 1
    pool[pool.used] = pool[pool.used] or make()
    pool[pool.used]:Show()

    return pool[pool.used]
  end

  -- words stay readable when everything else gets small
  local function Letter(text)
    local font, _, flags = text:GetFont()
    local high = max(8, min(BIG, floor(WORDS / zoom + 0.5)))

    if font and text.high ~= high then
      text.high = high
      text:SetFont(font, high, flags)
    end
  end

  local function Rim(node, rim)
    if node.rim ~= rim then
      node.rim = rim
      node.icon:ClearAllPoints()
      node.icon:SetPoint("TOPLEFT", rim, -rim)
      node.icon:SetPoint("BOTTOMRIGHT", -rim, rim)
    end
  end

  -- the ranks on the medals: large enough to read, and none when one is too far away for that
  local function Ranks()
    local pool = pools.medal
    local high = max(RANK, min(LARGE, ceil(LEAST / zoom)))
    local on = high * zoom >= LEAST

    for index = 1, pool and pool.used or 0 do
      local text = pool[index].rank

      if text.high ~= high then
        local font = text:GetFont()

        text.high = high

        if font then
          text:SetFont(font, high, "")
        end
      end

      UI.Show(text, on)
    end
  end

  local function Place()
    Ranks()

    for index = 1, pools.text and pools.text.used or 0 do
      Letter(pools.text[index])
    end

    for index = 1, pools.badge and pools.badge.used or 0 do
      pools.badge[index]:Seat()
    end

    for index = 1, pools.cap and pools.cap.used or 0 do
      pools.cap[index]:Seat()
    end

    -- a frame that gets thinner than a pixel would lose some of its sides
    local rim = max(2, 1 / zoom)

    for index = 1, pools.node and pools.node.used or 0 do
      Rim(pools.node[index], rim)
    end

    board:SetScale(zoom)
    board:ClearAllPoints()
    -- the game counts these in the units of the board
    board:SetPoint("CENTER", child, "CENTER", atX / zoom, atY / zoom)
  end

  -- where the mouse is, from the middle of the canvas
  local function Mouse()
    local mx, my = GetCursorPosition()
    local scale, cx, cy = canvas:GetEffectiveScale(), canvas:GetCenter()

    return mx / scale - (cx or 0), my / scale - (cy or 0)
  end

  local LetGo

  local function Move()
    -- what was grabbed may be gone, for example when a new Echo is drawn just now, and then nobody says that the button is up again
    if IsMouseButtonDown and not IsMouseButtonDown() then
      LetGo()
      return
    end

    local mx, my = Mouse()

    if abs(mx - fromX) + abs(my - fromY) > FIRM then
      moved = true
    end

    if moved then
      atX, atY = grabbed[1] + mx - fromX, grabbed[2] + my - fromY
      Place()
    end
  end

  local function Grab()
    grabbed, moved = { atX, atY }, false
    fromX, fromY = Mouse()
    canvas:SetScript("OnUpdate", Move)
  end

  function LetGo()
    grabbed = nil
    canvas:SetScript("OnUpdate", nil)
  end

  local function Wheel(_, turn)
    local before, mx, my = zoom, Mouse()

    zoom = max(canvas.far or FAR, min(CLOSE, zoom * (turn > 0 and STEP or 1 / STEP)))
    -- what's under the mouse stays there
    atX, atY = mx - (mx - atX) * zoom / before, my - (my - atY) * zoom / before
    Place()
  end

  canvas:EnableMouse(true)
  canvas:EnableMouseWheel(true)
  canvas:SetScript("OnMouseDown", Grab)
  canvas:SetScript("OnMouseUp", LetGo)
  canvas:SetScript("OnHide", LetGo)
  canvas:SetScript("OnMouseWheel", Wheel)

  function canvas:Clear()
    for _, pool in pairs(pools) do
      for index = 1, pool.used do
        pool[index]:Hide()
      end

      pool.used = 0
    end
  end

  function canvas:Line(x1, y1, x2, y2, wide, red, green, blue, alpha)
    local line = Next("line", function()
      local one = board:CreateTexture(nil, "BACKGROUND")

      one:SetTexture(BN.ART .. "Thread")

      return one
    end)

    line:SetVertexColor(red, green, blue, alpha or 1)
    -- only a quarter of the picture's height is the thread itself
    Stretch(line, board, x1, y1, x2, y2, wide * 4)

    return line
  end

  function canvas:Glow(x1, y1, x2, y2, wide, red, green, blue, alpha)
    local line = Next("glow", function()
      local one = board:CreateTexture(nil, "BORDER")

      one:SetTexture(BN.ART .. "Thread")

      return one
    end)

    line:SetVertexColor(red, green, blue, alpha or 1)
    Stretch(line, board, x1, y1, x2, y2, wide * 4)
  end

  function canvas:Unglow()
    for index = 1, pools.glow and pools.glow.used or 0 do
      pools.glow[index]:Hide()
    end

    if pools.glow then
      pools.glow.used = 0
    end
  end

  function canvas:Dot(px, py, size, red, green, blue, alpha)
    local dot = Next("dot", function()
      local one = board:CreateTexture(nil, "BORDER")

      one:SetTexture(BN.ART .. "Dot")

      return one
    end)

    dot:SetVertexColor(red, green, blue, alpha or 1)
    dot:SetWidth(size)
    dot:SetHeight(size)
    dot:ClearAllPoints()
    dot:SetPoint("CENTER", board, "CENTER", px, py)
  end

  -- a picture of the game: an icon without its own frame
  function canvas:Picture(px, py, size, texture, alpha, own)
    local picture = Next(own and "own" or "picture", function() return board:CreateTexture(nil, "ARTWORK") end)

    picture:SetTexture(texture)
    picture:SetAlpha(alpha or 1)
    picture:SetWidth(size)
    picture:SetHeight(size)
    picture:ClearAllPoints()
    picture:SetPoint("CENTER", board, "CENTER", px, py)

    if not own then
      picture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    return picture
  end

  function canvas:Text(px, py, words, red, green, blue)
    local text = Next("text", function() return MooSize.Text(board, "GameFontNormalSmall") end)

    Letter(text)
    text:SetText(words)
    text:SetTextColor(red or 0.98, green or 0.8, blue or 0.45)
    text:ClearAllPoints()
    text:SetPoint("CENTER", board, "CENTER", px, py)
  end

  -- a button on the map. One can also drag the map by it.
  local function Handle(one)
    one:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    one:SetScript("OnMouseDown", Grab)
    one:SetScript("OnMouseUp", LetGo)
    one:SetScript("OnClick", function(self, which)
      if not moved and click and self.item then
        click(self, which)
      end
    end)
    one:SetScript("OnEnter", function(self)
      if self.item and tip then
        tip(self)
      end
    end)
    one:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  -- something with an icon that the mouse can point at. The color is its edge.
  function canvas:Node(px, py, size, icon, red, green, blue, item, pale)
    local node = Next("node", function()
      local one = CreateFrame("Button", nil, board)

      one.edge = UI.Fill(one, 1, 1, 1, 1)
      one.icon = one:CreateTexture(nil, "ARTWORK")
      one.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

      local lit = one:CreateTexture(nil, "HIGHLIGHT")

      lit:SetTexture(1, 0.9, 0.7, 0.35)
      lit:SetAllPoints()
      Handle(one)

      return one
    end)

    node.item = item
    Rim(node, max(2, 1 / zoom))
    node.edge:SetTexture(red, green, blue, 1)
    node.icon:SetTexture(icon)
    node.icon:SetVertexColor(pale and 0.55 or 1, pale and 0.5 or 1, pale and 0.55 or 1)
    node.icon:SetAlpha(1)
    node:SetAlpha(pale and 0.7 or 1)
    node:SetWidth(size)
    node:SetHeight(size)
    node:ClearAllPoints()
    node:SetPoint("CENTER", board, "CENTER", px, py)

    return node
  end

  -- A round picture in a ring. state: "have" (gold), "can" (green), "none" (gray) or "pick" (white). eight: a ring with eight corners, for what stays after a prestige. words: its rank.
  -- The picture of the ring has the color of the map in its corners, so the square icon below it looks round, and nothing new has to be made for each of them.
  function canvas:Medal(px, py, size, icon, state, item, eight, words, dull)
    local medal = Next("medal", function()
      local one = CreateFrame("Button", nil, board)

      one.icon = one:CreateTexture(nil, "BORDER")
      one.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
      one.ring = one:CreateTexture(nil, "ARTWORK")
      one.ring:SetTexture(BN.ART .. "TreeRing")
      one.ring:SetAllPoints()
      one.rank = MooSize.Text(one, "GameFontNormalSmall", "OVERLAY")
      one.rank:SetPoint("TOP", one, "BOTTOM", 0, -2)
      one.rank:SetShadowColor(0, 0, 0, 0)

      local lit = one:CreateTexture(nil, "HIGHLIGHT")

      lit:SetTexture(BN.ART .. "TreeGlow")
      lit:SetBlendMode("ADD")
      lit:SetPoint("CENTER")
      one.lit = lit
      Handle(one)

      return one
    end)

    local column = RINGS[state] or 2

    medal.item = item
    medal.state = state
    medal:SetWidth(size)
    medal:SetHeight(size)
    medal.icon:ClearAllPoints()
    medal.icon:SetPoint("TOPLEFT", size * 0.1, -size * 0.1)
    medal.icon:SetPoint("BOTTOMRIGHT", -size * 0.1, size * 0.1)
    medal.icon:SetTexture(icon)
    medal.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)

    -- some graphics cards can't take the colors out, then it only gets darker
    local gray = medal.icon:SetDesaturated(dull and 1 or nil)
    local light = not dull and 1 or gray and 0.62 or 0.4

    medal.icon:SetVertexColor(light, light, light)
    medal.ring:SetTexCoord(column / 4, (column + 1) / 4, eight and 0.5 or 0, eight and 1 or 0.5)
    medal.lit:SetWidth(size * 1.7)
    medal.lit:SetHeight(size * 1.7)
    medal.rank:SetText(words or "")
    medal.rank:SetTextColor(state == "none" and 0.7 or 1, state == "none" and 0.68 or 0.95, state == "none" and 0.74 or 0.82)
    medal:ClearAllPoints()
    medal:SetPoint("CENTER", board, "CENTER", px, py)

    return medal
  end

  -- a soft ring of light around something. It lies on top, so that it also covers the corners of a medal.
  function canvas:Halo(px, py, size, red, green, blue, alpha)
    local halo = Next("halo", function()
      local over = canvas.over

      if not over then
        over = CreateFrame("Frame", nil, board)
        over:SetAllPoints()
        over:SetFrameLevel(board:GetFrameLevel() + 4)
        canvas.over = over
      end

      local one = over:CreateTexture(nil, "OVERLAY")

      one:SetTexture(BN.ART .. "TreeGlow")
      one:SetBlendMode("ADD")

      return one
    end)

    halo:SetVertexColor(red, green, blue, alpha or 1)
    halo:SetWidth(size)
    halo:SetHeight(size)
    halo:ClearAllPoints()
    halo:SetPoint("CENTER", board, "CENTER", px, py)
  end

  -- a small round sign on the rim of something, on top of it
  function canvas:Bead(px, py, size, red, green, blue)
    local bead = Next("bead", function()
      local over = CreateFrame("Frame", nil, board)

      over:SetFrameLevel(board:GetFrameLevel() + 4)

      local back, one = over:CreateTexture(nil, "ARTWORK"), over:CreateTexture(nil, "OVERLAY")

      back:SetTexture(BN.ART .. "Dot")
      back:SetVertexColor(0.04, 0.03, 0.05)
      back:SetAllPoints()
      one:SetTexture(BN.ART .. "Dot")
      one:SetPoint("TOPLEFT", 2, -2)
      one:SetPoint("BOTTOMRIGHT", -2, 2)
      over.fill = one

      return over
    end)

    bead.fill:SetVertexColor(red, green, blue)
    bead:SetWidth(size)
    bead:SetHeight(size)
    bead:ClearAllPoints()
    bead:SetPoint("CENTER", board, "CENTER", px, py)
  end

  -- one even color behind all of it, nil takes it away
  function canvas:Paper(red, green, blue)
    if not self.paper then
      self.paper = self:CreateTexture(nil, "BACKGROUND")
      self.paper:SetAllPoints()
    end

    UI.Show(self.paper, red ~= nil)

    if red then
      self.paper:SetTexture(red, green, blue, 1)
    end
  end

  -- a small round sign with a number, on top of a node. on: gold, otherwise gray
  function canvas:Badge(px, py, words, on)
    local badge = Next("badge", function()
      local one = CreateFrame("Frame", nil, board)

      one:SetFrameLevel(board:GetFrameLevel() + 3)
      one.back = one:CreateTexture(nil, "BACKGROUND")
      one.back:SetTexture(BN.ART .. "Dot")
      one.back:SetAllPoints()
      one.text = MooSize.Text(one, "GameFontNormalSmall")
      one.text:SetPoint("CENTER", 0, 0)
      one:SetHeight(18)

      -- it stays as large on the screen as it is, whatever the zoom
      function one:Seat()
        local k = max(1, 0.85 / zoom)

        self:SetScale(k)
        self:ClearAllPoints()
        self:SetPoint("CENTER", board, "CENTER", self.x / k, self.y / k)
      end

      return one
    end)

    badge.x, badge.y = px, py
    badge.back:SetVertexColor(on and 0.92 or 0.32, on and 0.62 or 0.27, on and 0.2 or 0.36)
    badge.text:SetText(words)
    badge.text:SetTextColor(on and 0.1 or 0.95, on and 0.06 or 0.9, on and 0.02 or 0.95)
    badge.text:SetShadowColor(0, 0, 0, on and 0 or 1)
    badge:SetWidth(max(18, badge.text:GetStringWidth() + 9))
    badge:Seat()
  end

  -- The end of a whole branch: a round button with words below it. done: a green check instead of the words
  function canvas:Cap(px, py, icon, red, green, blue, item, words, done)
    local cap = Next("cap", function()
      local one = CreateFrame("Button", nil, board)

      one:SetFrameLevel(board:GetFrameLevel() + 5)
      one:SetWidth(CAP)
      one:SetHeight(CAP)
      one.rim = one:CreateTexture(nil, "BACKGROUND")
      one.rim:SetTexture(BN.ART .. "Dot")
      one.rim:SetAllPoints()
      one.back = one:CreateTexture(nil, "BORDER")
      one.back:SetTexture(BN.ART .. "Dot")
      one.back:SetPoint("TOPLEFT", 3, -3)
      one.back:SetPoint("BOTTOMRIGHT", -3, 3)
      one.back:SetVertexColor(0.09, 0.07, 0.12)
      one.icon = one:CreateTexture(nil, "ARTWORK")
      one.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
      one.icon:SetPoint("CENTER")
      one.icon:SetWidth(CAP * 0.58)
      one.icon:SetHeight(CAP * 0.58)
      one.check = UI.Art(one, "Done", CAP * 0.52, -CAP * 0.5, CAP * 0.62, CAP * 0.62, "OVERLAY")
      one.words = MooSize.Text(one, "GameFontHighlightSmall")
      one.words:SetPoint("TOP", one, "BOTTOM", 0, 1)
      one.shade = one:CreateTexture(nil, "BORDER")
      one.shade:SetTexture(0.05, 0.04, 0.07, 0.72)
      one.shade:SetPoint("TOPLEFT", one.words, "TOPLEFT", -3, 0)
      one.shade:SetPoint("BOTTOMRIGHT", one.words, "BOTTOMRIGHT", 3, 0)

      local lit = one:CreateTexture(nil, "HIGHLIGHT")

      lit:SetTexture(BN.ART .. "Dot")
      lit:SetVertexColor(1, 0.9, 0.7, 0.35)
      lit:SetAllPoints()
      Handle(one)

      function one:Seat()
        local k = max(0.9, 1 / zoom)

        self:SetScale(k)
        self:ClearAllPoints()
        self:SetPoint("CENTER", board, "CENTER", self.x / k + self.aside, self.y / k + self.above)
      end

      return one
    end)

    cap.x, cap.y, cap.item = px, py, item
    cap.aside, cap.above = 0, 0
    cap.rim:SetVertexColor(red, green, blue)
    cap.icon:SetTexture(icon)
    cap.icon:SetVertexColor(done and 0.75 or 1, done and 0.75 or 1, done and 0.75 or 1)
    cap.words:SetText(words or "")
    UI.Show(cap.shade, words ~= nil)
    UI.Show(cap.check, done)
    cap:Seat()

    return cap
  end

  -- Ends that lie on top of each other move apart a little, as far as it's needed when the map is zoomed that far out.
  function canvas:Spread(far)
    local caps = pools.cap or {}

    for _ = 1, 12 do
      for one = 1, caps.used or 0 do
        for other = one + 1, caps.used do
          local a, b = caps[one], caps[other]
          local dx = (b.x - a.x) * far + b.aside - a.aside
          local dy = (b.y - a.y) * far + b.above - a.above
          local near = sqrt((dx / (CAP + 6)) ^ 2 + (dy / (CAP + 13)) ^ 2)

          if near < 1 then
            if near < 0.05 then
              dx, near = CAP * 0.1, 0.1
            end

            local push = (1 / near - 1) / 2

            a.aside, a.above = max(-ASIDE, min(ASIDE, a.aside - dx * push)), max(-ASIDE, min(ASIDE, a.above - dy * push))
            b.aside, b.above = max(-ASIDE, min(ASIDE, b.aside + dx * push)), max(-ASIDE, min(ASIDE, b.above + dy * push))
          end
        end
      end
    end

    for index = 1, caps.used or 0 do
      caps[index]:Seat()
    end
  end

  -- how far the map has to be zoomed out to show all of that
  function canvas:Far(left, bottom, right, top)
    return min(1.3, min(width / max(1, right - left), height / max(1, top - bottom)))
  end

  -- so much more of it, what's in the middle stays there
  function canvas:Deeper(extra)
    height = self.deep + extra
    self:SetHeight(height)
    child:SetHeight(height)
    Place()
  end

  -- another width, what's in the middle stays there
  function canvas:Wide(wide)
    if wide ~= width then
      width = wide
      self:SetWidth(wide)
      child:SetWidth(wide)
      Place()
    end
  end

  -- least: never further away than that, then only the middle of it shows
  function canvas:Fit(left, bottom, right, top, least)
    zoom = max(least or FAR, self:Far(left, bottom, right, top))
    self.far = least and min(FAR, zoom) * 0.9 or min(zoom * 0.8, 1)
    atX, atY = -(left + right) / 2 * zoom, -(bottom + top) / 2 * zoom
    Place()
  end

  function canvas:Zoom()
    return zoom, atX, atY
  end

  function canvas:Look(z, px, py)
    zoom, atX, atY = z, px, py
    Place()
  end

  Place()

  return canvas
end
