-- A window with a text box: copy your list out of it, or paste one over it and press Add.

local _, FF = ...

local window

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

  scroll:SetPoint("TOPLEFT", 22, -66)
  scroll:SetPoint("BOTTOMRIGHT", -42, 48)

  local box = CreateFrame("EditBox", nil, scroll)

  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal)
  box:SetWidth(390)
  box:SetHeight(180)
  box:SetScript("OnEscapePressed", function() window:Hide() end)
  scroll:SetScrollChild(box)
  window.box = box

  local function Button(text, x)
    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")

    button:SetWidth(100)
    button:SetHeight(22)
    button:SetPoint("BOTTOM", x, 18)
    button:SetText(text)

    return button
  end

  window.accept = Button("Add", -55)
  window.accept:SetScript("OnClick", function()
    local problem = window.onAccept(window.box:GetText())

    if problem then
      window.note:SetText("|cffff7f7f" .. problem .. "|r")
    else
      window:Hide()
    end
  end)
  Button("Close", 55):SetScript("OnClick", function() window:Hide() end)
end

-- onAccept gets the text and returns what is wrong with it, or nothing
function FF.ShowWindow(title, note, text, onAccept)
  if not window then
    Build()
  end

  window.title:SetText(title)
  window.note:SetText(note)
  window.box:SetText(text)
  window.onAccept = onAccept

  window:Show()
  window.box:SetFocus()
  window.box:HighlightText()
end
