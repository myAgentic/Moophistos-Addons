-- The action bars of MooUI. The buttons are the game's own ones, so everything on them stays where it is, all keys keep working, and nothing has to be set up again. They only move to bars without gryphons
-- and stone, in rows as long as you like, and a bar can hide until the mouse is there.
--
-- The game's bar has several pages: a warrior's stances, a druid's forms, stealth and what one steers in a vehicle. The game itself turns those pages here, too, by a line of the same kind that macros
-- have, so that works in the middle of a fight. The stone frame that the buttons came from stays where it was, too small to see, because the game's keys ask it which page is on.

local _, BN = ...
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua

local My = BN.MooUI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local SIZE, GAP = 34, 3                 -- of a button, and between two of them
local SMALL = 26                        -- the pet's and the stances' ones
local MANY = 12

-- the pages in the order in which the game asks: what somebody steers, the page that he has turned to himself, and then his stance, form or stealth
local PAGES = "[bonusbar:5] 11; [bar:2] 2; [bar:3] 3; [bar:4] 4; [bar:5] 5; [bar:6] 6; [bonusbar:1] 7; [bonusbar:2] 8; [bonusbar:3] 9; [bonusbar:4] 10; 1"
local DRIVES = "[target=vehicle,exists,bonusbar:5] hide; show"  -- in a vehicle with a bar of its own the game shows that one

local LARGE, LITTLE = { count = MANY, step = SIZE + GAP, gap = GAP }, { count = 10, step = SMALL + GAP, gap = GAP }

local dressed = {}                      -- buttons that look like MooUI already
local bars = {}                         -- a piece -> { frame, buttons, size }

My.bars = bars

-- How a button looks

local function Dress(button, size)
  local name = button:GetName()
  local icon = _G[name .. "Icon"]

  button:SetWidth(size)
  button:SetHeight(size)

  if dressed[button] or not icon then
    return
  end

  dressed[button] = icon
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:ClearAllPoints()
  icon:SetAllPoints(button)
  -- the game has it in the lowest layer, and there the dark ground behind it could cover it
  icon:SetDrawLayer("BORDER")
  My.Ground(button, 0.55)
  My.Edge(button)

  -- the stone rim that the game puts around each of them, again and again
  local rim = button:GetNormalTexture()

  if rim then
    rim:SetAlpha(0)
  end

  hooksecurefunc(button, "SetNormalTexture", function(self)
    local again = self:GetNormalTexture()

    if again then
      again:SetAlpha(0)
    end
  end)

  for _, part in ipairs({ "FloatingBG", "FlyoutBorder" }) do
    if _G[name .. part] then
      _G[name .. part]:SetAlpha(0)
    end
  end

  local border = _G[name .. "Border"]

  if border then
    border:SetTexture(BN.ART .. "UiGlow")
    border:ClearAllPoints()
    border:SetPoint("TOPLEFT", -5, 5)
    border:SetPoint("BOTTOMRIGHT", 5, -5)
  end

  local key, count, macro, wait = _G[name .. "HotKey"], _G[name .. "Count"], _G[name .. "Name"], _G[name .. "Cooldown"]

  -- The game paints its own words for the key gray again five times a second. So they go where nobody sees them, and these take their place.
  if key then
    key:SetAlpha(0)
    My.Away(key)
    button.mooWords = My.Words(button, 12, "RIGHT")
    button.mooWords:SetPoint("TOPRIGHT", -2, -2)
    button.mooWords:SetWidth(size - 3)
    button.mooWords:SetHeight(13)
  end

  if count then
    count:ClearAllPoints()
    count:SetPoint("BOTTOMRIGHT", -2, 2)
  end

  if macro then
    macro:ClearAllPoints()
    macro:SetPoint("BOTTOM", 0, 2)
    macro:SetWidth(size - 2)
    macro:SetHeight(9)
  end

  if wait then
    wait:ClearAllPoints()
    wait:SetAllPoints(button)
  end
end

-- Keys as short as they get: "SHIFT-F" is sF, and the mouse's fourth button M4
local SHORT = { { "SHIFT%-", "s" }, { "CTRL%-", "c" }, { "STRG%-", "c" }, { "ALT%-", "a" }, { "MOUSEWHEELUP", "Wu" }, { "MOUSEWHEELDOWN", "Wd" }, { "BUTTON", "M" }, { "NUMPAD", "n" }, { "SPACE", "Sp" },
  { "INSERT", "Ins" }, { "DELETE", "Del" }, { "PAGEUP", "PU" }, { "PAGEDOWN", "PD" }, { "HOME", "Ho" } }

function My.KeyName(key)
  for _, one in ipairs(SHORT) do
    key = key:gsub(one[1], one[2])
  end

  return key
end

local function Key(button)
  -- a bar of your own knows its keys itself
  local key = button.mooHas or button.mooKey and GetBindingKey(button.mooKey)

  if button.mooWords then
    button.mooWords:SetText(key and My.KeyName(key) or "")
  end
end

-- What can't be used right now: red is too far away, and blue is too little mana, rage or energy. The game only says the second one, and the first one with a small red key.
local FAR, POOR, NOT = { 0.8, 0.2, 0.2 }, { 0.5, 0.5, 1 }, { 0.4, 0.4, 0.4 }

My.TINTS = { far = FAR, poor = POOR, no = NOT, yes = { 1, 1, 1 } }

local function Tint(button)
  local icon = dressed[button]

  if button.mooFar then
    icon:SetVertexColor(FAR[1], FAR[2], FAR[3])
  else
    local usable, poor = IsUsableAction(button.action)
    local color = not usable and (poor and POOR or NOT)

    icon:SetVertexColor(color and color[1] or 1, color and color[2] or 1, color and color[3] or 1)
  end
end

-- Rows

-- puts the buttons of a bar into rows, and gives the piece its size
local function Lay(piece, at)
  local bar = bars[piece.id]

  if not bar or InCombatLockdown() then
    return
  end

  local many = My.Many(piece, at)
  local rows = math.ceil(#bar.buttons / many)
  local step = bar.size + GAP

  for index, button in ipairs(bar.buttons) do
    button:ClearAllPoints()
    -- the first row is the lowest one, like on the game's own bars
    button:SetPoint("BOTTOMLEFT", bar.frame, "BOTTOMLEFT", (index - 1) % many * step, floor((index - 1) / many) * step)
  end

  local frame = My.Frame(piece.id)

  frame:SetWidth(many * step - GAP)
  frame:SetHeight(rows * step - GAP)
  bar.fade = at.fade
  bar.frame:SetAlpha(at.fade and 0 or 1)
end

-- Who takes the mouse. The frames that these buttons came from are empty now, but the server's own interface lets them take the mouse whenever their bar is on, and it takes the mouse away from the buttons of a bar
-- that's off in the game's options. Then an empty frame lies over our bars like a pane of glass: one sees the buttons and can't click on them (Moophisto's report, December 31). So whatever it says, the empty ones let
-- the mouse through and the buttons don't.
local function Mouse(frame, on)
  if not frame or frame.mooMouse ~= nil then
    return
  end

  frame.mooMouse = on
  frame:EnableMouse(on)
  hooksecurefunc(frame, "EnableMouse", function(self, now)
    if (now and true or false) ~= on then
      My.Calm(function() self:EnableMouse(on) end)
    end
  end)
end

local function Bar(piece, frame, buttons, size, commands)
  local bar = CreateFrame("Frame", "MooUI_" .. piece.id .. "Bar", frame, "SecureHandlerStateTemplate")

  bar:SetAllPoints(frame)
  -- a bar of your own looks after itself, the pet's bar and the stances have no pages, and the game doesn't know how far their spells reach
  bars[piece.id] = { frame = bar, buttons = buttons, size = size, ranged = size == SIZE and not piece.own }

  for index, button in ipairs(buttons) do
    button.mooKey = commands and commands .. index or nil
    Dress(button, size)
    Key(button)
    Mouse(button, true)
  end

  return bar
end

-- for the bars of your own, see UiOwn.lua
My.Dress, My.Key, My.LayBar, My.MakeBar = Dress, Key, Lay, Bar

local function Named(name, count)
  local list = {}

  for index = 1, count do
    list[index] = _G[name .. index]
  end

  return list
end

-- The bars

-- the game's stone frame: too small to see, but there, see above
local function Shrink()
  local main = MainMenuBar

  if main.moo then
    return
  end

  main.moo = true
  main:SetScale(0.001)
  main:SetAlpha(0)
  Mouse(main, false)
end

My.Piece({ id = "bar1", letter = "q", title = "Main bar", group = "bars",
  tip = "The one with the keys from 1 to 0. It changes with your stance or form, as ever.",
  wide = MANY * (SIZE + GAP) - GAP, high = SIZE, bar = LARGE, look = Lay,
  paths = { "modules.mainbars.enabled", "modules.buttons.enabled", "modules.vehicle.enabled", "modules.noop.enabled", "modules.extrabar1.enabled", "modules.keybinding.enabled" },
  make = function(piece, frame)
    local buttons = Named("ActionButton", MANY)
    local bar = Bar(piece, frame, buttons, SIZE, "ACTIONBUTTON")

    for index, button in ipairs(buttons) do
      button:SetParent(bar)
      bar:SetFrameRef("button" .. index, button)
    end

    bar:Execute([[
      buttons = newtable()

      for index = 1, 12 do
        tinsert(buttons, self:GetFrameRef("button" .. index))
      end
    ]])
    bar:SetAttribute("_onstate-page", [[
      for _, button in ipairs(buttons) do
        button:SetAttribute("actionpage", tonumber(newstate))
      end
    ]])
    RegisterStateDriver(bar, "page", PAGES)
    RegisterStateDriver(bar, "visibility", DRIVES)
    Shrink()
  end })

for _, one in ipairs({ { "bar2", "r", "Second bar", "MultiBarBottomLeft", 6, "MULTIACTIONBAR1BUTTON", "The game's bar at the lower left." },
  { "bar3", "s", "Third bar", "MultiBarBottomRight", 5, "MULTIACTIONBAR2BUTTON", "The game's bar at the lower right. Here it has two rows." },
  { "bar4", "t", "Fourth bar", "MultiBarRight", 3, "MULTIACTIONBAR3BUTTON", "The game's right bar. It hides at the right edge of the screen until the mouse is there." },
  { "bar5", "u", "Fifth bar", "MultiBarLeft", 4, "MULTIACTIONBAR4BUTTON", "The game's second right bar. It hides next to the fourth one until the mouse is there." } }) do
  My.Piece({ id = one[1], letter = one[2], title = one[3], group = "bars", tip = one[7], wide = MANY * (SIZE + GAP) - GAP, high = SIZE, bar = LARGE, look = Lay, paths = { "modules.mainbars.enabled", "modules.buttons.enabled" },
    make = function(piece, frame)
      local buttons = Named(one[4] .. "Button", MANY)
      local bar = Bar(piece, frame, buttons, SIZE, one[6])

      bar:SetAttribute("actionpage", one[5])

      for _, button in ipairs(buttons) do
        button:SetParent(bar)
      end

      Mouse(_G[one[4]], false)
      RegisterStateDriver(bar, "visibility", DRIVES)
    end })
end

My.Piece({ id = "petbar", letter = "v", title = "Your pet's bar", group = "bars",
  tip = "What your pet can do. It's only there while you have one.",
  wide = 10 * (SMALL + GAP) - GAP, high = SMALL, bar = LITTLE, look = Lay, paths = { "modules.petbar.enabled" }, make = function(piece, frame)
  local bar = Bar(piece, frame, Named("PetActionButton", 10), SMALL, "BONUSACTIONBUTTON")

  -- the game slides this frame up and down, but its buttons stay on ours
  PetActionBarFrame:SetParent(bar)
  Mouse(PetActionBarFrame, false)

  for _, name in ipairs({ "SlidingActionBarTexture0", "SlidingActionBarTexture1" }) do
    if _G[name] then
      _G[name]:SetAlpha(0)
    end
  end

  RegisterStateDriver(bar, "visibility", "[target=vehicle,exists,bonusbar:5] hide; [pet] show; hide")
end })

-- a frame that the game puts at its own bar again and again: it belongs to ours now, and the game's list of such frames doesn't have it any more
local function Take(name, bar, point, over)
  local frame = _G[name]

  if not frame then
    return
  end

  if type(UIPARENT_MANAGED_FRAME_POSITIONS) == "table" then
    UIPARENT_MANAGED_FRAME_POSITIONS[name] = nil
  end

  frame:SetParent(bar)
  frame:ClearAllPoints()
  frame:SetPoint("BOTTOMLEFT", bar, point, 0, over)

  return frame
end

My.Piece({ id = "stance", letter = "w", title = "Stances, forms, auras and totems", group = "bars",
  tip = "For every class that has some. A shaman's totems are there, too.",
  wide = 10 * (SMALL + GAP) - GAP, high = SMALL, bar = LITTLE, look = Lay, paths = { "modules.stance.enabled", "modules.multicast.enabled" }, make = function(piece, frame)
  local bar = Bar(piece, frame, Named("ShapeshiftButton", 10), SMALL, "SHAPESHIFTBUTTON")

  ShapeshiftBarFrame:SetParent(bar)
  Mouse(ShapeshiftBarFrame, false)

  for _, name in ipairs({ "ShapeshiftBarLeft", "ShapeshiftBarMiddle", "ShapeshiftBarRight" }) do
    if _G[name] then
      _G[name]:SetAlpha(0)
    end
  end

  -- a shaman's totems slide in below the game's bar. Here they're simply there.
  if BN.class == "SHAMAN" then
    local totems = Take("MultiCastActionBarFrame", bar, "BOTTOMLEFT", 0)

    if totems then
      totems:SetScript("OnUpdate", nil)
    end
  end

  -- the two buttons for somebody who steers another one's body: without them nobody gets out of it
  Take("PossessBarFrame", bar, "TOPLEFT", 4)

  -- the game puts the first one back into its own frame whenever you learn a form
  hooksecurefunc("ShapeshiftBar_Update", function()
    My.Calm(function() Lay(piece, My.At("stance")) end)
  end)
  RegisterStateDriver(bar, "visibility", DRIVES)
end })

-- Keys

local function Keys()
  for _, bar in pairs(bars) do
    for _, button in ipairs(bar.buttons) do
      Key(button)
    end
  end
end

BN.On("UPDATE_BINDINGS", Keys)

-- the game gives a picture its color again whenever something about it changes, so the red one has to come back
BN.Start(function()
  if type(_G.ActionButton_UpdateUsable) == "function" then
    hooksecurefunc("ActionButton_UpdateUsable", function(button)
      if button and button.mooFar and dressed[button] then
        Tint(button)
      end
    end)
  end
end)

-- too far away? Without a target nothing is, so then there's nothing to look at
local anyFar = false

local function Reach()
  local target = UnitExists("target")

  if not target and not anyFar then
    return
  end

  anyFar = false

  for _, bar in pairs(bars) do
    for _, button in ipairs(bar.ranged and bar.buttons or {}) do
      local far = target and button.action and button:IsVisible() and IsActionInRange(button.action) == 0 or false

      anyFar = anyFar or far

      if far ~= (button.mooFar or false) then
        button.mooFar = far
        Tint(button)
      end
    end
  end
end

-- Bars that hide until the mouse is there

local NEAR = 14                         -- how far around it already counts

local function Over(frame)
  return MouseIsOver(frame, NEAR, -NEAR, -NEAR, NEAR) and true or false
end

My.Over = Over

local since, reach = 0, 0

function My.BarClock(elapsed)
  since, reach = since + elapsed, reach + elapsed

  if since < 0.05 then
    return
  end

  local step = since * 5

  since = 0

  if reach >= 0.2 then
    reach = 0
    Reach()
  end

  My.Own.Clock(step / 5)
  My.GripClock()

  for id, bar in pairs(bars) do
    if bar.fade and not My.moving then
      -- something on the cursor has to be put somewhere
      local goal = (Over(bar.frame) or My.gripped == id or My.Own.Naming(id) or GetCursorInfo and GetCursorInfo()) and 1 or 0
      local now = bar.frame:GetAlpha()

      if now ~= goal then
        bar.frame:SetAlpha(goal > now and min(1, now + step) or max(0, now - step))
      end
    elseif bar.frame:GetAlpha() < 1 and (My.moving or not bar.fade) then
      bar.frame:SetAlpha(1)
    end
  end
end

-- a frame of the game for whoever sits in something without a bar of its own
BN.Start(function()
  local leave = _G.MainMenuBarVehicleLeaveButton

  if not leave or type(_G.MainMenuBarVehicleLeaveButton_Update) ~= "function" then
    return
  end

  hooksecurefunc("MainMenuBarVehicleLeaveButton_Update", function()
    if bars.bar1 and leave:IsShown() then
      My.Calm(function()
        leave:SetParent(My.Root())
        leave:ClearAllPoints()
        leave:SetPoint("LEFT", bars.bar1.frame, "RIGHT", 8, 0)
      end)
    end
  end)
end)
