-- What one sees of Moophisto's messages, see Bell.lua: a small note at the upper edge of the screen, a cowbell on the bar with the modules as long as there's something to read, the window to read
-- it in, and Moophisto's own window to write one.
--
-- None of it comes up during a fight, and the note and the window go away when one begins. Afterwards they come back.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local Bell = BN.Bell
local cos, exp, max, min, sin = math.cos, math.exp, math.max, math.min, math.sin
local ceil, floor, format, match = math.ceil, math.floor, string.format, string.match

local WIDE, HIGH, PIC = 360, 52, 40
local STAY = 25                         -- seconds that the note stays when nobody does anything
local COMES, GOES = 0.25, 0.8           -- seconds until it's all there, and until it's gone
local CALM, INSIDE = 5, 20              -- seconds after a fight, out in the world and in a dungeon or raid, where the next one is never far
local ARRIVED = 15                      -- and after a loading screen
local LOGINS = 3                        -- after so many times without a click only the cowbell is left
local SWINGS, AIR = 1.8, 1.3            -- seconds that the cowbell swings, and how much room it has for that
local PAGE = 420                        -- the window to read
local DAYS = { { 1, "1 day" }, { 3, "3 days" }, { 7, "1 week" }, { 14, "2 weeks" }, { 30, "1 month" } }
local ROWS = 3                          -- so many of his messages on their way

local note, page, pen, mark
local now                               -- { one = the message that the note shows, age = how long it has been there }
local had = {}                          -- number -> its note has had its time since the login
local reading                           -- the number of the message in the window, also while a fight hides it
local foughtAt, worldAt = -99, 0

-- a picture that hangs at its upper edge, turned
local function Turn(art, angle)
  local s, c = sin(angle), cos(angle)

  local function At(x, y)
    x, y = (x - 0.5) * AIR, (y - 0.04) * AIR

    return 0.5 + c * x + s * y, 0.08 - s * x + c * y
  end

  local ax, ay = At(0, 0)
  local bx, by = At(0, 1)
  local cx, cy = At(1, 0)
  local dx, dy = At(1, 1)

  art:SetTexCoord(ax, ay, bx, by, cx, cy, dx, dy)
end

-- is this a good moment?
local function Calm()
  return not UnitAffectingCombat("player") and GetTime() - foughtAt > (IsInInstance() and INSIDE or CALM) and GetTime() - worldAt > ARRIVED and not UnitExists("boss1")
end

local function When(at)
  local days = floor(max(0, time() - at) / 86400)

  return days == 0 and "today" or days == 1 and "yesterday" or format("%d days ago", days)
end

-- Reading

local function Find(number)
  local list = Bell.List()

  for index, one in ipairs(list) do
    if one.number == number then
      return one, index, list
    end
  end

  return nil, nil, list
end

local function BuildPage()
  page = UI.Popup("DungeonLockoutCountdownBell", PAGE, 200)

  local art = UI.Art(page, "Bell", 14, -12, 42, 42)

  page.head = MooSkin.Ink(UI.Line(page, "GameFontHighlightSmall", 62, -16, 200), "soft")
  page.date = UI.Line(page, "GameFontDisableSmall", PAGE - 172, -16, 128, "RIGHT")
  page.title = UI.Label(page, "GameFontNormalLarge", 62, -31, PAGE - 82)
  page.title:SetTextColor(1, 1, 1)
  page.text = UI.Label(page, "GameFontHighlight", 20, -70, PAGE - 40)
  page.link = UI.Line(page, "GameFontHighlightSmall", 20, -70, PAGE - 176)
  page.link:SetTextColor(0.56, 0.78, 1)
  page.copy = UI.Button(page, "Copy the address", PAGE - 150, -70, 130, function()
    UI.CodeBox("Copy the address", "Ctrl+C copies it. I can't open it from here, the game doesn't allow that.", page.one.link)
  end, "quiet", 20)
  page.done = UI.Button(page, "Got it", 20, -70, 150, function() page:Hide() end, "main", 26)
  page.newer = UI.Button(page, "Newer", PAGE - 186, -70, 80, function() Bell.Show(page.newer.to) end, "quiet", 26)
  page.older = UI.Button(page, "Older", PAGE - 100, -70, 80, function() Bell.Show(page.older.to) end, "quiet", 26)
  page.art = art

  local cross = UI.Button(page, "", PAGE - 32, -10, 22, function() page:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 4, -4, 14, 14, "OVERLAY")
  UI.Corner(cross, -10, -10)
  page:SetScript("OnHide", function()
    -- a fight has only put it aside
    if not page.aside then
      reading = nil
    end
  end)
end

-- draft: one that isn't out yet
function Bell.Show(number, draft)
  local one, index, list = Find(number)

  one = draft or one or list[1]

  if not one then
    BN.Say("There's no message from Moophisto right now.")
    return
  elseif not page then
    BuildPage()
  end

  page.one, reading = one, not draft and one.number or nil
  Turn(page.art, 0)
  page.head:SetText("Message from Moophisto")
  page.date:SetText(When(one.at or time()))
  BN.Verbatim(page.title, one.title)
  BN.Verbatim(page.text, one.text)
  BN.Verbatim(page.link, one.link)

  local y = -31 - max(24, ceil(page.title:GetHeight())) - 14

  page.text:ClearAllPoints()
  page.text:SetPoint("TOPLEFT", 20, y)
  y = y - ceil(page.text:GetHeight()) - 14
  UI.Show(page.link, one.link ~= "")
  UI.Show(page.copy, one.link ~= "")

  if one.link ~= "" then
    page.link:ClearAllPoints()
    page.link:SetPoint("TOPLEFT", 20, y - 4)
    page.copy:ClearAllPoints()
    page.copy:SetPoint("TOPLEFT", PAGE - 150, y)
    y = y - 34
  end

  page.older.to, page.newer.to = index and list[index + 1] and list[index + 1].number, index and index > 1 and list[index - 1].number or nil

  for x, button in pairs({ [20] = page.done, [PAGE - 186] = page.newer, [PAGE - 100] = page.older }) do
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", x, y - 4)
  end

  UI.Show(page.newer, index and #list > 1)
  UI.Show(page.older, index and #list > 1)
  page.newer:Usable(page.newer.to ~= nil)
  page.older:Usable(page.older.to ~= nil)
  page:SetHeight(46 - y)
  page:Show()
  page:Raise()

  if not draft then
    Bell.Read(one.number)
  end
end

-- The note

local function Away()
  now = nil

  if note then
    note:Hide()
  end
end

local function Live(self, elapsed)
  local age = now.age + elapsed
  local swing = min(age, SWINGS)

  -- it's being read
  if MouseIsOver(self) and age > COMES then
    age = max(COMES, min(now.age, STAY))
  end

  now.age = age
  Turn(self.art, 0.34 * exp(-2.1 * swing) * sin(11 * swing))

  if age < COMES then
    self:SetAlpha(age / COMES)
  elseif age < STAY then
    self:SetAlpha(1)
  elseif age < STAY + GOES then
    self:SetAlpha(1 - (age - STAY) / GOES)
  else
    had[now.one.number] = true
    Away()
  end
end

local function BuildNote()
  note = MooSkin.Night(CreateFrame("Frame", "DungeonLockoutCountdownBellNote", UIParent))
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  note:SetFrameStrata("DIALOG")
  note:SetToplevel(true)
  UI.Sizable(note, "bell", false)

  -- below the upper edge of the screen and the bar with the modules, where nothing of the game is
  UI.Place(note, "bell", 0, UIParent:GetHeight() / 2 - 84)
  UI.Drag(note, "bell")
  MooSkin.Fill(UI.Soft(note, nil, 8), "ground", 0.94)
  UI.Edge(note, 0.5)
  note.art = UI.Art(note, "Bell", 8, -6, PIC, PIC)
  note.head = MooSkin.Ink(UI.Line(note, "GameFontHighlightSmall", PIC + 16, -10, WIDE - PIC - 122), "soft")
  note.title = UI.Line(note, "GameFontHighlight", PIC + 16, -26, WIDE - PIC - 122)
  note.read = UI.Button(note, "Read", WIDE - 98, -14, 60, function()
    local one = now and now.one

    Away()

    if one and one.draft then
      Bell.Show(nil, one)
    elseif one then
      Bell.Show(one.number)
    end
  end, "main", 24)
  note.cross = UI.Button(note, "", WIDE - 32, -16, 20, function()
    local one = now and now.one

    Away()

    if one and not one.draft then
      Bell.Read(one.number)
    end
  end, "quiet", 20)
  UI.Art(note.cross, "Cross", 4, -4, 12, 12, "OVERLAY")
  UI.Tip(note.cross, "Not now", "It's away, and the cowbell, too. /lockout bell shows it again.")
  UI.Tip(note, "Message from Moophisto", "Read opens it. Without a click the note goes away by itself. It never comes up during a fight. Drag it where you want to have it. The settings have a tick for it.")
  note:SetScript("OnUpdate", Live)
end

local function Note(one)
  if not note then
    BuildNote()
  end

  now = { one = one, age = 0 }
  note.head:SetText("Message from Moophisto")
  BN.Verbatim(note.title, one.title)
  note:SetAlpha(0)
  note:Show()
end

-- once in a while: is there something, and is it a good moment?
local function Look()
  local calm = Calm()

  if UnitAffectingCombat("player") then
    foughtAt = GetTime()
  end

  if now and note:IsShown() and not calm and foughtAt == GetTime() then
    note:Hide()
  elseif now and not note:IsShown() and calm then
    note:SetAlpha(0)
    now.age = min(now.age, STAY / 2)    -- it comes back, and there's still time to click it
    note:Show()
  end

  if page and page:IsShown() and foughtAt == GetTime() then
    page.aside = true
    page:Hide()
    page.aside = nil
  elseif reading and page and not page:IsShown() and calm then
    Bell.Show(reading)
  end

  if now or reading or not calm then
    return
  end

  for _, one in ipairs(Bell.New()) do
    if not had[one.number] and one.shown < LOGINS then
      Bell.Shown(one.number)
      Note(one)
      BN.Say("Moophisto has a message for everybody: \"%s\". /lockout bell opens it.", one.title)
      return
    end
  end
end

-- The cowbell on the bar, or at the minimap when the bar isn't there

local function Mark()
  local list = Bell.New()
  local bar = BN.Modules.Shown() and BN.Modules.Frame()
  local home = bar and bar.handle or _G.DungeonLockoutCountdownButton

  if not list[1] or not home or not home:IsShown() then
    if mark then
      mark:Hide()
    end

    return
  elseif not mark then
    mark = CreateFrame("Button", nil, UIParent)
    mark:SetWidth(24)
    mark:SetHeight(24)
    mark.art = mark:CreateTexture(nil, "OVERLAY")
    mark.art:SetTexture(BN.ART .. "Bell")
    mark.art:SetAllPoints()
    mark:SetScript("OnClick", function()
      GameTooltip:Hide()
      Away()
      Bell.Show((Bell.New()[1] or {}).number)
    end)
    UI.Tip(mark, "Message from Moophisto", "Click: read it.")
  end

  if mark.home ~= home then
    mark.home = home
    MooSize.Under(mark, home)
    mark:SetFrameLevel(home:GetFrameLevel() + 12)
    mark:ClearAllPoints()
    mark:SetPoint("CENTER", home, "TOPLEFT", 3, -3)
  end

  mark:Show()
end

function Bell.Frames()
  return note, page, mark, pen
end

-- Moophisto's window

local draft                             -- BN.db.belldraft: what he's writing, so that it's still there when the window closes

local function Count()
  pen.count:SetText(format("%d of %d letters", #(draft.text or ""), Bell.TEXT))
end

local function Word(text, bad)
  pen.word:SetText((bad and UI.EMBER or UI.GREEN) .. BN.Tongue(text) .. "|r")
end

local function Rows()
  local list = Bell.Sent()

  pen.none:SetText(list[1] and "" or "Nothing right now.")

  for index, row in ipairs(pen.rows) do
    local one = list[index]

    UI.Show(row, one)

    if one then
      row.one = one
      BN.Verbatim(row.title, one.title)

      local count = Bell.Holders(one.number)

      row.count:SetText(count == 0 and "on its way" or format("%s so far", BN.Plural(count, "player")))
    end
  end
end

local function Send()
  local one = { title = draft.title or "", text = draft.text or "", link = draft.link or "", days = draft.days or 7, aim = draft.aim and BN.VERSION or "" }

  UI.Ask("Send this to everybody?", format("\"%s\" goes to %s. Whoever comes online later gets it from the others. You can take it back, but not from those who have read it already.", one.title,
    draft.aim and format("everybody with a version before %s", BN.VERSION) or "everybody who plays with Bull Necessities by Moophisto, and with the timer alone"), "Send it", function()
    local ok, why = Bell.Ring(one, function(done)
      Word(done and "It's on its way." or "That didn't work. Try it again.", not done)

      if done then
        draft.title, draft.text, draft.link = nil, nil, nil
        pen.title:Write("")
        pen.text:Write("")
        pen.link:Write("")
        Count()
      end
    end)

    Word(ok and "One moment, it gets its seal..." or why, not ok)
  end)
end

local function BuildPen()
  draft = BN.Under(BN.db, "belldraft")
  pen = UI.Popup("DungeonLockoutCountdownBellWrite", 460, 506)
  UI.Art(pen, "Bell", 14, -10, 34, 34)
  UI.Line(pen, "GameFontNormal", 54, -18, 340):SetText("A message to everybody")

  local cross = UI.Button(pen, "", 0, 0, 22, function() pen:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 4, -4, 14, 14, "OVERLAY")
  UI.Corner(cross, -10, -10)
  UI.Label(pen, "GameFontHighlightSmall", 20, -46, 420):SetText("Everybody who plays with this addon gets it: whoever is online right away, the others when they come online. Versions before 1.3.3 can't show messages.")
  UI.Line(pen, "GameFontNormalSmall", 20, -84, 100):SetText("Title")
  pen.title = UI.Input(pen, 100, -80, 340, Bell.TITLE, "What it's about", function(text) draft.title = text end)
  UI.Line(pen, "GameFontNormalSmall", 20, -110, 80):SetText("Text")
  pen.count = UI.Line(pen, "GameFontDisableSmall", 240, -110, 200, "RIGHT")
  pen.text = UI.Code(pen, 20, -126, 420, 160, Bell.TEXT, function(text)
    draft.text = text
    Count()
  end)
  UI.Line(pen, "GameFontNormalSmall", 20, -298, 80):SetText("Address")
  pen.link = UI.Input(pen, 100, -294, 340, Bell.LINK, "Only if there's something to look at: https://...", function(text) draft.link = text end)
  UI.Line(pen, "GameFontNormalSmall", 20, -324, 80):SetText("For")
  pen.aim = UI.Drop(pen, 100, -320, 180, { { false, "Everybody" }, { true, "Only those with an old version" } }, function() return draft.aim or false end, function(value) draft.aim = value end)
  pen.days = UI.Drop(pen, 288, -320, 152, DAYS, function() return draft.days or 7 end, function(value) draft.days = value end)
  UI.Tip(pen.days, "How long", "So long it goes around. Whoever comes online after that doesn't get it any more.")
  pen.look = UI.Button(pen, "Look at it first", 20, -352, 150, function()
    if (draft.title or "") == "" or (draft.text or "") == "" then
      return Word("It needs a title and a text.", true)
    end

    Away()
    Note({ title = draft.title, text = draft.text, link = draft.link or "", draft = true })
    Word("The note at the top of your screen is what everybody sees.")
  end, "quiet", 26)
  pen.send = UI.Button(pen, "Send it to everybody", 180, -352, 260, function()
    local link = draft.link or ""

    if (draft.title or "") == "" or (draft.text or "") == "" then
      Word("It needs a title and a text.", true)
    elseif link ~= "" and not match(link, "^https?://") then
      Word("An address begins with https://.", true)
    else
      Send()
    end
  end, "main", 26)
  pen.word = UI.Line(pen, "GameFontHighlightSmall", 20, -386, 420)
  UI.Line(pen, "GameFontNormalSmall", 20, -408, 420):SetText("On their way")
  pen.none = UI.Line(pen, "GameFontDisableSmall", 20, -426, 420)
  pen.rows = {}

  for index = 1, ROWS do
    local row = CreateFrame("Frame", nil, pen)

    row:SetPoint("TOPLEFT", 20, -400 - index * 24)
    row:SetWidth(420)
    row:SetHeight(22)
    row.title = UI.Line(row, "GameFontHighlightSmall", 0, -5, 160)
    row.count = UI.Line(row, "GameFontDisableSmall", 164, -5, 124)
    row.read = UI.Button(row, "Read", 292, 0, 50, function() Bell.Show(row.one.number) end, "quiet", 20)
    row.back = UI.Button(row, "Take back", 346, 0, 74, function()
      local one = row.one

      UI.Ask("Take it back?", format("Nobody gets \"%s\" any more, and it goes away for those who haven't read it yet.", one.title), "Take it back", function()
        Bell.Back(one.number, function(done) Word(done and "It's taken back." or "That didn't work. Try it again.", not done) end)
      end, nil, true)
    end, "quiet", 20)
    pen.rows[index] = row
  end

  pen.title:Write(draft.title or "")
  pen.text:Write(draft.text or "")
  pen.link:Write(draft.link or "")
  Count()
  BN.View(function()
    if pen:IsShown() then
      pen.aim:Refresh()
      pen.days:Refresh()
      Rows()
    end
  end)
end

local function Key()
  UI.CodeBox("Your key", "Paste the key for your messages here. It stays on this computer. Whoever has it can send messages to everybody, so keep it to yourself.", nil, "That's it", function(text)
    UI.CodeWarn("One moment, I'm looking at it...")
    Bell.TakeKey(text, function(ok)
      if not ok then
        UI.CodeWarn("That isn't the key.")
        return
      end

      _G.DungeonLockoutCountdownCode:Hide()
      BN.Say("That's the key. /lockout bell opens your window for messages, and in the Cowsino \"Moophisto's tab\" has everybody who asks you for cowpies.")

      if not BN.PageOpen("casino") then
        Bell.Open("write")
      end
    end)

    return false
  end)
end

-- "/lockout bell": what there is to read. For whoever has the key it's the window to write.
function Bell.Open(word)
  if word == "key" or word == "" and Bell.Home() and not Bell.CanRing() then
    Key()
  elseif not Bell.CanRing() or word == "read" then
    Away()
    Bell.Show((Bell.New()[1] or {}).number)
  else
    if not pen then
      BuildPen()
    end

    pen:Show()
    pen:Raise()
    BN.Changed()
  end
end

BN.On("PLAYER_ENTERING_WORLD", function() worldAt = GetTime() end)
BN.On("PLAYER_REGEN_DISABLED", function()
  foughtAt = GetTime()
  BN.Safe(Look)
end)

BN.Start(function()
  worldAt = GetTime()
  BN.View(Mark)
  BN.Every(0.5, Look)
end)
