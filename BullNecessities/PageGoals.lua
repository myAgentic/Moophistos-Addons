-- Moo's Goals, a page with five sides. "Activities": what do you want to do, and the modules for it (Activity.lua). "Today": what do you want to earn, and the three best ways to it (Today.lua). "Am I ready?": how far players like you have got, and what you're still missing (Checkup.lua).
-- "After level 80": Redox's guide (ViewSummit.lua). "Prestige": what the next one takes and brings (PagePrestige.lua). The last two are in Moovelong and in Moo's Stable, too, for whoever looks for them there.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Checkup, Summit, Today = BN.UI, BN.Checkup, BN.Summit, BN.Today
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min

local WIDE, HIGH = BN.WIDE, 424
local TOP = 34                          -- where the page below the tabs begins
local SIDE, ROW = 214, 35               -- the list of goals: how wide it is, and how high one line
local LEFT = SIDE + 10                  -- where the right part begins
local MAIN = WIDE - LEFT
local WAY, GAP = 79, 5                  -- how high the box of a way is, and what's between two of them
local CARD, ITEM = 268, 27              -- "Am I ready?": the box at the left, and how high a line at the right is
local FIRST = 74                        -- and the box with what brings the most
local SOON = 6                          -- seconds after the login
local TABS = { { "do", "Activities", 96 }, { "today", "Today", 120 }, { "ready", "Am I ready?", 120 }, { "after", "After level 80", 130 }, { "prestige", "Prestige", 110 } }

local part = {}
local entered                           -- the side that it has got everything ready for

-- Activities

local function BuildDo(frame)
  part.tiles = BN.ActivityPage(frame, WIDE)
end

-- Today

local function BuildToday(frame)
  UI.Line(frame, "GameFontNormalLarge", 0, 0, 400):SetText("What do you want to earn?")

  part.goals = UI.List(frame, 0, -24, SIDE, #Today.GOALS - 1, ROW, function(row)
    row.icon = UI.Icon(row, 6, -5, ROW - 10)
    row.name = UI.Line(row, "GameFontHighlight", 38, -4, SIDE - 46)
    row.status = UI.Line(row, "GameFontHighlightSmall", 38, -21, SIDE - 46)
    MooSkin.Ink(row.status, "soft")
  end, function(row, item)
    row.icon:SetTexture("Interface\\Icons\\" .. item.goal[3])
    row.name:SetText(item.goal[2])
    row.status:SetText(item.status)
  end, function(item) Today.Pick(item.goal[1]) end)
  part.goals.still = true

  part.title = UI.Line(frame, "GameFontNormalLarge", LEFT, -24, MAIN)
  part.about = UI.Label(frame, "GameFontHighlightSmall", LEFT, -44, MAIN)
  MooSkin.Ink(part.about, "soft")
  part.ways = {}

  for index = 1, 3 do
    local box = UI.Box(frame, LEFT, -72 - (index - 1) * (WAY + GAP), MAIN, WAY, 0.85, 0.4)

    box.number = UI.Line(box, "GameFontNormalLarge", 10, -9, 20, "CENTER")
    box.number:SetText(index)
    MooSkin.Ink(box.number, "faint")
    box.done = UI.Art(box, "Tick", 12, -9, 16, 16, "OVERLAY")
    box.open = UI.Art(box, "Ring", 13, -11, 13, 13, "OVERLAY")
    box.title = UI.Line(box, "GameFontNormal", 38, -10, MAIN - 192)
    -- what it pays stands large, and what that means small below it
    box.rate = UI.Line(box, "GameFontNormalLarge", MAIN - 148, -8, 136, "RIGHT")
    box.hour = UI.Line(box, "GameFontHighlightSmall", MAIN - 148, -27, 136, "RIGHT")
    box.hour:SetText("an hour")
    MooSkin.Ink(box.hour, "soft")
    box.words = UI.Label(box, "GameFontHighlightSmall", 38, -29, MAIN - 196)
    MooSkin.Ink(box.words, "soft")
    box.go = UI.Button(box, "", MAIN - 148, -WAY + 32, 136, function(self) self.action[2]() end, "plain", 24)
    UI.Tip(box.go, function(self) return self.action and self.action[3] and self.action[1] end, function(self) return self.action and self.action[3] end)
    UI.Tip(box, function(self) return self.way and self.way.rate and "What it has paid you" end, function(self)
      local way = self.way

      return way and way.rate and BN.Speak("%s, on %s. That's from your own runs: I count along while you play, and what's a few hours old counts less, because you get stronger.", way.rate, way.torment)
    end)
    part.ways[index] = box
  end

  local y = -72 - 3 * (WAY + GAP) - 2

  part.more = UI.Label(frame, "GameFontHighlightSmall", LEFT + 12, y - 2, MAIN - 172)
  part.moreGo = UI.Button(frame, "", WIDE - 148, y, 136, function(self) self.action[2]() end, "plain", 24)
  part.measured = UI.Label(frame, "GameFontHighlightSmall", LEFT + 12, -HIGH + TOP + 31, MAIN - 24)
  MooSkin.Ink(part.measured, "faint")
  part.pin = UI.Tick(frame, "Keep this goal on my screen", 6, -HIGH + TOP + 54, SIDE - 6, function(on) Today.PinIt(on and Today.Goal() or nil) end)
  UI.Tip(part.pin, "Keep this goal on my screen", "It stands on the sign next to Moophisto, with what comes next and how far you are. In a fight it's gone, and also while he leads you somewhere. One goal at a time.")
  part.ask = UI.Tick(frame, "Ask me this when I log in", 6, -HIGH + TOP + 33, SIDE - 6, function(on) BN.opt.askgoal = on end)
end

local function RefreshToday()
  local list, now = {}, Today.Goal()

  for index, goal in ipairs(Today.List()) do
    list[index] = { goal = goal, status = goal.status() }
    part.goals.selected = goal == now and list[index] or part.goals.selected
  end

  part.goals:Set(list, "")

  local ways, more = Today.Ways(now)

  part.title:SetText(now[2])
  part.about:SetText(now[4])

  -- the golden button is for the first one that isn't done yet
  local first

  for _, way in ipairs(ways) do
    first = first or not way.done and way or nil
  end

  for index, box in ipairs(part.ways) do
    local way = ways[index]

    box.way = way
    UI.Show(box, way)

    if way then
      box.title:SetText(now.steps and BN.Speak("Step %d: %s", index, BN.Tongue(way.title)) or way.title)
      box.words:SetText(way.words)
      box.rate:SetText(way.much or "")
      UI.Show(box.hour, way.much)
      UI.Show(box.done, way.done)
      -- the numbers are a ranking, but some goals go one step after the other, and then they're a list to tick off
      UI.Show(box.number, not way.done and not now.steps)
      UI.Show(box.open, not way.done and now.steps)
      box.go.action = way.button
      UI.Show(box.go, way.button)

      if way.button then
        box.go:Words(way.button[1])
        box.go:Look(way == first and "main" or "plain")
      end
    end
  end

  UI.Show(part.more, more)
  UI.Show(part.moreGo, more and more.button)

  if more then
    part.more:SetText(more.words)
    part.moreGo.action = more.button

    if more.button then
      part.moreGo:Words(more.button[1])
    end
  end

  local measured = Today.Measured(now)

  part.measured:SetText(not now.what and "" or measured > 1 and "That's what each of them has paid you per hour so far. The best one is on top." or "I count what each of them pays you while you play, and then the best one stands on top.")
  part.ask:Set(BN.opt.askgoal)
  UI.Show(part.pin, Today.CanPin(now))
  part.pin:Set(Today.IsPinned(now))
end

-- Am I ready?

local function BuildReady(frame)
  local box = UI.Box(frame, 0, 0, CARD, HIGH - TOP - 6, 0.85, 0.5)

  part.card = box
  box.now = UI.Line(box, "GameFontHighlightSmall", 12, -10, CARD - 24)
  box.now:SetText("Right now")
  MooSkin.Ink(box.now, "soft")
  box.title = UI.Label(box, "GameFontNormalLarge", 12, -28, CARD - 24)
  box.title:SetTextColor(1, 1, 1)
  box.words = UI.Label(box, "GameFontHighlightSmall", 12, -48, CARD - 24)
  MooSkin.Ink(box.words, "soft")
  box.line = MooSkin.Fill(box:CreateTexture(nil, "ARTWORK"), "line")
  box.line:SetWidth(CARD - 24)
  MooSkin.Hair(box.line, true)
  box.next = UI.Label(box, "GameFontNormal", 12, -160, CARD - 24)
  box.next:SetTextColor(1, 1, 1)
  box.note = UI.Label(box, "GameFontHighlightSmall", 12, -260, CARD - 24)
  MooSkin.Ink(box.note, "faint")
  box.bars = {}

  for index = 1, 3 do
    box.bars[index] = Summit.Meter(box, 12, 0, CARD - 24)
  end

  -- what else there is to say about it, where the card only has room for the short words
  UI.Tip(box, function() return box.more and box.title.says end, function() return box.more end)
  box:EnableMouse(true)

  -- what's below these makes room for them
  box.title.airy, box.words.airy = true, true
  box.note:SetJustifyV("TOP")

  box.go = UI.Button(box, "Builds of stronger players", 12, -(HIGH - TOP - 6) + 36, CARD - 24, function() BN.OpenPage("tomes", "others") end, "plain", 24)
  UI.Tip(box.go, "Builds of stronger players", "By the Tomes has what they play: the best ones stand on top, with their Echoes, talents, gear and affixes.")

  local x = CARD + 10

  -- what brings the most right now, with one big button
  local first = UI.Box(frame, x, 0, WIDE - x, FIRST, 0.85, 0.5)

  part.first = first
  first.under = UI.Line(first, "GameFontHighlightSmall", 12, -9, 200)
  MooSkin.Ink(first.under, "goldink")
  first.title = UI.Line(first, "GameFontNormalLarge", 12, -22, WIDE - x - 24)
  first.words = UI.Label(first, "GameFontHighlightSmall", 12, -44, WIDE - x - 164)
  MooSkin.Ink(first.words, "soft")
  first.go = UI.Button(first, "", WIDE - x - 140, -36, 128, function(self) self.action[2]() end, "main", 28)
  first:EnableMouse(true)
  UI.Tip(first, function() return part.top and part.top.title or "" end, function() return part.top and part.top.tip or "" end)

  part.sum = UI.Line(frame, "GameFontNormal", x + 2, -FIRST - 11, WIDE - x - 4)
  part.list = UI.List(frame, x, -FIRST - 30, WIDE - x, 9, ITEM, function(row)
    row.ring = UI.Art(row, "Ring", 12, -9, 9, 9, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlight", 30, -6, 96)
    row.words = UI.Line(row, "GameFontHighlightSmall", 130, -8, WIDE - x - 130 - 102)
    MooSkin.Ink(row.words, "soft")
    row.go = UI.Button(row, "", WIDE - x - 96, -3, 84, function(self) self.action[2]() end, "plain", 21)
  end, function(row, item)
    -- a full ring has something to do, a faint one is what I can't see yet
    MooSkin.Fill(row.ring, item.state == "todo" and "ink" or "faint")
    row.name:SetText(item.title)
    row.words:SetText(item.words)
    row.go.action = item.button
    UI.Show(row.go, item.button)

    if item.button then
      row.go:Words(item.button[1])
    end
  end)

  -- what's in order only gets its name
  part.fine = UI.Label(frame, "GameFontHighlightSmall", x + 30, -300, WIDE - x - 42)
  MooSkin.Ink(part.fine, "soft")
  part.fineDot = UI.Art(frame, "Tick", x + 11, -300, 12, 12, "OVERLAY")
  part.fine.airy = true
end

local function RefreshReady()
  local box, first = part.card, part.first
  local list, good, of, reach = Checkup.Look()
  local title, words, more = Checkup.Verdict(reach)
  local steps = Checkup.Steps(reach)
  local todo, fine, y = {}, {}, -28

  for _, one in ipairs(list) do
    one.tipTitle = one.title

    if one.state == "good" then
      fine[#fine + 1] = BN.Tongue(one.title)
    else
      todo[#todo + 1] = one
    end
  end

  part.top = todo[1]
  first.under:SetText(todo[1] and "Do this first" or "")
  first.title:SetText(todo[1] and todo[1].title or "Everything's fine!")
  first.words:SetText(todo[1] and todo[1].words or "Nothing is missing on your character. Now it's gear, prestige and practice.")
  -- for some of it there's no page: then the words have to do
  first.go.action = todo[1] and todo[1].button or not todo[1] and { "Open the finder", function() BN.Hour.Go() end } or nil
  UI.Show(first.go, first.go.action)

  if first.go.action then
    first.go:Words(first.go.action[1])
  end

  table.remove(todo, 1)
  part.list:Set(todo, "")
  part.sum:SetText(todo[1] and "After that" or "")
  UI.Show(part.fine, fine[1])
  UI.Show(part.fineDot, fine[1])
  part.fine:SetText(BN.Speak("That's fine already: %s", table.concat(fine, ", ")))

  local low = -FIRST - 30 - min(#todo, 9) * ITEM - 12

  part.fine:ClearAllPoints()
  part.fine:SetPoint("TOPLEFT", CARD + 40, low)
  part.fineDot:ClearAllPoints()
  part.fineDot:SetPoint("TOPLEFT", CARD + 21, low)
  box.more = more
  box.title:SetText(title)
  y = y - ceil(box.title:GetHeight()) - 8
  box.words:SetText(words)
  box.words:ClearAllPoints()
  box.words:SetPoint("TOPLEFT", 12, y)
  y = y - ceil(box.words:GetHeight()) - 16
  UI.Show(box.next, steps)
  UI.Show(box.note, steps)
  UI.Show(box.line, steps)
  box.line:ClearAllPoints()
  box.line:SetPoint("TOPLEFT", 12, y)
  y = y - 16

  for index, bar in ipairs(box.bars) do
    UI.Show(bar, steps)

    if steps then
      local one = steps[index]
      local enough = one[2] >= one[3]

      bar:ClearAllPoints()
      bar:SetPoint("TOPLEFT", 12, y - 28 - (index - 1) * 34)
      bar:Set(one[3] > 0 and one[2] / one[3] or 1, BN.Speak(enough and "%s, enough" or "%s of %s", BN.Number(one[2]), BN.Number(one[3])), one[1])
    end
  end

  if steps then
    box.next:SetText(BN.Speak("What Torment %s takes", MooLadder.Roman(steps.torment)))
    box.next:ClearAllPoints()
    box.next:SetPoint("TOPLEFT", 12, y)
    box.note:SetText(BN.Speak("Full bars are what half of the %d players have who play there. Some got there with less.", steps.count))
    box.note:ClearAllPoints()
    y = y - 28 - #box.bars * 34
    box.note:SetPoint("TOPLEFT", 12, y)
    -- it ends above the button
    box.note:SetHeight(max(24, min(40, HIGH - TOP - 48 + y)))
  end
end

-- The page

local function Holder(frame, y)
  local holder = CreateFrame("Frame", nil, frame)

  holder:SetPoint("TOPLEFT", 0, y)
  holder:SetWidth(WIDE)
  holder:SetHeight(HIGH + y)

  return holder
end

local function Build(frame)
  part.frame = frame
  part.tabs = UI.Choice(frame, 0, 0, TABS, Today.Side, function(name) Today.Turn(name) end, 24, true)
  part["do"] = Holder(frame, -TOP)
  BuildDo(part["do"])
  part.today, part.ready, part.after, part.prestige = Holder(frame, -TOP), Holder(frame, -TOP), Holder(frame, -TOP), Holder(frame, -TOP)
  BuildToday(part.today)
  BuildReady(part.ready)
  part.gone = UI.Label(frame, "GameFontHighlight", 100, -160, WIDE - 200, "CENTER")
  part.gone:SetText("You have this open in another window right now.")
  part.back = UI.Button(frame, "Show it here", WIDE / 2 - 80, -190, 160, function() entered = nil end, "plain", 24)
end

-- what a side needs before it can show
local function Enter(name)
  if name == "prestige" then
    BN.Prestige.Show(part.prestige)
  elseif name == "after" then
    Summit.Into(part.after)
  elseif name == "ready" then
    Checkup.Forget()
    BN.Tree.Wake()
  end

  if name == "today" or name == "after" then
    BN.Tree.Wake()
    BN.AskDungeonHour()
    BN.Week.Ask()
    BN.Call(BN.Part("PrestigeService", "RequestPrestigeData"))
  end
end

local function Refresh()
  local name = Today.Side()

  if entered ~= name then
    entered = name
    Enter(name)
  end

  part.tabs:Refresh()

  for _, one in ipairs(TABS) do
    UI.Show(part[one[1]], one[1] == name)
  end

  -- one quiet line for those who had this addon before there were activities
  BN.HeadLine(name ~= "do" and not BN.Activity.Chosen() and "New in 2.0: Activities" or "")

  if name == "do" then
    part.tiles:Refresh()
  elseif name == "today" then
    RefreshToday()
  elseif name == "ready" then
    RefreshReady()
  elseif name == "after" then
    Summit.Refresh()
  else
    BN.Prestige.Refresh()
  end

  -- these two can be in another window meanwhile
  local gone = name == "after" and not Summit.In(part.after) or name == "prestige" and not BN.Prestige.In(part.prestige)

  UI.Show(part.gone, gone)
  UI.Show(part.back, gone)
end

BN.Page({ name = "goals", title = "Moo's Goals", plain = "what to do today", moo = 27, behind = "school", big = { WIDE + 28, HIGH + 58 },
  tip = "What do you want to earn? The three best ways to ashes, shards, gold and more, with your own numbers. Whether you're ready for the next Torment, what you're still missing, and the guide for after level 80.",
  build = Build, refresh = Refresh, at = function() return Today.Side() end, show = function(more)
    entered = nil

    for _, one in ipairs(TABS) do
      if more == one[1] then
        Today.Turn(more)
      end
    end

    for _, goal in ipairs(Today.GOALS) do
      if more == goal[1] then
        Today.Pick(more)
      end
    end
  end, parts = function()
    local name = Today.Side()
    local parts = { tabs = part.tabs and part.tabs.buttons }

    if name == "do" then
      parts.tiles = part.tiles and part.tiles.tiles
    elseif name == "today" then
      parts.goals, parts.ways, parts.first, parts.more, parts.ask = part.goals, part.ways, part.ways and part.ways[1], part.moreGo, part.ask
      parts.pin = part.pin
    elseif name == "ready" then
      parts.card, parts.list, parts.top, parts.fine = part.card, part.list, part.first, part.fine
    elseif name == "after" then
      local after = Summit.Parts()

      parts.now80, parts.goals80, parts.goal80 = after.now, after.goals, after.goal
    end

    return name == "prestige" and setmetatable(parts, { __index = BN.Prestige.Parts() }) or parts
  end })

-- The question when you log in, for whoever wants it

local asked

BN.Start(function()
  local since = GetTime()

  BN.Every(1, function()
    if asked or not BN.opt.askgoal or not BN.Switch.On("goals") or BN.Traveling() or GetTime() - since < SOON then
      return
    end

    asked = true

    if not UnitAffectingCombat("player") and not BN.PageOpen("goals") and not BN.opt.first then
      BN.OpenPage("goals", "today")
    end
  end)
end)
