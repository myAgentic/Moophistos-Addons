-- Moo's Piggy Bank: everything about the Warband bank, the one that all of your characters share, in one place. Gold goes in and comes out by itself, things for
-- your other characters go in, and whatever you own can be found. The first view says what it can do, and has the switches for it. The others are from here
-- (the gold) and from PageStorage.lua (what goes in, and the search).

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max = math.floor, math.max
local format = string.format

local DOWN = 26                         -- so far below the top the views begin, under the row of their names
local ART = "Interface\\AddOns\\" .. ADDON .. "\\"

local views, order = {}, {}
local current = "how"
local bank = {}                         -- the page

-- A view: { name, title, wide = its button, build(frame), refresh(), show(), hide(), parts() }
function TP.PiggyView(view)
  views[view.name] = view
  order[#order + 1] = view
end

function TP.PiggyShows()
  return current
end

function TP.SetPiggy(name)
  current = views[name] and name or current
  TP.Changed()
end

-- goes to one of them, wherever the page is open
function TP.OpenPiggy(name)
  TP.SetPiggy(name)
  TP.Go("piggy")
end

-- What it can do

local how = { rows = {} }

-- Ebonhold's achievement for gold in the Warband bank: how much, and the bonus on ashes
local PIGGY = { { 100000, 2 }, { 1000000, 3 }, { 10000000, 5 } }

-- { option or nil, what it does, words for right now, tip, button, where that goes }
local function Rows()
  local list, all = TP.Bulk()
  local keep = TP.Number(TP.me.keep or TP.opt.keep)

  return {
    { "deposit", "Put gold away by itself", format("%s keeps %s gold, the rest goes in when a bank opens", TP.name, keep), "Gold that you don't need on hand is safe there, and every character can get it.", "Gold", "gold" },
    { "fill", "Fill my pockets", format("under %s gold, the bank fills it up again", TP.Number(TP.FillAt() / 10000)), "When this character has less than it should keep, the bank fills it up.", "Gold", "gold" },
    { "draw", "Pay when I'm short", TP.Owns("bank") and "at the auction house, too: it gets what's missing and goes on" or "only at a bank. At the auction house that takes the Toolbelt's bank",
      "When you buy something and the gold on hand isn't enough, the missing part comes out of Moo's Piggy Bank, and the purchase goes on. At the auction house that needs the Toolbelt's bank from "
      .. "Ebonhold's shop, because it opens anywhere." },
    { "bulk", "Put things in by itself", list[1] and format("%s in your bags could go in right now", TP.Plural(all, "thing")) or "tomes, Ebonhold's items, materials", "Tomes that another character still needs, Tormented Cloth, orbs and the like, and "
      .. "materials for profession contracts go in whenever a bank opens. You choose what.", "Fill it", "fill" },
    { nil, "Knows where everything is", "bags, banks, mail and auctions of all characters", "Type a name, see who has it and where, and get it out of the bank with one click.", "Search", "things" },
    { nil, "Works from anywhere", TP.Owns("bank") and UI.GREEN .. "you have the Toolbelt's bank|r" or "with the Toolbelt's bank. Without it: at any bank", "The Toolbelt's bank from Ebonhold's shop opens for a moment and closes again. You don't have to go "
      .. "anywhere for it." },
  }
end

local function BuildHow(frame)
  local left = UI.Box(frame, 0, 0, 214, TP.HIGH - DOWN)

  how.left = left

  local art = left:CreateTexture(nil, "ARTWORK")

  art:SetTexture(ART .. "Piggy")
  art:SetPoint("TOPLEFT", 23, -4)
  art:SetWidth(168)
  art:SetHeight(168)
  how.sum = UI.Label(left, "GameFontNormalLarge", 8, -176, 198, "CENTER")
  how.seen = UI.Label(left, "GameFontHighlightSmall", 8, -196, 198, "CENTER")
  how.next = UI.Label(left, "GameFontHighlightSmall", 12, -226, 190, "CENTER")
  how.bars = {}

  for index, one in ipairs(PIGGY) do
    local y = -246 - (index - 1) * 31

    UI.Label(left, "GameFontHighlightSmall", 14, y, 120):SetText(format("%s gold", TP.Number(one[1])))
    UI.Label(left, "GameFontNormalSmall", 120, y, 80, "RIGHT"):SetText(format("+%d%% ashes", one[2]))
    how.bars[index] = UI.Progress(left, 14, y - 14, 186)
  end

  local over = CreateFrame("Frame", nil, left)

  over:SetPoint("TOPLEFT", 8, -222)
  over:SetWidth(198)
  over:SetHeight(118)
  over:EnableMouse(true)
  UI.Tip(over, "Ebonhold's achievement Piggy Bank", "Gold in the Warband bank gives you more ashes for good: 2% for 100,000 gold, 3% for 1,000,000 and 5% for 10,000,000.")

  local right = UI.Box(frame, 224, 0, TP.WIDE - 224, TP.HIGH - DOWN)

  how.right = right
  UI.Label(right, "GameFontNormalLarge", 14, -12, 316):SetText("One bank for all of your characters")
  how.setup = UI.Quiet(UI.Push(right, "Set it up", TP.WIDE - 336, -9, 100, function() TP.AskPiggy() end))
  UI.Tip(how.setup, "Set it up", "Asks once more what Moo's Piggy Bank should do by itself, how much gold stays with you, and when it opens and closes.")

  local text = UI.Label(right, "GameFontHighlightSmall", 14, -34, 424)

  text:SetText("Ebonhold calls it the Warband bank. What one character puts in, every other one can take out, so there's no logging in and out for it.")

  for index = 1, 6 do
    local row = CreateFrame("Frame", nil, right)
    local y = -72 - (index - 1) * 44

    row:SetPoint("TOPLEFT", 8, y)
    row:SetWidth(TP.WIDE - 240)
    row:SetHeight(42)
    row:EnableMouse(true)

    if index % 2 == 1 then
      local back = row:CreateTexture(nil, "BACKGROUND")

      back:SetTexture(1, 0.9, 1, 0.045)
      back:SetAllPoints()
    end

    row.tick = UI.Tick(row, 4, -9, 10, "", function(on)
      TP.opt[row.option] = on
      TP.Turn()
    end)
    row.dot = UI.Label(row, "GameFontNormalLarge", 12, -12, 14, "CENTER")
    row.dot:SetText("*")
    row.title = UI.Label(row, "GameFontNormal", 36, -7, 290)
    row.words = UI.Label(row, "GameFontHighlightSmall", 36, -23, 380)
    row.words:SetHeight(12)
    row.go = UI.Quiet(UI.Push(row, "", TP.WIDE - 360, -10, 112, function()
      if row.act then
        row.act()
      else
        TP.OpenPiggy(row.to)
      end
    end))
    UI.Tip(row, function() return row.title:GetText() end, function() return row.tip end)
    how.rows[index] = row
  end
end

local function PutAway()
  local ok, why = TP.BankFromHere()

  if not ok then
    TP.Tell(why, true)
  end
end

local function RefreshHow()
  local warband, more = TP.Warband(), TP.Surplus()
  local can = (TP.AtBank() or TP.Owns("bank")) and TP.HasWarband() and warband.open ~= false
  local have, goal = floor((warband.gold or 0) / 10000), nil

  how.sum:SetText(warband.seen and TP.Money(warband.gold or 0) or "?")
  how.seen:SetText(not TP.HasWarband() and "Is Ebonhold's own addon switched on?" or not warband.seen and "Open a bank once, then I know." or warband.open == false and UI.ORANGE
    .. "Not unlocked yet: 1,000 gold, once|r" or UI.GREY .. format("in there, seen %s|r", TP.Ago(warband.seen)))

  for index, one in ipairs(PIGGY) do
    goal = goal or have < one[1] and one or nil
    how.bars[index]:SetValue(math.min(1, have / one[1]))
  end

  how.next:SetText(goal and format("%s gold to go for +%d%% ashes", TP.Number(goal[1] - have), goal[2]) or UI.GREEN .. "All three steps done|r")

  for index, one in ipairs(Rows()) do
    local row = how.rows[index]

    row.option, row.tip, row.to = one[1], one[4], one[6]
    UI.Show(row.tick, one[1])
    UI.Show(row.dot, not one[1])

    if one[1] then
      row.tick:SetChecked(TP.opt[one[1]])
    end

    row.title:SetText(one[2])
    row.words:SetText(one[3])
    UI.Show(row.go, one[5])
    -- what can be done right now is the gold button: putting gold away
    row.act = index == 1 and more >= 10000 and can and PutAway or nil
    UI.Look(row.go, row.act and "main" or "quiet")
    row.go:SetText(row.act and format("Put %s away", TP.Money(more)) or one[5] or "")
  end
end

TP.PiggyView({ name = "how", title = "What it does", wide = 110, build = BuildHow, refresh = RefreshHow, parts = function() return { how = how.right, piggy = how.left } end })

-- Gold

local gold = { ticks = {} }

local function BuildGold(page)
  local high = TP.HIGH - DOWN
  local box = UI.Box(page, 0, 0, 372, high)

  gold.box = box
  UI.Label(box, "GameFontNormal", 12, -10, 300):SetText("Your characters")
  gold.list = UI.List(box, 1, -34, 370, 12, 20, { { 14, 150 }, { 166, 100, "RIGHT" }, { 276, 74, "RIGHT" } }, function(row, one)
    local color = RAID_CLASS_COLORS[one.class or ""]

    row.icon:SetTexture(nil)
    row.text[1]:SetText(color and format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, one.name) or one.name)
    row.text[2]:SetText(one.money and TP.Money(one.money) or UI.GREY .. "?|r")
    row.text[3]:SetText(UI.GREY .. (one.me and "you" or one.seen and TP.Ago(one.seen) or "") .. "|r")
  end, function(one, which)
    -- for characters that don't exist any more
    if which == "RightButton" and one.person and not one.me then
      UI.Ask("Take this one off the list?", format("%s, with everything this panel knows about it. The next time you log in with it, it's "
        .. "back.", one.name), "Take it off", function() TP.realm.people[one.name] = nil end)
    end
  end)
  gold.sum = { UI.Label(box, "GameFontNormal", 14, -290, 150), UI.Label(box, "GameFontNormal", 150, -290, 118, "RIGHT") }
  gold.sum[1]:SetText("All your gold")
  gold.warn = UI.Label(box, "GameFontHighlightSmall", 14, -312, 346)

  local right = UI.Box(page, 382, 0, 294, high)

  gold.right = right
  UI.Label(right, "GameFontNormal", 14, -10, 260):SetText("Moo's Piggy Bank")
  gold.bank = UI.Label(right, "GameFontHighlightSmall", 14, -30, 266)
  gold.name = UI.Label(right, "GameFontNormalSmall", 14, -72, 90)
  gold.name:SetText("Always keep")
  gold.keep = UI.Count(right, 104, -67, 64, 6, function(text)
    local number = tonumber(text)

    -- the same as everybody else: no rule of its own
    TP.me.keep = number and number ~= TP.opt.keep and number or nil
    TP.Turn()
  end)
  UI.Label(right, "GameFontHighlightSmall", 176, -72, 104):SetText("gold with this one")
  gold.move = UI.Push(right, "", 14, -96, 266, PutAway)
  gold.why = UI.Label(right, "GameFontHighlightSmall", 14, -123, 266)
  UI.Label(right, "GameFontNormalSmall", 14, -164, 90):SetText("Take out")
  gold.much = UI.Count(right, 104, -159, 64, 6, function() end)
  gold.much:SetText("1000")
  UI.Label(right, "GameFontHighlightSmall", 176, -164, 30):SetText("gold")
  gold.take = UI.Quiet(UI.Push(right, "Take it out", 206, -158, 74, function()
    local ok, why = TP.TakeGold((tonumber(gold.much:GetText()) or 0) * 10000)

    if not ok then
      TP.Tell(why, true)
    end
  end))

  -- the ones that belong to another one stand further in below it. They have the same names as on the first page.
  for index, one in ipairs({
    { "deposit", "Put gold away by itself", "Whenever a bank opens, what's more than this character keeps goes into Moo's Piggy Bank." },
    { "fill", "Fill my pockets below", "Whenever a bank opens and this character has less gold than this, the bank fills it up to what it keeps." },
    { "shut", "Then close the bank again", "After one of the two above.", 18 },
    { "anywhere", "Also after collecting mail", "With the Toolbelt's bank: it opens for a moment, takes the gold and closes again.", 18 },
    { "draw", "Pay when I'm short", "When you buy something and the gold on hand isn't enough, the missing part comes out of Moo's Piggy Bank. At the auction house that needs the Toolbelt's bank." },
  }) do
    local far = one[4] or 0

    gold.ticks[one[1]] = UI.Tick(right, 14 + far, -196 - (index - 1) * 24, 240 - far, one[2], function(on)
      TP.opt[one[1]] = on
      TP.Turn()
    end)
    UI.Tip(gold.ticks[one[1]], one[2], one[3])

    if one[1] == "fill" then
      gold.low = UI.Count(right, 186, -196 - (index - 1) * 24, 56, 6, function(text)
        TP.opt.fillat = tonumber(text)
      end)
      UI.Label(right, "GameFontHighlightSmall", 248, -201 - (index - 1) * 24, 40):SetText("gold")
    end
  end
end

local function RefreshGold()
  local list, sum = TP.Everybody()
  local warband, more = TP.Warband(), TP.Surplus()
  local can = TP.AtBank() or TP.Owns("bank")

  local unknown = false

  for _, one in ipairs(list) do
    unknown = unknown or not one.money
  end

  table.insert(list, 1, { name = UI.GOLD .. "Moo's Piggy Bank|r", money = warband.gold, seen = warband.seen })
  gold.list:Set(list)
  gold.sum[2]:SetText(TP.Money(sum))
  gold.warn:SetText(TP.NearCap() and UI.ORANGE .. "A character can't carry more than 214,748 gold. Put some of it away!|r"
    or unknown and "Is there a \"?\"? Log in with that character once, then its gold is here, too."
    or "A character can carry 214,748 gold, the bank holds more. A right-click takes a deleted one off the list.")
  gold.bank:SetText(not TP.HasWarband() and "Ebonhold's Warband bank isn't there. Is Ebonhold's own addon switched on?"
    or not warband.seen and "Open a bank once, then I know what's in it." or not warband.open
    and "Your Warband bank isn't unlocked yet. That costs 1,000 gold once, at any bank." or format("%s in there, seen %s.\nAll of your characters share it.",
      TP.Money(warband.gold), TP.Ago(warband.seen)))
  UI.Enable(gold.take, can and warband.open ~= false and (warband.gold or 0) >= 10000)
  gold.move:SetText(more >= 0 and more < 10000 and "Nothing to put away" or more >= 0 and format("Put %s away", TP.Money(max(0, more))) or format("Get %s", TP.Money(-more)))
  UI.Enable(gold.move, can and warband.open ~= false and (more >= 10000 or more <= -10000 and (warband.gold or 0) >= 10000))
  gold.why:SetText(not can and "Go to a bank for this. With the Toolbelt's bank it works from anywhere."
    or more <= -10000 and warband.seen and warband.open and (warband.gold or 0) < 10000 and "Moo's Piggy Bank is empty."
    or TP.AtBank() and "" or "Your Toolbelt's bank opens for a moment and closes again.")

  -- what does nothing right now is gray
  for name, on in pairs({ shut = TP.opt.deposit or TP.opt.fill, anywhere = TP.opt.deposit and TP.Owns("bank") }) do
    UI.Enable(gold.ticks[name], on)
    gold.ticks[name].label:SetTextColor(on and 1 or 0.55, on and 1 or 0.52, on and 1 or 0.5)
  end

  for name, tick in pairs(gold.ticks) do
    tick:SetChecked(TP.opt[name])
  end
end

TP.PiggyView({ name = "gold", title = "Gold", wide = 70, build = BuildGold, refresh = RefreshGold, show = function()
  gold.keep:SetText(tostring(TP.me.keep or TP.opt.keep))
  gold.low:SetText(tostring(TP.opt.fillat or TP.me.keep or TP.opt.keep))
end, parts = function()
  return { list = gold.box, bank = { gold.right, 4, -4, 286, 72 }, keep = { gold.right, 6, -62, 282, 30 }, move = gold.move, take = { gold.right, 6, -153, 282, 32 }, ticks = { gold.right, 8, -212, 278,
    126 } }
end })

-- The page with all of them

local function Build(page)
  local names = {}

  for index, view in ipairs(order) do
    names[index] = { view.name, view.title, view.wide }
  end

  bank.page = page
  bank.names = UI.Choice(page, 0, 0, names, function() return current end, function(name) TP.OpenPiggy(name) end)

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
  local view = views[current]

  if shown and shown ~= current and views[shown].hide then
    views[shown].hide()
  end

  shown = current

  for _, one in ipairs(order) do
    UI.Show(one.frame, one == view)
  end

  if view.show then
    view.show()
  end
end

TP.Page({
  name = "piggy", title = "Moo's Piggy Bank",
  about = "One bank for all of your characters: gold, tomes and materials.",
  icon = "*PiggyIcon", place = 8,
  game = { on = function() return TP.AtBank() and current ~= "bag" end, run = TP.TheirBank, tip = "The bank the way the game shows it, with Ebonhold's tabs for the other two below it." },
  build = Build,
  refresh = function()
    if shown ~= current then
      Show()
    end

    bank.names:Refresh()
    views[current].refresh()
  end,
  show = Show,
  hide = function()
    if shown and views[shown].hide then
      views[shown].hide()
    end
  end,
  parts = function()
    local parts = { names = { bank.page, 0, 2, 360, 24 } }

    for name, part in pairs(views[current].parts and views[current].parts() or {}) do
      parts[name] = part
    end

    return parts
  end,
  news = function() return TP.NearCap() and UI.ORANGE .. "full|r" or "" end,
})

TP.Lines.piggy = function()
  return TP.NearCap() and UI.ORANGE .. "Almost full|r" or format("%s in all", TP.Money((select(2, TP.Everybody()))))
end
