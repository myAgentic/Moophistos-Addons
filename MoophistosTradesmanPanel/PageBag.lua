-- "Banks", the first view of Moo's Piggy Bank: your bags in the card at the left, and one of your three banks in the card at the right. A click on a thing brings it to the other card, and so does dragging it there.
-- Below them stand three buttons for many things at once, each with a line that says what it would do right now. At a bank all of this comes up by itself, in the place of the game's window, and with the
-- Toolbelt's bank that's anywhere. See Storage.lua for what's in the banks and how it moves, OneBag.lua for bags that are put on and for the ways between two banks, and PageStorage.lua for the three buttons.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local SIZE, STEP = 30, 32               -- of a place, and from one to the next
local ROWS, MANY = 6, 9                 -- lines, and how many places a line has
local CARD, GAP = 332, 12               -- how wide a card is, and what's between the two
local TOP, HEAD = 27, 38                -- above the cards, and the upper part of a card: picture, name and who can take something out
local HIGH = HEAD + ROWS * STEP + 4
local FOOT = TOP + HIGH + 4             -- so far down the three buttons begin
local SPARES = 8                        -- so many bags that could be put on have room
local PALE = 0.6                        -- what isn't there to be taken right now
local PLACES, KNOW = TP.BAGPLACES, {}

for _, one in ipairs(PLACES) do
  KNOW[one[1]] = one
end

local view = { bags = {}, spares = {}, acts = {} }
local into, words = "warband", ""       -- the bank at the right, and what's in the search
local held                              -- the stack that's being dragged
local chosen                            -- the bag of yours that you've picked for a change: its number, or nil
local only                              -- it has come up for a letter, so it only shows your "bags"
local lent = false                      -- and it goes with that letter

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

-- "the Piggy Bank", in the middle of a sentence
local function The(place)
  return place == "warband" and "the Piggy Bank" or place == "extended" and "your Extra bank" or place == "bank" and "your bank" or "your bags"
end

local function Note(stack)
  if stack.old then
    return TP.Owns("bank") and "Click: opens your bank and puts it into your bags." or format("It lay in %s when you were at your bank the last time.", The(stack.place))
  elseif stack.place ~= "bags" then
    return "Click: into your bags."
  elseif TP.AtBank() then
    return format("Click: into %s.", The(into))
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

  if not stack or held then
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

  cell:SetPoint("TOPLEFT", 8 + (index - 1) * STEP, -1)
  cell:SetWidth(SIZE)
  cell:SetHeight(SIZE)
  cell.icon = UI.Icon(cell, 0, 0, SIZE)
  -- good things have a rim in their color
  cell.rim = {}

  for side, one in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 0, 0, 0, nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 0, 0, 0, nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 0, 0, 0, 0, 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 0, 0, 0, 0, 1 } }) do
    local line = cell:CreateTexture(nil, "OVERLAY")

    line:SetPoint(one[1], one[3], one[4])
    line:SetPoint(one[2], one[5], one[6])
    line:SetWidth(one[7] or 1)
    line:SetHeight(one[8] or 1)
    cell.rim[side] = line
  end

  cell.count = UI.Label(cell, "NumberFontNormalSmall", 0, -SIZE + 14, SIZE - 4, "RIGHT")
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

    cell.stack, cell.bagplace = one, one and one.place
    UI.Show(cell, one)

    if one then
      local color, pale = ITEM_QUALITY_COLORS[one.quality] or ITEM_QUALITY_COLORS[1], one.locked and 0.4 or one.old and PALE or 1

      cell.count:SetText(one.count > 1 and one.count or "")
      cell.icon:SetTexture(one.icon or TP.Icon(one.key))
      cell.icon:SetAlpha(pale)

      for _, side in ipairs(cell.rim) do
        side:SetTexture(color.r, color.g, color.b, one.quality > 1 and pale * 0.95 or 0)
      end
    end
  end
end

-- one place as lines for its card, things of one kind next to each other
local function Lines(stacks, place)
  local here, lines = {}, {}

  for _, stack in ipairs(stacks) do
    here[#here + 1] = stack.place == place and stack or nil
  end

  for index, stack in ipairs(Sorted(here)) do
    local line = math.ceil(index / MANY)

    lines[line] = lines[line] or {}
    lines[line][(index - 1) % MANY + 1] = stack
  end

  return lines
end

-- a frame takes what's let go over it
local function Takes(frame)
  frame:EnableMouse(true)
  frame:SetScript("OnReceiveDrag", function(self) Receive(self.bagplace) end)
end

-- The bags themselves

-- one that you have on. index: 1 to 4 on you, 5 to 11 in the bank
local function Worn(page, index)
  local square = UI.Square(page, 20 + (index > 4 and index - 5 or index - 1) * 36, index > 4 and -126 or -66, SIZE)

  square.size = UI.Label(square, "NumberFontNormalSmall", 0, -SIZE + 13, SIZE - 2, "RIGHT")
  -- a golden line around it: this one is meant
  square.lit = CreateFrame("Frame", nil, square)
  square.lit:SetPoint("TOPLEFT", -1, 1)
  square.lit:SetPoint("BOTTOMRIGHT", 1, -1)
  square.lit:Hide()

  for _, line in ipairs(UI.Edge(square.lit)) do
    MooSkin.Fill(line, "gold")
  end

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
      UI.ShowItem(self, one.link, format("%d of %d places are taken. A click picks this one, then a click on a new bag below puts that one on here. What's in here moves along by itself.", one.used, one.size))
    else
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("No bag here", 1, 1, 1)
      GameTooltip:AddLine("A click picks this place, then a click on a bag below puts it on here.", 0.71, 0.68, 0.64, 1)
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
  local square = UI.Square(page, 20 + (index - 1) * 36, -186, SIZE)

  square.size = UI.Label(square, "NumberFontNormalSmall", 0, -SIZE + 13, SIZE - 2, "RIGHT")
  square:SetScript("OnClick", function(self)
    local old = Target(self.new)

    if UI.LinkItem(self.new.link) then
      return
    elseif old then
      Wear(self.new, old)
    else
      TP.Tell("None of your bags takes one kind of thing like this one. Click the bag above that it should replace.", true)
    end
  end)
  square:SetScript("OnEnter", function(self)
    local old = Target(self.new)

    UI.ShowItem(self, self.new.link, not old and "Click the bag above that it should replace, then this one." or old.link and format("Click: puts it on in place of %s with %d places. What's in there moves along by itself.",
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

-- The small window for them
local swap

local function BuildSwap()
  swap = UI.Popup("TradesmanPanelBags", 320, 240, "Change bags", nil, true)
  view.worn = MooSkin.Ink(UI.Label(swap, "GameFontHighlightSmall", 20, -48, 280), "soft")
  view.worn:SetText("You wear these")
  view.banks = MooSkin.Ink(UI.Label(swap, "GameFontHighlightSmall", 20, -108, 280), "soft")
  view.new = MooSkin.Ink(UI.Label(swap, "GameFontHighlightSmall", 20, -168, 280), "soft")

  for index = 1, 11 do
    view.bags[index] = Worn(swap, index)
  end

  for index = 1, SPARES do
    view.spares[index] = Spare(swap, index)
  end
end

local function RefreshSwap(stacks)
  slots, spare = TP.BagSlots(), TP.SpareBags(stacks)

  local better = TP.BetterBag(spare, slots)
  local banks = 0

  view.better = better

  if not swap or not swap:IsShown() then
    return
  end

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

  view.banks:SetText(banks > 0 and "In your bank" or TP.AtBank() and "Your bank has no places for bags yet. The game's window sells them." or "At a bank the bags in there show up here, too.")
  view.new:SetText(better and "Bigger: click it, and it's on. What's in the old one moves along." or spare[1] and "Click one to put it on" or "There's no other bag in your bags" .. (TP.AtBank() and " or banks." or "."))
end

-- Building and showing

-- a card: what lies in one place
local function Card(page, x)
  local card = UI.Box(page, x, -TOP, CARD, HIGH)

  card.art = UI.Icon(card, 9, -7, 24)
  card.name = UI.Label(card, "GameFontHighlight", 40, -5, 120)
  card.words = MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 40, -21, CARD - 48), "soft")
  card.words:SetHeight(13)
  card.room = MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 144, -6, CARD - 152, "RIGHT"), "soft")
  card.swap = UI.Quiet(UI.Push(card, "Change bags", 160, -3, 84, function()
    if not swap then
      BuildSwap()
    end

    UI.Show(swap, not swap:IsShown())
  end))
  card.swap:SetHeight(18)
  UI.Tip(card.swap, "Change bags", function()
    return "Shows the bags that you wear, those in your bank, and every other one that you could put on. What's in an old bag moves along by itself."
      .. (view.better and format("\n\nYou have a bigger one: %s with %d places.", view.better.new.link, view.better.new.size) or "")
  end)
  card.list = UI.List(card, 1, -HEAD, CARD - 2, ROWS, STEP, {}, Paint, function() end)
  card.list.bare = true
  card.none = MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 40, -HEAD - 76, CARD - 80, "CENTER"), "soft")
  Takes(card)
  Takes(card.list)

  for _, row in ipairs(card.list.rows) do
    Takes(row)
  end

  card.list.onRow = function(row)
    Takes(row)
    row.bagplace = card.bagplace
  end

  function card:Be(place)
    local know = KNOW[place]

    self.bagplace, self.list.bagplace = place, place

    for _, row in ipairs(self.list.rows) do
      row.bagplace = place
    end

    UI.Picture(self.art, know[3])
    self.name:SetText(know[2])
    self.words:SetText(know[4])
  end

  return card
end

-- one of the three buttons, with what it would do right now below it
local function Act(page, index, kind)
  local x = (index - 1) * 232
  local act = { kind = kind }

  act.go = UI.Push(page, TP.MOVES[kind].title, x, -FOOT, 212, function(_, button)
    TP.Move(kind, button == "RightButton")
  end)
  act.go:SetHeight(26)
  act.go:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  act.words = MooSkin.Ink(UI.Label(page, "GameFontHighlightSmall", x - 8, -FOOT - 28, 228, "CENTER"), "soft")
  act.words:SetHeight(13)
  UI.Tip(act.go, TP.MOVES[kind].title, function() return TP.MoveTip(kind) end)

  return act
end

local function Build(frame)
  local page = CreateFrame("Frame", nil, frame)

  page:SetPoint("TOPLEFT")
  page:SetWidth(TP.WIDE)
  page:SetHeight(frame:GetHeight() - 24)
  view.page = page
  view.input = UI.Input(page, 6, -2, CARD - 6, 40, "Search your bags and banks", function(value)
    words = value
    TP.Changed()
  end)
  view.mine, view.bank = Card(page, 0), Card(page, CARD + GAP)
  view.mine:Be("bags")
  view.bank:Be(into)

  -- the three banks, each with its picture. A thing can be let go over them, too.
  local options, wide = {}, (CARD - 8) / 3

  for index = 2, 4 do
    options[#options + 1] = { PLACES[index][1], PLACES[index][2], wide }
  end

  view.into = UI.Choice(page, CARD + GAP, 0, options, function() return into end, function(value) into = value end)

  for index, button in ipairs(view.into.buttons) do
    local know = PLACES[index + 1]

    button:SetHeight(24)
    button.bagplace = know[1]
    button.icon = UI.Icon(button, 8, -4, 16)
    UI.Picture(button.icon, know[3])
    button.label:ClearAllPoints()
    button.label:SetPoint("TOPLEFT", 28, -7)
    button.label:SetWidth(wide - 32)
    button.label:SetJustifyH("LEFT")
    button:SetScript("OnReceiveDrag", function(self) Receive(self.bagplace) end)
    UI.Tip(button, know[2], know[4] .. (know[5] and "\n\n" .. know[5] or ""))
  end

  -- with the bank shut: what was in there, pale, and the way to open it
  view.shut = CreateFrame("Frame", nil, view.bank)
  view.shut:SetPoint("TOPLEFT", 76, -HEAD - 74)
  view.shut:SetWidth(180)
  view.shut:SetHeight(34)
  view.shut:SetFrameLevel(view.bank:GetFrameLevel() + 12)
  view.shut.back = UI.Box(view.shut, 0, 0, 180, 34)
  view.shut.words = MooSkin.Ink(UI.Label(view.shut.back, "GameFontHighlightSmall", 6, -11, 168, "CENTER"), "soft")
  view.shut.words:SetText("Walk up to a banker.")
  view.open = UI.Push(view.shut, "Open my bank", 0, 0, 180, function()
    if view.open.act then
      view.open.act()
    else
      Failed(TP.OpenPart("bank", true))
    end
  end)
  view.open:SetHeight(34)

  for index, kind in ipairs({ "put", "share", "tidy" }) do
    view.acts[index] = Act(page, index, kind)
  end

  view.note = MooSkin.Ink(UI.Label(page, "GameFontHighlightSmall", 2, -FOOT - 43, TP.WIDE - 4), "soft")
  view.note:SetHeight(13)
  view.theirs = UI.Quiet(UI.Push(frame, "The game's window", TP.WIDE - 120, 0, 120, TP.TheirBank))
  view.theirs:ClearAllPoints()
  view.theirs:SetPoint("TOPLEFT", TP.WIDE - 120, -frame:GetHeight() + 22)
  UI.Tip(view.theirs, "The game's window", "The bank the way the game shows it, with Ebonhold's tabs for the other two below it. There you buy more room.")
  view.fold = TP.ByItself(frame, page)
  Watch(page)
end

-- "20 of 80"
local function Full(used, all)
  return used and all and format("%d of %d", used, all) or used and TP.Number(used) or ""
end

local function Refresh()
  local stacks, told = TP.BankStacks()
  local open, mine = TP.AtBank(), Mine()
  local locked = into == "warband" and TP.realm.warband.open == false
  local seen = not open and TP.SeenAt(into, into ~= "warband" and TP.name or nil)

  if not open then
    stacks = TP.LastSeen()
  end

  local own, lines = Lines(mine, "bags"), (only or locked) and {} or Lines(stacks, into)

  view.mine.list:Set(own)
  view.mine.room:SetText(Full(Room("bags")))
  view.mine.none:SetText(own[1] and "" or words ~= "" and "Nothing in your bags has this name." or "Your bags are empty.")

  -- the other side: a bank, or nothing but a few words while you write a letter
  for _, part in ipairs({ view.bank.art, view.bank.name, view.bank.words, view.bank.room }) do
    UI.Show(part, not only)
  end

  for index, button in ipairs(view.into.buttons) do
    UI.Show(button, not only)
    button.icon:SetAlpha(index == 3 and TP.realm.warband.open == false and 0.4 or 1)
  end

  view.into:Refresh()
  view.bank:Be(into)
  view.bank.list:Set(lines)
  view.bank.room:SetText(locked and "" or open and Full(Room(into)) or seen and "As you saw it " .. TP.Ago(seen) or "")
  UI.Show(view.bank.swap, open and into == "bank" and not only)
  view.bank.none:SetText(only and "You're writing a letter. A click in your bags puts a thing into it, and with Ctrl all that you have of it." or locked
    and "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank: the game's window has a tab for it." or lines[1] and "" or words ~= "" and format("Nothing in %s has this name.", The(into)) or open
    and (into == "bank" or told[into]) and "Nothing in here yet. Click something in your bags, and it goes in here." or open and (TP.HasWarband() and "One moment..." or "Is Ebonhold's own addon switched on?") or "")

  local way = only and "Show my banks" or locked and open and "The game's window" or not open and TP.Owns("bank") and "Open my bank"

  UI.Show(view.shut, way or not open and not only)
  UI.Show(view.shut.back, not way)
  UI.Show(view.open, way)

  if way then
    view.open:SetText(way)
    view.open.act = only and function() only = nil end or locked and open and TP.TheirBank or nil
    UI.Look(view.open, way == "Open my bank" and "main" or "quiet")
  end

  -- below the words when there are some
  view.shut:SetPoint("TOPLEFT", 76, -HEAD - ((only or locked) and 124 or 74))

  for _, act in ipairs(view.acts) do
    UI.Show(act.go, not only)
    UI.Show(act.words, not only)

    if not only then
      local now = TP.MoveNow(act.kind)

      act.go:SetText(now.busy and "Stop" or TP.MOVES[act.kind].title)
      UI.Look(act.go, act.kind == "put" and now.can and not now.busy and "main" or "quiet")
      UI.Enable(act.go, now.busy or now.can)
      act.words:SetText(now.words)
    end
  end

  view.note:SetText(TP.BulkBlind() and UI.ORANGE .. "Materials stay in your bags for now: a headline in your quest log is folded up, so I can't see what your contracts still want.|r"
    or "What your quests and your queue need stays in your bags.")
  UI.Show(view.theirs, open and not (locked and not only))
  UI.Show(view.fold.head, not only)
  view.fold:Refresh()

  for _, stack in ipairs(stacks) do
    mine[#mine + 1] = stack
  end

  RefreshSwap(mine)
end

TP.PiggyView({ name = "banks", title = "Banks", wide = 70, place = 1, build = Build, refresh = Refresh, show = function() view.fold:Show() end, hide = function()
  view.input:ClearFocus()
  view.fold:Hide()
  held, chosen, only, lent = nil, nil, nil, false

  if swap then
    swap:Hide()
  end
end, parts = function()
  return { bags = view.mine, banks = view.bank, places = { view.page, CARD + GAP - 2, 2, CARD + 4, 28 }, search = view.input, away = view.acts[1].go, share = view.acts[2].go, sort = view.acts[3].go,
    acts = { view.page, -4, -FOOT + 2, TP.WIDE + 8, 46 }, note = { view.page, 0, -FOOT - 41, TP.WIDE, 16 }, swap = view.mine.swap, always = view.fold.head }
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
  TP.SetPiggy("banks", TP.AtBank())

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
  if TP.PiggyShows() == "banks" and (TP.IsOut("piggy") or TP.Shows("piggy")) then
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
  if TP.PiggyShows() == "banks" and (TP.IsOut("piggy") or TP.Shows("piggy")) then
    return
  end

  NoBags()
  TP.SetPiggy("banks", true)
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
    if not soon and TP.PiggyShows() == "banks" and (TP.Shows("piggy") or TP.IsOut("piggy")) then
      soon = true
      TP.After(0.1, function()
        soon = false
        TP.Changed()
      end)
    end
  end)
end
