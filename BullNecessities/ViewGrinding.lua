-- The window for the keys that mill and prospect: all herbs or ores with a tick for each, what's in your bags first, one button for all of them and one for none, and below the key, the macro and the button for the next five.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Grind = BN.UI, BN.Grind
local format = string.format

local WIDE, HIGH = 430, 414
local ROWS, ROW = 11, 22

local window, kind
local part = {}
local waits                             -- it waits for a key

local ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }

local function Stop()
  waits = false
  part.catch:Hide()
  BN.Changed()
end

-- the next key that's pressed, with Shift, Ctrl and Alt. Escape: none after all.
local function Got(key)
  if ONLY[key] then
    return
  elseif key == "ESCAPE" then
    return Stop()
  end

  key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key

  local before = GetBindingAction(key)

  if not Grind.Bind(kind, key) then
    BN.Say("The game doesn't let anybody change keys during a fight.")
  elseif before and before ~= "" and not string.find(before, Grind.KINDS[kind].button, 1, true) then
    BN.Say("%s does this from now on. Before that it was the key for \"%s\".", GetBindingText and GetBindingText(key, "KEY_") or key, _G["BINDING_NAME_" .. before] or before)
  end

  Stop()
end

local function Turn(which)
  kind = which
  waits = false
  part.catch:Hide()
  BN.Changed()
end

local function Build()
  window = UI.Popup("BullNecessitiesGrinding", WIDE, HIGH)
  window:SetFrameStrata("DIALOG")
  part.icon = UI.Icon(window, 16, -14, 30)
  UI.Line(window, "GameFontNormalLarge", 56, -14, 300):SetText("Milling and prospecting")

  local line = UI.Line(window, "GameFontHighlightSmall", 56, -34, WIDE - 80)

  line:SetText("Each press takes five of the next one that has a tick.")
  line:SetTextColor(0.72, 0.67, 0.74)

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -12, -12)
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  part.which = UI.Choice(window, 16, -58, { { "mill", "Milling", 92 }, { "prospect", "Prospecting", 104 } }, function() return kind end, Turn, 24)
  part.all = UI.Button(window, "All", WIDE - 160, -58, 70, function() Grind.All(kind, true) end, "plain", 24)
  UI.Tip(part.all, "All", "A tick for every one of them.")
  part.none = UI.Button(window, "None", WIDE - 86, -58, 70, function() Grind.All(kind, false) end, "plain", 24)
  UI.Tip(part.none, "None", "Takes all ticks out. Then pick those that may go.")

  local box = UI.Box(window, 14, -90, WIDE - 28, ROWS * ROW + 4, 0.9, 0.5)

  part.list = UI.List(box, 1, -2, WIDE - 30, ROWS, ROW, function(row)
    row.box = UI.Fill(row, 0, 0, 0, 0.55, "BORDER")
    row.box:ClearAllPoints()
    row.box:SetPoint("TOPLEFT", 8, -4)
    row.box:SetWidth(14)
    row.box:SetHeight(14)
    row.tick = UI.Art(row, "Tick", 7, -3, 16, 16, "OVERLAY")
    row.icon = UI.Icon(row, 30, -2, 18)
    row.name = UI.Line(row, "GameFontHighlight", 55, -4, 170)
    row.state = UI.Line(row, "GameFontHighlightSmall", WIDE - 30 - 168, -5, 154, "RIGHT")
  end, function(row, one)
    UI.Show(row.tick, one.on)
    row.icon:SetTexture(one.icon)
    row.icon:SetAlpha(one.count > 0 and 1 or 0.45)
    BN.Verbatim(row.name, one.name)
    row.name:SetTextColor(one.count > 0 and 0.95 or 0.6, one.count > 0 and 0.92 or 0.57, one.count > 0 and 0.88 or 0.62)
    BN.Verbatim(row.state, one.needs and UI.GREY .. BN.Speak("takes a skill of %d", one.skill) .. "|r" or one.count == 0 and "" or (one.first and UI.GREEN .. BN.Tongue("next") .. "|r   " or one.why and UI.GREY .. BN.Tongue(one.why) .. "|r   " or "")
      .. BN.Speak("%d in your bags", one.count))
    one.hover = function(tip) tip:SetHyperlink("item:" .. one.id) end
    one.tip = one.on and "Click: this one stays." or "Click: this one may go."
  end, function(one)
    Grind.Tick(kind, one.id, not one.on)
  end)

  local y = -90 - ROWS * ROW - 14

  part.key = UI.Button(window, "", 14, y, 198, function(_, which)
    if which == "RightButton" then
      Grind.Bind(kind)
    else
      waits = true
      part.catch:Show()
      BN.Changed()
    end
  end, "plain", 24)
  part.key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(part.key, "A key for it", "Click, then press the key that you want, also with Shift, Ctrl or Alt. Right-click: takes the key away again. It's in the game's key bindings, too.")
  UI.Tip(UI.Button(window, "A macro for my action bar", 218, y, WIDE - 232, function() Grind.PutMacro(kind) end, "quiet", 24), "A macro",
    "It lands on your cursor, drop it on an action bar. Each click does the next five, and what you tick here counts for it, too.")
  part.catch = CreateFrame("Frame", nil, window)
  part.catch:SetAllPoints(part.key)
  part.catch:EnableKeyboard(true)
  part.catch:SetScript("OnKeyDown", function(_, key) Got(key) end)
  part.catch:Hide()
  part.catch:SetScript("OnHide", function() waits = false end)
  part.go = UI.Button(window, "", 14, y - 31, WIDE - 28, function() end, "main", 30)
  UI.Cover(part.go, function()
    if not BN.opt.grindseen then
      return nil
    end

    local text

    text, part.next, part.left = Grind.Macro(kind, true)

    return text
  end, function()
    if part.next then
      Grind.Pressed(kind, part.next, part.left)
    end
  end)
  -- the first click is only your yes to this list
  part.go:SetScript("OnClick", function()
    if not BN.opt.grindseen and Grind.Can(kind) then
      BN.opt.grindseen = true
      BN.Say("From now on each press does the next five.")
      BN.Changed()
    end
  end)
end

local function Draw()
  if not window or not window:IsShown() then
    return
  end

  local list, next = Grind.List(kind), Grind.Next(kind)
  local about = Grind.KINDS[kind]

  for _, one in ipairs(list) do
    one.first = next ~= nil and one.id == next.id
  end

  part.icon:SetTexture("Interface\\Icons\\" .. about.icon)
  part.which:Refresh()
  part.list:Set(list, "")
  part.key:Words(waits and "Press a key now, Escape: none" or Grind.Key(kind) and BN.Speak("Your key: %s", Grind.Key(kind)) or "Choose a key")
  part.go:Words(not Grind.Can(kind) and about.none or not BN.opt.grindseen and "That's right, my key may do it" or not next and "Nothing to do" or BN.Speak(about.go, next.name))
  part.go:Usable(Grind.Can(kind) and (not BN.opt.grindseen or next ~= nil))
end

function Grind.Open(which)
  if not window then
    Build()
  end

  kind = Grind.KINDS[which or ""] and which or kind or Grind.Mine()
  window:Show()
  window:Raise()
  BN.Changed()
end

function Grind.Toggle(which)
  if window and window:IsShown() and (not which or which == kind) then
    window:Hide()
  else
    Grind.Open(which)
  end
end

function Grind.Window()
  return window, part
end

BN.View(Draw)
