-- The first time that you open a bank, Moophisto asks how his Piggy Bank should work: what goes in and comes out by itself, how much gold stays on a character, and when the bank opens and closes by itself.
-- Nothing moves before you've said so. All of it can be changed later on the pages of Moo's Piggy Bank, and the button "Set it up" there brings these questions back.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local min = math.min

local WIDE, HIGH = 460, 470
local SOON = 0.7                        -- seconds after the bank has opened, so that its window comes first

-- Every question: { option, words, tip, indent, needs = the option that has to be on for it, belt = only with the Toolbelt's bank }
local PARTS = {
  { "Gold", -78, {
    { "deposit", "Put gold away whenever I open a bank", "What's more than a character keeps goes into Moo's Piggy Bank, and all of your characters can take it out." },
    { "keep", "Always keep", "on each character" },
    { "fill", "Bring some back when a character runs low", "It fills your pockets up to what you always keep, whenever you open a bank." },
    { "fillat", "Low is less than", "" },
    { "draw", "Pay the rest when I'm short", "You buy something and the gold on hand isn't enough: the missing part comes out of Moo's Piggy Bank. At the auction house that needs the Toolbelt's bank." },
  } },
  { "Things", -214, {
    { "bulk", "Put these away, too:", "Whenever you open a bank. What you need for your quests and your queue stays with you." },
    { "bulktomes", "Tomes that my other characters still need", nil, 18, needs = "bulk" },
    { "bulkown", "Ebonhold's own items, like Tormented Cloth", nil, 18, needs = "bulk" },
    { "bulkgoods", "Materials for profession contracts", nil, 18, needs = "bulk" },
  } },
  { "Open and close", -322, {
    { "onebag", "Show my bags and all banks in one window", "It opens at every bank, in place of the game's own window." },
    { "shut", "Close the bank when it's done", "After gold has moved by itself." },
    { "anywhere", "Open it for me after I've collected mail", "Your Toolbelt's bank opens for a moment, takes the gold, and closes again.", belt = true },
  } },
}
local STEP = 20

local window
local answers = {}                      -- option -> what's picked here, until "Save"

local function Number(option, other)
  return math.max(0, math.floor(tonumber(answers[option]) or other))
end

local function Refresh()
  local belt, warband = TP.Owns("bank"), TP.Warband()

  for option, tick in pairs(window.ticks) do
    local one = tick.one
    local on = (not one.needs or answers[one.needs]) and (not one.belt or belt) and true or false

    tick:SetChecked(answers[option] and on)
    UI.Enable(tick, on)
    tick.label:SetTextColor(on and 1 or 0.55, on and 1 or 0.52, on and 1 or 0.5)
  end

  window.about:SetText(warband.open == false and UI.ORANGE .. "It isn't unlocked yet: that costs 1,000 gold once, at any bank.|r" or
    "One bank for all of your characters. What should it do by itself?")
end

local function Close()
  window:Hide()
end

local function Save()
  local keep = Number("keep", TP.opt.keep)

  for option, tick in pairs(window.ticks) do
    if not tick.one.belt or TP.Owns("bank") then
      TP.opt[option] = answers[option] and true or false
    end
  end

  TP.opt.keep = keep
  -- "low" can't be more than what stays
  TP.opt.fillat = min(keep, Number("fillat", keep))
  TP.opt.piggyasked = true
  TP.HushBank()
  TP.Turn()
  Close()
  TP.Tell("Saved. Moo's Piggy Bank has all of it on its pages, if you change your mind.")

  -- it's for this visit, too
  if TP.AtBank() then
    TP.SettleAgain()
    TP.After(1.4, TP.BulkNow)
  end
end

local function Everything()
  for option, tick in pairs(window.ticks) do
    answers[option] = not tick.one.belt or TP.Owns("bank")
  end

  Refresh()
end

local function Build()
  window = CreateFrame("Frame", "TradesmanPanelPiggyAsk", UIParent)
  window.ticks = {}
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("DIALOG")
  window:SetToplevel(true)
  window:Hide()
  tinsert(UISpecialFrames, "TradesmanPanelPiggyAsk")

  local back = window:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.1, 0.085, 0.115, 1)
  back:SetAllPoints()
  UI.Edge(window, 0.95)
  UI.Sizable(window, "piggyask")
  UI.Drag(window, "piggyask")
  UI.Place(window, "piggyask", 0, 60)
  UI.Picture(UI.Icon(window, 14, -12, 44), "*PiggyIcon")
  UI.Label(window, "GameFontNormalLarge", 70, -16, 340):SetText("Moo's Piggy Bank")
  window.about = UI.Label(window, "GameFontHighlightSmall", 70, -38, 370)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", 2, 1)
  close:SetScript("OnClick", Close)

  for _, part in ipairs(PARTS) do
    local y = part[2] - 18

    UI.Label(window, "GameFontNormal", 20, part[2], 300):SetText(part[1])

    for _, one in ipairs(part[3]) do
      if one[1] == "keep" or one[1] == "fillat" then
        UI.Label(window, "GameFontHighlightSmall", 46, y - 5, 110):SetText(one[2])
        window[one[1]] = UI.Count(window, 158, y, 64, 6, function(text) answers[one[1]] = text end)
        UI.Label(window, "GameFontHighlightSmall", 230, y - 5, 200):SetText("gold " .. one[3])
      else
        local tick = UI.Tick(window, 24 + (one[4] or 0), y, 380 - (one[4] or 0), one[2], function(on)
          answers[one[1]] = on and true or false
          Refresh()
        end)

        tick.one, window.ticks[one[1]] = one, tick
        UI.Tip(tick, one[2], one[3])
      end

      y = y - STEP
    end
  end

  UI.Quiet(UI.Push(window, "All of it by itself", 20, -HIGH + 40, 134, Everything))
  UI.Quiet(UI.Push(window, "Ask me later", 162, -HIGH + 40, 104, Close))
  window.save = UI.Big(UI.Push(window, "Save", WIDE - 174, -HIGH + 42, 154, Save))
end

-- asks. What's picked already is what's on right now.
function TP.AskPiggy()
  if not window then
    Build()
  end

  for option in pairs(window.ticks) do
    answers[option] = TP.opt[option] and true or false
  end

  answers.keep, answers.fillat = tostring(TP.opt.keep), tostring(min(TP.opt.keep, TP.opt.fillat or TP.opt.keep))
  window.keep:SetText(answers.keep)
  window.fillat:SetText(answers.fillat)
  window:Show()
  window:Raise()
  Refresh()
end

function TP.PiggyAsks()
  return window ~= nil and window:IsShown() and true or false
end

TP.On("BANKFRAME_OPENED", function()
  if not TP.opt.piggyasked and not TP.Visiting() and TP.HasWarband() then
    TP.After(SOON, function()
      if not TP.opt.piggyasked and TP.AtBank() and not TP.Visiting() and not UnitAffectingCombat("player") then
        TP.AskPiggy()
      end
    end)
  end
end)
