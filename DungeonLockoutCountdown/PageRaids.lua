-- The page Raid Lockouts: which bosses each of your characters has had this week, all characters next to each other. What it knows is in Week.lua. The small addon with only the timer has it, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Week = BN.UI, BN.Week
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local HEAD, LINE = 58, 25               -- where the list begins, and how high one line of it is
local NAME, CELL = 188, 74              -- how wide the raids are, and at least each character
local FOOT = 22

local part = {}
local first = 1                         -- the character in the first column

local function Color(class)
  return RAID_CLASS_COLORS[class or ""] or { r = 0.8, g = 0.78, b = 0.82 }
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

local function Row(row)
  row.name = UI.Line(row, "GameFontHighlightSmall", 8, -(LINE - 12) / 2, NAME - 52)
  row.gear = UI.Line(row, "GameFontHighlightSmall", NAME - 46, -(LINE - 12) / 2, 38, "RIGHT")
  row.gear:SetTextColor(0.6, 0.55, 0.62)
  row.cells = {}

  for index = 1, part.columns do
    local cell = CreateFrame("Frame", nil, row)

    cell:SetPoint("TOPLEFT", NAME + (index - 1) * part.cell, 0)
    cell:SetWidth(part.cell)
    cell:SetHeight(LINE)
    cell:EnableMouse(true)
    -- how much of it is done, as a bar behind the words
    cell.back = UI.Fill(cell, 0.2, 0.17, 0.22, 0.9, "BORDER")
    cell.back:ClearAllPoints()
    cell.back:SetPoint("TOPLEFT", 3, -3)
    cell.back:SetPoint("BOTTOMRIGHT", -3, 3)
    cell.bar = cell:CreateTexture(nil, "ARTWORK")
    cell.bar:SetPoint("TOPLEFT", 3, -3)
    cell.bar:SetPoint("BOTTOMLEFT", 3, 3)
    cell.text = UI.Line(cell, "GameFontHighlightSmall", 3, -(LINE - 12) / 2, part.cell - 6, "CENTER")
    cell:SetScript("OnEnter", TellCell)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.cells[index] = cell
  end
end

local function Paint(row, raid)
  row.name:SetText(raid.title)
  row.gear:SetText(raid.gear or "")

  for index, cell in ipairs(row.cells) do
    local who = part.people[first + index - 1]

    cell.who, cell.raid = who, raid
    UI.Show(cell, who)

    if who then
      local done, all = Week.Count(who, raid)
      local known = who.at ~= nil

      cell.bar:SetWidth(max(1, (part.cell - 6) * done / max(1, all)))
      UI.Show(cell.bar, done > 0)

      if done >= all then
        cell.bar:SetTexture(0.34, 0.3, 0.37, 1)
        cell.text:SetTextColor(0.68, 0.64, 0.71)
        cell.text:SetText(BN.Tongue("done"))
      elseif done > 0 then
        cell.bar:SetTexture(0.68, 0.42, 0.12, 1)
        cell.text:SetTextColor(1, 0.93, 0.75)
        cell.text:SetText(format("%d / %d", done, all))
      else
        cell.text:SetTextColor(known and 0.5 or 0.6, known and 0.87 or 0.57, known and 0.58 or 0.62)
        cell.text:SetText(known and BN.Tongue("open") or "?")
      end
    end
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
  local lines = floor((high - HEAD - FOOT) / LINE)

  part.columns = max(1, floor((wide - NAME - 14) / CELL))
  part.cell = floor((wide - NAME - 14) / part.columns)
  part.people = {}
  part.top = UI.Line(frame, "GameFontHighlightSmall", 4, -4, wide - 8)
  part.back = UI.Button(frame, "<", NAME - 50, -24, 22, Step(-1), "quiet", 20)
  part.on = UI.Button(frame, ">", NAME - 26, -24, 22, Step(1), "quiet", 20)
  UI.Tip(part.back, "More characters")
  UI.Tip(part.on, "More characters")
  part.heads = {}

  for index = 1, part.columns do
    local head = CreateFrame("Button", nil, frame)

    head:SetPoint("TOPLEFT", NAME + 1 + (index - 1) * part.cell, -22)
    head:SetWidth(part.cell)
    head:SetHeight(HEAD - 26)
    head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    head.name = UI.Line(head, "GameFontNormalSmall", 1, -5, part.cell - 2, "CENTER")
    head.under = UI.Line(head, "GameFontHighlightSmall", 1, -18, part.cell - 2, "CENTER")
    head.under:SetTextColor(0.6, 0.55, 0.62)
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

  local box = UI.Box(frame, 0, -HEAD, wide, lines * LINE + 2)

  part.box = box
  part.list = UI.List(box, 1, -1, wide - 2, lines, LINE, Row, Paint, function() end)
  part.empty = UI.Label(box, "GameFontHighlight", 40, -60, wide - 80)
  part.empty:SetJustifyH("CENTER")
  part.empty:SetTextColor(0.72, 0.66, 0.74)
  part.foot = UI.Line(frame, "GameFontHighlightSmall", 4, -HEAD - lines * LINE - 8, wide - 8)

  -- the small addon with only the timer doesn't know about it
  if BN.Siege then
    part.siege = UI.Button(frame, "", wide - 178, -high + 22, 178, function() BN.OpenPage("siege") end, "quiet", 20)
    UI.Tip(part.siege, "Wintergrasp", function() return BN.Tongue(BN.Siege.Words()) .. "\n\n" .. BN.Tongue("Click: who signs you up, and where.") end)
  end
  part.foot:SetTextColor(0.6, 0.55, 0.62)
end

local function Refresh()
  local people = Week.People()
  local raids = Week.Raids()
  local reset = Week.Reset()

  part.people = people
  first = max(1, min(first, #people - part.columns + 1))
  part.top:SetText(BN.Speak("Every boss has loot for each character once a week. Open again in %s: %s.", UI.GOLD .. BN.Tongue(BN.Long(reset - time())) .. "|r", When(reset)))

  for index, head in ipairs(part.heads) do
    local who = people[first + index - 1]

    head.who = who
    UI.Show(head, who)

    if who then
      local color, all = Color(who.class), 0

      for _, raid in ipairs(raids) do
        all = all + (Week.Count(who, raid) < #raid.bosses and 1 or 0)
      end

      BN.Verbatim(head.name, who.name)
      head.name:SetTextColor(color.r, color.g, color.b)
      head.under:SetText(who.at and BN.Speak("%d open", all) or "")
    end
  end

  UI.Show(part.back, #people > part.columns)
  UI.Show(part.on, #people > part.columns)
  part.back:Usable(first > 1)
  part.on:Usable(first + part.columns <= #people)

  for _, raid in ipairs(raids) do
    raid.tip = raid.gear and BN.Speak("%s: gear of item level %d on Normal.", raid.title, raid.gear) or nil
  end

  part.list:Set(#people > 0 and raids or {})
  part.empty:SetText(#people == 0 and "Characters from level 80 on are listed here, each of them after its first login with this addon." or #raids == 0 and "Ebonhold's addon hasn't told me its raids yet." or "")
  if part.siege then
    part.siege:Words(BN.Speak("Wintergrasp: %s", BN.Siege.Short()))
  end

  part.foot:SetText(#people > 0 and "A number says how many bosses are looted. Hold your mouse over it to see which ones." or "")
end

BN.Page({ name = "raids", title = "Raid Lockouts", plain = "all your characters", moo = 19, build = Build, refresh = Refresh,
  tip = "Which raid bosses each of your characters has looted this week, all of them next to each other, and when they're open again.",
  show = function()
    Week.Ask()
  end,
  parts = function()
    return { top = part.top, heads = part.heads, list = part.box, box = part.box, timer = BN.Countdown.Shown() and BN.Countdown.Frame() or nil }
  end })
