-- Moo's Piggy Bank: your bags and your three banks, the gold of all of your characters, and where everything lies, in one place. It has three views: "Banks" (PageBag.lua), "Gold" (here) and "Find" (PageStorage.lua).
-- What happens by itself stands in a fold below the first two, see PiggyAsk.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, min = math.floor, math.min
local format = string.format

local DOWN = 26                         -- so far below the top the views begin, under the row of their names
-- the names that the views had before, for macros, other addons and older walkthroughs
local OLD = { bag = "banks", fill = "banks", how = "gold", things = "find" }

local views, order = {}, {}
local current
local bank = {}                         -- the page

-- A view: { name, title, wide = its button, place, build(frame), refresh(), show(), hide(), parts() }
function TP.PiggyView(view)
  views[view.name] = view
  order[#order + 1] = view
  table.sort(order, function(a, b) return a.place < b.place end)
end

function TP.PiggyShows()
  current = current or views[TP.opt.piggytab] and TP.opt.piggytab or "gold"

  return current
end

-- once: only this time, so the next time it's the one from before again
function TP.SetPiggy(name, once)
  name = OLD[name] or name
  current = views[name] and name or TP.PiggyShows()

  if not once then
    TP.opt.piggytab = current
  end

  TP.Changed()
end

-- goes to one of them, wherever the page is open
function TP.OpenPiggy(name)
  TP.SetPiggy(name)
  TP.Go("piggy")
end

-- Gold

local gold = {}

-- Ebonhold's achievement for gold in the Piggy Bank: how much, and the bonus on ashes
local PIGGY = { { 100000, 2 }, { 1000000, 3 }, { 10000000, 5 } }
local LEFT = 214                        -- how wide the card with the bull is

local function PutAway()
  local ok, why = TP.BankFromHere()

  if not ok then
    TP.Tell(why, true)
  end
end

local function BuildGold(frame)
  local page, high = CreateFrame("Frame", nil, frame), TP.HIGH - DOWN - 28

  page:SetPoint("TOPLEFT")
  page:SetWidth(TP.WIDE)
  page:SetHeight(high)

  local left = UI.Box(page, 0, 0, LEFT, high)

  gold.left = left

  UI.Picture(UI.Icon(left, 35, 0, 144), "*Piggy")
  gold.sum = UI.Label(left, "GameFontNormalLarge", 8, -148, LEFT - 16, "CENTER")
  gold.seen = MooSkin.Ink(UI.Label(left, "GameFontHighlightSmall", 8, -170, LEFT - 16, "CENTER"), "soft")
  gold.bars = {}

  for index in ipairs(PIGGY) do
    gold.bars[index] = UI.Meter(left, 14, -214 - (index - 1) * 32, LEFT - 28)
  end

  local over = CreateFrame("Frame", nil, left)

  over:SetPoint("TOPLEFT", 8, -208)
  over:SetWidth(LEFT - 16)
  over:SetHeight(104)
  over:EnableMouse(true)
  UI.Tip(over, "More ashes for gold", "Gold that lies in the Piggy Bank gives you more ashes permanently: 2% for 100,000 gold, 3% for 1,000,000 and 5% for 10,000,000. That's Ebonhold's achievement \"Piggy Bank\".")

  local wide = TP.WIDE - LEFT - 12
  local right = UI.Box(page, LEFT + 12, 0, wide, high)

  gold.right = right
  UI.Label(right, "GameFontNormal", 14, -10, 200):SetText("All of your characters")
  gold.all = UI.Label(right, "GameFontNormal", 206, -10, 132, "RIGHT")
  gold.list = UI.List(right, 1, -32, wide - 2, 7, 20, { { 14, 190 }, { 205, 132, "RIGHT" }, { 346, 88, "RIGHT" } }, function(row, one)
    local color = RAID_CLASS_COLORS[one.class or ""]

    row.icon:SetTexture(nil)
    row.text[1]:SetText(color and format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, one.name) or one.name)
    row.text[2]:SetText(one.money and TP.Money(one.money) or UI.GREY .. "-|r")
    row.text[3]:SetText(UI.GREY .. (one.me and "you" or one.seen and TP.Ago(one.seen) or "") .. "|r")
  end, function(one, which)
    -- for characters that don't exist any more
    if which == "RightButton" and one.person and not one.me then
      UI.Ask("Take this one off the list?", format("%s, with everything this panel knows about it. The next time you log in with it, it's "
        .. "back.", one.name), "Take it off", function() TP.realm.people[one.name] = nil end)
    end
  end)
  gold.warn = MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 14, -176, wide - 28), "soft")
  UI.Line(right, 14, -210, wide - 28)

  -- in and out, side by side
  UI.Label(right, "GameFontHighlightSmall", 14, -224, 74):SetText("Always keep")
  gold.keep = UI.Count(right, 92, -219, 64, 6, function(text)
    local number = tonumber(text)

    -- the same as everybody else: no rule of its own
    TP.me.keep = number and number ~= TP.opt.keep and number or nil
    TP.Turn()
  end)
  UI.Label(right, "GameFontHighlightSmall", 164, -224, 60):SetText("gold here")
  UI.Tip(gold.keep, "Always keep", "So much stays with the character that you play now. What you have for all of them stands below, under \"By itself\".")
  gold.move = UI.Push(right, "", 14, -246, 200, PutAway)
  gold.move:SetHeight(24)
  UI.Tip(gold.move, function() return gold.move:GetText() end, function() return gold.reason end)
  UI.Label(right, "GameFontHighlightSmall", 240, -224, 56):SetText("Take out")
  gold.much = UI.Count(right, 302, -219, 64, 6, function() end)
  gold.much:SetText("1000")
  UI.Label(right, "GameFontHighlightSmall", 374, -224, 50):SetText("gold")
  gold.take = UI.Quiet(UI.Push(right, "Take it out", 240, -246, 200, function()
    local ok, why = TP.TakeGold((tonumber(gold.much:GetText()) or 0) * 10000)

    if not ok then
      TP.Tell(why, true)
    end
  end))
  gold.take:SetHeight(24)
  UI.Tip(gold.take, "Take it out", "From the Piggy Bank to the character that you play now.")
  gold.why = MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 14, -278, wide - 28), "soft")
  gold.fold = TP.ByItself(frame, page)
end

local function RefreshGold()
  local list, sum = TP.Everybody()
  local warband, more = TP.Warband(), TP.Surplus()
  local near = TP.AtBank() or TP.Owns("bank")
  local can = near and TP.HasWarband() and warband.open ~= false
  local have, unknown = floor((warband.gold or 0) / 10000), false

  gold.sum:SetText(warband.seen and TP.Money(warband.gold or 0) or "-")
  gold.seen:SetText(not TP.HasWarband() and "The Piggy Bank isn't there. Is Ebonhold's own addon switched on?" or not warband.seen and "Open a bank once, then I know what's in it." or warband.open == false
    and "Not unlocked yet. That costs 1,000 gold once, at any bank." or format("in the Piggy Bank, seen %s", TP.Ago(warband.seen)))

  for index, one in ipairs(PIGGY) do
    gold.bars[index]:Set(min(1, have / one[1]), format("+%d%% ashes", one[2]), format("%s gold", TP.Number(one[1])))
  end

  for _, one in ipairs(list) do
    unknown = unknown or not one.money
  end

  table.insert(list, 1, { name = "Piggy Bank", money = warband.gold, seen = warband.seen })
  gold.list:Set(list)
  gold.all:SetText(TP.Money(sum))
  gold.warn:SetText(TP.NearCap() and UI.ORANGE .. "A character can't carry more than 214,748 gold. Put some of it away.|r"
    or unknown and "No number? Log in with that character once, then its gold is here, too."
    or "A character can carry 214,748 gold, the Piggy Bank holds more. A right-click takes a deleted character off the list.")

  local gets, empty = more <= -10000, (warband.gold or 0) < 10000
  local does = can and (more >= 10000 or gets and not empty)

  -- a click that puts something away is the next step here. Getting some is only there for whoever wants it.
  UI.Look(gold.move, does and more >= 10000 and "main" or "quiet")
  gold.move:SetText(more >= 10000 and format("Put %s away", TP.Money(more)) or gets and format("Get %s", TP.Money(-more)) or "Put gold away")
  UI.Enable(gold.move, does)
  UI.Enable(gold.take, can and not empty)
  gold.reason = more >= 10000 and "From the character that you play now into the Piggy Bank. What it should always keep stays." or gets and "From the Piggy Bank to the character that you play now, until it has what it should always keep."
    or "This character has as much as it should always keep, so there's nothing to put away."
  gold.why:SetText(not near and "Go to a bank for this. With the Toolbelt's bank it works from anywhere." or not can and "" or gets and warband.seen and empty and "The Piggy Bank is empty."
    or TP.AtBank() and "" or "Your Toolbelt's bank opens for a moment and closes again.")
  gold.fold:Refresh()
end

TP.PiggyView({ name = "gold", title = "Gold", wide = 60, place = 2, build = BuildGold, refresh = RefreshGold, show = function()
  gold.keep:SetText(tostring(TP.me.keep or TP.opt.keep))
  gold.fold:Show()
end, parts = function()
  return { piggy = gold.left, list = { gold.right, 4, -4, 454, 204 }, keep = { gold.right, 8, -214, 212, 62 }, move = gold.move, take = { gold.right, 232, -214, 214, 62 }, ticks = gold.fold.head }
end })

-- The page with all of them

local function Build(page)
  local names = {}

  for index, view in ipairs(order) do
    names[index] = { view.name, view.title, view.wide }
  end

  bank.page = page
  bank.names = UI.Choice(page, 0, 0, names, TP.PiggyShows, function(name) TP.OpenPiggy(name) end, true)
  bank.ask = TP.PiggyQuestion(page, 206, 0)

  for _, view in ipairs(order) do
    view.frame = CreateFrame("Frame", nil, page)
    view.frame:SetPoint("TOPLEFT", 0, -DOWN)
    view.frame:SetWidth(TP.WIDE)
    view.frame:SetHeight(TP.HIGH - DOWN)
    view.frame:Hide()
    TP.Safe(view.build, view.frame)
  end
end

local shown

local function Show()
  local name = TP.PiggyShows()
  local view = views[name]

  if shown and shown ~= name and views[shown].hide then
    views[shown].hide()
  end

  shown = name

  for _, one in ipairs(order) do
    UI.Show(one.frame, one == view)
  end

  if view.show then
    view.show()
  end
end

TP.Page({
  name = "piggy", title = "Moo's Piggy Bank",
  about = "Your bags, your three banks, and the gold of all of your characters.",
  icon = "*PiggyIcon", place = 8,
  game = { on = function() return TP.AtBank() and TP.PiggyShows() ~= "banks" end, run = TP.TheirBank, tip = "The bank the way the game shows it, with Ebonhold's tabs for the other two below it." },
  build = Build,
  refresh = function()
    if shown ~= TP.PiggyShows() then
      Show()
    end

    bank.names:Refresh()
    bank.ask:Look()
    views[shown].refresh()
  end,
  show = Show,
  hide = function()
    if shown and views[shown].hide then
      views[shown].hide()
    end
  end,
  parts = function()
    local parts = { names = { bank.page, 0, 2, 198, 24 } }

    for name, part in pairs(views[TP.PiggyShows()].parts and views[TP.PiggyShows()].parts() or {}) do
      parts[name] = part
    end

    return parts
  end,
  news = function() return TP.NearCap() and UI.ORANGE .. "full|r" or "" end,
})

TP.Lines.piggy = function()
  return TP.NearCap() and UI.ORANGE .. "Almost full|r" or format("%s in all", TP.Money((select(2, TP.Everybody()))))
end

-- At a bank it's about the banks, and after that it's the view from before again, unless you're still looking at it
local before

TP.On("BANKFRAME_OPENED", function()
  if not TP.Visiting() and TP.PiggyShows() ~= "banks" then
    before = TP.PiggyShows()
    TP.SetPiggy("banks", true)
  end
end)

TP.On("BANKFRAME_CLOSED", function()
  if before and TP.PiggyShows() == "banks" and not TP.Shows("piggy") then
    TP.SetPiggy(before, true)
  end

  before = nil
end)
