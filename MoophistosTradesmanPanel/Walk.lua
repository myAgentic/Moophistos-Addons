-- The walkthrough: Moophisto takes you through a job step by step, in the real window. Everything but the thing to click goes dark, a hand
-- points at it, and a small window says what to do. When you've done it, the next step comes by itself. What there is to learn is in
-- Tours.lua.

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local cos, max, min, sin = math.cos, math.max, math.min, math.sin
local format = string.format

local ART = "Interface\\AddOns\\" .. ADDON .. "\\"
local WIDE = 306                        -- the small window
local HAND = 44
local GAP = HAND + 10                   -- between the thing and the small window, for the hand
local EDGE = 8                          -- to the edge of the screen
local TOP = 36                          -- the top of the panel stays bright, that's where he sits
local CHEER = 0.9                       -- seconds between a step that's done and the next one
local AWAY = 300                        -- so long the panel may be closed, for example on the way to an auctioneer

local menu, bubble, spot, ticker
local walk                              -- what is going on: { tour, steps, at, before, met, cheer, away, shown }
local pausing = false                   -- the small window goes away, but it isn't over

function TP.Walking()
  return walk and walk.tour.name or nil, walk and walk.at or nil
end

-- Where something is: left, bottom, right, top. what: a frame, several of them, or { frame, x, y, width, height } for a piece of one. nil when
-- it doesn't show.
local function Place(what)
  if not what then
    return nil
  elseif what.GetLeft then
    if what:IsVisible() and what:GetLeft() then
      return what:GetLeft(), what:GetBottom(), what:GetRight(), what:GetTop()
    end

    return nil
  elseif type(what[2]) == "number" then
    local frame, x, y, wide, high = unpack(what)
    local left, top = frame:GetLeft(), frame:GetTop()

    if not frame:IsVisible() or not left then
      return nil
    end

    return left + x, top + y - high, left + x + wide, top + y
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

-- what the step is about, and whether it's something else for now: "page" when another page shows, "empty" when there's nothing to see yet
local function Target(step)
  local parts = TP.Parts(step.page)

  if TP.Current() ~= step.page then
    return parts.line, "page", parts
  end

  for _, name in ipairs(step.at) do
    if Place(parts[name]) then
      return parts[name], nil, parts
    end
  end

  return parts.page, "empty", parts
end

local function Stop()
  walk = nil
  ticker:Hide()
  spot:Hide()
  bubble:Hide()
  TP.Watch(nil)
end

-- The light

-- which corner of the picture goes where, so that the hand points another way
local TURNS = { up = { 0, 0, 0, 1, 1, 0, 1, 1 }, down = { 1, 1, 1, 0, 0, 1, 0, 0 }, left = { 1, 0, 0, 0, 1, 1, 0, 1 }, right = { 0, 1, 1, 1, 0, 0, 1, 0 } }

local function BuildSpot()
  spot = CreateFrame("Frame", nil, TradesmanPanelWindow)
  spot:SetAllPoints()
  spot:SetFrameLevel(TradesmanPanelWindow:GetFrameLevel() + 40)         -- above all of the panel, and below the small windows
  spot:Hide()
  spot.dark, spot.lines, spot.clock = {}, {}, 0

  for index = 1, 4 do
    spot.dark[index] = spot:CreateTexture(nil, "BACKGROUND")
    spot.dark[index]:SetTexture(0.02, 0.015, 0.03, 0.62)
  end

  for index = 1, 12 do
    spot.lines[index] = spot:CreateTexture(nil, "ARTWORK")
    MooSkin.Fill(spot.lines[index], "gold", ({ 0.95, 0.4, 0.15 })[math.ceil(index / 4)])
  end

  spot.front = CreateFrame("Frame", nil, spot)
  spot.front:SetFrameLevel(spot:GetFrameLevel() + 2)
  spot.front:SetWidth(HAND)
  spot.front:SetHeight(HAND)
  spot.hand = spot.front:CreateTexture(nil, "OVERLAY")
  spot.hand:SetTexture(ART .. "Hand")
  spot.hand:SetAllPoints()
  spot:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    local alpha, step = 0.7 + 0.3 * cos(self.clock * 4), 4 + 4 * sin(self.clock * 5)

    for _, line in ipairs(self.lines) do
      line:SetAlpha(alpha)
    end

    if self.way then
      self.front:ClearAllPoints()
      self.front:SetPoint("CENTER", UIParent, "BOTTOMLEFT", self.x + (self.way == "left" and step or self.way == "right" and -step or 0),
        self.y + (self.way == "down" and step or self.way == "up" and -step or 0))
    end
  end)
end

-- a piece of the panel's window, or nothing when there is nothing left of it
local function Fill(texture, left, bottom, right, top)
  UI.Show(texture, right - left > 0.5 and top - bottom > 0.5)
  texture:ClearAllPoints()
  texture:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
  texture:SetWidth(max(1, right - left))
  texture:SetHeight(max(1, top - bottom))
end

-- everything goes dark but that. x and y: where the hand points, way: up, down, left or right, or nil without a hand
local function Light(left, bottom, right, top, way, x, y)
  local l, b, r, t = Place(TradesmanPanelWindow)
  local dark = spot.dark

  t = t - TOP

  local low, high = max(b, min(t, bottom)), max(b, min(t, top))
  local from, to = max(l, left), min(r, right)

  Fill(dark[1], l, high, r, t)
  Fill(dark[2], l, b, r, low)
  Fill(dark[3], l, low, from, high)
  Fill(dark[4], to, low, r, high)

  for ring = 0, 2 do
    local far, lines = ring + 1, spot.lines
    local first = ring * 4

    Fill(lines[first + 1], left - far, top + ring, right + far, top + far)
    Fill(lines[first + 2], left - far, bottom - far, right + far, bottom - ring)
    Fill(lines[first + 3], left - far, bottom - ring, left - ring, top + ring)
    Fill(lines[first + 4], right + ring, bottom - ring, right + far, top + ring)
  end

  spot.way, spot.x, spot.y = way, x, y
  UI.Show(spot.front, way)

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
  local sky = select(4, Place(TradesmanPanelWindow)) - TOP              -- Moophisto and the buttons at the top stay free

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

local function Words(what)
  if type(what) == "function" then
    return what()
  end

  return what
end

local EMPTY = "There's nothing to see here yet. It shows up as soon as there is something."
local DONE = "That's done already. Press Next."
local DO = "Do it now, and I go on by myself. Or press Next."
local WAIT = "I wait for that, for five minutes. The cross ends this."

-- a step without which nothing after it works, and it isn't done yet
local function Waits(step)
  return step.wait and not step.done() or false
end

-- what the small window says. off: see Target
local function Write(off)
  local step, steps = walk.steps[walk.at], walk.steps
  local parts = TP.Parts(step.page)
  local note = off == "page" and format("You've gone to another page. Click on %s at the left to go on.", parts.title or "it")
    or off == "empty" and not Waits(step) and (step.wait and DONE or EMPTY) or nil

  note = walk.cheer and UI.GREEN .. "That's it!|r" or note and UI.ORANGE .. note .. "|r" or Waits(step) and UI.GOLD .. WAIT .. "|r"
    or step.done and UI.GOLD .. DO .. "|r" or ""
  bubble.title:SetText(step.title)
  bubble.text:SetText(Words(step.text))
  bubble.note:SetText(note)
  bubble.count:SetText(format("%d of %d", walk.at, #steps))
  UI.Enable(bubble.before, walk.at > 1)
  bubble.after:SetText(walk.at < #steps and "Next" or "Done")
  UI.Enable(bubble.after, not Waits(step))

  local high = 14 + bubble.title:GetHeight() + 6

  bubble.text:ClearAllPoints()
  bubble.text:SetPoint("TOPLEFT", 14, -high)
  high = high + bubble.text:GetHeight() + 8
  bubble.note:ClearAllPoints()
  bubble.note:SetPoint("TOPLEFT", 14, -high)
  bubble:SetHeight(high + (note ~= "" and bubble.note:GetHeight() + 8 or 0) + 36)
end

-- shows all of it where it belongs. Only does something when anything has changed.
local function Show()
  local step = walk.steps[walk.at]
  local what, off, parts = Target(step)
  local left, bottom, right, top = Place(what)

  if not left then
    return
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

    TP.Watch((left + right) / 2, (bottom + top) / 2)
  end

  return parts, off
end

-- on to a step, and after the last one it's over
local function Enter(at)
  local step = walk.steps[at]

  if not step then
    TP.opt.walked[walk.tour.name] = true
    Stop()

    return TP.Happy()
  end

  walk.at, walk.cheer, walk.shown, bubble.moved = at, nil, nil, nil

  if not TP.Shows(step.page) then
    TP.Go(step.page)
  end

  if step.start then
    TP.Safe(step.start)
  end

  walk.before = TP.Parts(step.page)
  walk.met = step.done and step.done(walk.before, walk.before) or false
  Show()
end

local function Tick()
  if not TP.Visible() then
    -- the panel is closed, perhaps on the way to an auctioneer
    walk.away = walk.away or GetTime()
    pausing = true
    bubble:Hide()
    pausing = false

    if GetTime() - walk.away > AWAY then
      Stop()
    end

    return
  elseif walk.away then
    walk.away, walk.shown = nil, nil
    bubble:Show()
  end

  local parts, off = Show()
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
  bubble = UI.Popup("TradesmanPanelWalk", WIDE, 140, "", nil, true)     -- it has a light of its own
  bubble.title:SetFontObject(MooSize.Font("GameFontNormal"))
  bubble.title:ClearAllPoints()
  bubble.title:SetPoint("TOPLEFT", 14, -14)
  bubble.title:SetWidth(WIDE - 50)
  bubble.text = UI.Label(bubble, "GameFontHighlightSmall", 14, -36, WIDE - 28)
  bubble.note = UI.Label(bubble, "GameFontHighlightSmall", 14, -80, WIDE - 28)
  bubble.count = UI.Label(bubble, "GameFontDisableSmall", 0, 0, 80)
  bubble.count:ClearAllPoints()
  bubble.count:SetPoint("BOTTOMLEFT", 14, 14)
  bubble.before = UI.Back(bubble, 0, 0, 70, function() Enter(walk.at - 1) end)
  bubble.before:ClearAllPoints()
  bubble.before:SetPoint("BOTTOMRIGHT", -92, 9)
  bubble.after = UI.Push(bubble, "Next", 0, 0, 78, function() Enter(walk.at + 1) end)
  bubble.after:ClearAllPoints()
  bubble.after:SetPoint("BOTTOMRIGHT", -10, 9)
  bubble:SetScript("OnDragStart", function(self)
    self.moved = true
    self:StartMoving()
  end)
  bubble:SetScript("OnHide", function()
    if walk and not pausing then
      Stop()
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

      if walk and not TP.Safe(Tick) and walk then
        Stop()
      end
    end
  end)
end

local function Tour(name)
  for _, tour in ipairs(TP.TOURS) do
    if tour.name == name then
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

-- Somebody new gets a golden dot on "Walkthrough", and nothing opens by itself. It goes when that's pressed, when the walkthrough of the page is started, or when the page has been opened three times.

local VISITS = 3
local dot, offering                     -- the dot, and the page that it's there for

local function Offered(page)
  for _, tour in ipairs(TP.TOURS) do
    if tour.page == page then
      TP.opt.offered[tour.name] = true
    end
  end

  if dot then
    dot:Hide()
  end

  offering = nil
end

function TP.IsNew()
  return dot and dot:IsShown() and true or false
end

-- a page has come up
function TP.ShowDot(page)
  local tour

  for _, one in ipairs(TP.TOURS) do
    tour = tour or one.page == page and one or nil
  end

  if offering == page then
    return
  end

  offering = page

  local times = tour and TP.opt.offered[tour.name] or 0
  local on = TP.opt.guide and tour and not walk and times ~= true and not TP.opt.walked[tour.name] and times < VISITS

  if on then
    TP.opt.offered[tour.name] = times + 1
  end

  if on and not dot then
    dot = CreateFrame("Frame", nil, TradesmanPanelWindow.walk)
    dot:SetWidth(6)
    dot:SetHeight(6)
    dot:SetPoint("CENTER", TradesmanPanelWindow.walk, "TOPRIGHT", -3, -3)
    dot:SetFrameLevel(TradesmanPanelWindow.walk:GetFrameLevel() + 2)
    UI.Art(dot, "Dot", 0, 0, 6, 6, "OVERLAY", "gold")
  end

  if dot then
    UI.Show(dot, on)
  end
end

-- starts one of the walkthroughs
function TP.Walk(name)
  local tour = Tour(name)

  if not tour then
    return
  elseif walk then
    Stop()
  end

  Offered(tour.page)

  walk = { tour = tour, steps = Steps(tour), at = 1 }
  TP.CloseGuide()
  TP.GatherPages()                      -- it points at things in the big window
  TP.CloseShopping()                    -- it would lie on top of the things to click

  if not TP.Visible() then
    TP.Go(walk.steps[1].page)
  end

  if not bubble then
    Build()
  end

  if menu then
    menu:Hide()
  end

  bubble:Show()
  ticker:Show()
  Enter(1)
end

-- The menu: what do you want to do? And the steps of each, to read.

local function Refresh()
  local tour = menu.chosen
  local lines = {}

  for index, step in ipairs(Steps(tour)) do
    lines[index] = format("%s%d.|r  %s", UI.GOLD, index, step.title)
  end

  menu.list.selected = tour
  menu.list:Set(TP.TOURS)
  menu.name:SetText(tour.title)
  menu.steps:SetText(table.concat(lines, "\n"))
end

local function BuildMenu()
  -- as high as the list needs it
  local high = #TP.TOURS * 18

  menu = UI.Popup("TradesmanPanelWalkthrough", 540, high + 130, "")
  menu.title:ClearAllPoints()
  menu.title:SetPoint("TOPLEFT", 20, -48)
  menu.title:SetText("What do you want to do?")
  menu.list = UI.List(menu, 14, -76, 216, #TP.TOURS, 18, { { 24, 146 }, { 172, 38, "RIGHT" } }, function(row, tour)
    UI.Picture(row.icon, tour.icon)
    row.text[1]:SetText(tour.title)
    row.text[2]:SetText(TP.opt.walked[tour.name] and UI.GREEN .. "seen|r" or "")
  end, function(tour)
    menu.chosen = tour
    Refresh()
  end)

  local box = UI.Box(menu, 242, -76, 284, high, 0.5)

  menu.name = UI.Label(box, "GameFontNormal", 14, -12, 256)
  menu.steps = UI.Label(box, "GameFontHighlightSmall", 14, -32, 262)
  menu.go = UI.Push(menu, "Walk me through it", 242, -high - 90, 170, function() TP.Walk(menu.chosen.name) end)
  menu.about = UI.Quiet(UI.Push(menu, "What's this page?", 418, -high - 90, 108, function()
    menu:Hide()
    TP.Guide()
  end))
  UI.Tip(menu.about, "What's this page?", "Explains the page that you're on. A click on Moophisto does the same, and /mtp help.")
  UI.Label(menu, "GameFontDisableSmall", 16, -high - 88, 214):SetText("I only show you around. Nothing is bought or sold without your click.")
  menu.face = UI.Face(menu, 300, 0, "HIGH")
  menu:SetScript("OnShow", function(self)
    self.face:Fit()
    TP.FaceIsOn(self, true)
  end)
  menu:SetScript("OnHide", function(self) TP.FaceIsOn(self, false) end)
end

-- Shows the menu. The walkthrough for a page, or for the one that you're on, is picked already.
function TP.Walkthrough(page)
  page = page or TP.Current()

  if not menu then
    BuildMenu()
  end

  if walk then
    Stop()
  end

  TP.CloseGuide()
  Offered(TP.Current())
  menu.chosen = TP.TOURS[1]

  for _, tour in ipairs(TP.TOURS) do
    if tour.page == page then
      menu.chosen = tour
      break
    end
  end

  Refresh()
  menu:Show()
end
