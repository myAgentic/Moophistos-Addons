-- The page Professions for what has no recipes: what a gatherer finds and where, and what somebody should know about a profession that this character doesn't have yet. See Gather.lua for all of it, and
-- PageCrafts.lua for the page itself.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local TONES = { red = "bad", orange = "warn", yellow = "gold", green = "good", gray = "faint" }
local SAYS = { orange = "It gives you a skill point every time.", yellow = "It gives you a skill point nearly every time.", green = "It gives you a skill point now and then.",
  gray = "It doesn't give you skill points any more.", red = "Your skill is too low for it." }

local view = { teachers = {} }
local chosen                            -- what's picked on the list: its name

local function Showing(teacher)
  TP.ShowOnMap(teacher, teacher.name)
end

-- box: where the recipes are, below: the box under it, bar: the one with the big button
function TP.BuildGather(box, below, bar, wide)
  -- what one finds
  view.finds = CreateFrame("Frame", nil, box)
  view.finds:SetAllPoints()
  view.head = {}

  for index, one in ipairs({ { 26, 150 }, { 176, 46, "RIGHT" }, { 246, 180 }, { 432, 70, "RIGHT" } }) do
    view.head[index] = UI.Head(view.finds, one[1], -7, one[2], one[3])
  end

  view.head[2]:SetText("Skill")
  view.head[4]:SetText("Brings")
  view.list = UI.List(view.finds, 1, -23, wide - 2, 10, 21, { { 25, 150 }, { 175, 46, "RIGHT" }, { 245, 184 }, { 431, 70, "RIGHT" } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.id))
    row.text[1]:SetText(one.zone and one.name or TP.Colored(one.name, select(2, TP.Thing(tostring(one.id))) or 1))
    row.text[2]:SetText(one.need)
    row.text[3]:SetText(TP.ShortNames(one.where, 34))
    MooSkin.Ink(row.text[3], "soft")

    if not row.dot then
      row.dot = UI.Art(row, "Dot", 230, -8, 6, 6)
    end

    -- the game's colors for how well it teaches, the same as on the recipes
    MooSkin.Fill(row.dot, TONES[one.color])
    row.text[4]:SetText(one.worth and TP.Money(one.worth) or UI.GREY .. "-|r")
  end, function(one) chosen = one.name end)
  view.none = MooSkin.Ink(UI.Label(view.finds, "GameFontHighlightSmall", 40, -100, wide - 80, "CENTER"), "soft")
  view.text = UI.Label(below, "GameFontHighlightSmall", 14, -11, wide - 28)
  view.text:SetHeight(36)
  view.text:SetJustifyV("TOP")

  -- what to know about one that isn't there yet
  view.about = CreateFrame("Frame", nil, box)
  view.about:SetAllPoints()
  view.icon = UI.Icon(view.about, 16, -16, 36)
  view.title = UI.Label(view.about, "GameFontNormalLarge", 64, -18, wide - 80)
  view.none2 = MooSkin.Ink(UI.Label(view.about, "GameFontHighlightSmall", 64, -38, wide - 80), "soft")
  view.none2:SetText("You don't have this one yet.")
  view.good = UI.Label(view.about, "GameFontHighlight", 16, -66, wide - 32)
  view.good:SetHeight(44)
  view.good:SetJustifyV("TOP")
  UI.Line(view.about, 16, -148, wide - 32)
  view.room = UI.Label(view.about, "GameFontHighlightSmall", 16, -108, wide - 32)
  view.room:SetHeight(38)
  view.room:SetJustifyV("TOP")
  UI.Head(view.about, 16, -160, 200):SetText("Who teaches it")

  for index = 1, 2 do
    local y = -150 - index * 26
    local line = { name = UI.Label(view.about, "GameFontHighlight", 16, y - 4, 330) }

    line.go = UI.Quiet(UI.Push(view.about, "On the map", wide - 136, y, 120, function() Showing(line.teacher) end))
    view.teachers[index] = line
  end

  -- the game only lets a button of its own kind throw out a line
  view.fish = UI.Big(UI.Push(bar, "Throw out your line", TP.WIDE - 158, -8, 150, function() end))
  UI.Cover(view.fish, TP.CastFishing, TP.Changed)
  view.fish:Hide()
end

-- the other views of the page have the big button for themselves
function TP.HideGather()
  if view.fish then
    view.fish:Hide()
  end
end

-- what the page shows instead of recipes: name = the profession that's picked. Returns nil when that one has recipes, and else what its big button does.
function TP.RefreshGather(name, words, bar, main, icon)
  local mine

  for _, one in ipairs(TP.Finders()) do
    mine = mine or one.name == name and one or nil
  end

  local known = mine

  for _, one in ipairs(name and TP.Trades() or {}) do
    known = known or one.name == name and one or nil
  end

  -- a profession with recipes that this character has, or all of them
  if not name or known and not mine then
    view.last = nil
    UI.Show(view.finds, false)
    UI.Show(view.about, false)
    UI.Show(view.fish, false)
    view.text:SetText("")

    return nil
  end

  UI.Show(view.finds, mine)
  UI.Show(view.about, not mine)

  if not mine then
    local about = TP.AboutTrade(name)

    view.icon:SetTexture(icon)
    view.title:SetText(about.title)
    view.good:SetText(about.good .. (about.with and format(" It goes well with %s.", about.with) or ""))
    view.room:SetText(about.more and "Everybody can learn it, on top of his two main professions." or about.room and (about.free == 1 and "You have room for one more main profession." or
      "You can have two main professions, and there's room for this one.") or UI.ORANGE .. "You have your two main professions already.|r Whoever wants this one has to unlearn one of them first, in the "
      .. "window with your skills (the key K).")

    for index, line in ipairs(view.teachers) do
      local teacher = about.teachers[index]

      line.teacher = teacher
      line.name:SetText(format("%s %sin %s|r", teacher.name, UI.GREY, teacher.city))
    end

    view.last = nil
    view.text:SetText("The first step costs next to nothing. After that you come back whenever your skill is at its limit: 75, 150, 225, 300, 375.")
    UI.Show(view.fish, false)
    bar:Write(format("Learn %s", about.title), format("From %s in %s.", about.teachers[1].name, about.teachers[1].city), "", icon)
    main:SetText("Show me")
    UI.Enable(main, true)

    return function() Showing(about.teachers[1]) end
  end

  -- one that gathers
  local list, one = {}, nil

  for _, find in ipairs(TP.Finds(name)) do
    if words == "" or TP.HasWord(find.name, words) or TP.HasWord(find.where, words) then
      local fair = TP.Fair(tostring(find.id))

      find.color, find.worth = TP.FindColor(find.need, mine.rank), fair and TP.Net(fair) or nil
      find.link = not find.zone and TP.Link(tostring(find.id)) or nil
      find.tipTitle, find.tip = find.zone and find.name or nil, find.zone and "What bites there: " .. find.where or nil
      list[#list + 1] = find
      one = one or chosen == find.name and find or nil
    end
  end

  -- what nobody has clicked: the last one that he can do
  for _, find in ipairs(one and {} or list) do
    one = (find.color ~= "red" or not one) and find or one
  end

  view.head[1]:SetText(name == "fishing" and "Where" or "What you find")
  view.head[3]:SetText(name == "fishing" and "What bites" or "Where")
  view.list.selected = one
  view.list:Set(list)

  -- just opened: the list begins where one's own skill is
  if view.last ~= name .. words then
    view.last = name .. words

    if one then
      view.list:Reveal(one)
    end
  end

  view.none:SetText(list[1] and "" or "Nothing has this name.")

  local short = one and (mine.rank or 0) < one.need and one.need - (mine.rank or 0)

  view.text:SetText(not one and "" or one.zone and format("%s: %s. With a skill of %d nothing gets away there, with less some of it does.", one.name, one.where, one.need) or format(
    "%s %s: %s.", one.name, name == "herbalism" and "grows most in" or "comes from beasts in", one.where ~= "" and one.where or "?"))
  bar:Write(one and one.name or mine.title, not one and "" or short and (one.zone and format("You're %d points short of that, so some of it gets away.", short) or format("It takes %s %d, that's %d more than you have.",
    mine.title, one.need, short)) or one.zone and "Your skill is good enough for everything here." or SAYS[one.color] or "", "", one and TP.Icon(one.id) or icon)
  UI.Show(view.fish, name == "fishing")
  UI.Show(main, name ~= "fishing")
  main:SetText("Show me")
  UI.Enable(main, one)

  return function()
    if one then
      TP.ShowReagents(one.id)
    end
  end
end
