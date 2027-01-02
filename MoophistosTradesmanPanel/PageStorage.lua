-- "Find", a view of Moo's Piggy Bank: everything that you have, on all of your characters, in all banks, in the mail and up for sale, in one list. And the one window that the three buttons of the view "Banks" share:
-- it shows what would move, from where to where and why, before anything does.

local _, TP = ...

local UI = TP.UI
local max, min = math.max, math.min
local format, lower = string.format, string.lower

local ROWS, HIGH, UP = 12, 20, 26

local view = {}
local place, who, text = "all", nil, ""  -- what the list shows: a kind of place, a character, and what's in the search
local order, down = "name", false

local list, listFrom = {}, nil

local function Shown()
  local from = format("%d/%s/%s/%s/%s/%s", TP.turn, place, who or "", text, order, tostring(down))

  if listFrom == from then
    return list
  end

  list, listFrom = TP.Stored(place ~= "all" and place or nil, who, text), from

  for _, one in ipairs(list) do
    local price = TP.Fair(one.key)

    one.worth = price and price * one.count or nil
    one.small = lower(one.name)
  end

  table.sort(list, function(a, b)
    local one, two = a[order] or -1, b[order] or -1

    if one ~= two then
      if down then
        return one > two
      end

      return one < two
    elseif a.small ~= b.small then
      return a.small < b.small
    end

    return a.key < b.key
  end)

  return list
end

local function SortBy(name)
  down = order == name and not down or order ~= name and name ~= "small"
  order = name
end

-- "Your bags 3, Piggy Bank 20, Mira: bank 5"
local function Spots(one, long)
  local parts = {}

  for index, spot in ipairs(one.spots) do
    if long or index <= 3 then
      local name = spot.who and (spot.who ~= TP.name or long) and spot.place ~= "guild" and spot.who .. ": " or ""

      parts[#parts + 1] = format("%s%s %s%s", name, TP.PlaceName(spot.place, spot.who), TP.Number(spot.count), long and spot.seen and format("  %s(seen %s)|r", UI.GREY, TP.Ago(spot.seen)) or "")
    end
  end

  if not long and #one.spots > 3 then
    parts[#parts + 1] = format("+%d more", #one.spots - 3)
  end

  return table.concat(parts, long and "\n" or ", ")
end

-- the characters, one after the other, with each click
local function NextKeeper(back)
  local names, at = TP.Keepers(), 0

  for index, name in ipairs(names) do
    if name == who then
      at = index
    end
  end

  at = (at + (back and -1 or 1)) % (#names + 1)
  who = names[at]
end

-- out of the banks and into the bags
local function Get()
  local one = view.chosen
  local id = TP.Id(one.key)
  local _, stored = TP.Have(id)
  local count = min(stored, tonumber(view.count:GetText()) or 1)
  -- what you take out by hand doesn't go back in at the next bank
  TP.BulkStays(id, true)

  local ok, why = TP.Fetch({ [id] = count }, function(fine, problem, got)
    TP.Tell(fine and format("Got %d %s out of your banks.", got or 0, one.name) or problem, not fine)
  end)

  if not ok then
    TP.Tell(why, true)
  end
end

-- What would move

-- The three buttons: { title, about = below the title of the window, seen = the mark of a character who wants it without the list, rows() = what would go and how many things that is, run() }. A row:
-- { key, id, name, quality, count, from, to, words = why, stays = the tick is off, mine = it lies in your bags, so it can have a tick }
TP.MOVES = {
  put = { title = "Put my things away", about = "From your bags to the bank that has most of the same already.", seen = "matchseen", rows = function() return TP.Matches() end,
    run = function() return TP.StoreMatches() end },
  share = { title = "Share with my characters", about = "From your bags into the Piggy Bank, where all of your characters can take it out.", seen = "shareseen", rows = function() return TP.Bulk() end,
    run = function()
      return TP.StoreBulk(function(fine, problem, put)
        TP.Tell((put or 0) > 0 and format("%s in the Piggy Bank.%s", TP.Plural(put, "thing"), fine and "" or " " .. (problem or "")) or problem or "", not fine)
      end)
    end },
  tidy = { title = "Tidy up", about = "Half-full stacks together, ore into an ore bag and so on, and one kind next to each other.", seen = "tidyseen", rows = function() return TP.SortRows() end,
    run = function() return TP.SortAll(TP.SortTold) end },
}

-- what tidying up would do takes a look at everything, so it's only worked out once in a while
local tidy, tidyAt, tidyTurn

local function TidyRows()
  if not tidy or tidyTurn ~= TP.turn or GetTime() - tidyAt > 1 then
    tidy, tidyAt, tidyTurn = { TP.SortRows() }, GetTime(), TP.turn
  end

  return unpack(tidy, 1, 4)
end

-- which one of them is at work, how far it is, and in words
local function Busy()
  local part, words = TP.SortState()
  local storing = TP.Storing()

  if part then
    return "tidy", part, words
  elseif storing then
    return storing.kind or "other", storing.all > 0 and storing.put / storing.all or 0, format("%s of %s", TP.Number(storing.put), TP.Number(storing.all))
  end
end

-- What a button would do right now, for the line below it: { busy = this one is at work, can, words }
function TP.MoveNow(kind)
  local busy, _, how = Busy()

  if busy == kind then
    return { busy = true, words = kind == "tidy" and how or "On its way, " .. how .. "." }
  elseif not TP.AtBank() then
    return { words = "Open a bank first." }
  elseif busy then
    return { words = "One moment, something is on its way." }
  elseif kind == "put" then
    local _, count = TP.Matches()

    return { can = count > 0, words = count > 1 and format("%s things, from your bags into the banks.", TP.Number(count)) or count > 0 and "1 thing, from your bags into a bank." or "Nothing to put away." }
  elseif kind == "share" then
    local kinds = 0

    for _, one in ipairs((TP.Bulk())) do
      kinds = kinds + (one.stays and 0 or 1)
    end

    if TP.realm.warband.open == false then
      return { words = "The Piggy Bank isn't unlocked yet." }
    end

    return { can = kinds > 0, words = kinds > 1 and format("%d kinds, from your bags into the Piggy Bank.", kinds) or kinds > 0 and "1 kind, from your bags into the Piggy Bank." or "Nothing that the others need." }
  end

  local _, count, orders = TidyRows()

  return { can = count + orders > 0, words = count + orders > 0 and "Inside your banks: stacks together, in order." or "All tidy." }
end

local function Route(one)
  local from, to = one.from or "bags", one.to or "warband"

  return from == to and format("Inside %s", from == "warband" and "the Piggy Bank" or from == "extended" and "your Extra bank" or from == "bank" and "your bank" or "your bags") or format("%s > %s", TP.PlaceName(from), TP.PlaceName(to))
end

-- for the tooltip of a button: what goes where, before anybody presses it
function TP.MoveTip(kind)
  local move, lines, more = TP.MOVES[kind], {}, 0

  if TP.AtBank() and not Busy() then
    for _, one in ipairs((kind == "tidy" and TidyRows or move.rows)()) do
      if one.stays then
        more = more + 0
      elseif #lines < 10 then
        lines[#lines + 1] = format("%s x%s: %s", TP.Colored(one.name, one.quality), TP.Number(one.count), Route(one))
      else
        more = more + 1
      end
    end
  end

  if more > 0 then
    lines[#lines + 1] = format("and %d more", more)
  end

  return move.about .. (lines[1] and "\n\n" .. table.concat(lines, "\n") or "") .. "\n\n" .. (TP.me[move.seen] and "A click does it right away. A right-click shows the list first." or "A click shows the whole list first. Nothing moves before that.")
end

-- does it, or stops it, or says why not
local function Run(kind)
  if Busy() == kind then
    TP.StopSort()
    TP.StopStoring()
    return
  end

  local ok, why = TP.MOVES[kind].run()

  if not ok then
    TP.Tell(why, true)
  end
end

local LINES, LINE = 12, 20
local WIDE, TALL = 600, 424
local card = {}                         -- the window, and which of the three it's about
local follow = false                    -- it looks again and again while something is on its way

local OPTIONS = {
  { "share", "bulktomes", "Tomes", 16, 84, "Tomes that this character knows already or can't learn, as long as another one of yours could still learn them." },
  { "share", "bulkown", "Ebonhold's own items", 116, 120, "Tormented Cloth, Tormented Leather and everything else that only exists on Ebonhold. Not what's bound to this character." },
  { "share", "bulkgoods", "Materials", 262, 80, "Cloth, leather, ore, herbs, meat, essences and the like, and whatever a profession contract on the call board has ever asked for." },
  { "tidy", "sorthome", "Into their own bags", 16, 116, "Ore into a mining bag, herbs into a herb bag, and so on. It doesn't matter in which bank that bag is: what's in the wrong one goes through your bags into the right one." },
  { "tidy", "sortfull", "Fill up stacks", 158, 86, "Half-full stacks go together, also when they lie in different banks. They end up in the bag made for them, or else in the Piggy Bank." },
  { "tidy", "sortkind", "Kind next to kind", 270, 104, "Inside of each bank: cloth with cloth, gems with gems, the best ones first." },
  { "tidy", "sortmine", "My own bags, too", 400, 110, "Materials go from there into a bag made for them, and your bags get sorted. What your quests or your queue want stays with you." },
}

local Look

local function BuildList()
  local window = UI.Popup("TradesmanPanelMoves", WIDE, TALL, "This would move", nil, true)

  card.window, card.ticks = window, {}
  card.about = MooSkin.Ink(UI.Label(window, "GameFontHighlightSmall", 20, -38, WIDE - 40), "soft")

  for _, one in ipairs(OPTIONS) do
    local tick = UI.Tick(window, one[4], -58, one[5], one[3], function(on)
      TP.opt[one[2]] = on and true or false
      tidy = nil
      TP.Turn()
      Look(0.1)
    end)

    tick.kind, card.ticks[one[2]] = one[1], tick
    UI.Tip(tick, one[3], one[6])
  end

  card.mostText = UI.Label(window, "GameFontHighlightSmall", 400, -63, 96, "RIGHT")
  card.mostText:SetText("At most of each")
  card.most = UI.Count(window, 508, -58, 72, 6, function(text)
    TP.opt.bulkmost = max(0, math.floor(tonumber(text) or 0))
    TP.Turn()
    Look(0.1)
  end)
  card.most.hint:SetText("no limit")
  UI.Tip(card.most, "At most of each", "As soon as so many of a material lie in the Piggy Bank, the rest of it stays in your bags. Whole stacks go in, so it can be a few more. Empty: no limit.")

  local box = UI.Box(window, 16, -84, WIDE - 32, LINES * LINE + 26)

  card.box = box

  for _, head in ipairs({ { "What", 48, 180 }, { "How many", 226, 54, "RIGHT" }, { "From where to where", 296, 130 }, { "Why", 432, 110 } }) do
    UI.Head(box, head[2], -7, head[3], head[4]):SetText(head[1])
  end

  -- with a tick it goes, without one it stays in your bags for good
  card.rows = UI.List(box, 1, -23, WIDE - 34, LINES, LINE, { { 48, 180 }, { 226, 54, "RIGHT" }, { 296, 132 }, { 432, 118 } }, function(row, one)
    if not row.tick then
      UI.Mark(row, 4, -(LINE - 16) / 2)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("LEFT", 26, 0)
    end

    local off = one.stays and UI.GREY or ""

    UI.Show(row.square, one.mine)
    UI.Show(row.hole, one.mine)
    UI.Show(row.tick, one.mine and not one.stays)
    row.icon:SetTexture(TP.Icon(one.key))
    row.icon:SetAlpha(one.stays and 0.45 or 1)
    row.text[1]:SetText(one.stays and UI.GREY .. one.name .. "|r" or TP.Colored(one.name, one.quality))
    row.text[2]:SetText(off .. TP.Number(one.count))
    row.text[3]:SetText(off .. (one.stays and "Stays in your bags" or Route(one)))
    row.text[4]:SetText(UI.GREY .. (one.stays and "" or one.words) .. "|r")
  end, function(one)
    if one.mine and not Busy() then
      TP.BulkStays(one.id, not one.stays)
      Look(0.1)
    end
  end)
  card.none = MooSkin.Ink(UI.Label(box, "GameFontHighlight", 90, -90, WIDE - 212, "CENTER"), "soft")
  card.meter = UI.Meter(window, 20, -360, WIDE - 40)
  card.words = MooSkin.Ink(UI.Label(window, "GameFontHighlightSmall", 20, -364, WIDE - 40), "soft")
  card.direct = UI.Tick(window, 16, -391, 250, "Do it without this list next time", function(on) TP.me[TP.MOVES[card.kind].seen] = on or nil end)
  UI.Tip(card.direct, "Do it without this list next time", "Then a click on the button does it right away. A right-click on it still shows this card.")
  card.go = UI.Big(UI.Push(window, "", WIDE - 220, -384, 204, function()
    Run(card.kind)
    Look(0.1)
  end))
end

local function RefreshList()
  local kind = card.kind
  local move, busy, part, how = TP.MOVES[kind], Busy()
  local open = TP.AtBank()
  local can = open or TP.Owns("bank")
  local locked = kind == "share" and TP.realm.warband.open == false

  card.about:SetText(format("%s: %s", move.title, (move.about:gsub("^%u", string.lower))))

  for option, tick in pairs(card.ticks) do
    UI.Show(tick, tick.kind == kind)
    tick:SetChecked(TP.opt[option])
    UI.Enable(tick, not busy)
  end

  UI.Show(card.most, kind == "share" and TP.opt.bulkgoods)
  UI.Show(card.mostText, kind == "share" and TP.opt.bulkgoods)

  if not card.most:HasFocus() then
    card.most:SetText(TP.opt.bulkmost > 0 and TP.opt.bulkmost or "")
  end

  card.direct:SetChecked(TP.me[move.seen])
  UI.Show(card.meter, busy)
  UI.Show(card.words, not busy)
  UI.Look(card.go, busy == kind and "quiet" or "main")

  -- while it works one still sees what goes where
  if busy then
    card.meter:Set(part, how, busy == "tidy" and "" or "On its way")
    card.go:SetText(busy == kind and "Stop" or "One moment...")
    UI.Enable(card.go, busy == kind)
    return
  end

  local rows, count, third, special

  if kind == "tidy" and not open then
    rows, count, third = {}, 0, 0
  elseif kind == "tidy" then
    rows, count, third, special = TidyRows()
  else
    rows, count, third = move.rows()
  end

  for _, one in ipairs(rows) do
    one.mine = kind ~= "tidy" or one.mine
    one.tip = one.mine and (one.stays and "It stays in your bags. A click ticks it again." or "A click takes the tick off, then it stays in your bags for good.") or nil
  end

  card.rows:Set(rows)

  local none = ""

  if rows[1] then
    none = ""
  elseif kind == "put" then
    none = "Nothing in your bags has more of it in a bank."
  elseif kind == "tidy" then
    none = not open and "Open a bank, then I see what's in the wrong place." or third > 0 and "Nothing changes its bank. Some stacks only move next to the others of their kind." or not special and TP.opt.sorthome
      and "All tidy. None of your banks has a bag for ore, herbs, gems or the like. Put one into any of them, and what belongs in there goes in by itself when you tidy up." or "All tidy."
  else
    none = TP.BulkBlind() and "" or third and "There's enough of these materials in the Piggy Bank. The number at the top says how many that is." or "Nothing in your bags fits. What's soulbound stays, too."
  end

  card.none:SetText(none)
  -- the game doesn't list the quests below a headline that's folded up, so nobody knows what your contracts still want
  card.words:SetText(TP.BulkBlind() and kind ~= "tidy" and UI.ORANGE .. "Materials stay here for now: a headline in your quest log is folded up, so I can't see what your contracts still want.|r"
    or locked and UI.ORANGE .. "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank.|r" or not can and "Go to any bank for this." or kind == "tidy" and (third > 0 and format("%s %s next to the others of their kind. ",
      TP.Plural(third, "stack"), third == 1 and "moves" or "move") or "") .. "What changes the bank goes through your bags, so leave a few places free there." or "What your quests and your queue need isn't on this list, it stays in your bags.")
  card.go:SetText(kind == "tidy" and third > 0 and format("Move %s", TP.Plural(#rows + third, "stack")) or count > 0 and format("Move %s", TP.Plural(count, "thing")) or kind == "put" and "Nothing to put away" or kind == "tidy" and "All tidy" or "Nothing to share")
  UI.Enable(card.go, can and not locked and (count > 0 or kind == "tidy" and third > 0))
end

local function Follow()
  follow = false

  if card.window and card.window:IsShown() then
    TP.Safe(RefreshList)

    if Busy() then
      follow = true
      TP.After(0.3, Follow)
    end
  end
end

-- looks again in a moment, and as long as something is on its way
function Look(soon)
  if not follow and card.window and card.window:IsShown() then
    follow = true
    TP.After(soon or 0.3, Follow)
  end
end

-- kind: "put", "share" or "tidy"
function TP.ShowMoves(kind)
  if not card.window then
    BuildList()
  end

  card.kind = kind
  tidy = nil
  card.window:Show()
  card.window:Raise()
  RefreshList()
  Look()
end

-- A click on one of the three buttons. The list comes first, unless you've said that you don't need it. ask: it comes in any case.
function TP.Move(kind, ask)
  if Busy() == kind or TP.me[TP.MOVES[kind].seen] and not ask then
    Run(kind)
  else
    TP.ShowMoves(kind)
  end
end

for _, event in ipairs({ "BAG_UPDATE", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }) do
  TP.On(event, function() Look(0.5) end)
end

-- Find

local function Build(page)
  local options = { { "all", "All", 52 } }

  for _, one in ipairs(TP.STORES) do
    options[#options + 1] = { one[1], one[2], 85 }
  end

  view.page = page
  view.kinds = UI.Choice(page, 0, 0, options, function() return place end, function(value) place = value end)

  local box = UI.Box(page, 0, -50, TP.WIDE, ROWS * HIGH + 6)

  view.box, view.heads = box, {}
  view.input = UI.Input(page, 6, -25, 190, 40, "Search everything you have", function(words)
    text = words
    TP.Changed()
  end)
  view.who = UI.Quiet(UI.Push(page, "", 206, -24, 150, function(_, which) NextKeeper(which == "RightButton") end))
  view.who:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(view.who, "Whose things", "A click goes on to the next of your characters. All of them show up here once you've logged in with them.")
  view.guild = UI.Tick(page, 366, -24, 110, "With guild bank", function(on)
    local guild = GetGuildInfo("player")

    if guild then
      TP.CountGuild(guild, on)
    end
  end)
  UI.Tip(view.guild, "Count my guild's bank, too", "For a guild that's only yours. I know what's in a tab as soon as you've looked at it.")

  for _, one in ipairs({ { "small", "Item", 26, 210 }, { "count", "All", 238, 60, "RIGHT" }, { "worth", "Worth", 302, 84, "RIGHT" } }) do
    view.heads[one[1]] = UI.Sorter(box, one[3], -5, one[4], one[2], one[5], function() SortBy(one[1]) end)
  end

  UI.Head(box, 402, -7, 240):SetText("Where")
  view.list = UI.List(box, 1, -23, TP.WIDE - 2, ROWS - 1, HIGH, { { 26, 210 }, { 238, 60, "RIGHT" }, { 302, 84, "RIGHT" }, { 402, 252 } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.key))
    row.text[1]:SetText(TP.Colored(one.name, one.quality))
    row.text[2]:SetText(TP.Number(one.count))
    row.text[3]:SetText(one.worth and TP.Money(one.worth) or UI.GREY .. "-|r")
    row.text[4]:SetText(Spots(one))
  end, function(one, which)
    view.chosen = one

    if which == "RightButton" then
      TP.BuyThis(one.name)
    end
  end)
  view.none = UI.Label(box, "GameFontHighlight", 60, -90, TP.WIDE - 120, "CENTER")
  view.bar = UI.Bar(page, UP)
  view.count = UI.Count(view.bar, TP.WIDE - 224, -14, 44, 5, function() end)
  view.get = UI.Big(UI.Push(view.bar, "Get it", TP.WIDE - 170, -8, 162, Get))
  UI.Tip(view.get, "Get it", "Takes that many out of your bank, your Extra bank or the Piggy Bank and puts them into your bags. At any bank, or from anywhere with the Toolbelt's one.")
end

local function Refresh()
  local rows, chosen, sum = Shown(), nil, 0
  local guild = GetGuildInfo("player")

  for _, one in ipairs(rows) do
    sum = sum + (one.worth or 0)
    one.tipTitle, one.tip = one.name, Spots(one, true) .. "\n\nRight-click: show it at the auction house."

    if view.chosen and one.key == view.chosen.key then
      chosen = one
    end
  end

  if view.was ~= (chosen or rows[1] or {}).key then
    view.was = (chosen or rows[1] or {}).key
    view.fresh = true
  end

  view.chosen = chosen or rows[1]
  view.list.selected = view.chosen
  view.list:Set(rows)
  view.kinds:Refresh()

  for name, head in pairs(view.heads) do
    head:Paint(order == name)
  end

  view.who:SetText(who or "All characters")
  UI.Show(view.guild, guild)
  view.guild:SetChecked(guild and TP.CountsGuild(guild))
  view.none:SetText(rows[1] and "" or text ~= "" and "Nothing found. Try other words." or place == "bank" and "Open your bank once, then I know what's in it." or (place == "extended"
    or place == "warband") and "Open any bank once, then I know what's in it." or place == "mail" and "Open your mailbox once, then I know what's in it." or place == "auctions"
    and "Nothing that I know of. Open the auction house, then I see your auctions." or place == "guild" and "Tick \"With guild bank\", and look at its tabs once." or "Nothing here.")

  local one = view.chosen
  local stored = one and select(2, TP.Have(TP.Id(one.key))) or 0
  local can = stored > 0 and (TP.AtBank() or TP.Owns("bank"))

  if view.fresh then
    view.fresh = nil
    view.count:SetText(tostring(max(1, stored)))
  end

  view.bar:Write(one and one.name or "", one and (stored > 0 and format("%s in your banks%s", TP.Number(stored), can and "" or ". Go to any bank to get it.") or "Not in one of this character's banks.")
    or format("Everything here is worth about %s.", TP.Coins(sum)), "", one and TP.Icon(one.key) or nil)
  UI.Show(view.count, stored > 0)
  UI.Enable(view.get, can and not TP.Fetching())
end

TP.PiggyView({ name = "find", title = "Find", wide = 60, place = 3, build = Build, refresh = Refresh, hide = function() view.input:ClearFocus() end, parts = function()
  return { list = view.box, search = view.input, kinds = { view.page, 0, 2, TP.WIDE, 24 }, get = view.get, who = view.who }
end })
