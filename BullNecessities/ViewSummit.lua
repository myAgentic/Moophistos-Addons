-- Redox's guide for after level 80, as the other side of Moovelong's page: at the top what to do right now, at the left the seven things that count, and at the right one of them with your own numbers. See
-- Summit.lua for where those come from.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Summit, Mint, Tree = BN.UI, BN.Summit, BN.Mint, BN.Tree
local ceil, max, min = math.ceil, math.max, math.min
local format = string.format

local SIDE, HIGH, EACH = 286, 282, 40   -- the list at the left: how wide, how high, and how high each line is
local ROWS, LINE = 6, 19                -- of the achievements
local ENOUGH = 16                       -- from this prestige on there's no limit

local view
local chosen                            -- the one that's shown at the right

-- 12,400,000 is "12.4M"
local function Big(number)
  if number < 1000000 then
    return BN.Number(number)
  end

  local text = string.gsub(format("%.1fM", number / 1000000), "%.0M", "M")

  return BN.opt.lang ~= "en" and (string.gsub(text, "%.", ",")) or text
end

local function Percent(number)
  return "+" .. BN.Number(number or 0) .. "%"
end

local function Portals()
  Summit.ToPortals()
  BN.CloseWindow()
end

local function Wait()
  return Tree.Asleep() and "Open your skill tree once, so that I can read it." or "Reading your skill tree..."
end

-- { key, title, status() = its words and whether it's done, text(), bar() = how much of it and the words on it, lines() = more words with your numbers, buttons = { words, run, tip }, ... }
local GOALS = {
  { "endless", "Open the Endless steps", status = function()
    local earned, needed = Summit.Ashes()

    if not earned then
      return Wait()
    end

    return earned >= needed and "They're open" or BN.Speak("%s of %s ashes", Big(earned), Big(needed)), earned >= needed
  end, text = function()
    local _, needed = Summit.Ashes()

    return BN.Speak("They're in the middle of the skill tree, they never end, and they're what you farm for. They open when your account has earned %s Soul Ashes in all. Achievements make every ash worth more, and "
      .. "the slayers are easy ones. Only demons and giants take a while.", needed and BN.Number(needed) or "215,000,000")
  end, bar = function()
    local earned, needed = Summit.Ashes()

    if earned then
      return min(1, earned / needed), BN.Speak("%s of %s", BN.Number(min(earned, needed)), BN.Number(needed))
    end
  end, list = true, buttons = { { "All achievements", function() BN.OpenPage("medals") end, "Moo's Medals: every achievement that brings more ashes, with a search, and a small list for your screen.", plain = true } } },
  { "prestige", "Get to your 16th prestige", status = function()
    local done = Mint.Done()

    return done >= ENOUGH and "Done" or BN.Speak("%d of %d", done, ENOUGH), done >= ENOUGH
  end, text = function()
    return "Until then a prestige only turns a part of your shards into Soul Essence, however many you have. From the 16th one on there's no limit any more."
  end, bar = function()
    local done = Mint.Done()

    return min(1, done / ENOUGH), BN.Speak("%d of %d", min(done, ENOUGH), ENOUGH)
  end, lines = function()
    return Mint.Words()
  end, buttons = { { "To the prestige", function()
    BN.Prestige.Turn(false)
    BN.OpenPage("prestige")
  end, "How far you are, what it brings, and what's worth doing before." }, { "Table of all 75", function()
    BN.Prestige.Turn(true)
    BN.OpenPage("prestige")
  end, "What each prestige takes and gives, and what's still missing for it." } } },
  { "hour", "Ten dungeons an hour", status = function()
    local count, most, wait = BN.Hour.Clock()

    if not count then
      return "From level 80 on"
    end

    return wait and BN.Speak("All %d done, the next one in %s", most, BN.Clock(wait)) or BN.Speak("%d of %d left", max(0, most - count), most), wait ~= nil
  end, text = function()
    return "For ashes and shards, every hour, on the highest Torment that you can clear. The ten are for all of your characters together. With the dungeon finder there are Orbs of Lost Memories on top."
  end, bar = function()
    local count, most = BN.Hour.Clock()

    if count then
      return min(1, count / most), BN.Speak("%d of %d", count, most)
    end
  end, buttons = { { "To the dungeons", function() BN.Hour.Go() end, "Opens the dungeon finder. It's on the Torment that you're on." } } },
  { "portals", "Demonic Portals in between", status = function()
    return BN.zone and BN.zone.id == 35 and "You're in the right place" or "Best in Loch Modan"
  end, text = function()
    return "The open world goes up to Torment X, and as long as you're still growing portals are the best source of Soul Shards. The best zone for them is Loch Modan: it's big, and most of it is water, where none "
      .. "ever opens, so they're easy to find. Four are open at any time. From about Torment XXVII on dungeons and raids pay more."
  end, buttons = { { "To the portals", Portals, "Moophisto leads you to Loch Modan, and there from one portal to the next." }, { "Moo's Portals", function() BN.OpenPage("portal") end,
    "All that are open on this continent." } } },
  { "raids", "Raids: wait for Torment XXX", status = function()
    local looted = Summit.Raids()

    return looted == 0 and "Nothing looted this week" or BN.Speak("%s looted this week", BN.Tongue(BN.Plural(looted, "boss", "bosses")))
  end, text = function()
    return "Each raid boss has loot for you only once a week. So keep your raids until you can clear them on Torment XXX, or until somebody carries you through."
  end, buttons = { { "Raid Lockouts", function() BN.OpenPage("raids") end, "What each of your characters has looted this week." } } },
  { "alts", "Then more characters", status = function()
    return BN.Speak("%s at level 80", BN.Tongue(BN.Plural(select(2, Summit.Raids()), "character")))
  end, text = function()
    return "Once you clear Torment XXX raids, build an army: all raids of the week with each of your characters, and the ten dungeons an hour. A Hunter is a good second one, because a simple Echo build is enough for him."
  end, buttons = { { "Farm alt build", function() BN.TomesFarm() end, "One for each class: Lifeburn first, and no tomes needed." }, { "The way to 80", function() BN.OpenPage("level", "way") end,
    "Moovelong, from level 1 to 80." } } },
  { "harvest", "Always: Endless Harvest", status = function()
    local one = Summit.Harvest()

    return one and (one.full and BN.Speak("Rank %d, that's all of it", one.rank) or one.locked and one.rank == 0 and "Opens with the Endless steps" or BN.Speak("Rank %d, next goal: %d", one.rank, one.to)) or Wait(),
      one and one.full
  end, text = function()
    return "This is what all of it is for, the rest comes by itself. It raises the ashes and the shards that you get, for good: a bit with each rank, and every tenth one doubles all of it. So save up, and buy ten "
      .. "ranks at a time."
  end, bar = function()
    local one = Summit.Harvest()

    if one and not one.full then
      return one.cost > 0 and min(1, one.have / one.cost) or 0, BN.Speak("%s of %s Soul Essence", BN.Number(one.have), BN.Number(one.cost))
    end
  end, lines = function()
    local one = Summit.Harvest()

    if not one then
      return
    end

    local now = one.rank > 0 and BN.Speak("Rank %d now: %s ashes, %s shards.", one.rank, Percent(one.ashes), Percent(one.shards)) or "You don't have a rank of it yet."

    if one.full then
      return now
    end

    local goal = UI.GOLD .. BN.Speak("Rank %d: %s ashes, %s shards.", one.to, Percent(one.ashes2), Percent(one.shards2)) .. "|r"
    local rest

    if one.locked then
      rest = UI.EMBER .. BN.Tongue("More ranks of it open with the Endless steps, at the last milestone of Soul Ashes.") .. "|r"
    elseif one.missing == 0 then
      rest = UI.GREEN .. BN.Tongue("You can pay all of it now.") .. "|r"
    elseif one.need == 0 and one.prestiges <= 1 then
      rest = UI.GREEN .. BN.Speak("%s essence is missing, and your shards make it with your next prestige.", BN.Number(one.missing)) .. "|r"
    elseif one.prestiges <= 1 then
      rest = BN.Speak("%s essence is missing: %s more shards until your next prestige.", BN.Number(one.missing), UI.EMBER .. BN.Number(one.need) .. "|r")
    else
      rest = BN.Speak("%s essence is missing. That takes %d prestiges, because each one has a limit until the 16th.", BN.Number(one.missing), one.prestiges)
    end

    return now, goal, rest
  end, buttons = { { "To the tree", function() BN.OpenPage("ash", "endless") end, "The Endless steps of your skill tree, to buy ranks of it." }, { "Calculator", function() BN.ShowCalc(Summit.HARVEST) end,
    "What any number of ranks costs, and how many Soul Shards that takes before you prestige." } } },
}

local function Goal()
  for _, goal in ipairs(GOALS) do
    if goal[1] == chosen then
      return goal
    end
  end

  -- the first milestone that's still open, or else what all of it is for
  for index = 1, 2 do
    if not select(2, GOALS[index].status()) then
      return GOALS[index]
    end
  end

  return GOALS[#GOALS]
end

-- an achievement was clicked: to the place for it, or into the game's own window
local function Lead(item)
  local spot = item.slayer and Summit.Spot(item.slayer)

  if spot and not item.done then
    BN.Lead.Begin(spot, item.name)
    BN.CloseWindow()
  elseif type(AchievementFrame_LoadUI) == "function" then
    BN.Call(AchievementFrame_LoadUI)
    BN.Call(_G.AchievementFrame_SelectAchievement, item.id)
  end
end

local function Left(goal)
  local row = view.goals[goal[1]]
  local words, done = goal.status()

  row.status:SetText(words)
  row.dot:SetVertexColor(done and 0.5 or 0.98, done and 0.85 or 0.72, done and 0.58 or 0.3)
end

local function Right(goal)
  local card = view.card
  local y = -36

  -- where there's room for it the words are larger
  for _, words in ipairs({ card.text, card.lines[1], card.lines[2], card.lines[3] }) do
    words:SetFontObject(MooSize.Font(goal.list and "GameFontHighlightSmall" or "GameFontHighlight"))
    words:SetJustifyH("LEFT")
  end

  card.title:SetText(goal[2])
  card.text:SetText(goal.text())
  y = y - ceil(card.text:GetHeight()) - 9

  local much, words

  if goal.bar then
    much, words = goal.bar()
  end

  UI.Show(card.bar, much)

  if much then
    card.bar:ClearAllPoints()
    card.bar:SetPoint("TOPLEFT", 12, y)
    card.bar:Set(much, words)
    y = y - 25
  end

  local lines = goal.lines and { goal.lines() } or {}

  for index, line in ipairs(card.lines) do
    UI.Show(line, lines[index])

    if lines[index] then
      line:SetText(lines[index])
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", 12, y)
      y = y - ceil(line:GetHeight()) - 6
    end
  end

  UI.Show(card.list, goal.list)

  if goal.list then
    local items = {}

    for _, one in ipairs(Summit.Bonuses()) do
      local slayer = one.slayer

      one.tipTitle = one.name
      one.tip = BN.Speak("%d%% more Soul Ashes from everything, for good.", one.gain) .. (slayer and slayer.where and "\n\n" .. (slayer.redox and BN.Speak("Redox: %s", BN.Tongue(slayer.where)) or BN.Speak(
        "Many of them close together: %s", BN.Tongue(slayer.where))) or "") .. (not one.done and slayer and slayer.zone and "\n\n" .. BN.Tongue("Click: Moophisto leads you there.") or "\n\n" .. BN.Tongue(
        "Click: shows it in the game's own window."))
      items[#items + 1] = one
    end

    -- as many lines as there's room for
    card.list:ClearAllPoints()
    card.list:SetPoint("TOPLEFT", 1, y)
    card.list:Rows(max(3, min(ROWS, math.floor((HIGH + y - (goal.buttons and 40 or 4)) / LINE))))
    card.list:Set(items, "The game doesn't tell me about achievements yet.")
  end

  for index, button in ipairs(card.pushes) do
    local one = goal.buttons and goal.buttons[index]

    button.action = one or nil
    UI.Show(button, one)

    if one then
      button:Words(one[1])
      button:Look(index == 1 and not one.plain and "main" or "plain")
    end
  end
end

function Summit.View(parent)
  view = CreateFrame("Frame", nil, parent)
  view:SetPoint("TOPLEFT")
  view:SetWidth(BN.WIDE)
  view:SetHeight(BN.HIGH)
  view.goals = {}

  local head = UI.Box(view, 0, 0, BN.WIDE, 62, 0.85, 0.55)

  view.now = head
  head.title = UI.Line(head, "GameFontNormalLarge", 12, -11, BN.WIDE - 180)
  head.words = UI.Line(head, "GameFontHighlightSmall", 12, -36, BN.WIDE - 180)
  head.go = UI.Button(head, "", BN.WIDE - 158, -17, 146, function(self) self.action[2]() end, "main", 28)

  local box = UI.Box(view, 0, -70, SIDE, HIGH)

  view.box = box

  for index, goal in ipairs(GOALS) do
    local row = CreateFrame("Button", nil, box)

    row:SetPoint("TOPLEFT", 1, -1 - (index - 1) * EACH)
    row:SetWidth(SIDE - 2)
    row:SetHeight(EACH)
    row.chosen = UI.Fill(row, 0.91, 0.6, 0.29, 0.16, "BORDER")
    row.dot = UI.Art(row, "Dot", 11, -9, 9, 9, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlight", 28, -6, SIDE - 40)
    row.name:SetText(goal[2])
    row.status = UI.Line(row, "GameFontHighlightSmall", 28, -23, SIDE - 40)
    row.status:SetTextColor(0.72, 0.67, 0.74)

    local lit = row:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.29, 0.1)
    lit:SetAllPoints()
    row:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      chosen = goal[1]
      BN.Changed()
    end)
    view.goals[goal[1]] = row
  end

  local wide = BN.WIDE - SIDE - 8
  local card = UI.Box(view, SIDE + 8, -70, wide, HIGH, 0.85, 0.4)

  view.card = card
  card.title = UI.Line(card, "GameFontNormalLarge", 12, -11, wide - 24)
  card.text = UI.Label(card, "GameFontHighlightSmall", 12, -36, wide - 24)
  card.bar = UI.Bar(card, 12, -100, wide - 24, 17, 0.62, 0.42, 0.16)
  card.lines = {}

  for index = 1, 3 do
    card.lines[index] = UI.Label(card, "GameFontHighlightSmall", 12, 0, wide - 24)
  end

  card.list = UI.List(card, 1, -150, wide - 2, ROWS, LINE, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 12, -4, 176)
    row.far = UI.Line(row, "GameFontHighlightSmall", 190, -4, 112, "RIGHT")
    row.gain = UI.Line(row, "GameFontNormalSmall", 306, -4, 36, "RIGHT")
  end, function(row, item)
    local lead = item.slayer and item.slayer.zone and not item.done

    BN.Verbatim(row.name, (item.done and UI.GREY or lead and UI.GOLD or UI.WHITE) .. item.name .. "|r")
    row.far:SetText(item.done and UI.GREEN .. BN.Tongue("done") .. "|r" or item.have and BN.Speak("%s of %s", BN.Number(item.have), BN.Number(item.need)) or "")
    row.gain:SetText((item.done and UI.GREY or UI.WHITE) .. format("+%d%%", item.gain) .. "|r")
  end, Lead)
  card.pushes = {}

  for index = 1, 2 do
    local button = UI.Button(card, "", 12 + (index - 1) * 150, -HIGH + 34, 142, function(self) self.action[2]() end, index == 1 and "main" or "plain", 24)

    UI.Tip(button, function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
    card.pushes[index] = button
  end

  view.back = UI.Button(view, "The way to 80", 0, -355, 130, function() BN.Level.Turn(false) end, "quiet", 20)
  view.sums = UI.Button(view, "Ebonhold's calculator", 136, -355, 150, function()
    UI.CodeBox("Ebonhold's calculator", "It works out what ranks of the skill tree cost. Ctrl+C copies the address, I can't open it from here.", Summit.CALCULATOR)
  end, "quiet", 20)
  view.by = UI.Line(view, "GameFontHighlightSmall", SIDE + 8, -360, wide, "RIGHT")
  view.by:SetTextColor(0.72, 0.67, 0.74)

  return view
end

-- The guide shows in Moovelong and in Moo's Goals, and it goes where somebody has just opened it
function Summit.Into(parent)
  if not view then
    Summit.View(parent)
  end

  if view:GetParent() ~= parent then
    MooSize.Under(view, parent)
    view:ClearAllPoints()
    view:SetPoint("TOPLEFT")
  end

  view:Show()

  return view
end

-- is it in this one right now?
function Summit.In(parent)
  return view ~= nil and view:GetParent() == parent
end

function Summit.Refresh()
  if not view or not view:IsVisible() then
    return
  end

  local now, goal = Summit.Now(), Goal()

  view.now.title:SetText(now.title)
  view.now.words:SetText(now.words)
  view.now.go.action = now.button
  view.now.go:Words(now.button[1])

  for _, one in ipairs(GOALS) do
    Left(one)
    UI.Show(view.goals[one[1]].chosen, one == goal)
  end

  Right(goal)
  view.by:SetText(BN.Speak("A guide by %s, with your own numbers", Summit.AUTHOR))
end

-- the part of the guide that a walkthrough points at
function Summit.Parts()
  return view and { now = view.now, goals = view.box, goal = view.card, calculator = view.sums } or {}
end

-- shows one of the seven: "endless", "prestige", "hour", "portals", "raids", "alts", "harvest"
function Summit.Choose(name)
  chosen = name
  BN.Changed()
end
