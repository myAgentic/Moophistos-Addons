-- The third view of the page Professions: how to become a Tormented Artisan, step by step, for each profession. See Artisan.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format
local floor, max, min = math.floor, math.max, math.min

local SIDE, GAP = 140, 8                -- like on the other two views
local MAIN = TP.WIDE - SIDE - GAP
local ROWS, FIRST = 6, -42
local LOW, HIGH, ROOM = 20, 52, 246      -- a step that's done is one line, an open one has more to say, and that's how much room there is for all of them

local view = { trades = {}, rows = {} }
local picked                            -- the profession that shows

-- One line of the list at the left of these views: a picture, a name, and its number at the right. line:Paint(name, number, chosen, missing): missing ones are there to look at, in gray.
function TP.SideRow(side, y, high, onClick)
  local line = CreateFrame("Button", nil, side)

  line:SetPoint("TOPLEFT", 4, y)
  line:SetWidth(SIDE - 8)
  line:SetHeight(high)
  UI.Row(line, "HIGHLIGHT", high, "veil")
  line.icon = UI.Icon(line, 6, -(high - 14) / 2, 14)
  line.label = UI.Label(line, "GameFontHighlightSmall", 26, -(high - 12) / 2, 74)
  line.label:SetHeight(13)
  line.number = MooSkin.Ink(UI.Label(line, "GameFontHighlightSmall", 88, -(high - 12) / 2, 36, "RIGHT"), "faint")
  line.number:SetHeight(13)
  line:SetScript("OnClick", function(self)
    onClick(self)
    TP.Changed()
  end)

  -- another place and height
  function line:Put(where, tall)
    if self.where ~= where or self:GetHeight() ~= tall then
      self.where = where
      self:SetPoint("TOPLEFT", 4, where)
      self:SetHeight(tall)
      self.icon:SetPoint("TOPLEFT", 6, -(tall - 14) / 2)
      self.label:SetPoint("TOPLEFT", 26, -(tall - 12) / 2)
      self.number:SetPoint("TOPLEFT", 88, -(tall - 12) / 2)
    end
  end

  function line:Paint(name, number, chosen, missing)
    if chosen and not self.chosen then
      self.chosen = UI.Picked(self, "BORDER", high)
    end

    if self.chosen then
      UI.Show(self.chosen, chosen)
    end

    self.label:SetWidth(number and 74 or 100)
    self.label:SetText(name)
    self.number:SetText(number or "")
    self.icon:SetAlpha(missing and not chosen and 0.45 or 1)
    MooSkin.Ink(self.label, chosen and "ink" or missing and "faint" or "ink")
  end

  return line
end

-- the first one that this character has, or any
local function Mine()
  for _, trade in ipairs(TP.Trades()) do
    if TP.ArtisanInfo(trade.name) then
      return trade.name
    end
  end

  return TP.ARTISANS[1].name
end

-- the step that's next: the first one that isn't done
local function Next(steps)
  for _, step in ipairs(steps) do
    if step.done == false then
      return step
    end
  end
end

function TP.BuildArtisan(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.frame = frame

  local side = UI.Box(frame, 0, -26, SIDE, 290)

  view.side = side

  for index, one in ipairs(TP.ARTISANS) do
    local button = TP.SideRow(side, -4 - (index - 1) * 21, 20, function(self) picked = self.name end)

    button.name = one.name
    view.trades[index] = button
  end

  view.souls = UI.Label(side, "GameFontHighlightSmall", 10, -222, SIDE - 20)
  view.souls:SetHeight(36)
  view.souls:SetJustifyV("TOP")
  -- what players have found out about this profession
  view.tip = UI.Quiet(UI.Push(side, "Tip: legendary ring", 6, -262, SIDE - 12, function() TP.ShowRing() end))
  UI.Tip(view.tip, "Tip: a legendary ring", "Jewelcrafters can make one: an epic titanium ring, 40 fragments from Molten Core, and the affix anvil. A click shows the way, and how many fragments you have.")

  local box = UI.Box(frame, SIDE + GAP, -26, MAIN, 290)

  view.box = box
  view.title = UI.Label(box, "GameFontNormal", 10, -8, 300)
  view.title:SetHeight(14)
  UI.Hint(box, MAIN - 24, -8, "The Circle of the Remnant", "Nine Torment Masters stand in Dalaran, one for each of these professions. Whoever has found all nine gets this achievement, and with "
    .. "it a little more Soul Ashes, permanently.")
  view.makes = MooSkin.Ink(UI.Label(box, "GameFontHighlightSmall", 10, -24, MAIN - 20), "soft")
  view.makes:SetHeight(13)

  for index = 1, ROWS do
    local row = CreateFrame("Frame", nil, box)

    row:SetWidth(MAIN - 2)
    row:SetHeight(HIGH)
    row.back = UI.Picked(row, "BACKGROUND", HIGH)
    UI.Show(UI.Under(row), index < ROWS)
    row.tick = UI.Art(row, "Tick", 11, -5, 12, 12, "ARTWORK", "good")
    row.number = MooSkin.Ink(UI.Label(row, "GameFontHighlight", 9, -4, 16, "CENTER"), "faint")
    row.title = UI.Label(row, "GameFontHighlight", 32, -4, MAIN - 166)
    row.title:SetHeight(13)
    row.note = MooSkin.Ink(UI.Label(row, "GameFontHighlightSmall", 32, -18, MAIN - 166), "soft")
    row.note:SetJustifyV("TOP")
    row.go = UI.Quiet(UI.Push(row, "", MAIN - 122, -15, 112, function() row.step.run() end))
    row:EnableMouse(true)
    UI.Tip(row, function() return row.step and row.step.done and row.step.title or nil end, function() return row.step.note end)
    view.rows[index] = row
  end

  return frame
end

-- bar, main: the bar at the bottom and its big button, which the three views share
function TP.RefreshArtisan(bar, main)
  local name = picked or Mine()
  local steps, state = TP.ArtisanSteps(name)
  local nextOne = Next(steps)

  for _, button in ipairs(view.trades) do
    local one = TP.Artisan(button.name)

    button.icon:SetTexture("Interface\\Icons\\" .. (one.icon or "INV_Misc_QuestionMark"))
    button:Paint(one.title, one.done and UI.GREEN .. "done|r" or one.rank, button.name == name)
  end

  view.souls:SetText(state.learned and UI.GREEN .. "Torment Artisan: learned|r" or state.souls and format("%sArtisan Souls:|r %d of %d", UI.GREY, state.souls, state.need) or UI.GREY
    .. "Open the skill tree once, then I see your Artisan Souls.|r")
  view.title:SetText(name == "gathering" and "Gathering for Tormented Artisans" or format("Tormented Artisan: %s", state.title))
  view.makes:SetText(state.info.makes)
  UI.Show(view.tip, name == "jewelcrafting")

  local done, y = 0, FIRST

  for _, step in ipairs(steps) do
    done = done + (step.done and 1 or 0)
  end

  -- open steps share the room that the others leave
  local tall = min(HIGH, floor((ROOM - done * LOW) / max(1, #steps - done)))

  for index, row in ipairs(view.rows) do
    local step = steps[index]

    UI.Show(row, step)

    if step then
      local high = step.done and LOW or tall

      row.step = step
      row:SetPoint("TOPLEFT", 1, y)
      row:SetHeight(high)
      row.note:SetHeight(max(12, high - 18))
      row.go:SetPoint("TOPLEFT", MAIN - 122, -(high - 22) / 2)
      y = y - high
      UI.Show(row.back, step == nextOne)
      UI.Show(row.tick, step.done)
      row.number:SetText(step.done and "" or tostring(index))
      row.title:SetText(step.title)
      MooSkin.Ink(row.title, step == nextOne and "goldink" or step.done and "soft" or "ink")
      row.note:SetText(step.done and "" or step.note)
      row.go:SetText(step.button or "")
      UI.Show(row.go, step.button and not step.done)
    end
  end

  view.next = nextOne or state.done and { title = "You're a Tormented Artisan", note = format("%s: you know %d Tormented %s.", state.title, state.tormented, state.tormented == 1 and "recipe"
    or "recipes"), button = "Show them", run = function() TP.ShowRecipes(name, "tormented") end } or steps[1]
  -- one sentence is enough down there
  bar:Write(nextOne and "Next: " .. view.next.title or view.next.title, string.match(view.next.note, "^(.-%.) ") or view.next.note, "", "Interface\\Icons\\" .. (state.icon or "INV_Misc_QuestionMark"))
  main:SetText(view.next.button or "")
  UI.Show(main, view.next.button)
  UI.Enable(main, true)
end

function TP.ArtisanNext()
  if view.next and view.next.run then
    view.next.run()
  end
end

-- shows the guide for a profession, or for the first one that you have
function TP.PickArtisan(name)
  picked = TP.ArtisanInfo(name or "") and name or nil
end

function TP.ArtisanParts()
  return view.side, view.box
end
