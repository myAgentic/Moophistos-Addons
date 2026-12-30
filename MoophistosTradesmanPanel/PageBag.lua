-- One bag: a view of Moo's Piggy Bank with everything that lies in the game's bank, in the Extended bank and in the Warband bank, sorted, as if it was one big bag, and your own bags next to it. A click
-- takes a stack out or puts it away. At a bank it comes up by itself, in the place of the game's window. See Storage.lua for what's in the banks and how it moves.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, lower, min, ceil = string.format, string.lower, math.min, math.ceil

local SIZE, STEP = 30, 33               -- of a place, and from one to the next
local ROWS, MANY, FEW = 8, 14, 5        -- lines, and how many places a line has at the left and at the right
local LEFT = MANY * STEP + 22
local PLACES = { { "bank", "Bank", 58 }, { "extended", "Extended bank", 98 }, { "warband", "Piggy Bank", 78 } }

local view = {}
local place, into, words = "all", "warband", ""

-- name, kind and quality for the order: things of one kind lie next to each other, the best ones first
local function Known(stack)
  local name, _, quality, _, _, class, kind = GetItemInfo(stack.link or stack.key and TP.Link(stack.key) or stack.id or 0)
  local thing, good

  if not name and stack.key then
    thing, good = TP.Thing(stack.key)
  end

  stack.name, stack.quality = name or thing or format("Item %d", stack.id or 0), quality or good or 1
  stack.class, stack.kind = class or "~", kind or "~"

  return stack
end

local function Before(a, b)
  if a.class ~= b.class then
    return a.class < b.class
  elseif a.kind ~= b.kind then
    return a.kind < b.kind
  elseif a.quality ~= b.quality then
    return a.quality > b.quality
  elseif a.name ~= b.name then
    return a.name < b.name
  elseif a.count ~= b.count then
    return a.count > b.count
  end

  return a.bag * 1000 + a.slot < b.bag * 1000 + b.slot
end

-- one long list of stacks as lines with so many places
local function Lines(list, wide)
  local lines = {}

  for index, stack in ipairs(list) do
    local at = ceil(index / wide)

    lines[at] = lines[at] or {}
    lines[at][#lines[at] + 1] = stack
  end

  return lines
end

local function Sorted(list)
  local kept = {}

  for _, stack in ipairs(list) do
    Known(stack)

    if words == "" or TP.HasWord(stack.name, words) then
      kept[#kept + 1] = stack
    end
  end

  table.sort(kept, Before)

  return kept
end

local function Mine()
  local list = {}

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link then
        local icon, count, locked = GetContainerItemInfo(bag, slot)

        list[#list + 1] = { place = "bags", bag = bag, slot = slot, id = TP.Id(TP.Key(link)), key = TP.Key(link), link = link, icon = icon, count = count or 1, locked = locked }
      end
    end
  end

  return list
end

-- the place for what you click in your bags: the bank that you look at, or the one that's picked below
local function Goal()
  return place ~= "all" and place or into
end

local function Click(stack)
  if stack.place == "bags" then
    local ok, why = TP.PutStack(stack.bag, stack.slot, Goal())

    if not ok then
      TP.Tell(why, true)
    end
  else
    TP.TakeStack(stack)
  end
end

local function Cell(row, index)
  local cell = CreateFrame("Button", nil, row)

  cell:SetPoint("TOPLEFT", 3 + (index - 1) * STEP, -2)
  cell:SetWidth(SIZE)
  cell:SetHeight(SIZE)
  cell.icon = UI.Icon(cell, 1, -1, SIZE - 2)
  -- good things have a rim in their color
  cell.rim = {}

  for side, one in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
    local line = cell:CreateTexture(nil, "OVERLAY")

    line:SetPoint(one[1])
    line:SetPoint(one[2])
    line:SetWidth(one[3] or 1)
    line:SetHeight(one[4] or 1)
    cell.rim[side] = line
  end

  cell.count = UI.Label(cell, "NumberFontNormalSmall", 0, -SIZE + 12, SIZE - 2, "RIGHT")
  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:SetScript("OnClick", function(self)
    if self.stack and not UI.LinkItem(self.stack.link or TP.Link(self.stack.key)) then
      Click(self.stack)
      TP.Changed()
    end
  end)
  cell:SetScript("OnEnter", function(self)
    local stack = self.stack

    if stack and stack.place == "bags" and TP.Study(self, stack.bag, stack.slot, function() Click(stack) end, format("Click: puts it into the %s.", TP.PlaceName(Goal()))) then
      return
    elseif stack then
      UI.ShowItem(self, stack.link or stack.key and TP.Link(stack.key), stack.place == "bags" and format("Click: puts it into the %s.", TP.PlaceName(Goal())) or format("In the %s. Click: takes it out.", TP.PlaceName(stack.place)))
    end
  end)
  cell:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return cell
end

local function Paint(many)
  return function(row, line)
    row.cells = row.cells or {}

    for index = 1, many do
      local cell, stack = row.cells[index], line[index]

      if not cell then
        cell = Cell(row, index)
        row.cells[index] = cell
      end

      cell.stack = stack
      UI.Show(cell, stack)

      if stack then
        local color = ITEM_QUALITY_COLORS[stack.quality] or ITEM_QUALITY_COLORS[1]

        cell.icon:SetTexture(stack.icon or TP.Icon(stack.key))
        cell.icon:SetAlpha(stack.locked and 0.35 or 1)
        cell.count:SetText(stack.count > 1 and stack.count or "")

        for _, line_ in ipairs(cell.rim) do
          line_:SetTexture(color.r, color.g, color.b, stack.quality > 1 and 0.9 or 0.25)
        end
      end
    end
  end
end

local function Grid(parent, wide, many)
  return UI.List(parent, 1, -3, wide - 2, ROWS, STEP, {}, Paint(many), function() end)
end

local function Build(page)
  local options = { { "all", "All three", 62 } }

  for index, one in ipairs(PLACES) do
    options[index + 1] = one
  end

  view.page = page
  view.places = UI.Choice(page, 0, 0, options, function() return place end, function(value) place = value end)
  view.input = UI.Input(page, 318, -1, LEFT - 318, 40, "Search", function(value)
    words = value
    TP.Changed()
  end)

  local box = UI.Box(page, 0, -24, LEFT, ROWS * STEP + 6)

  view.box = box
  view.grid = Grid(box, LEFT, MANY)
  view.none = UI.Label(box, "GameFontHighlight", 40, -96, LEFT - 80, "CENTER")
  view.open = UI.Big(UI.Push(box, "Open my bank", LEFT / 2 - 90, -150, 180, function()
    local ok, why = TP.OpenPart("bank", true)

    if not ok then
      TP.Tell(why, true)
    end
  end))

  local right = TP.WIDE - LEFT - 8

  UI.Label(page, "GameFontNormal", LEFT + 10, -5, right):SetText("Your bags")
  view.bags = UI.Box(page, LEFT + 8, -24, right, ROWS * STEP + 6)
  view.mine = Grid(view.bags, right, FEW)
  view.rooms = UI.Label(page, "GameFontHighlightSmall", 2, -ROWS * STEP - 36, LEFT)
  view.hint = UI.Label(page, "GameFontHighlightSmall", LEFT + 10, -ROWS * STEP - 36, right)
  view.hint:SetText("A click puts it into:")
  view.into = UI.Choice(page, LEFT + 8 - 58, -ROWS * STEP - 52, PLACES, function() return Goal() end, function(value)
    into = value

    if place ~= "all" then
      place = value
    end
  end)
  view.tick = UI.Tick(page, 0, -ROWS * STEP - 54, 190, "Open this at every bank", function(on)
    TP.opt.onebag = on
    TP.HushBank()
    TP.Turn()
  end)
  UI.Tip(view.tick, "Open this at every bank", "In the place of the game's window and Ebonhold's two. The button next to it shows the game's one, for bags in the bank and more room.")
  view.theirs = UI.Quiet(UI.Push(page, "The game's window", 200, -ROWS * STEP - 54, 130, function() TP.GameBank() end))
  view.sort = UI.Push(page, "Sort", 338, -ROWS * STEP - 54, 80, function() TP.ShowSort() end)
  UI.Tip(view.sort, "Sort all banks", "Ore into a mining bag, herbs into a herb bag and so on, in whichever bank that bag is. Half-full stacks go together, and one kind lies next to each other. It shows first what would move.")
end

local function Refresh()
  local stacks, told = TP.BankStacks()
  local open, here = TP.AtBank(), {}

  for _, stack in ipairs(stacks) do
    if place == "all" or stack.place == place then
      here[#here + 1] = stack
    end
  end

  local list = Sorted(here)

  view.places:Refresh()
  view.into:Refresh()
  view.grid:Set(open and Lines(list, MANY) or {})
  view.mine:Set(Lines(Sorted(Mine()), FEW))
  view.none:SetText(not open and "Open a bank, then everything that's in it lies here: the bank, the Extended bank and Moo's Piggy Bank as one bag." or not list[1] and (words ~= "" and "Nothing has this name." or
    not (told.extended and told.warband) and "One moment, the banks are still telling what's in them..." or "Nothing in here.") or "")
  UI.Show(view.open, not open and TP.Owns("bank"))
  UI.Show(view.into.buttons and view.into.buttons[1] or nil, true)

  local parts = {}

  for _, one in ipairs(PLACES) do
    local used, all = TP.BankRoom(one[1])

    if open and used and (one[1] ~= "warband" or TP.realm.warband.open ~= false) then
      parts[#parts + 1] = format(all and "%s %d of %d" or "%s %d", one[2], used, all or 0)
    end
  end

  view.rooms:SetText(table.concat(parts, ",  "))
  view.tick:SetChecked(TP.opt.onebag)
  UI.Show(view.theirs, open)
end

TP.PiggyView({ name = "bag", title = "One bag", wide = 76, build = Build, refresh = Refresh, hide = function() view.input:ClearFocus() end, parts = function()
  return { banks = view.box, bags = view.bags, search = view.input, places = { view.page, 0, 2, 300, 24 }, into = { view.page, LEFT - 54, -ROWS * STEP - 48, 250, 26 }, always = view.tick, sort = view.sort }
end })

-- At a bank that you've opened yourself. What this panel does there for a moment on its own doesn't bring anything up.
local came = false                      -- it has come up by itself, so it goes with the bank

TP.On("BANKFRAME_OPENED", function()
  if TP.opt.onebag and not TP.Visiting() then
    came = not TP.IsOut("piggy") and not TP.Shows("piggy")
    TP.SetPiggy("bag")

    if TP.Visible() and not TP.IsOut("piggy") then
      TP.Go("piggy")
    else
      TP.PopOut("piggy")
    end
  end
end)

TP.On("BANKFRAME_CLOSED", function()
  if came and TP.IsOut("piggy") then
    TP.PutBack("piggy")
  end

  came = false
  TP.Changed()
end)

local soon = false

for _, event in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "ITEM_LOCK_CHANGED" }) do
  TP.On(event, function()
    if not soon and TP.PiggyShows() == "bag" and (TP.Shows("piggy") or TP.IsOut("piggy")) then
      soon = true
      TP.After(0.1, function()
        soon = false
        TP.Changed()
      end)
    end
  end)
end
