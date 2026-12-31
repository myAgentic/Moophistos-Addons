-- The page MooQuest: what the list on the screen shows and how it looks at the left, and at the right everything that's in your quest log, sorted by what it is. A line there does the same as one on the screen: a click
-- and Moophisto leads there, a right-click has the rest. See QuestList.lua and QuestBar.lua.

local _, BN = ...

local UI, Quests, Bar = BN.UI, BN.MooQuest, BN.QuestBar
local format = string.format

local WIDE = BN.WIDE
local LEFT = 232                        -- how wide the left side is
local FROM = LEFT + 14
local ROW, ROWS = 31, 10
local STEP = 19
local ORDERS = { { "near", "the nearest first" }, { "pays", "what pays most first" } }

local part = {}

local function Build(frame)
  part.own = UI.Tick(frame, "In the place of Ebonhold's list", 0, 0, LEFT, function(on)
    if on then
      Bar.On()
    else
      Bar.Off()
    end
  end)
  UI.Tip(part.own, "In the place of Ebonhold's list", "The list at the right of your screen with all that's to do. Without the tick Ebonhold's own one is there again.")

  UI.Line(frame, "GameFontNormal", 0, -26, LEFT):SetText("What it shows")
  part.ticks, part.signs = {}, {}

  for index, one in ipairs(Quests.SECTIONS) do
    local y = -46 - (index - 1) * STEP

    part.signs[index] = UI.Flat(frame, one[6], 21, y - 1, 15)
    part.signs[index]:SetVertexColor(one[3], one[4], one[5])
    part.ticks[one[7]] = UI.Tick(frame, one[2], 0, y, LEFT, function(on) BN.opt[one[7]] = on end)
    part.ticks[one[7]].label:SetPoint("TOPLEFT", 42, -4)
    part.ticks[one[7]].label:SetWidth(LEFT - 42)
    UI.Tip(part.ticks[one[7]], one[2], one[8])
  end

  local y = -46 - #Quests.SECTIONS * STEP - 10

  UI.Line(frame, "GameFontNormal", 0, y, LEFT):SetText("How it looks")

  for index, one in ipairs({ { "questinfo", "Way, tally and pay below each line", "The small words: how far it is, how often it can still be done, and what it pays. Without them each thing takes one line." },
    { "questall", "All quests of your log", "Also those of the game's own that you aren't watching." }, { "questlock", "Keep it where it is", "Then nobody moves it by mistake." } }) do
    part.ticks[one[1]] = UI.Tick(frame, one[2], 0, y - 1 - index * STEP, LEFT, function(on) BN.opt[one[1]] = on end)
    UI.Tip(part.ticks[one[1]], one[2], one[3])
  end

  y = y - 4 * STEP - 5
  part.size = UI.Slider(frame, 0, y, 108, "How big", 70, 150, 5, function() return BN.opt.questsize end, function(value)
    BN.opt.questsize = value
    BN.Changed()
  end)
  part.back = UI.Slider(frame, 124, y, 108, "How dark", 0, 80, 10, function() return BN.opt.questback end, function(value)
    BN.opt.questback = value
    BN.Changed()
  end)
  part.home = UI.Button(frame, "Back to its first place", 0, y - 38, LEFT, function()
    BN.SetPlace("quests", nil)
    BN.SetPlace("questshape", nil)

    if Bar.Frame() then
      Bar.Seat()
    end

    BN.Changed()
  end, "quiet", 22)

  part.title = UI.Line(frame, "GameFontNormalLarge", FROM, 0, 230)
  part.order = UI.Drop(frame, WIDE - 158, 2, 158, ORDERS, function() return BN.opt.questsort end, function(value)
    BN.opt.questsort = value
    BN.Changed()
  end, 20)
  UI.Box(frame, FROM, -25, WIDE - FROM, ROWS * ROW + 2, 0.75)
  part.list = UI.List(frame, FROM + 1, -26, WIDE - FROM - 2, ROWS, ROW, function(row)
    row.sign = UI.Flat(row, 49, 8, -7, 17, "ARTWORK")
    row.title = UI.Line(row, "GameFontHighlight", 32, -3, 200)
    row.words = UI.Line(row, "GameFontHighlightSmall", 32, -17, 200)
    row.count = UI.Line(row, "GameFontHighlight", 0, 0, 70, "RIGHT")
    row.count:ClearAllPoints()
    row.count:SetPoint("TOPRIGHT", -14, -3)
    row.line = UI.Fill(row, 1, 1, 1, 0.1, "BORDER")
  end, function(row, item)
    local one, color = item.row, item.section.color
    local wide = WIDE - FROM - 60

    row.row, row.color = one, color
    UI.Show(row.line, not one)
    UI.Show(row.words, one)
    UI.FlatAt(row.sign, one and (one.done and Quests.SIGNS.done or Quests.SIGNS[one.kind]) or item.section.sign)
    row.sign:SetVertexColor(color[1], color[2], color[3])
    row.title:ClearAllPoints()

    if not one then
      -- the title of a section
      row.line:SetTexture(color[1], color[2], color[3], 0.13)
      row.title:SetPoint("TOPLEFT", 32, -9)
      row.title:SetWidth(wide - 40)
      row.title:SetTextColor(color[1], color[2], color[3])
      BN.Verbatim(row.title, item.section.title)
      BN.Verbatim(row.count, "")
      return
    end

    local hidden = one.section == "quest" and not BN.opt.questall and not Quests.Watched(one.quest)

    row.title:SetPoint("TOPLEFT", 32, -3)
    row.title:SetWidth(wide - 70)
    row.title:SetTextColor(one.done and 0.62 or 0.95, one.done and 0.6 or 0.92, one.done and 0.64 or 0.88)
    BN.Verbatim(row.title, one.quest and one.section ~= "board" and Quests.Short(one.quest.title) or one.title)
    BN.Verbatim(row.count, one.need and not one.done and format("%d/%d", one.have, one.need) or "")
    row.count:SetTextColor(color[1], color[2], color[3])
    row.words:SetWidth(wide - 20)
    row.words:SetTextColor(0.7, 0.66, 0.72)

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

  y = -26 - ROWS * ROW - 9
  part.take = UI.Button(frame, "", FROM, y, 128, function() BN.Local.Pick() end, "main", 24)
  UI.Tip(part.take, "Pick up what's here", "Everything that the call board has for the place where you are. What you've taken the tick off on the page Moo's Routes stays there.")
  part.turn = UI.Button(frame, "", FROM + 136, y, 128, Quests.TurnIn, "plain", 24)
  UI.Tip(part.turn, "Turn in what's done", "Everything that's done, also from other zones. Next to a call board, or anywhere with the Toolbelt's.")
  part.foot = UI.Line(frame, "GameFontHighlightSmall", FROM + 274, y - 7, WIDE - FROM - 274, "RIGHT")
  part.foot:SetTextColor(0.7, 0.65, 0.72)
end

local function Refresh()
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

  part.list:Set(list, "Nothing to do right now. The call board of any zone has something for you, and the button below takes what it has for the one where you are.")
  part.title:SetText(BN.Speak("Your quest log: %d of %d", BN.QuestCount(), BN.MAX_QUESTS))

  local waits, done = BN.Local.Count(), #BN.Finished()

  part.take:Words(waits > 0 and BN.Speak("Take %d here", waits) or "Nothing new here")
  part.take:Usable(waits > 0)
  part.turn:Words(done > 0 and BN.Speak("Turn in %d", done) or "Nothing is done yet")
  part.turn:Usable(done > 0 and BN.CanBoard())

  local daily = BN.Resets()

  part.foot:SetText(daily > 0 and BN.Speak("new ones in %s", BN.Long(daily)) or "")
end

BN.Page({ name = "mooquest", title = "MooQuest", plain = "your objectives", moo = 30, hat = "HatRoutes", tip =
  "Everything that's to do in one list: the dungeon that you're in, the Spirit Healer's contract, the call board, professions, raids, events and your quests. On the screen, in the place of Ebonhold's.",
  build = Build, refresh = Refresh, parts = function()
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
