-- The page MooQuest: everything that's in your quest log, sorted by what it is, and on a tab of its own what the list on the screen shows and how it looks. A line there does the same as one on the screen: a click
-- and Moophisto leads there, a right-click has the rest. See QuestList.lua and QuestBar.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Quests, Bar = BN.UI, BN.MooQuest, BN.QuestBar
local format = string.format

local WIDE = BN.WIDE
local TOP = 32                          -- below the two tabs
local RIGHT, HALF = 340, 312            -- where the right side of the settings begins, and how wide each side is
local ROW, ROWS = 34, 8
local STEP = 24
local VIEWS = { { "log", "Quest log", 96 }, { "how", "Settings", 96 } }
local ORDERS = { { "near", "Nearest first" }, { "pays", "Best pay first" } }

local part = {}
local view = "log"

local function Build(frame)
  part.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value)
    view = value
    BN.Changed()
  end, 22, true)
  part.own = UI.Tick(frame, "Show it on your screen", WIDE - 158, -2, 158, function(on)
    if on then
      Bar.On()
    else
      Bar.Off()
    end
  end)
  UI.Tip(part.own, "Show it on your screen", "Your objectives at the right of the screen, in place of Ebonhold's list. Without the tick, Ebonhold's is back.")

  for _, name in ipairs({ "log", "how" }) do
    part[name] = CreateFrame("Frame", nil, frame)
    part[name]:SetPoint("TOPLEFT", 0, -TOP)
    part[name]:SetWidth(WIDE)
    part[name]:SetHeight(BN.HIGH - TOP)
  end

  local how, log = part.how, part.log

  UI.Line(how, "GameFontNormal", 0, 0, HALF):SetText("What it shows")
  part.ticks, part.signs = {}, {}

  for index, one in ipairs(Quests.SECTIONS) do
    local y = -24 - (index - 1) * STEP

    part.signs[index] = UI.Flat(how, one[6], 21, y - 1, 15)
    part.signs[index]:SetVertexColor(one[3], one[4], one[5])
    part.ticks[one[7]] = UI.Tick(how, one[2], 0, y, HALF, function(on) BN.opt[one[7]] = on end)
    part.ticks[one[7]].label:SetPoint("TOPLEFT", 42, -4)
    part.ticks[one[7]].label:SetWidth(HALF - 42)
    UI.Tip(part.ticks[one[7]], one[2], one[8])
  end

  UI.Line(how, "GameFontNormal", RIGHT, 0, HALF):SetText("How it looks")

  for index, one in ipairs({ { "questinfo", "Distance, count and pay", "The small words: how far it is, how often it can still be done, and what it pays. Without them each thing takes one line." },
    { "questall", "All quests in your log", "Also those of the game's own that you aren't watching." }, { "questlock", "Lock its place", "So nobody moves it by mistake." } }) do
    part.ticks[one[1]] = UI.Tick(how, one[2], RIGHT, -24 - (index - 1) * STEP, HALF, function(on) BN.opt[one[1]] = on end)
    UI.Tip(part.ticks[one[1]], one[2], one[3])
  end

  local y = -24 - 3 * STEP - 12

  part.size = UI.Slider(how, RIGHT, y, 148, "Size", 70, 150, 5, function() return BN.opt.questsize end, function(value)
    BN.opt.questsize = value
    BN.Changed()
  end)
  part.back = UI.Slider(how, RIGHT + 164, y, 148, "Background", 0, 100, 10, function() return BN.opt.questback end, function(value)
    BN.opt.questback = value
    BN.Changed()
  end)
  part.home = UI.Button(how, "Reset position", RIGHT, y - 44, 148, function()
    BN.SetPlace("quests", nil)
    BN.SetPlace("questshape", nil)

    if Bar.Frame() then
      Bar.Seat()
    end

    BN.Changed()
  end, "quiet", 22)

  part.title = UI.Line(log, "GameFontNormalLarge", 0, 0, 400)
  part.order = UI.Drop(log, WIDE - 158, 2, 158, ORDERS, function() return BN.opt.questsort end, function(value)
    BN.opt.questsort = value
    BN.Changed()
  end, 20)
  MooSkin.Ink(part.title, "ink")
  UI.Box(log, 0, -25, WIDE, ROWS * ROW + 2, 0.75)
  part.list = UI.List(log, 1, -26, WIDE - 2, ROWS, ROW, function(row)
    row.sign = UI.Flat(row, 49, 8, -8, 17, "ARTWORK")
    row.title = UI.Line(row, "GameFontHighlight", 32, -3, 200)
    row.words = UI.Line(row, "GameFontHighlightSmall", 32, -19, 200)
    row.count = UI.Line(row, "GameFontHighlight", 0, 0, 70, "RIGHT")
    row.count:ClearAllPoints()
    row.count:SetPoint("TOPRIGHT", -14, -3)
    row.note = UI.Line(row, "GameFontHighlightSmall", 0, 0, 120, "RIGHT")
    row.note:ClearAllPoints()
    row.note:SetPoint("TOPRIGHT", -14, -12)
    MooSkin.Ink(row.note, "soft")
    MooSkin.Ink(row.count, "ink")
    MooSkin.Ink(row.words, "soft")
  end, function(row, item)
    local one, color = item.row, item.section.color
    local wide = WIDE - 60

    row.row, row.color = one, color
    UI.Show(row.note, not one)
    UI.Show(row.words, one)
    UI.FlatAt(row.sign, one and (one.done and Quests.SIGNS.done or Quests.SIGNS[one.kind]) or item.section.sign)

    if not one then
      row.sign:SetVertexColor(color[1], color[2], color[3])
    else
      MooSkin.Fill(row.sign, one.failed and "bad" or one.done and "good" or Quests.Led() == one.key and "gold" or "soft")
    end

    row.title:ClearAllPoints()

    if not one then
      -- the title of a section
      row.title:SetPoint("TOPLEFT", 32, -10)
      row.title:SetWidth(wide - 110)
      MooSkin.Ink(row.title, "soft")
      BN.Verbatim(row.note, item.section.note or "")
      BN.Verbatim(row.title, item.section.title)
      BN.Verbatim(row.count, "")
      return
    end

    local hidden = one.section == "quest" and not BN.opt.questall and not Quests.Watched(one.quest)

    row.title:SetPoint("TOPLEFT", 32, -3)
    row.title:SetWidth(wide - 70)
    MooSkin.Ink(row.title, one.done and "soft" or Quests.Led() == one.key and "goldink" or "ink")
    BN.Verbatim(row.title, one.quest and one.section ~= "board" and Quests.Short(one.quest.title) or one.title)
    BN.Verbatim(row.count, one.need and not one.done and format("%d/%d", one.have, one.need) or "")
    row.words:SetWidth(wide - 20)

    local words = {}

    for _, text in ipairs({ one.zone and one.zone ~= BN.zone and one.zone.name or one.spot and one.spot.name or false, not one.boss and Bar.Far(one) or false, Bar.Below(one) or false }) do
      words[#words + 1] = text or nil
    end

    if hidden then
      table.insert(words, 1, BN.Tongue("not on the screen"))
    elseif not words[1] and one.part then
      words[1] = one.part.text
    end

    BN.Verbatim(row.words, table.concat(words, "   "))
  end, function(item, which, row)
    if not item.row then
      return
    elseif which == "RightButton" then
      Bar.Menu(row)
    elseif Quests.Lead(item.row) then
      PlaySound("igMiniMapOpen")
    end
  end)

  y = -26 - ROWS * ROW - 12
  part.take = UI.Button(log, "", 0, y, 160, function() BN.Local.Pick() end, "main", 24)
  UI.Tip(part.take, "Pick up what's here", "Everything that the call board has for the place where you are. What you've taken the tick off on the page Moo's Routes stays there.")
  part.turn = UI.Button(log, "", 172, y, 160, Quests.TurnIn, "plain", 24)
  UI.Tip(part.turn, "Turn in what's done", "Everything that's done, also from other zones. Next to a call board, or anywhere with the Toolbelt's.")
  part.foot = UI.Line(log, "GameFontHighlightSmall", 344, y - 7, WIDE - 344, "RIGHT")
  MooSkin.Ink(part.foot, "soft")
end

local function Refresh()
  part.views:Refresh()
  UI.Show(part.log, view == "log")
  UI.Show(part.how, view == "how")
  part.own:Set(BN.opt.ownquests)

  for option, tick in pairs(part.ticks) do
    tick:Set(BN.opt[option])
    tick:Usable(BN.opt.ownquests)
  end

  part.size:Refresh()
  part.back:Refresh()
  part.order:Refresh()

  local list = {}

  for _, section in ipairs(Quests.Sections(true)) do
    Quests.Sort(section.rows)
    list[#list + 1] = { section = section }

    for _, row in ipairs(section.rows) do
      list[#list + 1] = { section = section, row = row, hover = function(tip) Bar.Tip(tip, row, section.color) end }
    end
  end

  part.list:Set(list, "Nothing to do right now. Any zone's call board has something for you, and the button below takes what it has for the zone you're in.")
  part.title:SetText(BN.Speak("Your quest log: %d of %d", BN.QuestCount(), BN.MAX_QUESTS))

  local waits, done = BN.Local.Count(), #BN.Finished()

  part.take:Words(waits > 0 and BN.Speak(waits == 1 and "Take 1 contract here" or "Take %d contracts here", waits) or "Take all")
  part.take:Usable(waits > 0)
  part.turn:Words(done > 0 and BN.Speak("Turn in %d", done) or "Turn in all")
  part.turn:Usable(done > 0 and BN.CanBoard())

  local daily = BN.Resets()

  part.foot:SetText(daily > 0 and BN.Speak("new ones in %s", BN.Long(daily)) or "")
end

BN.Page({ name = "mooquest", title = "MooQuest", plain = "your objectives", moo = 30, hat = "HatRoutes", tip =
  "Everything that's to do in one list: the dungeon that you're in, the Spirit Healer's contract, the call board, professions, raids, events and your quests. On the screen, in the place of Ebonhold's.",
  build = Build, refresh = Refresh, show = function(more) view = more == "how" and "how" or more == "log" and "log" or view end, parts = function()
    part.bar, part.first, part.last = Bar.Frame(), part.ticks and part.ticks.questplace, part.ticks and part.ticks.questmedal

    return part
  end })

BN.Start(function()
  BN.Every(1, function()
    if BN.PageOpen("mooquest") then
      BN.Changed()
    end
  end)
end)
