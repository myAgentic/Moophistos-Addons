-- Walkthroughs, the same file in several of Moophisto's addons: he takes you through a page step by step, in the real window. Everything but the thing that it's about goes dark, his hand points
-- at it, and a small window says what it's for. When a step wants you to do something and you've done it, the next one comes by itself. What there is to learn is in Tours.lua.
--
-- NewWalk{ name = the beginning of the names of its frames, art = the folder with Hand.tga, window(page) = the window that a page is in, top = so much of its upper edge stays bright (or a function of the page), shows(page) = does
-- that page show, go(page) opens one, title(page) = its name, parts(page) = { name = a frame, several of them, or { frame, x, y, width, height } }, tours = see below, seen = a function that returns
-- a saved table, speak(text) = the text in the language that somebody has picked, done(tour) }
--
-- A tour: { name, title, page, steps }. A step: { page = the tour's one when it's missing, at = names of parts, the first one that shows counts, title, text = words or a function, start() gets the page
-- ready, done(now, before) = has somebody done it (both are the parts of the page), wait = nothing after it works without that, skip() leaves it out, anywhere = done() counts on other pages, too }. One that's somewhere else has run() instead of steps, and about, a text
-- for the list. And one with roams = true goes through many windows, so it doesn't wait for one that's closed.

local _, NS = ...
local CreateFrame = MooSize.Frame
local Skin = MooSkin

local cos, max, min, sin = math.cos, math.max, math.min, math.sin
local format = string.format

local WIDE = 316                        -- the small window
local HAND = 44
local GAP = HAND + 10                   -- between the thing and the small window, for the hand
local EDGE = 8                          -- to the edge of the screen
local CHEER = 0.9                       -- seconds between a step that's done and the next one
local AWAY = 300                        -- so long the window may be closed
local ROW = 19                          -- of the list of all tours
local DOT, VISITS = 6, 3                -- for whoever is new: how big the dot is, and how often a page opens with it
local GOLD, GREEN, ORANGE = "|cffffd27a", "|cff8fe0a0", "|cffff9a5a"
-- which corner of the picture goes where, so that the hand points another way
local TURNS = { up = { 0, 0, 0, 1, 1, 0, 1, 1 }, down = { 1, 1, 1, 0, 0, 1, 0, 0 }, left = { 1, 0, 0, 0, 1, 1, 0, 1 }, right = { 0, 1, 1, 1, 0, 0, 1, 0 } }

local EMPTY = "There's nothing to see here yet. It shows up as soon as there is something."
local DONE = "That's done already. Press Next."
local DO = "Do it now, and I go on by myself. Or press Next."
local WAIT = "I wait for that, for five minutes. The cross ends this."

-- Plain widgets, so that this file needs nothing of the addon that it's in

local function Show(what, on)
  if on then
    what:Show()
  else
    what:Hide()
  end
end

-- the ground of a window or a button, in a color of Skin.lua
local function Fill(frame, tone, alpha, radius, layer)
  return Skin.Fill(Skin.Soft(frame, layer, radius), tone, alpha)
end

local function Text(parent, font, x, y, wide)
  local text = MooSize.Text(parent, font)

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(wide)
  text:SetJustifyH("LEFT")

  return text
end

local function Push(parent, words, wide, high, main, run)
  local button = CreateFrame("Button", nil, parent)

  button:SetWidth(wide)
  button:SetHeight(high)
  button.back = Fill(button, main and "gold" or "raised")

  if button.back.Bend then
    button.back:Bend(high)
  end

  button.words = Text(button, "GameFontHighlightSmall", 4, -(high - 11) / 2, wide - 8)
  button.words:SetJustifyH("CENTER")
  button.words:SetText(words)
  button.label = button.words

  Skin.Ink(button.words, main and "ongold" or "ink")

  local lit = Fill(button, "veil", nil, 5, "HIGHLIGHT")

  button.lit = lit
  button:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    run()
  end)

  function button:Usable(on)
    if on then
      self:Enable()
    else
      self:Disable()
    end

    self:SetAlpha(on and 1 or 0.4)
  end

  return button
end

local function Popup(name, wide, high, strata)
  local popup = CreateFrame("Frame", name, UIParent)

  popup:SetWidth(wide)
  popup:SetHeight(high)
  popup:SetFrameStrata(strata)
  popup:SetToplevel(true)
  popup:EnableMouse(true)
  popup:SetMovable(true)
  popup:SetClampedToScreen(true)
  popup:RegisterForDrag("LeftButton")
  popup:SetScript("OnDragStart", function(self)
    self.moved = true
    self:StartMoving()
  end)
  popup:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  Fill(popup, "card", nil, 8)
  Skin.Edge(popup)
  popup:Hide()
  tinsert(UISpecialFrames, name)

  return popup
end

local function Cross(popup, art)
  local cross = Push(popup, "", 18, 18, false, function() popup:Hide() end)
  local sign = cross:CreateTexture(nil, "OVERLAY")

  sign:SetTexture(art .. "Cross")
  sign:SetPoint("TOPLEFT", 3, -3)
  sign:SetWidth(12)
  sign:SetHeight(12)
  cross:SetPoint("TOPRIGHT", -7, -7)

  return cross
end

-- Where something is, in the measure of the whole screen: left, bottom, right, top. what: a frame, several of them, or { frame, x, y, width, height } for a piece of one. nil when it doesn't show.
local Place

function Place(what)
  if not what then
    return nil
  elseif what.buttons then
    -- a row of buttons
    return Place(what.buttons)
  elseif what.GetLeft then
    local left = what:IsVisible() and what:GetLeft()

    if not left then
      return nil
    end

    -- words and pictures are as large as what they're on
    local scale = (what.GetEffectiveScale and what or what:GetParent()):GetEffectiveScale() / UIParent:GetEffectiveScale()

    return left * scale, what:GetBottom() * scale, what:GetRight() * scale, what:GetTop() * scale
  elseif type(what[2]) == "number" then
    local frame, x, y, wide, high = unpack(what)
    local left, _, _, top = Place(frame)

    if not left then
      return nil
    end

    local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()

    return left + x * scale, top + (y - high) * scale, left + (x + wide) * scale, top + y * scale
  end

  local left, bottom, right, top

  for _, one in ipairs(what) do
    local l, b, r, t = Place(one)

    if l then
      left, bottom, right, top = min(left or l, l), min(bottom or b, b), max(right or r, r), max(top or t, t)
    end
  end

  return left, bottom, right, top
end

function NS.NewWalk(own)
  local walk                            -- what is going on: { tour, steps, at, before, met, cheer, away, shown }
  local menu, bubble, spot, ticker
  local dots = {}                       -- a button for the walkthroughs -> its dot
  local pausing = false                 -- the small window goes away, but it isn't over
  local Walk = {}

  local function Speak(text) return own.speak and own.speak(text) or text end

  local function PageOf(step) return step.page or walk.tour.page end

  -- how much of the upper edge of a window stays bright
  local function Top()
    local top = own.top

    return type(top) == "function" and top(PageOf(walk.steps[walk.at])) or type(top) == "number" and top or 0
  end

  -- which one is going on, and at which step
  function Walk:On()
    return walk and walk.tour.name or nil, walk and walk.at or nil
  end

  -- what the step is about, and whether it's something else for now: "page" when another page shows, "empty" when there's nothing to see yet
  local function Target(step)
    local parts = own.parts(PageOf(step)) or {}

    if not own.shows(PageOf(step)) then
      return parts.line or parts.page, "page", parts
    end

    for _, name in ipairs(step.at) do
      if Place(parts[name]) then
        return parts[name], nil, parts
      end
    end

    return parts.page, "empty", parts
  end

  function Walk:Stop()
    walk = nil

    if ticker then
      ticker:Hide()
      spot:Hide()
      bubble:Hide()
    end
  end

  -- The light

  -- over the window that the step is about
  local function Seat(window)
    spot.window = window
    MooSize.Under(spot, window)
    spot:ClearAllPoints()
    spot:SetAllPoints(window)
    spot:SetFrameLevel(window:GetFrameLevel() + 60)     -- above all of the window
    spot.front:SetFrameLevel(spot:GetFrameLevel() + 2)
  end

  local function BuildSpot()
    spot = CreateFrame("Frame", nil, UIParent)
    spot:Hide()
    spot.dark, spot.lines, spot.clock = {}, {}, 0

    for index = 1, 4 do
      spot.dark[index] = spot:CreateTexture(nil, "BACKGROUND")
      spot.dark[index]:SetTexture(0.02, 0.015, 0.03, 0.66)
    end

    for index = 1, 12 do
      spot.lines[index] = spot:CreateTexture(nil, "ARTWORK")
      spot.lines[index]:SetTexture(1, 0.82, 0.25, ({ 0.95, 0.4, 0.15 })[math.ceil(index / 4)])
    end

    spot.front = CreateFrame("Frame", nil, spot)
    spot.front:SetWidth(HAND)
    spot.front:SetHeight(HAND)
    spot.hand = spot.front:CreateTexture(nil, "OVERLAY")
    spot.hand:SetTexture(own.art .. (own.hand or "Hand"))
    spot.hand:SetAllPoints()
    spot:SetScript("OnUpdate", function(self, elapsed)
      self.clock = self.clock + elapsed

      local alpha, step = 0.7 + 0.3 * cos(self.clock * 4), 4 + 4 * sin(self.clock * 5)

      for _, line in ipairs(self.lines) do
        line:SetAlpha(alpha)
      end

      if self.way then
        local scale = UIParent:GetEffectiveScale() / self.front:GetEffectiveScale()

        self.front:ClearAllPoints()
        self.front:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (self.x + (self.way == "left" and step or self.way == "right" and -step or 0)) * scale, (self.y + (self.way == "down" and step or
          self.way == "up" and -step or 0)) * scale)
      end
    end)
  end

  -- a piece of the window, or nothing when there is nothing left of it
  local function Lay(texture, left, bottom, right, top)
    local scale = UIParent:GetEffectiveScale() / spot:GetEffectiveScale()

    Show(texture, right - left > 0.5 and top - bottom > 0.5)
    texture:ClearAllPoints()
    texture:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * scale, bottom * scale)
    texture:SetWidth(max(1, (right - left) * scale))
    texture:SetHeight(max(1, (top - bottom) * scale))
  end

  -- everything goes dark but that. x and y: where the hand points, way: up, down, left or right, or nil without a hand
  local function Light(left, bottom, right, top, way, x, y)
    local window = own.window(PageOf(walk.steps[walk.at]))

    if spot.window ~= window then
      Seat(window)
    end

    local l, b, r, t = Place(window)
    local dark = spot.dark

    t = t - Top()

    local low, high = max(b, min(t, bottom)), max(b, min(t, top))
    local from, to = max(l, left), min(r, right)

    -- something outside of the window, like a small window next to it: then all of it goes dark
    if right <= l or left >= r or top <= b or bottom >= t then
      low, high, from, to = b, b, l, l
    end

    Lay(dark[1], l, high, r, t)
    Lay(dark[2], l, b, r, low)
    Lay(dark[3], l, low, from, high)
    Lay(dark[4], to, low, r, high)

    for ring = 0, 2 do
      local far, lines = ring + 1, spot.lines
      local first = ring * 4

      Lay(lines[first + 1], left - far, top + ring, right + far, top + far)
      Lay(lines[first + 2], left - far, bottom - far, right + far, bottom - ring)
      Lay(lines[first + 3], left - far, bottom - ring, left - ring, top + ring)
      Lay(lines[first + 4], right + ring, bottom - ring, right + far, top + ring)
    end

    spot.way, spot.x, spot.y = way, x, y
    Show(spot.front, way)

    if way then
      spot.hand:SetTexCoord(unpack(TURNS[way]))
    end

    spot:Show()
  end

  -- The small window

  -- Finds a place for it next to the thing, where all of it is on the screen. Returns its corner at the top left, and the way the hand points.
  local function Beside(left, bottom, right, top)
    local wide, high = bubble:GetWidth(), bubble:GetHeight()
    local screen, tall = UIParent:GetWidth(), UIParent:GetHeight()
    local x, y = (left + right) / 2, (bottom + top) / 2
    local flat = right - left > 380
    local sky = select(4, Place(own.window(PageOf(walk.steps[walk.at])))) - Top()       -- the title and the buttons at the top stay free

    for _, way in ipairs(flat and { "up", "left", "right", "down" } or { "left", "right", "up", "down" }) do
      local at, low

      if way == "left" then
        at, low = right + GAP, y - high / 2
      elseif way == "right" then
        at, low = left - GAP - wide, y - high / 2
      elseif way == "up" then
        at, low = x - wide / 2, bottom - GAP - high
      else
        at, low = x - wide / 2, top + GAP
      end

      if way == "left" or way == "right" then
        low = max(EDGE, min(top <= sky + 4 and sky - high or tall - EDGE - high, low))
      else
        at = max(EDGE, min(screen - EDGE - wide, at))
      end

      if at >= EDGE and at + wide <= screen - EDGE and low >= EDGE and low + high <= tall - EDGE then
        return at, low + high, way
      end
    end

    -- no room anywhere: on top of the thing, in its lower corner
    return max(EDGE, min(screen - EDGE - wide, right - wide - 12)), max(EDGE + high, bottom + 12 + high), nil
  end

  -- where the tip of the hand goes
  local function Tip(way, left, bottom, right, top)
    local half = HAND / 2 + 4

    if way == "left" then
      return right + half, (bottom + top) / 2
    elseif way == "right" then
      return left - half, (bottom + top) / 2
    elseif way == "up" then
      return (left + right) / 2, bottom - half
    end

    return (left + right) / 2, top + half
  end

  -- a step without which nothing after it works, and it isn't done yet
  local function Waits(step)
    return step.wait and not step.done() or false
  end

  -- what the small window says. off: see Target
  local function Write(off)
    local step, steps = walk.steps[walk.at], walk.steps
    local note = off == "page" and format(Speak("You've gone to another page. Click on %s at the left to go on."), Speak(own.title(PageOf(step)) or "it")) or off == "empty" and not Waits(step) and
      Speak(step.wait and DONE or EMPTY) or nil

    note = walk.cheer and GREEN .. Speak("That's it!") .. "|r" or note and ORANGE .. note .. "|r" or Waits(step) and GOLD .. Speak(WAIT) .. "|r" or step.done and GOLD .. Speak(DO) .. "|r" or ""
    bubble.title:SetText(Speak(step.title))
    bubble.text:SetText(type(step.text) == "function" and step.text() or Speak(step.text))
    bubble.note:SetText(note)
    bubble.count:SetText(format(Speak("%d of %d"), walk.at, #steps))
    bubble.before.words:SetText(Speak("Go back"))
    bubble.before:Usable(walk.at > 1)
    bubble.after.words:SetText(Speak(walk.at < #steps and "Next" or "Done"))
    bubble.after:Usable(not Waits(step))

    local high = 14 + bubble.title:GetHeight() + 7

    bubble.text:ClearAllPoints()
    bubble.text:SetPoint("TOPLEFT", 14, -high)
    high = high + bubble.text:GetHeight() + 9
    bubble.note:ClearAllPoints()
    bubble.note:SetPoint("TOPLEFT", 14, -high)
    bubble:SetHeight(high + (note ~= "" and bubble.note:GetHeight() + 9 or 0) + 36)
  end

  -- shows all of it where it belongs. Only does something when anything has changed.
  local function Draw()
    local step = walk.steps[walk.at]
    local what, off, parts = Target(step)
    local left, bottom, right, top = Place(what)

    if not left then
      return parts, off
    end

    local state = format("%d/%s/%s/%s/%d/%d/%d/%d", walk.at, off or "", walk.cheer and "met" or "", Waits(step) and "waits" or "", left, bottom, right, top)

    if walk.shown ~= state then
      walk.shown = state
      left, bottom, right, top = left - 3, bottom - 3, right + 3, top + 3
      Write(off)

      local x, y, way = Beside(left, bottom, right, top)

      if not bubble.moved then
        bubble:ClearAllPoints()
        bubble:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
      end

      if way then
        Light(left, bottom, right, top, way, Tip(way, left, bottom, right, top))
      else
        Light(left, bottom, right, top)
      end
    end

    return parts, off
  end

  -- on to a step, and after the last one it's over
  local function Enter(at)
    local step = walk.steps[at]

    if not step then
      local tour = walk.tour

      own.seen()[tour.name] = true
      Walk:Stop()

      return own.done and own.done(tour)
    end

    walk.at, walk.cheer, walk.shown, bubble.moved = at, nil, nil, nil

    if not own.shows(PageOf(step)) then
      own.go(PageOf(step))
    end

    if step.start then
      step.start()
    end

    walk.before = own.parts(PageOf(step)) or {}
    walk.met = step.done and step.done(walk.before, walk.before) or false
    Draw()
  end

  local function Tick()
    local window = own.window(PageOf(walk.steps[walk.at]))

    -- a tour through many windows doesn't mind when somebody closes one of them
    if walk.tour.roams and (not window or not window:IsVisible()) then
      return
    elseif not window or not window:IsVisible() then
      walk.away = walk.away or GetTime()
      pausing = true
      bubble:Hide()
      pausing = false

      if GetTime() - walk.away > AWAY then
        Walk:Stop()
      end

      return
    elseif walk.away then
      walk.away, walk.shown = nil, nil
      bubble:Show()
    end

    local parts, off = Draw()
    local step = walk.steps[walk.at]

    if walk.cheer then
      if GetTime() - walk.cheer > CHEER then
        Enter(walk.at + 1)
      end
    elseif step.done and parts and (off ~= "page" or step.anywhere) then
      local met = step.done(parts, walk.before) or false

      -- only what happens while the step is open counts, or nobody could go back to it
      if met and not walk.met then
        walk.cheer = GetTime()
        PlaySound("igMainMenuOptionCheckBoxOn")
      end

      walk.met = met
    end
  end

  local function Build()
    bubble = Popup(own.name .. "Walk", WIDE, 140, "FULLSCREEN_DIALOG")
    bubble.title = Text(bubble, "GameFontNormal", 14, -14, WIDE - 50)
    bubble.text = Text(bubble, "GameFontHighlightSmall", 14, -36, WIDE - 28)
    bubble.text:SetSpacing(2)
    bubble.note = Text(bubble, "GameFontHighlightSmall", 14, -80, WIDE - 28)
    bubble.count = Text(bubble, "GameFontDisableSmall", 14, 0, 80)
    bubble.count:ClearAllPoints()
    bubble.count:SetPoint("BOTTOMLEFT", 14, 15)
    bubble.before = Push(bubble, "Back", 70, 22, false, function() Enter(walk.at - 1) end)
    bubble.before:SetPoint("BOTTOMRIGHT", -92, 9)
    bubble.after = Push(bubble, "Next", 78, 22, true, function() Enter(walk.at + 1) end)
    bubble.after:SetPoint("BOTTOMRIGHT", -10, 9)
    Cross(bubble, own.art)
    bubble:SetScript("OnHide", function()
      if walk and not pausing then
        Walk:Stop()
      end
    end)
    BuildSpot()
    ticker = CreateFrame("Frame")
    ticker:Hide()
    ticker.clock = 0
    ticker:SetScript("OnUpdate", function(self, elapsed)
      self.clock = self.clock + elapsed

      if self.clock > 0.1 then
        self.clock = 0

        if walk then
          Tick()
        end
      end
    end)
  end

  local function Tour(name)
    for _, tour in ipairs(own.tours) do
      if tour.name == name then
        return tour
      end
    end
  end

  -- the tour that's meant for a page, the first one in the list
  function Walk:For(page)
    for _, tour in ipairs(own.tours) do
      if tour.page == page then
        return tour
      end
    end
  end

  -- the steps that make sense right now
  local function Steps(tour)
    local steps = {}

    for _, step in ipairs(tour.steps) do
      if not (step.skip and step.skip()) then
        steps[#steps + 1] = step
      end
    end

    return steps
  end

  -- somebody knows that it's there
  local function Known(tour)
    if tour then
      own.seen()["?" .. tour.name] = true
    end

    for _, dot in pairs(dots) do
      if not tour or dot.key == "?" .. tour.name then
        dot:Hide()
      end
    end
  end

  -- starts one of them
  function Walk:Start(name)
    local tour = Tour(name)

    if not tour then
      return false
    elseif walk then
      Walk:Stop()
    end

    if tour.run then
      Known(tour)

      if menu then
        menu:Hide()
      end

      tour.run()

      return true
    end

    Known(tour)

    if menu then
      menu:Hide()
    end

    if not own.shows(tour.page) then
      own.go(tour.page)
    end

    walk = { tour = tour, steps = Steps(tour), at = 1 }

    if not bubble then
      Build()
    end

    bubble:Show()
    ticker:Show()
    Enter(1)

    return true
  end

  -- The list of all of them, with the steps of each to read

  local function Refresh()
    local tour, lines = menu.chosen, {}

    for index, step in ipairs(tour.steps and Steps(tour) or {}) do
      lines[index] = format("%s%d.|r  %s", GOLD, index, Speak(step.title))
    end

    lines[1] = lines[1] or Speak(tour.about)

    for index, row in ipairs(menu.rows) do
      local one = own.tours[index]

      Show(row.on, one == tour)
      row.words:SetText(Speak(one.title))
      row.words:SetTextColor(1, one == tour and 0.85 or 0.95, one == tour and 0.5 or 0.88)
      row.seen:SetText(own.seen()[one.name] and GREEN .. Speak("seen") .. "|r" or "")
    end

    menu.name:SetText(Speak(tour.title))
    menu.steps:SetText(table.concat(lines, "\n"))
    menu.title:SetText(Speak("What do you want to see?"))
    menu.go.words:SetText(Speak("Walk me through it"))
    menu.shut.words:SetText(Speak("Close"))
  end

  local function BuildMenu()
    local most = 0

    for _, tour in ipairs(own.tours) do
      most = max(most, #(tour.steps or {}))
    end

    local high = max(#own.tours * ROW + 8, most * 13 + 48)

    menu = Popup(own.name .. "Walkthrough", 578, high + 102, "DIALOG")
    menu:SetPoint("CENTER")
    menu.title = Text(menu, "GameFontNormalLarge", 18, -16, 440)
    Cross(menu, own.art)

    local left, right = CreateFrame("Frame", nil, menu), CreateFrame("Frame", nil, menu)

    for _, one in ipairs({ { left, 16, 256 }, { right, 280, 282 } }) do
      one[1]:SetPoint("TOPLEFT", one[2], -46)
      one[1]:SetWidth(one[3])
      one[1]:SetHeight(high)
      Fill(one[1], "sunk", nil, 6)
    end

    menu.rows = {}

    for index, tour in ipairs(own.tours) do
      local row = CreateFrame("Button", nil, left)

      row:SetPoint("TOPLEFT", 1, -4 - (index - 1) * ROW)
      row:SetWidth(254)
      row:SetHeight(ROW)
      row.on = Fill(row, "raised", nil, 4)
      Fill(row, "veil", nil, 4, "HIGHLIGHT")
      row.words = Text(row, "GameFontHighlightSmall", 9, -4, 202)
      row.words:SetHeight(12)
      row.seen = Text(row, "GameFontHighlightSmall", 210, -4, 38)
      row:SetScript("OnClick", function()
        menu.chosen = tour
        Refresh()
      end)
      menu.rows[index] = row
    end

    menu.name = Text(right, "GameFontNormal", 12, -11, 256)
    menu.steps = Text(right, "GameFontHighlightSmall", 12, -33, 260)
    menu.steps:SetSpacing(1)
    menu.go = Push(menu, "", 170, 26, true, function() Walk:Start(menu.chosen.name) end)
    menu.go:SetPoint("TOPLEFT", 280, -high - 60)
    menu.shut = Push(menu, "", 106, 26, false, function() menu:Hide() end)
    menu.shut:SetPoint("TOPLEFT", 456, -high - 60)
  end

  -- shows the list. The one for the page that you're on is picked already.
  function Walk:Menu(page)
    if walk then
      Walk:Stop()
    end

    if not menu then
      BuildMenu()
    end

    Known(Walk:For(page))
    menu.chosen = Walk:For(page) or own.tours[1]
    Refresh()
    menu:Show()
  end

  -- No bubble and no question: a small golden dot at the corner of the button for the walkthroughs, until that's been pressed, or until its page has been opened three times. Call it whenever a page opens.
  function Walk:Offer(page, button)
    local tour = Walk:For(page)
    local key = tour and "?" .. tour.name
    local asked = own.seen()

    if not button or not button:IsVisible() then
      return
    end

    local dot = dots[button]

    -- true is from the time when a bubble asked that, and it's what a pressed button leaves here
    if not tour or asked[tour.name] or asked[key] == true or walk then
      if dot then
        dot:Hide()
      end

      return
    elseif dot and dot:IsShown() and dot.key == key then
      return                            -- it hasn't been closed since
    end

    local times = (tonumber(asked[key]) or 0) + 1

    if times > VISITS then
      asked[key] = true

      if dot then
        dot:Hide()
      end

      return
    end

    asked[key] = times

    if not dot then
      dot = CreateFrame("Frame", nil, button)
      dot:SetWidth(DOT)
      dot:SetHeight(DOT)
      dot:SetPoint("CENTER", button, "TOPRIGHT", -3, -3)
      dot:SetFrameLevel(button:GetFrameLevel() + 2)

      local art = dot:CreateTexture(nil, "OVERLAY")

      art:SetTexture(own.art .. "Dot")
      art:SetAllPoints()
      Skin.Fill(art, "gold")
      -- the next time that its window opens counts again
      dot:SetScript("OnHide", dot.Hide)
      dots[button] = dot
    end

    dot.key = key
    dot:Show()
  end

  -- for the tooltip of that button: does it have the dot right now?
  function Walk:IsNew(button)
    return dots[button] ~= nil and dots[button]:IsShown() and true or false
  end

  return Walk
end
