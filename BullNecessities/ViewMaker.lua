-- The window of the Macro Maker. Each skill has a line of its own, like the parts of an equation: a word for how it goes with the one before, the skill, who it goes to, and its "if". Skills come in by
-- dragging them out of the spellbook, or out of a list. Below that stands what it does in plain words and the text of the macro, both while one clicks. How macros are written is in Maker.lua.
-- A macro that the lines have no words for stands there as its text instead, and can be changed like that.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Maker = BN.UI, BN.Maker
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local gsub, lower, match, sub = string.gsub, string.lower, string.match, string.sub

local WIDE, HIGH = 700, 452
local TOP, BOX = 30, 240                -- where the lines begin, and how much room all of them have together
local TALL, LEAST = 40, 5               -- how high a line is as long as there's room, and the room of so many lines is always there
local LOW = HIGH - 54                   -- where the two cards below the lines end
local TILE = 78                         -- how high an example is, while there's nothing else yet
local IF, LINE, GRID, HEAD = 580, 24, 3, 104    -- the window for the "if": how wide, how high one of its lines is, so many conditions next to each other, and the words in front of them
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

local CANTS = "No macro can ask whether a skill is ready, or about health and buffs. The game doesn't allow it."

-- the conditions by what they're about. The forms of your class come after them.
local ABOUT = {
  { "Often used", { "shift", "enemy", "fight" } },
  { "Keys", { "ctrl", "alt", "nokey", "right" } },
  { "Who it goes to", { "friend", "alive", "dead", "there", "nobody" } },
  { "You", { "nofight", "shield", "stealth", "nostealth", "channel", "nochannel" } },
  { "Where you are", { "mounted", "nomount", "swimming", "flying", "flyable", "inside", "outside" } },
  { "Group and pet", { "group", "raid", "alone", "pet", "nopet" } },
}

-- what two of them are good for
local SUCH = {
  alive = "For example a heal for the one under your mouse, and otherwise for yourself: a dead one would only bring an error.",
  there = "For example a skill on your focus, when you have one, and otherwise on your target.",
}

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

-- something in a line is another now, so what the last click has done is old
local function Change()
  said = nil
  BN.Changed()
end

-- another one comes into the window. What was in there is kept, as long as there's a skill in it.
local function Load(recipe)
  local before = Now()

  if before ~= recipe and not Maker.Empty(before) then
    Maker.Keep(before)
  end

  BN.me.maker = recipe

  if iffer then
    iffer:Hide()
  end

  -- there are no lines for a skill out of the list
  if picker and recipe.text then
    picker:Hide()
  end

  if page.name then
    page.name:Write(recipe.name or "")
  end
end

-- What hangs on the mouse

-- a macro's text as lines, or as the text that it is when they can't say it
local function Recipe(one)
  return Maker.New(Maker.Read(one.body, one.name) or Maker.Text(one.body, one.name, one.icon))
end

-- a macro of the game's: into the window
local function Take(one)
  local recipe = Recipe(one)

  recipe.made = { name = one.name, body = one.body }
  Load(recipe)
  Say(BN.Speak(recipe.text and "%s is in here now, as its text. Change it, and the button below changes your macro." or "%s is in here now. Change it, and the button below changes your macro.", one.name), true)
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

  Change()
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
  UI.Button(popup, "x", wide - 34, -12, 22, function() popup:Hide() end, "quiet", 22)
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
    picker.search = UI.Input(picker, 18, -65, PICK - 36, 40, "Search", function(text)
      words = strtrim(text)
      LookPicker()
    end)

    local box = UI.Box(picker, 18, -90, PICK - 36, SEEN * 22 + 2)

    picker.list = UI.List(box, 1, -1, PICK - 38, SEEN, 22, function(row)
      row.icon = UI.Icon(row, 5, -2, 18)
      row.name = UI.Line(row, "GameFontHighlightSmall", 29, -5, PICK - 82)
      row.head = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 6, -6, PICK - 56), "faint")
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

-- the conditions in their groups: { { heading, { condition, ... } }, ... }
local function Grouped()
  local groups, all, seen = {}, Maker.Conditions(), {}

  for index, about in ipairs(ABOUT) do
    groups[index] = { about[1], {} }

    for _, key in ipairs(about[2]) do
      local condition = Maker.Condition(key)

      seen[key] = true
      groups[index][2][#groups[index][2] + 1] = condition
    end
  end

  local forms = {}

  for _, one in ipairs(all) do
    if not seen[one[1]] then
      forms[#forms + 1] = one
    end
  end

  if forms[1] then
    groups[#groups + 1] = { "Your form", forms }
  end

  return groups
end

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
  local wide, high, used = (IF - 36 - HEAD) / GRID, 0, 0

  iffer.grid:ClearAllPoints()
  iffer.grid:SetPoint("TOPLEFT", 18, y)

  for index, group in ipairs(Grouped()) do
    local head = iffer.heads[index]

    if not head then
      head = MooSkin.Ink(UI.Line(iffer.grid, "GameFontHighlightSmall", 0, 0, HEAD - 8), "soft")
      iffer.heads[index] = head
    end

    head:SetText(group[1])
    head:ClearAllPoints()
    head:SetPoint("TOPLEFT", 0, -high - 4)

    for place, one in ipairs(group[2]) do
      used = used + 1

      local button = iffer.buttons[used]

      if not button then
        button = UI.Button(iffer.grid, "", 0, 0, wide - 4, function(self) iffer.Click(self.key) end, "quiet", 20)
        UI.Tip(button, function(self) return SUCH[self.key] and button.label:GetText() end, function(self) return SUCH[self.key] end)
        iffer.buttons[used] = button
      end

      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", HEAD + (place - 1) % GRID * wide, -high - floor((place - 1) / GRID) * 23)
      button.key = one[1]
      button:Look(has[one[1]] and "on" or "quiet")
      UI.Show(button, true)

      if one.own then
        BN.Verbatim(button.label, one[2])
      else
        button:Words(one[2])
      end
    end

    high = high + ceil(#group[2] / GRID) * 23 + 8
  end

  for index = used + 1, #iffer.buttons do
    UI.Show(iffer.buttons[index], false)
  end

  iffer.note:ClearAllPoints()
  iffer.note:SetPoint("TOPLEFT", 18, y - high - 2)
  iffer.none:ClearAllPoints()
  iffer.none:SetPoint("TOPLEFT", 18, y - high - 2 - iffer.note:GetHeight() - 10)
  iffer.none:Usable(ifs[1])
  iffer:SetHeight(-y + high + iffer.note:GetHeight() + 56)
end

local function If(step)
  if not iffer then
    iffer = UI.Popup("BullNecessitiesMakerIf", IF, 400)
    iffer.title = UI.Line(iffer, "GameFontNormal", 18, -16, IF - 60)
    Cross(iffer, IF)
    iffer.lines, iffer.buttons, iffer.heads = {}, {}, {}
    iffer.always = UI.Line(iffer, "GameFontHighlightSmall", 18, -46, IF - 36)

    -- a click on a condition: in, or out again. Two that are never true together come with "or".
    function iffer.Click(key)
      local ifs = iffer.step.ifs

      said = nil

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
      MooSkin.Fill(UI.Soft(line, nil, 5), "card")

      line.word = UI.Button(line, "", 2, -2, 46, function()
        local one = iffer.step.ifs[index]

        one[2] = one[2] == "or" and "and" or "or"
        LookIf()
      end, "plain", 18)
      UI.Tip(line.word, "and, or", "A click changes it. With \"and\" both have to be true, with \"or\" one of them is enough. What's in front of an \"or\" belongs together.")
      line.text = UI.Line(line, "GameFontHighlightSmall", 58, -5, IF - 200)
      line.no = UI.Button(line, "not", IF - 106, -2, 44, function()
        local one = iffer.step.ifs[index]

        one.no = not one.no or nil
        said = nil
        LookIf()
      end, "quiet", 18)
      UI.Tip(line.no, "not", "Turns it around: only when that isn't true.")
      line.cross = UI.Button(line, "x", IF - 58, -1, 20, function()
        table.remove(iffer.step.ifs, index)
        LookIf()
      end, "tab", 20)
      iffer.lines[index] = line
    end

    iffer.grid = CreateFrame("Frame", nil, iffer)
    iffer.grid:SetWidth(IF - 36)
    iffer.grid:SetHeight(20)
    iffer.note = UI.Label(iffer, "GameFontHighlightSmall", 18, 0, IF - 36)
    MooSkin.Ink(iffer.note, "faint")
    iffer.note:SetText(CANTS)
    iffer.none = UI.Button(iffer, "Always, without an if", 18, 0, 150, function()
      iffer.step.ifs = {}
      LookIf()
    end, "quiet", 24)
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

local WHO, SAYS = {}, {}

for index, one in ipairs(Maker.WHO) do
  WHO[index] = { one[1], one.short or one[2], one.short and one[2] or nil }
  SAYS[one[1]] = one.says
end

local MENU = { { "pick", "Something else in its place" }, { "up", "Move it up" }, { "down", "Move it down" }, { "out", "Take it out" } }

-- Where the pieces of a line are: with few lines each of them is higher.
-- only: it's the one in an empty window, and begins at the left.
local function Seat(row, index, tall, only)
  if row.tall == tall and row.only == only then
    return
  end

  row.tall, row.only = tall, only
  row:SetPoint("TOPLEFT", 4, -4 - (index - 1) * tall)
  row:SetHeight(tall)
  row.lit:Bend(tall)

  for _, one in ipairs(row.seats) do
    one[1]:ClearAllPoints()
    one[1]:SetPoint("TOPLEFT", only and one[2] - 98 or one[2], -floor((tall - one[3]) / 2))
  end
end

local function Often(index, more)
  local step = Now().steps[index]
  local times = math.min(Maker.TIMES, max(1, (step.times or 1) + more))

  step.times = times > 1 and times or nil
  Change()
end

local function Row(parent, index)
  local row = CreateFrame("Button", nil, parent)

  row.makerline = index
  row:SetWidth(WIDE - 8)
  row:SetHeight(24)
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:RegisterForDrag("LeftButton")
  row.lit = UI.Row(row, "HIGHLIGHT", 24, "veil")
  row.hair = UI.Under(row)

  local function Step()
    return Now().steps[index]
  end

  row.first = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 12, 0, 92), "soft")
  row.how = UI.Drop(row, 4, 0, 96, HOWS, function() return Step() and Maker.How(Now(), index) end, function(value)
    Step().how = value
    Change()
  end, 20)
  UI.Tip(row.how, function() return Step() and "How it goes with the one before" end, "\"and also\": the same press uses both. \"otherwise\": this one when the \"if\" of the one before isn't true. \"next press\": they take turns.")
  row.icon = UI.Icon(row, 110, 0, 20)
  -- a place without a skill: a plus where its picture comes
  row.back = CreateFrame("Frame", nil, row)
  row.back:SetWidth(20)
  row.back:SetHeight(20)
  MooSkin.Fill(UI.Soft(row.back, nil, 5), "raised")
  MooSkin.Fill(UI.Art(row.back, "Plus", 5, -5, 10, 10, "OVERLAY"), "goldink")
  row.name = UI.Line(row, "GameFontHighlight", 138, 0, 150)
  row.less = UI.Button(row, "-", 294, 0, 20, function() Often(index, -1) end, "quiet", 20)
  row.times = UI.Line(row, "GameFontHighlightSmall", 316, 0, 68, "CENTER")
  row.more = UI.Button(row, "+", 386, 0, 20, function() Often(index, 1) end, "quiet", 20)
  UI.Tip(row.less, function() return Step() and "One time less" end)
  UI.Tip(row.more, function() return Step() and "Once more in a row" end, "So many presses in a row use this one, before the next one has its turn.")
  row.on = UI.Drop(row, 294, 0, 152, WHO, function() return Step() and Step().on or "target" end, function(value)
    Step().on = value
    Change()
  end, 20)
  UI.Tip(row.on, function() return Step() and "Who it goes to" end, "On whoever your mouse is over, on your focus or on yourself, without changing your target.")
  row.ifs = UI.Button(row, "", 450, 0, 212, function() If(Step()) end, "quiet", 20)
  row.ifs.label:SetJustifyH("LEFT")
  UI.Tip(row.ifs, function() return Step() and "When it's used" end, function()
    local when = Step() and Maker.When(Step())

    return (when and BN.Speak("If %s.", when) .. "\n\n" or "") .. BN.Tongue("Click: keys that you hold, fight or no fight, enemy or friend, stance and more, joined with \"and\" and \"or\".")
  end)
  row.cross = UI.Button(row, "x", WIDE - 34, 0, 20, function() Out(index) end, "tab", 20)
  UI.Tip(row.cross, function() return Step() and "Take it out" end)
  row.add = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 138, 0, WIDE - 160), "soft")
  row.seats = { { row.first, 12, 11 }, { row.how, 4, 20 }, { row.icon, 110, 20 }, { row.back, 110, 20 }, { row.name, 138, 13 }, { row.on, 294, 20 }, { row.ifs, 450, 20 }, { row.cross, WIDE - 34, 20 }, { row.add, 138, 11 },
    { row.less, 294, 20 }, { row.times, 316, 11 }, { row.more, 386, 20 } }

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
  row.add:SetText(free and (index == 1 and "Drag a skill onto here, out of your spellbook (P), or click for a list." or "One more: drag it onto here, or click for a list") or "")
  UI.Show(row.icon, step and not Maker.Blank(step))
  UI.Show(row.back, free or step and Maker.Blank(step))
  UI.Show(row.hair, step)

  -- the number stands where the later ones of the turns have nothing else
  local times = step and not Maker.Leads(recipe, index) and Maker.Times(recipe, index)

  for _, thing in ipairs({ row.less, row.times, row.more }) do
    UI.Show(thing, times)
  end

  row.times:SetText(times and (times == 1 and "one time" or BN.Speak("%d times", times)) or "")
  row.less:Usable(times and times > 1)
  row.more:Usable(times and times < Maker.TIMES)

  if not step then
    BN.Verbatim(row.name, "")
    return
  end

  row.first:SetText(Maker.How(recipe, 2) == "next" and recipe.steps[2] and "first press" or recipe.steps[2] and Maker.How(recipe, 2) == "else" and "first, try" or "each press")
  row.how:Refresh()
  -- a deed is a command of its own, so there's nothing to choose
  row.how:Usable(index > 1 and step.kind ~= "deed" and recipe.steps[index - 1].kind ~= "deed")
  row.icon:SetTexture(Maker.Icon(step))
  BN.Verbatim(row.name, (Maker.Blank(step) and UI.GOLD or Maker.Known(step) and "" or UI.GREY) .. (not times and Maker.Times(recipe, index) > 1 and Maker.Times(recipe, index) .. " x " or "") .. Maker.Name(step) .. (Maker.Blank(step) and " ...|r" or Maker.Known(step) and "" or "|r"))

  -- as it goes on behind the skill. Your target is what comes by itself, so only somebody else stands out.
  row.on:Words(SAYS[step.on or "target"] or "on your target")
  row.on:Look((step.on or "target") == "target" and "quiet" or "plain")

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

local function Begin(index)
  Load(Maker.New(Maker.EXAMPLES[index][3]()))
  Say("Click on the yellow lines and pick your own skills for them.", true)
end

-- While there's nothing in it yet: the examples to click on, two next to each other
local function Starts(parent)
  local starts = CreateFrame("Frame", nil, parent)
  local wide = (WIDE - 24 - 8) / 2

  starts:SetPoint("TOPLEFT", 12, -44)
  starts:SetWidth(WIDE - 24)
  starts:SetHeight(20 + 4 * TILE)
  MooSkin.Ink(UI.Line(starts, "GameFontHighlightSmall", 2, -2, WIDE - 30), "soft"):SetText("Or begin with one of these")

  for index, one in ipairs(Maker.EXAMPLES) do
    local tile = CreateFrame("Button", nil, starts)

    tile:SetPoint("TOPLEFT", (index - 1) % 2 * (wide + 8), -20 - floor((index - 1) / 2) * TILE)
    tile:SetWidth(wide)
    tile:SetHeight(TILE - 6)
    MooSkin.Fill(UI.Soft(tile, nil, 7), "raised", 0.55)
    MooSkin.Fill(UI.Soft(tile, "HIGHLIGHT", 7), "veil")
    UI.Line(tile, "GameFontHighlight", 14, -19, wide - 44):SetText(one[1])
    MooSkin.Ink(UI.Line(tile, "GameFontHighlightSmall", 14, -38, wide - 44), "soft"):SetText(one.short)
    MooSkin.Fill(UI.Art(tile, "Chevron", wide - 24, -(TILE - 14) / 2, 10, 10, "OVERLAY"), "faint")
    UI.Tip(tile, one[1], one[2])
    tile:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      Begin(index)
    end)
  end

  return starts
end

-- as much of a text as fits into its card. The whole one is in the tooltip then.
local function Fit(box, label, text, room)
  BN.Verbatim(label, text)
  box.whole = nil

  while #text > 20 and label:GetHeight() > room do
    box.whole = box.whole or text
    text = gsub(gsub(sub(text, 1, #text - 12), "[\192-\255][\128-\191]*$", ""), "|+$", "")
    BN.Verbatim(label, text .. " ...")
  end
end

-- The two cards below the lines take what these leave free, and a line of the turns comes in between. long: so long is what it does, in letters. Returns how high a text in them can get.
local function Lay(many, turns, long)
  local shown = max(LEAST, min(Maker.MOST, many + 1))
  local tall = min(TALL, floor((BOX - 8) / shown))
  local high = many == 0 and 48 + 20 + 4 * TILE or shown * tall + 8
  local y = -TOP - high - 8

  page.box:SetHeight(high)

  for index, row in ipairs(page.rows) do
    Seat(row, index, many == 0 and TALL or tall, many == 0)
  end

  for _, one in ipairs(page.turning) do
    one[1]:ClearAllPoints()
    one[1]:SetPoint("TOPLEFT", one[2], y - one[3])
  end

  y = turns and y - 26 or y

  for _, one in ipairs({ page.does, page.code }) do
    one:ClearAllPoints()
    one:SetPoint("TOPLEFT", one.left, y)
    one:SetHeight(LOW + y)
  end

  -- with few lines there's room for larger words
  local large = long > 0 and long < 240 and LOW + y > 120

  if page.large ~= large then
    page.large = large
    page.words.full, page.words.base = nil, MooSize.Font(large and "GameFontHighlight" or "GameFontHighlightSmall")
    page.words:SetFontObject(page.words.base)
    page.words:SetJustifyH("LEFT")
  end

  return LOW + y - 36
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

      said = nil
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

    Begin(value)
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
    MooSkin.Fill(UI.Art(button, "Down", button:GetWidth() - 16, -7, 9, 9, "OVERLAY"), "soft")
    button.label:SetWidth(button:GetWidth() - 26)
  end

  page.box = UI.Box(frame, 0, -TOP, WIDE, BOX)
  -- as long as it's empty one sees where a skill goes: a field with a golden line around it
  page.field = CreateFrame("Frame", nil, page.box)
  page.field:SetPoint("TOPLEFT", 8, -6)
  page.field:SetWidth(WIDE - 16)
  page.field:SetHeight(TALL - 4)
  MooSkin.Fill(UI.Soft(page.field, nil, 7), "sunk")

  for _, line in ipairs(UI.Edge(page.field, 0.9)) do
    MooSkin.Fill(line, "gold", 0.7)
  end

  page.starts = Starts(page.box)

  for index = 1, Maker.MOST do
    page.rows[index] = Row(page.box, index)
  end

  -- in place of the lines, for what they can't say. The game doubles a stroke that somebody types.
  page.edit, page.paper = UI.Code(frame, 0, -TOP, WIDE, BOX, 2 * Maker.LONG, function(text)
    if Now().text then
      Now().text = gsub(text, "||", "|")
    end
  end)
  page.edit:SetScript("OnReceiveDrag", function()
    if GetCursorInfo() == "macro" then
      Drop()
    end
  end)
  page.lines = UI.Button(frame, "Show it as lines", 0, 0, 130, function()
    local one = Now()
    local recipe = Maker.Read(one.text, one.name)

    if recipe then
      recipe.id, recipe.made = one.id, one.made
      BN.me.maker, said = recipe, nil
    end
  end, "plain", 22)
  UI.Tip(page.lines, "Show it as lines", "As soon as the lines have words for everything in this text.")

  -- when the turns begin with the first one again
  page.again = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", 6, 0, 186), "soft")
  page.again:SetText("Begin with the first one again")
  page.fight = UI.Tick(frame, "when the fight ends", 196, 0, 136, function(on) Now().reset.fight = on or nil end)
  page.target = UI.Tick(frame, "when I change my target", 336, 0, 158, function(on) Now().reset.target = on or nil end)
  page.after = UI.Input(frame, 498, 0, 36, 3, "", function(text) Now().reset.after = tonumber(text) end)
  page.seconds = UI.Line(frame, "GameFontHighlightSmall", 540, 0, 160)
  page.seconds:SetText("seconds without a press")
  page.turning = { { page.again, 6, 5 }, { page.fight, 196, 1 }, { page.target, 336, 1 }, { page.after, 498, 0 }, { page.seconds, 540, 5 } }

  local half = (WIDE - 8) / 2

  local function Card(x_, title)
    local card = UI.Box(frame, x_, -TOP - BOX - 8, half, 100)

    card.left = x_
    MooSkin.Ink(UI.Line(card, "GameFontHighlightSmall", 12, -10, half - 120), "soft"):SetText(title)
    -- only when there's more than one sees
    card:EnableMouse(true)
    UI.Tip(card, function() return card.whole and title end, function() return card.whole end)

    return card
  end

  page.does = Card(0, "What your macro does")
  page.help = UI.Button(page.does, "?", half - 28, -6, 20, function() end, "quiet", 20)
  UI.Tip(page.help, "What no macro can do", CANT)
  page.words = UI.Label(page.does, "GameFontHighlightSmall", 12, -29, half - 24)
  page.code = Card(half + 8, "The macro's text")
  page.count = UI.Line(page.code, "GameFontHighlightSmall", half - 172, -10, 160, "RIGHT")
  page.text = MooSkin.Ink(UI.Label(page.code, "GameFontHighlightSmall", 12, -29, half - 24), "soft")
  page.state = UI.Line(frame, "GameFontHighlightSmall", 2, -LOW - 4, WIDE - 4)

  local y = -HIGH + 34

  page.name = UI.Input(frame, 0, y, 148, Maker.LETTERS, "Name", function(text) Now().name = strtrim(text) end)
  page.name:SetHeight(24)
  page.name.hint:ClearAllPoints()
  page.name.hint:SetPoint("TOPLEFT", 7, -7)
  page.own = UI.Tick(frame, "Only for this character", 160, y - 3, 146, function(on) BN.opt.makerown = on end)
  UI.Tip(page.own, "Only for this character", "The game has 36 places for macros of all characters, and 18 for those of this one.")
  page.anew = UI.Button(frame, "Start over", 312, y, 96, function()
    Load(Maker.New())
    said = nil
  end, "quiet", 24)
  UI.Tip(page.anew, "Start over", "This one stays below \"My macros\".")
  page.link = UI.Button(frame, "Link in chat", 412, y, 100, function()
    BN.Links.Put(BN.Macros.Text({ name = Maker.Title(Now()), icon = "Interface\\Icons\\INV_Misc_QuestionMark", body = Maker.Write(Now()) }))
  end, "plain", 24)
  UI.Tip(page.link, "Link in chat", "Puts it into the line that you're writing. Players with this addon click on it and have it.")
  page.put = UI.Button(frame, "", 516, y, WIDE - 516, function()
    local ok, words_ = Maker.Put(Now(), BN.opt.makerown)

    Say(words_, ok)
  end, "main", 24)
  UI.Tip(page.put, "Make it a macro", "It becomes one of your macros and hangs on your mouse. Drop it on an action bar, that's all. When you change it in here later, the same button changes the one on your bar.")
  page.name:Write(Now().name or "")
end

-- a text: why it isn't shown as lines
local function Why(recipe)
  local lines, line = Maker.Read(recipe.text, recipe.name)

  page.lines:Usable(lines)

  return lines and BN.Tongue("The lines have words for all of this. The button at the top left shows it with them.") or
    line and BN.Speak("This macro stays a text, because the lines have no words for this: %s", (gsub(line, "|", "||"))) or
    BN.Speak("This macro stays a text, because there's room for %d lines and it needs more, or has no skill in it.", Maker.MOST)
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
    -- with one skill there's nothing that could go together
    UI.Show(page.ways[index], many > 1)
  end

  for index, row in ipairs(page.rows) do
    Paint(row, index)
  end

  local text = recipe.text

  UI.Show(page.box, not text)
  UI.Show(page.paper, text)
  UI.Show(page.lines, text)

  if text and gsub(page.edit:GetText(), "||", "|") ~= text then
    page.edit:Write((gsub(text, "|", "||")))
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

  UI.Show(page.starts, many == 0 and not text)
  UI.Show(page.field, many == 0 and not text)

  -- what's below the lines only makes sense once there's a skill in them
  for _, one in ipairs({ page.does, page.code, page.name, page.own, page.anew, page.link, page.put }) do
    UI.Show(one, many > 0 or text)
  end

  local body, flaw = Maker.Write(recipe), Maker.Flaws(recipe)[1]
  local wrong = flaw and not flaw.empty and (flaw.hard and UI.EMBER or UI.GOLD) .. flaw[1] .. "|r" or nil

  local says = text and Why(recipe) or Maker.Say(recipe)
  local room = Lay(text and Maker.MOST or many, turns, #says)

  Fit(page.does, page.words, body == "" and not text and UI.GREY .. BN.Tongue("Put a skill in, and here stands in plain words what your macro does.") .. "|r" or says, room)
  Fit(page.code, page.text, text and BN.Tongue("You write it above, like in the game's own window: each command in a line of its own.") or (gsub(body, "|", "||")), room)
  page.count:SetText(body == "" and "" or (#body > Maker.LONG and UI.EMBER or UI.GREY) .. BN.Speak("%d of %d letters", #body, Maker.LONG) .. "|r")
  -- what keeps it from working comes before what the last click has done
  BN.Verbatim(page.state, flaw and flaw.hard and wrong or said or wrong or "")
  page.own:Set(BN.opt.makerown)
  page.put:Words(recipe.made and "Change my macro" or "Put it on my bar")
  page.put:Usable(not (flaw and flaw.hard))
  page.link:Usable(not (flaw and flaw.hard))
  page.anew:Usable(many > 0 or text)
  page.name.hint:SetText((many > 0 or text) and Maker.Title(recipe) or "Name")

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

    -- with an empty line the ways and the cards aren't there yet: then the lines are what it's about
    local ways = page.ways and page.ways[1] and page.ways[1]:IsShown() and page.ways or page.box
    local does = page.does and page.does:IsShown() and page.does or page.box

    local function Seen(one)
      return one and one:IsShown() and one or page.box
    end

    return { rows = BN.me.maker and BN.me.maker.text and page.paper or page.box, ways = ways, examples = page.examples, mine = page.mine, how = rows[2] and rows[2].how, on = rows[1] and rows[1].on, ifs = rows[1] and rows[1].ifs, text = does == page.box and does or page.code,
      does = does, put = Seen(page.put), link = Seen(page.link), name = Seen(page.name) }
  end })

-- somebody drops a macro of the game's on it from elsewhere, or a build shows its skills: these go in, one after the other
function Maker.Open(recipe)
  Load(Maker.New(recipe))
  BN.OpenPage("maker")
end

-- the same for a macro of somebody else
function Maker.OpenText(one)
  Load(Recipe(one))
  BN.OpenPage("maker")
end

-- a button in the game's own window for macros
BN.On("ADDON_LOADED", function(name)
  if name == "Blizzard_MacroUI" and BN.Switch.May("maker") and type(_G.MacroFrame) == "table" and not page.door then
    page.door = UI.Button(_G.MacroFrame, "Macro Maker", 99, -411, 82, function()
      if type(HideUIPanel) == "function" then
        HideUIPanel(_G.MacroFrame)
      end

      BN.OpenPage("maker")
    end, "main", 22)
    UI.Tip(page.door, "Macro Maker", "Puts macros together out of your skills, without typing.")
  end
end)
