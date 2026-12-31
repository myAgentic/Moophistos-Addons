-- The window of the Macro Maker. Each skill has a line of its own, like the parts of an equation: a word for how it goes with the one before, the skill, who it goes to, and its "if". Skills come in by
-- dragging them out of the spellbook, or out of a list. Below that stands what it does in plain words and the text of the macro, both while one clicks. How macros are written is in Maker.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Maker = BN.UI, BN.Maker
local ceil, max = math.ceil, math.max
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local WIDE, HIGH = 700, 452
local ROW, TOP = 25, 28                 -- how high a line is, and where the first one begins
local BOX = Maker.MOST * ROW + 4
local IF, LINE, GRID = 520, 22, 3       -- the window for the "if": how wide, how high one of its lines is, and so many conditions next to each other
local PICK, SEEN = 300, 14              -- the window with skills to pick from: how wide, and how many of them one sees

local HOWS = {
  { "also", "and also", "The same press uses this one, too." },
  { "else", "otherwise", "Only when the \"if\" of the one before isn't true." },
  { "next", "next press", "They take turns: each press uses the next one of them." },
}
local WAYS = {
  { "also", "All at once", 96, "Each press uses all of them that are ready, and skips what's on cooldown. That's for your big moments: skills that don't start the global cooldown, and trinkets. Of skills that do start it, one "
    .. "press uses only one." },
  { "next", "One after the other", 124, "Each press uses the next one in the list, and it waits for one that isn't ready yet. Below the list you say when it begins with the first one again." },
  { "else", "The first that fits", 116, "It goes down the list and uses the first one whose \"if\" is true." },
}
local CANT = "No macro can ask whether a skill is ready, how much health somebody has or which buffs are on him. The game doesn't allow that. The way around it: put your big skills in with \"and also\". Each press uses all of "
  .. "them that are ready, and what's on cooldown is skipped."

local page = {}
local iffer, picker                     -- the window for the "if" of one skill, and the one with everything that can go into a line
local place                             -- the line that the picked one goes into, nil for a new one at the end
local said                              -- what a click has done, for the line at the bottom
local dragged, ghost                    -- the line that's being moved, and its picture at the mouse

-- the one in the window. It's still there after a new login.
local function Now()
  local one = BN.me.maker

  if type(one) ~= "table" or type(one.steps) ~= "table" then
    one = Maker.New()
    BN.me.maker = one
  end

  one.reset = type(one.reset) == "table" and one.reset or {}

  return one
end

local function Say(text, ok)
  said = (ok and UI.GREEN or UI.EMBER) .. BN.Tongue(text) .. "|r"
  BN.Changed()
end

-- another one comes into the window. What was in there is kept, as long as there's a skill in it.
local function Load(recipe)
  local before = Now()

  for _, step in ipairs(before.steps) do
    if not Maker.Blank(step) and before ~= recipe then
      Maker.Keep(before)
      break
    end
  end

  BN.me.maker = recipe

  if iffer then
    iffer:Hide()
  end

  if page.name then
    page.name:Write(recipe.name or "")
  end
end

-- What hangs on the mouse

-- a macro of the game's: into the window when it can be said in lines
local function Take(one)
  local recipe, line = Maker.Read(one.body, one.name)

  if not recipe then
    return Say(line and BN.Speak("%s can't be shown as lines. Only its text can say this: %s", one.name, line) or BN.Speak("%s can't be shown as lines.", one.name))
  end

  Maker.New(recipe)
  recipe.made = { name = one.name, body = one.body }
  Load(recipe)
  Say(BN.Speak("%s is in here now. Change it, and the button below changes your macro.", one.name), true)
end

-- the skill or thing on the mouse as a line, or nil
local function Held()
  local kind, one, book = GetCursorInfo()

  if kind == "spell" then
    local name = GetSpellName(one, book)

    return name and Maker.Spell(name, GetSpellTexture(one, book)) or nil
  elseif kind == "item" then
    local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(one)

    return name and Maker.Item(one, name, icon) or nil
  end
end

-- puts it into a line, or below the last one. Whatever else that line says stays.
local function Put(step, index)
  local steps = Now().steps
  local there = index and steps[index]

  if there then
    -- a deed can't have anybody it goes to, and a turn has no "if" of its own
    step.how, step.on, step.ifs = there.how, step.kind ~= "deed" and there.on or nil, there.ifs and there.ifs[1] and there.ifs or step.ifs
    steps[index] = step
  elseif #steps < Maker.MOST then
    -- it goes on like the ones before
    step.how = #steps > 1 and Maker.How(Now(), #steps) or "also"
    steps[#steps + 1] = step
  else
    return Say(BN.Speak("%d are the most that fit into one macro.", Maker.MOST))
  end

  said = nil
  BN.Changed()
end

-- something is dropped on a line, or next to them
local function Drop(index)
  local kind, one = GetCursorInfo()
  local step = Held()

  if step then
    ClearCursor()
    Put(step, index)
  elseif kind == "macro" then
    for _, have in ipairs(BN.Macros.List()) do
      if have.index == one then
        ClearCursor()
        Take(have)
      end
    end
  end

  return kind ~= nil
end

-- The list to pick from

local function Spells(list, book, from, to, seen)
  for slot = from, to do
    local name = GetSpellName(slot, book)

    if name and not seen[name] and not IsPassiveSpell(slot, book) then
      seen[name] = true
      list[#list + 1] = { name = name, icon = GetSpellTexture(slot, book), make = function() return Maker.Spell(name, GetSpellTexture(slot, book)) end }
    end
  end
end

local function Under(list, head, from)
  if #list > from then
    table.insert(list, from + 1, { head = head })
  end
end

-- everything that one can press: { head } or { name, icon, make }
local function Skills()
  local list, seen = {}, {}

  for tab = 1, GetNumSpellTabs() or 0 do
    local name, _, offset, count = GetSpellTabInfo(tab)
    local from = #list

    Spells(list, "spell", (offset or 0) + 1, (offset or 0) + (count or 0), seen)
    Under(list, name, from)
  end

  local from, pets = #list, HasPetSpells and HasPetSpells()

  Spells(list, "pet", 1, tonumber(pets) or 0, seen)
  Under(list, BN.Tongue("Your pet"), from)

  return list
end

local function Things()
  local list, seen = {}, {}

  for slot = 13, 14 do
    list[#list + 1] = { name = BN.Tongue(slot == 13 and "Upper trinket" or "Lower trinket"), icon = GetInventoryItemTexture("player", slot), make = function() return { kind = "slot", slot = slot } end,
      tip = "Whichever trinket you wear there." }
  end

  local function Add(link)
    local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(link or "")

    if name and not seen[name] and GetItemSpell(link) then
      local id = tonumber(match(link, "item:(%d+)"))

      seen[name] = true
      list[#list + 1] = { name = name, icon = icon, make = function() return Maker.Item(id, name, icon) end }
    end
  end

  for slot = 1, 18 do
    if slot ~= 13 and slot ~= 14 then
      Add(GetInventoryItemLink("player", slot))
    end
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      Add(GetContainerItemLink(bag, slot))
    end
  end

  return list
end

local function Deeds()
  local list = {}

  for index, one in ipairs(Maker.DEEDS) do
    list[index] = { name = BN.Tongue(one[2]), icon = "Interface\\Icons\\" .. one[4], make = function() return Maker.Deed(one[1]) end }
  end

  return list
end

local KINDS = { { "skills", "Skills", 70 }, { "things", "Trinkets, items", 104 }, { "deeds", "More", 60, "Start attacking, take the nearest enemy, stop a cast, get off the mount and so on." } }
local kind, words = "skills", ""

local function LookPicker()
  local list, kept, head = (kind == "skills" and Skills or kind == "things" and Things or Deeds)(), {}, nil

  for _, one in ipairs(list) do
    if one.head then
      head = one
    elseif words == "" or string.find(lower(one.name), lower(words), 1, true) then
      if head then
        kept[#kept + 1], head = head, nil
      end

      kept[#kept + 1] = one
    end
  end

  local steps = Now().steps

  picker.title:SetText(place and steps[place] and (Maker.Blank(steps[place]) and Maker.Name(steps[place]) or "Something else for this line") or "Add a skill")
  picker.kinds:Refresh()
  picker.list:Set(kept, words ~= "" and "Nothing has this name." or "Nothing here.")
end

local function Cross(popup, wide)
  local close = UI.Button(popup, "", wide - 31, -11, 20, function() popup:Hide() end, "quiet", 20)

  UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
end

local function Pick(index)
  place = index

  if not picker then
    picker = UI.Popup("BullNecessitiesMakerPick", PICK, 104 + SEEN * 22)
    picker.title = UI.Line(picker, "GameFontNormal", 18, -16, PICK - 60)
    Cross(picker, PICK)
    picker.kinds = UI.Choice(picker, 18, -40, KINDS, function() return kind end, function(value)
      kind = value
      LookPicker()
    end)
    picker.search = UI.Input(picker, 18, -66, PICK - 36, 40, "Search", function(text)
      words = strtrim(text)
      LookPicker()
    end)

    local box = UI.Box(picker, 18, -90, PICK - 36, SEEN * 22 + 2)

    picker.list = UI.List(box, 1, -1, PICK - 38, SEEN, 22, function(row)
      row.icon = UI.Icon(row, 5, -2, 18)
      row.name = UI.Line(row, "GameFontHighlightSmall", 29, -5, PICK - 82)
      row.head = UI.Line(row, "GameFontNormalSmall", 5, -6, PICK - 56)
    end, function(row, one)
      UI.Show(row.icon, not one.head)
      row.icon:SetTexture(one.icon)
      BN.Verbatim(row.name, one.name or "")
      BN.Verbatim(row.head, one.head or "")
    end, function(one)
      if one.make then
        Put(one.make(), place)

        -- one that had its place is done, others can follow at the end
        if place then
          picker:Hide()
        end
      end
    end)
    picker:SetScript("OnShow", function() LookPicker() end)
  end

  picker.search:Write("")
  words = ""
  picker:ClearAllPoints()

  -- next to the lines, on the side where there's room
  local window = page.frame:GetCenter() or 0

  if window * page.frame:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 then
    picker:SetPoint("TOPRIGHT", page.frame, "TOPLEFT", -22, 0)
  else
    picker:SetPoint("TOPLEFT", page.frame, "TOPRIGHT", 22, 0)
  end

  picker:SetClampedToScreen(true)
  picker:Show()
  LookPicker()
end

-- The window for the "if" of one skill

local function LookIf()
  local step, ifs = iffer.step, iffer.step.ifs or {}
  local has = {}

  step.ifs = ifs
  iffer.title:SetText(BN.Speak(step.kind == "deed" and "%s, if ..." or "Use %s if ...", Maker.Name(step)))

  for index, line in ipairs(iffer.lines) do
    local one = ifs[index]

    UI.Show(line, one)

    if one then
      local condition = Maker.Condition(one[1])

      has[one[1]] = true
      line.word:Words(index == 1 and "if" or one[2] == "or" and "or" or "and")
      line.word:Usable(index > 1)
      line.word:Look(one[2] == "or" and index > 1 and "on" or "plain")
      line.no:Look(one.no and "on" or "quiet")

      if condition and condition.own then
        BN.Verbatim(line.text, condition[2])
      else
        line.text:SetText(condition and condition[2] or "?")
      end
    end
  end

  iffer.always:SetText(ifs[1] and "" or "Always. A click on one of these makes it an \"if\".")

  local y = -42 - max(1, #ifs) * LINE - 8
  local list = Maker.Conditions()

  iffer.grid:ClearAllPoints()
  iffer.grid:SetPoint("TOPLEFT", 18, y)

  for index = 1, max(#list, #iffer.buttons) do
    local one, button = list[index], iffer.buttons[index]

    if one and not button then
      local wide = (IF - 36) / GRID

      button = UI.Button(iffer.grid, "", (index - 1) % GRID * wide, -math.floor((index - 1) / GRID) * 20, wide - 4, function(self) iffer.Click(self.key) end, "quiet", 18)
      iffer.buttons[index] = button
    end

    if button then
      UI.Show(button, one)
    end

    if one then
      button.key = one[1]
      button:Look(has[one[1]] and "on" or "quiet")

      if one.own then
        BN.Verbatim(button.label, one[2])
      else
        button:Words(one[2])
      end
    end
  end

  local high = ceil(#list / GRID) * 20

  iffer.note:ClearAllPoints()
  iffer.note:SetPoint("TOPLEFT", 18, y - high - 6)
  iffer.done:ClearAllPoints()
  iffer.done:SetPoint("TOPLEFT", IF - 118, y - high - 8 - iffer.note:GetHeight() - 6)
  iffer.none:ClearAllPoints()
  iffer.none:SetPoint("TOPLEFT", 18, y - high - 8 - iffer.note:GetHeight() - 6)
  iffer.none:Usable(ifs[1])
  iffer:SetHeight(-y + high + iffer.note:GetHeight() + 52)
end

local function If(step)
  if not iffer then
    iffer = UI.Popup("BullNecessitiesMakerIf", IF, 400)
    iffer.title = UI.Line(iffer, "GameFontNormal", 18, -16, IF - 60)
    Cross(iffer, IF)
    iffer.lines, iffer.buttons = {}, {}
    iffer.always = UI.Line(iffer, "GameFontHighlightSmall", 18, -46, IF - 36)

    -- a click on a condition: in, or out again. Two that are never true together come with "or".
    function iffer.Click(key)
      local ifs = iffer.step.ifs

      for index, one in ipairs(ifs) do
        if one[1] == key then
          table.remove(ifs, index)
          LookIf()
          return
        end
      end

      if #ifs >= Maker.IFS then
        return
      end

      local word = "and"

      for _, one in ipairs(ifs) do
        word = Maker.Against(one[1], key) and "or" or word
      end

      ifs[#ifs + 1] = { key, word }
      LookIf()
    end

    for index = 1, Maker.IFS do
      local line = CreateFrame("Frame", nil, iffer)

      line:SetPoint("TOPLEFT", 18, -40 - (index - 1) * LINE)
      line:SetWidth(IF - 36)
      line:SetHeight(LINE - 2)
      UI.Fill(line, 1, 0.9, 1, 0.04)

      line.word = UI.Button(line, "", 2, -1, 46, function()
        local one = iffer.step.ifs[index]

        one[2] = one[2] == "or" and "and" or "or"
        LookIf()
      end, "plain", 18)
      UI.Tip(line.word, "and, or", "A click changes it. With \"and\" both have to be true, with \"or\" one of them is enough. What's in front of an \"or\" belongs together.")
      line.text = UI.Line(line, "GameFontHighlightSmall", 56, -5, IF - 190)
      line.no = UI.Button(line, "not", IF - 112, -1, 42, function()
        local one = iffer.step.ifs[index]

        one.no = not one.no or nil
        LookIf()
      end, "quiet", 18)
      UI.Tip(line.no, "not", "Turns it around: only when that isn't true.")
      line.cross = UI.Button(line, "", IF - 62, -1, 18, function()
        table.remove(iffer.step.ifs, index)
        LookIf()
      end, "quiet", 18)
      UI.Art(line.cross, "Cross", 4, -4, 10, 10, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
      iffer.lines[index] = line
    end

    iffer.grid = CreateFrame("Frame", nil, iffer)
    iffer.grid:SetWidth(IF - 36)
    iffer.grid:SetHeight(20)
    iffer.note = UI.Label(iffer, "GameFontHighlightSmall", 18, 0, IF - 36)
    iffer.note:SetTextColor(0.72, 0.67, 0.74)
    iffer.note:SetText(CANT)
    iffer.none = UI.Button(iffer, "Always, without an if", 18, 0, 150, function()
      iffer.step.ifs = {}
      LookIf()
    end, "quiet", 24)
    iffer.done = UI.Button(iffer, "Done", IF - 118, 0, 100, function() iffer:Hide() end, "main", 24)
  end

  iffer.step = step
  iffer:Show()
  LookIf()
end

-- The lines

local function Move(from, to)
  local steps = Now().steps

  if from ~= to and steps[from] and steps[to] then
    table.insert(steps, to, table.remove(steps, from))
    BN.Changed()
  end
end

local function Out(index)
  local step = table.remove(Now().steps, index)

  if iffer and iffer.step == step then
    iffer:Hide()
  end

  said = nil
  BN.Changed()
end

-- the line below the mouse: its number, or nil
local function Below()
  local over = GetMouseFocus()

  while type(over) == "table" do
    if over.makerline then
      return over.makerline
    end

    over = over.GetParent and over:GetParent() or nil
  end
end

local function Ghost(texture)
  if not ghost then
    ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetWidth(24)
    ghost:SetHeight(24)
    ghost.icon = UI.Icon(ghost, 0, 0, 24)
    ghost:SetScript("OnUpdate", function(self)
      local x, y = GetCursorPosition()
      local scale = UIParent:GetEffectiveScale()

      self:ClearAllPoints()
      self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 8, y / scale - 6)
    end)
  end

  ghost.icon:SetTexture(texture)
  UI.Show(ghost, texture)
end

local WHO = {}

for index, one in ipairs(Maker.WHO) do
  WHO[index] = { one[1], one.short or one[2], one.short and one[2] or nil }
end

local MENU = { { "pick", "Something else in its place" }, { "up", "Move it up" }, { "down", "Move it down" }, { "out", "Take it out" } }

local function Row(parent, index)
  local row = CreateFrame("Button", nil, parent)
  local lit = row:CreateTexture(nil, "HIGHLIGHT")

  row.makerline = index
  row:SetPoint("TOPLEFT", 2, -2 - (index - 1) * ROW)
  row:SetWidth(WIDE - 4)
  row:SetHeight(ROW)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:RegisterForDrag("LeftButton")
  lit:SetTexture(0.91, 0.6, 0.29, 0.11)
  lit:SetAllPoints()

  if index % 2 == 0 then
    UI.Fill(row, 1, 0.9, 1, 0.028)
  end

  local function Step()
    return Now().steps[index]
  end

  row.first = UI.Line(row, "GameFontNormalSmall", 12, -7, 92)
  row.how = UI.Drop(row, 5, -3, 92, HOWS, function() return Step() and Maker.How(Now(), index) end, function(value)
    Step().how = value
    BN.Changed()
  end, 19)
  UI.Tip(row.how, function() return Step() and "How it goes with the one before" end, "\"and also\": the same press uses both. \"otherwise\": this one when the \"if\" of the one before isn't true. \"next press\": they take turns.")
  row.back = UI.Fill(row, 0.03, 0.02, 0.05, 0.9, "BORDER")
  row.back:ClearAllPoints()
  row.back:SetPoint("TOPLEFT", 104, -2)
  row.back:SetWidth(21)
  row.back:SetHeight(21)
  row.icon = UI.Icon(row, 105, -3, 19)
  row.name = UI.Line(row, "GameFontHighlight", 131, -6, 176)
  row.on = UI.Drop(row, 312, -3, 166, WHO, function() return Step() and Step().on or "target" end, function(value)
    Step().on = value
    BN.Changed()
  end, 19)
  UI.Tip(row.on, function() return Step() and "Who it goes to" end, "On whoever your mouse is over, on your focus or on yourself, without changing your target.")
  row.ifs = UI.Button(row, "", 482, -3, 184, function() If(Step()) end, "quiet", 19)
  row.ifs.label:SetJustifyH("LEFT")
  UI.Tip(row.ifs, function() return Step() and "When it's used" end, function()
    local when = Step() and Maker.When(Step())

    return (when and BN.Speak("If %s.", when) .. "\n\n" or "") .. BN.Tongue("Click: keys that you hold, fight or no fight, enemy or friend, stance and more, joined with \"and\" and \"or\".")
  end)
  row.cross = UI.Button(row, "", WIDE - 27, -3, 19, function() Out(index) end, "quiet", 19)
  UI.Tip(row.cross, function() return Step() and "Take it out" end)
  UI.Art(row.cross, "Cross", 4, -4, 11, 11, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  row.add = UI.Line(row, "GameFontHighlightSmall", 131, -7, WIDE - 160)
  row.add:SetTextColor(0.72, 0.67, 0.74)

  function row.set(value)
    if value == "pick" then
      Pick(index)
    elseif value == "out" then
      Out(index)
    else
      Move(index, value == "up" and index - 1 or index + 1)
    end
  end

  row:SetScript("OnClick", function(self, which)
    if Drop(Step() and index) then
      return
    elseif which == "RightButton" and Step() then
      UI.Menu(self, MENU, nil, 160)
    else
      Pick(Step() and index)
    end
  end)
  row:SetScript("OnReceiveDrag", function() Drop(Step() and index) end)
  row:SetScript("OnDragStart", function()
    if Step() then
      dragged = index
      Ghost(Maker.Icon(Step()))
    end
  end)
  row:SetScript("OnDragStop", function()
    local from, to = dragged, Below()

    dragged = nil
    Ghost(nil)

    if from and to then
      Move(from, math.min(to, #Now().steps))
    end
  end)
  row:SetScript("OnEnter", function(self)
    local step = Step()

    if GetCursorInfo() or dragged then
      return
    end

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

    if step then
      GameTooltip:SetText(Maker.Name(step), 1, 0.82, 0.4, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Click: something else in its place. Drag it up or down to change the order, a right-click has the same as a list."), 1, 1, 1, 1)
    else
      GameTooltip:SetText(BN.Tongue("One more"), 1, 0.82, 0.4, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Click for a list of your skills, trinkets and items. Or open your spellbook with P and drag a skill onto here, or an item out of your bags. One of your macros works, too: then you can change it."), 1, 1, 1, 1)
    end

    GameTooltip:Show()
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function Paint(row, index)
  local recipe = Now()
  local step = recipe.steps[index]
  local free = not step and index == #recipe.steps + 1

  UI.Show(row, step or free)
  UI.Show(row.first, step and index == 1)
  UI.Show(row.how, step and index > 1)
  UI.Show(row.on, step and step.kind ~= "deed" and Maker.Leads(recipe, index))
  UI.Show(row.ifs, step and Maker.Leads(recipe, index))
  UI.Show(row.cross, step)
  row.add:SetText(free and (index == 1 and "Drag a skill onto here, out of your spellbook (P), or click for a list. Or begin with an example, at the top right." or "One more: drag it onto here, or click for a list") or "")
  UI.Show(row.icon, step)
  UI.Show(row.back, step or free)

  if not step then
    BN.Verbatim(row.name, "")
    return
  end

  row.first:SetText(Maker.How(recipe, 2) == "next" and recipe.steps[2] and "first press" or "each press")
  row.how:Refresh()
  -- a deed is a command of its own, so there's nothing to choose
  row.how:Usable(index > 1 and step.kind ~= "deed" and recipe.steps[index - 1].kind ~= "deed")
  row.icon:SetTexture(Maker.Icon(step))
  row.icon:SetAlpha(Maker.Blank(step) and 0.5 or 1)
  BN.Verbatim(row.name, (Maker.Blank(step) and UI.GOLD or Maker.Known(step) and "" or UI.GREY) .. Maker.Name(step) .. (Maker.Blank(step) and " ...|r" or Maker.Known(step) and "" or "|r"))
  row.on:Refresh()

  local when = Maker.When(step)

  row.ifs:Look(when and "plain" or "quiet")

  if when then
    BN.Verbatim(row.ifs.label, BN.Speak("if %s", when))
  else
    row.ifs:Words("always, no \"if\"")
  end
end

-- Building and showing

-- the examples, and what you've made before together with your macros in the game
local function Examples()
  local list = {}

  for index, one in ipairs(Maker.EXAMPLES) do
    list[index] = { index, one[1], one[2] }
  end

  -- these need more than a macro can hold, so each of them has a box of its own (a player's wish)
  list[#list + 1] = { "mill", "Milling: tick your herbs", "A box with all herbs, a tick for each, and one button for all or none. The macro for it always has room for all of them." }
  list[#list + 1] = { "prospect", "Prospecting: tick your ores", "The same box with all ores." }
  list[#list + 1] = { "dust", "Disenchant one after the other", "Which gear goes and what stays, with a macro and a key for it." }

  return list
end

local function Mine()
  local list, shown = {}, {}

  for index, one in ipairs(Maker.List()) do
    list[#list + 1] = { "k" .. index, gsub(Maker.Title(one), "|", "||"), one == Now() and "The one that you see." or Maker.Say(one) }
    shown[one.made and one.made.body or ""] = true
  end

  for _, one in ipairs(BN.Macros.List()) do
    if not shown[one.body] then
      list[#list + 1] = { "g" .. one.index, BN.Speak("Macro: %s", gsub(one.name, "|", "||")), gsub(one.body, "|", "||") }
    end
  end

  return list
end

local function Build(frame)
  local x = 0

  page.frame, page.ways, page.rows = frame, {}, {}

  for index, one in ipairs(WAYS) do
    page.ways[index] = UI.Button(frame, one[2], x, 0, one[3], function()
      for place_, step in ipairs(Now().steps) do
        step.how = place_ > 1 and one[1] or nil
      end
    end, "quiet", 22)
    UI.Tip(page.ways[index], one[2], one[4])
    x = x + one[3] + 4
  end

  page.examples = UI.Button(frame, "Examples", WIDE - 206, 0, 100, function(self) UI.Menu(self, Examples(), nil, 190) end, "plain", 22)
  page.examples.set = function(value)
    if value == "dust" then
      return BN.Dusting.Open()
    elseif not Maker.EXAMPLES[value] then
      return BN.Grind.Open(value)
    end

    Load(Maker.New(Maker.EXAMPLES[value][3]()))
    Say("Click on the yellow lines and pick your own skills for them.", true)
  end
  UI.Tip(page.examples, "Examples", "Macros that many players use, with empty places for your own skills.")
  page.mine = UI.Button(frame, "My macros", WIDE - 102, 0, 102, function(self)
    local list = Mine()

    if list[1] then
      UI.Menu(self, list, nil, 190)
    else
      Say("You have no macros yet.")
    end
  end, "plain", 22)
  page.mine.set = function(value)
    local which, index = match(value, "^(%a)(%d+)$")

    if which == "k" then
      Load(Maker.List()[tonumber(index)])
      said = nil
    else
      for _, one in ipairs(BN.Macros.List()) do
        if one.index == tonumber(index) then
          Take(one)
        end
      end
    end
  end
  UI.Tip(page.mine, "My macros", "What you've made in here before, and all macros that you have in the game. Pick one to change it.")

  for _, button in ipairs({ page.examples, page.mine }) do
    UI.Art(button, "Down", button:GetWidth() - 15, -7, 9, 9, "OVERLAY"):SetVertexColor(0.85, 0.72, 0.5)
  end

  page.box = UI.Box(frame, 0, -TOP, WIDE, BOX)

  for index = 1, Maker.MOST do
    page.rows[index] = Row(page.box, index)
  end

  -- when the turns begin with the first one again
  local y = -TOP - BOX - 5

  page.again = UI.Line(frame, "GameFontNormalSmall", 6, y - 5, 190)
  page.again:SetText("Begin with the first one again")
  page.fight = UI.Tick(frame, "when the fight ends", 196, y - 1, 136, function(on) Now().reset.fight = on or nil end)
  page.target = UI.Tick(frame, "when I change my target", 336, y - 1, 158, function(on) Now().reset.target = on or nil end)
  page.after = UI.Input(frame, 498, y, 36, 3, "", function(text) Now().reset.after = tonumber(text) end)
  page.seconds = UI.Line(frame, "GameFontHighlightSmall", 540, y - 5, 160)
  page.seconds:SetText("seconds without a press")
  y = y - 25

  local half = (WIDE - 8) / 2

  page.does = UI.Box(frame, 0, y, half, 98)
  UI.Line(page.does, "GameFontNormalSmall", 9, -7, half - 40):SetText("What your macro does")
  page.help = UI.Button(page.does, "?", half - 25, -4, 18, function() end, "quiet", 17)
  UI.Tip(page.help, "What no macro can do", CANT)
  page.words = UI.Label(page.does, "GameFontHighlightSmall", 9, -23, half - 18)
  page.code = UI.Box(frame, half + 8, y, half, 98)
  UI.Line(page.code, "GameFontNormalSmall", 9, -7, 120):SetText("The macro's text")
  page.count = UI.Line(page.code, "GameFontHighlightSmall", half - 169, -7, 160, "RIGHT")
  page.text = UI.Label(page.code, "GameFontHighlightSmall", 9, -23, half - 18)
  y = y - 104

  page.name = UI.Input(frame, 0, y - 2, 128, Maker.LETTERS, "Name", function(text) Now().name = strtrim(text) end)
  page.name:SetHeight(22)
  page.own = UI.Tick(frame, "Only for this character", 138, y - 4, 146, function(on) BN.opt.makerown = on end)
  UI.Tip(page.own, "Only for this character", "The game has 36 places for macros of all characters, and 18 for those of this one.")
  page.put = UI.Button(frame, "", 288, y, 186, function()
    local ok, words_ = Maker.Put(Now(), BN.opt.makerown)

    Say(words_, ok)
  end, "main", 25)
  UI.Tip(page.put, "Make it a macro", "It becomes one of your macros and hangs on your mouse. Drop it on an action bar, that's all. When you change it in here later, the same button changes the one on your bar.")
  page.link = UI.Button(frame, "Link in chat", 480, y, 106, function()
    BN.Links.Put(BN.Macros.Text({ name = Maker.Title(Now()), icon = "Interface\\Icons\\INV_Misc_QuestionMark", body = Maker.Write(Now()) }))
  end, "plain", 25)
  UI.Tip(page.link, "Link in chat", "Puts it into the line that you're writing. Players with this addon click on it and have it.")
  page.anew = UI.Button(frame, "Start anew", 592, y, 108, function()
    Load(Maker.New())
    said = nil
  end, "quiet", 25)
  UI.Tip(page.anew, "Start anew", "This one stays below \"My macros\".")
  page.state = UI.Label(frame, "GameFontHighlightSmall", 2, y - 31, WIDE - 4)
  page.name:Write(Now().name or "")
end

local function Refresh()
  local recipe = Now()
  local many, all = #recipe.steps, nil

  for index = 2, many do
    local how = Maker.How(recipe, index)

    all = (all == nil or all == how) and how or false
  end

  for index, one in ipairs(WAYS) do
    page.ways[index]:Look(all == one[1] and "on" or "quiet")
    page.ways[index]:Usable(many > 1)
  end

  for index, row in ipairs(page.rows) do
    Paint(row, index)
  end

  local turns = Maker.Turns(recipe)

  for _, thing in ipairs({ page.again, page.fight, page.target, page.after, page.seconds }) do
    UI.Show(thing, turns)
  end

  page.fight:Set(recipe.reset.fight)
  page.target:Set(recipe.reset.target)

  if not page.after:HasFocus() then
    page.after:Write(recipe.reset.after and tostring(recipe.reset.after) or "")
  end

  local body, flaws = Maker.Write(recipe), Maker.Flaws(recipe)
  local flaw = flaws[1]

  BN.Verbatim(page.words, (body == "" and UI.GREY .. BN.Tongue("Put a skill in, and here stands in plain words what your macro does.") .. "|r" or Maker.Say(recipe))
    .. (flaw and not flaw.empty and "\n" .. (flaw.hard and UI.EMBER or UI.GOLD) .. flaw[1] .. "|r" or ""))
  BN.Verbatim(page.text, (gsub(body, "|", "||")))
  page.count:SetText(body == "" and "" or (#body > Maker.LONG and UI.EMBER or UI.GREY) .. BN.Speak("%d of %d letters", #body, Maker.LONG) .. "|r")
  page.own:Set(BN.opt.makerown)
  page.put:Words(recipe.made and "Change my macro" or "Put it on my bar")
  page.put:Usable(not (flaw and flaw.hard))
  page.link:Usable(not (flaw and flaw.hard))
  page.anew:Usable(many > 0)
  page.name.hint:SetText(many > 0 and Maker.Title(recipe) or "Name")
  page.state:SetText(said or "")

  if iffer and iffer:IsShown() then
    LookIf()
  end
end

BN.Page({ name = "maker", title = "Macro Maker", plain = "macros without typing", moo = 25, big = { WIDE + 28, HIGH + 58 }, build = Build, refresh = Refresh,
  tip = "Puts macros together out of your skills: drag them in, say how they go together, and give each one an \"if\". It writes the macro and puts it on your bar.",
  shut = function()
    for _, popup in pairs({ iffer or false, picker or false }) do
      if popup then
        popup:Hide()
      end
    end
  end,
  parts = function()
    local rows = page.rows or {}

    return { rows = page.box, ways = page.ways, examples = page.examples, mine = page.mine, how = rows[2] and rows[2].how, on = rows[1] and rows[1].on, ifs = rows[1] and rows[1].ifs, text = page.code, does = page.does,
      does = page.does, put = page.put, link = page.link, name = page.name }
  end })

-- somebody drops a macro of the game's on it from elsewhere, or a build shows its skills: these go in, one after the other
function Maker.Open(recipe)
  Load(Maker.New(recipe))
  BN.OpenPage("maker")
end

-- the same for the text of a macro. Returns false when it can't be shown as lines.
function Maker.OpenText(one)
  local recipe = Maker.Read(one.body, one.name)

  if recipe then
    Maker.Open(recipe)
  end

  return recipe ~= nil
end

-- a button in the game's own window for macros
BN.On("ADDON_LOADED", function(name)
  if name == "Blizzard_MacroUI" and BN.Switch.On("maker") and type(_G.MacroFrame) == "table" and not page.door then
    page.door = UI.Button(_G.MacroFrame, "Macro Maker", 99, -411, 82, function()
      if type(HideUIPanel) == "function" then
        HideUIPanel(_G.MacroFrame)
      end

      BN.OpenPage("maker")
    end, "main", 22)
    UI.Tip(page.door, "Macro Maker", "Puts macros together out of your skills, without typing.")
  end
end)
