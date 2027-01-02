-- The page "Auto-sell list": what's never worth keeping, and whether it's sold, disenchanted or deleted (Moo Delete, see Trash.lua). The lists on it have the same rows: what you've put on it, what the bosses of the Violet Hold drop, and
-- what's in your bags right now. What happens to all of that is in AutoList.lua. And the small window with the button for the next thing to disenchant, because the game wants a click for each one.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, lower, match = string.format, string.lower, string.match

local HIGH, ROWS = 21, 12
local REST = 600                        -- seconds without the small window after a click on its cross
local OFF = "|cff9a948c"

local view = {}
local tab = "violet"                    -- "mine", "bags", "trash", or the name of a list in Loot.lua
local typed = ""

-- a thing for the list
local function Row(id, from, count)
  local one = TP.LootOf(id)
  local name, link, quality, level, _, _, _, _, place, _, value = GetItemInfo(id)

  if not name then
    TP.AskFor(id)
  end

  quality, level, value = quality or one and one[3] or 1, level or one and one[4] or 0, value or one and one[5] or 0

  local dusts = name and TP.Dusts(quality, place) or not name and one ~= nil and quality >= 3 or false

  return { id = id, name = name or one and one[2] or format("Item %d", id), link = link, quality = quality, level = level, value = value, texture = TP.Icon(id), from = from or one and one[6] or "",
    count = count or 0, dusts = dusts, dust = dusts and TP.DustWorth(quality, level) or nil, what = TP.Auto(id), note = "Click: a vendor gets it. Right-click: it gets disenchanted. Again: you leave it." }
end

-- opens the page with Moo Delete
function TP.ShowTrash()
  tab = "trash"
end

-- what's in the bags of it, and why some of that stays there: number -> { how many, how many of them stay, why }
local function Inside()
  local all = {}
  local sell, dust, stays = TP.AutoFind()

  if tab == "trash" then
    sell, stays = TP.TrashFind()
    dust = {}
  end

  for _, list in ipairs({ sell, dust, stays }) do
    for _, one in ipairs(list) do
      local now = all[one.base] or { 0, 0 }

      now[1], now[2], now[3] = now[1] + one.count, now[2] + (one.why and one.count or 0), one.why or now[3]
      all[one.base] = now
    end
  end

  return all
end

-- the lines of the list that shows
local function Rows()
  local list, inside = {}, Inside()

  local function Put(id, from, count)
    local now = inside[id]
    local row = Row(id, from, count or now and now[1])

    if now and now[3] then
      row.from = format("%s: %s", now[2] == now[1] and "stays" or format("%d stays", now[2]), TP.STAYS[now[3]])
      row.held, row.stays = true, tab ~= "trash"
    elseif tab ~= "trash" and TP.IsOverruled(id) then
      row.from, row.over = "goes anyway", true
    end

    list[#list + 1] = row
    row.place = #list
  end

  if tab == "mine" then
    for _, id in ipairs(TP.AutoIds()) do
      if TP.Auto(id) ~= "trash" then
        Put(id)
      end
    end
  elseif tab == "trash" then
    local seen = {}

    local function Trash(id, name, quality, from)
      if not seen[id] then
        seen[id] = true
        Put(id, from, GetItemCount(id) or 0)

        local row = list[#list]

        row.note = row.what == "trash" and "Click: it stays again." or "Click: it gets deleted from now on, as soon as you've looted one."

        if not row.link then
          row.name, row.quality = name or row.name, quality or row.quality
        end
      end
    end

    for _, one in ipairs(TP.TRASH) do
      Trash(one[1], one[2], one[3], one[4])
    end

    for _, id in ipairs(TP.TrashIds()) do
      Trash(id, nil, nil, "")
    end

    -- and what lies in the bags that nobody pays for
    TP.EachItem(function(bag, slot, link)
      local id = TP.AutoBase(TP.Id(TP.Key(link)))
      local _, _, quality, _, _, _, _, _, _, _, value = GetItemInfo(link)

      if quality and (value or 0) == 0 and not TP.Look(bag, slot).quest and not TP.Tome(id) and not TP.NoTrash(id, link) then
        Trash(id, nil, nil, "in your bags")
      end
    end)
  elseif tab == "bags" then
    local seen = {}

    TP.EachItem(function(bag, slot, link, count)
      local id = TP.AutoBase(TP.Id(TP.Key(link)))
      local _, _, quality, _, _, _, _, _, place, _, value = GetItemInfo(link)
      local look = TP.Look(bag, slot)

      if quality and quality > 0 and not look.quest and not TP.GoodFor(link) and not TP.Tome(id) and ((value or 0) > 0 or TP.Dusts(quality, place)) then
        if not seen[id] then
          seen[id] = { count = 0, bound = look.bound }
          seen[#seen + 1] = id
        end

        seen[id].count = seen[id].count + count
      end
    end)

    for _, id in ipairs(seen) do
      Put(id, seen[id].bound and "soulbound" or "", seen[id].count)
    end
  else
    for _, one in ipairs(TP.LOOT) do
      for _, line in ipairs(one[1] == tab and one[3] or {}) do
        Put(line[1])
      end
    end
  end

  if tab ~= "violet" then
    table.sort(list, function(a, b)
      if tab == "trash" and (a.what == "trash") ~= (b.what == "trash") then
        return a.what == "trash"
      elseif tab == "trash" and (a.count > 0) ~= (b.count > 0) then
        return a.count > 0
      elseif tab == "trash" then
        return a.place < b.place
      elseif a.quality ~= b.quality then
        return a.quality > b.quality
      elseif a.name ~= b.name then
        return a.name < b.name
      end

      return a.id < b.id
    end)
  end

  return list
end

-- what brings more: "sell", "dust", or nil when nobody can say
local function Better(row)
  if row.dusts and row.dust and TP.CanDust() then
    return row.dust > row.value and "dust" or "sell"
  end

  return row.value > 0 and "sell" or nil
end

local function Pick(row, what)
  if tab == "trash" then
    local why = TP.NoTrash(row.id, row.link)

    if row.what == "trash" then
      return TP.SetAuto(row.id, nil)
    elseif why then
      return TP.Tell(format("%s stays, because %s.", row.name, why), true)
    end

    return TP.AskTrash({ row.id }, row.name, nil, true)
  elseif what == "dust" and not row.dusts then
    return TP.Tell(format("%s can't be disenchanted.", row.name), true)
  elseif what == "sell" and row.value <= 0 then
    return TP.Tell(format("No vendor pays for %s.", row.name), true)
  end

  TP.SetAuto(row.id, TP.Auto(row.id) ~= what and what or nil)
end

-- the buttons for all lines at once. what: "sell", "dust", "better" or nil for taking them off
local function All(what)
  local count = 0

  for _, row in ipairs(view.items or {}) do
    local now = what

    if what == "better" then
      now = Better(row)
    elseif what == "sell" and row.value <= 0 or what == "dust" and not row.dusts then
      now = row.what
    end

    if now ~= row.what then
      TP.SetAuto(row.id, now)
      count = count + 1
    end
  end

  TP.Tell(count == 0 and "Nothing to change." or format("%s changed.", TP.Plural(count, "line")))
end

-- something that you've typed, or an item that you've clicked with Shift or dropped here
local function Add(text)
  local id = tonumber(match(text or "", "item:(%d+)"))
  local words = lower(strtrim(match(text or "", "%[(.-)%]") or text or ""))

  if not id and words ~= "" then
    TP.EachItem(function(_, _, link)
      local name = lower(match(link, "%[(.-)%]") or "")

      id = id or name == words and TP.Id(TP.Key(link)) or nil
    end)

    for _, list in ipairs(TP.LOOT) do
      for _, one in ipairs(list[3]) do
        id = id or lower(one[2]) == words and one[1] or nil
      end
    end

    id = id or tonumber(match(select(2, GetItemInfo(words)) or "", "item:(%d+)"))
  end

  if not id then
    if words ~= "" then
      TP.Tell(format("I don't know \"%s\". Click it with Shift, or find it under My bags.", strtrim(text)), true)
    end

    return
  end

  local row = Row(TP.AutoBase(id))

  if tab == "trash" then
    local why = TP.NoTrash(row.id, row.link)

    typed = ""
    view.input:SetText("")

    if why then
      return TP.Tell(format("%s stays, because %s.", row.name, why), true)
    elseif row.what == "trash" then
      return TP.Tell(format("%s is on the list already.", row.name))
    end

    return TP.AskTrash({ row.id }, row.name)
  elseif TP.GoodFor(select(2, GetItemInfo(id)) or "") then
    return TP.Tell(format("%s is from Ebonhold's shop, so it's never sold by itself.", row.name), true)
  elseif row.value <= 0 and not row.dusts then
    return TP.Tell(format("No vendor pays for %s, and it can't be disenchanted.", row.name), true)
  end

  TP.SetAuto(row.id, row.what or row.value > 0 and "sell" or "dust")
  tab, typed = "mine", ""
  view.input:SetText("")
  TP.Tell(format("%s is on the list: %s.", row.name, TP.Auto(row.id) == "sell" and "a vendor gets it" or "it gets disenchanted"))
end

-- "Sell anyway": what speaks for keeping it doesn't count any more for this one thing. It says all of that first, because what's sold from anywhere can't be bought back.
local function Anyway(row)
  local why, count, value, house = TP.AutoReasons(row.id)
  local sells = TP.Auto(row.id) ~= "dust" or not TP.CanDust()
  local words, own = {}, false

  for index, one in ipairs(why) do
    words[index] = TP.STAYS[one]
    own = own or one == "kept" or one == "protected" or one == "set"
  end

  if not why[1] then
    return TP.Tell("That has just changed. Have a look at the line again.", true)
  end

  UI.Ask({ false, format(sells and "Sell %s anyway?" or "Disenchant %s anyway?", row.name) }, format("Why it stays now: %s.%s\n\nYou have %d. A vendor pays %s%s.\n\nFrom now on it goes like everything else on the list, also what "
    .. "you get later. \"Let it stay\" on its line takes that back.", table.concat(words, ", "), own and " You've marked it to be kept yourself, so have a second look." or "", count, value > 0 and TP.Money(value) or "nothing",
    house and format(", and at the auction house they'd bring about %s", TP.Coins(house)) or ""), sells and "Sell it anyway" or "Disenchant it anyway", function()
    TP.Overrule(row.id, true)
    TP.Changed()
  end, "Let it stay")
end

local function Box(row, x, what)
  local box = CreateFrame("Button", nil, row)

  box:SetPoint("TOPLEFT", x, 0)
  box:SetWidth(24)
  box:SetHeight(HIGH)
  UI.Mark(box, 4, -3)
  box:SetScript("OnClick", function()
    Pick(row.item, what)
    TP.Changed()
  end)

  return box
end

local function Build(page)
  view.tabs = UI.Choice(page, 0, 0, { { "mine", "My list", 82 }, { "violet", "The Violet Hold", 108 }, { "bags", "My bags", 70 }, { "trash", "Moo Delete", 84 } }, function() return tab end, function(value)
    tab = value
    TP.Changed()
  end, true)
  view.input = UI.Input(page, 376, 0, 294, 60, "Add something: its name, or click it with Shift", function(text) typed = text end, Add)

  local box = UI.Box(page, 0, -28, TP.WIDE, 22 + ROWS * HIGH + 2)

  view.box = box

  view.heads = {}

  for index, one in ipairs({ { "Item", 26, 190 }, { "From", 222, 150 }, { "A vendor pays", 366, 84, "RIGHT" }, { "Its dust brings", 456, 84, "RIGHT" }, { "Sell", 552, 40 }, { "Disenchant", 594, 70 } }) do
    view.heads[index] = UI.Head(box, one[2], -6, one[3], one[4])
    view.heads[index]:SetText(one[1])
  end

  view.list = UI.List(box, 1, -22, TP.WIDE - 2, ROWS, HIGH, { { 25, 192 }, { 221, 144 }, { 365, 84, "RIGHT" }, { 455, 84, "RIGHT" } }, function(row, item)
    if not row.sell then
      row.sell, row.dust = Box(row, 552, "sell"), Box(row, 612, "dust")
      row.over = UI.Quiet(UI.Push(row, "", 457, -1, 82, function()
        if row.item.over then
          TP.Overrule(row.item.id, false)
          TP.Changed()
        else
          Anyway(row.item)
        end
      end))
      row.over:SetHeight(16)
      UI.Tip(row.over, function() return row.item.over and "Let it stay" or "It goes anyway" end, function()
        return row.item.over and "What speaks for keeping it counts again." or "It's on the list, but something speaks for keeping it. This overrules that, for this one thing only, after a question."
      end)
    end

    local better, trash = Better(item), tab == "trash"

    row.icon:SetTexture(item.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.text[1]:SetText(TP.Colored(item.name, item.quality) .. (item.count > 0 and format("  %sx%d|r", OFF, item.count) or ""))
    row.text[2]:SetText((item.held or item.over) and item.from or OFF .. item.from .. "|r")
    row.text[3]:SetText(trash and "" or item.value > 0 and (better == "dust" and OFF .. TP.Coins(item.value) .. "|r" or TP.Money(item.value)) or OFF .. "nothing|r")
    UI.Show(row.over, item.stays or item.over)
    row.over:SetText(item.over and "Let it stay" or item.what == "dust" and "Dust anyway" or "Sell anyway")
    row.text[4]:SetText((trash or item.stays or item.over) and "" or item.dust and (better == "sell" and OFF .. TP.Coins(item.dust) .. "|r" or TP.Money(item.dust)) or item.dusts and OFF .. "no price yet|r" or "")
    UI.Show(row.sell.tick, item.what == "sell")
    UI.Show(row.dust.tick, item.what == (trash and "trash" or "dust"))
    UI.Show(row.sell, item.value > 0 and not trash)
    UI.Show(row.dust, item.dusts or trash)
  end, function(item, which) Pick(item, which == "RightButton" and "dust" or "sell") end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 100, -110, TP.WIDE - 200, "CENTER")

  -- something from the bags can be dropped on it
  local function Drop()
    local kind, _, link = GetCursorInfo()

    if kind == "item" then
      ClearCursor()
      Add(link)
      TP.Changed()
    end
  end

  box:EnableMouse(true)
  box:SetScript("OnReceiveDrag", Drop)
  box:SetScript("OnMouseUp", Drop)

  view.on = UI.Tick(page, 0, -306, 108, "Sell without asking", function(on) TP.opt.autosell = on end)
  UI.Tip(view.on, "Sell without asking", "What's on the list goes without a click: with the Toolbelt's vendor from anywhere, a moment after each fight, and without it at the next vendor. Never while your mail, a bank, a trade "
    .. "or the auction house is open. The chat says what has been sold.")
  view.affix = UI.Tick(page, 148, -306, 84, "Keep V affixes", function(on)
    TP.opt.autoaffix = on
    TP.Turn()
  end)
  UI.Tip(view.affix, "Keep V affixes", "A thing with an affix of rank V stays, also when it's on the list. The affix can be worth a lot more than the thing.")
  view.better = UI.Tick(page, 268, -306, 150, "Keep what's better than mine", function(on)
    TP.opt.autobetter = on
    TP.Turn()
  end)
  UI.Tip(view.better, "Keep what's better than mine", "Gear that this character can wear, with a higher item level than what's worn there, stays, also when it's on the list. The copies from a higher Torment often are.")
  view.dear = UI.Tick(page, 458, -306, 150, "Keep what's worth an auction", function(on)
    TP.opt.autodear = on
    TP.Turn()
  end)
  UI.Tip(view.dear, "Keep what's worth an auction", "A thing that brings a lot more at the auction house than a vendor pays or its dust is worth stays, also when it's on the list. That's 20g more and three times as much, or 50g more. "
    .. "What's soulbound can't be sold there, so that goes.")
  -- the same places when it's about Moo Delete
  view.trash = UI.Tick(page, 0, -306, 120, "Delete without asking", function(on)
    TP.opt.autotrash = on
    TP.TrashSoon()
  end)
  UI.Tip(view.trash, "Delete without asking", "What's on the list is deleted a moment after you've looted it, during a fight, too. Never while your mail, a bank, a trade or a vendor is open. The chat says what it was.")
  view.stays = UI.Label(page, "GameFontHighlightSmall", 160, -312, TP.WIDE - 164)
  view.stays:SetText("What you take out of your mail or a bank yourself stays, and so does what a quest of yours wants.")

  view.all = UI.Label(page, "GameFontNormalSmall", 2, -343, 60)
  view.all:SetText("All of these:")
  view.allsell = UI.Quiet(UI.Push(page, "Sell", 76, -337, 50, function() All("sell") end))
  view.alldust = UI.Quiet(UI.Push(page, "Disenchant", 130, -337, 80, function() All("dust") end))
  view.allbest = UI.Quiet(UI.Push(page, "What brings more", 214, -337, 116, function() All("better") end))
  UI.Tip(view.allbest, "What brings more", "For each line the better one of the two: what a vendor pays, or what the materials bring at the auction house after its fee. As long as I don't know their price it's the vendor.")
  view.allnone = UI.Quiet(UI.Push(page, "Leave all", 334, -337, 66, function() All(nil) end))
  view.dusty = UI.Quiet(UI.Push(page, "All dust, shards and essences", 0, -337, 190, function()
    local ids = {}

    for _, one in ipairs(TP.TRASH) do
      if not one[5] and TP.Auto(one[1]) ~= "trash" and not TP.NoTrash(one[1]) then
        ids[#ids + 1] = one[1]
      end
    end

    if ids[1] then
      TP.AskTrash(ids)
    else
      TP.Tell("All of them are on the list.")
    end
  end))
  UI.Tip(view.dusty, "All dust, shards and essences", "Everything that disenchanting gives, but not the crystals. Those are worth something.")
  view.nothing = UI.Quiet(UI.Push(page, "Take all off", 196, -337, 90, function()
    for _, id in ipairs(TP.TrashIds()) do
      TP.SetAuto(id, nil)
    end

    TP.Tell("Nothing gets deleted any more.")
  end))
  view.gone = UI.Push(page, "", 542, -337, 134, function()
    local ok, why = TP.TrashNow()

    if not ok then
      TP.Tell(why, true)
    end
  end)
  view.now = UI.Push(page, "", 404, -337, 132, function()
    local ok, why = TP.AutoSell(true)

    if not ok then
      TP.Tell(why, true)
    end
  end)
  view.next = UI.Push(page, "", 542, -337, 134, function() end)
  UI.Cover(view.next, TP.DustMacro, TP.DustClicked)

  if ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
      if type(link) == "string" and view.input:HasFocus() then
        Add(link)
        TP.Changed()
      end
    end)
  end
end

local function Refresh()
  local sell, dust = TP.AutoFind()
  local sum, places = 0, 0

  if view.turn ~= TP.turn or view.tab ~= tab or view.again then
    view.turn, view.tab, view.again = TP.turn, tab, nil
    view.items = Rows()
    view.list:Set(view.items)

    -- the game hasn't told all of the names yet
    for _, item in ipairs(view.items) do
      view.again = view.again or not item.link or nil
    end
  else
    view.list:Redraw()
  end

  for _, one in ipairs(sell) do
    sum, places = sum + one.value, places + 1
  end

  local trash, gone = #TP.TrashIds(), 0
  local mine = #TP.AutoIds() - trash

  view.tabs.buttons[1].label:SetText(mine > 0 and format("My list (%d)", mine) or "My list")
  view.tabs.buttons[4].label:SetText(trash > 0 and format("Moo Delete (%d)", trash) or "Moo Delete")
  view.tabs:Refresh()

  -- one click for everything in your bags would be one too easy
  for _, part in ipairs({ view.all, view.allsell, view.alldust, view.allbest, view.allnone }) do
    UI.Show(part, tab ~= "bags" and tab ~= "trash")
  end

  for _, part in ipairs({ view.on, view.affix, view.better, view.dear, view.now, view.next }) do
    UI.Show(part, tab ~= "trash")
  end

  for _, part in ipairs({ view.trash, view.stays, view.dusty, view.nothing, view.gone }) do
    UI.Show(part, tab == "trash")
  end

  for index, words in ipairs(tab == "trash" and { "Item", "From", "", "", "", "Delete" } or { "Item", "From", "A vendor pays", "Its dust brings", "Sell", "Disenchant" }) do
    view.heads[index]:SetText(words)
  end

  if tab == "trash" then
    for _, one in ipairs((TP.TrashFind())) do
      gone = gone + one.count
    end

    view.trash:SetChecked(TP.opt.autotrash)
    view.gone:SetText(gone > 0 and format("Delete %d now", gone) or "Nothing to delete")
    UI.Enable(view.gone, gone > 0)
    UI.Enable(view.nothing, trash > 0)
  end

  view.on:SetChecked(TP.opt.autosell)
  view.affix:SetChecked(TP.opt.autoaffix)
  view.better:SetChecked(TP.opt.autobetter)
  view.dear:SetChecked(TP.opt.autodear)
  UI.Show(view.none, #view.items == 0)
  view.none:SetText(tab == "mine" and "Nothing yet.\n\nPut on it what you never want to keep: click something with Shift while the cursor is in the line above, drop it here, or tick it under The Violet Hold or My bags."
    or "Nothing in your bags that a vendor would take.")
  view.now:SetText(places == 0 and "Nothing to sell" or format("Sell %d now", places))
  UI.Enable(view.now, places > 0 and (TP.AtVendor() or TP.Owns("vendor")) and not TP.Selling())
  view.next:SetText(not TP.CanDust() and "Needs Enchanting" or #dust == 0 and "No dust to make" or format("Disenchant (%d)", #dust))
  UI.Enable(view.next, #dust > 0)
  view.sum = sum
end

TP.Page({
  name = "auto", title = "Auto-sell list",
  about = "What you never want to keep: each thing on the list is sold, disenchanted or deleted by itself. The loot of the Violet Hold is ready for a tick. A copy from a Torment counts like the thing itself.",
  icon = "INV_Enchant_ShardPrismaticLarge", place = 9.5,
  build = Build,
  refresh = Refresh,
  show = function() view.turn = nil end,
  hide = function() view.input:ClearFocus() end,
  parts = function()
    return { list = view.box, tabs = view.tabs.buttons, violet = view.tabs.buttons[2], trash = view.tabs.buttons[4], input = view.input, ticks = { view.on, view.better }, all = { view.allsell, view.allnone }, best = view.allbest,
      buttons = { view.now, view.next }, next = view.next }
  end,
})

-- the second line of the door "Sell" is about other things, so this only shows on the page itself

-- The small window for disenchanting. With Bull Necessities by Moophisto the pointer has a button for that.
local small, quiet

local function Suite()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.Dusts) == "function" and suite.Dusts() or false
end

local function BuildSmall()
  small = MooSkin.Night(CreateFrame("Frame", "TradesmanPanelDust", UIParent))
  small:Hide()
  small:SetWidth(270)
  small:SetHeight(58)
  small:SetFrameStrata("DIALOG")
  small:SetToplevel(true)
  small:SetPoint("CENTER", 0, -150)
  UI.Drag(small, "dust")
  UI.Ground(small)
  small.icon = UI.Icon(small, 8, -8, 20)
  small.name = UI.Label(small, "GameFontHighlightSmall", 34, -12, 226)
  small.name:SetHeight(12)
  small.go = UI.Push(small, "", 8, -32, 138, function() end)
  UI.Cover(small.go, TP.DustMacro, TP.DustClicked)
  small.no = UI.Quiet(UI.Push(small, "Ask later", 150, -32, 60, function()
    quiet = GetTime() + REST
    small:Hide()
    TP.Say("I ask again in ten minutes. The list is on the page Auto-sell list, /mtp auto.")
  end))
  UI.Tip(small.no, "Ask later", "It comes back in ten minutes.")
  small.never = UI.Quiet(UI.Push(small, "Never", 214, -32, 48, function()
    TP.opt.dustask = false
    small:Hide()
    TP.Say("That window won't come any more. What waits to be disenchanted is on the page Auto-sell list, /mtp auto, and the settings switch the window on again.")
    TP.Changed()
  end))
  UI.Tip(small.never, "Never", "This window doesn't come again. What waits is on the page Auto-sell list, and in the settings you can switch it on again.")
end

local function Small()
  local list = {}

  if TP.realm and TP.opt.autosell and TP.opt.dustask and not Suite() and GetTime() >= (quiet or 0) and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") and not TP.Shows("auto") then
    list = select(2, TP.AutoFind())
  end

  if list[1] and not small then
    BuildSmall()
  end

  if list[1] then
    small.icon:SetTexture(list[1].texture)
    small.name:SetText(TP.Colored(list[1].name, list[1].quality))
    small.go:SetText(#list > 1 and format("Disenchant it, %d left", #list) or "Disenchant it")
    UI.Show(small, true)
  elseif small then
    small:Hide()
  end

  TP.After(1.5, Small)
end

TP.On("PLAYER_REGEN_DISABLED", function()
  if small then
    small:Hide()
  end
end)
TP.After(8, Small)
