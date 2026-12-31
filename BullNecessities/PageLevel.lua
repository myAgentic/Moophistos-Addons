-- The page Moovelong: the road to level 80 at the left, what comes next, and the Spirit Healer's contracts.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Level, Healer, Tree = BN.UI, BN.Level, BN.Healer, BN.Tree
local format = string.format

local ROAD, SIDE = 244, 398
local ROWS, HIGH = 6, 21

local START = { "Start Moovelong", function()
  Level.Begin()
  BN.CloseWindow()
end, "The pointer shows what comes next, and it goes on from where you are. You can stop and come back whenever you like." }

local page = { name = "level", title = "Moovelong", plain = "level 1 to 80", moo = 2, hat = "HatLevel", tip =
  "From level 1 to 80, with up to 400% contract bonus on the way. There's always one thing to do next, and Moophisto points to it." }

local part = { steps = {}, extras = {} }
local turned                            -- the other side of the page, Redox's guide for after level 80. nil: whatever fits your level.

page.running = Level.On

local function Card(frame)
  local card = UI.Box(frame, ROAD + 10, 0, SIDE, 104, 0.85, 0.55)

  part.card = card

  part.title = UI.Line(card, "GameFontNormalLarge", 12, -11, SIDE - 24)
  part.line = UI.Line(card, "GameFontHighlight", 12, -33, SIDE - 24)
  part.note = UI.Label(card, "GameFontHighlightSmall", 12, -51, SIDE - 24)
  part.one = UI.Button(card, "", 12, -74, 120, function(self) self.action[2]() end, "main", 22)
  part.two = UI.Button(card, "", 138, -74, 100, function(self) self.action[2]() end, "plain", 22)
  part.skip = UI.Button(card, "Skip this", SIDE - 104, -74, 92, function() Level.Skip() end, "quiet", 22)
  UI.Tip(part.skip, "Skip this", "Goes on with what comes after it. The road at the left brings a step back.")

  for _, button in ipairs({ part.one, part.two }) do
    UI.Tip(button, function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
  end
end

-- a step of the road that has been left out comes back with a click
local function Back(name)
  BN.me.steps[name] = nil

  if name == "contracts" then
    BN.me.noContract, BN.me.chosen = nil, nil
  elseif name == "mines" then
    BN.me.nearMe = nil
  end

  Level.offering = nil
end

local function After()
  if turned == nil then
    return UnitLevel("player") >= 80 and not Level.On()
  end

  return turned
end

-- turns to the guide for after level 80, or back
function Level.Turn(on)
  turned = on and true or false
  BN.Changed()
end

function page.build(whole)
  local frame = CreateFrame("Frame", nil, whole)

  part.whole, part.front = whole, frame
  frame:SetPoint("TOPLEFT")
  frame:SetWidth(BN.WIDE)
  frame:SetHeight(BN.HIGH)

  local road = UI.Box(frame, 0, 0, ROAD, 306)

  part.road = road

  part.later = UI.Button(road, "After level 80, by Redox", 8, -278, ROAD - 16, function() Level.Turn(true) end, "plain", 22)
  UI.Tip(part.later, "After level 80", "Redox's guide to farming, with your own numbers in it: ashes, shards, prestiges, portals and raids, and what to do right now.")

  UI.Line(frame, "GameFontNormalSmall", 4, -315, ROAD):SetText("Your way to level 80")
  part.way = UI.Choice(frame, 0, -332, { { "bonus", "Full bonus", 120, "With contracts from the Spirit Healer on the way up, for up to +400% on the ashes that you offer. That takes trips to the healer and "
    .. "certain dungeons." }, { "fast", "Only fast", 121, "Nothing but experience: one random dungeon after the other, and creatures in between. No contracts before level 80. A contract that you click in the "
    .. "list comes all the same." } }, function() return BN.me.way or "bonus" end, Level.SetWay, 24)

  part.now = road:CreateTexture(nil, "BACKGROUND")
  part.now:SetTexture(0.91, 0.6, 0.29, 0.16)
  part.now:SetWidth(ROAD - 2)

  for index, step in ipairs(Level.ROAD) do
    local row = CreateFrame("Button", nil, road)

    row:SetWidth(ROAD - 2)
    row.level = UI.Line(row, "GameFontHighlightSmall", 6, -6, 22, "RIGHT")
    row.level:SetText(step[2])
    row.level:SetTextColor(0.66, 0.6, 0.68)
    row.dot = UI.Art(row, "Dot", 35, -7, 9, 9, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlight", 52, -5, ROAD - 60)
    row.text = UI.Label(row, "GameFontHighlightSmall", 52, -22, ROAD - 62)
    row.text:SetTextColor(0.78, 0.73, 0.8)

    local lit = row:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.29, 0.1)
    lit:SetAllPoints()
    UI.Tip(row, function() return (Level.Words(step)) end, function()
      return select(2, Level.Words(step)) .. Level.Quests(step[1]) .. (Level.IsDone(step[1]) and "\n\nYou've skipped it. Click to bring it back." or "")
    end)
    row:SetScript("OnClick", function()
      Back(step[1])
      BN.Changed()
    end)
    part.steps[index] = row
  end

  Card(frame)
  part.bonus = UI.Bar(frame, ROAD + 10, -112, SIDE, 16, 0.58, 0.36, 0.12)

  local box = UI.Box(frame, ROAD + 10, -134, SIDE, ROWS * HIGH + 41)

  part.head = UI.Line(box, "GameFontHighlightSmall", 8, -5, SIDE - 16)
  part.head:SetTextColor(0.66, 0.6, 0.68)
  part.list = UI.List(box, 1, -19, SIDE - 2, ROWS + 1, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -5, 200)
    row.why = UI.Line(row, "GameFontHighlightSmall", 210, -5, 126, "RIGHT")
    row.why:SetTextColor(0.7, 0.65, 0.72)
    row.bonus = UI.Line(row, "GameFontNormalSmall", 340, -5, 44, "RIGHT")
  end, function(row, item)
    local one = item.one

    -- a line of its own between those that come by themselves and those that don't
    if item.words then
      row.name:SetText(UI.GREY .. item.words .. "|r")
      row.why:SetText("")
      row.bonus:SetText("")
      return
    end

    row.name:SetText((item.warn and UI.EMBER .. "! |r" or "") .. (item.points and not item.last and UI.WHITE or UI.GREY) .. Healer.Name(one) .. "|r")
    row.why:SetText(item.word)
    row.bonus:SetText((item.points and not item.last and "" or UI.GREY) .. format("+%d%%", one.bonus or 0))
  end, function(item)
    if item.words then
      return
    elseif item.one.state == 1 and not Healer.Open() then
      BN.Say("Only a Spirit Healer takes a contract back. Talk to one, then click it here.")
    elseif item.one.state == 1 then
      UI.Ask("Give this contract back?", format("\"%s\" goes back to the Spirit Healer, and you can take another one. What you've done for it is lost.", Healer.Name(
        item.one)), "Give it back", function() Healer.Give(item.one) end, "Keep it", true)
    elseif item.points then
      Healer.Choose(item.one.key ~= BN.me.chosen and item.one or nil)
    end
  end)

  -- what isn't for everybody
  local x = ROAD + 10

  UI.Line(frame, "GameFontHighlightSmall", x, -310, 56):SetText("Dungeons:")
  x = x + 58

  for _, extra in ipairs(Healer.EXTRAS) do
    local tick = UI.Tick(frame, extra[4] or extra[2], x, -306, extra[5], function(on)
      BN.opt[extra[1]] = on
      BN.Changed()
    end)

    UI.Tip(tick, "Contracts for " .. (extra[2] == "Outland" and "dungeons in Outland" or extra[2] == "Northrend" and "dungeons in Northrend" or extra[2]), extra[3]
      .. "\n\nWith the tick they count like all others: the highest bonus comes first. Without it they're only taken when you choose one in the list.")
    part.extras[extra[1]] = tick
    x = x + extra[5] + 4
  end

  part.go = UI.Button(frame, "Stop Moovelong", ROAD + 10, -336, 120, function() BN.SetMode(nil) end, "quiet", 22)
  UI.Tip(part.go, "Stop Moovelong", "You can come back whenever you like. It goes on from where you are.")
  part.hint = UI.Label(frame, "GameFontHighlightSmall", ROAD + 142, -336, SIDE - 132)
  part.hint:SetTextColor(0.72, 0.67, 0.74)
end

local function Contracts()
  local list, points = {}, {}

  for _, item in ipairs(Healer.Choices()) do
    points[item.one.key] = item
  end

  local best = not Healer.Full() and Healer.Next()

  for _, one in ipairs(Healer.List()) do
    if one.state ~= 2 then
      local item = points[one.key]
      local why, rated = nil, nil

      if not item then
        rated, why = Healer.Rate(one)
      end

      local left = Healer.TimeLeft(one)
      local entry = { one = one, points = item and item.points, note = item and item.note, tipTitle = Healer.Name(one) }

      local til = Healer.Til(one)

      if one.state == 1 then
        entry.points, entry.word = 1e6, UI.GOLD .. (left and BN.Clock(left) .. " left" or "taken") .. "|r"
      elseif best and one.key == best.key then
        entry.word = UI.GREEN .. (one.key == BN.me.chosen and "your choice" or "comes next") .. (til and ", up to " .. til or "") .. "|r"
      else
        entry.word = why or til and "up to level " .. til or ""
      end

      -- the ones that never come by themselves
      entry.last = item and one.state ~= 1 and item.points < 1 and one.key ~= BN.me.chosen or nil

      entry.tip = format("+%d%% for this run.%s%s%s%s", one.bonus or 0, (one.duration or 0) > 0 and format(" You get %s, from the first kill on.", BN.Long(one.duration))
        or "", til and format("\nIt counts up to level %d.", til) or "", entry.note and "\n" .. entry.note or "", one.state == 1 and (Healer.Open() and "\n\nClick to give it back." or "\n\nA Spirit Healer takes it back.") or entry.points and "\n\nClick to choose it as the next one."
        or "\n" .. (why or ""))
      entry.warn = one.state ~= 2 and Healer.Warning(one) ~= nil
      -- the one that's taken comes first, and then the one that's next
      entry.first = one.state == 1 and 2 or best and one.key == best.key and 1 or 0
      entry.rated = rated
      list[#list + 1] = entry
    end
  end

  -- what comes on the way up
  for _, one in ipairs(Healer.Later()) do
    list[#list + 1] = { one = one, first = 0, later = true, word = format("from level %d", one.comes), tipTitle = Healer.Name(one), tip = format("+%d%% for this run.%s%s", one.bonus,
      one.duration > 0 and format(" You get %s, from the first kill on.", BN.Long(one.duration)) or "", Healer.Til(one) and format("\nA Spirit Healer has it from about level %d on, and "
      .. "it counts up to level %d.", one.comes, Healer.Til(one)) or format("\nA Spirit Healer has it from about level %d on.", one.comes)) }
  end

  table.sort(list, function(a, b)
    if a.first ~= b.first then
      return a.first > b.first
    elseif (a.points ~= nil) ~= (b.points ~= nil) then
      return a.points ~= nil
    elseif a.points and a.points ~= b.points then
      return a.points > b.points
    elseif (a.one.level or 0) ~= (b.one.level or 0) then
      return (a.one.level or 0) < (b.one.level or 0)
    end

    return a.one.key < b.one.key
  end)

  for index, entry in ipairs(list) do
    if entry.last then
      table.insert(list, index, { words = "Only if you click them:" })
      break
    end
  end

  return list
end

-- gap: between two steps
local function Lay(gap)
  local at, y = Level.At(), -1
  local level = UnitLevel("player")
  local passed = true

  for index, step in ipairs(Level.ROAD) do
    local row = part.steps[index]
    local now = step[1] == at
    local skipped = Level.IsDone(step[1])
    local done = not now and not skipped and Level.ChainDone(step[1])

    if now then
      passed = false
    end

    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 1, y)

    local high = now and 25 + math.ceil(row.text:GetHeight()) + 4 or 24

    row:SetHeight(high)
    UI.Show(row.text, now)
    local title, words = Level.Words(step)

    row.text:SetText(now and words or "")
    row.name:SetText((now and UI.GOLD or (passed or skipped or done) and UI.GREY or UI.WHITE) .. title .. "|r")
    row.level:SetText(skipped and "skip" or step[2])

    if now then
      row.dot:SetVertexColor(1, 0.8, 0.36)
      part.now:ClearAllPoints()
      part.now:SetPoint("TOPLEFT", 1, y)
      high = 25 + math.ceil(row.text:GetHeight()) + 4
      row:SetHeight(high)
      part.now:SetHeight(high)
    elseif skipped then
      row.dot:SetVertexColor(0.36, 0.3, 0.42)
    elseif done or passed and step[2] <= level then
      row.dot:SetVertexColor(0.5, 0.85, 0.58)
    else
      row.dot:SetVertexColor(0.36, 0.3, 0.42)
    end

    y = y - high - gap
  end

  return y
end

-- with a long step in it they move together, so that the button below them keeps its place
local function Road()
  if Lay(5) < -276 and Lay(2) < -276 then
    Lay(0)
  end
end

function page.refresh()
  local after = After()

  if after and not part.after then
    part.after = CreateFrame("Frame", nil, part.whole)
    part.after:SetPoint("TOPLEFT")
    part.after:SetWidth(BN.WIDE)
    part.after:SetHeight(BN.HIGH)
    BN.Summit.Into(part.after)
    Tree.Wake()
    BN.AskDungeonHour()
    BN.Call(BN.Part("PrestigeService", "RequestPrestigeData"))
  end

  UI.Show(part.front, not after)

  if part.after then
    UI.Show(part.after, after)
  end

  if after then
    -- it can be in Moo's Goals meanwhile, and comes back when that one is closed
    if not BN.Summit.In(part.after) and not (BN.PageOpen("goals") and BN.Today.Side() == "after") then
      BN.Summit.Into(part.after)
    end

    BN.Summit.Refresh()
    BN.HeadLine(format("Level %d", UnitLevel("player")))
    return
  end

  local now = Level.Now()
  local bonus = Healer.Bonus()
  local left, ashes = Healer.Offerings()

  Road()

  if now then
    part.title:SetText(now.title or "")
    part.line:SetText((now.late and UI.EMBER or "") .. (now.line or "") .. (now.late and "|r" or "") .. (now.bonus and UI.GOLD .. format("   bonus +%d%%", now.bonus) .. "|r"
      or ""))
    part.note:SetText(now.note and UI.GOLD .. now.note .. "|r" or now.who and UI.GREY .. now.who .. "|r" or now.target and UI.GREY .. BN.Where(now.target) .. "|r" or "")
  end

  -- as long as the guide is off the only thing to do is to start it
  local run = Level.On()

  part.two:ClearAllPoints()
  part.two:SetPoint("TOPLEFT", run and now and now.button and 138 or 12, -74)

  for name, action in pairs({ one = run and now and now.button or not run and START or false, two = run and now and now.other or false }) do
    part[name].action = action or nil
    UI.Show(part[name], action)

    if action then
      part[name]:Words(action == START and Level.StartWord() or action[1])
    end
  end

  UI.Show(part.skip, run and Level.CanSkip() and not (now and now.other and (now.more or now.other[1] == "Skip it")))
  UI.Show(part.go, run)
  part.bonus:Set(bonus / BN.TOP_BONUS, format("Bonus of this run: %d of %d%%", bonus, BN.TOP_BONUS))
  part.way:Refresh()
  part.head:SetText(Level.Fast() and "Only fast: no contracts, but a click on one takes it all the same" or bonus >= BN.TOP_BONUS and "The bonus is full. Contracts bring nothing more until you offer your ashes." or UnitLevel("player") >= 80 and BN.opt.outdoors and
    "Contracts at the Spirit Healer, at 80 the open world first: it's quicker" or "Contracts at the Spirit Healer, the highest bonus first")
  part.list:Set(Contracts(), not BN.Loaded() and "Ebonhold's own addon isn't loaded, so I can't see the contracts." or UnitLevel("player") < 15 and
    "Spirit Healers have contracts for you from level 15 on." or not Healer.Ready() and "The server hasn't sent the list yet." or Healer.Unseen() and
    "Only a Spirit Healer says what there is for your level." or "Nothing for your level right now.")

  for name, tick in pairs(part.extras) do
    tick:Set(BN.opt[name])
  end

  -- what's at stake comes first, as long as nothing protects it
  local risk = bonus > 0 and not BN.Ward.Left() and (BN.Ward.Known() and format("Dying loses the bonus. %s isn't on.", BN.Ward.Name()) or "Dying loses the bonus. Last Resort saves it.")

  part.hint:ClearAllPoints()
  part.hint:SetPoint("TOPLEFT", run and ROAD + 142 or ROAD + 10, -336)
  part.hint:SetWidth(run and SIDE - 132 or SIDE)
  part.hint:SetText((risk and UI.EMBER .. risk .. "|r\n" or "") .. (ashes > 0 and format(risk and "%s ashes wait, %s left this week." or "%s ashes wait for an offering, %s left this week.", BN.Number(ashes), BN.Plural(left, "offering")) or not risk and
    "An offering at a Spirit Healer pays your ashes out with the bonus." or ""))
  BN.HeadLine(format("Level %d", UnitLevel("player")))
end

-- more: "after" or "way", which side of it
function page.show(more)
  if more == "after" or more == "way" then
    turned = more == "after"
  end

  if After() then
    Tree.Wake()
    BN.AskDungeonHour()
    BN.Week.Ask()
    BN.Call(BN.Part("PrestigeService", "RequestPrestigeData"))
  end

  Level.Look()
  Healer.Ask()
  BN.AskBoard()
end

-- what a walkthrough can point at
page.parts = function()
  local ticks = {}

  for _, tick in pairs(part.extras) do
    ticks[#ticks + 1] = tick
  end

  local after = BN.Summit.Parts()

  return setmetatable({ extras = ticks, now80 = after.now, goals = after.goals, goal = after.goal }, { __index = part })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return After() and "after" or nil
end

BN.Page(page)
