-- The page Raid Lockouts: which bosses each of your characters has had this week, all characters next to each other. What it knows is in Week.lua. The small addon with only the timer has it, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Week = BN.UI, BN.Week
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local TOP, HEAD, LINE = 44, 40, 24       -- where the table begins, how high its head is, and one line of it
local NAME, CELL, MOST = 188, 74, 120   -- how wide the raids are at least, and each character at least and at most
local FEW, FEWS, ROOM = 2, 110, 40      -- up to so many characters have columns of that width, and the raids so much more room
local FOOT, BAR = 28, 14                -- what's below the table, and the room for the bar that scrolls
local METER = 48                        -- how wide the line is that says how much of a raid is done

local part = {}
local first = 1                         -- the character in the first column

local function Color(class)
  local one = RAID_CLASS_COLORS[class or ""] or { r = 0.8, g = 0.78, b = 0.82 }

  -- the blue of a Shaman and the red of a Death Knight are too dark to read on a dark ground. A light one darkens what it needs by itself.
  if MooSkin.Mode() == "dark" and 0.2126 * one.r + 0.7152 * one.g + 0.0722 * one.b < 0.45 then
    return { r = one.r + (1 - one.r) * 0.3, g = one.g + (1 - one.g) * 0.3, b = one.b + (1 - one.b) * 0.3 }
  end

  return one
end

-- "Monday, 9:00 PM", in your own time
local DAYS = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }

local function When(at)
  local day = BN.Tongue(_G["WEEKDAY_" .. DAYS[tonumber(date("%w", at)) + 1]] or date("%A", at))
  local hour, minute = tonumber(date("%H", at)), tonumber(date("%M", at))

  return day .. ", " .. (BN.opt.lang == "en" and format("%d:%02d %s", (hour + 11) % 12 + 1, minute, hour < 12 and "AM" or "PM") or format("%d:%02d", hour, minute))
end

-- all bosses of a raid, and which of them this character has had
local function TellCell(cell)
  local who, raid = cell.who, cell.raid

  if not who or not raid then
    return
  end

  local color = Color(who.class)
  local done, all = Week.Count(who, raid)

  GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
  GameTooltip:SetText(raid.title, 1, 0.82, 0.4)
  GameTooltip:AddDoubleLine(who.name, BN.Speak("%d of %d", done, all), color.r, color.g, color.b, 0.8, 0.78, 0.74)

  for _, boss in ipairs(raid.bosses) do
    local had = Week.Done(who, boss.id)

    GameTooltip:AddDoubleLine(BN.Theirs(boss.name), BN.Tongue(had and "looted" or "open"), had and 0.6 or 0.95, had and 0.57 or 0.92, had and 0.62 or 0.88, had and 0.6 or 0.5, had and 0.57 or 0.85, had and 0.62 or 0.58)
  end

  GameTooltip:Show()
end

local function TellWho(head)
  local who = head.who

  if not who then
    return
  end

  local color = Color(who.class)

  GameTooltip:SetOwner(head, "ANCHOR_RIGHT")
  GameTooltip:SetText(who.name, color.r, color.g, color.b)
  GameTooltip:AddLine(BN.Speak("Level %d", who.level or 0), 0.8, 0.78, 0.74)

  if not who.me then
    GameTooltip:AddLine(who.at and BN.Speak("Played with this addon %s ago", BN.Tongue(BN.Long(time() - who.at))) or BN.Tongue("The server hasn't said anything about this one yet."), 0.8, 0.78, 0.74, true)
    GameTooltip:AddLine(BN.Tongue("Right-click: take it off the list"), 0.56, 0.86, 0.6)
  end

  GameTooltip:Show()
end

-- where the columns are. The raids get what the characters leave, so that the numbers are always at the right.
local function LayRow(row)
  row.gear:SetPoint("TOPLEFT", part.name - 58, -6)
  row.name:SetWidth(part.name - 74)

  for index, cell in ipairs(row.cells) do
    cell:SetPoint("TOPLEFT", part.name + (index - 1) * part.cell, 0)
    cell:SetWidth(part.cell)
    cell.text:SetWidth(part.cell - 4)
    cell.back:SetPoint("TOPLEFT", (part.cell - METER) / 2, 4 - LINE)
  end
end

local function Row(row)
  row.name = UI.Line(row, "GameFontHighlightSmall", 12, -6, 100)
  row.gear = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 0, -6, 44, "RIGHT"), "faint")
  row.cells = {}

  for index = 1, part.columns do
    local cell = CreateFrame("Frame", nil, row)

    cell:SetHeight(LINE)
    cell:EnableMouse(true)
    UI.Row(cell, "HIGHLIGHT", LINE, "veil")
    -- how much of it is done, as a thin line below the words
    cell.back = MooSkin.Fill(cell:CreateTexture(nil, "BORDER"), "sunk")
    cell.back:SetWidth(METER)
    cell.back:SetHeight(2)
    cell.bar = MooSkin.Fill(cell:CreateTexture(nil, "ARTWORK"), "faint")
    cell.bar:SetPoint("TOPLEFT", cell.back, "TOPLEFT")
    cell.bar:SetHeight(2)
    cell.text = UI.Line(cell, "GameFontHighlightSmall", 2, -6, 60, "CENTER")
    cell.tick = MooSkin.Fill(UI.Art(cell, "Tick", 0, -7, 10, 10, "OVERLAY"), "faint")
    cell:SetScript("OnEnter", TellCell)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.cells[index] = cell
  end

  LayRow(row)
end

local function Paint(row, raid)
  row.name:SetText(raid.title)
  row.gear:SetText(raid.gear or "")

  for index, cell in ipairs(row.cells) do
    local who = index <= part.shown and part.people[first + index - 1] or nil

    cell.who, cell.raid = who, raid
    UI.Show(cell, who)

    if who then
      local done, all = Week.Count(who, raid)
      local known = who.at ~= nil
      local some, over = done > 0 and done < all, done >= all

      UI.Show(cell.back, some)
      UI.Show(cell.bar, some)
      UI.Show(cell.tick, over)
      cell.text:SetText(over and BN.Tongue("done") or some and format("%d/%d", done, all) or known and BN.Tongue("open") or "-")
      MooSkin.Ink(cell.text, over and "faint" or some and "ink" or known and "good" or "faint")
      -- the sign and its word are in the middle together, and the number makes room for the line below it
      cell.text:SetPoint("TOPLEFT", over and 8 or 2, some and -4 or -6)

      if some then
        cell.bar:SetWidth(max(2, floor(METER * done / all + 0.5)))
      elseif over then
        cell.tick:SetPoint("TOPLEFT", floor((part.cell - (cell.text:GetStringWidth() or 0)) / 2) - 8, -7)
      end
    end
  end
end

-- so many characters side by side
local function Lay(shown)
  if part.shown == shown then
    return
  end

  part.shown = shown
  part.cell = shown <= FEW and FEWS or min(MOST, floor((part.wide - NAME - BAR) / max(1, shown)))
  -- one or two stand right behind the item level, and the room stays at the right
  part.name = shown <= FEW and NAME + ROOM or part.wide - BAR - part.cell * shown
  part.gear:SetPoint("TOPLEFT", part.name - 104, -22)
  part.mine:SetPoint("TOPLEFT", part.name, -1)
  part.mine:SetPoint("BOTTOMLEFT", part.name, 1)
  part.mine:SetWidth(part.cell)

  for index, head in ipairs(part.heads) do
    head:SetPoint("TOPLEFT", part.name + (index - 1) * part.cell, 0)
    head:SetWidth(part.cell)
    head.name:SetWidth(part.cell - 4)
    head.under:SetWidth(part.cell - 4)
  end

  for _, row in ipairs(part.list.rows) do
    LayRow(row)
  end
end

local function Step(by)
  return function()
    first = max(1, min(first + by, #part.people - part.columns + 1))
    BN.Changed()
  end
end

local function Build(frame)
  local wide, high = floor(frame:GetWidth() + 0.5), floor(frame:GetHeight() + 0.5)
  local lines = floor((high - TOP - HEAD - 2 - FOOT) / LINE)

  part.wide, part.columns = wide, max(1, floor((wide - NAME - BAR) / CELL))
  part.cell, part.name = CELL, NAME
  part.people = {}

  -- the number that matters, and below it what it's about
  part.top = CreateFrame("Frame", nil, frame)
  part.top:SetPoint("TOPLEFT", 0, 0)
  part.top:SetWidth(wide - 60)
  part.top:SetHeight(TOP - 6)
  part.left = UI.Line(part.top, "GameFontNormalLarge", 4, -2, wide - 68)
  part.when = MooSkin.Ink(UI.Line(part.top, "GameFontHighlightSmall", 4, -22, wide - 68), "soft")
  part.back = UI.Button(frame, "<", wide - 48, -8, 22, Step(-1), "quiet", 22)
  part.on = UI.Button(frame, ">", wide - 22, -8, 22, Step(1), "quiet", 22)
  UI.Tip(part.back, "More characters")
  UI.Tip(part.on, "More characters")

  local box = UI.Box(frame, 0, -TOP, wide, HEAD + lines * LINE + 2)

  part.box = box
  -- a little light behind the character that you play
  part.mine = MooSkin.Fill(box:CreateTexture(nil, "BORDER"), "veil", 0.035)
  part.raid = MooSkin.Ink(UI.Line(box, "GameFontHighlightSmall", 13, -22, 80), "soft")
  part.raid:SetText("Raid")
  part.gear = MooSkin.Ink(UI.Line(box, "GameFontHighlightSmall", 0, -22, 90, "RIGHT"), "soft")
  part.gear:SetText("Item level")

  local line = MooSkin.Fill(box:CreateTexture(nil, "ARTWORK"), "line")

  line:SetPoint("TOPLEFT", 1, -HEAD)
  line:SetWidth(wide - 2)
  line:SetHeight(1)
  MooSkin.Hair(line, true)
  part.line = line
  part.heads = {}

  for index = 1, part.columns do
    local head = CreateFrame("Button", nil, box)

    head:SetHeight(HEAD)
    head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    UI.Row(head, "HIGHLIGHT", HEAD, "veil")
    head.name = UI.Line(head, "GameFontNormalSmall", 2, -7, CELL, "CENTER")
    head.under = MooSkin.Ink(UI.Line(head, "GameFontHighlightSmall", 2, -22, CELL, "CENTER"), "soft")
    head:SetScript("OnEnter", TellWho)
    head:SetScript("OnLeave", function() GameTooltip:Hide() end)
    head:SetScript("OnClick", function(self, which)
      local who = self.who

      if which == "RightButton" and who and not who.me then
        GameTooltip:Hide()
        UI.Ask("Take this character off the list?", BN.Speak("%s goes off the list of the raid lockouts. When you play it again it's back.", who.name), "Take it off", function() Week.Forget(who) end, "Keep it")
      end
    end)
    part.heads[index] = head
  end

  part.list = UI.List(box, 1, -HEAD - 1, wide - 2, lines, LINE, Row, Paint, function() end)
  part.void = UI.Empty(box, wide, HEAD + lines * LINE, 19)

  -- the small addon with only the timer doesn't know about it
  local low = -TOP - HEAD - lines * LINE - 8

  if BN.Siege then
    part.siege = UI.Button(frame, "", wide - 178, low, 178, function() BN.OpenPage("siege") end, "quiet", 20)
    UI.Tip(part.siege, "Wintergrasp", function() return BN.Tongue(BN.Siege.Words()) .. "\n\n" .. BN.Tongue("Click: who signs you up, and where.") end)
  end

  part.foot = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", 4, low - 4, wide - (BN.Siege and 194 or 8)), "faint")
end

local function Refresh()
  local people = Week.People()
  local raids = Week.Raids()
  local reset = Week.Reset()

  part.people = people
  first = max(1, min(first, #people - part.columns + 1))
  Lay(min(part.columns, #people))
  part.left:SetText(BN.Speak("New loot in %s", BN.Tongue(BN.Long(reset - time()))))
  part.when:SetText(BN.Speak("%s. Each boss has loot once a week for each character.", When(reset)))
  UI.Show(part.mine, first == 1 and #people > 1 and people[1].me and #raids > 0)

  for index, head in ipairs(part.heads) do
    local who = #raids > 0 and people[first + index - 1] or nil

    head.who = who
    UI.Show(head, who)

    if who then
      local color, all = Color(who.class), 0

      for _, raid in ipairs(raids) do
        all = all + (Week.Count(who, raid) < #raid.bosses and 1 or 0)
      end

      BN.Verbatim(head.name, who.name)
      head.name:SetTextColor(color.r, color.g, color.b)
      head.under:SetText(who.at and BN.Speak("%d left", all) or "")
    end
  end

  UI.Show(part.back, #people > part.columns)
  UI.Show(part.on, #people > part.columns)
  part.back:Usable(first > 1)
  part.on:Usable(first + part.columns <= #people)

  for _, raid in ipairs(raids) do
    raid.tip = raid.gear and BN.Speak("%s: gear of item level %d on Normal.", raid.title, raid.gear) or nil
  end

  local full = #people > 0 and #raids > 0

  part.list:Set(full and raids or {})
  UI.Show(part.raid, full)
  UI.Show(part.gear, full)
  UI.Show(part.line, full)
  part.void:Set(#people == 0 and "Characters from level 80 on are listed here, each of them after its first login with this addon." or #raids == 0 and "Waiting for Ebonhold. This takes a moment." or nil, #people > 0 and "Ask again", function() Week.Ask() end)

  if part.siege then
    part.siege:Words(BN.Speak("Wintergrasp: %s", BN.Siege.Short()))
  end

  part.foot:SetText(full and "A number says how many bosses are looted. Hold your mouse over it to see which ones." or "")
end

BN.Page({ name = "raids", title = "Raid Lockouts", plain = "all your characters", moo = 19, build = Build, refresh = Refresh,
  tip = "Which raid bosses each of your characters has looted this week, all of them next to each other, and when they're open again.",
  show = function()
    Week.Ask()
  end,
  parts = function()
    local void = part.void and part.void:IsShown() and part.void

    return { top = part.top, heads = void or part.heads, list = part.box, box = part.box, timer = BN.Countdown.Shown() and BN.Countdown.Frame() or nil }
  end })
