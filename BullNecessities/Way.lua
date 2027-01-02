-- The way to a window, with Moophisto's hand: /bull way Skill tree, Endless. He points at what to click next, and goes on as soon as you've clicked it, until you're there. You do each click yourself.
-- Such a line can be given to somebody to paste, and /bull go with the same words just opens the window. Which windows there are, and what they're called, is in LinkTo.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, To = BN.UI, BN.LinkTo
local max, min, sin = math.max, math.min, math.sin

local HAND = 44
local WIDE = 230
local EDGE = 6
local PATIENT = 90                      -- seconds without a step, and then it's over
local STUCK = 1                         -- seconds after a click that hasn't led on
local THERE = 4                         -- so long he's happy about being there
-- which corner of the picture goes where, so that the hand points another way (as in Walk.lua)
local UP, DOWN = { 0, 0, 0, 1, 1, 0, 1, 1 }, { 1, 1, 1, 0, 0, 1, 0, 0 }

local Way = {}

BN.Guided = Way

local going                             -- { one, til, at = what he points at, there }
local hand, note, ring
local heard = {}                        -- the buttons whose clicks he hears

-- What to click next: a frame and the words for it. true: you're there. nil: there's nothing to point at.
local function Next(one)
  local page, tab = one.page, one.tab or one.view
  local words = one.tabWords or tab and To.TabWords(page, tab)

  if BN.WindowOf(page) then
    local button = tab and To.TabButton(page, tab)
    local at = tab and BN.PageOf(page).at

    if not tab or at and at() == tab then
      return true
    elseif not button or not button:IsVisible() then
      return nil
    end

    return button, BN.Speak("There the tab: %s", BN.Tongue(words or ""))
  elseif BN.WindowOf(page, true) then
    return nil
  end

  local door = To.INSIDE[page] or page
  local parts = BN.Parts(door) or {}

  if page == "settings" then
    for _, other in ipairs(BN.AllPages()) do
      local wheel = BN.WindowOf(other.name) and BN.Parts(other.name).wheel

      if wheel and wheel:IsVisible() then
        return wheel, BN.Tongue("The gear at the top of every window opens the settings.")
      end
    end

    return nil
  end

  for _, other in ipairs(BN.MOREWINDOWS) do
    if other[1] == page then
      local dots = parts.dots

      -- its list is open: then the line in there
      if dots and UI.MenuOf(dots) then
        for _, row in ipairs(_G.BullNecessitiesMenu.rows) do
          if row:IsVisible() and row.option and row.option[1] == page then
            return row, BN.Tongue(other[2])
          end
        end
      end

      return dots and dots:IsVisible() and dots or nil, BN.Speak("The three dots at the end of the bar of modules, and there: %s", BN.Tongue(other[2]))
    end
  end

  -- the button is in another window, and that one is open already
  if door ~= page and BN.WindowOf(door) then
    return nil
  end

  -- Spot knows both bars and where the tabs are now. When the bar is folded up, it's the button that opens it, and after that click he asks again
  local Spot = BN.Modules.Spot or BN.Modules.TabOf
  local button, folded = Spot(door)

  if folded == "folded" then
    return button, BN.Speak("In the bar of modules: %s", BN.Tongue(BN.PageOf(door).title or one.title or one.words))
  end

  local line = parts.line or parts.menu and BN.opt.overview and BN.PageOf(door).tab

  button = button or line and line:IsVisible() and line or nil

  return button, BN.Speak("In the bar of modules: %s", BN.Tongue(BN.PageOf(door).title or one.title or one.words))
end

local function Build()
  hand = CreateFrame("Frame", nil, UIParent)
  hand:SetWidth(HAND)
  hand:SetHeight(HAND)
  hand:SetFrameStrata("TOOLTIP")
  hand.art = hand:CreateTexture(nil, "OVERLAY")
  hand.art:SetTexture(BN.ART .. "Point")
  hand.art:SetAllPoints()
  hand.clock = 0

  ring = CreateFrame("Frame", nil, UIParent)
  ring:SetFrameStrata("TOOLTIP")
  ring.glow = ring:CreateTexture(nil, "OVERLAY")
  ring.glow:SetTexture(1, 0.78, 0.3, 0.4)
  ring.glow:SetBlendMode("ADD")
  ring.glow:SetAllPoints()

  note = CreateFrame("Frame", "BullNecessitiesWay", UIParent)
  note:SetFrameStrata("TOOLTIP")
  note:SetWidth(WIDE)
  note:SetHeight(50)
  note:EnableMouse(true)
  UI.Fill(note, 0.12, 0.09, 0.15, 0.98)
  UI.Edge(note, 0.9)
  note.title = UI.Label(note, "GameFontHighlight", 10, -8, WIDE - 40)
  note.title:SetTextColor(1, 0.85, 0.5)
  note.text = UI.Label(note, "GameFontHighlightSmall", 10, -26, WIDE - 20)
  note.cross = UI.Button(note, "x", WIDE - 26, -6, 18, function() Way.Stop() end, "plain", 18)

  for _, frame in ipairs({ ring, hand, note }) do
    frame:SetFrameLevel(100)            -- above the lists, which are as far up
  end

  UI.Escape("BullNecessitiesWay")
  note:SetScript("OnHide", function() Way.Stop() end)
  hand:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if going then
      BN.Safe(Way.Look)
    end
  end)
  hand:Hide()
  ring:Hide()
  note:Hide()
end

function Way.Stop()
  going = nil

  if note then
    hand:Hide()
    ring:Hide()
    note:Hide()
  end
end

-- what he points at right now, for the checks
function Way.At()
  return going and going.at or nil, going and going.there and true or false, note
end

local function Write(title, text)
  note.title:SetText(title)
  note.text:SetText(text)
  note:SetHeight(max(40, 34 + (note.text:GetHeight() or 12)))
end

-- the hand above or below it, where there's more room, and the words at the other end of the hand
local function Put(what)
  local left, low, right, top = MooSize.Rect(what)

  if not left then
    return
  end

  local tall, screen = UIParent:GetHeight(), UIParent:GetWidth()
  local middle, above = (left + right) / 2, tall - top > low
  local step = 5 + 5 * sin(hand.clock * 5)
  local y = above and top + HAND / 2 + 2 + step or low - HAND / 2 - 2 - step
  local x = max(EDGE + WIDE / 2, min(screen - EDGE - WIDE / 2, middle))

  hand.art:SetTexCoord(unpack(above and DOWN or UP))
  hand:ClearAllPoints()
  hand:SetPoint("CENTER", UIParent, "BOTTOMLEFT", middle / MooSize.K(hand), y / MooSize.K(hand))
  ring:ClearAllPoints()
  ring:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (left - 2) / MooSize.K(ring), (low - 2) / MooSize.K(ring))
  ring:SetWidth((right - left + 4) / MooSize.K(ring))
  ring:SetHeight((top - low + 4) / MooSize.K(ring))
  note:ClearAllPoints()
  note:SetPoint(above and "BOTTOM" or "TOP", UIParent, "BOTTOMLEFT", x / MooSize.K(note), (above and top + HAND + 14 or low - HAND - 14) / MooSize.K(note))
end

function Way.Look()
  local now = GetTime()

  if going.there then
    if now > going.there then
      Way.Stop()
    end

    return
  end

  local at, words = Next(going.one)

  if at == true then
    going.at, going.there = nil, now + THERE
    hand:SetAlpha(0)
    ring:Hide()
    Write(going.one.words, BN.Tongue("Here you are!"))
    PlaySound("igMainMenuOptionCheckBoxOn")
  elseif not at or going.at == at and going.clicked and now - going.clicked > STUCK then
    -- nothing to point at, like a bar that's hidden, or a module that's off, or the click led somewhere else: then it opens by itself, with the note of how to get there
    local one = going.one

    Way.Stop()
    To.Open(one.words)
  elseif now > going.til then
    Way.Stop()
  else
    if going.at ~= at then
      going.at, going.til, going.clicked = at, now + PATIENT, nil

      if not heard[at] then
        heard[at] = true
        at:HookScript("OnClick", function(self)
          if going and going.at == self then
            going.clicked = GetTime()
          end
        end)
      end

      Write(going.one.words, words)
    end

    Put(at)
  end
end

function Way.Show(words)
  local one = To.Find(words)

  Way.Stop()
  To.Close()

  -- only windows and settings have a way, everything else just opens
  if not one or not one.page or one.kind ~= "page" and one.kind ~= "set" then
    return To.Open(words)
  end

  if not note then
    Build()
  end

  going = { one = one, til = GetTime() + PATIENT }
  hand:SetAlpha(1)
  hand:Show()
  ring:Show()
  note:Show()
  Way.Look()
end
