-- The very first start: one window with one question, "What do you want to do?" (Moophisto's order, January 1, 2027). The answer brings the modules for that, see Activity.lua, and the others rest until they're
-- needed. Nobody knows the names of the modules yet, so nobody has to tick them: the settings have all of them. And two ticks for those who want things explained, see School.lua. It's there again with /bull new,
-- and with a button on the page Moo School.

local _, BN = ...

local UI, School, Activity = BN.UI, BN.School, BN.Activity
local floor = math.floor

local WIDE = 700
local LEFT, GAP = 24, 8                 -- the edge, and the room between two tiles
local EACH = floor((WIDE - 2 * LEFT - 2 * GAP) / 3)
local TILES_AT, TILE = 108, 78          -- where the tiles begin, and how high they are
local TICKS_AT = TILES_AT + 3 * (TILE + GAP) + 52

local window
local picked                            -- the key of what somebody wants to do

local function Finish()
  local first = BN.opt.first
  local cards, new = window.cards.on, window.new.on

  -- first what he wants to do, so that nothing comes up that nobody wants
  Activity.Do(picked)
  -- then the answer, so that closing the window isn't taken for one. All modules that his choice brings are there at once, and the small cards come along the way.
  School.Begin(cards and "bit" or "off", cards and new, BN.Copy(School.Likes()))

  if cards then
    School.Full(true)
  end

  window:Hide()

  if cards then
    BN.opt.first = false
    -- not another question right after this one. The one for the tour comes with the next login.
    BN.db.touredAt = time()

    local _, _, open = School.Count()

    if UnitLevel("player") > 2 and open > 0 then
      BN.Card.Hello(open)
    end
  elseif first then
    -- the way it has always been: the tour, and then the first card
    BN.AskTour()
  end
end

-- what comes with the one that's picked, before anything is switched
local function Comes()
  local names = picked and Activity.Brings(picked) or {}

  if not picked then
    return ""
  elseif picked == "everything" then
    return "All modules come at once. That's a lot for the first day."
  end

  return names[1] and BN.Speak("Comes with it: %s", table.concat(names, ", ")) or "Nothing extra comes with it."
end

local function Paint()
  window.tiles:Refresh()
  UI.Show(window.good, picked ~= "level" and UnitLevel("player") < 80)
  window.new:Usable(window.cards.on)
  window.go:Usable(picked ~= nil)
  window.comes:SetText(Comes())
end

local function Build()
  window = UI.Popup("BullNecessitiesEnrol", WIDE, 400)
  window:ClearAllPoints()
  window:SetPoint("CENTER", 0, -20)
  window.face = UI.Face(window, WIDE / 2, 0)
  window.title = UI.Line(window, "GameFontNormalLarge", LEFT, -54, WIDE - 2 * LEFT, "CENTER")
  window.title:SetText("What do you want to do?")
  window.text = UI.Line(window, "GameFontHighlight", LEFT, -78, WIDE - 2 * LEFT, "CENTER")
  MooSkin.Ink(window.text, "soft")
  window.text:SetText("Pick one. You get what you need for it, and the rest stays out of your way.")

  local cross = UI.Button(window, "", WIDE - 32, -10, 22, function() window:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 3, -3, 16, 16, "OVERLAY")
  UI.Tip(cross, "Not now", "You keep what you have. This question is in Moo's Goals, under Activities, whenever you want it.")
  window.tiles = BN.ActivityTiles(window, LEFT, -TILES_AT, EACH, TILE, GAP, function() return picked end, function(key)
    picked = key
    Paint()
  end)

  -- whoever doesn't know yet begins with the first one
  local start = window.tiles.tiles[1]

  start.name:SetWidth(EACH - 52 - 76)
  window.good = MooSkin.Ink(UI.Line(start, "GameFontHighlightSmall", EACH - 84, -17, 74, "RIGHT"), "soft")
  window.good:SetText("Good start")
  window.comes = UI.Line(window, "GameFontHighlightSmall", LEFT, -TICKS_AT + 48, WIDE - 2 * LEFT, "CENTER")
  MooSkin.Ink(window.comes, "ink")
  window.core = UI.Line(window, "GameFontHighlightSmall", LEFT, -TICKS_AT + 31, WIDE - 2 * LEFT, "CENTER")
  MooSkin.Ink(window.core, "soft")
  window.core:SetText("Always there: your chat, builds and rerolls, loot and vendors, the damage meter and your objectives.")
  window.cards = UI.Tick(window, "Explain new things with small cards", LEFT, -TICKS_AT, 310, Paint)
  UI.Tip(window.cards, "Explain new things with small cards", "Each part of Ebonhold in a few sentences, when you run into it. Moo School has all of them to read.")
  window.new = UI.Tick(window, "I'm new to World of Warcraft, too", WIDE / 2, -TICKS_AT, 310, function() end)
  UI.Tip(window.new, "I'm new to World of Warcraft, too", "Then the cards also explain things like talents and the auction house.")
  window.tongues = BN.LanguageChoice(window, LEFT, -TICKS_AT - 32)
  window.go = UI.Button(window, "Let's go", WIDE - LEFT - 200, -TICKS_AT - 28, 200, Finish, "main", 30)
  window:SetHeight(TICKS_AT + 78)
  window:SetScript("OnHide", function()
    -- closed without an answer: everything is there, and /bull new brings it back
    if not School.Mode() and BN.opt.first then
      School.Begin("off")
      BN.AskTour()
    end
  end)
end

function School.Enrol()
  if not window then
    Build()
  end

  -- whoever has never chosen begins with what we'd take: then there's a golden button from the start, and one click is enough
  picked = Activity.Chosen() and Activity.Now() or UnitLevel("player") < 80 and "level" or nil
  window.cards:Set(School.Mode() ~= "off")
  window.new:Set(School.New())
  window.tongues:Refresh()
  window.face:Wear("HatSchool")
  Paint()
  window:Show()
  window:Raise()
end

-- is it on the screen? Then nothing else happens by itself.
function School.Enrolling()
  return window ~= nil and window:IsShown() and true or false
end

-- the window, and what's picked
function School.Window()
  return window, picked
end
