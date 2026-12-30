-- A window with a text box, to copy a code out of or to paste one into, and one that asks a question.

local _, FF = ...
local CreateFrame = MooSize.Frame

local floor = math.floor

local window, question

local BACKDROP = {
  bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
  edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
  tile = true, tileSize = 32, edgeSize = 32,
  insets = { left = 11, right = 12, top = 12, bottom = 11 },
}

-- how big all windows are that have no size of their own: Bull Necessities by Moophisto has a setting for that
local function All()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.WindowSize) == "function" and suite.WindowSize() or 100
end

-- Gives a window its size, and a corner to change that. Before it gets its place. keep(frame) remembers its place.
function FF.Sizable(frame, name, keep)
  local key = "big_" .. name

  MooSize.Window(frame, { all = All, get = function() return FF.db.places[key] end, set = function(percent) FF.db.places[key] = percent end, after = function(self, done)
    if done then
      keep(self)
    end
  end })
  MooSize.Corner(frame)
end

-- A window that can be dragged anywhere and stays where it was left, even after a logout. point, x, y: where it is before that. All places are in the units of the screen.
function FF.Drag(frame, name, point, x, y)
  local at = FF.db.places[name]

  local function Keep(self)
    local middleX, middleY = self:GetCenter()
    local k = MooSize.K(self)

    if middleX then
      FF.db.places[name] = { floor(middleX * k + 0.5), floor(middleY * k + 0.5) }
    end
  end

  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    Keep(self)
  end)
  FF.Sizable(frame, name, Keep)
  frame:ClearAllPoints()

  local k = MooSize.K(frame)

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local left, low = MooSize.Inside(at[1], at[2])

    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", left / k, low / k)
  else
    frame:SetPoint(point, UIParent, point, (x or 0) / k, (y or 0) / k)
  end
end

local function Button(x)
  local button = FF.Flat(window, "plain")

  button:SetWidth(110)
  button:SetHeight(22)
  button:SetPoint("BOTTOM", x, 18)

  return button
end

local function Build()
  window = CreateFrame("Frame", "FrostveilFinderWindow", UIParent)
  window:SetWidth(460)
  window:SetHeight(300)
  window:SetFrameStrata("DIALOG")
  window:SetBackdrop(BACKDROP)
  FF.Drag(window, "code", "CENTER")
  tinsert(UISpecialFrames, "FrostveilFinderWindow")

  window.title = MooSize.Text(window, "GameFontNormal")
  window.title:SetPoint("TOP", 0, -18)

  window.note = MooSize.Text(window, "GameFontHighlightSmall")
  window.note:SetPoint("TOP", window.title, "BOTTOM", 0, -6)
  window.note:SetWidth(410)

  local scroll = CreateFrame("ScrollFrame", "FrostveilFinderScroll", window, "UIPanelScrollFrameTemplate")

  scroll:SetPoint("TOPLEFT", 22, -70)
  scroll:SetPoint("BOTTOMRIGHT", -42, 48)

  local box = CreateFrame("EditBox", nil, scroll)

  box:SetMultiLine(true)
  box:SetMaxLetters(0)
  box:SetAutoFocus(false)
  box:SetFontObject(MooSize.Font("ChatFontNormal"))
  box:SetWidth(390)
  box:SetHeight(180)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  scroll:SetScrollChild(box)
  window.box = box

  window.action = Button(-60)
  window.action:SetScript("OnClick", function() window.onPress(window.box:GetText()) end)
  window.close = Button(60)
  window.close:SetText("Close")
  window.close:SetScript("OnClick", function() window:Hide() end)
end

-- label and onPress are for the button next to Close, which gets the text of the box; leave them out for none
function FF.ShowWindow(title, note, text, label, onPress)
  if not window then
    Build()
  end

  window.title:SetText(title)
  window.note:SetText(note)
  window.box:SetText(text)
  window.onPress = onPress

  if label then
    window.action:SetText(label)
    window.action:Show()
  else
    window.action:Hide()
  end

  window:Show()
  window.box:SetFocus()
  window.box:HighlightText()
end

-- A question with two buttons. run and refuse are for the first and the second one; refuse may be missing.

local function BuildQuestion()
  question = CreateFrame("Frame", "FrostveilFinderQuestion", UIParent)
  question:SetWidth(420)
  question:SetFrameStrata("DIALOG")
  question:SetBackdrop(BACKDROP)
  FF.Drag(question, "question", "CENTER", -120, 120)
  tinsert(UISpecialFrames, "FrostveilFinderQuestion")

  question.title = MooSize.Text(question, "GameFontNormal")
  question.text = MooSize.Text(question, "GameFontHighlight")
  question.title:SetPoint("TOP", 0, -20)
  question.text:SetPoint("TOP", question.title, "BOTTOM", 0, -12)
  question.text:SetWidth(364)

  local never = CreateFrame("CheckButton", "FrostveilFinderNever", question, "UICheckButtonTemplate")

  question.never = never
  never:SetWidth(22)
  never:SetHeight(22)
  never:SetPoint("BOTTOMLEFT", 40, 50)
  never.label = MooSize.Text(never, "GameFontHighlightSmall")
  never.label:SetPoint("LEFT", never, "RIGHT", 3, 0)
  never.label:SetText("Never ask this again. /fv ask brings all questions back.")
  never:SetHitRectInsets(0, -300, 0, 0)

  for index, name in ipairs({ "yes", "no" }) do
    local button = FF.Flat(question, index == 1 and "main" or "plain")

    button:SetWidth(164)
    button:SetHeight(24)
    button:SetPoint("BOTTOM", index == 1 and -86 or 86, 20)
    button:SetScript("OnClick", function()
      question:Hide()

      if index == 1 and question.key and question.never:GetChecked() then
        FF.db.unasked = FF.db.unasked or {}
        FF.db.unasked[question.key] = true
      end

      if question.answers[index] then
        question.answers[index]()
      end
    end)
    question[name] = button
  end
end

-- key: what it's about, for the tick that makes it the last time, or nil for one that comes only once. /fv ask brings all of them back.
function FF.Ask(title, text, yes, no, run, refuse, key)
  if key and FF.db.unasked and FF.db.unasked[key] then
    return run()
  elseif not question then
    BuildQuestion()
  end

  question.answers, question.key = { run, refuse }, key
  question.never:SetChecked(false)

  if key then
    question.never:Show()
  else
    question.never:Hide()
  end

  question.title:SetText(title)
  question.text:SetText(text)
  question.yes:SetText(yes)
  question.no:SetText(no)
  question:SetHeight(question.text:GetHeight() + (key and 128 or 104))
  question:Show()
end

-- Predicted Gifts, see Likely.lua, are only for those who want them. This asks once, at the first login with 2.0.

FF.PREDICTED = "AI Predictive Algorithm - ~80% Hit Rate"

local QUESTION = "The Gifts aren't hidden just anywhere: nearly all known ones lie next to an NPC who stands still, and they keep a "
  .. "distance from each other. From that, an algorithm that an AI worked out says where the missing ones should be.\n\nThese are "
  .. "|cffffd100predictions, not finds|r. Expect about 8 out of 10 to be there. If you find nothing, /fv bad takes that one off your "
  .. "list.\n\nThey have grey icons and are called AI Predicted until somebody opens one. The arrow says if it's above or below you."

local function Answer(on)
  FF.SetLikely(on)
  FF.Say(on and "%s is on. |cffffd200/fv predicted|r turns it off." or "only real finds, the %s stays off. |cffffd200/fv predicted|r "
    .. "turns it on if you change your mind.", FF.PREDICTED)
end

function FF.AskLikely()
  FF.Ask("Frostveil Finder " .. FF.VERSION .. ": " .. FF.PREDICTED, QUESTION, "Show predicted Gifts", "No, only real finds",
    function() Answer(true) end, function() Answer(false) end)
end
