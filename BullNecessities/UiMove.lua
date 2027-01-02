-- Moving the pieces of MooUI: each of them gets a sheet with its name that one can drag. A thing sticks to the middle of the screen and to the edges of the others when it comes close, the mouse wheel makes it
-- bigger or smaller, the arrow keys nudge it, and a right-click has the rest: hide it until the mouse is there, rows of its buttons, or leave it out. Frames that only come up in a fight show an example.

local _, BN = ...

local My, UI = BN.MooUI, BN.UI
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua
local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local format = string.format

local NEAR = 7                          -- closer than that a thing sticks
local STEP = 2.5                        -- percent for each turn of the wheel
local SIDE = 140                        -- what's so close to a side of the screen belongs there

My.moving = false

local sheets = {}
local panel, lines, chosen
local before, bars                      -- the layout and the bars of your own as they were, for "Undo all"

-- where the middle of a piece is, from the middle of the screen, and its size
local function Where(id)
  return My.Where(id, My.At(id), My.Screen())
end

-- The other way around: puts its middle there. It hangs at the side of the screen that it's closest to, so it stays there on a wider one, too.
local function To(id, x, y)
  local at = My.At(id)
  local _, _, width, height = Where(id)
  local wide, high = My.Screen()

  x, y = max(-wide / 2 + width / 2, min(wide / 2 - width / 2, x)), max(-high / 2 + height / 2, min(high / 2 - height / 2, y))

  local column = x + width / 2 > wide / 2 - SIDE and 1 or x - width / 2 < SIDE - wide / 2 and -1 or 0
  local row = y > high / 4 and 1 or y < -high / 4 and -1 or 0

  at.point = (1 - row) * 3 + column + 2
  at.x, at.y = floor(x - column * (wide - width) / 2 + 0.5), floor(y - row * (high - height) / 2 + 0.5)
end

My.To = To

local function Lay(sheet)
  local x, y, width, height = Where(sheet.id)

  sheet:ClearAllPoints()
  sheet:SetPoint("CENTER", My.Root(), "CENTER", x, y)
  sheet:SetWidth(max(24, width))
  sheet:SetHeight(max(14, height))

  local at = My.At(sheet.id)

  -- dark enough to read its name over whatever is below it, and only the chosen one has a golden line
  MooSkin.Fill(sheet.back, chosen == sheet.id and "raised" or "ground", at.off and 0.45 or 0.88)
  sheet.Rim(unpack(MooSkin.TONES.dark[chosen == sheet.id and "gold" or "faint"]))
  sheet.words:SetText(BN.Tongue(sheet.title) .. (at.off and " (" .. BN.Tongue("left out") .. ")" or ""))
  -- on an upright bar its name takes several lines
  sheet.words:SetWidth(max(height > 40 and 30 or 60, width - 6))
end

local function LayAll()
  for _, sheet in pairs(sheets) do
    Lay(sheet)
  end
end

-- the middle and the edges of the others: a thing that comes close to one of them sticks to it
local function Stick(id, x, y)
  local _, _, width, height = Where(id)
  local bestX, bestY, overX, overY = NEAR, NEAR, nil, nil

  local function Try(line, own, up)
    local far = line - own

    if up then
      if abs(far) < abs(bestY) then
        bestY, overY = far, line
      end
    elseif abs(far) < abs(bestX) then
      bestX, overX = far, line
    end
  end

  Try(0, x)

  for other, sheet in pairs(sheets) do
    if other ~= id and not My.At(other).off then
      local ox, oy, ow, oh = Where(other)

      -- only with somebody who's close
      if abs(ox - x) < (ow + width) / 2 + 60 or abs(oy - y) < (oh + height) / 2 + 60 then
        for _, side in ipairs({ -1, 1 }) do
          Try(ox + side * ow / 2, x + side * width / 2)
          Try(oy + side * oh / 2, y + side * height / 2, true)
        end

        Try(oy, y, true)
        -- mirrored: as far to the left as the other one is to the right
        Try(-ox, x)
      end
    end
  end

  return overX and x + bestX or x, overY and y + bestY or y, overX, overY
end

local function Lines(x, y)
  if x then
    lines.up:ClearAllPoints()
    lines.up:SetPoint("CENTER", My.Root(), "CENTER", x, 0)
  end

  if y then
    lines.over:ClearAllPoints()
    lines.over:SetPoint("CENTER", My.Root(), "CENTER", 0, y)
  end

  UI.Show(lines.up, x)
  UI.Show(lines.over, y)
end

local function Cursor()
  local x, y = GetCursorPosition()
  local scale = My.Root():GetEffectiveScale()
  local middleX, middleY = My.Root():GetCenter()

  return x / scale - middleX, y / scale - middleY
end

local function Say()
  if not panel then
    return
  end

  local at = chosen and My.At(chosen)
  local own = chosen and My.Own.Get(chosen)

  panel.what:SetText(at and BN.Tongue(My.by[chosen].title) or BN.Tongue("Drag a thing to where you want it"))
  panel.how:SetText(at and BN.Speak("Size %d%%. Arrow keys: one step, with Shift ten. Wheel: size. Right-click: more.", at.size or 100)
    or BN.Tongue("The wheel makes it bigger or smaller, and a right-click has more. Things stick to the middle and to each other. With Shift they don't."))

  -- the second row: a bar of your own has its numbers and its end there
  for _, one in ipairs({ panel.slots, panel.side, panel.remove }) do
    UI.Show(one, own)
  end

  UI.Show(panel.hint, not own)

  if own then
    local many = My.Many(My.by[chosen], at)

    panel.slots:Set(BN.Speak(own.slots == 1 and "%d slot" or "%d slots", own.slots), own.slots > 1, own.slots < My.Own.SLOTS)
    panel.side:Set(BN.Speak("%d side by side", many), many > 1, many < own.slots)
  end
end

local function Choose(id)
  chosen = id
  LayAll()
  Say()
end

local function Resize(id, step)
  local at = My.At(id)
  local x, y = Where(id)

  at.size = max(50, min(200, (at.size or 100) + step * STEP))
  To(id, x, y)
  My.Put(id)
  Choose(id)
end

local function Rows(id, rows)
  local x, y = Where(id)

  My.At(id).rows = My.by[id].own and rows >= My.by[id].bar.count and nil or rows
  My.Put(id)
  To(id, x, y)
  My.Put(id)
  Choose(id)
end

-- What one can do with a piece, as a list below its sheet, or below the small button that its bar shows, see below
local function More(sheet)
  local id, sides = sheet.id, {}
  local piece, at = My.by[id], My.At(id)
  local own = piece.own and My.Own.Get(id) or nil
  local list = { { "off", at.off and "Bring it back" or "Leave it out" }, { "size", "Its normal size" }, { "place", "Back to its place" } }

  -- a bar of your own has no place that it came with, and it's there or it isn't
  if own then
    list = { { "keys", "Keys for its slots" }, { "size", "Its normal size" } }

    if own.slots < My.Own.SLOTS then
      table.insert(list, 1, { "more", "One slot more" })
    end

    if own.slots > 1 then
      table.insert(list, #list - 1, { "less", "One slot fewer" })
    end
  end

  if piece.bar or id == "menu" then
    table.insert(list, own and #list or 2, { "fade", at.fade and "Always there" or "Only there with the mouse on it" })
  end

  if piece.bar then
    for index, many in pairs(own and My.Own.Sides(id) or My.ROWS) do
      sides[#sides + 1] = { own and many or index, BN.Speak(many == 1 and "%d button side by side" or "%d buttons side by side", many), many = many }
    end

    table.sort(sides, function(a, b) return a.many > b.many end)

    for _, one in ipairs(sides) do
      list[#list + 1] = one
    end

    list[#list + 1] = { "add", "Add a bar", apart = true }
  end

  if own then
    list[#list + 1] = { "remove", "Remove this bar" }
  end

  if not My.moving then
    list[#list + 1] = { "move", "Move things" }
  end

  sheet.set = function(value)
    -- it takes a while until somebody clicks on one of them
    if InCombatLockdown() then
      BN.Say("Not in a fight. The game doesn't let anybody move these things then.")

      return
    elseif value == "move" then
      My.Move(true)
      Choose(id)

      return
    elseif value == "add" then
      -- the list of numbers takes the place of this one
      BN.After(0, function() My.Own.Menu(sheet) end)

      return
    elseif value == "remove" then
      My.Own.Remove(id)

      return
    elseif value == "keys" then
      My.Own.Keys(id)

      return
    elseif value == "more" or value == "less" then
      My.Own.Slots(id, My.Own.Get(id).slots + (value == "more" and 1 or -1))
      Choose(id)

      return
    end

    -- outside of the moving mode it's kept at once
    if not My.moving then
      BN.After(0, My.Save)
    end

    if value == "off" then
      at.off = not at.off or nil

      if not at.off and not My.Frame(id) then
        My.Arrange()
      end

      LayAll()
      Choose(id)

      if not My.moving then
        UI.Show(My.Frame(id), not at.off)
        BN.Say(BN.Speak("\"%s\" is gone. Escape, \"Edit MooUI\", and a right-click on it bring it back.", BN.Tongue(piece.title)))
      end
    elseif value == "fade" then
      at.fade = not at.fade or nil
      My.Put(id)
    elseif value == "size" then
      Resize(id, (100 - (at.size or 100)) / STEP)
    elseif value == "place" then
      local style = My.Layout().style
      local from = My.Fresh(style ~= "own" and style or My.Fits(BN.class)).at[id]

      at.point, at.x, at.y, at.size, at.rows = from.point, from.x, from.y, from.size, from.rows
      My.Put(id)
      Choose(id)
    else
      Rows(id, value)
    end
  end
  UI.Menu(sheet, list, piece.bar and (own and My.Many(piece, at) or at.rows) or nil, 210)
end

-- A small button at the end of a bar, as long as the mouse is on that bar and nobody fights: a click has everything that one can do with it. (Moophisto's wish)
local GRIP, WAITS, LINGERS = 16, 0.35, 0.5              -- how big it is, and how long it takes to come and to go
local grip, over, came, left

local function Grip(id)
  if not grip then
    grip = CreateFrame("Button", "MooUIGrip", UIParent)
    grip:SetFrameStrata("MEDIUM")
    grip:SetWidth(GRIP)
    grip:SetHeight(GRIP)
    grip.back = grip:CreateTexture(nil, "BACKGROUND")
    grip.back:SetAllPoints()
    MooSkin.Fill(grip.back, "ground", 0.94)
    grip.night = true
    My.Edge(grip)
    UI.Flat(grip, 40, 2, -2, GRIP - 4, "ARTWORK"):SetVertexColor(0.95, 0.955, 0.965)

    local lit = grip:CreateTexture(nil, "HIGHLIGHT")

    MooSkin.Fill(lit, "veil", 0.2)
    lit:SetAllPoints()
    grip:SetScript("OnClick", More)
    UI.Tip(grip, function() return My.by[grip.id].title end, "Click: hide this bar or keep it there, how many buttons stand side by side, one more bar, and moving things.")
  end

  if id and grip.id ~= id then
    local bar, root = My.Frame(id), My.Root()
    local k = root:GetEffectiveScale() / UIParent:GetEffectiveScale()

    grip.id = id
    -- as big as a button's edge, however big the bar is
    grip:SetScale(k)
    grip:ClearAllPoints()

    -- above an upright bar, beside all others, and always on the screen
    if bar:GetHeight() > bar:GetWidth() then
      grip:SetPoint("BOTTOM", bar, "TOP", 0, 3)
    elseif (bar:GetLeft() or 0) > GRIP + 6 then
      grip:SetPoint("RIGHT", bar, "LEFT", -3, 0)
    else
      grip:SetPoint("LEFT", bar, "RIGHT", 3, 0)
    end
  end

  UI.Show(grip, id)

  if not id then
    grip.id = nil
  end

  -- a bar that hides stays there while the mouse is on its button
  My.gripped = id
end

-- asked twenty times a second by the bars: which one is the mouse on?
function My.GripClock()
  local now = GetTime()
  local on = nil

  if not My.moving and not InCombatLockdown() then
    if grip and grip:IsShown() and (MouseIsOver(grip, 4, -4, -4, 4) or UI.MenuOf(grip)) then
      on = grip.id
    else
      for id, bar in pairs(My.bars) do
        if bar.frame:IsVisible() and MouseIsOver(bar.frame, 2, -2, -2, 2) then
          on = id
          break
        end
      end
    end
  end

  if on ~= over then
    over = on
    came, left = on and now or nil, not on and now or nil
  end

  if on and now - (came or now) >= WAITS then
    if not grip or grip.id ~= on or not grip:IsShown() then
      Grip(on)
    end
  elseif grip and grip:IsShown() and (InCombatLockdown() or My.moving or not on and now - (left or now) >= LINGERS) then
    Grip(nil)
  end
end

local function Sheet(piece)
  local sheet = CreateFrame("Button", nil, panel.sheets)

  sheet.id, sheet.title = piece.id, piece.title
  sheet:SetFrameStrata("HIGH")
  sheet.back = sheet:CreateTexture(nil, "BACKGROUND")
  sheet.back:SetAllPoints()
  sheet.night = true                    -- its list is a dark one, too
  sheet.Rim = My.Edge(sheet)
  sheet.words = My.Words(sheet, 10, "CENTER")
  sheet.words:SetPoint("CENTER")
  sheet:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  sheet:EnableMouseWheel(true)
  sheet:SetScript("OnMouseWheel", function(self, way) Resize(self.id, way) end)
  sheet:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" and not InCombatLockdown() then
      local x, y = Where(self.id)
      local mouseX, mouseY = Cursor()

      Choose(self.id)
      self.held = { mouseX - x, mouseY - y }
    end
  end)
  sheet:SetScript("OnMouseUp", function(self)
    self.held = nil
    Lines()
  end)
  sheet:SetScript("OnClick", function(self, button)
    if button == "RightButton" then
      Choose(self.id)
      More(self)
    end
  end)
  sheet:SetScript("OnUpdate", function(self)
    if not self.held then
      return
    elseif InCombatLockdown() then
      self.held = nil

      return
    end

    local mouseX, mouseY = Cursor()
    local x, y, overX, overY = mouseX - self.held[1], mouseY - self.held[2], nil, nil

    if not IsShiftKeyDown() then
      x, y, overX, overY = Stick(self.id, x, y)
    end

    To(self.id, x, y)
    My.Put(self.id)
    Lay(self)
    Lines(overX, overY)
  end)
  sheets[piece.id] = sheet

  return sheet
end

local KEYS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }

local function Nudge(way)
  local step = KEYS[way]

  if not step or not chosen or InCombatLockdown() then
    return
  end

  local far = IsShiftKeyDown() and 10 or 1
  local at = My.At(chosen)

  at.x, at.y = at.x + step[1] * far, at.y + step[2] * far
  My.Put(chosen)
  LayAll()
end

local function Keys(on)
  if InCombatLockdown() then
    return
  end

  ClearOverrideBindings(panel)

  if on then
    for way in pairs(KEYS) do
      SetOverrideBindingClick(panel, true, way, "MooUIMoveKey", way)
      SetOverrideBindingClick(panel, true, "SHIFT-" .. way, "MooUIMoveKey", way)
    end
  end
end

-- a number with "-" and "+" at its sides. run(1 or -1)
local function Stepper(x, run)
  local box = CreateFrame("Frame", nil, panel)

  box:SetPoint("TOPLEFT", x, -110)
  box:SetWidth(130)
  box:SetHeight(22)
  box.words = UI.Line(box, "GameFontHighlightSmall", 24, -5, 82, "CENTER")

  local function Turn(step)
    return function()
      if chosen and My.Own.Get(chosen) then
        run(step)
        Choose(chosen)
      end
    end
  end

  box.less = UI.Button(box, "-", 0, 0, 22, Turn(-1), "quiet", 22)
  box.more = UI.Button(box, "+", 108, 0, 22, Turn(1), "quiet", 22)

  function box:Set(words, less, more)
    self.words:SetText(words)
    self.less:Usable(less)
    self.more:Usable(more)
  end

  return box
end

local function Panel()
  panel = MooSkin.Dress(MooSkin.Night(CreateFrame("Frame", "MooUIMove", UIParent)))
  panel:SetFrameStrata("DIALOG")
  panel:SetWidth(590)
  panel:SetHeight(144)
  panel:EnableMouse(true)
  MooSkin.Fill(UI.Soft(panel, nil, 10), "ground")
  UI.Edge(panel, 0.8)
  panel.what = UI.Line(panel, "GameFontNormalLarge", 14, -12, 562)
  panel.how = MooSkin.Ink(UI.Label(panel, "GameFontHighlight", 14, -36, 562), "soft")
  panel.done = UI.Button(panel, "Done", 14, -82, 130, function() My.Move(false) end, "main", 22)
  panel.undo = UI.Button(panel, "Undo all of it", 150, -82, 130, function()
    if before and not InCombatLockdown() then
      My.Own.Restore(bars)
      My.Wear(before, nil, nil)
      before = My.Read(My.Code(My.Layout()))
      My.Sheets()
    end
  end, "quiet", 22)
  -- everything as it came: one of the three styles, or the layout from the market that this one began as
  panel.styles = UI.Button(panel, "Back to the original", 286, -82, 130, function()
    My.Original()
    LayAll()
    Say()
  end, "quiet", 22)
  panel.room = UI.Button(panel, "Room for the chat", 422, -82, 154, function()
    My.MakeRoom()
    LayAll()
    Say()
  end, "quiet", 22)
  UI.Tip(panel.room, "Room for the chat", "Put your chat where you want to have it, and as big as you like. Then a click here moves whatever lies on it: the bars stand next to the chat, and your health bar comes closer to your target's.")
  panel.add = UI.Button(panel, "Add a bar", 14, -110, 130, function(self) My.Own.Menu(self) end, "quiet", 22)
  panel.hint = MooSkin.Ink(UI.Line(panel, "GameFontHighlightSmall", 156, -115, 420), "soft")
  panel.hint:SetText("One more bar, with as many slots as you like, for skills, items, macros and mounts.")
  panel.slots = Stepper(150, function(step) My.Own.Slots(chosen, My.Own.Get(chosen).slots + step) end)
  panel.side = Stepper(286, function(step) My.Own.Side(chosen, My.Many(My.by[chosen], My.At(chosen)) + step) end)
  panel.remove = UI.Button(panel, "Remove this bar", 422, -110, 154, function() My.Own.Remove(chosen) end, "quiet", 22)
  panel.sheets = CreateFrame("Frame", nil, My.Root())
  panel.sheets:SetAllPoints(My.Root())

  lines = { up = My.Root():CreateTexture(nil, "OVERLAY"), over = My.Root():CreateTexture(nil, "OVERLAY") }

  for name, line in pairs(lines) do
    MooSkin.Fill(line, "gold", 0.8)
    line:SetWidth(name == "up" and My.Pixel() or 4000)
    line:SetHeight(name == "up" and 2000 or My.Pixel())
    line:Hide()
  end

  -- the arrow keys belong to the chosen thing as long as this is open, and all others do what they always do
  local key = CreateFrame("Button", "MooUIMoveKey", panel)

  key:RegisterForClicks("AnyDown")
  key:SetScript("OnClick", function(_, way) Nudge(way) end)
  panel:SetScript("OnHide", function()
    if My.moving then
      My.Move(false)
    end
  end)
  UI.Escape("MooUIMove")
end

-- Examples for what isn't there right now. Frames for a target, a focus and so on simply show you, because one can only see where something stands when it's there.

local shows = false

local PICTURES = { "Interface\\Icons\\Spell_Fire_Immolation", "Interface\\Icons\\Ability_Gouge", "Interface\\Icons\\Spell_Nature_Bloodlust", "Interface\\Icons\\Spell_Frost_FrostNova" }

local function Bars(on)
  for _, id in ipairs({ "cast", "targetcast", "focuscast" }) do
    local bar = My.by[id].cast

    if bar and not My.At(id).off then
      bar.test = on or nil
      bar.from, bar.over = nil, nil

      if on then
        bar.name:SetText("")
        bar.time:SetText("1.4")
        My.Picture(bar.art.art, "Interface\\Icons\\Spell_Fire_FlameBolt")
        bar.line:SetMinMaxValues(0, 1)
        bar.line:SetValue(0.55)
        bar.line:SetStatusBarColor(id == "cast" and 0.95 or 1, id == "cast" and 0.66 or 0.84, id == "cast" and 0.24 or 0.16)

        if bar.lock then
          bar.lock:Hide()
        end
        bar:SetAlpha(1)
        bar:Show()
      else
        bar:Hide()
      end
    end
  end

  local swing = My.by.swing.bars and My.by.swing.bars[1]

  if swing then
    swing.test, swing.from = on or nil, nil

    if on then
      swing:SetMinMaxValues(0, 1)
      swing:SetValue(0.7)
      swing:Show()
    else
      swing:Hide()
    end
  end

  local effects, procs = My.by.effects.lines, My.by.procs.icons

  if effects then
    effects.test = on or nil

    for index, row in ipairs(effects) do
      if on and index <= 3 then
        My.Picture(row.art.art, PICTURES[index])
        row.line:SetMinMaxValues(0, 20)
        row.line:SetValue(index * 6 - 4)
        My.Late(row.line, index == 1)
        row.name:SetText("")
        row.count:SetText(index == 2 and 5 or "")
        row.time:SetText(({ "2.0", "8", "14" })[index])
        row:Show()
      else
        row:Hide()
      end
    end
  end

  if procs then
    procs.test = on or nil

    for index, icon in ipairs(procs) do
      if on and index <= 4 then
        icon.at = nil
        My.Picture(icon.art, PICTURES[index])
        icon.count:SetText(index == 2 and 3 or "")
        icon.time:SetText(({ "2.8", "5", "9", "11" })[index])
        icon.glow:Hide()
        icon:Show()
      else
        icon:Hide()
      end
    end
  end
end

local function Units(on)
  for _, button in ipairs(My.units) do
    if button.unit ~= "player" then
      button:SetAttribute("unit", on and "player" or button.unit)

      if button.driver then
        RegisterStateDriver(button, "visibility", on and "show" or button.driver)
      end

      if on then
        button:Show()
      elseif not UnitExists(button.unit) then
        button:Hide()
      end

      My.Refresh(button)
    end
  end
end

function My.Example(on)
  if InCombatLockdown() or on == shows or on and not My.Built() then
    return
  end

  shows = on
  Units(on)
  Bars(on)
end

-- A sheet over each piece, and none over a bar of your own that's gone. id: the one that's chosen then.
function My.Sheets(id)
  if not My.moving then
    return
  end

  for _, piece in ipairs(My.pieces) do
    local there = not piece.own or My.Own.Get(piece.id)
    local sheet = sheets[piece.id] or there and My.Frame(piece.id) and Sheet(piece)

    if sheet then
      UI.Show(sheet, there)
    end
  end

  Choose(id)
end

function My.Move(on)
  if on and InCombatLockdown() then
    BN.Say("Not in a fight. The game doesn't let anybody move these things then.")

    return
  elseif on and not My.Built() then
    BN.OpenPage("mooui")

    return
  elseif on == My.moving then
    return
  end

  My.moving = on

  if on then
    if not panel then
      Panel()
    end

    before, bars = My.Read(My.Code(My.Layout())), My.Own.Keep()
    My.Sheets()
    My.Example(true)
    Keys(true)
    panel.sheets:Show()
    My.Sized(panel, -30)
    panel:Show()

    -- the combat feed has a place of its own, and one drags it the same way
    if BN.opt.feed then
      BN.Feed.Move(true)
    end
  else
    Lines()
    Keys(false)
    panel.sheets:Hide()
    panel:Hide()
    My.Example(false)
    BN.Feed.Move(false)

    for id in pairs(sheets) do
      sheets[id].held = nil

      -- what has been left out goes now
      local frame = My.Frame(id)

      if frame and not InCombatLockdown() then
        UI.Show(frame, not My.At(id).off)
      end
    end

    My.Save()
  end
end

-- the sheet over a piece, as long as things can be moved
function My.Sheet(id)
  return My.moving and sheets[id] or nil
end

-- a fight begins: the sheets are out of the way at once, and what has been done so far is kept
BN.On("PLAYER_REGEN_DISABLED", function()
  My.Example(false)

  if My.moving then
    My.Move(false)
    BN.Say("A fight: what you've moved so far is kept.")
  end
end)
