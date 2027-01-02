-- The timer for when you're away: how long you've been marked as away, and how long it takes until the game logs you out. It only shows that. It presses nothing and moves nothing, so the game logs you out just as
-- it always does.
--
-- The game marks you as away by itself after five minutes without a key or a step, and it logs you out after half an hour without one. It says neither of the two numbers, so the second one is corrected with what
-- is seen: when it does log somebody out, that time is remembered.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local find, lower, match = string.find, string.lower, string.match

local IDLE = 300                        -- seconds without a key until the game marks you as away by itself
local OUT = 1800                        -- and until it logs you out
local LOGOUT = 20                       -- its own countdown at the end of that, outside of a town
local LEAST, LONGEST = 600, 7200        -- what can't be is not remembered
local TYPED = 3                         -- seconds after you've typed /afk in which the mark comes from that
local CLOSE = 300                       -- from so many seconds before the end on it's red
local BOX, TALL, AIR = 200, 64, 12       -- its size, and the room at its edges
local PIC, BIG = 40, 24                 -- Moophisto, and how high the numbers are
local HOME = -210                       -- so far below the middle of the screen it is at first
local SMALLEST, BIGGEST, STEP = 60, 250, 10     -- how big it can be, in percent

local Away = {}

BN.Away = Away

local box
local since                             -- when you were marked as away
local idle = 0                          -- and how long you hadn't done anything by then
local typedAt = -99
local warned = false

-- how long the game waits before it logs you out
local function Limit()
  local own = tonumber(BN.opt.awaylimit) or 0

  return own > 0 and own * 60 or tonumber(BN.db.awayout) or OUT
end

Away.Limit = Limit

-- { gone = seconds away, left = until the logout, all = what that is counted from } or nil. Whoever takes a step loses the mark by that, and then it all begins anew.
function Away.Now()
  if not since then
    return nil
  end

  local time = GetTime()

  return { gone = time - since, left = max(0, Limit() - (time - since + idle)), all = Limit() }
end

local function Tip(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:SetText(BN.Tongue("You're away"), 1, 0.82, 0.4)
  GameTooltip:AddLine(BN.Tongue("How long already, and below that about when the game logs you out. That's half an hour without a key, as far as it's known. This only shows the time, and doesn't keep you in the game."), 0.8, 0.78, 0.74, true)
  GameTooltip:AddLine(BN.Tongue("Right-click: what it can do. Drag it anywhere."), 0.56, 0.86, 0.6)
  GameTooltip:Show()
end

local function Menu()
  UI.Menu(box, {
    { "awaysound", "A sound five minutes before the logout", nil, BN.opt.awaysound },
    { "bigger", "Bigger", nil, false },
    { "smaller", "Smaller", nil, false },
    { "hide", "Hide the timer", "The tick in the settings brings it back, and so does /bull afk.", false },
  })
end

local function Picked(value)
  if value == "hide" then
    BN.opt.awaytimer = false
  elseif value == "bigger" or value == "smaller" then
    BN.SetPlace("big_away", max(SMALLEST, min(BIGGEST, (tonumber(BN.Place("big_away")) or BN.opt.winsize) + (value == "bigger" and STEP or -STEP))))
    MooSize.Refresh()
    UI.Place(box, "away", 0, HOME)
  else
    BN.opt[value] = not BN.opt[value]
  end

  Away.Look()
  BN.Changed()
end

local function Make()
  box = MooSkin.Night(CreateFrame("Button", "BullNecessitiesAway", UIParent))
  box:Hide()
  box:SetWidth(BOX)
  box:SetHeight(TALL)
  box:SetFrameStrata("HIGH")
  UI.Sizable(box, "away", false)
  UI.Place(box, "away", 0, HOME)
  UI.Drag(box, "away")
  MooSkin.Fill(UI.Soft(box, nil, 8), "ground", 0.94)
  UI.Edge(box, 0.5)
  UI.Moo(box, 8, AIR, -AIR, PIC)

  local left = 2 * AIR + PIC

  box.time = UI.Line(box, "GameFontNormalLarge", left, -9, BOX - left - AIR)
  box.time:SetFont(box.time:GetFont(), BIG, "")
  box.time:SetHeight(BIG + 2)
  box.title = MooSkin.Ink(UI.Line(box, "GameFontHighlightSmall", BOX - AIR - 50, -18, 50, "RIGHT"), "soft")
  box.title:SetText("Away")
  box.out = UI.Line(box, "GameFontHighlightSmall", left, -40, BOX - left - AIR)
  box:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  box:SetScript("OnClick", function(_, button)
    GameTooltip:Hide()

    if button == "RightButton" then
      Menu()
    end
  end)
  box:SetScript("OnEnter", Tip)
  box:SetScript("OnLeave", function() GameTooltip:Hide() end)
  box.set = Picked
end

function Away.Frame()
  return box
end

local function Draw(now)
  local close = now.left <= CLOSE

  box.time:SetText(BN.Clock(floor(now.gone)))
  box.out:SetText(now.left > 0 and BN.Speak("Logout in about %s", BN.Clock(ceil(now.left))) or BN.Tongue("Logout any moment"))
  MooSkin.Ink(box.out, close and "bad" or "soft")

  if close and not warned then
    warned = true

    if BN.opt.awaysound then
      PlaySound("ReadyCheck")
    end
  elseif not close then
    warned = false
  end
end

function Away.Look()
  local now = BN.opt.awaytimer and Away.Now() or nil

  if now and not box then
    Make()
  end

  if box then
    UI.Show(box, now)

    if now then
      Draw(now)
    end
  end
end

-- does the game have that mark on you? It can already be there when the interface loads.
local function Mark()
  local away = UnitIsAFK("player")

  if away and not since then
    since, warned = GetTime(), false
    -- with /afk you've just pressed a key
    idle = GetTime() - typedAt <= TYPED and 0 or IDLE
  elseif not away and since then
    since = nil
  end

  Away.Look()
end

-- /bull afk: on and off. /bull afk 20: the logout comes after 20 minutes here. /bull afk 0: as the game does it.
function Away.Command(word)
  local minutes = tonumber(match(word or "", "^%s*(%d+)%s*$"))

  if minutes then
    BN.opt.awaylimit = min(floor(LONGEST / 60), minutes)
    BN.opt.awaytimer = true

    if minutes > 0 then
      BN.Say("The timer now counts on a logout after %d minutes without a key.", BN.opt.awaylimit)
    else
      BN.Say("The timer counts on a logout after %d minutes without a key, like the game does it.", floor(Limit() / 60 + 0.5))
    end
  else
    BN.opt.awaytimer = not BN.opt.awaytimer
    BN.Say(BN.opt.awaytimer and "The timer for when you're away is on. It comes up as soon as the game marks you as away." or "The timer for when you're away is off.")
  end

  Away.Look()
  BN.Changed()
end

-- what one types to be away. In a fight and out of it the game's own word is the same.
if SendChatMessage then
  hooksecurefunc("SendChatMessage", function(_, kind)
    if type(kind) == "string" and find(lower(kind), "afk", 1, true) then
      typedAt = GetTime()
    end
  end)
end

BN.On("PLAYER_FLAGS_CHANGED", function(unit)
  if unit == "player" then
    Mark()
  end
end)

-- The game begins with its own countdown for a logout while you're away: nobody has pressed anything, so that's its time.
BN.On("PLAYER_CAMPING", function()
  if since then
    local long = GetTime() - since + idle

    if idle > 0 and long >= LEAST and long <= LONGEST then
      BN.db.awayout = floor(long + LOGOUT + 0.5)
    end
  end
end)

BN.Start(function()
  Mark()
  BN.Every(0.5, function()
    BN.Safe(function()
      -- the game doesn't always say when the mark goes
      if since and not UnitIsAFK("player") then
        Mark()
      end

      Away.Look()
    end)
  end)
end)
