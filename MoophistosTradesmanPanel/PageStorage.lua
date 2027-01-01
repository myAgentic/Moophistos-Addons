-- Two views of Moo's Piggy Bank: what goes in for your other characters, and everything that you have, on all of your characters, in all banks, in the mail and
-- up for sale, in one list.

local _, TP = ...

local UI = TP.UI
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

-- "Bags 3, Warband bank 20, Mira: Bank 5"
local function Spots(one, long)
  local parts = {}

  for index, spot in ipairs(one.spots) do
    if long or index <= 3 then
      local name = spot.who and (spot.who ~= TP.name or long) and spot.place ~= "guild" and spot.who .. ": " or ""

      parts[#parts + 1] = format("%s%s %s%s", name, TP.PlaceName(spot.place), TP.Number(spot.count), long and spot.seen and format("  %s(seen %s)|r", UI.GREY, TP.Ago(spot.seen)) or "")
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
  local count = math.min(stored, tonumber(view.count:GetText()) or 1)
  -- what you take out by hand doesn't go back in at the next bank
  TP.BulkStays(id, true)

  local ok, why = TP.Fetch({ [id] = count }, function(fine, problem, got)
    TP.Tell(fine and format("Got %d %s out of your banks.", got or 0, one.name) or problem, not fine)
  end)

  if not ok then
    TP.Tell(why, true)
  end
end

-- What goes into the bank

local bulk = {}
local which = "chars"                   -- the list that's shown: "chars", or "there" for what's in a bank already

local function Put()
  if which == "there" then
    local ok, why = TP.StoreMatches()

    -- you've seen the list, so from now on the button in One bag does it right away
    TP.me.matchseen = true

    return ok or TP.Tell(why, true)
  end

  local ok, why = TP.StoreBulk(function(fine, problem, put)
    TP.Tell((put or 0) > 0 and format("%s in Moo's Piggy Bank.%s", TP.Plural(put, "thing"), fine and "" or " " .. (problem or "")) or problem or "", not fine)
  end)

  if not ok then
    TP.Tell(why, true)
  end
end

local function BuildBulk(side)
  bulk.side = side
  bulk.which = UI.Choice(side, 0, 0, { { "chars", "Into Moo's Piggy Bank, for all of your characters", 316, "Tomes that another one still needs, Ebonhold's own items, and materials." },
    { "there", "What's in a bank already", 176, "Everything in your bags of which some lies in your bank, the Extended bank or Moo's Piggy Bank goes to the rest of it." } }, function() return which end, function(value) which = value end)
  bulk.ticks = {}
  UI.Box(side, 0, -24, TP.WIDE, 25, 0.8)
  bulk.ticks.match = UI.Tick(side, 6, -26, 200, "By itself at every bank", function(on)
    TP.opt.match = on
    TP.Turn()
  end)
  UI.Tip(bulk.ticks.match, "By itself at every bank", "Whenever you open a bank, everything that's ticked in this list goes to where there's some of it already.")

  for index, one in ipairs({ { "bulktomes", "Tomes that another one needs", 200, "Tomes that this character knows already or can't learn, as long as another one of yours could still learn them." },
    { "bulkown", "Ebonhold's own items", 150, "Tormented Cloth, Tormented Leather and everything else that only exists on Ebonhold. Not what's bound to this character." },
    { "bulkgoods", "Materials for contracts", 160, "Cloth, leather, ore, herbs, meat, essences and the like, and whatever a profession contract on the call board has ever asked for." },
    { "bulk", "Put things in by itself", 140, "Whenever you open a bank, everything that's ticked in this list goes into Moo's Piggy Bank." } }) do
    local x = ({ 6, 210, 364, 528 })[index]

    bulk.ticks[one[1]] = UI.Tick(side, x, -26, one[3], one[2], function(on)
      TP.opt[one[1]] = on
      TP.Turn()
    end)
    UI.Tip(bulk.ticks[one[1]], one[2], one[4])
  end

  bulk.mostBox = UI.Box(side, TP.WIDE - 172, 1, 172, 22, 0.8)
  bulk.most = UI.Count(side, TP.WIDE - 58, 0, 56, 6, function(text)
    TP.opt.bulkmost = math.max(0, math.floor(tonumber(text) or 0))
    TP.Turn()
    TP.Changed()
  end)
  bulk.mostText = UI.Label(bulk.mostBox, "GameFontHighlightSmall", 4, -6, 102, "RIGHT")
  bulk.mostText:SetText("At most of each")
  UI.Tip(bulk.most, "At most of each", "As soon as so many of a material lie in Moo's Piggy Bank, the rest of it stays in your bags. Whole stacks go in, so it can be a few more. Empty or 0: no limit.")

  local box = UI.Box(side, 0, -50, TP.WIDE, ROWS * HIGH + 6)

  for _, head in ipairs({ { "Item", 48, 200 }, { "How many", 254, 60, "RIGHT" }, { "Why", 334, 200 } }) do
    UI.Label(box, "GameFontNormalSmall", head[2], -7, head[3], head[4]):SetText(head[1])
  end

  -- a tick, like in Clean up: with it, the thing goes there
  bulk.list = UI.List(box, 1, -23, TP.WIDE - 2, ROWS - 1, HIGH, { { 48, 206 }, { 254, 60, "RIGHT" }, { 334, 320 } }, function(row, one)
    if not row.tick then
      UI.Mark(row, 4, -(HIGH - 16) / 2)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("LEFT", 26, 0)
    end

    UI.Show(row.tick, not one.stays)
    row.icon:SetTexture(TP.Icon(one.key))
    row.icon:SetAlpha(one.stays and 0.45 or 1)
    row.text[1]:SetText(one.stays and UI.GREY .. one.name .. "|r" or TP.Colored(one.name, one.quality))
    row.text[2]:SetText((one.stays and UI.GREY or "") .. TP.Number(one.count))
    row.text[3]:SetText((one.stays and UI.GREY or "") .. (one.stays and "Stays with this character" or one.words))
  end, function(one)
    TP.BulkStays(one.id, not one.stays)
  end)
  bulk.none = UI.Label(box, "GameFontHighlight", 60, -90, TP.WIDE - 120, "CENTER")
  bulk.blind = UI.Label(box, "GameFontHighlightSmall", 14, -(ROWS * HIGH - 14), TP.WIDE - 28, "CENTER")
  bulk.bar = UI.Bar(side, UP)
  bulk.go = UI.Big(UI.Push(bulk.bar, "", TP.WIDE - 230, -8, 222, Put))
end

local function RefreshBulk()
  local there = which == "there"
  local list, count, full = (there and TP.Matches or TP.Bulk)()
  local busy = TP.Storing()
  local open = TP.realm.warband.open

  bulk.which:Refresh()

  for name, tick in pairs(bulk.ticks) do
    tick:SetChecked(TP.opt[name])
    UI.Show(tick, (name == "match") == there)
  end

  UI.Show(bulk.most, not there and TP.opt.bulkgoods)
  UI.Show(bulk.mostBox, not there and TP.opt.bulkgoods)

  if not bulk.most:HasFocus() then
    bulk.most:SetText(TP.opt.bulkmost > 0 and TP.opt.bulkmost or "")
  end

  for _, one in ipairs(list) do
    one.tipTitle, one.tip = one.name, (one.stays and "It stays with this character. A click ticks it again." or "A click takes the tick off, then it stays with this character.")
  end

  bulk.list:Set(list)
  bulk.none:SetText(list[1] and "" or there and "Nothing in your bags has more of it in a bank. As much as your quests and your queue want stays here." or TP.BulkBlind() and ""
    or full and "There's enough of these materials in Moo's Piggy Bank. The number at the top says how many that is."
    or "Nothing in your bags fits. As much as your quests and your queue want stays here, and so does everything that's soulbound.")
  -- the game doesn't list the quests below a headline that's folded up, so nobody knows what your contracts still want
  bulk.blind:SetText(TP.BulkBlind() and UI.ORANGE .. "Materials stay here for now: a headline in your quest log is folded up, so I can't see what your contracts still want.|r" or "")
  bulk.bar:Write(busy and "On its way..." or count > 0 and TP.Plural(count, "thing") or "", busy and format("%d of %d", busy.put, busy.all) or not there and open == false and
    "Your Warband bank isn't unlocked yet. Any bank has a tab for it." or count > 0 and (TP.AtBank() and "The bank is open." or TP.Owns("bank") and "Your Toolbelt's bank works from here." or
    "Go to any bank for this.") or "", "", nil)
  bulk.go:SetText(count > 0 and format(there and "Put %s away" or "Put %s there", TP.Number(count)) or there and "Nothing to put away" or "Nothing to put there")
  UI.Enable(bulk.go, count > 0 and not busy and (there or open ~= false) and (TP.AtBank() or TP.Owns("bank")))
end

-- shows that side right away: for the Toolbelt's bank, and for a walkthrough. list: "chars" or "there"
function TP.ShowBulk(on, list)
  which = list or "chars"
  TP.OpenPiggy(on and "fill" or "things")
end

local function Build(page)
  local options = { { "all", "All", 52 } }

  for _, one in ipairs(TP.STORES) do
    options[#options + 1] = { one[1], one[2], 85 }
  end

  view.page = page
  view.kinds = UI.Choice(page, 0, 0, options, function() return place end, function(value) place = value end)

  local box = UI.Box(page, 0, -50, TP.WIDE, ROWS * HIGH + 6)

  view.box, view.heads = box, {}
  view.input = UI.Input(page, 6, -25, 190, 40, "Search in everything you have", function(words)
    text = words
    TP.Changed()
  end)
  view.who = UI.Quiet(UI.Push(page, "", 206, -24, 150, function(_, which) NextKeeper(which == "RightButton") end))
  view.who:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(view.who, "Whose things", "A click goes on to the next of your characters. All of them show up here once you've logged in with them.")
  view.fill = UI.Quiet(UI.Push(page, "", TP.WIDE - 196, -24, 196, function() TP.OpenPiggy("fill") end))
  UI.Tip(view.fill, "Fill Moo's Piggy Bank", "Tomes that another character of yours still needs, Ebonhold's own items, and materials for profession contracts. You see the list before anything goes there.")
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

  UI.Label(box, "GameFontNormalSmall", 402, -7, 240):SetText("Where")
  view.list = UI.List(box, 1, -23, TP.WIDE - 2, ROWS - 1, HIGH, { { 26, 210 }, { 238, 60, "RIGHT" }, { 302, 84, "RIGHT" }, { 402, 252 } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.key))
    row.text[1]:SetText(TP.Colored(one.name, one.quality))
    row.text[2]:SetText(TP.Number(one.count))
    row.text[3]:SetText(one.worth and TP.Money(one.worth) or UI.GREY .. "?|r")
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
  UI.Tip(view.get, "Get it", "Takes that many out of your bank, Extended bank or Moo's Piggy Bank and puts them into your bags. At any bank, or from anywhere with the Toolbelt's one.")
end

local function Refresh()
  local _, going = TP.Bulk()

  view.fill:SetText(going > 0 and format("Fill Moo's Piggy Bank (%s)", TP.Number(going)) or "Fill Moo's Piggy Bank")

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
  view.none:SetText(rows[1] and "" or text ~= "" and "You have nothing with this name." or place == "bank" and "Open your bank once, then I know what's in it." or (place == "extended"
    or place == "warband") and "Open any bank once, then I know what's in it." or place == "mail" and "Open your mailbox once, then I know what's in it." or place == "auctions"
    and "Nothing that I know of. Open the auction house, then I see your auctions." or place == "guild" and "Tick \"With guild bank\", and look at its tabs once." or "Nothing here.")

  local one = view.chosen
  local stored = one and select(2, TP.Have(TP.Id(one.key))) or 0
  local can = stored > 0 and (TP.AtBank() or TP.Owns("bank"))

  if view.fresh then
    view.fresh = nil
    view.count:SetText(tostring(math.max(1, stored)))
  end

  view.bar:Write(one and one.name or "", one and (stored > 0 and format("%s in your banks%s", TP.Number(stored), can and "" or ". Go to any bank to get it.") or "Not in one of this character's banks.")
    or format("Everything here is worth about %s.", TP.Coins(sum)), "", one and TP.Icon(one.key) or nil)
  UI.Show(view.count, stored > 0)
  UI.Enable(view.get, can and not TP.Fetching())
end

TP.PiggyView({ name = "fill", title = "Fill it", wide = 70, build = BuildBulk, refresh = RefreshBulk, parts = function() return { put = bulk.go, bulk = bulk.side } end })

TP.PiggyView({ name = "things", title = "All my things", wide = 100, build = Build, refresh = Refresh, hide = function() view.input:ClearFocus() end, parts = function()
  return { fill = view.fill, list = view.box, search = view.input, kinds = { view.page, 0, 2, TP.WIDE, 24 }, get = view.get, who = view.who }
end })
