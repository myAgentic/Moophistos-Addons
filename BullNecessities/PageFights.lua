-- Moo's Bossmods: at the left the raids and dungeons with their bosses, at the right what the chosen one does and when, and below that what you want to see of it

local _, BN = ...

local UI, Fights, Bars = BN.UI, BN.Fights, BN.BossBars
local format = string.format

local LEFT, RIGHT = 226, 416            -- how wide the two sides are
local ROWS, HIGH = 10, 21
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
    list[index] = { index, (one == here and UI.GREEN or "") .. one.name .. (one == here and "|r" or "") }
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

    tooltip:AddLine(BN.Tongue(one.off and "Click: show it again" or "Click: don't show this one"), 0.56, 0.86, 0.6)
  end
end

local function Record()
  local was = Fights.Record(boss)
  local best = was.best and was.mode and was.best[was.mode]

  if not was.k and not was.w then
    return BN.Tongue("You haven't fought this one with the Bossmods yet")
  end

  return BN.Speak("Won %s, lost %s", BN.Tongue(BN.Plural(was.k or 0, "time")), BN.Tongue(BN.Plural(was.w or 0, "time"))) .. (best and ", " .. BN.Speak("best time %s", BN.Clock(best)) or "")
end

function page.running()
  return Fights.Now() ~= nil and not Fights.Trying()
end

function page.build(frame)
  part.place = UI.Drop(frame, 0, 0, LEFT, Options, Chosen, function(index)
    place, boss = Fights.Places()[index], nil
    BN.Changed()
  end, 22)
  UI.Tip(part.place, "Which raid or dungeon", "The green one is where you are right now.")

  local box = UI.Box(frame, 0, -28, LEFT, ROWS * HIGH + 2)

  part.bosses = UI.List(box, 1, -1, LEFT - 2, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 7, -5, LEFT - 60)
    row.won = UI.Line(row, "GameFontHighlightSmall", LEFT - 60, -5, 42, "RIGHT")
  end, function(row, one)
    local was = one.won

    row.name:SetText(one.boss.name)
    row.won:SetText(was and was > 0 and UI.GREEN .. was .. "x|r" or "")
  end, function(one)
    boss = one.boss

    if Fights.Trying() then
      Fights.Try(nil)
    end

    BN.Changed()
  end)

  -- what you want to see
  local y = -ROWS * HIGH - 40

  local function Tick(name, option, words, x, high, tip)
    part[name] = UI.Tick(frame, words, x, high, LEFT, function(value)
      BN.opt[option] = value
      Bars.Look()
      BN.Changed()
    end)
    UI.Tip(part[name], words, tip)
  end

  Tick("bars", "bossbars", "Bars for what comes next", 0, y, "The next one is on top. A red one can come any moment.")
  Tick("words", "bosswarn", "Big words for what to do", 0, y - 20, "Like \"Spread out\" or \"Stop casting\", right when it matters, and a bit before when you have to get ready.")
  Tick("sound", "bosssound", "With sounds", 0, y - 40, "The game's own sound for raid warnings, and a quieter one for what matters less.")
  Tick("both", "bossboth", "Also next to another boss addon", 0, y - 60,
    "With Deadly Boss Mods, BigWigs or Deus Vox Encounters in your game this module shows nothing by itself, so that you don't see everything twice. It still measures and counts. With the tick both show what they know.")

  -- at the right: one boss
  part.title = UI.Line(frame, "GameFontNormalLarge", LEFT + 12, -2, RIGHT - 10)
  part.record = UI.Line(frame, "GameFontHighlightSmall", LEFT + 12, -22, RIGHT - 10)
  part.record:SetTextColor(0.72, 0.67, 0.74)

  local right = UI.Box(frame, LEFT + 10, -40, RIGHT, ROWS * HIGH + 22)

  part.right = right

  for _, head in ipairs({ { "What he does", 29, 140, "LEFT" }, { "What you do", 176, 120, "LEFT" }, { "First", 290, 50, "RIGHT" }, { "Then every", 340, 62, "RIGHT" } }) do
    local label = UI.Line(right, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    label:SetText(head[1])
    label:SetTextColor(0.66, 0.6, 0.68)
  end

  part.spells = UI.List(right, 1, -20, RIGHT - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 5, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 144)
    row.what = UI.Line(row, "GameFontHighlightSmall", 175, -5, 118)
    row.first = UI.Line(row, "GameFontHighlightSmall", 289, -5, 50, "RIGHT")
    row.again = UI.Line(row, "GameFontHighlightSmall", 339, -5, 62, "RIGHT")
  end, function(row, one)
    local advice = Fights.Advice(one)

    row.icon:SetTexture(one.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.name:SetText(one.name)
    row.what:SetText(advice and advice[1] or "")
    row.what:SetTextColor(1, 0.83, 0.45)
    row.first:SetText(Cell(one.new1, one.new2, one.old1, one.old2))
    row.again:SetText(Cell(one.newa, one.newb, one.olda, one.oldb))
    row:SetAlpha((one.off or one.often) and 0.4 or 1)
  end, function(one)
    Fights.SetOff(boss, one.name, not one.off)
  end)

  part.legend = UI.Line(frame, "GameFontHighlightSmall", LEFT + 12, -ROWS * HIGH - 67, RIGHT - 10)
  part.legend:SetTextColor(0.72, 0.67, 0.74)
  part.try = UI.Button(frame, "", LEFT + 10, y - 44, 132, function()
    Bars.Move(false)
    Fights.Try(not Fights.Trying() and boss or nil)
  end, "main", 26)
  UI.Tip(part.try, "Try it", "Half a minute of a made-up fight against this boss. Nothing of it is counted.")
  part.move = UI.Button(frame, "", LEFT + 148, y - 44, 132, function() Bars.Move(not Bars.Moving()) end, "plain", 26)
  UI.Tip(part.move, "Move them", "Then you can drag the bars and the words anywhere. Right-click them for bigger and smaller.")
  part.pull = UI.Button(frame, "", LEFT + 286, y - 44, 140, function() Fights.Pull(Fights.Pulling() and 0 or PULL) end, "plain", 26)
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
  part.record:SetText(boss and Record() or "")
  part.spells:Set(spells, "I don't know yet what this one does. After a few fights it stands here.")
  part.legend:SetText(UI.GREY .. BN.Tongue("Gray: seconds in the original game") .. "|r   " .. UI.GREEN .. BN.Tongue("Green: measured here") .. "|r")
  part.bars:Set(BN.opt.bossbars)
  part.words:Set(BN.opt.bosswarn)
  part.sound:Set(BN.opt.bosssound)
  part.both:Set(BN.opt.bossboth)
  part.try:Words(Fights.Trying() and "Stop" or "Try it")
  part.try:Usable(boss ~= nil and (spells[1] ~= nil or Fights.Trying()) and (Fights.Now() == nil or Fights.Trying()))
  part.move:Words(Bars.Moving() and "Done moving" or "Move them")
  part.move:Look(Bars.Moving() and "on" or "plain")
  part.pull:Words(Fights.Pulling() and "No pull yet" or format("Pull in %d seconds", PULL))
  BN.HeadLine(Fights.Silent() and BN.Speak("%s is on, so this one is silent and only measures", other) or "Times from the original game, until it has measured its own")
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
