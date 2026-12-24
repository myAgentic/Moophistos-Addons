-- A window with a text box, to copy a code out of or to paste one into.

local _, FF = ...

local window

local function Button(x)
  local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")

  button:SetWidth(110)
  button:SetHeight(22)
  button:SetPoint("BOTTOM", x, 18)

  return button
end

local function Build()
  window = CreateFrame("Frame", "FrostveilFinderWindow", UIParent)
  window:SetWidth(460)
  window:SetHeight(300)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 32, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })
  window:EnableMouse(true)
  tinsert(UISpecialFrames, "FrostveilFinderWindow")

  window.title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  window.title:SetPoint("TOP", 0, -18)

  window.note = window:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  window.note:SetPoint("TOP", window.title, "BOTTOM", 0, -6)
  window.note:SetWidth(410)

  local scroll = CreateFrame("ScrollFrame", "FrostveilFinderScroll", window, "UIPanelScrollFrameTemplate")

  scroll:SetPoint("TOPLEFT", 22, -70)
  scroll:SetPoint("BOTTOMRIGHT", -42, 48)

  local box = CreateFrame("EditBox", nil, scroll)

  box:SetMultiLine(true)
  box:SetMaxLetters(0)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal)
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
