-- Moo's Bossmods: at the left the raids and dungeons with their bosses, at the right what the chosen one does and when, and below that what you want to see of it

local _, BN = ...

local UI, Fights, Bars = BN.UI, BN.Fights, BN.BossBars
local format = string.format

local LEFT, GAP = 220, 16               -- how wide the left side is, and the room between the two
local RIGHT = BN.WIDE - LEFT - GAP
local APART = 36
local ROWS, HIGH = 10, 23
local STAT = 52                         -- one of the numbers beside a boss's name
local PULL = 10                         -- seconds of the button's countdown

local page = { name = "bossmods", title = "Moo's Bossmods", plain = "boss timers", moo = 15, tip =
  "Bars for what a boss does next, and big words when there's something to do. It knows the times of the original game, measures what Ebonhold's bosses really do, and goes by that." }

local part = {}
local place, boss                       -- what's chosen

-- what's chosen first: where you are, or the first raid
local function Ready()
  local all = Fights.Places()

  place = place or Fights.Here() or all[1]
  boss = boss and boss.place == place and boss or place and place[1]
end

local function Options()
  local list, here = {}, Fights.Here()

  for index, one in ipairs(Fights.Places()) do
    list[index] = { index, one == here and UI.GREEN .. BN.Speak("%s, you're here", one.name) .. "|r" or one.name }
  end

  return list
end

local function Chosen()
  for index, one in ipairs(Fights.Places()) do
    if one == place then
      return index
    end
  end
end

-- "15-20"
local function Span(low, high)
  if not low then
    return nil
  end

  low, high = BN.Round(low), BN.Round(high or low)

  return low == high and tostring(low) or low .. "-" .. high
end

local function Cell(new1, new2, old1, old2)
  return new1 and UI.GREEN .. Span(new1, new2) .. "|r" or old1 and UI.GREY .. Span(old1, old2) .. "|r" or UI.GREY .. "-|r"
end

local function Hover(one)
  return function(tooltip)
    if one.id then
      tooltip:SetHyperlink("spell:" .. one.id)
    else
      tooltip:SetText(BN.Tongue(one.name), 1, 0.82, 0.4)
    end

    local advice = Fights.Advice(one)

    if advice then
      tooltip:AddLine(BN.Tongue(advice[1]), 1, 0.7, 0.28, 1)
    end

    if one.old1 then
      tooltip:AddLine(BN.Speak("Original game: first after %s seconds", Span(one.old1, one.old2)), 0.7, 0.66, 0.72)
    end

    if one.olda then
      tooltip:AddLine(BN.Speak("Original game: every %s seconds", Span(one.olda, one.oldb)), 0.7, 0.66, 0.72)
    end

    if one.new1 then
      tooltip:AddLine(BN.Speak("Seen here: first after %s seconds", Span(one.new1, one.new2)), 0.49, 0.94, 0.54)
    end

    if one.newa then
      tooltip:AddLine(BN.Speak("Seen here: every %s seconds", Span(one.newa, one.newb)), 0.49, 0.94, 0.54)
    end

    tooltip:AddLine(BN.Tongue(one.off and "Click to show it again." or "Click: don't show this one"), 0.56, 0.86, 0.6)
  end
end

-- a line below his name, and then won, lost and the best time, when there has been a fight
local function Record()
  local was = Fights.Record(boss)
  local best = was.best and was.mode and was.best[was.mode]

  if not was.k and not was.w then
    return BN.Tongue("Not fought yet, so these are the original game's times")
  end

  return boss.place.name, was.k or 0, was.w or 0, best and BN.Clock(best) or "-"
end

function page.running()
  return Fights.Now() ~= nil and not Fights.Trying()
end

function page.build(frame)
  part.place = UI.Drop(frame, 0, 0, LEFT, Options, Chosen, function(index)
    place, boss = Fights.Places()[index], nil
    BN.Changed()
  end, 24)
  UI.Tip(part.place, "Which raid or dungeon", "The green one is where you are right now.")

  local box = UI.Box(frame, 0, -32, LEFT, ROWS * HIGH + 4)

  part.bosses = UI.List(box, 1, -2, LEFT - 2, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 11, -6, LEFT - 76)
    row.won = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", LEFT - 62, -6, 24, "RIGHT"), "soft")
    row.tick = MooSkin.Fill(UI.Art(row, "Tick", LEFT - 34, -7, 9, 9, "OVERLAY"), "good")
  end, function(row, one)
    local won = (one.won or 0) > 0

    row.name:SetText(one.boss.name)
    row.won:SetText(won and tostring(one.won) or "")
    UI.Show(row.tick, won)
  end, function(one)
    boss = one.boss

    if Fights.Trying() then
      Fights.Try(nil)
    end

    BN.Changed()
  end)

  -- what you want to see
  local y = -ROWS * HIGH - 50

  local function Tick(name, option, words, x, high, tip)
    part[name] = UI.Tick(frame, words, x, high, LEFT, function(value)
      BN.opt[option] = value
      Bars.Look()
      BN.Changed()
    end)
    UI.Tip(part[name], words, tip)
  end

  Tick("bars", "bossbars", "Bars for what comes next", 0, y, "The next one is on top. A red one can come any moment.")
  Tick("words", "bosswarn", "Large alerts for what to do", 0, y - 24, "Like \"Spread out\" or \"Stop casting\", right when it matters, and a bit before when you have to get ready.")
  Tick("sound", "bosssound", "With sounds", 0, y - 48, "The game's own sound for raid warnings, and a quieter one for what matters less.")
  Tick("both", "bossboth", "Also next to another boss addon", 0, y - 72,
    "With Deadly Boss Mods, BigWigs or Deus Vox Encounters in your game this module shows nothing by itself, so that you don't see everything twice. It still measures and counts. With the tick both show what they know.")

  -- at the right: one boss
  local x = LEFT + GAP

  part.title = UI.Line(frame, "GameFontNormalLarge", x, -2, RIGHT - 3 * STAT - 12)
  part.record = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", x, -23, RIGHT), "soft")
  part.stats = {}

  for index, name in ipairs({ "Won", "Lost", "Best time" }) do
    local at = x + RIGHT - (4 - index) * STAT - 12
    local wide = index < 3 and STAT or STAT + 12

    part.stats[index] = { UI.Line(frame, "GameFontNormalLarge", at, -2, wide, "RIGHT"), MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", at, -23, wide, "RIGHT"), "soft") }
    part.stats[index][2]:SetText(name)
  end

  local right = UI.Box(frame, x, -44, RIGHT, ROWS * HIGH + 28)
  local first, again = RIGHT - 158, RIGHT - 84            -- the two columns of numbers

  part.right = right

  for _, head in ipairs({ { "Ability", 36, 108, "LEFT" }, { "What you do", 150, 84, "LEFT" }, { "First (s)", first - 20, 64, "RIGHT" }, { "Then every (s)", again - 12, 80, "RIGHT" } }) do
    MooSkin.Ink(UI.Line(right, "GameFontHighlightSmall", head[2], -7, head[3], head[4]), "faint"):SetText(head[1])
  end

  part.spells = UI.List(right, 1, -26, RIGHT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 10, -3, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 35, -6, 110)
    row.what = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 149, -6, first - 142), "soft")
    row.first = UI.Line(row, "GameFontHighlightSmall", first - 1, -6, 44, "RIGHT")
    row.again = UI.Line(row, "GameFontHighlightSmall", again + 23, -6, 44, "RIGHT")
    -- a dot behind what was measured here, so that it isn't only the color that says so
    row.seen = { MooSkin.Fill(UI.Art(row, "Dot", first + 46, -9, 5, 5, "OVERLAY"), "good"), MooSkin.Fill(UI.Art(row, "Dot", again + 70, -9, 5, 5, "OVERLAY"), "good") }
  end, function(row, one)
    local advice = Fights.Advice(one)

    row.icon:SetTexture(one.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.name:SetText(one.name)
    row.what:SetText(one.off and "Hidden" or advice and advice[1] or "")
    row.first:SetText(Cell(one.new1, one.new2, one.old1, one.old2))
    row.again:SetText(Cell(one.newa, one.newb, one.olda, one.oldb))
    UI.Show(row.seen[1], one.new1)
    UI.Show(row.seen[2], one.newa)
    row:SetAlpha(one.off and 0.7 or one.often and 0.5 or 1)
  end, function(one)
    Fights.SetOff(boss, one.name, not one.off)
  end)

  local low = -ROWS * HIGH - 82

  MooSkin.Fill(UI.Art(frame, "Dot", x, low - 4, 5, 5, "OVERLAY"), "good")
  part.legend = MooSkin.Ink(UI.Line(frame, "GameFontHighlightSmall", x + 12, low, RIGHT - 12), "soft")
  part.legend:SetText("With a dot: measured here. The others are from the original game.")

  -- the one that your whole group sees stands apart from the two for the look of it
  local wide = (RIGHT - 8 - APART) / 3

  part.try = UI.Button(frame, "", x, -BN.HIGH + 30, wide, function()
    Bars.Move(false)
    Fights.Try(not Fights.Trying() and boss or nil)
  end, "main", 28)
  UI.Tip(part.try, "Show me how it looks", "Half a minute of a made-up fight against this boss. Nothing of it is counted.")
  part.move = UI.Button(frame, "", x + wide + 8, -BN.HIGH + 30, wide, function() Bars.Move(not Bars.Moving()) end, "plain", 28)
  UI.Tip(part.move, "Move the bars", "Then you can drag the bars and the words anywhere. Right-click them for bigger and smaller.")
  part.pull = UI.Button(frame, "", x + 2 * wide + 8 + APART, -BN.HIGH + 30, wide, function() Fights.Pull(Fights.Pulling() and 0 or PULL) end, "plain", 28)
  UI.Tip(part.pull, "Countdown to the pull", "Everybody in your group who has this addon sees it. In a raid only the leader and the assistants can do that. /bull pull 15 counts from 15.")
end

function page.refresh()
  Ready()

  local other, names, spells = Fights.Other(), {}, {}

  part.place:Refresh()
  part.bosses.selected = nil

  for index, one in ipairs(place or {}) do
    names[index] = { boss = one, won = Fights.Record(one).k }
    part.bosses.selected = one == boss and names[index] or part.bosses.selected
  end

  part.bosses:Set(names, "No bosses are known here.")

  for index, one in ipairs(boss and Fights.Spells(boss) or {}) do
    one.off = Fights.Off(boss, one.name)
    one.hover = Hover(one)
    spells[index] = one
  end

  part.title:SetText(boss and boss.name or "")

  local line, won, lost, best = "", nil, nil, nil

  if boss then
    line, won, lost, best = Record()
  end

  part.record:SetWidth(won and RIGHT - 3 * STAT - 24 or RIGHT)
  part.record:SetText(line)

  for index, stat in ipairs(part.stats) do
    local number = index == 1 and won or index == 2 and lost or index == 3 and best

    stat[1]:SetText(number and tostring(number) or "")
    UI.Show(stat[1], won)
    UI.Show(stat[2], won)
  end

  part.spells:Set(spells, "I don't know yet what this one does. After a few fights it stands here.")
  part.bars:Set(BN.opt.bossbars)
  part.words:Set(BN.opt.bosswarn)
  part.sound:Set(BN.opt.bosssound)
  part.both:Set(BN.opt.bossboth)
  part.try:Words(Fights.Trying() and "Stop" or "Show me how it looks")
  part.try:Usable(boss ~= nil and (spells[1] ~= nil or Fights.Trying()) and (Fights.Now() == nil or Fights.Trying()))
  part.move:Words(Bars.Moving() and "Done moving" or "Move the bars")
  part.move:Look(Bars.Moving() and "on" or "plain")
  part.pull:Words(Fights.Pulling() and "No pull yet" or format("Pull in %d seconds", PULL))
  BN.HeadLine(Fights.Silent() and BN.Speak("%s is on, so this one is silent and only measures", other) or "")
end

page.parts = function()
  return setmetatable({}, { __index = part })
end

BN.Page(page)

-- /bull boss: the page. /bull boss loken: with him.
function Fights.Find(text)
  local words = string.lower(strtrim(text or ""))

  if words ~= "" then
    for _, one in ipairs(Fights.Places()) do
      for _, who in ipairs(one) do
        if string.find(string.lower(who.name), words, 1, true) then
          place, boss = one, who
          return true
        end
      end
    end

    BN.Say("No boss is called like that: %s", text)
  end

  return false
end

BN.Start(function()
  Fights.Watch(function(what)
    if (what == "begin" or what == "end" or what == "pull" or what == "go") and BN.PageOpen("bossmods") then
      BN.Changed()
    end
  end)
end)
