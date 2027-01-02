-- The window for the disenchant key: at the left which things it takes, at the right what's in your bags, with why something stays, and below the key, the macro and the button that does the next one.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Dusting = BN.UI, BN.Dusting
local format = string.format

local WIDE, HIGH = 640, 408
local LEFT = 226                        -- the rules
local ROWS, ROW = 13, 21

local window
local part = {}
local waits                             -- it waits for a key
local goes = 0                          -- so many things in the list may go

-- Which key? The next one that's pressed, with Shift, Ctrl and Alt. Escape: none after all.

local ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }

local function Stop()
  waits = false
  part.catch:Hide()
  BN.Changed()
end

local function Got(key)
  if ONLY[key] then
    return
  elseif key == "ESCAPE" then
    return Stop()
  end

  key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key

  local before = GetBindingAction(key)

  if Dusting.Bind(key) then
    if before and before ~= "" and not string.find(before, "BullNecessitiesDust", 1, true) then
      BN.Say("%s disenchants from now on. Before that it was the key for \"%s\".", GetBindingText and GetBindingText(key, "KEY_") or key, _G["BINDING_NAME_" .. before] or before)
    end
  else
    BN.Say("The game doesn't let anybody change keys during a fight.")
  end

  Stop()
end

local function Build()
  window = UI.Popup("BullNecessitiesDusting", WIDE, HIGH)
  window:SetFrameStrata("DIALOG")
  UI.Icon(window, 16, -14, 30):SetTexture("Interface\\Icons\\INV_Enchant_Disenchant")
  UI.Line(window, "GameFontNormalLarge", 56, -14, 400):SetText("Disenchant with one key")

  local line = UI.Line(window, "GameFontHighlightSmall", 56, -34, WIDE - 110)

  line:SetText("Each press does the next thing in your bags. What's gone is gone, so look here first.")
  MooSkin.Ink(line, "soft")

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -12, -12)
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"), "ink")

  -- which ones
  local side = UI.Box(window, 14, -58, LEFT, HIGH - 72, 0.9, 0.5)

  UI.Line(side, "GameFontNormal", 12, -11, 200):SetText("What it takes")
  UI.Line(side, "GameFontHighlightSmall", 12, -34, 200):SetText("At most")
  part.most = UI.Choice(side, 62, -30, { { 2, "Green", 48 }, { 3, "Blue", 48 }, { 4, "Purple", 50 } }, function() return BN.opt.dustmost end, function(value)
    BN.opt.dustmost = value
    BN.Belt.KeepSaved()
    BN.Changed()
  end, 20)
  part.levels = UI.Levels(side, 12, -58, "dustlow", "dusthigh", "Item level", "Only gear from this item level to that one. Empty: without a limit.", BN.Changed)
  part.ticks = {}

  for index, one in ipairs({ { "dustboe", "Keep blue and purple BoEs", "Gear that binds when it's equipped, and that nobody has worn yet. Somebody else may want it." }, { "dustyours", "Keep what I've bought",
    "What has come by mail, from a vendor or in a trade. Take the tick out when you buy cheap gear for its dust." }, { "dusttomes", "Tomes, too, when I know their Echo",
    "Never one of an Echo that this character hasn't learned, and none that another character of yours has in its build." } }) do
    part.ticks[one[1]] = UI.Tick(side, one[2], 12, -62 - index * 24, LEFT - 24, function(on)
      BN.opt[one[1]] = on
      BN.Changed()
    end)
    UI.Tip(part.ticks[one[1]], one[2], one[3])
  end

  local more = UI.Label(side, "GameFontHighlightSmall", 12, -164, LEFT - 24)

  more:SetText("What's better than yours, a new affix, what sells for much more and your equipment sets stay as well. Click on a thing at the right to decide it yourself.")
  MooSkin.Ink(more, "soft")
  UI.Line(side, "GameFontNormal", 12, -230, 200):SetText("How you do it")
  part.key = UI.Button(side, "", 12, -250, LEFT - 24, function(_, which)
    if which == "RightButton" then
      Dusting.Bind()
    else
      waits = true
      part.catch:Show()
      BN.Changed()
    end
  end, "plain", 24)
  part.key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(part.key, "A key for it", "Click, then press the key that you want, also with Shift, Ctrl or Alt. Right-click: takes the key away again. It's in the game's key bindings, too.")
  UI.Tip(UI.Button(side, "A macro for my action bar", 12, -280, LEFT - 24, Dusting.PutMacro, "quiet", 24), "A macro", "It lands on your cursor, drop it on an action bar. Each click does the next thing.")

  part.catch = CreateFrame("Frame", nil, side)
  part.catch:SetAllPoints(part.key)
  part.catch:EnableKeyboard(true)
  part.catch:SetScript("OnKeyDown", function(_, key) Got(key) end)
  part.catch:Hide()
  part.catch:SetScript("OnHide", function() waits = false end)

  -- what's in your bags
  local box = UI.Box(window, LEFT + 22, -58, WIDE - LEFT - 36, ROWS * ROW + 24, 0.9, 0.5)

  part.count = UI.Line(box, "GameFontHighlightSmall", 10, -7, WIDE - LEFT - 60)
  MooSkin.Ink(part.count, "soft")
  part.list = UI.List(box, 1, -23, WIDE - LEFT - 38, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 5, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 170)
    row.level = UI.Line(row, "GameFontHighlightSmall", 200, -5, 30, "RIGHT")
    MooSkin.Ink(row.level, "soft")
    row.state = UI.Line(row, "GameFontHighlightSmall", 238, -5, 122, "RIGHT")
  end, function(row, one)
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[one.quality]

    row.icon:SetTexture(one.icon)
    BN.Verbatim(row.name, one.why and UI.GREY .. one.name .. "|r" or (color and color.hex or "") .. one.name .. "|r")
    row.level:SetText(one.level > 0 and one.level or "")
    row.state:SetText(one.why and UI.GREY .. BN.Tongue(one.why) .. "|r" or UI.GREEN .. (one.first and "next" or "goes") .. "|r")
    one.tip = one.why and "Click: disenchant it all the same." or "Click: keep this one."
    one.hover = function(tip) tip:SetBagItem(one.bag, one.slot) end
  end, function(one)
    -- one more click takes your word back when the rules say the same
    Dusting.Choose(one.id, one.why and "go" or "stay")
  end)
  part.go = UI.Button(window, "", LEFT + 22, -HIGH + 42, WIDE - LEFT - 36, function() end, "main", 30)
  UI.Tip(part.go, function() return part.why and "Disenchant the next one" end, function() return part.why end)
  UI.Cover(part.go, function()
    if not BN.opt.dustseen then
      return nil
    end

    local text

    text, part.next, part.left = Dusting.Macro(true)

    return text
  end, function()
    if part.next then
      Dusting.Pressed(part.next, part.left)
    end
  end)
  -- the first click is only your yes to this list
  part.go:SetScript("OnClick", function()
    -- nobody can say yes to an empty one
    if not BN.opt.dustseen and BN.Dust.Can() and goes > 0 then
      BN.opt.dustseen = true
      BN.Say("From now on each press does the next one.")
      BN.Changed()
    end
  end)
end

local function Draw()
  if not window or not window:IsShown() then
    return
  end

  local list = Dusting.List()

  goes = 0

  for _, one in ipairs(list) do
    one.first = not one.why and goes == 0
    goes = goes + (one.why and 0 or 1)
  end

  part.most:Refresh()
  part.levels:Refresh()

  for name, tick in pairs(part.ticks) do
    tick:Set(BN.opt[name])
  end

  part.list:Set(list, "Nothing in your bags can become dust.")
  part.count:SetText(#list == 0 and "" or format("%s, %d stay", BN.Plural(goes, "thing goes", "things go"), #list - goes))
  part.key:Words(waits and "Press a key now, Escape: none" or Dusting.Key() and BN.Speak("Your key: %s", Dusting.Key()) or "Choose a key")
  -- what's in the way is in its tooltip
  part.why = not BN.Dust.Can() and "This character hasn't learned Enchanting" or goes == 0 and "Nothing in your bags can become dust." or nil
  part.go:Words(part.why and "Disenchant the next one" or not BN.opt.dustseen and "That's right, my key may do it" or BN.Speak("Disenchant the next one (%d)", goes))
  part.go:Usable(not part.why)
end

function Dusting.Open()
  if not window then
    Build()
  end

  window:Show()
  window:Raise()
  BN.Changed()
end

function Dusting.Toggle()
  if window and window:IsShown() then
    window:Hide()
  else
    Dusting.Open()
  end
end

function Dusting.Window()
  return window, part
end

BN.View(Draw)
