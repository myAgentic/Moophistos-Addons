-- The page Moovelong: the road to level 80 at the left, what comes next, and the Spirit Healer's contracts.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Level, Healer, Tree = BN.UI, BN.Level, BN.Healer, BN.Tree
local format, gsub = string.format, string.gsub

local Skin = MooSkin
local ROAD, SIDE = 244, 400
local GAP, PAD = 8, 12                  -- between two cards, and from the edge of one to what's in it
local DEEP = 332                        -- so far down the cards go, and the choices are below them
local ROWS, HIGH = 6, 20
local TOP, STEP = -32, 24               -- the first step of the road, and how high one is
local NEXT, STAKE = 100, 73             -- how high the card with the next step is, and the one with the numbers
local WIDTHS = { 68, 76, 80, 74 }      -- of the ticks below the list
local SIGN = 39                         -- the middle of its signs

local START = { "Start Moovelong", function()
  Level.Begin()
  BN.CloseWindow()
end, "The pointer shows what comes next, and it goes on from where you are. You can stop and come back whenever you like." }

local page = { name = "level", title = "Moovelong", plain = "level 1 to 80", moo = 2, hat = "HatLevel", tip =
  "From level 1 to 80, with up to 400% contract bonus on the way. There's always one thing to do next, and Moophisto points to it." }

-- Where a step has more to say than there's room for on the road. All of it is in its tooltip.
local SHORT = { arena = "Six fights in a row, for a lot of experience. In the second one kill both twins. Point here for more." }

local part = { steps = {}, extras = {} }
local turned                            -- the other side of the page, Redox's guide for after level 80. nil: whatever fits your level.

page.running = Level.On

-- the second line in the menu: at the top there's another thing to do
local function Name()
  page.plain = UnitLevel("player") >= 80 and "after level 80" or "level 1 to 80"
end

BN.Start(Name)
BN.On("PLAYER_LEVEL_UP", function(_, level)
  Name()

  -- the game says the new level here before it counts
  if tonumber(level) == 80 then
    page.plain = "after level 80"
  end
end)

local function Card(frame)
  local card = UI.Box(frame, ROAD + GAP, 0, SIDE, NEXT)

  part.card = card

  part.title = UI.Line(card, "GameFontNormalLarge", PAD, -11, SIDE - 2 * PAD)
  part.line = UI.Line(card, "GameFontHighlight", PAD, -33, SIDE - 2 * PAD)
  part.note = Skin.Ink(UI.Label(card, "GameFontHighlightSmall", PAD, -51, SIDE - 2 * PAD), "soft")
  part.one = UI.Button(card, "", PAD, -67, 112, function(self) self.action[2]() end, "main", 24)
  part.two = UI.Button(card, "", PAD + 118, -67, 92, function(self) self.action[2]() end, "plain", 24)
  part.calm = Skin.Ink(UI.Line(card, "GameFontHighlightSmall", PAD, -73, SIDE - 2 * PAD - 164), "soft")
  part.calm:SetText("Nothing to click. I'm watching.")
  part.skip = UI.Button(card, "Skip this", SIDE - PAD - 160, -67, 76, function() Level.Skip() end, "quiet", 24)
  part.stop = UI.Button(card, "Stop", SIDE - PAD - 80, -67, 80, function() BN.SetMode(nil) end, "quiet", 24)
  UI.Tip(part.stop, "Stop", "You can stop and come back whenever you like.")
  UI.Tip(part.skip, "Skip this", "Goes on with what comes after it. The road at the left brings a step back.")

  for _, button in ipairs({ part.one, part.two }) do
    UI.Tip(button, function(self) return self.action and self.action[1] end, function(self) return self.action and self.action[3] end)
  end
end

-- three numbers, each with its name below it, and how full the bonus is
local function Stake(frame)
  local card = UI.Box(frame, ROAD + GAP, -NEXT - GAP, SIDE, STAKE)

  part.bonus = card

  for index, name in ipairs({ "percent", "ashes", "offers" }) do
    local x, wide = PAD + (index - 1) * 126, 122

    part[name] = UI.Line(card, "GameFontNormalLarge", x, -8, wide)
    part[name .. "name"] = Skin.Ink(UI.Line(card, "GameFontHighlightSmall", x, -27, wide), "soft")
  end

  part.percentname:SetText(format("bonus, %d%% at most", BN.TOP_BONUS))
  part.ashesname:SetText("ashes to offer")
  part.offersname:SetText("offerings left this week")
  part.bar = UI.Thin(card, PAD, -45, SIDE - 2 * PAD)
  part.hint = UI.Line(card, "GameFontHighlightSmall", PAD, -54, SIDE - 2 * PAD)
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

  local road = UI.Box(frame, 0, 0, ROAD, DEEP)

  part.road = road
  UI.Line(road, "GameFontHighlight", PAD, -11, ROAD - 2 * PAD):SetText("Your way to level 80")
  part.later = UI.Button(road, "After level 80, by Redox", GAP, -DEEP + 32, ROAD - 2 * GAP, function() Level.Turn(true) end, "quiet", 24)
  Skin.Fill(UI.Art(part.later, "Chevron", ROAD - 2 * GAP - 18, -7, 10, 10, "OVERLAY"), "soft")
  UI.Tip(part.later, "After level 80", "Redox's guide to farming, with your own numbers in it: ashes, shards, prestiges, portals and raids, and what to do right now.")

  Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", 2, -DEEP - GAP - 6, 58), "soft"):SetText("Your way:")
  part.way = UI.Choice(frame, 62, -DEEP - GAP, { { "bonus", "Full bonus", 89, "With contracts from the Spirit Healer on the way up, for up to +400% on the ashes that you offer. That takes trips to the healer and "
    .. "certain dungeons." }, { "fast", "Only fast", 90, "Nothing but experience: one random dungeon after the other, and creatures in between. No contracts before level 80. A contract that you click in the "
    .. "list comes all the same." } }, function() return BN.me.way or "bonus" end, Level.SetWay, 22)

  -- where you are
  part.now = CreateFrame("Frame", nil, road)
  part.now:SetWidth(ROAD - 8)
  Skin.Fill(UI.Soft(part.now, nil, 6), "raised", 0.7)

  for index, step in ipairs(Level.ROAD) do
    local row = CreateFrame("Button", nil, road)

    row:SetFrameLevel(part.now:GetFrameLevel() + 2)
    row:SetWidth(ROAD - 8)
    row.level = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", 2, -6, 24, "RIGHT"), "soft")
    row.level:SetText(step[2])
    row.dot = UI.Art(row, "Dot", SIGN - 5, -7, 10, 10, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlight", 54, -5, ROAD - 66)
    row.text = Skin.Ink(UI.Label(row, "GameFontHighlightSmall", 54, -23, ROAD - 72), "soft")

    -- from this one's sign to the next one's
    if index < #Level.ROAD then
      row.thread = Skin.Fill(row:CreateTexture(nil, "ARTWORK"), "high")
      row.thread:SetPoint("TOP", row, "TOPLEFT", SIGN, -20)
      Skin.Hair(row.thread)
    end

    Skin.Fill(UI.Soft(row, "HIGHLIGHT", 6), "veil")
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
  Stake(frame)

  local y = -NEXT - STAKE - 2 * GAP
  local box = UI.Box(frame, ROAD + GAP, y, SIDE, DEEP + y)

  UI.Line(box, "GameFontHighlight", PAD, -5, 100):SetText("Contracts")
  part.head = Skin.Ink(UI.Line(box, "GameFontHighlightSmall", PAD + 104, -6, SIDE - 2 * PAD - 104, "RIGHT"), "soft")
  part.list = UI.List(box, 1, -22, SIDE - 2, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", PAD - 1, -4, 196)
    row.why = UI.Line(row, "GameFontHighlightSmall", 208, -4, 124, "RIGHT")
    row.bonus = UI.Line(row, "GameFontHighlightSmall", 338, -4, 44, "RIGHT")
  end, function(row, item)
    local one = item.one

    -- a line of its own between those that come by themselves and those that don't
    if item.words then
      Skin.Ink(row.name, "faint")
      row.name:SetText(item.words)
      row.why:SetText("")
      row.bonus:SetText("")
      return
    end

    local able = item.points and not item.last

    Skin.Ink(row.name, able and "ink" or "soft")
    Skin.Ink(row.bonus, able and "ink" or "soft")
    Skin.Ink(row.why, item.tone or "soft")
    row.name:SetText(Healer.Name(one))
    row.why:SetText(item.word)
    row.bonus:SetText(format("+%d%%", one.bonus or 0))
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
  local x = ROAD + GAP

  Skin.Ink(UI.Line(frame, "GameFontHighlightSmall", x, -DEEP - GAP - 6, 90), "soft"):SetText("Dungeon contracts:")
  x = x + 91

  for index, extra in ipairs(Healer.EXTRAS) do
    local wide = WIDTHS[index] or 88
    local tick = UI.Tick(frame, extra[4] or extra[2], x, -DEEP - GAP - 3, wide, function(on)
      BN.opt[extra[1]] = on
      BN.Changed()
    end)

    UI.Tip(tick, "Contracts for " .. (extra[2] == "Outland" and "dungeons in Outland" or extra[2] == "Northrend" and "dungeons in Northrend" or extra[2]), extra[3]
      .. "\n\nWith the tick they count like all others: the highest bonus comes first. Without it they're only taken when you choose one in the list.")
    part.extras[extra[1]] = tick
    x = x + wide + 3
  end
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
        entry.points, entry.word = 1e6, left and BN.Clock(left) .. " left" or "taken"
        entry.tone = "goldink"
      elseif best and one.key == best.key then
        entry.word = (one.key == BN.me.chosen and "your choice" or "comes next") .. (til and ", up to " .. til or "")
        entry.tone = "good"
      else
        entry.word = why or til and "up to level " .. til or ""
      end

      -- the ones that never come by themselves
      entry.last = item and one.state ~= 1 and item.points < 1 and one.key ~= BN.me.chosen or nil

      entry.tip = format("+%d%% for this run.%s%s%s%s", one.bonus or 0, (one.duration or 0) > 0 and format(" You get %s, from the first kill on.", BN.Long(one.duration))
        or "", til and format("\nIt counts up to level %d.", til) or "", entry.note and "\n" .. entry.note or "", one.state == 1 and (Healer.Open() and "\n\nClick to give it back." or "\n\nA Spirit Healer takes it back.") or entry.points and "\n\nClick to choose it as the next one."
        or "\n" .. (why or ""))

      -- what one should know before he goes there stands where the eye is, and the whole sentence is in the tooltip
      local careful = one.state ~= 1 and (item or not why) and Healer.Careful(one)

      if careful then
        local sentence = Healer.Warning(one) or select(2, Healer.Extra(one))

        entry.tip = (entry.word ~= "" and gsub(BN.Tongue(entry.word), "^%l", string.upper) .. ".\n" or "") .. entry.tip .. (sentence and sentence ~= entry.note and "\n\n" .. sentence or "")
        entry.word, entry.tone = careful, "warn"
      end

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
  local at, y = Level.At(), TOP
  local level = UnitLevel("player")
  local passed = true

  for index, step in ipairs(Level.ROAD) do
    local row = part.steps[index]
    local now = step[1] == at
    local skipped = Level.IsDone(step[1])
    local done = not now and not skipped and (Level.ChainDone(step[1]) or passed and not now and step[2] <= level)
    local title, words = Level.Words(step)

    if now then
      passed = false
    end

    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 4, y)
    UI.Show(row.text, now)
    row.text:SetText(now and (SHORT[step[1]] or words) or "")
    Skin.Ink(row.name, now and "ink" or "soft")
    row.name:SetText(title)
    row.level:SetText(skipped and "skip" or step[2])

    -- each one has a sign of its own, so nobody has to tell colors apart
    row.dot:SetTexture(BN.ART .. (now and "Dot" or skipped and "Minus" or done and "Tick" or "Ring"))
    Skin.Fill(row.dot, now and "gold" or done and "good" or "faint")

    local high = now and 23 + math.ceil(row.text:GetHeight()) + 7 or STEP

    row:SetHeight(high)

    if row.thread then
      row.thread:SetHeight(high + gap - 16)
    end

    if now then
      part.now:ClearAllPoints()
      part.now:SetPoint("TOPLEFT", 4, y)
      part.now:SetHeight(high)
    end

    y = y - high - gap
  end

  return y
end

-- with a long step in it they move together, so that the button below them keeps its place
local function Road()
  local low = -DEEP + 36

  if Lay(4) < low and Lay(2) < low then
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
    part.line:SetText((now.late and UI.EMBER or "") .. (now.line or "") .. (now.late and "|r" or "") .. (now.bonus and UI.WHITE .. format("   bonus +%d%%", now.bonus) .. "|r"
      or ""))
    part.note:SetText(now.note or now.who and UI.GREY .. now.who .. "|r" or now.target and UI.GREY .. BN.Where(now.target) .. "|r" or "")
  end

  -- as long as the guide is off the only thing to do is to start it
  local run = Level.On()

  part.two:ClearAllPoints()
  part.two:SetPoint("TOPLEFT", run and now and now.button and PAD + 118 or PAD, -67)

  for name, action in pairs({ one = run and now and now.button or not run and START or false, two = run and now and now.other or false }) do
    part[name].action = action or nil
    UI.Show(part[name], action)

    if action then
      part[name]:Words(action == START and Level.StartWord() or action[1])
    end
  end

  UI.Show(part.calm, run and now and not now.button and not now.other)
  UI.Show(part.stop, run and not (now and (now.button and now.button[1] == "Stop" or now.other and now.other[1] == "Stop")))
  UI.Show(part.skip, run and Level.CanSkip() and not (now and now.other and (now.more or now.other[1] == "Skip it")))
  part.percent:SetText(format("%d%%", bonus))
  part.ashes:SetText(BN.Number(ashes))
  part.offers:SetText(left)
  part.bar:Set(bonus / BN.TOP_BONUS)
  part.way:Refresh()
  part.head:SetText(Level.Fast() and "Only fast: no contracts, unless you click one" or bonus >= BN.TOP_BONUS and "Your bonus is full, so offer your ashes first" or UnitLevel("player") >= 80 and BN.opt.outdoors
    and "Open world first, it's quicker" or "Highest bonus first")
  part.list:Set(Contracts(), not BN.Loaded() and "Ebonhold's own addon isn't loaded, so I can't see the contracts." or UnitLevel("player") < 15 and
    "Spirit Healers have contracts for you from level 15 on." or not Healer.Ready() and "The server hasn't sent the list yet." or Healer.Unseen() and
    "Only a Spirit Healer says what there is for your level." or "Nothing for your level right now.")

  for name, tick in pairs(part.extras) do
    tick:Set(BN.opt[name])
  end

  -- what's at stake comes first, as long as nothing protects it
  local risk = bonus > 0 and not BN.Ward.Left() and (BN.Ward.Known() and format("Dying loses the bonus. %s isn't on.", BN.Ward.Name()) or "Dying loses the bonus. Last Resort saves it.")

  Skin.Ink(part.hint, risk and "warn" or "soft")
  part.hint:SetText(risk or "An offering at a Spirit Healer pays your ashes out with the bonus.")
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

  return setmetatable({ go = part.one and part.one:IsVisible() and part.one or part.card, extras = ticks, now80 = after.now, goals = after.goals, goal = after.goal }, { __index = part })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return After() and "after" or nil
end

BN.Page(page)
