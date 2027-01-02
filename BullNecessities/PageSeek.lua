-- The window for Find: a line to type in, what there is for it, and at the right what the marked one says, with a button that leads there. A small button with a magnifying glass opens it, at the top of every window and
-- on the small bar, and so does /bull find.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Seek = BN.UI, BN.Seek
local format = string.format

local WIDE, HIGH = 660, 398
local LEFT, ROW, ROWS = 344, 21, 13     -- the list
local LINES = 192                       -- so high may the words at the right get

local window
local typed = ""
local linking = false                   -- somebody looks for a window to link in the chat, see LinkTo.lua
local chosen                            -- the entry that shows at the right
local list, question = {}, false

local function Title(one)
  -- the name of a mount or an Echo is one already
  return one.plenty and one.title or BN.Tongue(one.title)
end

local function Fill()
  if BN.Seek and strtrim(typed) ~= "" then
    list, question = Seek.Find(typed)
  else
    list, question = Seek.Often(), false
  end

  chosen = list[1]
end

-- into the chat instead, when that's something that others have, too
local function Link(one)
  local words = one and BN.LinkTo.Of(one)

  if words then
    local box = BN.LinkTo.box

    window:Hide()

    -- back into the line that somebody was writing in
    if box and box:IsVisible() then
      box:SetFocus()
    end

    BN.LinkTo.box = nil
    BN.Links.Put(BN.LinkTo.Text(words))
  elseif one then
    window.hint:SetText(UI.EMBER .. BN.Tongue("That's only here with you, so there's no link to it.") .. "|r")
  end
end

local function Go(one)
  if one and (linking or IsShiftKeyDown()) then
    Link(one)
  elseif one then
    window:Hide()
    PlaySound("igMainMenuOptionCheckBoxOn")
    BN.Safe(one.run)
    BN.Changed()
  end
end

-- what's said about an entry, as much of it as there's room for
local function Words(one)
  if one.echo then
    return BN.SpellText(one.echo.ids[one.echo.best])
  elseif one.kind == "lesson" then
    return BN.Tongue(one.lesson.text) .. (one.lesson.more and "\n\n" .. BN.Tongue(one.lesson.more) or "")
  end

  return BN.Tongue(one.text or "")
end

local function Draw()
  if not window or not window:IsShown() then
    return
  end

  for _, one in ipairs(list) do
    one.tip = nil
  end

  window.list.selected = chosen
  window.list:Set(list, "Nothing with these words.\n\nTry others, or copy your question for an AI: the button is below.")
  UI.Show(window.go, chosen)
  UI.Show(window.icon, chosen and chosen.icon)
  UI.Show(window.moo, chosen and chosen.moo and not chosen.icon)
  window.name:SetText(chosen and Title(chosen) or "")
  window.sort:SetText(chosen and BN.Tongue(Seek.KINDS[chosen.kind][1]) or "")
  window.words:SetText(chosen and Words(chosen) or "")

  -- a long name takes two lines, and the rest goes below it
  local high = math.max(12, window.name:GetHeight() or 0)
  local from = math.max(46, 10 + high + 22)

  window.sort:ClearAllPoints()
  window.sort:SetPoint("TOPLEFT", 44, -(12 + high + 2))
  window.words:ClearAllPoints()
  window.words:SetPoint("TOPLEFT", 12, -from)

  if chosen then
    window.go:Words(linking and "Link it in the chat" or chosen.button)

    if chosen.icon then
      window.icon:SetTexture(chosen.icon)
    elseif chosen.moo then
      UI.MooAt(window.moo, chosen.moo)
    end

    -- a long one gets smaller letters by being cut: the button leads to all of it
    if window.words:GetHeight() > LINES - from + 46 then
      local text = Words(chosen)

      while window.words:GetHeight() > LINES - from + 46 and #text > 80 do
        text = string.gsub(string.sub(text, 1, #text - 40), "%s+%S*$", "")
        window.words:SetText(text .. "...")
      end
    end
  end

  window.hint:SetText(linking and "Pick a window or a setting, and a click on the button puts a link to it into your line." or "Enter opens it. Shift-click links it in chat.")
  window.found:SetText(strtrim(typed) == "" and "What many look for" or question and "Answers to that" or BN.Speak("%s found", BN.Tongue(BN.Plural(#list, "thing"))))
end

local function Build()
  window = UI.Popup("BullNecessitiesSeek", WIDE, HIGH)
  MooSkin.Fill(UI.Art(window, "Lens", 16, -15, 20), "ink")
  UI.Line(window, "GameFontNormalLarge", 44, -16, 300):SetText("Find anything")
  window.shut = UI.Button(window, "x", WIDE - 38, -12, 22, function() window:Hide() end, "quiet", 22)
  window.input = UI.Input(window, 16, -46, WIDE - 32, 120, "Type a word or a question: how do I get orbs?", function(text)
    typed = text
    Fill()
    Draw()
  end, function() Go(chosen) end)
  window.found = UI.Line(window, "GameFontHighlightSmall", 18, -73, LEFT - 20)
  MooSkin.Ink(window.found, "soft")
  window.list = UI.List(window, 16, -90, LEFT, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 4, -2, ROW - 5)
    row.moo = UI.Moo(row, 1, 4, -2, ROW - 5)
    row.name = UI.Line(row, "GameFontHighlight", ROW + 5, -4, LEFT - ROW - 108)
    row.kind = UI.Line(row, "GameFontHighlightSmall", LEFT - 98, -5, 82, "RIGHT")
    row.kind:SetTextColor(0.68, 0.62, 0.72)
  end, function(row, one)
    UI.Show(row.icon, one.icon)
    UI.Show(row.moo, one.moo and not one.icon)

    if one.icon then
      row.icon:SetTexture(one.icon)
    elseif one.moo then
      UI.MooAt(row.moo, one.moo)
    end

    row.name:SetText(Title(one))
    row.kind:SetText(BN.Tongue(Seek.KINDS[one.kind][1]))
  end, function(one, which)
    -- the first click says what it is, the second one goes there. A right-click goes at once.
    if chosen == one or which == "RightButton" or IsShiftKeyDown() then
      Go(one)
    else
      chosen = one
      Draw()
    end
  end)

  local box = UI.Box(window, LEFT + 26, -90, WIDE - LEFT - 42, ROWS * ROW)

  window.icon = UI.Icon(box, 10, -10, 26)
  window.moo = UI.Moo(box, 1, 10, -10, 26)
  window.name = UI.Label(box, "GameFontNormal", 44, -10, WIDE - LEFT - 96)
  window.sort = UI.Line(box, "GameFontHighlightSmall", 44, -27, WIDE - LEFT - 96)
  window.sort:SetTextColor(0.68, 0.62, 0.72)
  window.words = UI.Label(box, "GameFontHighlightSmall", 12, -46, WIDE - LEFT - 66)
  window.go = UI.Button(box, "", 10, 32 - ROWS * ROW, WIDE - LEFT - 62, function() Go(chosen) end, "main", 24)
  window.paper = UI.Button(window, "Copy for an AI", WIDE - 158, 28 - HIGH, 126, function()
    window:Hide()
    UI.CodeBox("For an AI outside of the game", "The game can't talk to an AI. Copy this with Ctrl-C and paste it into Claude, ChatGPT or any other one. Your question and your character are in it, but no names.", Seek.Paper(
      typed))
  end, "plain", 20)
  UI.Tip(window.paper, "Copy for an AI", "What you've typed, and everything about your character that it needs: Echoes, affixes, talents, glyphs, gear and stats.")
  window.hint = UI.Line(window, "GameFontHighlightSmall", 18, 22 - HIGH, 470)
  MooSkin.Ink(window.hint, "soft")
  window:SetScript("OnShow", function(self)
    self:Raise()
    Fill()
    Draw()
  end)
end

-- text: what somebody looks for. The window stays the same one, a second call without words closes it. link: what somebody picks goes into the chat as a link
function Seek.Open(text, link)
  if not BN.ready then
    return
  end

  linking = link and true or false

  if not window then
    Build()
  elseif window:IsShown() and (text or "") == "" and not link then
    window:Hide()
    return
  end

  typed = text or ""
  window.input:Write(typed)
  window:Show()
  Fill()
  Draw()
  window.input:SetFocus()
end

function Seek.IsOpen()
  return window ~= nil and window:IsShown() and true or false
end

-- the small button that opens it, for the top of a window
function Seek.Button(parent, x, y, size)
  local button = UI.Button(parent, "", x, y, size, function() Seek.Open() end, "quiet", size)

  button.glass = UI.Art(button, "Lens", 3, -3, size - 6, size - 6, "OVERLAY")
  button.glass:SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(button, "Find anything", "Modules, settings, mounts, Echoes, affixes, builds, and answers to a question in plain words. /bull find does the same.")

  return button
end

-- for the checks: what one sees
function Seek.State()
  return window, list, chosen
end
