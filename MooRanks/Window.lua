-- The window: a page with the ranks, a page with the members, and a strip that shows how far the work is. Nothing here moves anybody,
-- that's all in Job.lua.

local _, MR = ...
local CreateFrame = MooSize.Frame

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local WIDTH, HEIGHT = 716, 522
local ART = "Interface\\AddOns\\MooRanks\\"
local TOP, DEEP, STRIP = -86, 344, 64    -- where the pages begin, how high they are, and the strip below them
local FORM = 226                        -- width of the panel at the right
local ROWS, LINE = 13, 18               -- members that show at once, and the height of one
local GOLD, GREY, ORANGE, GREEN = "|cffffd473", "|cff9d948a", "|cffff9040", "|cff60e070"
local MANY = 50                         -- more members than this are orange, because everybody online sees a line for each one

local window, ranks, people, strip, menu, question
local stale, clock, slow = false, 0, 0
local picked = false                    -- is the list on the members page still right?
local form                              -- what the panel at the right is for: { kind = "new", below = 2 } or { kind = "remove", rank = 3 }
local tell = true                       -- tell the guild first?
local host                              -- the addon that has this one as a module, see MooRanks at the end
local ticked, shown, first = {}, {}, 1  -- the members page: who has a tick, who fits the filters, the first one that shows
local filter = { words = "", low = 0, high = 0, away = 0 }
local sorting, backwards = "rank", false

-- Building blocks

local function Edge(frame, r, g, b, a, layer)
  local lines = {}

  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" },
    { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, layer or "BORDER")

    line:SetTexture(r, g, b, a)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
    lines[#lines + 1] = line
  end

  return lines
end

local function Back(frame, r, g, b, a, edge)
  local back = frame:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(r, g, b, a)
  back:SetAllPoints()
  Edge(frame, 0.91, 0.6, 0.27, edge or 0.8)
end

local function Label(parent, font, x, y, width, justify)
  local text = MooSize.Text(parent, font)

  text:SetPoint("TOPLEFT", x, y)
  text:SetWidth(width)
  text:SetJustifyH(justify or "LEFT")

  return text
end

-- the gold of Moophisto's other addons
local function Title(label)
  label:SetTextColor(1, 0.83, 0.45)

  return label
end

-- text: words, or a function that gives them. It shows on a button that's off, too, because that's when people wonder.
local function Tip(frame, title, text)
  if frame.SetMotionScriptsWhileDisabled then
    frame:SetMotionScriptsWhileDisabled(true)
  end

  frame:SetScript("OnEnter", function(self)
    local words = type(text) == "function" and text() or type(text) == "string" and text or nil

    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)

    if words then
      GameTooltip:AddLine(words, 1, 1, 1, 1)
    end

    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- The looks of a button, the same as in Moophisto's other addons: "gold" is what brings you on, and there's only one of it in one place. "red" can't be undone.
-- "quiet" is everything else, and "tab" and "open" are for the pages. Each: the button, its edge, dark words?
local LOOKS = {
  gold = { { 0.93, 0.68, 0.24 }, { 1, 0.88, 0.55, 0.9 }, true },
  red = { { 0.45, 0.14, 0.1 }, { 0.9, 0.45, 0.32, 0.8 } },
  quiet = { { 0.14, 0.11, 0.18 }, { 0.91, 0.6, 0.27, 0.5 } },
  tab = { { 0.12, 0.09, 0.155 }, { 0.91, 0.6, 0.27, 0.3 } },
  open = { { 0.23, 0.17, 0.28 }, { 0.91, 0.6, 0.27, 0.6 } },
}

-- dark words for the golden ones, without the game's shadow, because right behind dark letters that only smears them
local DARK = CreateFont("MooRanksDark")

DARK:SetFontObject(MooSize.Font("GameFontNormalSmall"))
DARK:SetTextColor(0.13, 0.07, 0.02)
DARK:SetShadowColor(0, 0, 0, 0)

-- One of the pictures of a button. The game's own button has all of them, but Ebonhold's own addon replaces it with one that's drawn from three pieces, and that one only has the
-- picture for the mouse. So whatever is missing gets made.
local function Face(button, name)
  local get = button["Get" .. name .. "Texture"]

  if not get(button) then
    button["Set" .. name .. "Texture"](button, "Interface\\Buttons\\WHITE8X8")
  end

  return get(button) or button:CreateTexture(nil, "BACKGROUND")
end

local function Style(button, look)
  if button.look == look then
    return button
  end

  local color, edge, dark = unpack(LOOKS[look])

  button.look = look

  for name, shade in pairs({ Normal = 1, Pushed = 0.8 }) do
    Face(button, name):SetTexture(color[1] * shade, color[2] * shade, color[3] * shade, 1)
  end

  if not button.edge then
    -- Ebonhold's three pieces would look out behind ours
    for _, side in ipairs({ "Left", "Middle", "Right" }) do
      if type(button[side]) == "table" and button[side].SetAlpha then
        button[side]:SetAlpha(0)
      end
    end

    Face(button, "Disabled"):SetTexture(0.12, 0.1, 0.12, 0.95)
    Face(button, "Highlight"):SetTexture(1, 0.92, 0.75, 0.16)
    button:SetDisabledFontObject(MooSize.Font("GameFontDisableSmall"))
    button.edge = Edge(button, 1, 1, 1, 1, "OVERLAY")
  end

  for _, line in ipairs(button.edge) do
    line:SetTexture(edge[1], edge[2], edge[3], edge[4])
  end

  button:SetNormalFontObject(dark and DARK or MooSize.Font("GameFontHighlightSmall"))
  button:SetHighlightFontObject(dark and DARK or MooSize.Font("GameFontHighlightSmall"))

  return button
end

local function Push(parent, text, x, y, width, onClick, look)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(text)
  button:SetScript("OnClick", onClick)

  return Style(button, look or "quiet")
end

local function Enable(button, on)
  if on then
    button:Enable()
  else
    button:Disable()
  end

  for _, line in ipairs(button.edge or {}) do
    line:SetAlpha(on and 1 or 0.35)
  end
end

local function Show(frame, on)
  if on then
    frame:Show()
  else
    frame:Hide()
  end
end

local function Input(name, parent, x, y, width, letters, numbers, onChange)
  local box = CreateFrame("EditBox", name, parent, "InputBoxTemplate")

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetFontObject(MooSize.Font("ChatFontSmall"))

  if numbers then
    box:SetNumeric(true)
  end

  box:SetScript("OnTextChanged", onChange)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

  return box
end

-- The game's own boxes give a text of theirs a name that is made from their own one, so they need one.
local boxes = 0

local function Box(parent, template)
  boxes = boxes + 1

  return CreateFrame("CheckButton", "MooRanksBox" .. boxes, parent, template)
end

-- a box for a tick, or a round one for a choice, with its text next to it
local function Tick(parent, x, y, width, round, onClick)
  local tick = Box(parent, round and "UIRadioButtonTemplate" or "UICheckButtonTemplate")

  tick:SetWidth(round and 16 or 20)
  tick:SetHeight(round and 16 or 20)
  tick:SetPoint("TOPLEFT", x, y)
  tick:SetHitRectInsets(0, -width, 0, 0)
  tick.label = MooSize.Text(tick, "GameFontHighlightSmall")
  tick.label:SetPoint("LEFT", tick, "RIGHT", 3, 0)
  tick.label:SetWidth(width)
  tick.label:SetJustifyH("LEFT")
  tick:SetScript("OnClick", onClick)

  return tick
end

-- The list that opens under a picker. options: { text, value }, ...

local function OpenMenu(owner, options, onPick)
  if not menu then
    menu = CreateFrame("Frame", nil, window)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:EnableMouse(true)
    Back(menu, 0.075, 0.057, 0.1, 0.985)
    menu.rows = {}
    menu:SetScript("OnUpdate", function(self, elapsed)
      self.left = (MouseIsOver(self) or MouseIsOver(self.owner)) and 1.5 or self.left - elapsed

      if self.left <= 0 or not self.owner:IsVisible() then
        self:Hide()
      end
    end)
  end

  if menu:IsShown() and menu.owner == owner then
    menu:Hide()
    return
  end

  for index = 1, max(#options, #menu.rows) do
    local row, option = menu.rows[index], options[index]

    if not row then
      row = CreateFrame("Button", nil, menu)
      row:SetHeight(18)
      row:SetPoint("TOPLEFT", 1, -4 - (index - 1) * 18)
      row:SetPoint("TOPRIGHT", -1, -4 - (index - 1) * 18)
      row.text = Label(row, "GameFontHighlightSmall", 8, -3, 170)

      local lit = row:CreateTexture(nil, "HIGHLIGHT")

      lit:SetTexture(0.91, 0.6, 0.27, 0.25)
      lit:SetAllPoints()
      row:SetScript("OnClick", function(self)
        menu:Hide()
        menu.onPick(self.value)
        MR.Changed()
      end)
      menu.rows[index] = row
    end

    if option then
      row.text:SetText(option[1])
      row.value = option[2]
    end

    Show(row, option)
  end

  menu.owner, menu.onPick, menu.left = owner, onPick, 3
  menu:ClearAllPoints()
  menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
  menu:SetWidth(max(owner:GetWidth(), 150))
  menu:SetHeight(#options * 18 + 8)
  menu:Show()
end

local function Picker(parent, x, y, width, options, onPick)
  local picker = CreateFrame("Button", nil, parent)

  picker:SetWidth(width)
  picker:SetHeight(20)
  picker:SetPoint("TOPLEFT", x, y)
  Back(picker, 0, 0, 0, 0.5, 0.45)
  picker.text = Label(picker, "GameFontHighlightSmall", 7, -4, width - 26)

  local arrow = picker:CreateTexture(nil, "ARTWORK")

  arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
  arrow:SetPoint("RIGHT", -4, 0)
  arrow:SetWidth(14)
  arrow:SetHeight(14)

  local lit = picker:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(0.91, 0.6, 0.27, 0.15)
  lit:SetAllPoints()
  picker:SetScript("OnClick", function(self) OpenMenu(self, options(), onPick) end)

  return picker
end

-- A question with two buttons.

-- how big all windows are that have no size of their own: Bull Necessities by Moophisto has a setting for that
local function All()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.WindowSize) == "function" and suite.WindowSize() or 100
end

-- A window that can be dragged anywhere and stays where it was left, even after a logout, and whose size can be changed at its corner. x, y: how far from the middle of the screen it is
-- before that. Places are in the units of the screen.
local function Drag(frame, name, x, y)
  MR.db.places = type(MR.db.places) == "table" and MR.db.places or {}

  local at, size = MR.db.places[name], "big_" .. name

  local function Keep(self)
    local middleX, middleY = self:GetCenter()
    local k = MooSize.K(self)

    -- folded up: where the middle of the whole window would be
    if self.folded then
      middleX, middleY = self:Middle()
    end

    if middleX then
      MR.db.places[name] = { floor(middleX * k + 0.5), floor(middleY * k + 0.5) }
    end
  end

  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    Keep(self)
  end)
  MooSize.Window(frame, { all = All, get = function() return MR.db.places[size] end, set = function(percent) MR.db.places[size] = percent end, after = function(self, done)
    if done then
      Keep(self)
    end
  end })

  local k = MooSize.K(frame)

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local left, low = MooSize.Inside(at[1], at[2])

    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", left / k, low / k)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", x / k, y / k)
  end
end

-- What somebody doesn't want to be asked any more: the key of a question -> true. /mooranks ask brings all of them back.
local function Unasked()
  MR.db.unasked = MR.db.unasked or {}

  return MR.db.unasked
end

-- key: what it's about, for the tick that makes it the last time. look: how the yes looks. no: the words on the other button
local function Ask(key, title, text, yes, run, look, no)
  if menu then
    menu:Hide()
  end

  if key and Unasked()[key] then
    run()
    MR.Changed()
    return
  end

  if not question then
    question = CreateFrame("Frame", "MooRanksQuestion", UIParent)
    question:SetWidth(400)
    question:SetHeight(160)
    question:SetFrameStrata("FULLSCREEN_DIALOG")
    Drag(question, "question", 0, 60)
    Back(question, 0.085, 0.065, 0.115, 0.985)
    tinsert(UISpecialFrames, "MooRanksQuestion")
    question.title = Title(Label(question, "GameFontNormal", 20, -18, 360, "CENTER"))
    question.text = Label(question, "GameFontHighlightSmall", 20, -42, 360)
    question.never = Tick(question, 20, 0, 330, false, function() end)
    question.never.label:SetText("Never ask this again")
    question.never:ClearAllPoints()
    question.never:SetPoint("BOTTOMLEFT", 18, 48)
    Tip(question.never, "Never ask this again", "It's always done from then on, right after your click. /mooranks ask brings all questions back.")
    question.yes = Push(question, "", 0, 0, 170, function()
      question:Hide()

      if question.never:GetChecked() then
        Unasked()[question.key] = true
      end

      question.run()
      MR.Changed()
    end)
    question.no = Push(question, "Cancel", 0, 0, 170, function() question:Hide() end)
    question.yes:ClearAllPoints()
    question.yes:SetPoint("BOTTOMLEFT", 20, 16)
    question.no:ClearAllPoints()
    question.no:SetPoint("BOTTOMRIGHT", -20, 16)
  end

  question.run, question.key = run, key
  question.never:SetChecked(false)
  -- what can't be taken back is asked every time
  Show(question.never, key)
  question.title:SetText(title)
  question.text:SetText(text)
  question.yes:SetText(yes)
  Style(question.yes, look or "gold")
  question.no:SetText(no or "Cancel")
  question:SetHeight(question.text:GetHeight() + (key and 128 or 104))
  question:Show()
end

-- Words

local function Time(seconds)
  if seconds < 50 then
    return format("about %d seconds", max(5, floor(seconds / 5 + 0.5) * 5))
  elseif seconds < 90 then
    return "about a minute"
  end

  return format("about %d minutes", floor(seconds / 60 + 0.5))
end

local function Away(member)
  if member.online then
    return GREEN .. "online|r"
  elseif member.away < 1 then
    return "today"
  elseif member.away < 60 then
    return MR.Plural(floor(member.away), "day")
  elseif member.away < 730 then
    return MR.Plural(floor(member.away / 30), "month")
  end

  return MR.Plural(floor(member.away / 365), "year")
end

local function List(names)
  if #names < 2 then
    return names[1] or ""
  end

  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

-- The ranks

-- a rank that nobody is in, and that isn't the one above the new rank
local function EmptyRanks(below)
  local list = {}

  for index = 2, MR.RankCount() do
    if index ~= below and MR.CountIn(index) == 0 then
      list[#list + 1] = index
    end
  end

  return list
end

local function OpenForm(what)
  form = what

  if form and form.kind == "new" then
    form.empty = MR.RankCount() >= MR.MOST and EmptyRanks(form.below)[1] or nil
    ranks.form.name:SetText("")
    ranks.form.name:SetFocus()
  elseif form then
    -- two of the same after a crash: the members of the second one belong into the one above it, see Hint
    form.up = form.rank == MR.RankCount() or form.rank - 1 == MR.Twins()
  end

  MR.Changed()
end

-- the ranks whose rights the new one can start with: { number, what it is }
local function Models()
  local list = {}
  local below, count = form.below, MR.RankCount()

  if below < count and below + 1 ~= form.empty then
    list[#list + 1] = { below + 1, "the rank below it" }
  end

  if below > 1 then
    list[#list + 1] = { below, "the rank above it" }
  end

  if form.empty then
    list[#list + 1] = { form.empty, "as they are now" }
  end

  return list
end

local function CleanName()
  return strtrim((ranks.form.name:GetText():gsub("[|\n]", "")))
end

-- the work that the form describes, or nil and what's missing
local function Planned()
  if form.kind == "remove" then
    return MR.PlanRemove(form.rank, form.up)
  end

  local name = CleanName()

  if MR.RankCount() >= MR.MOST and not form.empty then
    return nil, format("Your guild has %d ranks, the game doesn't allow more. Remove one first, or empty one: then the new rank can take "
      .. "its place.", MR.MOST)
  end

  -- twice the same name, and later nobody can tell them apart. One that only goes to another place keeps its own.
  for index = 1, name ~= "" and MR.RankCount() or 0 do
    if index ~= form.empty and MR.RankName(index):lower() == name:lower() then
      return nil, "There's a rank with this name already."
    end
  end

  return MR.PlanNew(form.below, name, form.like, form.empty), name == "" and "Give it a name first." or nil
end

-- an empty rank whose place the new one takes, so that it's gone. Not when it's only that one that goes somewhere else.
local function Replaced()
  return form.kind == "new" and form.empty and CleanName():lower() ~= MR.RankName(form.empty):lower() and MR.RankName(form.empty) or nil
end

-- what will happen, in words, how many members have to be moved, and how long that takes
local function Describe(work)
  local moving, up = {}, nil

  for _, step in ipairs(work.steps) do
    if step[1] == "write" and type(step[3]) == "number" then
      moving[#moving + 1] = step[3]
      up = step[2] < step[3]
    end
  end

  table.sort(moving)

  local who = {}

  for index, rank in ipairs(moving) do
    who[index] = MR.RankName(rank)
  end

  local moves = MR.Moves(work)
  local lines = {}

  if #moving > 0 then
    lines[1] = format("%s %s one place %s, with name, rights and members. %s", #moving > 3
      and format("The %d ranks from %s to %s", #moving, who[1], who[#who]) or List(who), #moving == 1 and "goes" or "go", up and "up"
      or "down", work.kind == "remove" and "Everybody else keeps their rank." or "So nobody gets another rank.")
  end

  if moves > 0 then
    lines[#lines + 1] = format("Everybody online sees a line in chat for each one, like \"has %s Bob to Member\".", up == false and "demoted" or "promoted")
  end

  return table.concat(lines, "\n\n"), moves, moves > 0 and Time(MR.Seconds(work, moves)) or nil
end

local function Message(work)
  if work.kind == "new" then
    return format("MooRanks: I'm adding the rank %s. You may see lines that say you were promoted or demoted, but everybody keeps their "
      .. "rank and their rights.", work.new.name)
  end

  return format("MooRanks: I'm removing the rank %s, its members go to %s. You may see lines that say you were promoted or demoted, but "
    .. "everybody else keeps their rank and their rights.", work.name, work.other)
end

local function StartForm()
  local work, problem = Planned()

  if not work or problem or not IsGuildLeader() then
    return
  end

  local _, moves = Describe(work)

  form = nil
  ranks.form.name:ClearFocus()
  MR.Start(work, tell and moves > 0 and Message(work) or nil)
end

-- puts the parts of the panel under each other, those that show
local function Flow(parts)
  local y = -12

  for _, part in ipairs(parts) do
    if part[1]:IsShown() then
      part[1]:ClearAllPoints()
      part[1]:SetPoint("TOPLEFT", part[3] or 12, y)
      y = y - part[1]:GetHeight() - part[2]
    end
  end
end

-- what the panel says while there is nothing to fill in
local function Hint(job, running)
  if not IsGuildLeader() then
    return "Only for the guild leader", "Only the leader of the guild can add and remove ranks, the game doesn't let anybody else do that."
      .. "\n\nIf your rank may promote or demote, you can do that for many members at once on the Members page."
  elseif running then
    return "MooRanks is working", "You can close this window and play on, it keeps going. /mr shows how far it is.\n\nPlease don't "
      .. "promote, demote or change any ranks yourself until it's done." .. (job.kind ~= "move" and "\n\nTwo ranks have the same name "
      .. "for a while. That's how it should be: one is being emptied into the other." or "")
  elseif job then
    return "It isn't done yet", "Continue goes on where it stopped." .. (job.kind == "new" and "\n\nPut it back takes back what was done "
      .. "so far, and the new rank is gone again." or "") .. (job.kind ~= "move" and "\n\nNobody has lost anything meanwhile. If two "
      .. "ranks have the same name now, they also have the same rights." or "")
  end

  local twin = MR.RankCount() > MR.FEWEST and MR.Twins()

  if twin then
    return "Was something interrupted?", format("Rank %d and %d are both called %s and have the same rights. That's what is left when the "
      .. "game crashes in the middle of a change.\n\nTo repair it, press Remove next to rank %d and let its members go to the one above. "
      .. "Then everything is in order, and you can start again.\n\nIf you want two ranks like that, never mind.", twin, twin + 1,
      MR.RankName(twin), twin + 1)
  end

  return "New ranks", "Press \"New rank below\" next to a rank. MooRanks puts the new one right there. The ranks below make room, and "
    .. "everybody keeps the name and the rights of their rank.\n\nThe game itself can only add ranks at the end of the list."
end

local function RefreshForm(busy)
  local f = ranks.form
  local job, running = MR.Job()
  local isNew = form and form.kind == "new"
  local on = form and not busy and IsGuildLeader()

  Show(f.count, on)
  Show(f.gone, on)
  Show(f.nameLabel, on and isNew)
  Show(f.name, on and isNew)
  Show(f.choose, on)
  Show(f.tell, on)
  Show(f.start, on)
  Show(f.cancel, on)
  Show(f.placeLabel, on and isNew and (form.empty or #EmptyRanks(form.below) > 0))
  Show(f.place, on and isNew and (form.empty or #EmptyRanks(form.below) > 0))

  for _, choice in ipairs(f.choices) do
    choice:Hide()
  end

  -- as long as the strip isn't there, the panel can have its place
  f:SetHeight(job and DEEP or DEEP + STRIP)

  if not on then
    local title, text = Hint(job, running)

    f.title:SetText(title)
    f.text:SetText(text)
    Flow({ { f.title, 10 }, { f.text, 8 } })
    return
  end

  local choices = {}

  if isNew then
    local models = Models()
    local known

    for index, model in ipairs(models) do
      choices[index] = { MR.RankName(model[1]) .. GREY .. ", " .. model[2] .. "|r", model[1] }
      known = known or model[1] == form.like
    end

    if not known then
      form.like = models[1] and models[1][1]
    end

    f.title:SetText("New rank below " .. MR.RankName(form.below))
    f.choose:SetText("Starts with the same rights as")
    f.place.text:SetText(form.empty and "Use " .. MR.RankName(form.empty) or "Add a rank")
    f.start:SetText(Replaced() and "Replace " .. Replaced() or form.empty and "Move it there" or "Add this rank")
  elseif MR.CountIn(form.rank) == 0 then
    form.up = form.rank == MR.RankCount()
    f.title:SetText("Remove " .. MR.RankName(form.rank))
    f.choose:SetText("Nobody is in it.")
    f.start:SetText("Remove this rank")
  else
    if form.rank < MR.RankCount() then
      choices[1] = { MR.RankName(form.rank + 1) .. GREY .. ", the one below|r", false }
    end

    if form.rank > 2 then
      choices[#choices + 1] = { MR.RankName(form.rank - 1) .. GREY .. ", the one above|r", true }
    end

    f.title:SetText("Remove " .. MR.RankName(form.rank))
    f.choose:SetText(format("Its %s go to", MR.Plural(MR.CountIn(form.rank), "member")))
    f.start:SetText("Remove this rank")
  end

  local parts = { { f.title, 10 }, { f.nameLabel, 3 }, { f.name, 10, 18 }, { f.placeLabel, 3 }, { f.place, 10 }, { f.choose, 5 } }

  for index, choice in ipairs(choices) do
    local button = f.choices[index]

    button.value = choice[2]
    button.label:SetText(choice[1])
    button:SetChecked(choice[2] == (isNew and form.like or not isNew and form.up))
    button:Show()
    parts[#parts + 1] = { button, index == #choices and 10 or 3 }
  end

  local work, problem = Planned()
  local words, moves, time = "", 0, nil

  if work then
    words, moves, time = Describe(work)
  end

  -- the number that matters stands on its own, and what can't be undone is orange
  f.count:SetText(not work and "" or moves == 0 and "Nobody has to be moved" or format("%s%s, %s|r", moves > MANY and ORANGE or "|cffffffff", MR.Plural(moves, "member"), time))
  f.gone:SetText(not work and "" or Replaced() and format("%s%s is gone then with its rights, the new rank takes its place.|r", ORANGE, Replaced())
    or form.kind == "remove" and format("%s%s and its rights are gone for good then.|r", ORANGE, MR.RankName(form.rank)) or "")
  Show(f.count, work)
  Show(f.gone, f.gone:GetText() ~= "")
  f.text:SetText(words .. (problem and (words ~= "" and "\n\n" or "") .. ORANGE .. problem .. "|r" or ""))
  f.tell:SetChecked(tell)
  Style(f.start, isNew and "gold" or "red")
  Enable(f.start, work and not problem)
  parts[#parts + 1] = { f.count, 5 }
  parts[#parts + 1] = { f.gone, 5 }
  parts[#parts + 1] = { f.text, 8 }
  Flow(parts)
end

local function RefreshRanks(busy)
  local count, leader = MR.RankCount(), IsGuildLeader()
  local job, running, note = MR.Job()
  -- two ranks have the same name meanwhile: which one empties?
  local from, to = nil, nil

  if job and running and note then
    from, to = note:match("from place (%d+) to (%d+)")
    from, to = tonumber(from), tonumber(to)
  end

  for index, row in ipairs(ranks.rows) do
    if index <= count then
      local members = MR.CountIn(index)

      row.number:SetText(index)
      row.name:SetText(MR.RankName(index))
      row.members:SetText(members)
      row.word:SetText(index == from and format("%smoving %s|r", ORANGE, to > from and "down" or "up") or GREY .. (members == 1 and "member" or "members") .. "|r")
      Show(row.add, leader)
      Show(row.remove, leader and index > 1)
      Enable(row.add, not busy)
      Enable(row.remove, not busy and count > MR.FEWEST)
      Show(row.lit, form and (form.below == index or form.rank == index) or index == from)
      row:Show()
    else
      row:Hide()
    end
  end

  ranks.hint:SetText(leader and count <= MR.FEWEST and "The game doesn't allow fewer than 5 ranks, so none can be removed right now." or "")
  ranks.hint:ClearAllPoints()
  ranks.hint:SetPoint("TOPLEFT", 50, -count * 30 - 6)
  RefreshForm(busy)
end

local function BuildRanks()
  ranks = CreateFrame("Frame", nil, window)
  ranks:SetPoint("TOPLEFT", 0, TOP)
  ranks:SetWidth(WIDTH)
  ranks:SetHeight(DEEP)
  ranks.rows = {}

  for index = 1, MR.MOST do
    local row = CreateFrame("Frame", nil, ranks)

    row:SetWidth(WIDTH - FORM - 58)
    row:SetHeight(28)
    row:SetPoint("TOPLEFT", 22, -(index - 1) * 30)
    row.lit = row:CreateTexture(nil, "BACKGROUND")
    row.lit:SetTexture(0.91, 0.6, 0.27, 0.18)
    row.lit:SetAllPoints()
    row.number = Label(row, "GameFontDisableSmall", 4, -8, 16, "RIGHT")
    row.name = Title(Label(row, "GameFontNormal", 28, -7, 120))
    row.name:SetHeight(14)
    row.members = Label(row, "GameFontHighlightSmall", 148, -8, 28, "RIGHT")
    row.word = Label(row, "GameFontHighlightSmall", 180, -8, 64)
    row.add = Push(row, "New rank below", 244, -3, 110, function() OpenForm({ kind = "new", below = index }) end)
    row.remove = Push(row, "Remove", 358, -3, 68, function() OpenForm({ kind = "remove", rank = index }) end)
    ranks.rows[index] = row
  end

  ranks.hint = Label(ranks, "GameFontDisableSmall", 50, 0, 400)

  local f = CreateFrame("Frame", nil, ranks)

  f:SetPoint("TOPRIGHT", -22, 0)
  f:SetWidth(FORM)
  f:SetHeight(DEEP)
  Back(f, 0, 0, 0, 0.35, 0.35)
  f.title = Title(Label(f, "GameFontNormal", 12, -12, FORM - 24))
  f.count = Label(f, "GameFontNormal", 12, 0, FORM - 24)
  f.gone = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  f.nameLabel = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  f.nameLabel:SetText("Name")
  f.name = Input("MooRanksName", f, 18, 0, FORM - 34, MR.LETTERS, false, function() MR.Changed() end)
  f.placeLabel = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  f.placeLabel:SetText("Where it comes from")
  f.place = Picker(f, 12, 0, FORM - 24, function()
    local options = {}

    if MR.RankCount() < MR.MOST then
      options[1] = { "Add a rank" }
    end

    for _, rank in ipairs(EmptyRanks(form.below)) do
      options[#options + 1] = { "Use " .. MR.RankName(rank) .. ", nobody is in it", rank }
    end

    return options
  end, function(rank)
    form.empty, form.like = rank, rank

    -- somebody who has added the rank in the game's own window already wants to keep its name
    if rank and CleanName() == "" then
      f.name:SetText(MR.RankName(rank))
    end
  end)
  Tip(f.place, "Where it comes from", "MooRanks can add a rank, or take one that nobody is in. That one is then gone from its old place. "
    .. "Good if you have already added a rank at the end of the list and it only has to go to the right place.")
  f.choose = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  f.choices = {}

  for index = 1, 3 do
    f.choices[index] = Tick(f, 12, 0, FORM - 46, true, function(self)
      if form.kind == "new" then
        form.like = self.value
      else
        form.up = self.value
      end

      MR.Changed()
    end)
  end

  f.text = Label(f, "GameFontHighlightSmall", 12, 0, FORM - 24)
  f.tell = Tick(f, 12, 0, FORM - 50, false, function(self)
    tell = self:GetChecked() and true or false
    MR.Changed()
  end)
  f.tell.label:SetText("Tell the guild first")
  -- always in the same place above the buttons, so that nothing lies on it
  f.tell:ClearAllPoints()
  f.tell:SetPoint("BOTTOMLEFT", 12, 40)
  f.tell:SetScript("OnEnter", function(self)
    local work = form and Planned()

    if work then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Goes to guild chat")
      GameTooltip:AddLine(Message(work), 1, 1, 1, 1)
      GameTooltip:Show()
    end
  end)
  f.tell:SetScript("OnLeave", function() GameTooltip:Hide() end)
  f.start = Push(f, "", 0, 0, 120, StartForm)
  f.start:ClearAllPoints()
  f.start:SetPoint("BOTTOMLEFT", 12, 12)
  f.cancel = Push(f, "Cancel", 0, 0, 78, function()
    ranks.form.name:ClearFocus()
    OpenForm(nil)
  end)
  f.cancel:ClearAllPoints()
  f.cancel:SetPoint("BOTTOMRIGHT", -12, 12)
  ranks.form = f
end

-- The members

-- may you bring them there? The server has the last word.
local function CanGo(member, goal)
  local mine = MR.MyRank()

  if not mine or member.name == UnitName("player") or member.rank <= mine or goal <= mine or goal > MR.RankCount() or goal == member.rank
    or member.rank == 1 then
    return false
  end

  return (goal < member.rank and CanGuildPromote() or goal > member.rank and CanGuildDemote()) and true or false
end

local SORT = {
  name = function(a, b) return a.name < b.name end,
  level = function(a, b) return a.level > b.level end,
  rank = function(a, b) return a.rank < b.rank end,
  away = function(a, b) return a.away > b.away end,
}

local function Fits(member)
  if filter.rank and member.rank ~= filter.rank or member.level < filter.low or filter.high > 0 and member.level > filter.high
    or member.away < filter.away then
    return false
  end

  return filter.words == "" or (member.name .. "\n" .. member.note .. "\n" .. member.officerNote):lower():find(filter.words, 1, true) ~= nil
end

local function Pick()
  shown = {}

  for _, member in ipairs(MR.Members()) do
    if Fits(member) then
      shown[#shown + 1] = member
    end
  end

  local before = SORT[sorting]

  table.sort(shown, function(a, b)
    if before(a, b) then
      return not backwards
    elseif before(b, a) then
      return backwards
    end

    return a.name < b.name
  end)
end

local function Ticked()
  local list = {}

  for _, member in ipairs(MR.Members()) do
    if ticked[member.name] then
      list[#list + 1] = member
    end
  end

  return list
end

-- how many of those with a tick aren't in the list that shows right now
local function Hidden(list)
  local there, hidden = {}, 0

  for _, member in ipairs(shown) do
    there[member.name] = true
  end

  for _, member in ipairs(list) do
    hidden = hidden + (there[member.name or member[1]] and 0 or 1)
  end

  return hidden
end

-- goal: a rank, or how many ranks up (-1) or down (1)
local function MoveTicked(goal, relative)
  local list, cant = {}, 0
  local steps = 0
  local all = Ticked()

  -- the highest ranks first, because with those it matters most
  table.sort(all, function(a, b)
    if a.rank ~= b.rank then
      return a.rank < b.rank
    end

    return a.name < b.name
  end)

  for _, member in ipairs(all) do
    local there = relative and member.rank + goal or goal

    if CanGo(member, there) then
      list[#list + 1] = { member.name, there, member.rank }
      steps = steps + math.abs(there - member.rank)
    elseif there ~= member.rank then
      cant = cant + 1
    end
  end

  if #list == 0 then
    MR.Say(cant > 0 and "none of them can go there. The game only lets you move members below your own rank, and not above the one right "
      .. "below yours." or "they are all in that rank already.")
    return
  end

  local who = MR.Plural(#list, "member")
  local title = relative and format("%s %s by one rank?", goal < 0 and "Promote" or "Demote", who)
    or format("Move %s to %s?", who, MR.RankName(goal))
  local done = relative and (goal < 0 and "Promoted by one rank" or "Demoted by one rank") or "Moved to " .. MR.RankName(goal)
  local names, kinds, count = {}, {}, {}

  for index = 1, min(#list, 8) do
    names[index] = list[index][1]
  end

  -- what they are now and what they become: "30 Veteran become Officer"
  for _, one in ipairs(list) do
    count[one[3]] = (count[one[3]] or 0) + 1
  end

  for rank = 1, MR.RankCount() do
    if count[rank] then
      kinds[#kinds + 1] = format("%s%d %s|r %s |cffffffff%s|r", GOLD, count[rank], MR.RankName(rank), count[rank] == 1 and "becomes" or "become", MR.RankName(relative and rank + goal or goal))
    end
  end

  local hidden = Hidden(list)

  Ask("move", title, format("%s\n\n%s%s\n\nThat takes %s. Everybody online sees a line in chat for each step. You can put it back until you close the window.%s%s", table.concat(kinds, "\n"),
    table.concat(names, ", "), #list > 8 and format(" and %d more", #list - 8) or "", Time(steps * 0.6), hidden > 0 and format("\n\n%s%d of them %s in the list that you see right now.|r",
    ORANGE, hidden, hidden == 1 and "isn't" or "aren't") or "", cant > 0 and format("\n\n%sLeft out: %d that you can't bring there.|r", ORANGE, cant) or ""),
    relative and (goal < 0 and "Promote" or "Demote") or "Move", function()
      ticked = {}
      MR.StartMoves(list, done)
    end)
end

-- Everybody with a tick leaves the guild. It says who that is and how long each of them has been away, longest first, and it asks every time.
local LATELY = 30                       -- days: somebody who was online since then gets a line of his own in the question

local function KickTicked()
  local list, names, lately, online = {}, {}, 0, 0
  local all = Ticked()
  local mine = MR.MyRank() or MR.MOST

  table.sort(all, function(a, b)
    if a.away ~= b.away then
      return a.away > b.away
    end

    return a.name < b.name
  end)

  for _, member in ipairs(all) do
    if member.online then
      online = online + 1
    elseif member.rank > mine and member.name ~= UnitName("player") then
      list[#list + 1] = { member.name }
      lately = lately + (member.away < LATELY and 1 or 0)

      if #names < 12 then
        names[#names + 1] = format("%s %s(%s)|r", member.name, GREY, Away(member))
      end
    end
  end

  if #list == 0 then
    MR.Say(online > 0 and "all of them are online right now, so nobody was removed. The game's own window does that one by one." or "none of them can be removed. The game only lets you remove members below your own rank.")
    return
  end

  local hidden = Hidden(list)

  Ask(nil, format("Remove %s from the guild?", MR.Plural(#list, "member")), format("%s%s\n\nThey're out of the guild then. That can't be put back: whoever shall come back has to be invited again.%s%s%s",
    table.concat(names, ", "), #list > #names and format(" and %d more", #list - #names) or "",
    lately > 0 and format("\n\n%s%d of them %s online in the last %d days.|r", ORANGE, lately, lately == 1 and "was" or "were", LATELY) or "",
    hidden > 0 and format("\n\n%s%d of them %s in the list that you see right now.|r", ORANGE, hidden, hidden == 1 and "isn't" or "aren't") or "",
    online > 0 and format("\n\n%sLeft out: %d who %s online right now.|r", ORANGE, online, online == 1 and "is" or "are") or ""),
    "Remove them", function()
      ticked = {}
      MR.StartKicks(list)
    end, "red")
end

-- why these buttons are off, or nil
local function Barred(what)
  local may = what == "up" and CanGuildPromote() or what == "down" and CanGuildDemote() or what == "go" and (CanGuildPromote() or CanGuildDemote()) or what == "out" and CanGuildRemove()

  if not may then
    return format("Your rank may not %s anybody.", what == "up" and "promote" or what == "down" and "demote" or what == "out" and "remove" or "promote or demote")
  elseif MR.Job() then
    return "Something else isn't done yet, see below."
  end

  return #Ticked() == 0 and "Tick somebody first. Only ranks below yours have a box." or nil
end

local function FillMember(row, member)
  row.member = member

  if not member then
    row:Hide()
    return
  end

  local color = RAID_CLASS_COLORS[member.class or ""]
  local free = member.name ~= UnitName("player") and member.rank > (MR.MyRank() or MR.MOST)

  row.tick:SetChecked(ticked[member.name] and true or false)
  Show(row.tick, free)
  row.name:SetText(member.name)
  row.name:SetTextColor(color and color.r or 0.8, color and color.g or 0.8, color and color.b or 0.8)
  row.level:SetText(member.level > 0 and member.level or "")
  row.rank:SetText(MR.RankName(member.rank))
  row.away:SetText(Away(member))
  row.note:SetText(member.note ~= "" and member.note or member.officerNote)
  row:Show()
end

local function RefreshPeople(busy)
  if not picked then
    picked = true
    Pick()
  end

  local last = max(1, #shown - ROWS + 1)

  first = max(1, min(first, last))

  for index, row in ipairs(people.rows) do
    FillMember(row, shown[first + index - 1])
  end

  people.setting = true
  people.slider:SetMinMaxValues(1, last)
  people.slider:SetValue(first)
  people.setting = false
  Show(people.slider, last > 1)

  local all = Ticked()
  local count, hidden = #all, Hidden(all)

  people.rank.text:SetText(filter.rank and MR.RankName(filter.rank) or "Every rank")
  people.count:SetText(hidden > 0 and format("%s%d ticked, %d of them hidden by the filter|r", ORANGE, count, hidden)
    or format("%s%d ticked|r, %d shown, %d in the guild", count > 0 and GOLD or "|cffffffff", count, #shown, #MR.Members()))

  for name, head in pairs(people.heads) do
    local on = name == sorting

    head.text:SetTextColor(1, on and 1 or 0.83, on and 1 or 0.45)
    Show(head.arrow, on)
    head.arrow:SetTexCoord(0, 0.5625, backwards and 0 or 1, backwards and 1 or 0)
  end

  -- a normal member can only look
  Show(people.barred, GetGuildInfo("player") and not CanGuildPromote() and not CanGuildDemote() and not CanGuildRemove())
  Enable(people.up, count > 0 and not busy and CanGuildPromote())
  Enable(people.down, count > 0 and not busy and CanGuildDemote())
  Enable(people.go, count > 0 and not busy and (CanGuildPromote() or CanGuildDemote()))
  Enable(people.out, count > 0 and not busy and CanGuildRemove())
  Show(people.none, #shown == 0)

  for _, button in ipairs({ people.up, people.down, people.go, people.out, people.all, people.clear }) do
    Show(button, not people.barred:IsShown())
  end
end

local function Number(box)
  return tonumber(box:GetText()) or 0
end

local function BuildPeople()
  people = CreateFrame("Frame", nil, window)
  people:SetPoint("TOPLEFT", 0, TOP)
  people:SetWidth(WIDTH)
  people:SetHeight(DEEP)
  people.rows, people.heads = {}, {}

  local function Changed()
    filter.low, filter.high, filter.away = Number(people.low), Number(people.high), Number(people.away)
    filter.words = strtrim(people.words:GetText()):lower()
    first = 1
    MR.Changed()
  end

  people.rank = Picker(people, 22, 0, 140, function()
    local options = { { "Every rank" } }

    for index = 1, MR.RankCount() do
      options[#options + 1] = { format("%s (%d)", MR.RankName(index), MR.CountIn(index)), index }
    end

    return options
  end, function(rank)
    filter.rank, first = rank, 1
  end)
  Label(people, "GameFontHighlightSmall", 176, -4, 34):SetText("Level")
  people.low = Input("MooRanksLow", people, 214, 0, 26, 2, true, Changed)
  Label(people, "GameFontHighlightSmall", 244, -4, 14):SetText("to")
  people.high = Input("MooRanksHigh", people, 264, 0, 26, 2, true, Changed)
  Label(people, "GameFontHighlightSmall", 304, -4, 62):SetText("Offline for")
  people.away = Input("MooRanksAway", people, 370, 0, 34, 4, true, Changed)
  Label(people, "GameFontHighlightSmall", 408, -4, 78):SetText("days or more")
  Label(people, "GameFontHighlightSmall", 500, -4, 72, "RIGHT"):SetText("Name or note")
  people.words = Input("MooRanksWords", people, 584, 0, 106, 40, false, Changed)

  for _, head in ipairs({ { "Name", 46, 110, "name" }, { "Level", 160, 44, "level" }, { "Rank", 208, 130, "rank" },
    { "Last online", 342, 90, "away" }, { "Note", 436, 230 } }) do
    local button = CreateFrame("Button", nil, people)

    button:SetWidth(head[3])
    button:SetHeight(16)
    button:SetPoint("TOPLEFT", head[2], -28)
    button.text = Title(Label(button, "GameFontNormalSmall", 0, -2, 0))
    button.text:SetText(head[1])

    if not head[4] then
      button.text:SetTextColor(0.6, 0.56, 0.52)
    else
      -- the auction house's little arrow behind the one that the list is sorted by
      button.arrow = button:CreateTexture(nil, "ARTWORK")
      button.arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
      button.arrow:SetPoint("LEFT", button.text, "RIGHT", 3, -1)
      button.arrow:SetWidth(9)
      button.arrow:SetHeight(8)
      people.heads[head[4]] = button
      button:SetScript("OnClick", function()
        backwards = sorting == head[4] and not backwards
        sorting, first = head[4], 1
        MR.Changed()
      end)
      Tip(button, "Sort by this", "Click again for the other way round.")
    end
  end

  for index = 1, ROWS do
    local row = CreateFrame("Button", nil, people)

    row:SetWidth(WIDTH - 60)
    row:SetHeight(LINE)
    row:SetPoint("TOPLEFT", 22, -46 - (index - 1) * LINE)

    if index % 2 == 1 then
      local stripe = row:CreateTexture(nil, "BACKGROUND")

      stripe:SetTexture(1, 1, 1, 0.04)
      stripe:SetAllPoints()
    end

    local lit = row:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.27, 0.18)
    lit:SetAllPoints()
    row.tick = Box(row, "UICheckButtonTemplate")
    row.tick:SetWidth(18)
    row.tick:SetHeight(18)
    row.tick:SetPoint("LEFT", 2, 0)
    row.tick:EnableMouse(false)
    row.name = Label(row, "GameFontHighlightSmall", 24, -3, 110)
    row.level = Label(row, "GameFontHighlightSmall", 138, -3, 22, "RIGHT")
    row.rank = Label(row, "GameFontHighlightSmall", 186, -3, 130)
    row.away = Label(row, "GameFontHighlightSmall", 320, -3, 90)

    for _, text in ipairs({ row.name, row.rank }) do
      text:SetHeight(12)
    end

    row.note = Label(row, "GameFontDisableSmall", 414, -3, 238)
    row.note:SetHeight(12)
    row:SetScript("OnClick", function(self)
      if self.member and self.tick:IsShown() then
        ticked[self.member.name] = not ticked[self.member.name] or nil
        MR.Changed()
      end
    end)
    people.rows[index] = row
  end

  people.none = Label(people, "GameFontDisableSmall", 22, -120, WIDTH - 60, "CENTER")
  people.none:SetText("Nobody fits these filters.")

  local slider = CreateFrame("Slider", nil, people)

  slider:SetOrientation("VERTICAL")
  slider:SetPoint("TOPRIGHT", -20, -46)
  slider:SetWidth(12)
  slider:SetHeight(ROWS * LINE)
  slider:SetMinMaxValues(1, 1)
  slider:SetValueStep(1)
  slider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
  slider:GetThumbTexture():SetTexCoord(0.2, 0.8, 0.125, 0.875)
  slider:GetThumbTexture():SetWidth(18)
  slider:GetThumbTexture():SetHeight(24)
  Back(slider, 0, 0, 0, 0.5, 0.35)
  slider:SetScript("OnValueChanged", function(_, value)
    if not people.setting then
      first, stale = floor(value + 0.5), true
    end
  end)
  people.slider = slider
  people:EnableMouseWheel(true)
  people:SetScript("OnMouseWheel", function(_, turn)
    first, stale = first - turn * 3, true
  end)

  local y = -50 - ROWS * LINE

  people.count = Label(people, "GameFontHighlightSmall", 24, y - 5, 300)
  people.all = Push(people, "Tick all shown", 434, y, 120, function()
    for _, member in ipairs(shown) do
      if member.name ~= UnitName("player") and member.rank > (MR.MyRank() or MR.MOST) then
        ticked[member.name] = true
      end
    end

    MR.Changed()
  end)
  people.clear = Push(people, "Untick all", 558, y, 120, function()
    ticked = {}
    MR.Changed()
  end)
  people.barred = Label(people, "GameFontHighlightSmall", 24, y - 33, 500)
  people.barred:SetText(ORANGE .. "Your rank may not promote, demote or remove anybody, so here you can only look.|r")
  people.up = Push(people, "Promote by one rank", 22, y - 28, 160, function() MoveTicked(-1, true) end)
  people.down = Push(people, "Demote by one rank", 186, y - 28, 160, function() MoveTicked(1, true) end)
  people.go = Push(people, "Move to a rank...", 350, y - 28, 160, function(self)
    local options, mine = {}, MR.MyRank() or MR.MOST

    for index = mine + 1, MR.RankCount() do
      options[#options + 1] = { MR.RankName(index), index }
    end

    OpenMenu(self, options, function(rank) MoveTicked(rank) end)
  end)
  people.out = Push(people, "Remove from guild", 514, y - 28, 164, KickTicked, "red")
  Tip(people.up, "Promote by one rank", function() return Barred("up") or "Everybody who has a tick. It asks before it begins." end)
  Tip(people.down, "Demote by one rank", function() return Barred("down") or "Everybody who has a tick. It asks before it begins." end)
  Tip(people.go, "Move to a rank...", function() return Barred("go") or "Everybody who has a tick, wherever they are now. It asks before it begins." end)
  Tip(people.out, "Remove from guild", function()
    return Barred("out") or "Everybody who has a tick, for good. It says who that is and asks every time. For those who haven't been here for long: type a number at \"Offline for\", and tick who shall go."
  end)
end

-- How far it is

local function RefreshStrip(job, running, note)
  local last = MR.Last()

  Show(strip, job or last)
  Show(strip.fine, last)

  -- done, and it can still be put back
  if last then
    strip.title:SetText(format("%s: %s", last.text, MR.Plural(last.count, "member")))
    strip.note:SetText(GREEN .. "Done.|r " .. GREY .. "You can put it back until you close this window.|r")
    strip.bar:SetMinMaxValues(0, 1)
    strip.bar:SetValue(1)
    Show(strip.back, MR.CanGoBack())
    Show(strip.stop, false)
    Show(strip.go, false)
    Show(strip.leave, false)

    return
  elseif not job then
    return
  end

  local what = job.kind == "new" and "Adding " .. job.new.name or job.kind == "remove" and "Removing " .. job.name
    or job.kind == "back" and "Putting the ranks back" or job.kind == "kick" and "Removing members" or "Moving members"
  local all = max(job.total, job.moved, 1)

  strip.title:SetText(what .. (job.total > 0 and format(": %d of %d %s", job.moved, max(job.total, job.moved), job.kind == "kick" and "removed" or "moved") or "")
    .. (running and job.moved < job.total and GREY .. ", " .. Time(MR.SecondsLeft()) .. " left|r" or ""))
  strip.note:SetText(running and GREY .. note .. "|r" or ORANGE .. (job.paused or "") .. "|r")
  strip.bar:SetMinMaxValues(0, all)
  strip.bar:SetValue(job.total > 0 and job.moved or running and 0 or 1)
  Show(strip.stop, running)
  Show(strip.go, not running)
  Show(strip.back, not running and MR.CanGoBack())
  Show(strip.leave, not running)
end

local function BuildStrip()
  strip = CreateFrame("Frame", nil, window)
  strip:SetPoint("BOTTOMLEFT", 22, 30)
  strip:SetWidth(WIDTH - 44)
  strip:SetHeight(56)
  Back(strip, 0, 0, 0, 0.35, 0.35)
  strip.title = Title(Label(strip, "GameFontNormalSmall", 10, -7, 380))
  strip.bar = CreateFrame("StatusBar", nil, strip)
  strip.bar:SetPoint("TOPLEFT", 10, -23)
  strip.bar:SetWidth(380)
  strip.bar:SetHeight(9)
  strip.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  strip.bar:SetStatusBarColor(0.95, 0.55, 0.15)
  Back(strip.bar, 0, 0, 0, 0.6, 0.35)
  strip.note = Label(strip, "GameFontHighlightSmall", 10, -37, 380)
  strip.note:SetHeight(12)
  strip.stop = Push(strip, "Stop", 556, -17, 106, MR.Stop)
  strip.go = Push(strip, "Continue", 400, -17, 82, MR.Continue, "gold")
  strip.back = Push(strip, "Put it back", 486, -17, 82, function()
    local job = MR.Job()

    if job and job.kind ~= "move" then
      return Ask("back", "Put everything back?", "The ranks and the members go back to where they were before, the same way they came. The new rank is gone "
        .. "then.", "Put it back", MR.GoBack)
    end

    Ask("back", "Put them back?", format("%s back to the rank that they had before. Whoever was promoted or demoted by somebody else meanwhile stays there.",
      MR.BackCount() == 1 and "One member goes" or MR.BackCount() .. " members go"), "Put them back", MR.GoBack)
  end)
  strip.leave = Push(strip, "Leave it as is", 572, -17, 90, function()
    local job = MR.Job()

    Ask("leave", "Leave it the way it is?", job.kind == "move" and "Who has been moved stays there, and the rest stays where they are."
      or job.kind == "kick" and "Who has been removed is out, and the rest stays in the guild."
      or "MooRanks forgets what was left to do. Two ranks have the same name then, and you would have to tidy up by hand in Guild Control.",
      "Leave it", MR.Forget, "red", "Go back")
  end, "red")
  strip.fine = Push(strip, "That's right", 572, -17, 90, MR.ForgetLast)
  Tip(strip.go, "Continue", "Goes on where it stopped.")
  Tip(strip.back, "Put it back", "Takes back what was done.")
  Tip(strip.fine, "That's right", "Closes this line. Then it can't be put back any more.")
  Tip(strip.leave, "Leave it as is", "Doesn't change anything any more.")
end

-- The window itself

local function Choose(page)
  window.page = page
  Show(ranks, page == "ranks")
  Show(people, page == "people")

  for name, tab in pairs(window.tabs) do
    Style(tab, name == page and "open" or "tab")
    Show(tab.lit, name == page)
  end

  MR.Changed()
end

local function Refresh()
  local job, running, note = MR.Job()
  local guild = GetGuildInfo("player")
  local rank = MR.MyRank()

  if not guild or not rank then
    window.guild:SetText("You're not in a guild.")
  elseif IsGuildLeader() then
    window.guild:SetText(format("%s: %s, %d ranks", guild, MR.Plural(#MR.Members(), "member"), MR.RankCount()))
  else
    window.guild:SetText(format("%s: %s. You are %s here.", guild, MR.Plural(#MR.Members(), "member"), MR.RankName(rank)))
  end

  if window.page == "ranks" then
    RefreshRanks(job or not guild)
  else
    RefreshPeople(job or not guild)
  end

  RefreshStrip(job, running, note)
end

-- A tab on top of the window, at the left. A click on it goes back to the addon that has this one as a module, in the same place.
local function ShowHost()
  if not window or not host then
    return
  end

  if not window.host then
    local tab = CreateFrame("Button", nil, window)

    tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 10, -1)
    tab:SetHeight(27)
    Back(tab, 0.105, 0.08, 0.14, 1)
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetPoint("TOPLEFT", 4, -3)
    tab.icon:SetWidth(21)
    tab.icon:SetHeight(21)
    tab.label = Label(tab, "GameFontNormal", 30, -7, 300)

    local lit = tab:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.27, 0.2)
    lit:SetAllPoints()
    tab:SetScript("OnClick", function()
      local x, y = window:GetCenter()

      local k = MooSize.K(window)

      if window.folded then
        x, y = window:Middle()
      end

      PlaySound("igCharacterInfoTab")
      window:Hide()
      host.open(x * k, y * k)
    end)
    Tip(tab, "Back to the big window", "This one closes. Work that's running goes on.")
    window.host = tab
  end

  window.host.icon:SetTexture(host.picture)
  window.host.label:SetText("Back to " .. host.name)
  window.host:SetWidth(window.host.label:GetStringWidth() + 42)
end

local walk                              -- the walkthroughs, see Tours.lua

local function Build()
  window = CreateFrame("Frame", "MooRanksWindow", UIParent)
  window:SetWidth(WIDTH)
  window:SetHeight(HEIGHT)
  Drag(window, "window", 0, 20)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  Back(window, 0.085, 0.065, 0.115, 0.97)
  tinsert(UISpecialFrames, "MooRanksWindow")

  local face = window:CreateTexture(nil, "ARTWORK")

  face:SetTexture(ART .. "Icon")
  face:SetPoint("TOPLEFT", 22, -9)
  face:SetWidth(38)
  face:SetHeight(38)

  local title = Title(Label(window, "GameFontNormalLarge", 70, -12, 400))

  title:SetText("MooRanks " .. MR.VERSION)
  window.guild = Label(window, "GameFontHighlightSmall", 70, -32, 510)

  local close = Push(window, "", 0, 0, 22, function() window:Hide() end)

  close:ClearAllPoints()
  close:SetPoint("TOPRIGHT", -10, -10)

  local cross = close:CreateTexture(nil, "OVERLAY")

  cross:SetTexture(ART .. "Cross")
  cross:SetPoint("TOPLEFT", 4, -4)
  cross:SetWidth(14)
  cross:SetHeight(14)

  -- the same size and height as the cross next to it
  local fold = MooHerd:Fold(window, 300, 56, -36, -10, function() stale = true end)

  fold:SetWidth(22)
  fold:SetHeight(22)
  Style(fold, "quiet")
  MooSize.Corner(window)
  window.walk = Push(window, "Walkthrough", WIDTH - 164, -10, 96, function() walk:Menu(window.page) end)
  Tip(window.walk, "Walkthrough", "Moophisto shows you this page step by step.")
  window.tabs = {}

  for index, tab in ipairs({ { "ranks", "Ranks" }, { "people", "Members" } }) do
    local button = Push(window, tab[2], 22 + (index - 1) * 112, -54, 108, function() Choose(tab[1]) end, "tab")

    button.lit = button:CreateTexture(nil, "OVERLAY")
    button.lit:SetTexture(0.93, 0.68, 0.24, 1)
    button.lit:SetPoint("BOTTOMLEFT")
    button.lit:SetPoint("BOTTOMRIGHT")
    button.lit:SetHeight(2)
    window.tabs[tab[1]] = button
  end

  BuildRanks()
  BuildPeople()
  BuildStrip()
  -- how many use this, and how to reach Moophisto
  window.footer = MooHerd:Footer(window, "M")
  window.footer:SetPoint("BOTTOMLEFT", 24, 11)
  window.footer:SetWidth(WIDTH - 48)

  window:SetScript("OnShow", function()
    MR.ShowOffline()
    MR.Opened()
    stale = true
  end)
  window:SetScript("OnHide", function()
    local _, running = MR.Job()

    if menu then
      menu:Hide()
    end

    if running then
      MR.Say("still working. /mr shows how far it is.")
    end

    MR.ForgetLast()
    MR.HideOffline()
  end)
  window:SetScript("OnUpdate", function(_, elapsed)
    clock, slow = clock + elapsed, slow + elapsed

    if window.folded then
      return
    elseif stale and clock > 0.15 then
      stale, clock = false, 0
      Refresh()
    end

    if slow > 1 then
      slow = 0
      stale = stale or MR.Job() ~= nil
      MR.KeepNew()
      -- the first time that somebody sees a page
      walk:Offer(window.page, window.walk)
    end
  end)
  ShowHost()
  Choose("ranks")
  walk = MR.Walkthroughs({ window = window, ranks = ranks, people = people, low = { window, 22, 86 - HEIGHT, WIDTH - 44, 56 }, wide = WIDTH, art = ART, top = -TOP, go = Choose, form = function() return form and form.kind end })
  MR.walk = walk
end

function MR.Shown()
  return window and window:IsShown() and true or false
end

-- something is different, so the window has to be drawn again soon
function MR.Changed()
  stale, picked = true, false
end

function MR.Toggle()
  if not window then
    Build()
  end

  if window:IsShown() and window.folded then
    window:Fold(false)
  else
    Show(window, not window:IsShown())
  end
end

-- a job from before isn't done yet
function MR.Remind()
  local wait, frame = 6, CreateFrame("Frame")

  frame:SetScript("OnUpdate", function(self, elapsed)
    wait = wait - elapsed

    if wait > 0 then
      return
    end

    self:Hide()

    local job, running = MR.Job()

    if job and not running then
      MR.Say("|cffff9040the last change isn't finished yet.|r Press Continue in the window. /mr opens it.")

      if not MR.Shown() then
        MR.Toggle()
      end
    end
  end)
end

SLASH_MOORANKS1 = "/mooranks"
SLASH_MOORANKS2 = "/mr"
SlashCmdList.MOORANKS = function(words)
  local word = strtrim(words):lower()

  if word == "stop" then
    MR.Stop()
  elseif word == "ask" then
    MR.db.unasked = nil
    MR.Say("I ask you everything again.")
  elseif word == "bell" then
    MooRing:Open()
  else
    MR.Toggle()
  end
end

-- a button in the game's own guild window
if GuildFrame then
  local button = CreateFrame("Button", "MooRanksGuildButton", GuildFrame, "UIPanelButtonTemplate")

  button:SetWidth(64)
  button:SetHeight(20)
  button:SetPoint("TOPLEFT", 70, -39)
  button:SetText("MooRanks")
  button:SetNormalFontObject(MooSize.Font("GameFontNormalSmall"))
  button:SetHighlightFontObject(MooSize.Font("GameFontHighlightSmall"))
  button:SetScript("OnClick", MR.Toggle)
  Tip(button, "MooRanks", "New ranks anywhere in the list, and promoting or demoting many members at once.")

  -- whoever may not change anything doesn't need it. /mr opens the window all the same.
  local function Look()
    Show(button, IsGuildLeader() or CanGuildPromote() or CanGuildDemote())
  end

  Look()
  GuildFrame:HookScript("OnShow", Look)
end

-- Bull Necessities by Moophisto has this addon as one of its modules, and this is what it asks for. x, y: where the middle of the window should be, in
-- the units of the screen. one: { name, picture, open = function(x, y) that shows the other window in the same place }
_G.MooRanks = { version = MR.VERSION, Shown = MR.Shown }

function _G.MooRanks.Open(x, y)
  if not MR.Shown() then
    MR.Toggle()
  end

  if window.folded then
    window:Fold(false)
  end

  if x and y then
    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
  end
end

-- the list with the walkthroughs
function _G.MooRanks.Walkthrough()
  _G.MooRanks.Open()
  walk:Menu(window.page)
end

function _G.MooRanks.Host(one)
  if type(one) == "table" and type(one.name) == "string" and type(one.open) == "function" then
    host = one
    ShowHost()
  end
end
