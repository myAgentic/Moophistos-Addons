-- The page Buy: search for something, or go through everything that's for sale, sorted by simple kinds. A click on a thing shows its auctions
-- right now. From there it's bought, or its seller gets a whisper. There are two searches. The one for items doesn't care about affixes: all
-- "Bracers of Sizzling Heat" are the same, no matter how their names end. The one for affixes only knows rank V, and doesn't care what it is on.

local _, TP = ...

local UI = TP.UI
local min = math.min
local format = string.format

local FRESH = 900                       -- seconds until a click on a kind scans again by itself
local REST = 2                          -- seconds between two times that a long list is made anew

local LEFT = { "< 30 min", "< 2 h", "< 12 h", "> 12 h" }      -- how long an auction still runs

local buy = { rows = {}, groups = {}, goods = {}, counts = {}, kind = "recent", by = "item", words = "" }
local offer = { way = "cod" }

TP.WHISPER = "The auction house keeps a part of every sale. Trade directly, and you both have more: you pay less, and they get more. I'll "
  .. "write the whisper, for a trade by mail or in person, and you can change it before it goes out."

-- The search

-- the same things together, whatever affix they have
local function Groups()
  local found, list = {}, {}

  for _, row in ipairs(buy.rows) do
    local key = TP.Base(row.key)
    local group = found[key]

    if not group then
      group = { key = key, link = TP.Link(key), name = TP.BareName(row.key, row.name), texture = row.texture, quality = row.quality, count = 0, pieces = 0,
        unit = row.unit, rows = {} }
      found[key] = group
      list[#list + 1] = group
    end

    group.count, group.pieces, group.unit = group.count + 1, group.pieces + row.count, min(group.unit, row.unit)
    group.rows[#group.rows + 1] = row
  end

  table.sort(list, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return list
end

local function CloseOffer()
  offer.row = nil
end

local function Remember(text)
  local recent = TP.realm.recent

  for index = #recent, 1, -1 do
    if string.lower(recent[index]) == string.lower(text) then
      table.remove(recent, index)
    end
  end

  table.insert(recent, 1, text)

  while #recent > 14 do
    table.remove(recent)
  end
end

-- The text for the seller. With another price or another way it's written anew, or it would say something else than what you've picked.
local function WriteOffer()
  offer.note:Write(TP.Offer(offer.row, offer.copper, offer.way))
end

local function StartOffer()
  local ok, why = TP.MayAsk(buy.row)

  if not ok then
    return TP.Tell(why, true)
  end

  offer.row = buy.row
  offer.copper = TP.FairPrice(offer.row)
  offer.way = offer.copper > TP.COD and "meet" or TP.opt.way
  offer.money:Set(offer.copper)
  WriteOffer()
end

-- forgets what was searched for
local function Clear()
  CloseOffer()
  buy.text, buy.rows, buy.groups, buy.group, buy.row, buy.why, buy.busy, buy.pages, buy.job = nil, {}, {}, nil, nil, nil, false, nil, nil
  buy.affix, buy.fresh = nil, true
end

-- the affixes that somebody can mean: "stalwart", "Stalwart V" and "STALWART 5" are the same
local function Meant(text)
  local words, list = string.gsub(string.lower(text), "%s+[v5]$", ""), {}

  for _, affix in ipairs(TP.Affixes()) do
    if string.lower(affix.name) == words .. " v" then
      return { affix }
    elseif TP.HasWord(affix.name, words) then
      list[#list + 1] = affix
    end
  end

  return list
end

-- what was searched for is here
local function Found(key, whisper)
  local exact = string.lower(buy.text)

  buy.groups = Groups()

  if buy.affix then
    buy.group = #buy.rows > 0 and { key = key, name = buy.affix.name, rows = buy.rows } or nil
    buy.groups = { buy.group }
  else
    buy.group = #buy.groups == 1 and buy.groups[1] or nil
  end

  -- the whole name was typed, or it was clicked: straight to that one
  for _, group in ipairs(buy.groups) do
    if group.key == key or not key and string.lower(group.name) == exact then
      buy.group = group
    end
  end

  if key and buy.group and buy.group.key ~= key then
    buy.group = nil
  end

  buy.row = buy.group and buy.group.rows[1]
  buy.fresh = true

  if not whisper then
    return
  end

  for _, row in ipairs(buy.group and buy.group.rows or {}) do
    if row.owner and not row.mine then
      buy.row = row
      return StartOffer()
    end
  end

  TP.Tell(buy.row and "The auction house hasn't said who sells it." or "It isn't for sale any more.", true)
end

-- key: only this item or affix, somebody has clicked on it. whisper: when the auctions are here, write to the seller of the cheapest one
local function Look(text, whisper, key)
  text = strtrim(text or "")
  buy.words = buy.input:GetText()       -- the game tells about the last letter only after this
  buy.input:ClearFocus()

  if text == "" then
    return
  elseif not TP.AtAuction() then
    return TP.Tell("Open the auction house first.", true)
  end

  local affix = TP.AffixKey(key) == key and TP.Affix(key) or nil

  if buy.by == "affix" and not affix then
    local list = Meant(text)

    if #list ~= 1 then
      return TP.Tell(#list == 0 and "There is no affix with that name." or "Several affixes have that in their names. Pick one.", true)
    end

    affix = list[1]
  end

  local turn = {}

  Clear()
  buy.text, buy.busy, buy.job, buy.affix = affix and affix.name or text, true, turn, affix

  if not key and not affix then
    Remember(text)
  end

  TP.FindAuctions(buy.text, affix and affix.key, function(rows, why)
    if buy.job ~= turn then
      return
    end

    buy.busy, buy.rows, buy.why = false, rows, why
    Found(affix and affix.key or key, whisper and not why)
  end, function(page, pages)
    buy.pages = format("page %d of %d", page, pages)
  end)
end

-- other pages send people here. whisper: straight to the text for the seller
function TP.BuyThis(name, whisper)
  TP.Go("buy")
  buy.by, buy.kind = "item", buy.kind == "affixes" and "recent" or buy.kind
  buy.input:SetText(name)
  Look(name, whisper)
end

-- The kinds

local function Kind()
  return not buy.text and TP.Kind(buy.kind) or nil
end

-- what there is of the chosen kind. The list is made anew after a scan, and when something in it can have changed, but not all the time during
-- a search.
local function Renew()
  if not Kind() or not buy.stale and buy.scanned == TP.realm.scan and (buy.turn == TP.turn or GetTime() - (buy.madeAt or 0) < REST) then
    return
  end

  buy.goods, buy.counts = TP.Stock(buy.kind, { part = buy.part, slot = buy.slot, mine = TP.opt.mine, sort = buy.sort, down = buy.down,
    words = buy.by == "affix" and string.gsub(string.lower(buy.words), "%s+[v5]$", "") or nil })
  buy.stale, buy.scanned, buy.turn, buy.madeAt = false, TP.realm.scan, TP.turn, GetTime()
end

local function Pick(name)
  local kind = TP.Kind(name)

  Clear()
  buy.kind, buy.part, buy.slot, buy.stale = name, nil, nil, true
  buy.by, buy.words = name == "affixes" and "affix" or "item", ""
  buy.input:SetText("")

  if not kind then
    return
  end

  -- worn things: the strongest first. All others by name.
  buy.sort, buy.down = kind[5] and "power" or "name", kind[5] and true or false

  -- When the game allows a quick scan right now, the list is up to date in some seconds.
  if TP.opt.scan and TP.AtAuction() and TP.CanScanWhole() and time() - (TP.ScannedAt() or 0) > FRESH and not TP.ScanBusy() then
    TP.ScanAll()
  end
end

-- the switch between the two searches
local function Switch(by)
  local text = strtrim(buy.input:GetText())

  if by == buy.by then
    return
  end

  Pick(by == "affix" and "affixes" or "recent")

  -- what was typed already counts for the other one
  if text ~= "" then
    buy.input:SetText(text)
    buy.words = text
  end
end

local function Sort(name)
  if buy.sort == name then
    buy.down = not buy.down
  else
    buy.sort, buy.down = name, name == "power" or name == "level" and buy.by == "item" or name == "count"
  end

  buy.stale, buy.fresh = true, true
end

-- one step back: from the auctions of a thing to the results, and from there to where you were before the search
local function Back()
  CloseOffer()

  if buy.group and #buy.groups > 1 then
    buy.group, buy.row, buy.fresh = nil, nil, true
  else
    Clear()
    buy.stale = true
  end
end

-- Buying

local function Drop(row)
  local place

  for _, list in ipairs({ buy.rows, buy.group and buy.group.rows or {} }) do
    for index = #list, 1, -1 do
      if list[index] == row then
        table.remove(list, index)
        place = index
      end
    end
  end

  -- the next one takes its place
  if buy.row == row then
    buy.row = buy.group and place and (buy.group.rows[place] or buy.group.rows[1]) or nil
  end
end

-- bought, paid: how many there were in this series already, and for how much. Things that come in stacks are often bought in numbers, so then
-- the next auction comes up right away.
local function BuyRow(bought, paid)
  local row = buy.row
  local many = row and (select(8, GetItemInfo(row.link)) or 1) > 1 and #buy.group.rows > 1

  if not row then
    return TP.PurchaseEnds()
  end

  local ok, why = TP.Purchase({
    row = row, stay = many,
    title = bought and "Another one?" or nil, no = bought and "That's enough" or nil,
    note = bought and format("%s bought for %s so far.", TP.Plural(bought, "piece"), TP.Money(paid)) or nil,
    done = function(done, problem)
      if done then
        TP.Tell(format("Bought %s%s for %s. It comes by mail.", row.link, row.count > 1 and " x" .. row.count or "", TP.Money(row.buyout)))
        Drop(row)

        if many and buy.row and buy.row.unit > row.unit * 1.2 then
          TP.PurchaseEnds()
          TP.Tell(format("The next one costs %s. Press Buy if you still want it.", TP.Money(buy.row.buyout)))
        elseif many then
          BuyRow((bought or 0) + row.count, (paid or 0) + row.buyout)
        end
      elseif problem and problem ~= "" then
        TP.Tell(problem, true)

        if string.find(problem, "gone", 1, true) then
          Drop(row)
        end
      end
    end,
  })

  if not ok then
    TP.Tell(why, true)
  end
end

local function SendOffer()
  local row = offer.row
  local ok, why = TP.Ask(row, offer.copper, offer.way, offer.note:GetText())

  if ok then
    TP.Tell(format("Asked %s. The answer shows up under Buy, Direct deals.", row.owner))
    CloseOffer()
  else
    TP.Tell(why, true)
  end
end

-- The page

-- the words above a list, some of them sort it: x, width, where the words stand, what it sorts by, words
local HEADS = { { 10, 200, "LEFT", "name", "Item" }, { 222, 40, "RIGHT", "level", "Level" }, { 268, 50, "RIGHT", "power", "Item lvl" },
  { 324, 46, "RIGHT", "count", "For sale" }, { 376, 66, "RIGHT", "low", "Lowest" }, { 448, 58, "RIGHT", "usual", "Usually" } }

local function AddHead(box, one)
  local head = CreateFrame("Button", nil, box)

  head:SetPoint("TOPLEFT", one[1], -52)
  head:SetWidth(one[2])
  head:SetHeight(15)
  head.label = UI.Label(head, "GameFontNormalSmall", 0, -2, one[2], one[3])

  local lit = head:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(0.91, 0.6, 0.27, 0.2)
  lit:SetAllPoints()
  head:SetScript("OnClick", function()
    Sort(one[4])
    TP.Changed()
  end)

  return head
end

-- the column "You" for a V
local function You(affix)
  local knows = TP.KnowsAffix(affix.key)

  -- for another class it doesn't matter whether you know it, but somebody else may want it
  if not TP.AffixSuits(affix, TP.me.class) then
    return UI.GREY .. TP.AffixClass(affix) .. "|r"
  end

  return knows and UI.GREEN .. "Known|r" or knows == false and "Not yet" or UI.GREY .. "?|r"
end

-- the list of everything of a kind
local function BuildGoods(box)
  local goods = CreateFrame("Frame", nil, box)

  goods:SetAllPoints()
  buy.shelf = goods
  buy.parts = UI.Chips(goods, 8, -6, 508, function(part)
    buy.part, buy.stale, buy.fresh = part, true, true
  end)
  buy.slots = UI.Chips(goods, 8, -30, 430, function(slot)
    buy.slot, buy.stale, buy.fresh = slot, true, true
  end)
  buy.mine = UI.Tick(goods, 434, -29, 62, "I can use", function(on)
    TP.opt.mine, buy.stale, buy.fresh = on, true, true
  end)
  UI.Tip(buy.mine, "Only what I can use", "Leaves out what this character is too low for, and weapons and armor that its class can't wear.")
  buy.heads = {}

  for index, one in ipairs(HEADS) do
    buy.heads[index] = AddHead(goods, one)
  end

  buy.things = UI.List(goods, 1, -69, 520, 11, 19, { { 24, 194 }, { 221, 40, "RIGHT" }, { 267, 50, "RIGHT" }, { 323, 46, "RIGHT" },
    { 375, 66, "RIGHT" }, { 447, 54, "RIGHT" } }, function(row, one)
      local bargain = one.low and one.usual and one.low <= one.usual * 0.75

      row.icon:SetTexture(one.texture)
      row.text[1]:SetText(TP.Colored(one.name, one.quality))
      row.text[2]:SetText(one.kind ~= "affixes" and one.level > 1 and one.level or "")
      row.text[3]:SetText(one.kind == "affixes" and You(one) or Kind() and Kind()[5] and one.power or "")
      row.text[4]:SetText(one.low and TP.Number(one.count) or UI.GREY .. (TP.CheckedAt(one.key) > 0 and "0" or "?") .. "|r")
      row.text[5]:SetText(not one.low and "" or bargain and UI.GREEN .. TP.Coins(one.low) .. "|r" or TP.Money(one.low))
      row.text[6]:SetText(one.usual and UI.GREY .. TP.Coins(one.usual) .. "|r" or "")
    end, function(one)
      -- a link into the chat and a look in the dressing room don't get here
      buy.input:SetText(one.kind == "affixes" and one.name or "")
      buy.words = buy.input:GetText()
      Look(one.kind == "affixes" and one.name or GetItemInfo(TP.Id(one.key)) or one.name, nil, one.key)
    end)
end

local function BuildBuy(page)
  buy.input = UI.Input(page, 8, -2, 190, 60, "", function(text)
    -- affixes are picked from a list, so typing is enough
    if buy.by == "affix" and text ~= buy.words then
      buy.words, buy.stale, buy.fresh = text, true, true

      if buy.text then
        Clear()
      end
    end
  end, function(text) Look(text) end)
  buy.ways = UI.Choice(page, 206, -2, { { "item", "Items", 46 }, { "affix", "V affixes", 66 } }, function() return buy.by end, Switch)
  UI.Tip(buy.ways.buttons[1], "Search for items", "Affixes don't count here. All bracers with the same name are together, no matter whether they "
    .. "end with \"of Stalwart I\" or \"of Stalwart V\".")
  UI.Tip(buy.ways.buttons[2], "Search for V affixes", "Finds everything that has an affix of rank V, whatever it is on. That's what you need to take "
    .. "an affix out at the anvil. The price is the one of the affix. Ranks I to IV don't count.")
  buy.search = UI.Quiet(UI.Push(page, "Search", 330, -1, 76, function() Look(buy.input:GetText()) end))
  buy.back = UI.Quiet(UI.Push(page, "Back", 412, -1, 86, Back))
  buy.scan = UI.Push(page, "Scan all", 546, -1, 130, function()
    if not TP.AtAuction() then
      return TP.OpenAuction()
    end

    local ok, why = TP.ScanAll()

    if not ok then
      TP.Tell(why, true)
    end
  end)
  UI.Tip(buy.scan, "Scan all", function()
    return "Looks at every auction, so that this panel knows what everything costs, and sorts all of it into the kinds at the left. That takes some "
      .. "seconds, and the game allows it once in 15 minutes. If the server doesn't want to give out everything at once, it goes page by page in "
      .. "the background, that takes some minutes." .. TP.ScanAgain()
  end)

  local left = UI.Box(page, 0, -30, 146, 280)

  buy.left = left
  buy.kinds = { { "recent", "Last searches", "INV_Misc_Spyglass_03" } }

  -- the switch at the top already leads to the V affixes
  for _, kind in ipairs(TP.KINDS) do
    if kind[1] ~= "affixes" then
      buy.kinds[#buy.kinds + 1] = kind
    end
  end

  buy.menu = UI.List(left, 1, -4, 144, #buy.kinds, 17, { { 23, 118 } }, function(row, kind)
    row.icon:SetTexture("Interface\\Icons\\" .. kind[3])
    row.text[1]:SetText(kind[2])
  end, function(kind) Pick(kind[1]) end)

  local box = UI.Box(page, 152, -30, TP.WIDE - 152, 280)

  buy.box = box
  BuildGoods(box)

  local found = CreateFrame("Frame", nil, box)

  found:SetAllPoints()
  buy.found = found
  buy.head = {}

  for index, one in ipairs({ { 10, 200 }, { 222, 76, "RIGHT" }, { 304, 76, "RIGHT" }, { 390, 70 }, { 448, 54, "RIGHT" } }) do
    buy.head[index] = UI.Label(found, "GameFontNormalSmall", one[1], -7, one[2], one[3])
  end

  buy.list = UI.List(found, 1, -23, 520, 14, 18, { { 24, 194 }, { 221, 76, "RIGHT" }, { 303, 76, "RIGHT" }, { 389, 62 },
    { 447, 54, "RIGHT" } }, function(row, one)
      row.icon:SetTexture(one.texture)

      if one.recent then
        row.text[1]:SetText(one.recent)
        row.text[2]:SetText("")
        row.text[3]:SetText("")
        row.text[4]:SetText("")
        row.text[5]:SetText("")
      elseif one.rows then
        row.text[1]:SetText(TP.Colored(one.name, one.quality))
        row.text[2]:SetText(TP.Number(one.count))
        row.text[3]:SetText(TP.Number(one.pieces))
        row.text[4]:SetText(TP.Money(one.unit))
        row.text[5]:SetText("")
      else
        local deal = one.owner and TP.DealFor(one.owner, one.key, one.count)
        local name = buy.affix and TP.Colored(TP.BareName(one.key, one.name), one.quality) or TP.ListName(one.key, one.name, one.quality)

        row.text[1]:SetText(name .. (one.count > 1 and " x" .. one.count or ""))
        row.text[2]:SetText(buy.affix and select(4, GetItemInfo(one.link)) or TP.Exact(one.unit))
        row.text[3]:SetText(TP.Exact(one.buyout))
        row.text[4]:SetText(one.mine and "|cff60e070You|r" or one.owner or UI.GREY .. "?|r")
        row.text[5]:SetText(deal and UI.GOLD .. "asked|r" or UI.GREY .. (LEFT[one.left] or "") .. "|r")
      end
    end, function(one)
      if one.recent then
        buy.input:SetText(one.recent)
        Look(one.recent)
      elseif one.rows then
        buy.group, buy.row, buy.fresh = one, one.rows[1], true
      else
        buy.row = one
        CloseOffer()
      end
    end)
  buy.what = UI.Hint(found, 196, -6, function() return buy.affix and buy.affix.name end, function() return buy.affix and TP.AffixWords(buy.affix) end)
  buy.word = UI.Label(box, "GameFontHighlightSmall", 60, -118, TP.WIDE - 272, "CENTER")

  -- what can be done with the chosen one
  local foot = UI.Box(page, 0, -316, TP.WIDE, 56)

  buy.foot = foot
  buy.square = UI.Square(foot, 9, -9, 38)
  buy.name = UI.Label(foot, "GameFontNormal", 58, -9, 330)
  buy.name:SetHeight(14)
  buy.info = UI.Label(foot, "GameFontHighlightSmall", 58, -28, 330)
  buy.ask = UI.Quiet(UI.Push(foot, "Whisper seller", 400, -17, 130, StartOffer))
  UI.Tip(buy.ask, "Whisper seller", TP.WHISPER)
  buy.buy = UI.Push(foot, "Buy", 536, -17, 130, function() BuyRow() end)

  -- the offer to a seller, in the place of the list
  local panel = UI.Box(page, 0, -30, TP.WIDE, 280, 0.88)

  offer.panel = panel
  offer.title = UI.Label(panel, "GameFontNormal", 16, -14, 640)
  UI.Label(panel, "GameFontNormalSmall", 16, -44, 200):SetText("At the auction house")
  offer.there = UI.Label(panel, "GameFontHighlight", 16, -60, 200)
  UI.Label(panel, "GameFontNormalSmall", 240, -44, 200):SetText("Your offer")
  offer.money = UI.MoneyBox(panel, 238, -58, function(copper)
    offer.copper, offer.typed = copper, false      -- another price: the whisper is written anew, or it would still name the old one
    WriteOffer()
  end)
  UI.Label(panel, "GameFontNormalSmall", 462, -44, 200):SetText("How")
  offer.ways = UI.Choice(panel, 461, -58, { { "cod", "By mail", 90 }, { "meet", "Meet in person", 100 } }, function() return offer.way end,
    function(way)
      if way == "cod" and offer.copper > TP.COD then
        return TP.Tell("Cash on delivery only works up to 10,000 gold.", true)
      end

      offer.way, TP.opt.way, offer.typed = way, way, false
      WriteOffer()
    end)
  offer.gain = UI.Label(panel, "GameFontHighlightSmall", 16, -92, 640)
  UI.Label(panel, "GameFontNormalSmall", 16, -118, 400):SetText("The whisper. You can change it.")
  offer.note = UI.Note(panel, 14, -134, 648, 62, 255, function() end)
  offer.left = UI.Label(panel, "GameFontDisableSmall", 16, -202, 640)
  offer.send = UI.Push(panel, "Whisper it", 14, -240, 180, SendOffer)
  UI.Quiet(UI.Push(panel, "Cancel", 200, -240, 110, CloseOffer))
end

local function RefreshOffer()
  UI.Show(offer.panel, offer.row)
  UI.Show(buy.box, not offer.row)
  UI.Show(buy.left, not offer.row)
  UI.Show(buy.foot, not offer.row)

  if not offer.row then
    return
  end

  local row = offer.row
  local yours, theirs = TP.Gains(row, offer.copper)

  offer.title:SetText(format("Offer %s to buy %s%s directly", row.owner, row.link, row.count > 1 and " x" .. row.count or ""))
  offer.there:SetText(TP.Exact(row.buyout))
  offer.ways:Refresh()
  offer.gain:SetText(yours <= 0 and UI.ORANGE .. "That's not less than at the auction house.|r"
    or theirs <= 0 and UI.ORANGE .. format("You save %s, but they'd have more by leaving it at the auction house.|r", TP.Coins(yours))
    or format("The house keeps %d%% there. This way you save %s, and they get %s more, even without their deposit.",
      TP.Cut() * 100 + 0.5, TP.Money(yours), TP.Money(theirs)))
  offer.left:SetText(offer.way == "cod" and "They mail it with cash on delivery. The mail shows up under Direct deals, and you only pay "
    .. "with a click, when the price is right." or "When they say yes, invite them and meet up, for example in Dalaran. /mtp dalaran takes you there.")
  UI.Enable(offer.send, offer.copper > 0 and yours > 0)
end

local ALL = { nil, "All", 30 }
local options = {}                      -- the buttons for the parts of each kind

local function Options(name, list)
  if not options[name] then
    options[name] = { ALL }

    for index, one in ipairs(list) do
      options[name][index + 1] = { index, one[1], one[2] }
    end
  end

  return options[name]
end

local NONE = {}

local function RefreshGoods(kind)
  Renew()
  buy.parts:Set(#kind[4] > 0 and Options(kind[1], kind[4]) or NONE, buy.part)
  buy.slots:Set(kind[1] == "armor" and Options("places", TP.SLOTS) or NONE, buy.slot)
  buy.mine:SetChecked(TP.opt.mine)

  for index, one in ipairs(HEADS) do
    local text = one[5]

    if kind[1] == "affixes" then
      text = one[4] == "level" and "" or one[4] == "power" and "You" or one[4] == "name" and "Affix, on anything" or text
    elseif one[4] == "power" and not kind[5] then
      text = ""
    end

    buy.heads[index].label:SetText((buy.sort == one[4] and "|cffffffff" or "") .. text)
  end

  buy.things:Set(buy.goods, buy.fresh)

  local at = TP.ScannedAt()
  local busy = TP.ScanBusy()

  buy.word:SetText(#buy.goods > 0 and "" or busy and "One moment, I'm looking at the whole auction house."
    or kind[1] == "affixes" and strtrim(buy.words) ~= "" and "There is no affix with that name."
    or (buy.counts[kind[1]] or 0) > 0 and "None of these. Try another choice at the top."
    or at and "Nobody sells anything like that right now."
    or TP.AtAuction() and "I haven't looked around here yet. Press Scan all, then everything that's for sale shows up here, sorted."
    or "Open the auction house and press Scan all. Then everything that's for sale shows up here, sorted.")
  buy.name:SetText(format("%s%s", kind[2], #buy.goods > 0 and format("  %s%s|r", UI.GREY, TP.Plural(#buy.goods, kind[1] == "affixes" and "affix"
    or "thing", kind[1] == "affixes" and "affixes" or nil)) or ""))
  buy.info:SetText(busy and "Scanning..." or at and format("From the scan %s. %s", TP.Ago(at), TP.AtAuction()
    and format("Click %s to see its auctions right now.", kind[1] == "affixes" and "an affix" or "a thing")
    or "Open the auction house to buy something.")
    or #buy.goods > 0 and "Only what I've come across so far. Scan all shows you everything." or "")
end

local TITLES = {
  recent = { "Your last searches", "", "", "", "" },
  groups = { "Item", "Auctions", "Pieces", "For one", "" },
  rows = { "Item", "For one", "All of it", "Seller", "Still up" },
  affix = { "", "Item level", "Price", "Seller", "Still up" },
}

local function RefreshFound(there)
  local shows = buy.group and (buy.affix and "affix" or "rows") or #buy.groups > 0 and "groups" or "recent"
  local items = buy.group and buy.group.rows or buy.groups

  if shows == "recent" then
    items = {}

    for index, text in ipairs(buy.text and {} or TP.realm.recent) do
      items[index] = { recent = text, texture = TP.Icon(TP.FindKey(text)) or "Interface\\Icons\\INV_Misc_Spyglass_03" }
    end
  end

  buy.list.selected = buy.group and buy.row or nil
  buy.list:Set(items, buy.fresh)

  for index, text in ipairs(TITLES[shows]) do
    buy.head[index]:SetText(shows == "recent" and #items == 0 and "" or shows == "affix" and index == 1 and format("Everything with %s",
      buy.affix.name) or text)
  end

  UI.Show(buy.what, shows == "affix")

  buy.word:SetText(buy.busy and format("Looking for \"%s\"%s", buy.text, buy.pages and ", " .. buy.pages or "...") or buy.why
    or buy.text and #items == 0 and format("Nobody sells \"%s\" with a buyout right now.", buy.text)
    or #items == 0 and (there and "Type what you're looking for, or pick a kind of thing at the left."
    or "Pick a kind of thing at the left, or open the auction house to search it.") or "")
end

local function RefreshBuy()
  local there, kind = TP.AtAuction(), Kind()
  local text, on = TP.ScanButton()

  buy.ways:Refresh()
  buy.input.hint:SetText(buy.by == "affix" and "Name of an affix" or "What are you looking for?")
  UI.Enable(buy.search, there)
  UI.Show(buy.back, buy.text and not buy.busy)
  buy.back:SetText(buy.group and #buy.groups > 1 and "All results" or "Back")
  buy.scan:SetText(text)
  UI.Enable(buy.scan, on)
  UI.Look(buy.scan, TP.ScannedAt() and "quiet" or "main")

  buy.menu.selected = nil

  for _, one in ipairs(buy.kinds) do
    if one[1] == buy.kind then
      buy.menu.selected = one
    end
  end

  buy.menu:Set(buy.kinds)
  UI.Show(buy.shelf, kind)
  UI.Show(buy.found, not kind)

  local row = buy.group and buy.row

  UI.Show(buy.square, row)
  UI.Enable(buy.buy, false)
  UI.Enable(buy.ask, false)
  buy.buy:SetText("Buy")

  if kind then
    RefreshGoods(kind)
  else
    RefreshFound(there)
  end

  buy.fresh = false

  if row then
    local usual, what = TP.Usual(row.key)
    local vendor = TP.Vendor(row.link)

    buy.square.link = row.link
    buy.square.icon:SetTexture(row.texture)
    buy.name:SetText(TP.Colored(row.name, row.quality) .. (row.count > 1 and "  |cffffffffx" .. row.count .. "|r" or ""))
    buy.info:SetText(vendor > row.unit and UI.GREEN .. format("A vendor pays %s for each, that's more than it costs!|r", TP.Coins(vendor))
      or usual and format("%s usually costs %s%s.", what, TP.Money(usual), what == "It" and " for one" or row.affix and what ~= "The thing itself"
        and ", whatever it's on" or ", that's more than the V")
      or format("I haven't seen enough prices yet to say what %s usually costs.", what == "It" and "it" or what == "The thing itself"
        and "this thing" or what))
    buy.buy:SetText(format("Buy for %s", TP.Money(row.buyout)))
    UI.Enable(buy.buy, there and not row.mine)
    UI.Enable(buy.ask, row.owner and not row.mine and not offer.row)
  elseif not kind then
    buy.name:SetText("Pick an auction")
    buy.info:SetText("Then you can buy it, or whisper the seller to trade by mail or in person.")
  end

  RefreshOffer()
end

TP.Page({
  name = "buy", title = "Buy", line = "Auction house",
  about = "Everything that's for sale, sorted into simple kinds. There are two searches: one for items, and one for V affixes.",
  icon = "INV_Misc_Bag_10_Green", place = 3,
  build = BuildBuy,
  refresh = RefreshBuy,
  show = function() buy.stale = true end,
  parts = function()
    local ways = buy.ways.buttons

    return { scan = buy.scan, kinds = buy.left, filter = { buy.shelf, 4, -2, 516, 50 }, search = { buy.input, buy.search }, affixes = ways[2],
      input = buy.input, list = buy.box, foot = buy.foot, buy = buy.buy, ask = buy.ask, offer = offer.panel, send = offer.send,
      kind = buy.kind, by = buy.by, group = buy.group, row = buy.group and buy.row or nil, offering = offer.row,
      scanned = TP.ScannedAt() }
  end,
})

-- A shift-click on an item looks it up here, unless somebody is writing in the chat. With the search for affixes it's about the V on it, and
-- with the one for items its affix doesn't count.
hooksecurefunc("ChatEdit_InsertLink", function(link)
  local name = type(link) == "string" and string.match(link, "|h%[(.-)%]|h")

  if not name or not TP.Shows("buy") or ChatEdit_GetActiveWindow() then
    return
  end

  local key, affix = TP.Key(link)

  affix = buy.by == "affix" and TP.Affix(affix)

  if buy.by == "affix" and not affix then
    return TP.Tell("There's no affix of rank V on it.", true)
  elseif key and TP.Base(key) ~= key or key and key == tostring(TP.Id(key)) then
    name = GetItemInfo(TP.Id(key)) or name
  end

  name = affix and affix.name or name
  buy.input:SetText(name)
  buy.words = name
  Look(name, nil, affix and affix.key or nil)
end)

TP.Lines.buy = function()
  local answers, lassos, missing = 0, 0, 0

  for _, deal in pairs(TP.realm.asked) do
    answers = answers + (deal.new and 1 or 0)
  end

  for _ in pairs(TP.me.wares) do
    lassos = lassos + 1
  end

  for _, item in ipairs((TP.QuestItems())) do
    missing = missing + (item.contract and item.missing or 0)
  end

  return answers > 0 and UI.GREEN .. TP.Plural(answers, "answer") .. "|r" or lassos > 0 and format("%s%s out|r", UI.GREEN, TP.Plural(lassos, "lasso"))
    or missing > 0 and format("%s for contracts", TP.Number(missing)) or "Auction house"
end
