-- The page of Moo's Meter: all fights with everybody in them and where the damage comes from, and the tests of your own damage.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Meter, Bars, Logs = BN.UI, BN.Meter, BN.MeterBars, BN.Logs
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local WIDE, HIGH = BN.WIDE, BN.HIGH
local TOP = 28                          -- the tabs
local LEFT, MIDDLE, GAP = 178, 238, 8
local RIGHT = WIDE - LEFT - MIDDLE - 2 * GAP
local ROW, FIGHT = 22, 32
local INSET = 8                         -- the bars stay away from the edges of their card

local tab = "fights"
local picked = "now"                    -- the fight that it shows, like in the small window
local whom                              -- the number of the player whose skills it shows
local result                            -- the test that it shows
local part = {}

local function Mode()
  return BN.opt.metermode or "damage"
end

-- The fights

local function Level(fight)
  local torment = fight.torment or 0

  return BN.TormentWord(torment)
end

-- "0:48, Torment XII, 6 min ago"
local function When(seconds, one, at)
  return format("%s, %s%s", BN.Clock(seconds or 0), Level(one), at and ", " .. BN.Speak("%s ago", BN.Tongue(BN.Long(time() - at))) or "")
end

-- a line of a list of fights: its name, when it was, and a word for a boss
local function FightRow(row, wide)
  row.name = MooSkin.Ink(UI.Line(row, "GameFontHighlight", 12, -3, wide - 78), "ink")
  row.line = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 12, -18, wide - 32), "soft")
  row.boss = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", wide - 62, -4, 42, "RIGHT"), "soft")
end

local function Fights()
  local list = { { key = "now", title = Meter.Runs() and "This fight" or "The last fight", fight = Meter.Now() }, { key = "all", title = "All fights", fight = Meter.All() } }

  for _, fight in ipairs(Meter.fights) do
    list[#list + 1] = { key = fight, title = Meter.Title(fight), fight = fight, boss = fight.boss, at = fight.at }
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
  part.none = UI.Empty(view, WIDE, HIGH - TOP, 20)
  part.none:SetPoint("TOPLEFT", 0, -TOP)
  -- without any fight there's nothing of all this
  view = CreateFrame("Frame", nil, view)
  view:SetAllPoints()
  part.body = view

  local box = UI.Box(view, 0, -TOP, LEFT, HIGH - TOP, 0.7)

  part.list = UI.List(box, 1, -4, LEFT - 2, floor((HIGH - TOP - 60) / FIGHT), FIGHT, function(row) FightRow(row, LEFT) end, function(row, one)
    row.name:SetText(one.title)
    row.line:SetText(one.fight and When(Meter.Length(one.fight), one.fight, one.at) or "Nothing yet")
    row.boss:SetText(one.boss and "Boss" or "")
  end, function(one)
    picked, whom = one.key, nil
  end)
  part.clear = UI.Button(box, "Forget all fights", 8, -(HIGH - TOP - 28), LEFT - 16, function()
    UI.Ask("Forget all fights?", "The fights on this page go away. The log stays.", "Forget them", function()
      picked, whom = "now", nil
      Meter.Clear()
      BN.Changed()
    end, "Not now", true)
  end, "quiet", 20)
  part.alone = UI.Tick(part.fights, "Switch Details off", 8, -(HIGH - 52), LEFT - 16, function(on)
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
  end, "plain", 21)
  UI.Tip(part.share, "Share", "Puts it into the chat that you pick: everybody, or only the player that you've clicked. The world chat gets one line.")

  local middle = UI.Box(view, x, -TOP - 28, MIDDLE, HIGH - TOP - 28, 0.7)
  local bars = MIDDLE - 2 * INSET - 10  -- so wide is the longest one, with room for the knob at the right

  part.people = UI.List(middle, 1, -6, MIDDLE - 2, floor((HIGH - TOP - 38) / ROW), ROW, function(row)
    Meter.Bar(row, bars, ROW, INSET)
    -- the one whose skills stand at the right
    row.way = MooSkin.Fill(UI.Art(row, "Chevron", INSET + bars + 1, -(ROW - 9) / 2, 9, 9, "OVERLAY"), "goldink")
  end, function(row, one)
    UI.Show(row.way, one.person.guid == whom)
    Meter.PaintPerson(row, one, one.index, one.most, Mode(), bars)
  end, function(one)
    whom = whom ~= one.person.guid and one.person.guid or nil
  end)

  x = x + MIDDLE + GAP

  local wide = RIGHT - 2 * INSET - 10

  part.who = UI.Line(view, "GameFontHighlight", x + 2, -TOP - 4, RIGHT - 122)
  part.rate = UI.Line(view, "GameFontNormalLarge", x + RIGHT - 122, -TOP, 120, "RIGHT")
  part.shares = Meter.Shares(view, x + 2, -TOP - 28, RIGHT - 4)

  local right = UI.Box(view, x, -TOP - 70, RIGHT, HIGH - TOP - 70, 0.7)

  part.skills = UI.List(right, 1, -6, RIGHT - 2, floor((HIGH - TOP - 80) / ROW), ROW, function(row) Meter.Bar(row, wide, ROW, INSET) end, function(row, one)
    Meter.PaintPart(row, one.part, one.most, wide)
  end)
end

local function RefreshFights()
  local some = Meter.Now() ~= nil or Meter.fights[1] ~= nil

  UI.Show(part.body, some)
  part.none:Set(not some and "Hit something, and you see here who did how much, and with what." or nil, "Test my DPS", function() tab = "test" end)

  if not some then
    return
  end

  local fight = Meter.Pick(picked)
  local ranks = Meter.Ranks(fight, Mode())
  local people, skills = {}, {}

  local fights = Fights()

  part.list.selected = nil

  for _, one in ipairs(fights) do
    part.list.selected = one.key == picked and one or part.list.selected
  end

  part.list:Set(fights)
  part.mode:Refresh()

  -- you're the first one whose skills it shows
  if fight and not (whom and fight.people[whom]) then
    whom = fight.people[UnitGUID("player")] and UnitGUID("player") or ranks[1] and ranks[1].person.guid or nil
  end

  for index, one in ipairs(ranks) do
    one.index, one.most = index, ranks[1].value
    one.hover = function() Meter.Tip(part.people, fight, one, Mode()) end
    people[index] = one
    part.people.selected = one.person.guid == whom and one or index > 1 and part.people.selected or nil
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
  BN.Verbatim(part.who, person and person.name or "")
  BN.Verbatim(part.rate, person and format("%s%s", BN.Short(total / Meter.Length(fight)), what == "healing" and " HPS" or what == "damage" and " DPS" or "") or "")

  local shares = {}

  for kind, amount in pairs(what ~= "taken" and total > 0 and kinds or {}) do
    shares[kind] = amount / total * 100
  end

  part.shares:Set(shares)
  part.share:Usable(ranks[1] ~= nil)
end

-- The tests

local CARD = 236

local function BuildTests(frame)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()
  part.tests = view

  local card = UI.Box(view, 0, -TOP, CARD, HIGH - TOP, 0.7)

  UI.Moo(card, 20, 12, -12, 52)
  UI.Line(card, "GameFontNormalLarge", 76, -16, CARD - 88):SetText("Test my DPS")
  MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 76, -38, CARD - 88), "soft"):SetText("A clean start, and only what you do yourself.")

  local words = MooSkin.Ink(UI.Label(card, "GameFontHighlightSmall", 12, -76, CARD - 24), "ink")

  words.airy = true
  words:SetText("1. Go to a training dummy. Every big city has some.\n2. Pick how long, and press Start.\n3. Hit it. Your first hit starts the clock.")
  words:SetSpacing(4)

  local times = {}

  for index, seconds in ipairs(Meter.TIMES) do
    times[index] = { seconds, BN.Clock(seconds), (CARD - 21) / #Meter.TIMES - 3 }
  end

  part.times = UI.Choice(card, 12, -172, times, Bars.Chosen, function(seconds) Bars.Test(seconds) Meter.Stop() end, 22)
  part.start = UI.Button(card, "Start", 12, -200, CARD - 24, function()
    if Meter.Test() then
      Meter.Stop()
    else
      Bars.Test(Bars.Chosen())
    end
  end, "main", 32)
  part.hint = UI.Label(card, "GameFontHighlightSmall", 12, -244, CARD - 24)
  part.hint.airy = true
  MooSkin.Ink(part.hint, "soft")

  local x = CARD + GAP
  local wide = WIDE - x
  local box = UI.Box(view, x, -TOP, wide, 128, 0.7)

  part.results = UI.List(box, 1, -4, wide - 2, 5, 24, function(row)
    row.dps = MooSkin.Ink(UI.Line(row, "GameFontHighlight", 12, -5, 104), "ink")
    row.line = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 120, -6, wide - 142), "soft")
  end, function(row, one)
    BN.Verbatim(row.dps, BN.Number(one.test.dps) .. " DPS")
    BN.Verbatim(row.line, When(one.test.seconds, one.test, one.test.at or 0) .. (one.test.build and ", " .. one.test.build or ""))
  end, function(one) result = one.test end)

  part.title = UI.Line(view, "GameFontNormalLarge", x + 2, -TOP - 142, wide - 180)
  part.more = MooSkin.Ink(UI.Line(view, "GameFontHighlightSmall", x + 2, -TOP - 164, wide - 4), "soft")
  part.kinds = Meter.Shares(view, x + 2, -TOP - 186, wide - 4)
  part.top = {}

  for index = 1, 6 do
    local row = CreateFrame("Frame", nil, view)

    row:SetPoint("TOPLEFT", x + 2, -TOP - 222 - (index - 1) * 20)
    row:SetWidth(wide - 4)
    row:SetHeight(20)
    Meter.Bar(row, wide - 4, 20)
    part.top[index] = row
  end

  part.tell = UI.Button(view, "Share", x + wide - 172, -TOP - 140, 84, function(self)
    Share(self, function() return result and { Meter.TestLine(result) } end)
  end, "plain", 22)
  UI.Tip(part.tell, "Share", "One line about this test into the chat that you pick, in English.")
  part.drop = UI.Button(view, "Delete", x + wide - 84, -TOP - 140, 84, function()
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

  part.results.selected = nil

  for _, one in ipairs(list) do
    part.results.selected = one.test == result and one or part.results.selected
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

    BN.Verbatim(part.title, BN.Number(result.dps) .. " DPS")
    part.more:SetText(format("%s, %s%s%s", BN.Tongue(result.foe or "?"), BN.Speak("%.0f%% critical", result.hits > 0 and result.crits / result.hits * 100 or 0), change and ", " ..
      BN.Speak(change >= 0 and "%.1f%% more than the last time" or "%.1f%% less than the last time", math.abs(change)) or "", result.foreign and ", " .. BN.Speak("with buffs of others: %s", result.foreign) or ""))
    part.kinds:Set(result.shares)

    for index, row in ipairs(part.top) do
      local one = result.top[index]

      UI.Show(row, one)

      if one then
        Meter.PaintTop(row, index, one, result.top[1][3], row:GetWidth())
      end
    end
  else
    part.title:SetText("")
    part.more:SetText("")

    for _, row in ipairs(part.top) do
      row:Hide()
    end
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

  local words = MooSkin.Ink(UI.Label(feed, "GameFontHighlightSmall", 2, -4, WIDE - 4), "soft")

  words.airy = true
  words:SetText("One line for each skill, dot and proc: its picture, what it did in the last seconds, and how often it hit. Easier to follow than floating numbers.")

  local half = (WIDE - GAP) / 2
  local left, right = UI.Box(feed, 0, -44, half, 176, 0.7), UI.Box(feed, half + GAP, -44, half, 176, 0.7)
  local ticks = {}

  part.feedOn = UI.Tick(left, "Show the combat feed", 16, -16, half - 32, function(on) Feed.Switch(on) end)

  for index, one in ipairs({ { "feedgot", "What hits me and what heals me, at the left" }, { "feedheals", "My own heals, too" }, { "feednames", "With the names of the skills" } }) do
    ticks[one[1]] = UI.Tick(left, one[2], 36, -20 - index * 28, half - 52, function(on)
      BN.opt[one[1]] = on
      Feed.Refresh()
    end)
  end

  part.feedTicks = ticks

  local at = half - 126

  part.feedWords = { UI.Line(right, "GameFontHighlightSmall", 16, -20, at - 24), UI.Line(right, "GameFontHighlightSmall", 16, -50, at - 24) }
  part.feedWords[1]:SetText("Only hits of at least")
  part.feedMin = UI.Drop(right, at, -15, 110, { { 0, "any size" }, { 10, "10K" }, { 100, "100K" }, { 1000, "1M" }, { 10000, "10M" }, { 100000, "100M" }, { 1000000, "1B" } }, function() return BN.opt.feedmin end, function(value)
    BN.opt.feedmin = value
  end, 22)
  part.feedWords[2]:SetText("How big it is")
  part.feedSize = UI.Drop(right, at, -45, 110, { { 70, "70%" }, { 85, "85%" }, { 100, "100%" }, { 120, "120%" }, { 150, "150%" }, { 200, "200%" } }, function() return BN.opt.feedsize end, function(value)
    BN.opt.feedsize = value
    Feed.Refresh()
  end, 22)
  part.feedMove = UI.Button(right, "", 16, -84, half - 32, function()
    Feed.Move(not Feed.moving)
    BN.Changed()
  end, "plain", 28)

  local hint = MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 16, -122, half - 32), "soft")

  hint.airy = true
  hint:SetText("While you move it, it shows made-up numbers. Once it's locked, clicks go through it.")
  hint = MooSkin.Ink(UI.Label(feed, "GameFontHighlightSmall", 2, -232, WIDE - 4), "soft")
  hint.airy = true
  hint:SetText("Large numbers: at least half of those hits were critical. /bull feed switches it on and off.")
end

local function RefreshFeed()
  part.feedOn:Set(BN.opt.feed)

  for name, tick in pairs(part.feedTicks) do
    tick:Set(BN.opt[name])
    tick:Usable(BN.opt.feed)
  end

  part.feedMin:Refresh()
  part.feedSize:Refresh()

  -- as long as it's off they change nothing
  for index, drop in ipairs({ part.feedMin, part.feedSize }) do
    drop:Usable(BN.opt.feed)
    MooSkin.Ink(part.feedWords[index], BN.opt.feed and "ink" or "faint")
  end

  part.feedMove:Words(BN.Feed.moving and "Lock it" or "Put it somewhere else")
  -- while it can be dragged, locking it is what comes next
  part.feedMove:Look(BN.Feed.moving and "main" or "plain")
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

  local box = UI.Box(view, 0, -TOP - 28, NOTES, HIGH - TOP - 28, 0.7)

  part.logs = UI.List(box, 1, -4, NOTES - 2, floor((HIGH - TOP - 60) / FIGHT), FIGHT, function(row) FightRow(row, NOTES) end, function(row, one)
    BN.Verbatim(row.name, BN.Tongue(one.fight.name or "?"))
    BN.Verbatim(row.line, format("%s DPS, %s", BN.Short(one.fight.dps or 0), When(one.fight.seconds, one.fight, one.fight.at or 0)))
    row.boss:SetText(one.fight.boss and "Boss" or "")
  end, function(one)
    chosen, piece = chosen ~= one.fight and one.fight or nil, 1
  end)
  part.logSum = MooSkin.Ink(UI.Line(box, "GameFontHighlightSmall", 12, -(HIGH - TOP - 48), NOTES - 24), "soft")

  local x = NOTES + GAP
  local wide = WIDE - x

  part.logOn = UI.Tick(view, "Write down my own fights", x + 2, -TOP - 1, floor(wide / 2) - 6, function(on)
    BN.opt.fightlog = on
    BN.Changed()
  end)
  UI.Tip(part.logOn, "Write down my own fights", "At level 80, fights of 20 seconds or more, bosses, and every test of your DPS: how much damage, where it came from, and your Echoes, talents, glyphs, gear, affixes and stats. The last 400 are kept.")
  part.logSend = UI.Tick(view, "Share short results", x + floor(wide / 2), -TOP - 1, floor(wide / 2), function(on)
    BN.opt.fightsend = on
    BN.Changed()
  end)
  UI.Tip(part.logSend, "Share short results", "So that Moophisto can work out better builds from them. Every five minutes at most, one of your fights at level 80 goes through the hidden channel, in which everybody with this addon already shares builds: damage, the target, where it came from, buffs and debuffs, and your build: class, talents, glyphs, Echoes, affixes, gear, enchants and gems. Moophisto's addon writes it down without your name.")

  MooSkin.Ink(UI.Line(view, "GameFontHighlight", x + 2, -TOP - 26, wide - 4), "ink"):SetText("For a spreadsheet or a program.")

  local words = MooSkin.Ink(UI.Label(view, "GameFontHighlightSmall", x + 2, -TOP - 45, wide - 4), "soft")

  words:SetText("Only your own fights, without your name, to work out which build is best. Fights against players stay out. Click a fight to see only that one, and click it again for all of them.")
  words:SetSpacing(2)
  part.logHow = UI.Choice(view, x, -TOP - 90, { { true, "Table", 90, "For a spreadsheet: one row for each fight. Paste it into the first cell." }, { false, "Everything", 90, "Lines of JSON, for a program or an AI: each fight with all of its numbers, and each build." } },
    function() return plain end, function(value) plain, piece = value, 1 end, 20)
  part.logBack = UI.Button(view, "<", x + wide - 150, -TOP - 90, 22, function() piece = piece - 1 end, "quiet", 20)
  part.logPart = UI.Line(view, "GameFontHighlightSmall", x + wide - 126, -TOP - 94, 102, "CENTER")
  part.logNext = UI.Button(view, ">", x + wide - 22, -TOP - 90, 22, function() piece = piece + 1 end, "quiet", 20)

  local high = HIGH - TOP - 150

  part.logText = UI.Code(view, x, -TOP - 116, wide, high, 60000)
  part.logMark = UI.Button(view, "Select all, then Ctrl+C", x, -TOP - 126 - high, 190, function()
    part.logText:SetFocus()
    part.logText:HighlightText()
  end, "plain", 24)
  UI.Tip(part.logMark, "Select all, then Ctrl+C", "Then press Ctrl+C, and paste it wherever you like with Ctrl+V.")
  part.logClear = UI.Button(view, "Delete the log", x + wide - 130, -TOP - 126 - high, 130, function()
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
  part.logs.selected = nil

  for _, one in ipairs(list) do
    part.logs.selected = chosen and one.fight == chosen and one or part.logs.selected
  end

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
  part.tabs = UI.Choice(frame, 0, 0, { { "fights", "Fights", 60 }, { "test", "DPS test", 92 }, { "feed", "Combat feed", 92 }, { "log", "Fight log", 96 } }, function() return tab end, function(value) tab = value end, 22, true)
  MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", WIDE - 292, -5, 124, "RIGHT"), "soft"):SetText("Bars on the screen")
  part.bars = UI.Drop(frame, WIDE - 160, 0, 160, { { "fight", "Only in a fight", "They come with a fight and go a moment after it. They stay away when you have another meter." }, { "auto", "In dungeons and raids", "They stay away when you have another meter." }, { "on", "Always" }, { "off", "Never", "It goes on counting, and this page has all of it." } },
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
