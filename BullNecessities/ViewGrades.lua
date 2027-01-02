-- The window Upgrade Echoes: what you have of your build in a lower quality, and the two ways to a better one side by side, a draw that costs little and can go wrong, and an upgrade that costs a lot and
-- can't. Both say what they cost and what you can lose, and whatever spends an orb asks once more before it begins. The sums are in Grades.lua.
-- A small bar can take its place while orbs roll, so one can fight meanwhile (Moophisto's wish).

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Grades, Swap = BN.UI, BN.Echoes, BN.Grades, BN.Swap
local floor, max, min = math.floor, math.max, math.min
local format, lower = string.format, string.lower

local N = BN.Number
local WIDE, HIGH = 560, 484
local INNER = WIDE - 36
local ROWS, LINE = 6, 22
local CARDS, TALL = -240, 200           -- where the two ways begin, and how high they are
local HALF = (INNER - 8) / 2
local LIMITS = { 1, 5, 10, 25, 50, 100, 250, 500, 1000 }
local STACKS, ALL = { 1, 2, 3, 5, 10, 20 }, 999
local READ = 60                         -- seconds that the last line says how it ended
local MINI, LOW = 300, 58               -- the small bar: how wide, and how high at least

local window
local part = {}
local chosen                            -- the row that the two ways are for: the number of a spell, or "all"
local extra                             -- an Echo that isn't in the build, but somebody has come here for it
local stacks = 1                        -- how many of them: what was picked last (BN.opt.drawmany), but no more than there are
local some                              -- the same for "All of them, the lowest first", until the window opens again
local top = false                       -- up to the best quality at once, or only one step
local declined = false                  -- you've said no when it asked by itself, so it doesn't until the next login
local mini                              -- the small bar
local ran                               -- something has been going on while it was there

local function Quality(quality)
  return Echoes.Color(BN.Tongue(BN.QUALITY[quality]), quality)
end

-- orbs are being spent right now
local function Busy()
  return Swap.On() or Grades.On()
end

-- how many orbs a draw may take at most
local function Limit()
  return max(1, min(BN.opt.draworbs, Swap.Left()))
end

-- "about 60%". It's an estimate, so it never says more than one can know.
local function Percent(part_)
  local percent = part_ * 100

  if percent < 1 then
    return BN.Tongue("under 1%")
  elseif percent > 95 then
    return BN.Tongue("over 95%")
  end

  return BN.Speak("about %d%%", percent < 10 and floor(percent + 0.5) or floor(percent / 5 + 0.5) * 5)
end

-- "Immolation Aura x3, Safeguarded Gear"
local function Names(list)
  local names, at = {}, {}

  for _, one in ipairs(list) do
    if not at[one.id] then
      at[one.id] = #names + 1
      names[#names + 1] = { Echoes.Color(one.name, one.quality), 0 }
    end

    names[at[one.id]][2] = names[at[one.id]][2] + 1
  end

  local words, more = {}, max(0, #names - 6)

  for index = 1, #names - more do
    words[index] = names[index][1] .. (names[index][2] > 1 and " x" .. names[index][2] or "")
  end

  return more > 0 and BN.Speak("%s and %d more", table.concat(words, ", "), more) or table.concat(words, ", ")
end

-- all that the window says, worked out once
local function State()
  local build = BN.Build()
  local rows = Grades.Rows(build, extra)
  local one, all = nil, Grades.Count(rows, true)

  for _, row in ipairs(rows) do
    one = one or row.id == chosen and row
  end

  if not one and chosen ~= "all" or chosen == "all" and #rows < 2 then
    -- what one has looked at is gone or better by now
    local group = chosen and chosen ~= "all" and Echoes.Group(chosen)

    for _, row in ipairs(rows) do
      one = one or row.group == group and row
    end

    one = one or rows[1]
    chosen = one and one.id
  end

  -- while it draws the stack is away already, but that's still what it's about
  local hunt = Swap.Hunted()

  if hunt then
    local echo = Echoes.Echo(hunt.group)

    one = { id = hunt.id, group = hunt.group, echo = echo, name = hunt.name, icon = echo and echo.icon, quality = hunt.quality, count = 1, place = 1 }
  end

  local now = { build = build, rows = rows, one = one, all = all, hunt = hunt, most = one and (one.kept and 0 or one.count) or all }

  stacks = hunt and stacks or max(1, min(chosen == "all" and (some or ALL) or BN.opt.drawmany, now.most))
  -- an Echo that you've clicked is your own choice, and "All of them" leaves out what's protected
  now.list = Grades.Pick(one and { one } or rows, hunt and 1 or stacks, one and true or false)
  now.spared = one and 0 or Grades.Count(rows) - all
  now.first = now.list[1]
  now.steps = one and Grades.Goal(one, true) - one.quality or 2
  now.top = top and now.steps > 1
  now.limit = Limit()
  now.sum, now.enough, now.paid = Grades.Sum(now.list, now.top, Swap.Left())
  now.chance = now.first and Grades.Chance(now.first, build, BN.opt.drawany)

  return now
end

-- The small bar. It's a window of its own: so Escape doesn't close it in the middle of a fight, and it has its own place on the screen.

-- how it ended, for as long as that's news
local function News()
  local last = Grades.Last()

  return last and GetTime() - last.at < READ and (last.good and UI.GREEN or UI.EMBER) .. last.text .. "|r" or nil
end

local function RefreshMini()
  if not mini or not mini:IsShown() then
    return
  end

  local busy, run, hunt = Busy(), Grades.State(), Swap.Hunted()
  local one = run and run.list[min(run.at, #run.list)]
  local name = hunt and Echoes.Color(hunt.name, hunt.quality) or one and one.name and Echoes.Color(one.name, one.quality) or BN.Tongue("Upgrade Echoes")
  local echo = hunt and Echoes.Echo(hunt.group) or one and Echoes.Echo(one.group)

  ran = ran or busy

  -- nothing to say any more
  if ran and not busy and not News() then
    ran = nil
    return mini:Hide()
  end

  mini.icon:SetTexture(echo and echo.icon or "Interface\\Icons\\inv_112_arcane_orb")
  mini.name:SetText(name)
  UI.Show(mini.bar, busy)
  UI.Show(mini.stop, busy)
  mini.says:SetText(not busy and (News() or Echoes.OrbWords()) or "")

  if hunt then
    mini.bar:Set(hunt.used / max(1, hunt.most), BN.Speak("%d of %d orbs", hunt.used, hunt.most))
  elseif run then
    mini.bar:Set((run.at - 1) / max(1, #run.list), BN.Speak("%d of %d, %d orbs spent", min(run.at, #run.list), #run.list, run.used))
  elseif busy then
    mini.bar:Set(0, Echoes.OrbWords())
  end

  mini:SetHeight(max(LOW, busy and 0 or 31 + math.ceil(mini.says:GetHeight()) + 9))
end

local function BuildMini()
  mini = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesGradesMini", UIParent))
  part.mini = mini
  mini:Hide()
  mini:SetWidth(MINI)
  mini:SetHeight(LOW)
  mini:SetFrameStrata("DIALOG")
  mini:SetToplevel(true)
  UI.Sizable(mini, "gradesmini", false)
  UI.Place(mini, "gradesmini", 305, 243)
  UI.Drag(mini, "gradesmini")
  UI.Fill(mini, 0.085, 0.065, 0.115, 0.96)
  UI.Edge(mini, 0.8)
  mini.icon = UI.Icon(mini, 9, -9, 20)
  mini.name = UI.Line(mini, "GameFontHighlight", 37, -12, MINI - 37 - 60)

  local open = UI.Button(mini, "", 0, 0, 20, function() BN.GradesSmall(false) end, "quiet", 20)
  local close = UI.Button(mini, "", 0, 0, 20, function() mini:Hide() end, "quiet", 20)

  UI.Corner(open, -32, -8)
  MooSkin.Fill(UI.Art(open, "Down", 3, -3, 14, 14, "OVERLAY"), "ink")
  UI.Tip(open, "Open it again", "The whole window, with everything that it can do.")
  UI.Corner(close, -8, -8)
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"), "ink")
  UI.Tip(close, "Close", function() return Busy() and "The orbs go on rolling. /bull stop ends that." or "/bull upgrade opens the window again." end)
  mini.open = open
  mini.bar = UI.Bar(mini, 9, -34, MINI - 9 - 78, 16)
  mini.stop = UI.Button(mini, "Stop", MINI - 72, -33, 64, function()
    if Swap.On() then
      Swap.Stop()
    else
      Grades.Stop()
    end
  end, "quiet", 18)
  UI.Tip(mini.stop, "Stop", function() return Swap.On() and "The choice that's on the table is yours then." or "What's done stays done." end)
  mini.says = UI.Label(mini, "GameFontHighlightSmall", 9, -33, MINI - 18)
end

-- the small bar in place of the window, or the window again
function BN.GradesSmall(on)
  if on then
    if not mini then
      BuildMini()
    end

    ran = Busy() or nil

    if window then
      window:Hide()
    end

    mini:Show()
  elseif window then
    if mini then
      mini:Hide()
    end

    window:Show()
    window:Raise()
  end

  BN.Changed()
end

-- whoever fights needs the middle of the screen
local function Fight()
  if window and window:IsShown() and Busy() then
    BN.GradesSmall(true)
  end
end

-- why there's no draw right now, or nil
local function NoDraw(now)
  if not now.first then
    return now.one and "It's locked for your next life, and the server doesn't change those." or now.spared > 0 and "You protect all of these. Click one yourself when it shall go anyway." or "There's nothing left that could be better."
  elseif not now.build then
    return "Follow a build first. It decides what's taken when no better one comes."
  elseif Swap.On() or Grades.On() then
    return "Something else is still going on with your orbs."
  elseif BN.Rival("echoes") then
    return BN.RivalWhy()
  elseif Echoes.Choice() then
    return "First make the choice that's on the table."
  elseif Swap.Left() < 1 then
    return Echoes.Orbs() > 0 and "The orbs that you have left are those that shall stay." or "You have no orbs left."
  elseif now.one and not Grades.Comes(now.one) and not BN.opt.drawany then
    return "A better one can't come right now. It may be banished, or your level is too low."
  end
end

-- why there's no upgrade right now, or nil
local function NoUpgrade(now)
  if not now.first then
    return NoDraw(now)
  elseif not now.sum then
    return "Ebonhold doesn't sell a better quality of it."
  end

  return Grades.Blocked() or now.enough < 1 and BN.Speak("That takes %d orbs, and you have %d.", Grades.Price(now.first.quality, Grades.Goal(now.first, now.top)), Swap.Left()) or nil
end

-- up to level 80 every level brings a choice for nothing
local function Young()
  return UnitLevel("player") < Swap.TOP and "\n\n" .. BN.Speak("You're level %d. Up to level %d every level brings a new choice for nothing.", UnitLevel("player"), Swap.TOP) or ""
end

-- Both questions say what each way costs and what can go wrong

local function AskDraw()
  local now = State()
  local one, limit, many = now.first, now.limit, #now.list
  local luck = now.chance and many == 1 and Percent(Grades.Luck(now.chance, limit))
  local sure = now.sum and (now.sum > limit and BN.Speak("The certain upgrade costs %s orbs. That's %s more, but nothing can be lost.", N(now.sum), N(now.sum - limit)) or
    BN.Speak("The certain upgrade costs %s orbs, so it isn't dearer than this draw can get. Nothing can be lost there.", N(now.sum)))

  local function Words()
    local now = State()
    local one, many = now.first, #now.list

    return one and (many == 1 and BN.Speak("One %s stack of %s goes away now. Then each orb draws three new Echoes, until a better one of it comes or %s orbs are spent.",
    Quality(one.quality), one.name, N(limit)) or BN.Speak("They go one after the other, never two at once: %s. Each orb draws three new Echoes, until a better one comes. That's %s orbs at most, for all of them together.", Names(now.list), N(limit))) ..
    (now.build and " " .. BN.Tongue("When a better one of another Echo of your build comes by, I take that, too, and its poorest stack goes for the same orb.") or "") .. "\n\n" .. UI.EMBER .. (many == 1 and BN.Tongue("The risk: if no better one comes, you've lost this Echo for good. You get the best of the last three for it.") or
    BN.Tongue("The risk: when the orbs run out, the one that it's drawing for is lost for good. You get the best of the last three for it.")) .. "|r" .. (luck and " " .. BN.Speak("The chance that it works is %s.", luck) or "") ..
    (sure and "\n\n" .. sure or "") .. Young() .. Swap.Pace() or ""
  end

  BN.Guard.Ask({ "draw", many == 1 and "Draw for a better one?" or format("Draw for %d better ones?", many) }, Words, function() return State().list end, "Yes, draw for it", function()
      local now = State()

      if Swap.Hunt(now.list, limit, BN.opt.drawany, nil, now.spared) and UnitAffectingCombat("player") then
        Fight()
      end
    end, "No, keep it", true, nil, BN.Guard.Endless(limit), many > 1, now.one and true or false)
end

-- list: the stacks that go up, no more than the orbs pay for. cost: what that is. other, third: see UI.Ask.
local function Sure(list, cost, upto, build, other, third)
  local one, limit = list[1], min(BN.opt.draworbs, max(1, Swap.Left()))

  UI.Ask({ "upgrade", format("Upgrade for %s orbs?", N(cost)) }, (#list == 1 and BN.Speak("One %s stack of %s becomes %s, for certain.", Quality(one.quality), one.name, Quality(Grades.Goal(one, upto))) or
    BN.Speak("%d stacks get better for certain, one after the other: %s.", #list, Names(list))) .. " " .. BN.Speak("You have %s orbs. Left after that: %s.", N(Echoes.Orbs()), N(Echoes.Orbs() - cost)) .. "\n\n" ..
    UI.EMBER .. BN.Tongue("Nobody can take it back, and like every Echo it only lasts for this life, unless you lock it for the next one.") .. "|r" .. (cost > limit and build and #list == 1 and "\n\n" ..
    BN.Speak("A draw takes %s orbs at most. That's %s less, but you can lose the Echo.", N(limit), N(cost - limit)) or "") .. Young(), "Yes, upgrade it", function()
      if Grades.Start(list, upto) and UnitAffectingCombat("player") then
        Fight()
      end
    end, "Not now", true, other, nil, third)
end

-- the first ones of a list
local function First(list, count)
  local some = {}

  for index = 1, count do
    some[index] = list[index]
  end

  return some
end

local function AskUpgrade()
  local now = State()

  Sure(First(now.list, now.enough), now.paid, now.top, now.build)
end

-- With the tick for it: as soon as the orbs pay for the next upgrade of the build that you follow it asks by itself. Only at level 80, not in a fight or a dungeon, and after a No not before the next login.
local function Offer()
  if not BN.opt.gradeask or declined or BN.MyOwn.On() or UnitLevel("player") < Swap.TOP or IsInInstance() or UI.Asking() or BN.SoonNow() or window and window:IsShown() or UnitAffectingCombat("player") or not Swap.Quiet() or Grades.Blocked() then
    return
  end

  local build = BN.Build()
  local list = build and Grades.Pick(Grades.Rows(build), 999) or {}
  local _, enough, paid = Grades.Sum(list, false, Swap.Left())

  if enough > 0 then
    Sure(First(list, enough), paid, false, build, function() declined = true end, { "Both ways", function() BN.ShowGrades() end })
  end
end

local function Way(x, title)
  local card = UI.Box(window.body or window, x, CARDS, HALF, TALL)

  card.title = UI.Line(card, "GameFontNormal", 12, -10, 112)
  card.title:SetText(title)
  card.price = UI.Line(card, "GameFontNormalLarge", HALF - 142, -8, 130, "RIGHT")
  card.text = UI.Label(card, "GameFontHighlightSmall", 12, -32, HALF - 24)
  card.text:SetHeight(38)
  card.text:SetJustifyV("TOP")
  MooSkin.Ink(card.text, "soft")
  card.limit = UI.Line(card, "GameFontHighlightSmall", 12, -75, 54)
  MooSkin.Ink(card.limit, "soft")
  card.sum = UI.Line(card, "GameFontHighlightSmall", 12, -98, HALF - 24)
  card.risk = UI.Label(card, "GameFontHighlightSmall", 12, -113, HALF - 24)
  card.risk:SetHeight(26)
  card.risk:SetJustifyV("TOP")

  return card
end

local function Build()
  window = UI.Popup("BullNecessitiesGrades", WIDE, HIGH)
  UI.Line(window, "GameFontNormalLarge", 20, -16, 140):SetText("Upgrade Echoes")
  part.orbs = UI.Line(window, "GameFontHighlight", WIDE - 246, -19, 174, "RIGHT")
  part.stay = BN.Guard.Stay(window, 160, -19, 96)

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -14, -12)
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"), "ink")
  part.small = UI.Button(window, "", 0, 0, 22, function() BN.GradesSmall(true) end, "quiet", 22)
  UI.Corner(part.small, -40, -12)
  MooSkin.Fill(UI.Art(part.small, "Minus", 4, -4, 14, 14, "OVERLAY"), "ink")
  UI.Tip(part.small, "Make it small", "Only a small bar stays, with how far it is and a Stop. Drag it to where it isn't in your way. While orbs roll, the window does that by itself as soon as a fight begins.")
  part.about = UI.Line(window, "GameFontHighlightSmall", 20, -42, INNER - 4)
  MooSkin.Ink(part.about, "soft")

  local box = UI.Box(window, 18, -62, INNER, ROWS * LINE + 4)

  part.list = UI.List(box, 1, -2, INNER - 2, ROWS, LINE, function(row)
    row.icon = UI.Icon(row, 8, -3, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 31, -5, 210)
    row.have = UI.Line(row, "GameFontHighlightSmall", 246, -5, 110)
    row.price = UI.Line(row, "GameFontHighlightSmall", 356, -5, 150, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.icon:SetAlpha(item.kept and 0.5 or 1)
    row.name:SetText(item.words)
    row.have:SetText(item.have)
    row.price:SetText(item.price)
  end, function(item)
    if chosen ~= item.id then
      chosen, some = item.id, nil
    end
  end)

  part.icon = UI.Icon(window, 20, -211, 20)
  part.name = UI.Line(window, "GameFontHighlight", 47, -213, 330)
  part.many = UI.Drop(window, WIDE - 18 - 130, -209, 130, function()
    local list, most = {}, part.now and part.now.most or 1

    for _, count in ipairs(STACKS) do
      if count < most then
        list[#list + 1] = { count, BN.Plural(count, "stack") }
      end
    end

    list[#list + 1] = { max(1, most), most > 1 and format("All %d stacks", most) or "1 stack" }

    return list
  end, function() return stacks end, function(count)
    -- all of them stays all of them, however many the next Echo has
    count = part.now and count >= part.now.most and count > 1 and ALL or count

    if chosen == "all" then
      some = count
    else
      BN.opt.drawmany = count
    end
  end, 22)
  UI.Tip(part.many, "How many", "One stack, or several of them one after the other, all in one go. It stays like this until you pick something else.")
  -- while it rolls: which one of them it is
  part.turn = UI.Line(window, "GameFontHighlight", WIDE - 18 - 130, -213, 128, "RIGHT")

  local draw, sure = Way(18, "Random draw"), Way(18 + HALF + 8, "Certain upgrade")

  part.draw, part.sure = draw, sure
  draw.limit:SetText("At most")
  draw.orbs = UI.Drop(draw, 68, -71, 110, function()
    local list, left = {}, max(1, Swap.Left())

    for _, count in ipairs(LIMITS) do
      if count < left then
        list[#list + 1] = { count, BN.Plural(count, "orb") }
      end
    end

    list[#list + 1] = { left, format(left > 1 and "All %d orbs" or "1 orb", left) }

    return list
  end, Limit, function(count) BN.opt.draworbs = count end, 20)
  UI.Tip(draw.orbs, "At most", "One orb is one draw of three Echoes. It ends as soon as a better one is there, so often it takes fewer.")
  draw.any = UI.Tick(draw, "Another of my build is fine, too", 12, -144, HALF - 24, function(on) BN.opt.drawany = on end)
  UI.Tip(draw.any, "Another of my build is fine, too", "Then the draw also ends with another Echo of your build when that's better than what has gone away for it, or when you don't have it at all yet. That makes luck a lot likelier.")
  draw.go = UI.Button(draw, "", 12, -166, HALF - 24, function()
    if Swap.On() then
      Swap.Stop()
    else
      AskDraw()
    end
  end, "main", 24)
  UI.Tip(draw.go, function() return Swap.On() and "Stop" or "Random draw" end, function() return Swap.On() and "The choice that's on the table is yours then." or NoDraw(part.now) or "It asks before the first orb is spent." end)

  -- the estimate, with where it's from
  draw.seen = CreateFrame("Frame", nil, draw)
  draw.seen:SetPoint("TOPLEFT", 10, -95)
  draw.seen:SetWidth(HALF - 20)
  draw.seen:SetHeight(16)
  draw.seen:EnableMouse(true)
  UI.Tip(draw.seen, "The chance", "It's an estimate and no promise. It goes by 1,371 cards that orbs have really brought players at level 80, and by how many Echoes can come for you right now.")

  sure.limit:SetText("Up to")
  sure.goal = UI.Drop(sure, 68, -71, 110, function()
    local now = part.now

    if now and now.one then
      local list = {}

      for steps = 1, now.steps do
        list[steps] = { steps > 1, Quality(now.one.quality + steps) }
      end

      return list
    end

    return { { false, "One step" }, { true, "Their best" } }
  end, function() return part.now and part.now.top or false end, function(value) top = value end, 20)
  UI.Tip(sure.goal, "Up to", "One step up, or as far as it goes at once.")
  sure.ask = UI.Tick(sure, "Ask me when orbs are enough", 12, -144, HALF - 24, function(on)
    BN.opt.gradeask, declined = on, false
  end)
  UI.Tip(sure.ask, "Ask me when orbs are enough", "At level 80, as soon as your orbs pay for the next upgrade of the build that you follow, it asks you by itself, with the price and what's left. It waits for the end of a fight or a dungeon, and no orb is spent without your Yes.")
  sure.go = UI.Button(sure, "", 12, -166, HALF - 24, function()
    if Grades.On() then
      Grades.Stop()
    else
      AskUpgrade()
    end
  end, "main", 24)
  UI.Tip(sure.go, function() return Grades.On() and "Stop" or "Certain upgrade" end, function() return Grades.On() and "What's done stays done." or NoUpgrade(part.now) or "It asks before an orb is spent." end)

  part.low = UI.Label(window, "GameFontHighlightSmall", 20, CARDS - TALL - 10, INNER - 4, "CENTER")
  MooSkin.Ink(part.low, "soft")
  part.low:SetHeight(26)
  part.low:SetJustifyV("TOP")
end

local function Items(now)
  local list = {}

  if #now.rows > 1 then
    list[1] = { id = "all", words = BN.Tongue("All of them, the lowest first"), have = BN.Tongue(BN.Plural(now.all, "stack")), price = "", tipTitle = "All of them, the lowest first", tip =
      "White ones first, in the order of your build, then the green ones. They go one after the other, and it ends when the orbs run out. What's on your lasso or marked with Keep is left out." }
  end

  for _, row in ipairs(now.rows) do
    local cost, better = Echoes.Price(row.quality + 1), row.echo.ids[row.quality + 1]

    list[#list + 1] = { id = row.id, spell = row.id, echoid = row.id, quality = row.quality, icon = row.icon, kept = row.kept, words = Echoes.Color(row.name, row.quality) .. (row.place > 0 and "" or UI.GREY .. "  " ..
      BN.Tongue("not in your build") .. "|r") .. (row.safe and UI.GREY .. "  " .. BN.Tongue(row.safe) .. "|r" or ""), have = Echoes.Color(row.count .. " " .. BN.Tongue(BN.QUALITY[row.quality]), row.quality), price = UI.GREY .. (row.kept and BN.Tongue("locked for your next life") or
      cost and BN.Speak("%d orbs each", cost) or "") .. "|r", tip = better and Quality(row.quality + 1) .. ": " .. (BN.SpellText(better) or "") or nil }
  end

  return list
end

-- the last line: what's going on, how it ended, or what's the difference between the two
local function Low(now)
  local run, last = Grades.State(), Grades.Last()
  local hunt = Swap.Hunted()

  if hunt then
    return UI.WHITE .. BN.Speak("%d of %d orbs spent, no better %s yet.", hunt.used, hunt.most, hunt.name) .. "|r"
  elseif run then
    return UI.WHITE .. BN.Speak("%d of %d, %d orbs spent", min(run.at, #run.list), #run.list, run.used) .. "|r"
  elseif last and GetTime() - last.at < READ then
    return (last.good and UI.GREEN or UI.EMBER) .. last.text .. "|r"
  elseif not now.first or not now.sum then
    return ""
  elseif #now.list > 1 then
    return BN.Speak("%d stacks for certain cost %s orbs. A draw takes %s at most for all of them, but one can get lost.", #now.list, N(now.sum), N(now.limit))
  elseif now.sum > now.limit then
    return BN.Speak("The difference: the certain way costs %s orbs more than this draw at most, and you can't lose the Echo.", N(now.sum - now.limit))
  end

  return BN.Speak("The certain way costs %s orbs, so it isn't dearer than this draw can get.", N(now.sum))
end

local function Refresh()
  RefreshMini()

  if not window or not window:IsShown() then
    return
  end

  local now = State()
  local one, first, many = now.one, now.first, #now.list
  local items = Items(now)
  local draw, sure = part.draw, part.sure

  part.now = now
  part.orbs:SetText(BN.Guard.Words())
  part.about:SetText(now.build and BN.Speak("What you have for %s in a lower quality. Pick one, then a way.", now.build.name) or "Follow a build, and what you have of it in a lower quality is here.")
  part.list.selected = nil

  for _, item in ipairs(items) do
    part.list.selected = not now.hunt and item.id == chosen and item or part.list.selected
  end

  part.list:Set(items, now.hunt and "" or now.build and "Nothing to upgrade: what you have of your build is already as good as it gets." or "You don't follow a build yet.")

  for _, piece in ipairs({ part.icon, part.name, part.many, part.turn, draw, sure, part.low }) do
    UI.Show(piece, #now.rows > 0 or now.hunt)
  end

  if #now.rows == 0 and not now.hunt then
    return
  end

  part.icon:SetTexture(one and one.icon or "Interface\\Icons\\inv_112_arcane_orb")
  part.name:SetText(one and Echoes.Color(one.name .. ", " .. BN.Tongue(BN.QUALITY[one.quality]), one.quality) or BN.Tongue("All of them, the lowest first"))
  local run = Grades.State()

  part.many:Refresh()
  part.many:Usable(now.most > 1)
  UI.Show(part.many, not Busy())
  UI.Show(part.turn, Busy())
  part.turn:SetText(now.hunt and now.hunt.of > 1 and BN.Speak("%d of %d", now.hunt.at, now.hunt.of) or run and #run.list > 1 and BN.Speak("%d of %d", min(run.at, #run.list), #run.list) or "")

  -- the draw
  local drawing = Swap.Hunted() ~= nil or Swap.On()

  draw.price:SetText(now.hunt and BN.Speak("%d of %d orbs", now.hunt.used, now.hunt.most) or now.limit > 1 and BN.Speak("1 to %s orbs", N(now.limit)) or "1 orb")
  draw.text:SetText(many > 1 and "They go one after the other. Each orb draws three new Echoes, until a better one is there." or "Your stack goes away. Then each orb draws three new Echoes, until a better one of it comes.")
  draw.orbs:Refresh()
  draw.any:Set(BN.opt.drawany)
  draw.sum:SetText(not first and "" or now.chance and (now.chance <= 0 and UI.EMBER .. BN.Tongue("A better one can't come right now.") .. "|r" or many == 1 and BN.Speak("Chance that it works: %s", UI.WHITE ..
    Percent(Grades.Luck(now.chance, now.limit)) .. "|r") or BN.Speak("Takes about %s orbs for each one", N(max(1, floor(1 / now.chance + 0.5))))) or UI.GREY .. BN.Tongue("The chance is only known at level 80.") .. "|r")
  draw.risk:SetText(UI.EMBER .. BN.Tongue(many > 1 and "Risk: when the orbs run out, one of them is lost for good." or "Risk: without luck your Echo is lost for good.") .. "|r")
  draw.go:Words(drawing and "Stop" or many > 1 and format("Draw for %d", many) or "Draw for it")
  -- Gold is the way that can't go wrong, and the draw only when there's no other one right now
  draw.go:Look(drawing and "quiet" or NoUpgrade(now) and "main" or "plain")
  draw.go:Usable(drawing or not NoDraw(now))

  -- the upgrade
  sure.price:SetText(now.sum and BN.Tongue(BN.Plural(now.sum, "orb")) or "")
  sure.text:SetText(first and not now.sum and "Ebonhold doesn't sell a better quality of it. Only luck brings one." or many > 1 and "They all go up, one after the other. No luck needed, and nothing can be lost." or first and BN.Speak("It becomes %s. No luck needed, and nothing can be lost.", Quality(Grades.Goal(first, now.top))) or "")
  UI.Show(sure.limit, now.steps > 1)
  UI.Show(sure.goal, now.steps > 1)
  sure.goal:Refresh()

  local left = Swap.Left()

  sure.sum:SetText(not now.sum and "" or now.sum <= left and BN.Speak("Left after that: %s", N(Echoes.Orbs() - now.sum)) or now.enough > 0 and UI.GOLD .. BN.Speak("Your orbs are enough for %d of %d", now.enough, many) .. "|r" or
    UI.EMBER .. BN.Speak("Still missing: %s", N(now.sum - left)) .. "|r")
  sure.risk:SetText(now.sum and UI.GREY .. BN.Tongue("Nobody can take it back. It lasts for this life.") .. "|r" or "")
  sure.ask:Set(BN.opt.gradeask)
  sure.go:Words(Grades.On() and "Stop" or many > 1 and format("Upgrade %d", max(1, now.enough)) or "Upgrade it")
  sure.go:Look(Grades.On() and "quiet" or "main")
  sure.go:Usable(Grades.On() or not NoUpgrade(now))
  part.low:SetText(Low(now))
end

-- opens the window. group: with this Echo, also when it isn't in the build. id: with this quality of it.
function BN.ShowGrades(group, id)
  if not window then
    Build()
  end

  extra, top, some = group or nil, false, nil
  chosen = id or nil

  for _, row in ipairs(group and not id and Grades.Rows(BN.Build(), group) or {}) do
    chosen = chosen or row.group == group and row.id
  end

  if mini then
    mini:Hide()
  end

  window:Show()
  window:Raise()
  Refresh()
end

-- for the walkthrough and the checks
function BN.GradesParts()
  return window, part
end

BN.View(Refresh)

BN.Start(function()
  BN.Every(3, function()
    RefreshMini()
    Offer()
  end)
  BN.On("PLAYER_REGEN_DISABLED", Fight)
end)
