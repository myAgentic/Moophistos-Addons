-- The page with the groups for the world bosses: your Torment, the list, your own group and who wants to join it. And the pop-up
-- for somebody who wants to join. What happens behind it is in Group.lua and Torment.lua.

local _, FF = ...

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local ROWS, LINE = 6, 28                -- groups that show at once, and the height of one
local ASKING = 2                        -- requests that show at once
local JOIN, SMALL = 62, 60              -- widths of the small buttons
local SIZES = { 5, 10, 15, 20, 25, 30, 40 }
local WAIT = 60                         -- seconds that the pop-up stays
local GREEN, ORANGE, GREY, GOLD, RED = "|cff60e070", "|cffffb040", "|cff8a8a8a", "|cffffd100", "|cffff5545"

local page, request
local picked                            -- the level on the slider, while it isn't yours
local first = 1                         -- the first group that shows
local choice, size, open = nil, 40, false  -- for your own group
local setting = false                   -- the slider moves by itself, not by your hand

-- tip: a title and a line for the tooltip, if it needs one
local function Small(parent, text, x, y, width, onClick, tip)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(20)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(text)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(_, which)
    onClick(which == "RightButton" and -1 or 1)
    FF.Refresh()
  end)

  if tip then
    button:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText(tip[1])
      GameTooltip:AddLine(tip[2], 1, 1, 1, 1)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  return button
end

local function Enable(button, on)
  if on then
    button:Enable()
  else
    button:Disable()
  end
end

function FF.GroupsTitle()
  local count = #FF.Groups()

  return count > 0 and format("Boss groups (%d)", count) or "Boss groups"
end

-- your Torment

-- what the button does: the level on the slider, or the way to Normal and back
local function Wanted()
  local now = FF.Tier()

  if picked and picked ~= now then
    return picked
  elseif now and now > 1 then
    return 1
  end

  return now and FF.LastTier() or nil
end

local function RefreshTorment()
  local now, wanted = FF.Tier(), Wanted()
  local blocked = FF.TierBlocked()
  local plan = FF.Plan()
  local locked = wanted and FF.TierLocked(wanted)
  local text

  if picked == now then
    picked = nil
  end

  setting = true
  page.slider:SetMinMaxValues(1, FF.TopTier())
  page.slider:SetValue(picked or now or 1)
  setting = false
  page.level:SetText((picked and GOLD or now and now > 1 and RED or "") .. FF.TierName(picked or now) .. ((picked or now and now > 1)
    and "|r" or ""))
  page.switch:SetText(plan and "Cancel" or not wanted and "You're in Normal" or not picked and now == 1
    and "Back to " .. FF.TierName(wanted) or "Switch to " .. FF.TierName(wanted))
  Enable(page.switch, plan or wanted and not locked)

  if plan then
    text = GOLD .. plan .. "|r"
  elseif not FF.HasTorment() then
    text = GREY .. "Your Torment level can't be read, Ebonhold's own addon isn't loaded.|r"
  elseif not now then
    text = GREY .. "Asking the server for your Torment level...|r"
  elseif locked then
    text = ORANGE .. locked .. "|r"
  elseif wanted and blocked and (picked or now > 1) then
    text = ORANGE .. blocked .. "|r"
  elseif now > 1 then
    text = ORANGE .. format("The bosses are only there in Normal, and you're in %s.|r", FF.TierName(now))
  else
    text = "You're in Normal. That's the only level with the bosses."
  end

  page.torment:SetText(text)
end

-- the list

local function State(group)
  local asked = FF.AskedFor(group.name)
  local tier = FF.Tier()

  if group.dead then
    return "Dead", false
  elseif asked == "asked" then
    return "Cancel", true
  elseif asked then
    return "Invited", false
  elseif group.members >= group.max then
    return "Full", false
  elseif tier and group.tier and tier ~= group.tier then
    return "Switch", true
  end

  return "Join", not FF.Grouped()
end

local function FillGroup(row, group)
  row.group = group

  if not group then
    row:Hide()
    return
  end

  local tier = FF.Tier()
  local label, on = State(group)
  local other = tier and group.tier and tier ~= group.tier

  row.left:SetText(group.place.name .. (FF.Looted(group.place) and GREEN .. " looted|r" or ""))
  row.right:SetText(FF.BossWord(group.place.id))
  row.below:SetText(format("%s, %d of %d%s%s", group.name, group.members, group.max, group.open and ", everybody gets in" or "",
    group.tier and ", " .. (other and ORANGE or "") .. FF.TierName(group.tier) .. (group.tier > 1 and ", he isn't there" or "")
      .. (other and "|r" or "") or ""))
  row.join:SetText(label)
  Enable(row.join, on)
  row:Show()
end

local function RefreshList()
  local groups = FF.Groups()

  first = max(1, min(first, #groups - ROWS + 1))

  for index = 1, ROWS do
    FillGroup(page.rows[index], groups[first + index - 1])
  end

  page.count:SetText(#groups > ROWS and format("%d to %d of %d, scroll with the mouse wheel", first, first + ROWS - 1, #groups) or "")

  if groups[1] then
    page.none:Hide()
  else
    page.none:Show()
  end
end

local function TipGroup(row)
  local group = row.group

  if not group then
    return
  end

  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:SetText(format("%s's group for %s", group.name, group.place.name))
  GameTooltip:AddLine(format("%d of %d players, on the list for %s.", group.members, group.max, FF.Span(GetTime() - group.since)), 1, 1, 1)

  if group.tier then
    local tier = FF.Tier()

    GameTooltip:AddLine("Plays in " .. FF.TierName(group.tier) .. (tier and tier ~= group.tier
      and ", you are in " .. FF.TierName(tier) .. ". You have to switch before you can join." or "."), 1, 0.7, 0.25, 1)
  end

  GameTooltip:AddLine(FF.Where(group.place), 1, 1, 1)
  FF.TipBoss(GameTooltip, group.place.id)
  FF.TipTravel(GameTooltip, group.place)
  GameTooltip:AddLine("Click for the arrow to the boss, Ctrl+click to travel close to him.", 0.5, 0.84, 1, 1)
  GameTooltip:Show()
end

-- your own group

-- the one after it in a list, or with -1 the one before it, round and round
local function Next(list, value, step)
  for index, one in ipairs(list) do
    if one == value then
      return list[(index - 1 + step) % #list + 1]
    end
  end

  return list[1]
end

-- the boss that is there, or comes back first, and that you haven't looted
local function Suggest()
  local best, rank

  for _, place in ipairs(FF.Bosses()) do
    local state, seconds = FF.BossState(place.id)
    local score = (FF.Looted(place) and 1e6 or 0) + (place.zone == FF.zone and -1e5 or 0)
      + (state == "there" and 0 or state == "due" and 60 or state == "back" and 120 + seconds or 5e4)

    if not rank or score < rank then
      best, rank = place, score
    end
  end

  return best
end

local function Changed()
  if FF.MyGroup() then
    FF.ChangeGroup(choice, size, open)
  end
end

local function RefreshMine()
  local mine = FF.MyGroup()
  local requests = FF.Requests()

  if mine then
    choice, size, open = mine.place, mine.max, mine.open
  end

  choice = choice or Suggest()
  page.boss:SetText(choice.name)
  page.size:SetText(format("Up to %d players", size))
  page.open:SetText(open and "Everybody gets in" or "I decide who gets in")
  page.list:SetText(mine and "Off the list" or "Look for players")
  page.mine:SetText(mine and format("%s%d of %d|r, on the list for %s.%s", GREEN, FF.Members(), mine.max, FF.Span(GetTime()
    - mine.since), not requests[1] and " Nobody is waiting." or "") or FF.Grouped() and "Puts your group on everybody's list."
    or "Puts you on everybody's list. You lead the group.")

  for index = 1, ASKING do
    local row, one = page.asking[index], requests[index]

    row.name = one and one.name

    if one then
      row.text:SetText(FF.Applicant(one))
      row:Show()
    else
      row:Hide()
    end
  end

  page.more:SetText(#requests > ASKING and format("and %d more", #requests - ASKING) or "")
end

function FF.RefreshGroups()
  RefreshTorment()
  RefreshList()
  RefreshMine()
  page.role:SetText("You join as: " .. select(2, FF.Role()))
end

-- building it

local function BuildTorment(y)
  local ui = FF.ui
  local slider = CreateFrame("Slider", nil, page)

  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, 120):SetText("YOUR TORMENT")
  page.level = ui.Text(page, "GameFontHighlightSmall", ui.PAD + 110, y, 90, "RIGHT")
  slider:SetPoint("TOPLEFT", ui.PAD, y - 15)
  slider:SetWidth(200)
  slider:SetHeight(17)
  slider:SetOrientation("HORIZONTAL")
  slider:SetBackdrop({ bgFile = "Interface\\Buttons\\UI-SliderBar-Background", edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
    tile = true, tileSize = 8, edgeSize = 8, insets = { left = 3, right = 3, top = 6, bottom = 6 } })
  slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
  slider:SetMinMaxValues(1, FF.TopTier())
  slider:SetValueStep(1)
  slider:SetValue(1)
  slider:SetScript("OnValueChanged", function(_, value)
    if not setting then
      picked = floor(value + 0.5)
      FF.Refresh()
    end
  end)
  slider:EnableMouse(true)
  slider:EnableMouseWheel(true)
  slider:SetScript("OnMouseWheel", function(self, delta)
    self:SetValue(max(1, min(FF.TopTier(), floor(self:GetValue() + 0.5) + delta)))
  end)
  slider:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Your Torment level")
    GameTooltip:AddLine("Slide it, then press the button. The server only lets you switch in an inn or a capital city.", 1, 1, 1, 1)
    GameTooltip:AddLine("Players can only be in a group with others of the same level.", 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  slider:SetScript("OnLeave", function() GameTooltip:Hide() end)
  page.slider = slider
  page.switch = Small(page, "", ui.PAD + 206, y - 13, 134, function()
    if FF.Plan() then
      FF.DropPlan()
      return
    end

    local wanted = Wanted()
    local done, why = FF.SetTier(wanted)

    FF.Say(done and "switching to %s." or "%s", done and FF.TierName(wanted) or why)
  end)
  page.torment = ui.Text(page, "GameFontHighlightSmall", ui.PAD, y - 34, ui.INNER)
end

local function Scroll(_, delta)
  first = first - delta
  FF.Refresh()
end

local function GroupRow(y)
  local ui = FF.ui
  local row = CreateFrame("Button", nil, page)
  local lit = row:CreateTexture(nil, "HIGHLIGHT")

  row:SetPoint("TOPLEFT", ui.PAD - 4, y)
  row:SetWidth(ui.INNER + 8)
  row:SetHeight(LINE - 1)
  row.left = ui.Text(row, "GameFontHighlightSmall", 4, -1, ui.INNER - JOIN - 106)
  row.right = ui.Text(row, "GameFontDisableSmall", ui.INNER - JOIN - 100, -1, 100, "RIGHT")
  row.below = ui.Text(row, "GameFontDisableSmall", 4, -14, ui.INNER - JOIN - 6)
  lit:SetTexture(0.45, 0.78, 0.95, 0.15)
  lit:SetAllPoints()
  row.join = Small(row, "Join", ui.INNER - JOIN + 4, -3, JOIN, function()
    if FF.AskedFor(row.group.name) == "asked" then
      FF.CancelJoin(row.group.name)
    else
      FF.Join(row.group.name)
    end
  end)
  row:RegisterForClicks("LeftButtonUp")
  row:EnableMouseWheel(true)
  row:SetScript("OnMouseWheel", Scroll)
  row:SetScript("OnClick", function()
    FF.PickPlace(row.group.place, "LeftButton")
    FF.Refresh()
  end)
  row:SetScript("OnEnter", TipGroup)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function AskingRow(y)
  local ui = FF.ui
  local row = CreateFrame("Frame", nil, page)

  row:SetPoint("TOPLEFT", ui.PAD, y)
  row:SetWidth(ui.INNER)
  row:SetHeight(20)
  row.text = ui.Text(row, "GameFontHighlightSmall", 0, -4, ui.INNER - 2 * SMALL - 8)
  Small(row, "Accept", ui.INNER - 2 * SMALL - 4, 0, SMALL, function() FF.Accept(row.name) end)
  Small(row, "Decline", ui.INNER - SMALL, 0, SMALL, function() FF.Decline(row.name) end)

  return row
end

function FF.BuildGroups(parent, y)
  local ui = FF.ui
  local half = (ui.INNER - 6) / 2
  local right = ui.PAD + half + 6

  page = parent
  page.rows, page.asking = {}, {}
  BuildTorment(y)

  y = y - 54
  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, 200):SetText("GROUPS THAT LOOK FOR PLAYERS")
  page.role = ui.Text(page, "GameFontHighlightSmall", 0, 0, 130, "RIGHT")

  local role = CreateFrame("Button", nil, page)

  role:SetPoint("TOPLEFT", ui.PAD + ui.INNER - 130, y)
  role:SetWidth(130)
  role:SetHeight(13)
  page.role:ClearAllPoints()
  page.role:SetPoint("TOPLEFT", role)
  page.role:SetTextColor(0.5, 0.84, 1)
  role:SetScript("OnClick", function()
    FF.NextRole()
    FF.Refresh()
  end)
  role:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("What you tell the leader when you ask to join")
    GameTooltip:AddLine("Click to change it.", 0.5, 0.84, 1)
    GameTooltip:Show()
  end)
  role:SetScript("OnLeave", function() GameTooltip:Hide() end)

  for index = 1, ROWS do
    page.rows[index] = GroupRow(y - 14 - (index - 1) * LINE)
  end

  page.none = ui.Text(page, "GameFontDisableSmall", ui.PAD, y - 16, ui.INNER)
  page.none:SetText("None right now. Start one below, everybody with version 2.0 sees it.")
  y = y - 14 - ROWS * LINE
  page.count = ui.Text(page, "GameFontDisableSmall", ui.PAD, y, ui.INNER)

  y = y - 20
  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, ui.INNER):SetText("YOUR GROUP")
  page.boss = Small(page, "", ui.PAD, y - 15, 200, function(step)
    choice = Next(FF.Bosses(), choice, step)
    Changed()
  end, { "The boss your group is for", "Click for the next one, right-click for the one before." })
  page.size = Small(page, "", ui.PAD + 206, y - 15, 134, function(step)
    size = Next(SIZES, size, step)
    Changed()
  end, { "How many players there is room for", "Click for the next size, right-click for the one before. From the sixth player on the "
    .. "addon turns your party into a raid." })
  page.open = Small(page, "", ui.PAD, y - 37, half, function()
    open = not open
    Changed()
  end, { "Who gets in", "Either you get a pop-up with Accept and Decline for everybody who asks, or everybody is invited at once." })
  page.list = Small(page, "", right, y - 37, half, function()
    if FF.MyGroup() then
      FF.Unlist("your group is off the list.")
    else
      FF.ListGroup(choice, size, open)
    end
  end)
  page.mine = ui.Text(page, "GameFontHighlightSmall", ui.PAD, y - 61, ui.INNER)

  for index = 1, ASKING do
    page.asking[index] = AskingRow(y - 77 - (index - 1) * 21)
  end

  page.more = ui.Text(page, "GameFontDisableSmall", ui.PAD, y - 77 - ASKING * 21, ui.INNER)
end

-- the pop-up for the one who leads, when the page isn't open

local function BuildRequest()
  local ui = FF.ui

  request = CreateFrame("Frame", "FrostveilFinderRequest", UIParent)
  request:SetWidth(310)
  request:SetHeight(90)
  request:SetPoint("TOP", UIParent, "TOP", 0, -12)
  request:SetFrameStrata("HIGH")
  request:EnableMouse(true)
  FF.Background(request, 0.92)
  request.head = ui.Text(request, "GameFontNormal", 12, -9, 286)
  request.body = ui.Text(request, "GameFontHighlightSmall", 12, -26, 286)
  request.note = ui.Text(request, "GameFontDisableSmall", 12, -40, 286)
  request.accept = Small(request, "Accept", 12, -60, 139, function() FF.Accept(request.name) end)
  request.decline = Small(request, "Decline", 159, -60, 139, function() FF.Decline(request.name) end)
  request:SetScript("OnUpdate", function(_, elapsed)
    request.left = request.left - elapsed

    if request.left <= 0 or FF.GroupsOpen() then
      request:Hide()
    end
  end)
  request:Hide()
end

-- shows who waits the longest, or nobody
function FF.ShowRequest()
  local one, mine = FF.Requests()[1], FF.MyGroup()

  if not one or not mine or FF.GroupsOpen() then
    if request then
      request:Hide()
    end

    return
  end

  if not request then
    BuildRequest()
  end

  request.name, request.left = one.name, WAIT
  request.head:SetText(one.name .. " wants to join your group")
  request.body:SetText(FF.Applicant(one))
  request.note:SetText(format("For %s, %d of %d so far.", mine.place.name, FF.Members(), mine.max))
  request:Show()
end
