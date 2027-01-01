-- One bag: a view of Moo's Piggy Bank with everything in one window, your own bags, the game's bank, the Extended bank and the Warband bank. The color behind a thing says where it lies. A click moves it,
-- and so does dragging it to another color. At a bank it comes up by itself, in the place of the game's window, and with the Toolbelt's bank that's anywhere. See Storage.lua for what's in the banks and how
-- it moves, and OneBag.lua for bags that are put on and for the ways between two banks.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local SIZE, STEP = 30, 33               -- of a place, and from one to the next
local ROWS, MANY = 7, 20                -- lines, and how many places a line has
local HALF = 10                         -- by place: so many of them are for your own bags at the left. Then comes a gap, and the rest is for the banks.
local HIGH = ROWS * STEP + 6
local SMALL, NEXT = 25, 27              -- a bag in the line below, and from one to the next
local SPARES = 4                        -- so many bags that could be put on have room there
local CHIPS = { 104, 86, 130, 112 }     -- how wide the four at the top are
local PLACES, COLOR = TP.BAGPLACES, {}

for _, one in ipairs(PLACES) do
  COLOR[one[1]] = one
end

local view = { chips = {}, bags = {}, spares = {} }
local into, words = "warband", ""
local held                              -- the stack that's being dragged
local chosen                            -- the bag of yours that you've picked for a change: its number, or nil
local only                              -- it has come up for a letter, so it only shows your "bags"
local lent = false                      -- and it goes with that letter

local function Seen(place)
  local off = TP.opt.bagoff

  if only then
    return place == only
  end

  return type(off) ~= "table" or not off[place]
end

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
  elseif a.place ~= b.place then
    return a.place < b.place
  end

  return a.bag * 1000 + a.slot < b.bag * 1000 + b.slot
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

-- how many places are taken and how many there are, nil when nobody knows
local function Room(place)
  if place ~= "bags" then
    return TP.BankRoom(place)
  end

  local used, all = 0, 0

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      used, all = used + (GetContainerItemLink(bag, slot) and 1 or 0), all + 1
    end
  end

  return used, all
end

local function Failed(ok, why)
  if not ok then
    TP.Tell(why, true)
  end
end

-- something in a bank that isn't open: the Toolbelt's one opens, and it comes out by itself
local function FetchOld(stack)
  local ok, why = TP.OpenPart("bank", true)

  if not ok then
    return TP.Tell(TP.Owns("bank") and why or "That's what lay there when you were at your bank the last time. Go to one first.", true)
  end

  local found

  TP.Wait(8, function()
    local stacks, told = TP.BankStacks()

    if not TP.AtBank() or not told[stack.place] then
      return
    end

    for _, one in ipairs(stacks) do
      if one.place == stack.place and one.key == stack.key and (not found or one.count > found.count) then
        found = one
      end
    end

    return found ~= nil, "It isn't there any more."
  end, function(there, problem)
    if there then
      Failed(TP.TakeStack(found))
    else
      TP.Tell(problem, true)
    end
  end)
end

local function Click(stack)
  -- A spell like Disenchant waits for a thing. In your bags a button of the game's own kind takes that click, see TP.AimCover, so it only gets here when there is none. Nothing may move then.
  if TP.Aiming() then
    return TP.Tell(stack.place ~= "bags" and "Your spell only reaches what's in your bags. Press Escape, take this out with a click, and cast it again."
      or InCombatLockdown() and "In a fight the game doesn't let a spell go on something in here. Its own bags can do that." or "Your spell still waits for a thing. Click without Shift, Ctrl or Alt.", true)
  end

  if stack.old then
    FetchOld(stack)
  elseif stack.place ~= "bags" then
    Failed(TP.TakeStack(stack))
  elseif TP.AtBank() then
    Failed(TP.PutStack(stack.bag, stack.slot, into))
  elseif not TP.Letter.Add(stack.bag, stack.slot) then
    -- without a bank it's like in the game's own bags: onto the cursor, and from there wherever you want
    PickupContainerItem(stack.bag, stack.slot)
  end
end

-- Dragging

local ghost                             -- what lies in the Extended bank or the Piggy Bank can't be on the game's cursor, so this follows the mouse

local function Ghost(texture)
  if not ghost then
    ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetWidth(SIZE)
    ghost:SetHeight(SIZE)
    ghost.icon = UI.Icon(ghost, 0, 0, SIZE)
    ghost:SetScript("OnUpdate", function(self)
      local x, y = GetCursorPosition()
      local scale = UIParent:GetEffectiveScale()

      self:ClearAllPoints()
      self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 6, y / scale - 4)
    end)
  end

  ghost.icon:SetTexture(texture)
  UI.Show(ghost, texture)
end

local function Drag(stack)
  if not stack or stack.old then
    return
  end

  held = stack
  GameTooltip:Hide()

  if stack.place == "bags" or stack.place == "bank" then
    PickupContainerItem(stack.bag, stack.slot)
  else
    Ghost(stack.icon or TP.Icon(stack.key))
  end
end

-- where the thing on the game's cursor comes from. It can be out of the game's own bags, too.
local fromBag, fromSlot

hooksecurefunc("PickupContainerItem", function(bag, slot) fromBag, fromSlot = bag, slot end)

-- it's let go over a color
local function Receive(to)
  local link = fromBag and CursorHasItem() and not held and GetContainerItemLink(fromBag, fromSlot)

  if not link or not to then
    return false
  end

  local place = fromBag >= 0 and fromBag <= 4 and "bags" or "bank"

  ClearCursor()

  if place ~= to then
    Failed(TP.CarryStack({ place = place, bag = fromBag, slot = fromSlot, key = TP.Key(link), link = link, count = select(2, GetContainerItemInfo(fromBag, fromSlot)) or 1 }, to))
  end

  TP.Changed()

  return true
end

local function Drop()
  local stack, over = held, GetMouseFocus()
  local to = type(over) == "table" and over.bagplace

  held = nil

  if ghost then
    ghost:Hide()
  end

  -- somewhere else it stays on the cursor, for a trade, a letter or whatever is open there
  if stack and to then
    ClearCursor()

    if to ~= stack.place then
      Failed(TP.CarryStack(stack, to))
    end

    TP.Changed()
  end
end

local function Color(texture, place, light)
  local color = COLOR[place][3]

  texture:SetTexture(color[1] * light, color[2] * light, color[3] * light, 1)
end

local function Note(stack)
  if stack.old then
    return format(TP.Owns("bank") and "In the %s. Click: opens your bank and takes it out." or "In the %s, when you were at your bank the last time.", TP.PlaceName(stack.place))
  elseif stack.place ~= "bags" then
    return format("In the %s. Click: into your bags. You can also drag it to another color.", TP.PlaceName(stack.place))
  elseif TP.AtBank() then
    return format("Click: puts it into the %s. You can also drag it to another color.", TP.PlaceName(into))
  elseif TP.Letter.Open() then
    return "Click: into your letter. Ctrl-click: all that you have of it."
  end

  return "Right-click: uses it. Click or drag: picks it up."
end

-- Ctrl or Alt: everything with this name goes into the letter
local function Several(stack)
  return stack.place == "bags" and (IsControlKeyDown() or IsAltKeyDown()) and TP.Letter.Fill(stack.bag, stack.slot) and true or false
end

local function Enter(self)
  local stack = self.stack

  local function Still()
    return self.stack ~= nil and stack ~= nil and self.stack.place == "bags" and self.stack.bag == stack.bag and self.stack.slot == stack.slot
  end

  if self.free then
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(format("%s: %d free", COLOR[self.bagplace][2], self.free), 1, 1, 1)
    GameTooltip:AddLine("Drag something here and it goes there.", 0.71, 0.68, 0.64, 1)
    GameTooltip:Show()
  elseif not stack or held then
    return
  elseif stack.place == "bags" and TP.AimCover(self, stack.bag, stack.slot, Still) then
    return
  elseif stack.place == "bags" and TP.Study(self, stack.bag, stack.slot, function() Click(stack) end, Note(stack), Still) then
    return
  elseif stack.place == "bags" and TP.UseCover(self, stack.bag, stack.slot, Note(stack), function() Click(stack) end, function() return Several(stack) end, Still) then
    return
  else
    UI.ShowItem(self, stack.link or stack.key and TP.Link(stack.key), Note(stack))
  end
end

local function Cell(row, index)
  local cell = CreateFrame("Button", nil, row)

  cell:SetPoint("TOPLEFT", 3 + (index - 1) * STEP, -2)
  cell:SetWidth(SIZE)
  cell:SetHeight(SIZE)
  -- the color of its place all around the picture
  cell.back = cell:CreateTexture(nil, "BACKGROUND")
  cell.back:SetPoint("TOPLEFT", -1, 1)
  cell.back:SetPoint("BOTTOMRIGHT", 1, -1)
  cell.icon = UI.Icon(cell, 3, -3, SIZE - 6)
  -- good things have a rim in their color
  cell.rim = {}

  for side, one in ipairs({ { "TOPLEFT", "TOPRIGHT", 2, -2, -2, -2, nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 2, 2, -2, 2, nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 2, -2, 2, 2, 1 }, { "TOPRIGHT", "BOTTOMRIGHT", -2, -2, -2, 2, 1 } }) do
    local line = cell:CreateTexture(nil, "OVERLAY")

    line:SetPoint(one[1], one[3], one[4])
    line:SetPoint(one[2], one[5], one[6])
    line:SetWidth(one[7] or 1)
    line:SetHeight(one[8] or 1)
    cell.rim[side] = line
  end

  cell.count = UI.Label(cell, "NumberFontNormalSmall", 0, -SIZE + 14, SIZE - 4, "RIGHT")
  cell.more = UI.Label(cell, "GameFontHighlightSmall", 0, -9, SIZE, "CENTER")
  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:RegisterForDrag("LeftButton")
  cell:SetScript("OnClick", function(self, which)
    local lock = which == "RightButton" and not TP.Aiming() and self.stack and self.stack.place == "bags" and not CursorHasItem() and not TP.AtBank() and TP.GearLock(self.stack.link)

    if lock then
      lock.TryGear(self.stack.bag, self.stack.slot)
    elseif Receive(self.bagplace) then
      return
    elseif self.stack and TP.Aiming() then
      Click(self.stack)
    elseif self.stack and not Several(self.stack) and not UI.LinkItem(self.stack.link or TP.Link(self.stack.key)) then
      Click(self.stack)
      TP.Changed()
    end
  end)
  cell:SetScript("OnDragStart", function(self) Drag(self.stack) end)
  cell:SetScript("OnDragStop", Drop)
  cell:SetScript("OnReceiveDrag", function(self) Receive(self.bagplace) end)
  cell:SetScript("OnEnter", Enter)
  cell:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return cell
end

local function Paint(row, line)
  row.cells = row.cells or {}

  for index = 1, MANY do
    local cell, one = row.cells[index], line[index]

    if not cell then
      cell = Cell(row, index)
      row.cells[index] = cell
    end

    local stack = one and not one.free and one or nil

    cell.stack, cell.free, cell.bagplace = stack, one and one.free, one and one.place
    UI.Show(cell, one)

    if one then
      local color = stack and ITEM_QUALITY_COLORS[stack.quality] or ITEM_QUALITY_COLORS[1]

      Color(cell.back, one.place, one.free and 0.55 or one.old and 0.6 or 1)
      UI.Show(cell.icon, stack)
      cell.count:SetText(stack and stack.count > 1 and stack.count or "")
      cell.more:SetText(one.free and "+" .. one.free or "")

      if stack then
        cell.icon:SetTexture(stack.icon or TP.Icon(stack.key))
        cell.icon:SetAlpha((stack.locked or stack.old) and 0.4 or 1)
      end

      for _, side in ipairs(cell.rim) do
        side:SetTexture(color.r, color.g, color.b, stack and stack.quality > 1 and (stack.old and 0.4 or 0.95) or 0)
      end
    end
  end
end

-- everything as lines: your bags at the left and the banks at the right, each place on lines of its own, or all of it by kind. The free places of each one are a single one with a number.
local function Lines(stacks)
  local lines, byPlace = {}, {}

  -- from: the line above the first one. left and wide: which part of the lines it takes. Returns its last line.
  local function Add(list, from, left, wide)
    for index, one in ipairs(list) do
      local line = from + math.ceil(index / wide)

      lines[line] = lines[line] or {}
      lines[line][left + (index - 1) % wide + 1] = one
    end

    return from + math.ceil(#list / wide)
  end

  local function Free(list, place)
    local used, all = Room(place)

    if words == "" and (place == "bags" or TP.AtBank()) and used and all and all > used then
      list[#list + 1] = { place = place, free = all - used }
    end
  end

  if TP.opt.bagorder == "kind" then
    local list = Sorted(stacks)

    for _, place in ipairs(PLACES) do
      if Seen(place[1]) then
        Free(list, place[1])
      end
    end

    Add(list, 0, 0, MANY)

    return lines, #list, false
  end

  local many, last, banks = 0, 0, false

  for _, stack in ipairs(stacks) do
    byPlace[stack.place] = byPlace[stack.place] or {}
    byPlace[stack.place][#byPlace[stack.place] + 1] = stack
  end

  for _, place in ipairs(PLACES) do
    banks = banks or place[1] ~= "bags" and Seen(place[1])
  end

  local apart = banks and Seen("bags")

  for _, place in ipairs(PLACES) do
    if Seen(place[1]) then
      local list = Sorted(byPlace[place[1]] or {})

      Free(list, place[1])
      many = many + #list

      if not apart then
        last = Add(list, last, 0, MANY)
      elseif place[1] == "bags" then
        Add(list, 0, 0, HALF)
      else
        last = Add(list, last, HALF + 1, MANY - HALF - 1)
      end
    end
  end

  return lines, many, apart
end

-- The four at the top: what their colors mean, how full they are, and a click hides one of them
local function Chip(page, index, x)
  local place = PLACES[index]
  local chip = CreateFrame("Button", nil, page)

  chip.bagplace = place[1]
  chip:SetPoint("TOPLEFT", x, 0)
  chip:SetWidth(CHIPS[index])
  chip:SetHeight(20)
  chip.back = chip:CreateTexture(nil, "BACKGROUND")
  chip.back:SetAllPoints()
  UI.Edge(chip, 0.7)
  chip.label = UI.Label(chip, "GameFontHighlightSmall", 3, -4, CHIPS[index] - 6, "CENTER")
  chip:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  chip:SetScript("OnReceiveDrag", function(self) Receive(self.bagplace) end)
  chip:SetScript("OnClick", function(self, which)
    if Receive(self.bagplace) then
      return
    end

    local off = type(TP.opt.bagoff) == "table" and TP.opt.bagoff or {}

    -- it has only shown your bags, so the first click brings the others back
    if only then
      only = nil
      TP.Changed()
      return
    end

    local alone = Seen(place[1])

    for _, one in ipairs(PLACES) do
      alone = alone and (one[1] == place[1] or not Seen(one[1]))
    end

    if which == "RightButton" then
      -- only this one, and once more: all of them
      for _, one in ipairs(PLACES) do
        off[one[1]] = not alone and one[1] ~= place[1] or nil
      end
    else
      off[place[1]] = Seen(place[1]) or nil
    end

    TP.opt.bagoff = off
    TP.Changed()
  end)
  UI.Tip(chip, place[2], "Everything with this color lies there. A click hides it or shows it again, a right-click shows only this one. Drag something here and it goes there.")

  return chip
end

-- The bags themselves

-- one that you have on. index: 1 to 4 on you, 5 to 11 in the bank
local function Worn(page, index)
  local square = UI.Square(page, (index - 1) * NEXT + (index > 4 and 10 or 0), -HIGH - 38, SMALL)

  square.size = UI.Label(square, "NumberFontNormalSmall", 0, -SMALL + 12, SMALL - 1, "RIGHT")
  square.lit = square:CreateTexture(nil, "OVERLAY")
  square.lit:SetTexture("Interface\\Buttons\\CheckButtonHilight")
  square.lit:SetBlendMode("ADD")
  square.lit:SetAllPoints()
  square.lit:Hide()
  square:SetScript("OnClick", function(self)
    if self.link and UI.LinkItem(self.link) then
      return
    end

    chosen = chosen ~= self.worn.bag and self.worn.bag or nil
    TP.Changed()
  end)
  square:SetScript("OnEnter", function(self)
    local one = self.worn

    if one.link then
      UI.ShowItem(self, one.link, format("%d of %d places are taken. A click picks this one, then a click on a new bag at the right puts that one on here. What's in here moves along by itself.", one.used, one.size))
    else
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("No bag here", 1, 1, 1)
      GameTooltip:AddLine("A click picks this place, then a click on a bag at the right puts it on here.", 0.71, 0.68, 0.64, 1)
      GameTooltip:Show()
    end
  end)

  return square
end

local slots, spare = {}, {}

-- where a new bag goes: where you've said, onto an empty place, or in place of the smallest one of its kind
local function Target(new)
  local best

  for _, one in ipairs(slots) do
    if chosen then
      best = best or one.bag == chosen and one or nil
    elseif not one.bank and (not one.link or one.family == new.family) and (not best or one.size < best.size) then
      best = one
    end
  end

  return best
end

local function Wear(new, old)
  local ok, why = TP.WearBag(new, old, function() chosen = nil end)

  if ok then
    TP.Tell(format("Putting %s on...", new.link))
  else
    TP.Tell(why, true)
  end
end

local function Spare(page, index)
  local square = UI.Square(page, 326 + (index - 1) * NEXT, -HIGH - 38, SMALL)

  square.size = UI.Label(square, "NumberFontNormalSmall", 0, -SMALL + 12, SMALL - 1, "RIGHT")
  square:SetScript("OnClick", function(self)
    local old = Target(self.new)

    if UI.LinkItem(self.new.link) then
      return
    elseif old then
      Wear(self.new, old)
    else
      TP.Tell("None of your bags takes one kind of thing like this one. Click the bag at the left that it should replace.", true)
    end
  end)
  square:SetScript("OnEnter", function(self)
    local old = Target(self.new)

    UI.ShowItem(self, self.new.link, not old and "Click the bag at the left that it should replace, then this one." or old.link and format("Click: puts it on in place of %s with %d places. What's in there moves along by itself.",
      old.link, old.size) or "Click: puts it on, there's a place for it.")
  end)

  return square
end

-- A spell that waits for a thing can come or go while the mouse already lies on one
local function Watch(page)
  local watch, aiming = CreateFrame("Frame", nil, page), false

  watch:SetScript("OnUpdate", function()
    if TP.Aiming() == aiming then
      return
    end

    aiming = not aiming

    local over = GetMouseFocus()

    if type(over) == "table" and over.bagplace and over.stack then
      Enter(over)
    end
  end)
end

-- Building and showing

local function Build(page)
  local x = 0

  view.page = page

  for index in ipairs(PLACES) do
    view.chips[index] = Chip(page, index, x)
    x = x + CHIPS[index] + 3
  end

  view.order = UI.Push(page, "", x + 2, 0, 70, function() TP.opt.bagorder = TP.opt.bagorder ~= "kind" and "kind" or "place" end)
  UI.Tip(view.order, "The order", "By place: your bags at the left and the banks at the right, each on lines of its own. By kind: all cloth next to each other and so on, and the colors say where each stack lies.")
  view.input = UI.Input(page, x + 82, 0, TP.WIDE - x - 84, 40, "Search", function(value)
    words = value
    TP.Changed()
  end)

  local box = UI.Box(page, 0, -23, TP.WIDE, HIGH)

  view.box = box
  view.grid = UI.List(box, 1, -3, TP.WIDE - 2, ROWS, STEP, {}, Paint, function() end)
  -- between your bags and the banks
  view.apart = box:CreateTexture(nil, "ARTWORK")
  view.apart:SetTexture(0.71, 0.68, 0.64, 0.45)
  view.apart:SetPoint("TOPLEFT", 4 + HALF * STEP + 15, -4)
  view.apart:SetPoint("BOTTOMLEFT", 4 + HALF * STEP + 15, 4)
  view.apart:SetWidth(1)
  view.none = UI.Label(box, "GameFontHighlight", 100, -90, TP.WIDE - 200, "CENTER")

  for index = 1, 11 do
    view.bags[index] = Worn(page, index)
  end

  for index = 1, SPARES do
    view.spares[index] = Spare(page, index)
  end

  view.worn = UI.Label(page, "GameFontHighlightSmall", 1, -HIGH - 26, 110)
  view.worn:SetText("Your bags")
  view.banks = UI.Label(page, "GameFontHighlightSmall", 4 * NEXT + 11, -HIGH - 26, 190)
  view.banks:SetText("In the bank")
  view.new = UI.Label(page, "GameFontHighlightSmall", 327, -HIGH - 26, 112)
  view.new:SetText("Click to put it on")
  view.hint = UI.Label(page, "GameFontHighlightSmall", 442, -HIGH - 26, TP.WIDE - 442)
  view.hint:SetText("A click in your bags sends it to:")
  view.into = UI.Choice(page, 440, -HIGH - 40, { { "bank", "Bank", 50 }, { "extended", "Extended bank", 98 }, { "warband", "Piggy Bank", 78 } }, function() return into end, function(value) into = value end)
  view.open = UI.Big(UI.Push(page, "Open my bank", 440, -HIGH - 38, 160, function() Failed(TP.OpenPart("bank", true)) end))
  view.tick = UI.Tick(page, 0, -HIGH - 68, 128, "Open at every bank", function(on)
    TP.opt.onebag = on
    TP.HushBank()
    TP.Turn()
  end)
  UI.Tip(view.tick, "Open this at every bank", "In the place of the game's window and Ebonhold's two. The button next to it shows the game's one, for more bags in the bank.")
  view.key = UI.Tick(page, 133, -HIGH - 68, 142, "Open with my bag key", function(on)
    TP.opt.bagkey = on
    TP.BagKey()
    TP.Turn()
  end)
  UI.Tip(view.key, "Open this with my bag key", "The key that opens your backpack or all bags opens this window. In a fight it still opens the game's own bags, because there nobody but the game may use things for you.")
  view.theirs = UI.Quiet(UI.Push(page, "The game's window", 279, -HIGH - 68, 112, TP.TheirBank))
  view.sort = UI.Quiet(UI.Push(page, "Sort", 394, -HIGH - 68, 45, function() TP.ShowSort() end))
  UI.Tip(view.sort, "Sort all banks", "Ore into a mining bag, herbs into a herb bag and so on, in whichever bank that bag is. Half-full stacks go together, and one kind lies next to each other. It shows first what would move.")
  -- what's in a bank already goes to the rest of it with one click. The first time you see the list before, so nothing goes that you want to keep with you.
  view.away = UI.Push(page, "", 442, -HIGH - 68, TP.WIDE - 442, function(_, button)
    if TP.me.matchseen and button ~= "RightButton" then
      Failed(TP.StoreMatches())
    else
      TP.ShowBulk(true, "there")
      TP.Tell("Untick what you want to keep with you, then click the button below the list. Next time it goes right away.")
    end
  end)
  view.away:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(view.away, "Put away what's in a bank already", function()
    local list, lines = TP.Matches(), {}

    for _, one in ipairs(list) do
      if not one.stays and #lines < 14 then
        lines[#lines + 1] = format("%s x%s: %s", TP.Colored(one.name, one.quality), TP.Number(one.count), one.words)
      end
    end

    return "Everything in your bags of which some lies in your bank, the Extended bank or Moo's Piggy Bank goes to the rest of it. As much as your quests and your queue want stays here.\n\n"
      .. (lines[1] and table.concat(lines, "\n") .. (#list > 14 and "\n..." or "") .. "\n\n" or "") .. "Right-click: the whole list, to untick what should stay in your bags."
  end)
  view.note = UI.Label(page, "GameFontHighlightSmall", 1, -HIGH - 92, TP.WIDE - 4)
  view.note:SetText("|cffffb85cThe auction house, vendors and the mailbox only see your bags, the brown ones.|r Click a thing in a bank to move it there.")
  Watch(page)
end

local function Refresh()
  local stacks, told = TP.BankStacks()
  local open = TP.AtBank()
  local here = {}

  if not open then
    stacks = TP.LastSeen()
  end

  for _, list in ipairs({ Mine(), stacks }) do
    for _, stack in ipairs(list) do
      if Seen(stack.place) then
        here[#here + 1] = stack
      end
    end
  end

  local lines, many, apart = Lines(here)

  view.grid:Set(lines)
  UI.Show(view.apart, apart and many > 0)
  view.none:SetText(many > 0 and "" or words ~= "" and "Nothing has this name." or "Click one of the four at the top to see what lies there.")

  for index, chip in ipairs(view.chips) do
    local place = PLACES[index]
    local used, all = Room(place[1])
    local on, tone = Seen(place[1]), place[4]
    local locked = place[1] == "warband" and TP.realm.warband.open == false

    if place[1] ~= "bags" and not open then
      used, all = nil, nil
    end

    Color(chip.back, place[1], on and 1 or 0.3)
    chip.label:SetTextColor(on and 1 or 0.55, on and 1 or 0.52, on and 1 or 0.55)
    chip.label:SetText(place[2] .. (locked and " (locked)" or used and all and format(" %d/%d", used, all) or used and " " .. used or open and place[1] ~= "bags" and not told[place[1]] and " ..." or ""))
  end

  view.order:SetText(TP.opt.bagorder == "kind" and "By kind" or "By place")
  view.into:Refresh()

  -- the bags themselves
  slots = TP.BagSlots()
  spare = TP.SpareBags(here)

  local better = TP.BetterBag(spare, slots)
  local banks = 0

  for index, square in ipairs(view.bags) do
    local one

    for _, slot in ipairs(slots) do
      one = one or slot.bag == index and slot or nil
    end

    square.worn, square.link = one, one and one.link
    UI.Show(square, one)

    if one then
      square.icon:SetTexture(one.link and one.icon or "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag")
      square.size:SetText(one.link and one.size or "")
      UI.Show(square.lit, chosen == one.bag or not chosen and better and better.old == one)
      banks = banks + (one.bank and 1 or 0)
    end
  end

  for index, square in ipairs(view.spares) do
    local new = spare[index]

    square.new = new
    UI.Show(square, new)

    if new then
      square.icon:SetTexture(select(10, GetItemInfo(new.link)) or TP.Icon(TP.Key(new.link)))
      square.size:SetText(new.size)
    end
  end

  UI.Show(view.banks, banks > 0)
  UI.Show(view.new, spare[1])
  view.new:SetText(better and "|cff80d88cBigger: click it|r" or "Click to put it on")

  for _, button in ipairs(view.into.buttons) do
    UI.Show(button, open)
  end

  local _, count = TP.Matches()
  local busy = TP.Storing()

  view.away:SetText(busy and format("On its way, %d of %d", busy.put, busy.all) or count > 0 and format("Put away what's there already (%s)", TP.Number(count)) or "Put away what's there already")
  UI.Enable(view.away, count > 0 and not busy and (open or TP.Owns("bank")))
  view.hint:SetText(open and "A click in your bags sends it to:" or "The banks are as you last saw them.")
  UI.Show(view.open, not open and TP.Owns("bank"))
  view.tick:SetChecked(TP.opt.onebag)
  view.key:SetChecked(TP.opt.bagkey)
  UI.Show(view.theirs, open)
  UI.Show(view.sort, open)
end

TP.PiggyView({ name = "bag", title = "One bag", wide = 76, build = Build, refresh = Refresh, hide = function()
  view.input:ClearFocus()
  held, chosen, only, lent = nil, nil, nil, false
end, parts = function()
  return { banks = view.box, bags = { view.page, -2, -HIGH - 24, 4 * NEXT + 4, 44 }, search = view.input, places = { view.page, 0, 2, 445, 24 }, into = { view.page, 438, -HIGH - 24, 238, 40 }, always = view.tick, sort = view.sort,
    key = view.key, away = view.away, note = { view.page, 0, -HIGH - 90, TP.WIDE, 16 } }
end })

-- At a bank that you've opened yourself. What this panel does there for a moment on its own doesn't bring anything up.
local came = false                      -- it has come up by itself, so it goes with the bank

-- the game's own bags would only lie on top of it, and everything that's in them is here
local function NoBags()
  CloseAllBags()

  for index = 1, NUM_CONTAINER_FRAMES or 0 do
    local bag = _G["ContainerFrame" .. index]

    if bag and bag:IsShown() then
      bag:Hide()
    end
  end
end

local function Up()
  NoBags()
  only, lent = nil, false
  TP.SetPiggy("bag")

  if TP.Visible() and not TP.IsOut("piggy") then
    TP.Go("piggy")
  else
    TP.PopOut("piggy")
  end
end

TP.On("BANKFRAME_OPENED", function()
  if TP.opt.onebag and not TP.Visiting() then
    came = came or not TP.IsOut("piggy") and not TP.Shows("piggy")
    Up()
  end
end)

TP.On("BANKFRAME_CLOSED", function()
  if came and TP.IsOut("piggy") then
    TP.PutBack("piggy")
  end

  came = false
  TP.Changed()
end)

-- for /mtp bag and the bag key: opens it or closes it. The banks show what was in them the last time, and a click on something there opens them.
function TP.ToggleBag()
  if TP.PiggyShows() == "bag" and (TP.IsOut("piggy") or TP.Shows("piggy")) then
    if TP.AtBank() then
      CloseBankFrame()
    end

    if TP.IsOut("piggy") then
      TP.PutBack("piggy")
    end
  else
    Up()
  end
end

-- For a letter: your own bags in a window next to it. It goes together with the letter, unless it was there before.
function TP.ShowBags()
  if TP.PiggyShows() == "bag" and (TP.IsOut("piggy") or TP.Shows("piggy")) then
    return
  end

  NoBags()
  TP.SetPiggy("bag")
  TP.PopOut("piggy")
  only, lent = "bags", true
  TP.Changed()
end

function TP.BagsDone()
  if lent and TP.IsOut("piggy") then
    TP.PutBack("piggy")
  end

  lent = false
end

local soon = false

for _, event in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "ITEM_LOCK_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED" }) do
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
