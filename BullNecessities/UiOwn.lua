-- Bars of your own in MooUI (Moophisto's wish): "Add a bar", how many slots, and it stands in the middle of the screen, ready to be dragged anywhere. Ten of them at most, with one to 24 slots each.
--
-- They don't use the game's action slots. Of those there are only 120, the game's own bars have them all, and warriors, druids and rogues need more than half of them for stances, forms and stealth. So each slot here
-- keeps by itself what's in it, and a click casts that through the game's own secure button. Nothing on any other bar changes.
--
-- All of it belongs to one character, because another one has other skills, and each of the two sets of talents has its own skills on the same bars. Like everything that can be clicked to cast, a bar can't be
-- changed in a fight.

local _, BN = ...
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua

local My, UI = BN.MooUI, BN.UI
local ceil, max, min = math.ceil, math.max, math.min
local format, gsub, match = string.format, string.gsub, string.match

local BARS, SLOTS = 10, 24
local SIZE, GAP = 34, 3                 -- as on the other bars
local DRIVES = "[target=vehicle,exists,bonusbar:5] hide; show"  -- see UiBars.lua
local RIDES = "[target=vehicle,exists,bonusbar:5] ride; walk"
local GONE = { point = 5, x = 0, y = 0, off = true }            -- the place of a bar that isn't there
local QUESTION = "INV_MISC_QUESTIONMARK"

local Own = { BARS = BARS, SLOTS = SLOTS }

My.Own = Own

local pieces = {}                       -- a bar's number -> its piece
local held = {}                         -- a bar's number -> all buttons that have been made for it

-- What's kept: { slots, at = its place, see My.At, with rows = how many stand side by side, has = { [set of talents] = { [slot] = what's in it } }, keys = { [slot] = "SHIFT-F" } }
-- In a slot: { kind = "spell", name, rank, icon }, { kind = "item", id, name, icon }, { kind = "macro", name, body, icon }, { kind = "mount" or "pet", id = its spell, name, icon } or { kind = "set", name, icon }

local function Kept()
  return BN.Under(My.Mine(), "bars")
end

function Own.Get(id)
  local piece = My.by[id]

  return piece and piece.own and Kept()[piece.own] or nil
end

-- the place of one, for My.At
function My.OwnAt(id)
  local piece = My.by[id]

  if piece and piece.own then
    local bar = Kept()[piece.own]

    return bar and bar.at or GONE
  end
end

local function Copy(one)
  if type(one) ~= "table" then
    return one
  end

  local new = {}

  for key, value in pairs(one) do
    new[key] = Copy(value)
  end

  return new
end

-- as they are right now, and back to that, for "Undo all of it"
function Own.Keep()
  return Copy(Kept())
end

function Own.Restore(bars)
  My.Mine().bars = Copy(bars)
end

-- The second set of talents begins with what the first one has, as on a copy of it
local function Has(bar)
  local now = My.Talents()

  bar.has = bar.has or {}
  bar.has[now] = bar.has[now] or Copy(bar.has[3 - now]) or {}

  return bar.has[now]
end

-- The spellbook: a name, and a name with its rank -> where it is. The highest rank comes last, so the name alone is that one.
local book

local function Book()
  if book then
    return book
  end

  book = {}

  for _, which in ipairs({ "pet", "spell" }) do
    for slot = 1, 1024 do
      local name, rank = GetSpellName(slot, which)

      if not name then
        break
      end

      book[name] = { slot, which, rank }

      if rank and rank ~= "" then
        book[name .. "(" .. rank .. ")"] = book[name]
      end
    end
  end

  return book
end

local function Full(one)
  return one.rank and one.name .. "(" .. one.rank .. ")" or one.name
end

-- The game's number of a macro changes whenever another one comes or goes, so it's found by its name and its text. Somebody who has changed the text means the one with the same name.
local function Macro(one)
  local own, mine = GetNumMacros()
  local named, many

  for index = 1, 36 + (mine or 0) do
    if index <= (own or 0) or index > 36 then
      local name, _, body = GetMacroInfo(index)

      if name == one.name then
        if body == one.body then
          return index
        end

        named, many = named or index, (many or 0) + 1
      end
    end
  end

  if many == 1 then
    one.body = select(3, GetMacroInfo(named))
  end

  return named
end

local function Companion(one)
  local kind = one.kind == "mount" and "MOUNT" or "CRITTER"

  for index = 1, GetNumCompanions(kind) or 0 do
    if select(3, GetCompanionInfo(kind, index)) == one.id then
      return index, kind
    end
  end
end

-- What hangs on the mouse, as it's kept in a slot, or nil
local function OnMouse()
  local kind, one, more = GetCursorInfo()

  if kind == "spell" then
    local name, rank = GetSpellName(one, more or "spell")

    if not name or IsPassiveSpell(one, more or "spell") then
      return nil
    end

    -- The highest rank is kept without its number. So the next one that you learn is in here by itself, and only a lower one stays what it is.
    local top = GetSpellName(one + 1, more or "spell") ~= name

    return { kind = "spell", name = name, rank = not top and rank ~= "" and rank or nil, icon = GetSpellTexture(one, more or "spell") }
  elseif kind == "item" then
    local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(one)

    return { kind = "item", id = one, name = name, icon = icon }
  elseif kind == "macro" then
    local name, icon, body = GetMacroInfo(one)

    return name and { kind = "macro", name = name, body = body, icon = icon } or nil
  elseif kind == "companion" then
    local _, name, id, icon = GetCompanionInfo(more, one)

    -- the spell can have another name than the animal, and it's the spell that gets cast
    return id and { kind = more == "MOUNT" and "mount" or "pet", id = id, name = GetSpellInfo(id) or name, icon = icon } or nil
  elseif kind == "equipmentset" then
    return { kind = "set", name = one, icon = GetEquipmentSetInfoByName and GetEquipmentSetInfoByName(one) and "Interface\\Icons\\" .. GetEquipmentSetInfoByName(one) or nil }
  end
end

-- and the other way around: onto the mouse
local function ToMouse(one)
  if one.kind == "spell" then
    local at = Book()[Full(one)]

    if at then
      PickupSpell(at[1], at[2])
    end
  elseif one.kind == "item" then
    PickupItem(one.id)
  elseif one.kind == "macro" then
    local index = Macro(one)

    if index then
      PickupMacro(index)
    end
  elseif one.kind == "set" then
    if PickupEquipmentSetByName then
      PickupEquipmentSetByName(one.name)
    end
  else
    local index, kind = Companion(one)

    if index then
      PickupCompanion(kind, index)
    end
  end
end

-- What a click does. The game only takes that outside of a fight.
local function Arm(button, one)
  local kind, spell, item, macro, text

  if one and one.kind == "spell" then
    kind, spell = "spell", Full(one)
  elseif one and one.kind == "pet" then
    kind, spell = "spell", one.name
  elseif one and one.kind == "item" then
    kind, item = "item", "item:" .. one.id
  elseif one and one.kind == "macro" then
    macro = Macro(one)
    kind = macro and "macro" or nil
  elseif one and one.kind == "mount" then
    -- a second click gets off again, but never in the air
    kind, text = "macro", "/cast [nomounted] " .. one.name .. "\n/dismount [mounted,noflying]"
  elseif one then
    kind, text = "macro", "/equipset " .. one.name
  end

  button:SetAttribute("type", kind)
  button:SetAttribute("spell", spell)
  button:SetAttribute("item", item)
  button:SetAttribute("macro", macro)
  button:SetAttribute("macrotext", text)
  button.macro = macro
end

-- How a slot looks

local EMPTY = {}

-- picture, can be used, too little mana, too far away, the number in the corner, and when it's ready again: its start, how long, and whether that counts
local function Look(button, one)
  local kind, name, id = one.kind, one.name, one.id
  local icon, count = one.icon, nil

  if kind == "macro" then
    if not button.macro then
      return icon
    end

    local _, picture = GetMacroInfo(button.macro)
    local spell, rank = GetMacroSpell(button.macro)
    local thing, link = GetMacroItem(button.macro)

    icon, one.icon = picture or icon, picture or icon

    if spell then
      local at = Book()[spell]

      kind, name = "spell", rank and rank ~= "" and spell .. "(" .. rank .. ")" or spell

      -- "?" means the picture of what it casts
      if at and icon and string.find(string.upper(icon), QUESTION, 1, true) then
        icon = GetSpellTexture(at[1], at[2]) or icon
      end
    elseif thing then
      kind, name, id = "item", thing, tonumber(match(link or "", "item:(%d+)")) or thing
    else
      -- nobody can say what it does, so it can always be clicked
      return icon, true
    end
  elseif kind == "spell" then
    local at = Book()[Full(one)]

    -- one that you don't have right now keeps its slot, and is back when you've learned it again
    if not at then
      return icon
    end

    icon = GetSpellTexture(at[1], at[2]) or icon
    name = Full(one)
  end

  if kind == "item" then
    local have = GetItemCount(id, nil, true) or 0
    local usable, poor = IsUsableItem(id)
    local start, long, on = GetItemCooldown(id)

    if IsConsumableItem(id) or have > 1 then
      count = have
    end

    return icon or GetItemIcon(id), (usable or not GetItemSpell(id)) and (have > 0 or IsEquippedItem(id)), poor, IsItemInRange(id, "target") == 0, count, start, long, on
  elseif kind == "set" then
    return icon, true
  elseif kind == "mount" or kind == "pet" then
    return icon, kind == "pet" or not InCombatLockdown()
  end

  local usable, poor = IsUsableSpell(name)
  local start, long, on = GetSpellCooldown(name)

  if IsConsumableSpell(name) then
    count = GetSpellCount(name)
  end

  return icon, usable, poor, IsSpellInRange(name, "target") == 0, count, start, long, on, IsCurrentSpell(name) or IsAutoRepeatSpell(name)
end

local function Paint(button)
  local one = button.one
  local was = button.was

  if not one then
    if was ~= EMPTY then
      button.was = EMPTY
      button.icon:Hide()
      button.count:SetText("")
      button.words:SetText("")
      button.wait:Hide()
      button:SetChecked(false)
    end

    return
  end

  if was == EMPTY or not was then
    was = { start = false, count = false }
    button.was = was
    button.icon:Show()
  end

  local icon, usable, poor, far, count, start, long, on, now = Look(button, one)
  local tone = far and "far" or usable and "yes" or poor and "poor" or "no"

  if was.icon ~= icon then
    was.icon = icon
    button.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  end

  if was.tone ~= tone then
    was.tone = tone
    button.icon:SetVertexColor(unpack(My.TINTS[tone]))
  end

  if was.count ~= count then
    was.count = count
    button.count:SetText(count or "")
  end

  if was.start ~= start or was.long ~= long then
    was.start, was.long = start, long
    CooldownFrame_SetTimer(button.wait, start or 0, long or 0, on or 0)
  end

  now = now and true or false

  -- a click turns the frame of a check button on by itself, so it's asked for each time
  if (button:GetChecked() and true or false) ~= now then
    button:SetChecked(now)
  end
end

local function PaintAll()
  for number, piece in pairs(pieces) do
    if Kept()[number] and piece.frame and piece.frame:IsVisible() then
      for _, button in ipairs(My.bars[piece.id].buttons) do
        Paint(button)
      end
    end
  end
end

-- Puts something into a slot, or nothing. What was there hangs on the mouse then, like on the game's own bars.
local function Busy()
  if InCombatLockdown() then
    BN.Say("Not in a fight. The game doesn't let anybody change a bar then.")

    return true
  end
end

local function Refill(button)
  local bar = Kept()[button.bar]

  button.one = bar and Has(bar)[button.slot] or nil
  button.was = nil
  button.words:SetText(button.one and button.one.kind == "macro" and button.one.name or "")
  Arm(button, button.one)

  if not button.one then
    button.was = {}
  end

  Paint(button)
end

local function Put(button)
  local new = OnMouse()

  if not new or Busy() then
    return false
  end

  local has = Has(Kept()[button.bar])
  local old = has[button.slot]

  has[button.slot] = new
  ClearCursor()
  Refill(button)

  if old then
    ToMouse(old)
  end

  return true
end

-- The tooltip: the game's own one of what's in it
local function Tell(button)
  local one = button.one

  if GameTooltip_SetDefaultAnchor then
    GameTooltip_SetDefaultAnchor(GameTooltip, button)
  else
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
  end

  if not one then
    GameTooltip:SetText(BN.Tongue("An empty slot"), 1, 0.82, 0.4, 1, 1)
    GameTooltip:AddLine(BN.Tongue("Drag something here: a skill out of your spellbook, an item, a macro or a mount. The small button next to the bar has more slots, keys and the rest."), 1, 1, 1, 1)
    GameTooltip:Show()

    return
  end

  local spell = one.kind == "spell" and Full(one) or one.kind == "macro" and button.macro and GetMacroSpell(button.macro) or nil
  local at = spell and Book()[spell]

  if at then
    GameTooltip:SetSpell(at[1], at[2])
  elseif one.kind == "item" then
    GameTooltip:SetHyperlink("item:" .. one.id)
  elseif one.kind == "mount" or one.kind == "pet" then
    GameTooltip:SetHyperlink("spell:" .. one.id)
  else
    GameTooltip:SetText(one.name or "", 1, 1, 1, 1, 1)

    if one.kind == "spell" then
      GameTooltip:AddLine(BN.Tongue("You don't have this right now. It works again once you've learned it."), 1, 1, 1, 1)
    end
  end

  GameTooltip:Show()
end

local function Button(piece, parent, slot)
  local name = "MooUIOwn" .. piece.own .. "Slot" .. slot
  local button = CreateFrame("CheckButton", name, parent, "SecureActionButtonTemplate, ActionButtonTemplate")

  button.bar, button.slot = piece.own, slot
  button.icon, button.count, button.words, button.wait = _G[name .. "Icon"], _G[name .. "Count"], _G[name .. "Name"], _G[name .. "Cooldown"]
  button:RegisterForClicks("AnyUp")
  button:RegisterForDrag("LeftButton", "RightButton")
  button:SetAttribute("checkselfcast", true)
  button:SetAttribute("checkfocuscast", true)
  button:SetScript("OnDragStart", function(self)
    -- the same rule as on the game's own bars: a locked one only lets go with Shift
    if not self.one or LOCK_ACTIONBAR == "1" and not IsModifiedClick("PICKUPACTION") or Busy() then
      return
    end

    local one = self.one

    Has(Kept()[self.bar])[self.slot] = nil
    Refill(self)
    ToMouse(one)
  end)
  button:SetScript("OnReceiveDrag", Put)
  -- somebody can have picked it up with a click, too, and then it's a click that puts it down. That one must not cast what's here already.
  button:SetScript("PreClick", function(self)
    if not InCombatLockdown() and OnMouse() and MouseIsOver(self) then
      self:SetAttribute("type", nil)
      self.takes = true
    end
  end)
  button:SetScript("PostClick", function(self)
    if self.takes then
      self.takes = nil

      if not Put(self) then
        Refill(self)
      end
    end

    Paint(self)
  end)
  button:SetScript("OnEnter", Tell)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return button
end

-- Keys. They only count while the bar is there, and in a vehicle they're the game's again, because its bar needs them.

local function Bind(number)
  local piece, bar = pieces[number], Kept()[number]
  local frame = My.bars[piece.id].frame

  ClearOverrideBindings(frame)

  for slot = 1, SLOTS do
    local key = bar and slot <= bar.slots and bar.keys and bar.keys[slot] or nil
    local button = held[number][slot]

    frame:SetAttribute("mookey" .. slot, key)

    if key then
      SetOverrideBindingClick(frame, false, key, button:GetName(), "LeftButton")
    end

    if button then
      button.mooHas = key
      My.Key(button)
    end
  end
end

-- The piece

-- after each change of its place, and that's many times a second while somebody drags it. What's in it only has to be looked at when piece.stale says so.
local function Draw(piece, at)
  local number = piece.own
  local bar, mine = Kept()[number], My.bars[piece.id]

  if InCombatLockdown() or not mine then
    return
  end

  if not piece.stale then
    if bar then
      My.LayBar(piece, at)
    end

    return
  end

  piece.stale = nil

  local list, all = {}, held[number]

  for slot = 1, bar and bar.slots or 0 do
    all[slot] = all[slot] or Button(piece, mine.frame, slot)
    list[slot] = all[slot]
    My.Dress(all[slot], SIZE)
    Refill(all[slot])
    all[slot]:Show()
  end

  for slot = #list + 1, #all do
    all[slot]:Hide()
  end

  mine.buttons = list
  Bind(number)

  if bar then
    My.LayBar(piece, at)
  end
end

local function Piece(number)
  local id = "own" .. number
  local piece = My.Piece({ id = id, own = number, title = BN.Speak("Your bar %d", number), tip = "", wide = SIZE, high = SIZE, bar = { count = 1, step = SIZE + GAP, gap = GAP }, look = Draw,
    make = function(self, frame)
      held[number] = {}
      self.frame = My.MakeBar(self, frame, {}, SIZE)
      self.frame:SetAttribute("_onstate-ride", [[
        if newstate == "ride" then
          self:ClearBindings()
        else
          for slot = 1, 24 do
            local key = self:GetAttribute("mookey" .. slot)

            if key then
              self:SetBindingClick(false, key, "MooUIOwn" .. self:GetAttribute("moobar") .. "Slot" .. slot, "LeftButton")
            end
          end
        end
      ]])
      self.frame:SetAttribute("moobar", number)
      RegisterStateDriver(self.frame, "visibility", DRIVES)
      RegisterStateDriver(self.frame, "ride", RIDES)
    end })

  pieces[number] = piece

  return piece
end

-- before everything gets its place: a piece for each bar that this character has
function Own.Ready()
  for _, piece in pairs(pieces) do
    piece.stale = true
  end

  for number, bar in pairs(Kept()) do
    local piece = pieces[number] or Piece(number)

    bar.slots = max(1, min(SLOTS, tonumber(bar.slots) or 6))
    piece.bar.count, piece.stale = bar.slots, true
  end
end

-- those that are there, as names of pieces
function Own.Names()
  local list = {}

  for number in pairs(Kept()) do
    list[#list + 1] = "own" .. number
  end

  return list
end

-- What one can do with them

local function Ready()
  if InCombatLockdown() then
    BN.Say("Not in a fight. The game doesn't let anybody change a bar then.")

    return false
  elseif not My.Built() then
    BN.Say("Switch MooUI on first, then you can add bars to it.")
    BN.OpenPage("mooui")

    return false
  end

  return true
end

-- A new one, in the middle of the screen, or above the last one that still stands there. Returns its name.
function Own.Add(slots)
  if not Ready() then
    return nil
  end

  local bars, number = Kept(), nil

  for one = BARS, 1, -1 do
    number = not bars[one] and one or number
  end

  if not number then
    BN.Say(BN.Speak("You have %d bars of your own. That's as many as there can be.", BARS))

    return nil
  end

  -- first the moving, so that "Undo all of it" takes the new bar away again
  My.Move(true)

  local y, free = 40, false

  while not free do
    free = true

    for _, bar in pairs(bars) do
      if bar.at.point == 5 and math.abs(bar.at.y - y) < SIZE and math.abs(bar.at.x) < 200 and y < 300 then
        y, free = y + SIZE + 2 * GAP, false
      end
    end
  end

  bars[number] = { slots = max(1, min(SLOTS, math.floor(slots or 6))), at = { point = 5, x = 0, y = y, size = 100 }, has = {} }
  My.Arrange()
  My.Sheets("own" .. number)

  return "own" .. number
end

-- More or fewer slots. What was in the ones that go is kept, in case they come back.
function Own.Slots(id, slots)
  local bar = Own.Get(id)

  if bar and Ready() then
    local x, y = My.Where(id, My.At(id), My.Screen())

    bar.slots = max(1, min(SLOTS, slots))
    Own.Ready()
    My.To(id, x, y)
    My.Put(id)
  end
end

-- how many of them stand side by side
function Own.Side(id, many)
  local bar = Own.Get(id)

  if bar and Ready() then
    local x, y = My.Where(id, My.At(id), My.Screen())

    bar.at.rows = many < bar.slots and max(1, many) or nil
    My.To(id, x, y)
    My.Put(id)
  end
end

-- each number that makes another number of rows, the widest first
function Own.Sides(id)
  local bar, list = Own.Get(id), {}

  for rows = 1, bar and bar.slots or 0 do
    local many = ceil(bar.slots / rows)

    if many ~= list[#list] then
      list[#list + 1] = many
    end
  end

  return list
end

function Own.Remove(id, after)
  local piece, bar = My.by[id], Own.Get(id)

  if not bar or not Ready() then
    return
  end

  local function Go()
    if not Ready() then
      return
    end

    Kept()[piece.own] = nil
    My.Arrange()
    My.Sheets()
  end

  local full = false

  for _, has in pairs(bar.has or {}) do
    full = full or next(has) ~= nil
  end

  if full then
    UI.Ask({ false, "Remove this bar?" }, "The bar goes, and so does what you've put on it. You keep the skills themselves, and the other bars stay as they are.", "Yes, remove it", Go, nil, true)
  else
    Go()
  end
end

-- How many slots? A list below a button, and a click on a number adds the bar.
local COUNTS

function Own.Menu(owner)
  if not COUNTS then
    COUNTS = { { 0, "How many slots?", head = true } }

    for slots = 1, 12 do
      COUNTS[slots + 1] = { slots, BN.Speak(slots == 1 and "%d slot" or "%d slots", slots) }
    end

    COUNTS[#COUNTS + 1] = { 18, BN.Speak("%d slots", 18) }
    COUNTS[#COUNTS + 1] = { 24, BN.Speak("%d slots", 24) }
  end

  owner.set = function(slots) Own.Add(slots) end
  UI.Menu(owner, COUNTS, nil, 150)
end

function Own.Command(rest)
  Own.Add(tonumber(match(rest or "", "%d+")) or 6)
end

-- Giving keys to its slots: point at one and press the key

local ONLY = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }
local keys, covers = nil, {}

local function Name(key)
  return GetBindingText and GetBindingText(key, "KEY_") or key
end

local function Cover(index)
  local cover = covers[index]

  if cover then
    return cover
  end

  cover = CreateFrame("Button", nil, keys)
  cover:SetFrameStrata("HIGH")
  cover:EnableMouse(true)
  cover:EnableMouseWheel(true)
  MooSkin.Night(cover)
  cover.back = cover:CreateTexture(nil, "BACKGROUND")
  cover.back:SetAllPoints()
  cover.Rim = My.Edge(cover)
  cover.words = My.Words(cover, 11, "CENTER")
  cover.words:SetPoint("CENTER")
  cover:SetScript("OnEnter", function(self)
    keys.over = self
    keys:Say()
  end)
  cover:SetScript("OnLeave", function(self)
    keys.over = keys.over ~= self and keys.over or nil
    keys:Say()
  end)
  cover:SetScript("OnMouseDown", function(_, button)
    if button == "RightButton" then
      keys:Set(nil)
    elseif MOUSE[button] then
      keys:Press(MOUSE[button])
    end
  end)
  cover:SetScript("OnMouseWheel", function(_, way) keys:Press(way > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
  covers[index] = cover

  return cover
end

local function Window()
  keys = MooSkin.Dress(MooSkin.Night(CreateFrame("Frame", "MooUIKeys", UIParent)))
  keys:SetFrameStrata("DIALOG")
  keys:SetWidth(452)
  keys:SetHeight(104)
  keys:EnableMouse(true)
  MooSkin.Fill(UI.Soft(keys, nil, 10), "ground")
  UI.Edge(keys, 0.8)
  keys.what = UI.Line(keys, "GameFontNormalLarge", 14, -12, 424)
  keys.how = MooSkin.Ink(UI.Label(keys, "GameFontHighlight", 14, -36, 424), "soft")
  UI.Button(keys, "Done", 14, -72, 130, function() keys:Hide() end, "main", 22)

  function keys:Say()
    local bar, cover = Own.Get(self.id), self.over

    self.what:SetText(cover and BN.Speak("Slot %d", cover.slot) or BN.Tongue("Point at a slot and press a key"))

    if self.news then
      self.how:SetText(self.news)
    else
      self.how:SetText(BN.Tongue("With Shift, Ctrl or Alt, too, and the other buttons of your mouse. A right-click takes the key away."))
    end

    for slot = 1, bar and bar.slots or 0 do
      local one = covers[slot]
      local key = bar.keys and bar.keys[slot]

      MooSkin.Fill(one.back, one == cover and "raised" or "ground", 0.8)
      one.Rim(unpack(MooSkin.TONES.dark[one == cover and "gold" or "faint"]))
      one.words:SetText(key and My.KeyName(key) or "")
    end
  end

  function keys:Set(key)
    local bar, slot = Own.Get(self.id), self.over and self.over.slot

    if not slot or not bar or Busy() then
      return
    end

    self.news = nil

    if key then
      local action = GetBindingAction(key)

      -- one key, one slot, whichever bar that's on
      for _, other in pairs(Kept()) do
        for at, one in pairs(other.keys or {}) do
          if one == key then
            other.keys[at] = nil
          end
        end
      end

      self.news = action and action ~= "" and not match(action, "^CLICK MooUIOwn") and BN.Speak("%s is for this slot now, and not for \"%s\" any more. Without the bar it's as before.", Name(key),
        GetBindingText and GetBindingText(action, "BINDING_NAME_") or action) or BN.Speak("%s is for this slot now.", Name(key))
    end

    bar.keys = bar.keys or {}
    bar.keys[slot] = key

    for number in pairs(Kept()) do
      if held[number] then
        Bind(number)
      end
    end

    self:Say()
  end

  function keys:Press(key)
    if ONLY[key] then
      return
    elseif key == "ESCAPE" then
      self:Hide()

      return
    elseif not self.over then
      return
    end

    self:Set((IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key)
  end

  keys:SetScript("OnKeyDown", function(self, key)
    -- a picture of the screen still works
    if key == "PRINTSCREEN" then
      Screenshot()
    else
      self:Press(key)
    end
  end)
  keys:SetScript("OnHide", function(self) self.over = nil end)
  keys:Hide()
end

function Own.Keys(id)
  local bar = Own.Get(id)

  if not bar or not Ready() then
    return
  end

  My.Move(false)

  if not keys then
    Window()
  end

  keys.id, keys.news, keys.over = id, nil, nil

  for slot = 1, max(bar.slots, #covers) do
    local button = slot <= bar.slots and held[My.by[id].own][slot] or nil
    local cover = Cover(slot)

    UI.Show(cover, button)

    if button then
      cover.slot = slot
      -- it hangs at the button's place, and the button doesn't know about it
      cover:ClearAllPoints()
      cover:SetPoint("TOPLEFT", button, "TOPLEFT")
      cover:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT")
    end
  end

  My.Sized(keys, -30)
  keys:EnableKeyboard(true)
  keys:Show()
  keys:Say()
end

-- a bar that hides stays there while it gets its keys
function Own.Naming(id)
  return keys and keys:IsShown() and keys.id == id or false
end

-- What changes them

local later = false

-- once after the fight, however often something has changed in it
local function Again()
  if later or not next(pieces) then
    return
  end

  later = true
  My.Calm(function()
    later = false

    for number, piece in pairs(pieces) do
      if Kept()[number] and My.bars[piece.id] then
        for _, button in ipairs(My.bars[piece.id].buttons) do
          Refill(button)
        end
      end
    end
  end)
end

BN.On("SPELLS_CHANGED", function() book = nil end)
BN.On("LEARNED_SPELL_IN_TAB", function() book = nil end)
BN.On("UPDATE_MACROS", Again)
BN.On("PLAYER_REGEN_DISABLED", function()
  if keys then
    keys:Hide()
  end
end)

local since = 0

-- asked by the clock of the bars, see My.BarClock
function Own.Clock(elapsed)
  since = since + elapsed

  if since >= 0.1 and next(pieces) then
    since = 0
    PaintAll()
  end
end
