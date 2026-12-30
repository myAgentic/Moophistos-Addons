-- The third view of the page Professions: how to become a Tormented Artisan, step by step, for each profession. See Artisan.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local SIDE, GAP = 140, 8                -- like on the other two views
local MAIN = TP.WIDE - SIDE - GAP
local ROWS, HIGH, FIRST = 6, 40, -49

local view = { trades = {}, rows = {} }
local picked                            -- the profession that shows

local TICK = "Interface\\RaidFrame\\ReadyCheck-Ready"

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
    local button = UI.Flat(side, 4, -4 - (index - 1) * 21, SIDE - 8, function(self) picked = self.name end)

    button:SetHeight(20)
    button.name = one.name
    button.icon = UI.Icon(button, 3, -3, 14)
    button.label:ClearAllPoints()
    button.label:SetPoint("TOPLEFT", 21, -5)
    button.label:SetWidth(SIDE - 34)
    button.label:SetJustifyH("LEFT")
    view.trades[index] = button
  end

  view.souls = UI.Label(side, "GameFontHighlightSmall", 8, -222, SIDE - 16)
  view.souls:SetHeight(36)
  view.souls:SetJustifyV("TOP")
  -- what players have found out about this profession
  view.tip = UI.Push(side, "Tip: legendary ring", 6, -262, SIDE - 12, function() TP.ShowRing() end)
  UI.Tip(view.tip, "Tip: a legendary ring", "Jewelcrafters can make one: an epic titanium ring, 40 fragments from Molten Core, and the affix anvil. A click shows the way, and how many fragments you have.")

  local box = UI.Box(frame, SIDE + GAP, -26, MAIN, 290)

  view.box = box
  view.title = UI.Label(box, "GameFontNormal", 10, -8, 300)
  view.title:SetHeight(14)
  UI.Hint(box, MAIN - 24, -8, "The Circle of the Remnant", "Nine Torment Masters stand in Dalaran, one for each of these professions. Whoever has found all nine gets this achievement, and with "
    .. "it a little more Soul Ashes for good.")
  view.makes = UI.Label(box, "GameFontHighlightSmall", 10, -23, MAIN - 40)
  view.makes:SetHeight(25)
  view.makes:SetJustifyV("TOP")

  for index = 1, ROWS do
    local row = CreateFrame("Frame", nil, box)

    row:SetPoint("TOPLEFT", 1, FIRST - (index - 1) * HIGH)
    row:SetWidth(MAIN - 2)
    row:SetHeight(HIGH - 1)
    row.back = row:CreateTexture(nil, "BACKGROUND")
    row.back:SetAllPoints()
    row.tick = UI.Icon(row, 9, -3, 14)
    row.number = UI.Label(row, "GameFontNormal", 9, -3, 16, "CENTER")
    row.title = UI.Label(row, "GameFontHighlight", 32, -2, 372)
    row.title:SetHeight(13)
    row.note = UI.Label(row, "GameFontHighlightSmall", 32, -15, 372)
    row.note:SetHeight(25)
    row.note:SetJustifyV("TOP")
    row.go = UI.Quiet(UI.Push(row, "", MAIN - 122, -8, 112, function() row.step.run() end))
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
    button:Paint(format("%s %s|r", one.title, one.done and UI.GREEN .. "done" or UI.GREY .. (one.rank or "")), button.name == name and "chosen")
  end

  view.souls:SetText(state.learned and UI.GREEN .. "You have Torment Artisan.|r" or state.souls and format("%sArtisan Souls:|r %d of %d", UI.GREY, state.souls, state.need) or UI.GREY
    .. "Open the skill tree once, then I see your Artisan Souls.|r")
  view.title:SetText(name == "gathering" and "Gathering for Tormented Artisans" or format("Tormented Artisan: %s", state.title))
  view.makes:SetText(state.info.makes)
  UI.Show(view.tip, name == "jewelcrafting")

  for index, row in ipairs(view.rows) do
    local step = steps[index]

    UI.Show(row, step)

    if step then
      row.step = step
      row.back:SetTexture(1, 0.75, 0.35, step == nextOne and 0.1 or index % 2 == 0 and 0.03 or 0)
      UI.Show(row.tick, step.done)
      row.tick:SetTexture(TICK)
      row.number:SetText(step.done and "" or tostring(index))
      row.title:SetText((step.done and UI.GREEN or step == nextOne and "|cffffd200" or "") .. step.title .. "|r")
      row.note:SetText(UI.GREY .. step.note .. "|r")
      row.go:SetText(step.button or "")
      UI.Show(row.go, step.button)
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
