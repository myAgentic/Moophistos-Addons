-- Moo Chat: copying what was said, and pasting a text with several lines. No addon can put anything into the clipboard, only a text box can, when you press Ctrl+C in it. So the talk turns into one, in the
-- same place: mark what you want with the mouse, or click a line to take all of it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local abs, max, min = math.abs, math.max, math.min
local concat, gmatch, gsub = table.concat, string.gmatch, string.gsub

local TOP = 31                          -- room above the text for the words that say how it works
local LETTERS = 30000                   -- so much of a very long talk, from its end. With more in one text box the game would stop for a moment.
local STEP = 42                         -- how far one turn of the mouse wheel goes

-- only what one can read: no colors, links and pictures
function BN.Bare(text)
  text = gsub(gsub(text, "||", "\1"), "|T.-|t ?", "")
  text = gsub(gsub(text, "|H.-|h(.-)|h", "%1"), "|c%x%x%x%x%x%x%x%x", "")

  return (gsub(gsub(gsub(text, "|n", " "), "|r?", ""), "\1", "||"))
end

-- the line of the text that this place is in, all of it: where it begins and ends
local function Around(text, place)
  local first, last = 0, #text

  for spot in gmatch(text, "()\n") do
    if spot > place then
      last = spot - 1
      break
    end

    first = spot
  end

  return first, last
end

-- What lies outside of the window isn't seen, but it would still take the mouse, also from the line to write in below it
local function Reach(sheet)
  local down = sheet.scroll:GetVerticalScroll()

  sheet.note:SetHitRectInsets(0, 0, down, max(0, sheet.note:GetHeight() - down - sheet.scroll:GetHeight()))
end

local function Scroll(sheet, to)
  sheet.scroll:SetVerticalScroll(max(0, min(to, sheet.scroll:GetVerticalScrollRange())))
  Reach(sheet)
end

-- So far that one sees the cursor: with a marked line, and when somebody pulls further than the window goes
local function Follow(sheet)
  local top, now, room = sheet.spot, sheet.scroll:GetVerticalScroll(), sheet.scroll:GetHeight()

  if top < now then
    Scroll(sheet, top)
  elseif top + sheet.tall > now + room then
    Scroll(sheet, top + sheet.tall - room)
  else
    Scroll(sheet, now)
  end
end

local function Mark(sheet, first, last)
  sheet.note:SetFocus()
  sheet.note:SetCursorPosition(last)
  sheet.note:HighlightText(first, last)
end

local function Build(view)
  local sheet = CreateFrame("Frame", nil, view.back)
  local scroll = CreateFrame("ScrollFrame", nil, sheet)
  local note = CreateFrame("EditBox", nil, scroll)
  local downX, downY

  sheet.scroll, sheet.note, sheet.text = scroll, note, ""
  sheet:SetAllPoints(view.back)
  sheet:SetFrameLevel(view.talk:GetFrameLevel() + 6)
  sheet:EnableMouse(true)
  sheet:Hide()
  MooSkin.Fill(UI.Soft(sheet, nil, 6), "card")
  UI.Edge(sheet, 0.22)
  sheet.hint = UI.Label(sheet, "GameFontHighlightSmall", 7, -5, 100)
  MooSkin.Ink(sheet.hint, "soft")
  sheet.done = UI.Button(sheet, "Done", 0, 0, 76, function() BN.CopyChat(view, false) end, "plain", 20)
  UI.Tip(sheet.done, "Back to the talk", "Escape does it, too.")

  scroll:SetPoint("TOPLEFT", 7, -TOP)
  scroll:SetScrollChild(note)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, turn)
    sheet.up, sheet.spot = nil, nil
    Scroll(sheet, self:GetVerticalScroll() - turn * STEP)
  end)
  -- the game works out how high the text is a moment after it's there
  scroll:SetScript("OnScrollRangeChanged", function(self)
    if sheet.spot then
      Follow(sheet)
    else
      Scroll(sheet, sheet.up and self:GetVerticalScrollRange() - sheet.up or self:GetVerticalScroll())
    end
  end)

  note:SetPoint("TOPLEFT")
  note:SetMultiLine(true)
  note:SetAutoFocus(false)
  note:SetMaxLetters(0)
  note:SetFontObject(MooSize.Font("GameFontHighlight"))
  note:SetJustifyH("LEFT")
  note:EnableMouse(true)

  if note.SetIndentedWordWrap then
    note:SetIndentedWordWrap(true)
  end

  -- it's only for reading
  note:SetScript("OnTextChanged", function(self)
    if self:GetText() ~= sheet.own then
      self:SetText(sheet.text)
      sheet.own = self:GetText()
    end
  end)
  note:SetScript("OnEscapePressed", function() BN.CopyChat(view, false) end)
  note:SetScript("OnEnterPressed", function()
    BN.CopyChat(view, false)
    view:Focus()
  end)
  note:SetScript("OnCursorChanged", function(_, _, y, _, high)
    if sheet.follows then
      sheet.up, sheet.spot, sheet.tall = nil, -y, high
      Follow(sheet)
    end
  end)
  note:SetScript("OnMouseDown", function()
    downX, downY = GetCursorPosition()
    sheet.follows = true
  end)
  -- a click without pulling takes the whole line
  note:SetScript("OnMouseUp", function(self, which)
    local x, y = GetCursorPosition()

    if which ~= "RightButton" and downX and abs(x - downX) + abs(y - downY) < 6 then
      Mark(sheet, Around(sheet.text, self:GetCursorPosition()))
    end
  end)
  sheet:SetScript("OnHide", function(self)
    self:Hide()
    note:ClearFocus()
  end)

  function sheet:Fit()
    local wide, high = view.back:GetWidth(), view.back:GetHeight()

    self.hint:SetWidth(max(40, wide - 96))
    self.done:ClearAllPoints()
    self.done:SetPoint("TOPLEFT", wide - 82, -5)
    scroll:SetWidth(max(20, wide - 14))
    scroll:SetHeight(max(20, high - TOP - 6))
    note:SetWidth(max(20, wide - 14))
  end

  view.sheet = sheet

  return sheet
end

-- Turns the talk into text that can be marked, or back. at: when a line was said that's marked right away. up: how far above its end the talk is.
function BN.CopyChat(view, on, at, up)
  local sheet = view.sheet

  if not on then
    if sheet then
      sheet:Hide()
    end

    return
  end

  sheet = sheet or Build(view)

  local list, count = BN.ChatPlain()
  local first, letters, parts, from, to = #list + 1, 0, {}, nil, nil

  while first > 1 and letters + #list[first - 1][1] < LETTERS do
    first = first - 1
    letters = letters + #list[first][1] + 1
  end

  letters = 0

  for index = first, #list do
    local one = list[index]

    parts[#parts + 1] = one[1]

    if at and one[2] == at and not from then
      from, to = letters, letters + #one[1]
    end

    letters = letters + #one[1] + 1
  end

  sheet.key, sheet.count = view.key, count
  sheet.text = concat(parts, "\n")
  sheet.up, sheet.spot, sheet.follows = not from and (up or 0) or nil, nil, from ~= nil
  sheet.hint:SetText("Mark it with the mouse, or click a line. Then press Ctrl+C.")
  sheet.done:Words("Done")
  sheet:Show()
  sheet:Fit()
  sheet.note:SetText(sheet.text)
  sheet.own = sheet.note:GetText()

  if from then
    Mark(sheet, from, to)
  elseif sheet.up then
    Scroll(sheet, sheet.scroll:GetVerticalScrollRange() - sheet.up)
  end
end

-- Another talk is open now, or something new was said in this one
function BN.CopyFresh(view, key, count)
  local sheet = view.sheet

  if not sheet or not sheet:IsShown() then
    return
  elseif sheet.key ~= key then
    sheet:Hide()
    return
  end

  local new = count - sheet.count

  sheet.done:Words(new > 0 and BN.Speak("Done (%d new)", new) or "Done")
end

-- A text with several lines. The line of a chat takes only one, and the game would glue them together without a space.
function BN.PasteChat(view)
  UI.CodeBox("Paste a longer text", "Ctrl+V puts it in here. Moo Chat writes it into your line, with a space for every new line. A long one goes out as several messages.", nil, "Into my line", function(text)
    text = strtrim((gsub(text, "%s*[\r\n]+%s*", " ")))

    if text == "" then
      return false
    end

    view:Focus()
    view.box:Insert(text)
  end)
end
