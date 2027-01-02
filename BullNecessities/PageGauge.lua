-- "What it costs": how much memory each module needs and how long it works, with the switches for it beside that. Everything on it stops when it closes, see Gauge.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Gauge, Switch = BN.UI, BN.Gauge, BN.Switch
local format = string.format

local WIDE, HIGH = 724, 394
local LEFT = 500                        -- how wide the list is
local RIGHT = WIDE - LEFT - 10          -- and what stands beside it
local ROWS, TALL = 12, 21
local AGAIN = 1                         -- seconds from one look at the numbers to the next
local SOON = 5                          -- seconds until the times say something
local LATE = 15                         -- ms at a time, and a picture comes late
local SHARE = 146                       -- how long the line under the one with the most is

local TOP = 26                          -- the one sentence above everything, and below it the numbers
local LIST = -TOP - 82                  -- where the list begins

local part = {}
local sort, chosen = "memory", nil
local by, most = "size", 0              -- what the lines under the names are about, and the most that one has of it

-- What can be made calmer without switching a module off: { option, words, tip, what else happens }
local CALMER = {
  farm = { { "nodemap", "Dots on the world map" }, { "nodemini", "Dots on the minimap" }, { "overnodes", "Dots on the map over the screen", function() BN.Over.Look() end } },
  portal = { { "portalmap", "Portals on the world map" }, { "portalbar", "Small bar for open portals" } },
  bossmods = { { "bossbars", "Bars for what comes next" } },
  meter = { { "feed", "Combat feed", function(on) BN.Feed.Switch(on) end }, { "fightlog", "Write my fights down" } },
  mooquest = { { "ownquests", "MooQuest's list on the screen" } },
  over = { { "over", "Show the map", function(on) BN.Over.Switch(on) end }, { "overworld", "Out in the world, too", function() BN.Over.Look() end }, { "overdots", "The minimap's own dots, too (beta)" },
    { "overtour", "And the rest of the route", function() BN.Over.Look() end } },
  tomes = { { "tips", "Show in tooltips what your build wants of an item" } },
  chat = { { "bullmark", "Chats mark who has this addon with a green bull" } },
  shared = { { "modules", "Bar with all modules", function(on) BN.Modules.Set(on) end }, { "purse", "Bar with ashes, shards, orbs and essence", function(on) BN.Purse.Set(on) end },
    { "tradebar", "Bar with your professions", function(on) BN.Trades.Set(on) end },
    { "arrow", "A flat arrow for yourself on the world map" } },
}
local MOST = 5                          -- so many ticks fit

-- KB, in words
local function Size(size)
  return size >= 1000 and format("%.1f MB", size / 1024) or format("%.0f KB", size)
end

local function Title(one)
  return one.title .. (one.second and " " .. one.second or "")
end

-- a row for each module that the game has, and for what belongs to none
local function Rows()
  local list = {}

  local function Add(name, title, moo, module)
    local size, counted = Gauge.Weight(name)
    local each, longest, made = Gauge.Work(name)

    list[#list + 1] = { name = name, title = title, moo = moo, module = module, size = size, counted = counted, each = each, longest = longest, made = made }
  end

  for _, page in ipairs(BN.AllPages()) do
    Add(page.name, Title(page), page.moo, true)
  end

  for name, one in pairs(Gauge.OTHERS) do
    Add(name, one[1], one[2], false)
  end

  by = sort == "memory" and "size" or sort == "work" and "each" or "longest"

  table.sort(list, function(one, other)
    local a, b = one[by] or 0, other[by] or 0

    if a ~= b then
      return a > b
    end

    return one.name < other.name
  end)
  most = list[1][by] or 0

  return list
end

local STATES = { never = "off", rests = "paused", always = "always there", on = "on" }

local function Paint(row, one)
  local state = one.module and Gauge.State(one.name)
  local dim = state == "never" or state == "rests"

  UI.MooAt(row.icon, one.moo)
  row.name:SetText(one.title)
  MooSkin.Ink(row.name, dim and "soft" or "ink")
  row.icon:SetAlpha(dim and 0.55 or 1)

  -- next to the one with the most
  local share = most > 0 and (one[by] or 0) / most or 0

  UI.Show(row.share, share > 0.01)
  row.share:SetWidth(math.max(2, SHARE * share))
  -- what's only an estimate is gray
  row.size:SetText(one.size and (one.counted and Size(one.size) or UI.GREY .. BN.Speak("about %s", Size(one.size)) .. "|r") or UI.GREY .. "-|r")
  row.each:SetText(one.each >= 0.005 and format("%.2f ms", one.each) or UI.GREY .. "-|r")
  row.longest:SetText(one.longest >= 0.05 and format("%.1f ms", one.longest) or UI.GREY .. "-|r")
  UI.Show(row.turn, state)
  row.turn.one = one
  row.turn:Words(state and (dim and UI.GREY or "") .. BN.Tongue(STATES[state]) .. (dim and "|r" or "") or "")
end

-- the ten largest addons, for the tooltip
local function Largest()
  local words, counted = {}, Gauge.Counted()

  for index = 1, math.min(10, counted and #counted.list or 0) do
    words[index] = format("%s  %s", Size(counted.list[index][2]), counted.list[index][1])
  end

  return BN.Tongue("The ten largest:") .. "\n" .. table.concat(words, "\n")
end

local function Set(way)
  local name = chosen

  if way == "never" then
    if Switch.Folder(name) then
      Switch.Ask(name, false)
    else
      Switch.Set(name, false)
    end

    return
  end

  if Switch.Never(name) then
    if Switch.Folder(name) then
      return Switch.Ask(name, true)
    end

    Switch.Set(name, true)
  end

  if BN.Activity.Can(name) then
    BN.Activity.SetAlways(name, way == "always")
  end
end

local function Way()
  return chosen and (Switch.Never(chosen) and "never" or BN.Activity.Can(chosen) and BN.Activity.Always(chosen) and "always" or "needed") or nil
end

-- the same three ways as a list, right at the line of a module
local function Ask(button)
  chosen = button.one.name

  local rests = BN.Activity.Can(chosen)
  local list = { { "needed", rests and "When it's needed" or "On" }, { "never", "Off" } }

  if rests then
    table.insert(list, 1, { "always", "Always there" })
  end

  button.set = Set
  UI.Menu(button, list, Way(), 130)
  BN.Changed()
end

local function Build(frame)
  part.calm = MooSkin.Fill(UI.Art(frame, "Tick", 4, -4, 12, 12, "OVERLAY"), "good")
  part.verdict = UI.Line(frame, "GameFontHighlight", 22, -3, WIDE - 26)

  local box = CreateFrame("Frame", nil, frame)

  box:SetPoint("TOPLEFT", 0, -TOP)
  box:SetWidth(WIDE)
  box:SetHeight(48)
  UI.Under(box)

  part.heads = {}

  for index, one in ipairs({
    { "suite", "Bull Necessities", "What the game has counted for this addon, with everything that it remembers right now." },
    { "ours", "Moophisto's other addons", "The Tradesman Panel and MooRanks, as the game has counted them." },
    { "all", "All of your addons", Largest },
  }) do
    local cell = CreateFrame("Frame", nil, box)

    cell:SetPoint("TOPLEFT", 4 + (index - 1) * 172, -4)
    cell:SetWidth(168)
    cell:SetHeight(38)
    cell:EnableMouse(true)

    local head = UI.Line(cell, "GameFontHighlightSmall", 0, -21, 166)

    head:SetText(one[2])
    MooSkin.Ink(head, "soft")
    part.heads[one[1]] = UI.Line(cell, "GameFontNormalLarge", 0, 0, 166)
    UI.Tip(cell, one[2], one[3])
  end

  part.tidy = UI.Button(box, "Clean up and measure again", WIDE - 186, -10, 186, function()
    Gauge.Count(true)
    BN.Changed()
  end, "plain", 24)
  UI.Tip(part.tidy, "Clean up and measure again", "Throws away what no addon needs any more, and counts what's left. The game does that by itself all the time, so it doesn't make anything faster. But without it the numbers go up and down. It takes a short moment.")

  -- these stand over the numbers that they sort by
  part.sort = UI.Choice(frame, 188, -TOP - 56, {
    { "memory", "Memory", 76, "What a module's files weigh once they're loaded. Gray numbers with \"about\" are estimates, measured outside of the game, because the game only counts whole addons." },
    { "work", "Per second", 70, "How many thousandths of a second it has worked in each second since this page opened." },
    { "longest", "Peak", 88, "The longest piece of work at a time. That's what you feel as a stutter: from about 15 ms on a picture comes late." },
  }, function() return sort end, function(value)
    sort = value
    BN.Changed()
  end, 22, true)

  -- their words end where the numbers below them do
  for _, button in ipairs(part.sort.buttons) do
    button.label:SetJustifyH("RIGHT")
  end

  local clock = CreateFrame("Frame", nil, frame)

  clock:SetPoint("TOPLEFT", 4, -HIGH + 22)
  clock:SetWidth(140)
  clock:SetHeight(20)
  clock:EnableMouse(true)
  part.since = UI.Line(clock, "GameFontHighlightSmall", 0, -4, 140)
  MooSkin.Ink(part.since, "soft")
  UI.Tip(clock, "What it times", "Timed: what the clock and the game's events make a module do. Not timed: what an open window draws by itself.")
  part.anew = UI.Button(frame, "Start over", 150, -HIGH + 22, 96, function()
    Gauge.Anew()
    BN.Changed()
  end, "quiet", 20)
  UI.Tip(part.anew, "Start over", "Begins again with the times. Then do what stutters, and look who has worked the longest.")

  local list = UI.Box(frame, 0, LIST, LEFT, ROWS * TALL + 4)

  part.list = UI.List(list, 1, -2, LEFT - 2, ROWS, TALL, function(row)
    row.icon = UI.Moo(row, 1, 4, -1, 19)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, SHARE)
    row.share = row:CreateTexture(nil, "ARTWORK")
    row.share:SetPoint("BOTTOMLEFT", 28, 1)
    row.share:SetHeight(2)
    MooSkin.Fill(row.share, "faint", 0.7)
    row.size = UI.Line(row, "GameFontHighlightSmall", 175, -5, 84, "RIGHT")
    row.each = UI.Line(row, "GameFontHighlightSmall", 274, -5, 58, "RIGHT")
    row.longest = UI.Line(row, "GameFontHighlightSmall", 365, -5, 58, "RIGHT")
    row.turn = UI.Button(row, "", 426, -2, 62, Ask, "quiet", TALL - 4)
  end, Paint, function(item)
    chosen = item.name
    BN.Changed()
  end)

  -- the one that's chosen
  local x = LEFT + 10
  local side = UI.Box(frame, x, -TOP - 56, RIGHT, HIGH - TOP - 56)

  part.side = side
  part.icon = UI.Moo(side, 1, 8, -8, 26)
  part.title = UI.Line(side, "GameFontNormal", 40, -14, RIGHT - 48)
  part.ways = {}

  for index, one in ipairs({
    { "always", "Always there", "Whatever you do, it's there." },
    { "needed", "When it's needed", "It's paused while you do something that doesn't need it, and it's back as soon as you open it. Moo's Goals has the list of what you can do." },
    { "never", "Off", "Its tab goes away, and it does nothing by itself any more." },
  }) do
    part.ways[one[1]] = UI.Button(side, one[2], 8, -42 - (index - 1) * 23, RIGHT - 16, function()
      Set(one[1])
      BN.Changed()
    end, "quiet", 21)
    UI.Tip(part.ways[one[1]], one[2], one[3])
  end

  part.says = UI.Label(side, "GameFontHighlightSmall", 9, -116, RIGHT - 18)
  MooSkin.Ink(part.says, "soft")
  part.calmer = UI.Line(side, "GameFontNormal", 9, -202, RIGHT - 18)
  part.calmer:SetText("Less work without switching it off")
  part.ticks = {}

  for index = 1, MOST do
    part.ticks[index] = UI.Tick(side, "", 8, -222 - (index - 1) * 18, RIGHT - 12, function(on)
      local one = part.ticks[index].one

      BN.opt[one[1]] = on

      if one[3] then
        one[3](on)
      end
    end)
  end

  part.open = UI.Button(side, "Open", 8, -(HIGH - TOP - 56) + 30, RIGHT - 16, function()
    BN.OpenPage(chosen)
  end, "plain", 22)

  -- it's only there while the page can be seen, and so the clock of the page stands still without it
  local pulse, since = CreateFrame("Frame", nil, frame), 0

  pulse:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since >= AGAIN then
      since = 0
      BN.Changed()
    end
  end)
  pulse:SetScript("OnHide", function() Gauge.Watch(false) end)
end

-- what there is to say about the one that's chosen
local function Words(one)
  if one.name == "words" then
    return "The words of all languages are loaded, whichever you've chosen."
  elseif one.name == "shared" then
    return "The pointer, the windows, your settings and everything else that several modules need. What can't be told apart counts here, too."
  elseif one.name == "over" then
    return "No module of its own. Without the tick below it's gone, and your minimap is back."
  elseif Gauge.Folder(one.name) then
    return "An addon of its own. Switched off, your interface loads again, and then its memory is really free."
  elseif one.name == "crafts" or one.name == "money" then
    return "A page of the Tradesman Panel: most of its memory counts there."
  end

  return "Paused or off, it works less, but its memory isn't free: the game has loaded it with the rest of Bull Necessities."
end

-- what the times mean: has anything made a picture come late?
local function Verdict(list)
  local worst

  for _, one in ipairs(list) do
    worst = (not worst or one.longest > worst.longest) and one or worst
  end

  if Gauge.Since() < SOON then
    return "Play on for a moment, then you see here who makes your game stutter.", "soft"
  elseif worst.longest < LATE then
    return "Nothing here has made your game stutter.", "ink"
  end

  return BN.Speak("Longest so far: %s, %s. That can feel like a stutter.", BN.Tongue(worst.title), format("%.0f ms", worst.longest)), "warn"
end

local function Refresh()
  if not Gauge.On() then
    Gauge.Count()
    Gauge.Watch(true)
  end

  local counted, list, item = Gauge.Counted(), Rows(), nil

  for name, line in pairs(part.heads) do
    line:SetText(Size(counted[name]))
  end

  part.sort:Refresh()
  part.since:SetText(Gauge.Since() < SOON and "Timing ..." or BN.Speak("Timed for %s", BN.Clock(Gauge.Since())))

  for _, one in ipairs(list) do
    item = one.name == chosen and one or item
  end

  item = item or list[1]
  chosen = item.name
  part.list.selected = item

  local words, tone = Verdict(list)

  part.verdict:SetText(words)
  MooSkin.Ink(part.verdict, tone)
  UI.Show(part.calm, tone == "ink")
  part.verdict:SetPoint("TOPLEFT", tone == "ink" and 22 or 4, -3)
  part.list:Set(list)

  -- at the right
  local can, state = BN.Activity.Can(chosen), item.module and Way()

  UI.MooAt(part.icon, item.moo)
  part.title:SetText(item.title)
  part.says:SetText(Words(item))

  -- what isn't there leaves no gap
  local y = -42

  for _, way in ipairs({ "always", "needed", "never" }) do
    local button, there = part.ways[way], item.module and (way ~= "always" or can)

    UI.Show(button, there)
    button:Look(state == way and "on" or "quiet")

    if there then
      button:SetPoint("TOPLEFT", 8, y)
      y = y - 23
    end
  end

  part.says:SetPoint("TOPLEFT", 9, y - 5)
  part.calmer:SetPoint("TOPLEFT", 9, y - 73)

  for index, tick in ipairs(part.ticks) do
    tick:SetPoint("TOPLEFT", 8, y - 91 - (index - 1) * 20)
  end

  part.ways.needed:Words(can and "When it's needed" or "On")

  local calmer = CALMER[chosen] or {}

  UI.Show(part.calmer, calmer[1] ~= nil)

  for index, tick in ipairs(part.ticks) do
    local one = calmer[index]

    tick.one = one
    UI.Show(tick, one)

    if one then
      tick.label:SetText(one[2])
      tick:Set(BN.opt[one[1]])
      tick:Usable(Switch.Counts(one[1]))
    end
  end

  UI.Show(part.open, item.module and not Switch.Never(chosen))
  BN.HeadLine("")
end

BN.Page({ name = "gauge", label = "What it costs", under = "Is it slowing my game?", moo = 27, big = { WIDE + 28, HIGH + 58 }, build = Build, refresh = Refresh,
  show = function(more) chosen = more ~= "" and more or chosen end,
  parts = function() return part end })
