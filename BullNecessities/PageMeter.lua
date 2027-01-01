-- The page of Moo's Meter: all fights with everybody in them and where the damage comes from, and the tests of your own damage.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Meter, Bars, Logs = BN.UI, BN.Meter, BN.MeterBars, BN.Logs
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local WIDE, HIGH = BN.WIDE, BN.HIGH
local TOP = 28                          -- the tabs
local LEFT, MIDDLE, GAP = 178, 218, 8
local RIGHT = WIDE - LEFT - MIDDLE - 2 * GAP
local ROW, FIGHT = 20, 30

local tab = "fights"
local picked = "now"                    -- the fight that it shows, like in the small window
local whom                              -- the number of the player whose skills it shows
local result                            -- the test that it shows
local part = {}
local PLACES = { "own", "echo", "affix", "pet", "other" }

local function Mode()
  return BN.opt.metermode or "damage"
end

-- A bar out of up to five parts: what comes from where
local function Shares(parent, x, y, wide)
  local bar = CreateFrame("Frame", nil, parent)

  bar:SetPoint("TOPLEFT", x, y)
  bar:SetWidth(wide)
  bar:SetHeight(26)
  bar.parts, bar.words = {}, {}

  for index, kind in ipairs(PLACES) do
    local color = Meter.COLORS[kind]

    bar.parts[index] = bar:CreateTexture(nil, "ARTWORK")
    bar.parts[index]:SetTexture(color[1], color[2], color[3], 1)
    bar.parts[index]:SetHeight(8)
  end

  bar.line = UI.Line(bar, "GameFontHighlightSmall", 0, -13, wide)

  -- shares: kind -> percent
  function bar:Set(shares)
    local at, list = 0, {}

    for index, kind in ipairs(PLACES) do
      local share = shares and shares[kind] or 0
      local long = floor(wide * share / 100 + 0.5)

      UI.Show(self.parts[index], long > 0)

      if long > 0 then
        self.parts[index]:ClearAllPoints()
        self.parts[index]:SetPoint("TOPLEFT", at, 0)
        self.parts[index]:SetWidth(min(long, wide - at))
        at = at + long
      end

      if share >= 0.5 then
        local color = Meter.COLORS[kind]

        list[#list + 1] = format("|cff%02x%02x%02x%s %.0f%%|r", color[1] * 255, color[2] * 255, color[3] * 255, BN.Tongue(Meter.KINDWORDS[kind]), share)
      end
    end

    BN.Verbatim(self.line, table.concat(list, "  "))
  end

  return bar
end

-- The fights

local function Level(fight)
  local torment = fight.torment or 0

  return torment > 0 and "Torment " .. MooLadder.Roman(torment) or BN.Tongue("Normal")
end

local function Fights()
  local list = { { key = "now", title = Meter.Runs() and "This fight" or "The last fight", fight = Meter.Now() }, { key = "all", title = "All fights", fight = Meter.All() } }

  for _, fight in ipairs(Meter.fights) do
    list[#list + 1] = { key = fight, title = Meter.Title(fight), fight = fight, boss = fight.boss }
  end

  return list
end

local function Share(owner, lines)
  function owner.set(where)
    local list = lines(where == "WORLD")

    if list and list[1] then
      Meter.Send(list, where)
    end
  end

  UI.Menu(owner, Meter.Chats(), nil, 130)
end

local function BuildFights(frame)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()
  part.fights = view

  local box = UI.Box(view, 0, -TOP, LEFT, HIGH - TOP, 0.7)

  part.list = UI.List(box, 1, -2, LEFT - 2, floor((HIGH - TOP - 56) / FIGHT), FIGHT, function(row)
    row.name = UI.Line(row, "GameFontHighlight", 8, -3, LEFT - 24)
    row.line = UI.Line(row, "GameFontHighlightSmall", 8, -17, LEFT - 24)
    row.line:SetTextColor(0.7, 0.66, 0.74)
  end, function(row, one)
    row.name:SetText(one.title)

    local on = picked == one.key

    row.name:SetTextColor(1, on and 0.83 or one.boss and 0.72 or 1, on and 0.45 or one.boss and 0.42 or 1)
    row.line:SetText(one.fight and format("%s, %s%s", BN.Clock(Meter.Length(one.fight)), Level(one.fight), type(one.key) == "table" and ", " .. BN.Speak("%s ago", BN.Tongue(BN.Long(time() - one.fight.at))) or "") or "Nothing yet")
  end, function(one)
    picked, whom = one.key, nil
  end)
  part.clear = UI.Button(box, "Forget all fights", 6, -(HIGH - TOP - 26), LEFT - 12, function()
    picked, whom = "now", nil
    Meter.Clear()
  end, "quiet", 20)
  part.alone = UI.Tick(box, "Switch Details off", 6, -(HIGH - TOP - 50), LEFT - 12, function(on)
    BN.opt.meteralone = on
    Bars.Hush()
    Bars.Look()
    BN.Changed()
  end)
  UI.Tip(part.alone, "Switch Details off", "Ebonhold's addon brings a meter of its own, Details. With this its windows are closed and it doesn't count, as long as Moo's Meter is on. Without it you get Details back, and the bars of Moo's Meter only come when you ask for them.")

  local x = LEFT + GAP

  part.mode = UI.Drop(view, x, -TOP, 118, Meter.MODES, Mode, function(value) BN.opt.metermode = value end, 21)
  part.share = UI.Button(view, "Share", x + 124, -TOP, MIDDLE - 124, function(self)
    Share(self, function(single)
      local fight = Meter.Pick(picked)
      local person = fight and whom and fight.people[whom]

      return fight and (person and Meter.PersonLines(fight, person, Mode(), single) or Meter.Lines(fight, Mode(), single))
    end)
  end, "main", 21)
  UI.Tip(part.share, "Share", "Puts it into the chat that you pick: everybody, or only the player that you've clicked. The world chat gets one line.")

  local middle = UI.Box(view, x, -TOP - 26, MIDDLE, HIGH - TOP - 26, 0.7)
  local rows = floor((HIGH - TOP - 30) / ROW)

  part.people = UI.List(middle, 1, -2, MIDDLE - 2, rows, ROW, function(row) Meter.Bar(row, MIDDLE - 14, ROW) end, function(row, one)
    Meter.PaintPerson(row, one, one.index, one.most, Mode(), MIDDLE - 14)
  end, function(one)
    whom = whom ~= one.person.guid and one.person.guid or nil
  end)

  x = x + MIDDLE + GAP
  part.who = UI.Line(view, "GameFontNormal", x, -TOP - 4, RIGHT)
  part.shares = Shares(view, x, -TOP - 22, RIGHT)

  local right = UI.Box(view, x, -TOP - 52, RIGHT, HIGH - TOP - 52, 0.7)

  part.skills = UI.List(right, 1, -2, RIGHT - 2, floor((HIGH - TOP - 56) / ROW), ROW, function(row) Meter.Bar(row, RIGHT - 14, ROW) end, function(row, one)
    Meter.PaintPart(row, one.part, one.most, RIGHT - 14)
  end)
end

local function RefreshFights()
  local fight = Meter.Pick(picked)
  local ranks = Meter.Ranks(fight, Mode())
  local people, skills = {}, {}

  part.list:Set(Fights())
  part.mode:Refresh()

  -- you're the first one whose skills it shows
  if fight and not (whom and fight.people[whom]) then
    whom = fight.people[UnitGUID("player")] and UnitGUID("player") or ranks[1] and ranks[1].person.guid or nil
  end

  for index, one in ipairs(ranks) do
    one.index, one.most = index, ranks[1].value
    one.hover = function() Meter.Tip(part.people, fight, one, Mode()) end
    people[index] = one
  end

  part.people:Set(people, "Nobody has done anything yet.")

  local person = fight and whom and fight.people[whom]
  local what = (Mode() == "healing" or Mode() == "taken") and Mode() or "damage"
  local parts, kinds, total = {}, {}, 0

  if person then
    parts, kinds, total = Meter.Parts(person, what)
  end

  for index, one in ipairs(parts) do
    skills[index] = { part = one, most = parts[1].amount, hover = function() Meter.PartTip(part.skills, one) end }
  end

  part.skills:Set(skills, person and "Nothing" or "")
  BN.Verbatim(part.who, person and format("%s  |cffa99fae%s %s|r", person.name, BN.Short(total / Meter.Length(fight)), what == "healing" and "HPS" or what == "damage" and "DPS" or "") or "")

  local shares = {}

  for kind, amount in pairs(what ~= "taken" and total > 0 and kinds or {}) do
    shares[kind] = amount / total * 100
  end

  part.shares:Set(shares)
  part.share:Usable(ranks[1] ~= nil)
  part.clear:Usable(Meter.Now() ~= nil or Meter.fights[1] ~= nil)
end

-- The tests

local CARD = 236

local function BuildTests(frame)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()
  part.tests = view

  local card = UI.Box(view, 0, -TOP, CARD, HIGH - TOP, 0.7)

  UI.Moo(card, 20, 10, -8, 58)
  UI.Line(card, "GameFontNormalLarge", 76, -16, CARD - 84):SetText("Test my DPS")
  UI.Label(card, "GameFontHighlightSmall", 76, -38, CARD - 86):SetText("A clean start, and only what you do yourself.")

  local words = UI.Label(card, "GameFontHighlightSmall", 12, -76, CARD - 24)

  words:SetText("1. Go to a training dummy. Every big city has some.\n2. Pick how long, and press Start.\n3. Hit it. The time begins with your first blow and ends to the second.")
  words:SetSpacing(3)

  local times = {}

  for index, seconds in ipairs(Meter.TIMES) do
    times[index] = { seconds, BN.Clock(seconds), (CARD - 24) / #Meter.TIMES - 3 }
  end

  part.times = UI.Choice(card, 12, -166, times, Bars.Chosen, function(seconds) Bars.Test(seconds) Meter.Stop() end, 22)
  part.start = UI.Button(card, "Start", 12, -194, CARD - 24, function()
    if Meter.Test() then
      Meter.Stop()
    else
      Bars.Test(Bars.Chosen())
    end
  end, "main", 28)
  part.hint = UI.Label(card, "GameFontHighlightSmall", 12, -230, CARD - 24)
  part.hint:SetTextColor(0.74, 0.69, 0.76)

  local x = CARD + GAP
  local wide = WIDE - x
  local box = UI.Box(view, x, -TOP, wide, 150, 0.7)

  part.results = UI.List(box, 1, -2, wide - 2, 7, 21, function(row)
    row.dps = UI.Line(row, "GameFontHighlight", 8, -4, 104)
    row.line = UI.Line(row, "GameFontHighlightSmall", 112, -5, wide - 130)
    row.line:SetTextColor(0.76, 0.71, 0.79)
  end, function(row, one)
    BN.Verbatim(row.dps, BN.Number(one.test.dps) .. " DPS")
    row.dps:SetTextColor(1, one.test == result and 0.83 or 1, one.test == result and 0.45 or 1)
    BN.Verbatim(row.line, format("%s, %s, %s", BN.Clock(one.test.seconds), Level(one.test), BN.Speak("%s ago", BN.Tongue(BN.Long(time() - (one.test.at or 0))))) .. (one.test.build and ", " .. one.test.build or ""))
  end, function(one) result = one.test end)

  part.title = UI.Line(view, "GameFontNormalLarge", x, -TOP - 160, wide - 180)
  part.more = UI.Line(view, "GameFontHighlightSmall", x, -TOP - 181, wide)
  part.kinds = Shares(view, x, -TOP - 200, wide)
  part.top = UI.Label(view, "GameFontHighlightSmall", x, -TOP - 232, wide)
  part.top:SetSpacing(3)
  part.tell = UI.Button(view, "Share", x + wide - 172, -TOP - 158, 84, function(self)
    Share(self, function() return result and { Meter.TestLine(result) } end)
  end, "main", 22)
  UI.Tip(part.tell, "Share", "One line about this test into the chat that you pick, in English.")
  part.drop = UI.Button(view, "Delete", x + wide - 84, -TOP - 158, 84, function()
    for index, one in ipairs(Meter.Tests()) do
      if one == result then
        table.remove(Meter.Tests(), index)
        break
      end
    end

    result = nil
  end, "quiet", 22)
end

local function RefreshTests()
  local tests, list = Meter.Tests(), {}
  local test = Meter.Test()

  -- one that's just done is the one to look at
  if test and test.result and part.seen ~= test.result then
    part.seen, result = test.result, test.result
  end

  local there = false

  for index, one in ipairs(tests) do
    list[index], there = { test = one }, there or one == result
  end

  if not there then
    result = tests[1]
  end

  part.times:Refresh()
  part.start:Words(test and test.state ~= "done" and "Stop" or "Start")
  part.hint:SetText(test and test.state == "ready" and "Ready: hit the dummy." or test and test.state == "runs" and "It's running." or "For a fair comparison: the same dummy, the same time, the same Torment, and no buffs from others.")
  part.results:Set(list, "Your tests are listed here.")

  for _, name in ipairs({ "tell", "drop", "kinds" }) do
    UI.Show(part[name], result)
  end

  if result then
    local before = Meter.Before(result)
    local change = before and before.dps > 0 and (result.dps / before.dps - 1) * 100
    local top = {}

    BN.Verbatim(part.title, BN.Number(result.dps) .. " DPS")
    part.more:SetText(format("%s, %s%s%s", BN.Tongue(result.foe or "?"), BN.Speak("%.0f%% critical", result.hits > 0 and result.crits / result.hits * 100 or 0), change and ", " ..
      BN.Speak(change >= 0 and "%.1f%% more than the last time" or "%.1f%% less than the last time", math.abs(change)) or "", result.foreign and ", " .. BN.Speak("with buffs of others: %s", result.foreign) or ""))
    part.kinds:Set(result.shares)

    for index, one in ipairs(result.top) do
      top[index] = format("%d. %s |cffa99fae%.1f%%|r", index, one[1], one[3])
    end

    BN.Verbatim(part.top, table.concat(top, "\n"))
  else
    part.title:SetText("")
    part.more:SetText("")
    part.top:SetText("")
  end
end

-- the combat feed: what it shows, and where
local function BuildFeed(frame)
  local feed = CreateFrame("Frame", nil, frame)
  local Feed = BN.Feed

  part.feed = feed
  feed:SetPoint("TOPLEFT", 0, -30)
  feed:SetWidth(WIDE)
  feed:SetHeight(HIGH - 30)
  UI.Label(feed, "GameFontHighlight", 4, -4, WIDE - 8):SetText("With all those dots and procs nobody can tell from floating numbers what did what. The combat feed has one line for each skill: its picture, all that it has done in the last seconds, and "
    .. "how often it has hit.")
  part.feedOn = UI.Tick(feed, "Show the combat feed", 4, -46, 300, function(on) Feed.Switch(on) end)

  local ticks = {}

  for index, one in ipairs({ { "feedgot", "What hits me and what heals me, at the left" }, { "feedheals", "My own heals, too" }, { "feednames", "With the names of the skills" } }) do
    ticks[one[1]] = UI.Tick(feed, one[2], 22, -46 - index * 24, 320, function(on)
      BN.opt[one[1]] = on
      Feed.Refresh()
    end)
  end

  part.feedTicks = ticks
  UI.Line(feed, "GameFontHighlightSmall", 26, -152, 200):SetText("Only hits of at least")
  part.feedMin = UI.Drop(feed, 180, -147, 130, { { 0, "any size" }, { 10, "10K" }, { 100, "100K" }, { 1000, "1M" }, { 10000, "10M" }, { 100000, "100M" }, { 1000000, "1B" } }, function() return BN.opt.feedmin end, function(value)
    BN.opt.feedmin = value
  end, 21)
  UI.Line(feed, "GameFontHighlightSmall", 26, -180, 200):SetText("How big it is")
  part.feedSize = UI.Drop(feed, 180, -175, 130, { { 70, "70%" }, { 85, "85%" }, { 100, "100%" }, { 120, "120%" }, { 150, "150%" }, { 200, "200%" } }, function() return BN.opt.feedsize end, function(value)
    BN.opt.feedsize = value
    Feed.Refresh()
  end, 21)
  part.feedMove = UI.Button(feed, "", 22, -210, 200, function()
    Feed.Move(not Feed.moving)
    BN.Changed()
  end, "main", 26)
  UI.Label(feed, "GameFontHighlightSmall", 24, -246, WIDE - 60):SetText("While it can be dragged it shows some made-up numbers. After that clicks go through it. Big letters: at least half of those hits were critical. /bull feed switches it on and off.")
end

local function RefreshFeed()
  part.feedOn:Set(BN.opt.feed)

  for name, tick in pairs(part.feedTicks) do
    tick:Set(BN.opt[name])
  end

  part.feedMin:Refresh()
  part.feedSize:Refresh()
  part.feedMove:Words(BN.Feed.moving and "Lock it" or "Put it somewhere else")
end

-- The fight log: your own fights, to copy them into a spreadsheet or a program
local NOTES = 236
local which, chosen, plain, piece = "all", nil, true, 1     -- which fights, a single one of them, as a table, and the part of the text
local written                           -- what the text box has

local function BuildLog(frame)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()
  part.log = view
  part.logWhich = UI.Choice(view, 0, -TOP, { { "all", "All", 50 }, { "boss", "Bosses", 90 }, { "test", "Tests", 90 } }, function() return which end, function(value) which, chosen, piece = value, nil, 1 end, 20)

  local box = UI.Box(view, 0, -TOP - 24, NOTES, HIGH - TOP - 24, 0.7)

  part.logs = UI.List(box, 1, -2, NOTES - 2, floor((HIGH - TOP - 54) / FIGHT), FIGHT, function(row)
    row.name = UI.Line(row, "GameFontHighlight", 8, -3, NOTES - 24)
    row.line = UI.Line(row, "GameFontHighlightSmall", 8, -17, NOTES - 24)
    row.line:SetTextColor(0.7, 0.66, 0.74)
  end, function(row, one)
    local on = chosen == one.fight

    BN.Verbatim(row.name, BN.Tongue(one.fight.name or "?"))
    row.name:SetTextColor(1, on and 0.83 or one.fight.boss and 0.72 or 1, on and 0.45 or one.fight.boss and 0.42 or 1)
    BN.Verbatim(row.line, format("%s DPS, %s, %s, %s", BN.Short(one.fight.dps or 0), BN.Clock(one.fight.seconds or 0), Level(one.fight), BN.Speak("%s ago", BN.Tongue(BN.Long(time() - (one.fight.at or 0))))))
  end, function(one)
    chosen, piece = chosen ~= one.fight and one.fight or nil, 1
  end)
  part.logSum = UI.Line(box, "GameFontHighlightSmall", 8, -(HIGH - TOP - 44), NOTES - 16)

  local x = NOTES + GAP
  local wide = WIDE - x

  part.logOn = UI.Tick(view, "Write down my own fights", x, -TOP, floor(wide / 2) - 6, function(on)
    BN.opt.fightlog = on
    BN.Changed()
  end)
  UI.Tip(part.logOn, "Write down my own fights", "At level 80, fights of 20 seconds or more, bosses, and every test of your DPS: how much damage, where it came from, and your Echoes, talents, glyphs, gear, affixes and stats. The last 400 are kept.")
  part.logSend = UI.Tick(view, "Share short results", x + floor(wide / 2), -TOP, floor(wide / 2), function(on)
    BN.opt.fightsend = on
    BN.Changed()
  end)
  UI.Tip(part.logSend, "Share short results", "So that Moophisto can work out better builds from them. Every five minutes at most, one of your fights at level 80 goes through the hidden channel, in which everybody with this addon already shares builds: damage, the target, where it came from, buffs and debuffs, and your build. Moophisto's addon writes it down without your name.")

  local words = UI.Label(view, "GameFontHighlightSmall", x, -TOP - 24, wide)

  words:SetText("For working out which build is the best one. There's only you in here, without your name. Fights against players aren't written down. Click a fight for that one alone, and click it again for all of them.")
  words:SetSpacing(2)
  part.logHow = UI.Choice(view, x, -TOP - 74, { { true, "Table", 90, "For a spreadsheet: one row for each fight. Paste it into the first cell." }, { false, "Everything", 90, "Lines of JSON, for a program or an AI: each fight with all of its numbers, and each build." } },
    function() return plain end, function(value) plain, piece = value, 1 end, 20)
  part.logBack = UI.Button(view, "<", x + wide - 150, -TOP - 74, 22, function() piece = piece - 1 end, "quiet", 20)
  part.logPart = UI.Line(view, "GameFontHighlightSmall", x + wide - 126, -TOP - 79, 102, "CENTER")
  part.logNext = UI.Button(view, ">", x + wide - 22, -TOP - 74, 22, function() piece = piece + 1 end, "quiet", 20)

  local high = HIGH - TOP - 130

  part.logText = UI.Code(view, x, -TOP - 98, wide, high, 60000)
  part.logMark = UI.Button(view, "Mark all of it", x, -TOP - 104 - high, 150, function()
    part.logText:SetFocus()
    part.logText:HighlightText()
  end, "main", 24)
  UI.Tip(part.logMark, "Mark all of it", "Then press Ctrl+C, and paste it wherever you like with Ctrl+V.")
  part.logClear = UI.Button(view, "Delete the log", x + wide - 130, -TOP - 104 - high, 130, function()
    UI.Ask({ false, "Delete the log?" }, "All fights that were written down go away, for good. The fights and tests on the other pages stay.", "Delete it", function()
      chosen, piece = nil, 1
      Logs.Clear()
      BN.Changed()
    end, nil, true)
  end, "quiet", 24)
end

local function RefreshLog()
  local fights, builds = Logs.List(which)
  local list, there = {}, false

  for index, one in ipairs(fights) do
    list[index], there = { fight = one }, there or one == chosen
  end

  chosen = there and chosen or nil
  part.logWhich:Refresh()
  part.logHow:Refresh()
  part.logOn:Set(BN.opt.fightlog)
  part.logSend:Set(BN.opt.fightsend)
  part.logSend:Usable(BN.opt.fightlog)
  part.logs:Set(list, "No fights yet. At level 80 they're written down here by themselves.")
  part.logSum:SetText((fights[1] and BN.Speak("Fights: %d, builds: %d", #fights, builds) or "") .. (Logs.Others() > 0 and "  " .. BN.Speak("From others: %d", Logs.Others()) or ""))

  -- making the text takes a moment, so only when it's another one
  local key = format("%d %s %s %s", Logs.Sum(), which, tostring(chosen), tostring(plain))

  if not written or written.key ~= key then
    written = { key = key, parts = Logs.Export(chosen and { chosen } or fights, plain) }
  end

  piece = max(1, min(piece, #written.parts))

  if written.piece ~= piece then
    written.piece = piece
    part.logText:Write(written.parts[piece] or "")
  end

  UI.Show(part.logBack, #written.parts > 1)
  UI.Show(part.logNext, #written.parts > 1)
  part.logBack:Usable(piece > 1)
  part.logNext:Usable(piece < #written.parts)
  part.logPart:SetText(#written.parts > 1 and BN.Speak("Part %d of %d", piece, #written.parts) or "")
  part.logMark:Usable(fights[1] ~= nil)
  part.logClear:Usable(#(Logs.List()) > 0)
end

local function Build(frame)
  part.tabs = UI.Choice(frame, 0, 0, { { "fights", "Fights", 60 }, { "test", "Test my DPS", 92 }, { "feed", "Combat feed", 88 }, { "log", "Fight log", 74 } }, function() return tab end, function(value) tab = value end, 22, true)
  UI.Line(frame, "GameFontHighlightSmall", WIDE - 314, -5, 130, "RIGHT"):SetText("Bars on the screen")
  part.bars = UI.Drop(frame, WIDE - 178, 0, 178, { { "auto", "In dungeons and raids", "They stay away when you have another meter." }, { "on", "Always" }, { "off", "Never", "It goes on counting, and this page has all of it." } },
    function() return BN.opt.meterbars end, function(how) Bars.Set(how) end, 21)
  BuildFights(frame)
  BuildTests(frame)
  BuildFeed(frame)
  BuildLog(frame)
end

local function Refresh()
  part.tabs:Refresh()
  part.bars:Refresh()
  part.alone:Set(BN.opt.meteralone)
  UI.Show(part.alone, Bars.Details())
  UI.Show(part.fights, tab == "fights")
  UI.Show(part.tests, tab == "test")
  UI.Show(part.feed, tab == "feed")
  UI.Show(part.log, tab == "log")

  if tab == "fights" then
    RefreshFights()
  elseif tab == "feed" then
    RefreshFeed()
  elseif tab == "log" then
    RefreshLog()
  else
    RefreshTests()
  end
end

BN.Page({ name = "meter", title = "Moo's Meter", plain = "damage meter", moo = 20, tip =
  "Who does how much damage and healing, and where it comes from: your own skills, your Echoes, your affixes. With a clean test of your DPS that you can put into any chat with one click.", build = Build, refresh = Refresh,
  at = function() return tab end,
  show = function(more)
    if more == "test" or more == "fights" or more == "feed" or more == "log" then
      tab = more
    end
  end,
  parts = function()
    local list = {}

    for name, one in pairs(part) do
      list[name] = one
    end

    list.tabs = part.tabs and part.tabs.buttons

    return list
  end })

BN.Start(function()
  -- while a fight goes on the page changes with it
  BN.Every(0.5, function()
    if BN.PageOpen("meter") and (part.sum ~= Meter.Sum() or Meter.Runs()) then
      part.sum = Meter.Sum()
      BN.Changed()
    end
  end)
end)
