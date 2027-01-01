-- The window of the Echo Lasso, see Lasso.lua: type a few letters, click the Echo, and it's on the rope. Below that one button throws it with orbs.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Grades, Lasso, Swap = BN.UI, BN.Echoes, BN.Grades, BN.Lasso, BN.Swap
local find, format, lower = string.find, string.format, string.lower
local floor, max, min = math.floor, math.max, math.min

local WIDE = 392
local INNER = WIDE - 28
local TOP = 86                          -- where the rope begins
local ROW, HITS, HIT = 43, 7, 23        -- how high one on the rope is, and how many hits of the search there are, and how high those are
local EMPTY, LOW = 84, 178              -- how high it is with nothing on the rope, and everything below it
local LIMITS = { 1, 5, 10, 25, 50, 100, 250, 500, 1000 }
local READ = 90                         -- seconds that the last line says how it ended

local window
local part = {}
local words = ""                        -- what's typed into the search

-- "about 60%". It's an estimate, so it never says more than one can know.
local function Percent(much)
  much = much * 100

  if much < 1 then
    return BN.Tongue("under 1%")
  elseif much > 95 then
    return BN.Tongue("over 95%")
  end

  return BN.Speak("about %d%%", much < 10 and floor(much + 0.5) or floor(much / 5 + 0.5) * 5)
end

-- the qualities of one, for its dropdown
local function Grade(echo)
  local list = {}

  for quality = 0, 4 do
    if echo.ids[quality] then
      list[#list + 1] = { quality, quality == echo.best and Echoes.Color(BN.Tongue(BN.QUALITY[quality]), quality) or BN.Speak("%s or better", Echoes.Color(BN.Tongue(BN.QUALITY[quality]), quality)) }
    end
  end

  return list
end

-- The question before it. Like all the others it has the tick "Never ask this again".
local function Ask()
  local why = Lasso.Idle()

  if why then
    BN.Say(why)
    return
  end

  local limit, _, count = Lasso.Limit(), Lasso.Open()
  local chance = Lasso.Chance()

  local function List()
    return Lasso.Goes(min(count, limit))
  end

  BN.Guard.Ask({ "lasso", "Throw the lasso?" }, function()
    local list = List()

    return (not list[1] and "" or #list == 1 and BN.Speak("One stack of %s goes away now. Then each orb brings three new Echoes, until %s is among them or %d orbs are spent.", Echoes.Color(list[1].name, list[1].quality),
      Lasso.Names(3), limit) or BN.Speak("Each orb brings three new Echoes, until you have %s, or %d orbs are spent. For every catch one stack goes away, never two at once, and %s is the first.", Lasso.Names(3), limit,
      Echoes.Color(list[1].name, list[1].quality))) .. "\n\n" .. UI.EMBER .. BN.Tongue("The risk: when nothing comes, that stack is gone for good. You get the best of the last three for it.") .. "|r" .. (chance and " " ..
      BN.Speak("The chance for a catch is %s.", Percent(Grades.Luck(chance, limit))) or "") .. (UnitLevel("player") < Swap.TOP and "\n\n" ..
      BN.Speak("You're level %d. Up to level %d every level brings a new choice for nothing.", UnitLevel("player"), Swap.TOP) or "") .. Swap.Pace()
  end, List, "Yes, throw it", Lasso.Throw, "No, keep it", true, nil, BN.Guard.Endless(limit), count > 1)
end

local function Tied(index)
  local row = CreateFrame("Frame", nil, window)

  row:SetPoint("TOPLEFT", 14, -TOP - (index - 1) * ROW)
  row:SetWidth(INNER)
  row:SetHeight(ROW - 4)
  row:EnableMouse(true)
  UI.Fill(row, 0.1, 0.078, 0.13, 0.95)
  row.edge = UI.Edge(row, 0.4)
  row.icon = UI.Icon(row, 5, -5, ROW - 14)
  row.name = UI.Line(row, "GameFontHighlight", 42, -6, 140)
  row.state = UI.Line(row, "GameFontHighlightSmall", 42, -22, 200)
  row.less = UI.Button(row, "-", 186, -10, 18, function() Lasso.Many(row.one.g, -1) end, "quiet", 18)
  row.count = UI.Line(row, "GameFontHighlight", 204, -13, 24, "CENTER")
  row.more = UI.Button(row, "+", 228, -10, 18, function() Lasso.Many(row.one.g, 1) end, "quiet", 18)
  UI.Tip(row.less, "How many of it", "So many stacks of it you want to have in a life.")
  UI.Tip(row.more, "How many of it", "So many stacks of it you want to have in a life.")
  row.least = UI.Drop(row, 252, -9, 86, function() return row.one and Echoes.Echo(row.one.g) and Grade(Echoes.Echo(row.one.g)) or {} end, function() return row.one and row.one.q or 0 end, function(quality)
    Lasso.Least(row.one.g, quality)
  end, 20)
  UI.Tip(row.least, "Which quality counts", "Only this quality or a better one is a catch. Poorer ones are left alone. What has been caught stays on you as long as it's on the rope: no swap for your build forgets it.")
  row.off = UI.Button(row, "", INNER - 22, -10, 18, function() Lasso.Off(row.one.g) end, "quiet", 18)
  UI.Art(row.off, "Cross", 4, -4, 10, 10, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  UI.Tip(row.off, "Take it off the rope")
  row:SetScript("OnEnter", function(self)
    local echo = self.one and Echoes.Echo(self.one.g)

    if echo then
      UI.SpellTip(self, echo.ids[echo.best])
    end
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function Build()
  window = UI.Popup("BullNecessitiesLasso", WIDE, 400)
  window:SetFrameStrata("DIALOG")
  UI.Drag(window, "echolasso")
  UI.Place(window, "echolasso", 0, 40)
  UI.Flat(window, 59, 15, -12, 24, "OVERLAY"):SetVertexColor(0.93, 0.68, 0.24)
  UI.Line(window, "GameFontNormalLarge", 46, -14, 240):SetText("Echo Lasso")

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -12, -12)
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)

  local line = UI.Line(window, "GameFontHighlightSmall", 16, -39, INNER)

  line:SetText("Pick the Echo that you're after. It's caught as soon as it comes up.")
  line:SetTextColor(0.76, 0.71, 0.79)
  part.search = UI.Input(window, 14, -59, INNER, 40, "Which one? Type a few letters of its name", function(text)
    words = lower(strtrim(text))
  end, function()
    local first = part.hits.items[1]

    if first then
      part.Pick(first)
    end
  end)

  part.rows = {}

  for index = 1, Lasso.MOST do
    part.rows[index] = Tied(index)
  end

  -- nothing on it yet
  part.empty = UI.Box(window, 14, -TOP, INNER, EMPTY - 4, 0.85, 0.35)
  part.none = UI.Label(part.empty, "GameFontHighlightSmall", 24, -14, INNER - 48, "CENTER")
  part.none:SetText("Nothing is on the rope yet. Type a name up there, or look through all of them and click \"Lasso it\".")
  part.all = UI.Button(part.empty, "Show me all Echoes", (INNER - 170) / 2, -46, 170, function() BN.OpenPage("echoes", "all") end, "plain", 24)

  -- what the search finds lies on top of all that
  part.found = CreateFrame("Frame", nil, window)
  part.found:SetPoint("TOPLEFT", 14, -TOP + 3)
  part.found:SetWidth(INNER)
  part.found:SetHeight(HITS * HIT + 4)
  part.found:SetFrameLevel(window:GetFrameLevel() + 12)
  part.found:EnableMouse(true)
  UI.Fill(part.found, 0.05, 0.038, 0.07, 1)
  UI.Edge(part.found, 0.8)
  part.hits = UI.List(part.found, 1, -2, INNER - 2, HITS, HIT, function(row)
    row.icon = UI.Icon(row, 5, -2, 19)
    row.name = UI.Line(row, "GameFontHighlight", 31, -5, 190)
    row.state = UI.Line(row, "GameFontHighlightSmall", 224, -6, INNER - 242, "RIGHT")
  end, function(row, one)
    row.icon:SetTexture(one.echo.icon)
    BN.Verbatim(row.name, Echoes.Color(one.echo.name, one.echo.best))
    row.state:SetText(one.state)
    one.spell = one.echo.ids[one.echo.best]
  end, function(one) part.Pick(one) end)

  function part.Pick(one)
    if Lasso.Put(one.echo.group) then
      words = ""
      part.search:Write("")
      part.search:ClearFocus()
    end

    BN.Changed()
  end

  -- everything below the rope moves with it
  part.low = CreateFrame("Frame", nil, window)
  part.low:SetWidth(WIDE)
  part.low:SetHeight(LOW)
  part.take = UI.Tick(part.low, "Take it by itself when it comes up", 14, -2, INNER, function(on)
    BN.opt.lassotake = on
    BN.Changed()
  end)
  UI.Tip(part.take, "Take it by itself when it comes up", "With every new level: as soon as one of these is among the three it's yours, before anything else, also when you don't follow a build or pick the others yourself. With a build your rerolls go for it, too.")

  local box = UI.Box(part.low, 14, -28, INNER, LOW - 42, 0.85, 0.5)

  UI.Line(box, "GameFontNormal", 12, -9, 200):SetText("Hunt it with orbs")
  part.orbs = UI.Line(box, "GameFontHighlightSmall", 170, -10, INNER - 182, "RIGHT")
  UI.Line(box, "GameFontHighlightSmall", 12, -33, 90):SetText("At most")
  part.most = UI.Drop(box, 102, -29, 92, function()
    local list = {}

    for _, count in ipairs(LIMITS) do
      if count == 1 or count <= Swap.Left() then
        list[#list + 1] = { count, BN.Plural(count, "orb") }
      end
    end

    if Swap.Left() > 0 and list[#list][1] ~= Swap.Left() then
      list[#list + 1] = { Swap.Left(), BN.Speak("all %d", Swap.Left()) }
    end

    return list
  end, function() return BN.opt.lassoorbs end, function(count) BN.opt.lassoorbs = count end, 20)
  part.stay = BN.Guard.Stay(box, 204, -33, 96)
  UI.Line(box, "GameFontHighlightSmall", 12, -57, 90):SetText("Goes for it")
  part.goes = UI.Drop(box, 102, -53, INNER - 114, function()
    local list = {}

    for _, one in ipairs(Lasso.Spare()) do
      list[#list + 1] = { one.id, Echoes.Color(one.name, one.quality) .. (one.count > 1 and " x" .. one.count or "") .. (one.kept and ", " .. BN.Tongue("you keep it") or one.listed and ", " .. BN.Tongue("in your build") or "") }
    end

    return list
  end, function() return (Lasso.Goes(1)[1] or {}).id end, Lasso.Give, 20)
  UI.Tip(part.goes, "What goes for it", "An orb only brings new Echoes when one stack of another goes away. It's the one that you miss least, and here you pick another one. With several catches the others come after it.")
  part.chance = UI.Label(box, "GameFontHighlightSmall", 12, -78, INNER - 24)
  part.chance:SetHeight(24)
  part.throw = UI.Button(box, "", 12, -105, INNER - 24, function()
    if Lasso.On() then
      Swap.Stop()
    else
      Ask()
    end
  end, "main", 26)
end

-- the Echoes with these letters in their names, those that begin with them first
local function Hits()
  local begin, inside, mine = {}, {}, Echoes.Mine()

  for _, echo in ipairs(Echoes.All().list) do
    local at = find(lower(echo.name), words, 1, true)

    if at then
      local have, open = mine[echo.group], Echoes.Unlocked(echo)
      local one = { echo = echo, state = Lasso.At(echo.group) and UI.GREEN .. BN.Tongue("on the rope") .. "|r" or not open and UI.EMBER .. BN.Tongue("needs a tome") .. "|r" or have and BN.Speak("you have %d", have.count) or "" }
      local list = at == 1 and begin or inside

      list[#list + 1] = one
    end
  end

  for _, one in ipairs(inside) do
    begin[#begin + 1] = one
  end

  return begin
end

local function Paint(row, one, mine)
  local echo = Echoes.Echo(one.g)
  local have, why = Lasso.Have(one, mine), Lasso.Why(one)
  local most = echo and echo.stacks or 1

  row.one = one
  row.icon:SetTexture(echo and echo.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  row.icon:SetVertexColor(why and 0.5 or 1, why and 0.5 or 1, why and 0.5 or 1)
  -- in the color of what counts as a catch: a blue name that a white one is enough for would promise too much
  BN.Verbatim(row.name, echo and Echoes.Color(echo.name, max(one.q, echo.least)) or "?")
  row.name:SetWidth(most > 1 and 140 or 204)
  row.state:SetText(have >= one.n and UI.GREEN .. (one.n > 1 and BN.Speak("caught, all %d of them", one.n) or BN.Tongue("caught")) .. "|r" or why and UI.EMBER .. BN.Tongue(why) .. "|r" or BN.Speak("%d of %d caught", have, one.n))

  for _, piece in ipairs({ row.less, row.count, row.more }) do
    UI.Show(piece, most > 1)
  end

  row.count:SetText(one.n)
  row.less:Usable(one.n > 1)
  row.more:Usable(one.n < most)
  UI.Show(row.least, echo and echo.best ~= echo.least)
  row.least:Refresh()

  -- "Uncommon or better" is too long for the closed one
  if echo and one.q < echo.best then
    row.least:Words(Echoes.Color(BN.Tongue(BN.QUALITY[max(one.q, echo.least)]) .. " +", max(one.q, echo.least)))
  end

  for _, line in ipairs(row.edge) do
    line:SetTexture(have >= one.n and 0.4 or 0.75, have >= one.n and 0.8 or 0.55, have >= one.n and 0.45 or 0.3, 0.55)
  end
end

local function Refresh()
  if not window or not window:IsShown() then
    return
  end

  local rope, mine, searching = Lasso.List(), Echoes.Mine(), words ~= ""

  for index, row in ipairs(part.rows) do
    UI.Show(row, rope[index])

    if rope[index] then
      Paint(row, rope[index], mine)
    end
  end

  UI.Show(part.empty, not rope[1])
  UI.Show(part.found, searching)

  if searching then
    part.hits:Set(Hits(), "No Echo of your class has these letters.")
  end

  -- while somebody searches there's room for all the hits
  local high = max(rope[1] and #rope * ROW or EMPTY, searching and HITS * HIT + 8 or 0)

  part.low:ClearAllPoints()
  part.low:SetPoint("TOPLEFT", 0, -TOP - high)
  window:SetHeight(TOP + high + LOW)
  part.take:Set(BN.opt.lassotake)
  part.orbs:SetText(BN.Guard.Words())

  local run, hunting = Swap.State(), Lasso.On()
  local idle, chance, limit = Lasso.Idle(), Lasso.Chance(), Lasso.Limit()
  local last, waits = Lasso.Last(), hunting and Swap.Waits()

  part.most:Words(BN.Tongue(BN.Plural(limit, "orb")))
  part.goes:Refresh()

  if not Lasso.Goes(1)[1] then
    part.goes:Words("Pick one")
  end

  part.chance:SetText(hunting and BN.Speak("%s, %d of %d orbs spent.", Lasso.Names(2), run.used, run.hunt.most) .. (waits and "\n" .. UI.EMBER .. BN.Tongue(waits) .. "|r" or "") or last and GetTime() - last.at < READ and (last.good and UI.GREEN or UI.EMBER) .. last.text .. "|r" or
    idle and rope[1] and UI.GREY .. BN.Tongue(idle) .. "|r" or chance and (limit > 1 and BN.Speak("The chance for a catch: %s with one orb, %s with %d.", Percent(chance), Percent(Grades.Luck(chance, limit)), limit) or
    BN.Speak("The chance for a catch: %s.", Percent(chance))) or rope[1] and "It costs one stack of another Echo, and it asks before." or "")
  part.throw:Words(hunting and "Stop it" or "Throw the lasso")
  part.throw:Look(hunting and "plain" or "main")
  part.throw:Usable(hunting or not idle and not Swap.On() and not Grades.On())
end

-- /bull lasso, and the buttons for it. group: this one goes onto the rope right away.
function BN.ShowLasso(group)
  if not window then
    Build()
  elseif window:IsShown() and not group then
    window:Hide()
    return
  end

  if group then
    Lasso.Put(group)
  end

  Echoes.Learn()
  window:Show()
  window:Raise()
  BN.Changed()
end

function BN.LassoParts()
  return window, part
end

BN.Start(function()
  BN.View(Refresh)
  BN.Every(0.5, function()
    if window and window:IsShown() then
      BN.Changed()
    end
  end)
end)
