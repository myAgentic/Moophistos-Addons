-- The pages Buy and V affixes. On the first one you search for something, or go through everything that's for sale, sorted by simple kinds. A click on
-- a thing shows its auctions right now. From there it's bought, or its seller gets a whisper. Affixes don't count there: all "Bracers of Sizzling
-- Heat" are the same, no matter how their names end. The other page only knows affixes of rank V, and doesn't care what they are on. Both work
-- the same way, so they share their frame.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local min = math.min
local format = string.format

local FRESH = 900                       -- seconds until a click on a kind scans again by itself
local REST = 2                          -- seconds between two times that a long list is made anew
local BAR = 34                          -- the height of the bar with the way back

local LEFT = { "< 30 min", "< 2 h", "< 12 h", "> 12 h" }      -- how long an auction still runs

local BUILD = 1                         -- the part with the affixes of your build
-- pictures for the parts of the affixes, see TP.KINDS
local SORTS = { "INV_Misc_Book_11", "INV_Misc_QuestionMark", "INV_Misc_GroupLooking", "Ability_DualWield", "INV_Shield_04", "INV_Elemental_Mote_Mana", "INV_Misc_Wrench_01",
  "Ability_Rogue_Sprint" }

local buy = { rows = {}, groups = {}, goods = {}, counts = {}, kind = "recent", by = "item", words = "" }
local offer = { way = "cod" }

-- what somebody has picked and found on one of the two pages stays there while they are on the other one
local STATE = { "kind", "part", "slot", "sort", "down", "words", "typed", "text", "affix", "from", "why", "group", "row", "rows", "groups" }
local kept = { affix = { kind = "affixes", sort = "level", words = "", rows = {}, groups = {} } }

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
        unit = row.unit, gear = TP.IsGear(row.link), rows = {} }
      found[key] = group
      list[#list + 1] = group
    end

    -- the tooltip shows the stats of the cheapest one
    if row.chance and not group.note then
      group.link, group.note = row.link, TP.CHANCE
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
  buy.affix, buy.from, buy.fresh = nil, nil, true
end

-- from one of the two pages to the other one: "item" or "affix"
local function Turn(by)
  if by == buy.by then
    return
  elseif buy.busy then
    Clear()                             -- nobody waits for that any more
  end

  CloseOffer()
  buy.typed = buy.input:GetText()

  local old, new = {}, kept[by]

  for _, name in ipairs(STATE) do
    old[name], buy[name] = buy[name], new[name]
  end

  kept[buy.by], buy.by = old, by
  buy.stale, buy.fresh = true, true
  buy.words = buy.typed or ""
  buy.input:SetText(buy.words)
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
    buy.group = #buy.rows > 0 and { key = key, name = buy.affix.name, rows = buy.rows, gear = true } or nil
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

-- Other pages send people here, and Back takes them there again. whisper: straight to the text for the seller
function TP.BuyThis(name, whisper)
  local from = TP.Current()

  TP.Go("buy")
  buy.input:SetText(name)
  Look(name, whisper)
  buy.from = from ~= "buy" and from or nil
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
    words = buy.by == "affix" and string.gsub(string.lower(buy.words), "%s+[v5]$", "") or nil, all = not TP.ScannedAt() })
  buy.stale, buy.scanned, buy.turn, buy.madeAt = false, TP.realm.scan, TP.turn, GetTime()
end

-- when the game allows a quick scan right now, the list is up to date in some seconds
local function Freshen()
  if TP.opt.scan and TP.AtAuction() and TP.CanScanWhole() and time() - (TP.ScannedAt() or 0) > FRESH and not TP.ScanBusy() then
    TP.ScanAll()
  end
end

local function Pick(name)
  local kind = TP.Kind(name)

  Clear()
  buy.kind, buy.part, buy.slot, buy.stale, buy.words = name, nil, nil, true, ""
  buy.input:SetText("")

  if not kind then
    return
  end

  -- worn things: the strongest first. All others by name.
  buy.sort, buy.down = kind[5] and "power" or "name", kind[5] and true or false
  Freshen()
end

-- the same on the page for affixes: only a part of them, or all
local function PickPart(part)
  Clear()
  buy.part, buy.stale = part, true
end

-- the switch between the two pages
local function Switch(by)
  local text = strtrim(buy.input:GetText())

  if by == buy.by then
    return
  end

  TP.Go(by == "affix" and "affixes" or "buy")

  -- what was typed already counts for the other one
  if text ~= "" and strtrim(buy.input:GetText()) == "" then
    buy.words = text
    buy.input:SetText(text)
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

-- One step back: from the auctions of a thing to the results, and from there to where you were before the search, even if that was another page.
-- While it's still looking for something, this stops it.
local function Back()
  local from = buy.from

  CloseOffer()

  if buy.group and #buy.groups > 1 then
    buy.group, buy.row, buy.fresh, buy.reveal = nil, nil, true, buy.group
    return
  end

  Clear()
  buy.stale, buy.fresh = true, false    -- the list is still where it was

  if buy.by == "item" then
    buy.input:SetText("")
    buy.words = ""
  end

  if from then
    TP.Go(from)
  end
end

-- where Back leads to
local function Behind()
  local kind = TP.Kind(buy.kind)

  return buy.group and #buy.groups > 1 and "To everything that was found." or buy.from and format("To the page %s.", TP.PageTitle(buy.from))
    or kind and format("To the list: %s.", kind[2]) or "To your last searches."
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

-- the same for affixes, and y
local VEES = { { 40, 200, "LEFT", "name", "Affix", -5 }, { 222, 96, "LEFT", "level", "You", -5 }, { 324, 46, "RIGHT", "count", "For sale", -5 },
  { 376, 66, "RIGHT", "low", "Lowest", -5 }, { 448, 58, "RIGHT", "usual", "Usually", -5 } }

local function AddHead(box, one)
  local head = CreateFrame("Button", nil, box)

  head:SetPoint("TOPLEFT", one[1], one[6] or -52)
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
  local knows, wants = TP.KnowsAffix(affix.key), TP.BuildWants(affix.key)

  if wants then
    return wants == "new" and UI.GOLD .. "Build needs it|r" or UI.GREEN .. "Build, known|r"
  -- for another class it doesn't matter whether you know it, but somebody else may want it
  elseif not TP.AffixSuits(affix, TP.me.class) then
    return UI.GREY .. "only " .. TP.AffixClass(affix, true) .. "|r"
  end

  return knows and UI.GREY .. "Known|r" or knows == false and "Not yet" or UI.GREY .. "?|r"
end

-- rows with two lines have room for a bigger picture
local function BigIcons(list)
  for _, row in ipairs(list.rows) do
    row.icon:ClearAllPoints()
    row.icon:SetPoint("TOPLEFT", 5, -3)
    row.icon:SetWidth(25)
    row.icon:SetHeight(25)
  end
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
      row.text[2]:SetText(one.level > 1 and one.level or "")
      row.text[3]:SetText(Kind() and Kind()[5] and one.power or "")
      row.text[4]:SetText(TP.Number(one.count))
      row.text[5]:SetText(bargain and UI.GREEN .. TP.Coins(one.low) .. "|r" or TP.Money(one.low))
      row.text[6]:SetText(one.usual and UI.GREY .. TP.Coins(one.usual) .. "|r" or "")
    end, function(one)
      -- a link into the chat and a look in the dressing room don't get here
      buy.input:SetText("")
      Look(GetItemInfo(TP.Id(one.key)) or one.name, nil, one.key)
    end)
end

-- the list of all V affixes: each one with what it does, because the names alone say little
local function BuildVees(box)
  local vees = CreateFrame("Frame", nil, box)

  vees:SetAllPoints()
  buy.vees = vees
  buy.vheads = {}

  for index, one in ipairs(VEES) do
    buy.vheads[index] = AddHead(vees, one)
  end

  buy.all = UI.List(vees, 1, -22, 520, 8, 32, { { 38, 180, nil, "GameFontNormal", -3 }, { 221, 98, nil, nil, -4 }, { 323, 46, "RIGHT", nil, -4 },
    { 375, 66, "RIGHT", nil, -4 }, { 447, 54, "RIGHT", nil, -4 }, { 38, 462, nil, nil, -18 } }, function(row, one)
      local bargain = one.low and one.usual and one.low <= one.usual * 0.75
      local color = TP.SORT_COLORS[one.sort or 0]

      local wants = TP.BuildWants(one.key)

      -- a stripe in the color of its kind, the same as at the left, and light behind what your build wants
      if not row.stripe then
        row.stripe = row:CreateTexture(nil, "ARTWORK")
        row.stripe:SetPoint("TOPLEFT", 32, -3)
        row.stripe:SetWidth(3)
        row.stripe:SetHeight(26)
        row.glow = row:CreateTexture(nil, "BORDER")
        row.glow:SetAllPoints()
      end

      UI.Show(row.stripe, color)
      UI.Show(row.glow, wants)

      if wants == "new" then
        row.glow:SetTexture(1, 0.82, 0, 0.16)
      elseif wants then
        row.glow:SetTexture(0.38, 0.88, 0.44, 0.1)
      end

      if color then
        row.stripe:SetTexture(color[1], color[2], color[3], 0.9)
      end

      row.icon:SetTexture(one.texture)
      row.text[1]:SetText(wants and TP.AffixName(one) or TP.Colored(one.name, one.quality))
      row.text[2]:SetText(You(one))
      row.text[3]:SetText(one.low and TP.Number(one.count) or UI.GREY .. (TP.CheckedAt(one.key) > 0 and "0" or "?") .. "|r")
      row.text[4]:SetText(not one.low and "" or bargain and UI.GREEN .. TP.Coins(one.low) .. "|r" or TP.Money(one.low))
      row.text[5]:SetText(one.usual and UI.GREY .. TP.Coins(one.usual) .. "|r" or "")
      row.text[6]:SetText(UI.GREY .. string.gsub(one.what, "%s*%(Does not stack%)", "") .. "|r")
    end, function(one) Look(one.name, nil, one.key) end)
  BigIcons(buy.all)
end

-- The name of an auction for a list. An ending that comes by chance belongs to it, because its stats are in it. A low affix isn't worth a word,
-- and when you're looking at everything with one V, that doesn't need to be there in each line.
local function FullName(one)
  return one.chance and TP.Colored(one.name, one.quality) or buy.affix and TP.Colored(TP.BareName(one.key, one.name), one.quality)
    or TP.ListName(one.key, one.name, one.quality)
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
  buy.ways = UI.Choice(page, 206, -2, { { "item", "Items", 46 }, { "affix", "|cffdeadffV affixes|r", 66 } }, function() return buy.by end, Switch)
  UI.Tip(buy.ways.buttons[1], "Search for items", "Affixes don't count here. All bracers with the same name are together, no matter whether they "
    .. "end with \"of Stalwart I\" or \"of Stalwart V\".")
  UI.Tip(buy.ways.buttons[2], "Search for V affixes", "Finds everything that has an affix of rank V, whatever it is on. That's what you need to take "
    .. "an affix out at the anvil. The price is the one of the affix. Ranks I to IV don't count.")
  buy.search = UI.Quiet(UI.Push(page, "Search", 330, -1, 76, function() Look(buy.input:GetText()) end))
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

  -- the same place on the other page: only a part of the affixes
  buy.sorts = { { "all", "All V affixes", "Trade_BlackSmithing" } }

  for index, part in ipairs(TP.Kind("affixes")[4]) do
    buy.sorts[index + 1] = { index, part[1], SORTS[index], tonumber(part[3]) }
  end

  buy.side = UI.List(left, 1, -4, 144, #buy.sorts, 22, { { 25, 116 } }, function(row, sort)
    local mine = sort[1] == BUILD
    local color = TP.SORT_COLORS[sort[4] or 0] or mine and { 1, 0.82, 0 } or { 1, 1, 1 }
    local name, known, all = nil, nil, nil

    if mine then
      name, known, all = TP.BuildAffixes()
    end

    row.icon:SetTexture("Interface\\Icons\\" .. sort[3])
    row.text[1]:SetText(sort[2] .. (name and format("  %d/%d", known, all) or ""))
    row.text[1]:SetTextColor(color[1], color[2], color[3])
  end, function(sort) PickPart(sort[1] ~= "all" and sort[1] or nil) end)
  buy.lesson = UI.Label(left, "GameFontHighlightSmall", 9, -205, 130)
  buy.lesson:SetText("Buy anything with the V that you want. The anvil takes it out and puts it on your own gear.")
  -- Nobody sells it? Then somebody who knows it can put it on a thing of yours. Bull Necessities by Moophisto writes the question, because it knows your build.
  buy.others = UI.Quiet(UI.Push(left, "Ask other players", 8, -254, 130, function()
    local affix = buy.affix

    _G.BullNecessities.AskAffixes(affix and not TP.KnowsAffix(affix.key) and string.match(affix.key, "%d+") or nil)
  end))
  UI.Tip(buy.others, "Ask other players", "A question in the world chat or to your guild: who can engrave it on a BoE of yours? You say how much gold you pay, or you ask for a price. You see the line before it goes out.")

  local box = UI.Box(page, 152, -30, TP.WIDE - 152, 280)

  buy.box = box
  BuildGoods(box)
  BuildVees(box)

  local found = CreateFrame("Frame", nil, box)

  found:SetAllPoints()
  buy.found = found

  -- what is shown here, and the way back
  local bar = CreateFrame("Frame", nil, found)
  local shade, line = bar:CreateTexture(nil, "BACKGROUND"), bar:CreateTexture(nil, "BORDER")

  bar:SetPoint("TOPLEFT", 1, -1)
  bar:SetWidth(TP.WIDE - 154)
  bar:SetHeight(BAR)
  shade:SetAllPoints()
  shade:SetTexture(0.91, 0.6, 0.27, 0.16)
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  line:SetTexture(0.91, 0.6, 0.27, 0.6)
  buy.bar = bar
  buy.back = UI.Quiet(UI.Push(bar, "< Back", 5, -6, 76, Back))
  UI.Tip(buy.back, "Back", Behind)
  buy.picture = UI.Icon(bar, 90, -5, 24)
  buy.title = UI.Label(bar, "GameFontNormal", 122, -4, 384)
  buy.title:SetHeight(14)
  buy.about = UI.Label(bar, "GameFontHighlightSmall", 122, -19, 384)
  buy.about:SetHeight(12)
  buy.find = UI.Push(bar, "Find it yourself", 400, -7, 116, function() TP.ShowFind(TP.Id(buy.group.key)) end)
  UI.Tip(buy.find, "Find it yourself", "Shows who drops this tome, how often, and about how many runs that is. It can stay in view with your tries.")
  buy.head = {}

  for index, one in ipairs({ { 10, 200 }, { 222, 76, "RIGHT" }, { 304, 76, "RIGHT" }, { 390, 70 }, { 448, 54, "RIGHT" } }) do
    buy.head[index] = UI.Label(found, "GameFontNormalSmall", one[1], -BAR - 6, one[2], one[3])
  end

  -- things to wear: their names with the ending, and below that their stats
  buy.gear = UI.List(found, 1, -BAR - 20, 520, 7, 32, { { 38, 262, nil, "GameFontHighlight", -3 }, { 251, 46, "RIGHT", nil, -4 },
    { 303, 76, "RIGHT", nil, -4 }, { 389, 62, nil, nil, -4 }, { 447, 54, "RIGHT", nil, -4 }, { 38, 446, nil, nil, -18 } }, function(row, one)
      local deal = one.owner and TP.DealFor(one.owner, one.key, one.count)
      local stats = TP.Stats(one.link)

      row.icon:SetTexture(one.texture)
      row.text[1]:SetText(FullName(one))
      row.text[2]:SetText(buy.affix and select(4, GetItemInfo(one.link)) or "")
      row.text[3]:SetText(TP.Exact(one.buyout))
      row.text[4]:SetText(one.mine and "|cff60e070You|r" or one.owner or UI.GREY .. "?|r")
      row.text[5]:SetText(deal and UI.GOLD .. "asked|r" or UI.GREY .. (LEFT[one.left] or "") .. "|r")
      row.text[6]:SetText(stats and (stats ~= "" and UI.GREEN .. stats .. "|r" or UI.GREY .. "No stats|r") or UI.GREY .. "One moment...|r")
    end, function(one)
      buy.row = one
      CloseOffer()
    end)

  BigIcons(buy.gear)

  -- everything else: what was found, and the auctions of things that come in stacks
  buy.list = UI.List(found, 1, -BAR - 20, 520, 12, 18, { { 24, 194 }, { 221, 76, "RIGHT" }, { 303, 76, "RIGHT" }, { 389, 62 },
    { 447, 54, "RIGHT" } }, function(row, one)
      row.icon:SetTexture(one.texture)

      if one.rows then
        row.text[1]:SetText(TP.Colored(one.name, one.quality))
        row.text[2]:SetText(TP.Number(one.count))
        row.text[3]:SetText(TP.Number(one.pieces))
        row.text[4]:SetText(TP.Money(one.unit))
        row.text[5]:SetText("")
      else
        local deal = one.owner and TP.DealFor(one.owner, one.key, one.count)

        row.text[1]:SetText(FullName(one) .. (one.count > 1 and " x" .. one.count or ""))
        row.text[2]:SetText(TP.Exact(one.unit))
        row.text[3]:SetText(TP.Exact(one.buyout))
        row.text[4]:SetText(one.mine and "|cff60e070You|r" or one.owner or UI.GREY .. "?|r")
        row.text[5]:SetText(deal and UI.GOLD .. "asked|r" or UI.GREY .. (LEFT[one.left] or "") .. "|r")
      end
    end, function(one)
      if one.rows then
        buy.group, buy.row, buy.fresh = one, one.rows[1], true
      else
        buy.row = one
        CloseOffer()
      end
    end)
  buy.what = UI.Hint(bar, 502, -5, function() return buy.affix and buy.affix.name end, function() return buy.affix and TP.AffixWords(buy.affix) end)

  -- what you've searched for before
  local lately = CreateFrame("Frame", nil, box)

  lately:SetAllPoints()
  buy.lately = lately
  buy.before = UI.Label(lately, "GameFontNormalSmall", 10, -7, 300)
  buy.recent = UI.List(lately, 1, -23, 520, 14, 18, { { 24, 460 } }, function(row, one)
    row.icon:SetTexture(one.texture)
    row.text[1]:SetText(one.recent)
  end, function(one)
    buy.input:SetText(one.recent)
    Look(one.recent)
  end)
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
    buy.heads[index].label:SetText((buy.sort == one[4] and "|cffffffff" or "") .. (one[4] == "power" and not kind[5] and "" or one[5]))
  end

  buy.things:Set(buy.goods, buy.fresh)

  local at = TP.ScannedAt()
  local busy = TP.ScanBusy()

  buy.word:SetText(#buy.goods > 0 and "" or busy and "One moment, I'm looking at the whole auction house."
    or (buy.counts[kind[1]] or 0) > 0 and "None of these. Try another choice at the top."
    or at and "Nobody sells anything like that right now."
    or TP.AtAuction() and "I haven't looked around here yet. Press Scan all, then everything that's for sale shows up here, sorted."
    or "Open the auction house and press Scan all. Then everything that's for sale shows up here, sorted.")
  buy.name:SetText(format("%s%s", kind[2], #buy.goods > 0 and format("  %s%s|r", UI.GREY, TP.Plural(#buy.goods, "thing")) or ""))
  buy.info:SetText(busy and "Scanning..." or at and format("From the scan %s. %s", TP.Ago(at), TP.AtAuction()
    and "Click a thing to see its auctions right now." or "Open the auction house to buy something.")
    or #buy.goods > 0 and "Only what I've come across so far. Scan all shows you everything." or "")
end

-- the list of V affixes
local function RefreshVees(there)
  Renew()

  for index, one in ipairs(VEES) do
    buy.vheads[index].label:SetText((buy.sort == one[4] and "|cffffffff" or "") .. one[5])
  end

  buy.all:Set(buy.goods, buy.fresh)

  local at, busy = TP.ScannedAt(), TP.ScanBusy()

  local build, suite = TP.BuildAffixes()

  buy.word:SetText(#buy.goods > 0 and "" or #TP.Affixes() == 0 and "Ebonhold's list of affixes isn't there. Is Ebonhold's own addon switched on?"
    or buy.part == BUILD and not build and (suite and "Follow a build on the page By the Tomes. Then its affixes stand out here: golden when you don't know them yet, green when you do."
      or "With Bull Necessities by Moophisto you can follow a build. Then its affixes stand out here: golden when you don't know them yet, green when you do.")
    or strtrim(buy.words) ~= "" and "There is no affix with that name." .. (buy.part and " Try All V affixes at the left." or "")
    or busy and "One moment, I'm looking at the whole auction house." or buy.part and "None of these are for sale. Try All V affixes at the left."
    or "Nobody sells anything with a V right now.")
  buy.name:SetText(format("V affixes  %s%d for sale|r", UI.GREY, (TP.AffixNews())))
  buy.info:SetText(busy and "Scanning..." or at and format("From the scan %s. %s", TP.Ago(at), there and "Click an affix to see everything that has it on it."
    or "Open the auction house to buy one.") or there and "Press Scan all, then you see which ones are for sale, and for how much."
    or "Open the auction house, and I'll show you which ones are for sale.")
end

local TITLES = {
  groups = { "Item", "Auctions", "Pieces", "For one", "" },
  rows = { "Auctions, the cheapest first", "For one", "All of it", "Seller", "Still up" },
  gear = { "Auctions, the cheapest first", "", "Price", "Seller", "Still up" },
  affix = { "What it's on, the cheapest first", "Item lvl", "Price", "Seller", "Still up" },
}

-- what stands next to the way back: the name of what's shown, and a line about it
local function Heading()
  local group = buy.group

  if buy.busy or #buy.groups == 0 then
    return buy.affix and TP.AffixName(buy.affix) or format("\"%s\"", buy.text), buy.busy and "Looking for it" .. (buy.pages and ", " .. buy.pages
      or "...") or "Nobody sells one."
  elseif not group then
    return format("\"%s\"", buy.text), TP.Plural(#buy.groups, "different thing") .. ". Click one to see its auctions."
  end

  local usual, what = TP.Usual(group.key)
  local words = TP.Plural(#group.rows, "auction") .. (usual and format(", usually %s%s", TP.Coins(usual), what == "It" and not group.gear and " for one" or "") or "")

  if buy.affix then
    local wants = TP.BuildWants(buy.affix.key)

    return TP.AffixName(buy.affix), words .. (wants == "new" and UI.GOLD .. "  Your build needs it.|r" or (wants or TP.KnowsAffix(buy.affix.key)) and UI.GREEN .. "  You know it already.|r" or "")
  end

  local power, level = select(4, GetItemInfo(TP.Id(group.key)))

  return TP.Colored(group.name, group.quality), words .. (group.gear and (power or 0) > 1 and format(". Item level %d%s", power, (level or 0) > 1 and ", for level "
    .. level or "") or "")
end

local function RefreshFound(there)
  UI.Show(buy.lately, not buy.text)
  UI.Show(buy.found, buy.text)

  if not buy.text then
    local items = {}

    for index, text in ipairs(TP.realm.recent) do
      items[index] = { recent = text, texture = TP.Icon(TP.FindKey(text)) or "Interface\\Icons\\INV_Misc_Spyglass_03" }
    end

    buy.recent:Set(items, buy.fresh)
    buy.before:SetText(#items > 0 and "Your last searches" or "")
    buy.word:SetText(#items > 0 and "" or there and "Type what you're looking for, or pick a kind of thing at the left."
      or "Pick a kind of thing at the left, or open the auction house to search it.")

    return
  end

  local group = buy.group
  local gear = group and group.gear
  local items = group and group.rows or buy.groups
  local title, about = Heading()

  for _, list in ipairs({ buy.list, buy.gear }) do
    list.selected = group and buy.row or nil
    list:Set((list == buy.gear) == (gear or false) and items or {}, buy.fresh)
  end

  if buy.reveal then
    buy.list:Reveal(buy.reveal)
    buy.reveal = nil
  end

  for index, text in ipairs(TITLES[not group and "groups" or buy.affix and "affix" or gear and "gear" or "rows"]) do
    buy.head[index]:SetText(#items > 0 and text or "")
  end

  local tome = group and not buy.affix and TP.CanFind(TP.Id(group.key))

  UI.Show(buy.find, tome)
  buy.title:SetWidth(tome and 270 or 384)
  buy.about:SetWidth(tome and 270 or 384)

  -- what somebody who buys it pays for
  if tome then
    about = about .. "  " .. UI.GREY .. TP.Source(TP.Id(group.key)) .. "|r"
  end

  buy.title:SetText(title)
  buy.about:SetText(about)
  buy.picture:SetTexture(buy.affix and buy.affix.icon or group and group.texture or TP.Icon(TP.FindKey(buy.text)) or "Interface\\Icons\\INV_Misc_Spyglass_03")
  UI.Show(buy.what, buy.affix and group)
  buy.word:SetText(buy.busy and "Looking for it" .. (buy.pages and ", " .. buy.pages or "...") or buy.why
    or #items == 0 and format("Nobody sells \"%s\" with a buyout right now.", buy.text) or "")
end

local function RefreshBuy()
  local there, kind = TP.AtAuction(), Kind()
  local text, on = TP.ScanButton()

  buy.ways:Refresh()
  buy.input.hint:SetText(buy.by == "affix" and "Name of an affix" or "What are you looking for?")
  UI.Enable(buy.search, there)
  buy.scan:SetText(text)
  UI.Enable(buy.scan, on)
  UI.Look(buy.scan, TP.ScannedAt() and "quiet" or "main")

  local affixes = buy.by == "affix"

  -- the menu at the left: kinds of things on one page, kinds of affixes on the other one
  for _, one in ipairs({ { buy.menu, buy.kinds, buy.kind }, { buy.side, buy.sorts, buy.part or "all" } }) do
    one[1].selected = nil

    for _, entry in ipairs(one[2]) do
      if entry[1] == one[3] then
        one[1].selected = entry
      end
    end

    one[1]:Set(one[2])
  end

  UI.Show(buy.menu, not affixes)
  UI.Show(buy.side, affixes)
  UI.Show(buy.lesson, affixes)
  UI.Show(buy.others, affixes and type(_G.BullNecessities) == "table" and type(_G.BullNecessities.AskAffixes) == "function")
  UI.Show(buy.shelf, kind and not affixes)
  UI.Show(buy.vees, kind and affixes)
  UI.Show(buy.found, not kind and buy.text)
  UI.Show(buy.lately, not kind and not buy.text)

  local row = buy.group and buy.row

  UI.Show(buy.square, row)
  UI.Enable(buy.buy, false)
  UI.Enable(buy.ask, false)
  buy.buy:SetText("Buy")

  if kind and affixes then
    RefreshVees(there)
  elseif kind then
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

-- what a walkthrough can point at, and what it wants to know
local function Parts()
  return { scan = buy.scan, kinds = buy.left, filter = { buy.shelf, 4, -2, 516, 50 }, search = { buy.input, buy.search }, affixes = buy.ways.buttons[2],
    input = buy.input, list = buy.box, foot = buy.foot, buy = buy.buy, ask = buy.ask, offer = offer.panel, send = offer.send,
    back = buy.back, kind = buy.kind, by = buy.by, group = buy.group, row = buy.group and buy.row or nil, offering = offer.row,
    scanned = TP.ScannedAt() }
end

TP.Page({
  name = "buy", title = "Buy", line = "Auction house",
  about = "Everything that's for sale, sorted into simple kinds. Affixes don't count here. They have a page of their own.",
  icon = "INV_Misc_Bag_10_Green", place = 3,
  build = BuildBuy,
  refresh = RefreshBuy,
  show = function()
    Turn("item")
    buy.stale = true
  end,
  parts = Parts,
})

TP.Page({
  name = "affixes", title = "V affixes",
  about = "Every affix of rank V, what it does, and what it costs, whatever it's on. The anvil takes it out and puts it on your own gear. Ranks I to IV "
    .. "aren't worth anything, so they don't show up. On a two-handed weapon an affix counts double. With Titan's Grip, the talent or the Echo, an axe, a mace or a sword only "
    .. "counts once, a polearm or a staff still double.",
  icon = "Trade_BlackSmithing", place = 6, same = "buy",
  refresh = RefreshBuy,
  show = function()
    Turn("affix")
    buy.stale = true
    Freshen()
  end,
  parts = Parts,
})

-- A shift-click on an item looks it up here, unless somebody is writing in the chat. On the page for affixes it's about the V on it, and on the
-- other one its affix doesn't count.
hooksecurefunc("ChatEdit_InsertLink", function(link)
  local name = type(link) == "string" and string.match(link, "|h%[(.-)%]|h")

  if not name or not (TP.Shows("buy") or TP.Shows("affixes")) or ChatEdit_GetActiveWindow() then
    return
  end

  local key, affix = TP.Key(link)

  affix = buy.by == "affix" and TP.Affix(affix)

  if buy.by == "affix" and not affix then
    return TP.Tell("There's no affix of rank V on it.", true)
  elseif key and TP.Base(key) ~= key or key and key == tostring(TP.Id(key)) then
    name = GetItemInfo(TP.Id(key)) or name
  end

  if affix then
    return Look(affix.name, nil, affix.key)
  end

  buy.input:SetText(name)
  buy.words = name
  Look(name)
end)

-- the page with nothing but the affixes of your build
local function ShowMine()
  if buy.by == "affix" then
    buy.kind = "affixes"
    PickPart(BUILD)
    TP.Changed()
  end
end

function TP.ShowBuildAffixes()
  TP.Go("affixes")
  ShowMine()
end

-- Straight to the auctions with a V, from another addon: key is "V" and Ebonhold's number for its family. nil: everything that your build is missing.
function TP.BuyAffix(key)
  local affix = key and TP.Affix(key)

  TP.GoHouse("affixes", function()
    if not affix then
      return ShowMine()
    elseif buy.by ~= "affix" then
      return
    end

    buy.kind = "affixes"
    PickPart(nil)
    buy.words = affix.name
    buy.input:SetText(affix.name)

    if TP.AtAuction() then
      Look(affix.name, nil, affix.key)
    else
      -- the list still says what it has cost the last time
      TP.Tell("Go to an auctioneer to buy it. With the Toolbelt's auction house from Ebonhold's shop it opens from here.", true)
    end

    TP.Changed()
  end)
end

-- any other item by its name, for example a glyph
function TP.BuyNamed(name)
  TP.GoHouse("buy", function()
    if buy.by ~= "item" then
      return
    end

    buy.words = name
    buy.input:SetText(name)

    if TP.AtAuction() then
      Look(name)
    else
      TP.Tell("Go to an auctioneer to buy it. With the Toolbelt's auction house from Ebonhold's shop it opens from here.", true)
    end

    TP.Changed()
  end)
end

TP.Lines.affixes = function()
  local all, new, _, _, mine = TP.AffixNews()

  return mine > 0 and format("%s%d|r for your build", UI.GOLD, mine) or (new or 0) > 0 and format("%s%d|r new for you", UI.GREEN, new) or all > 0 and format("%d for sale", all) or "Find one by name"
end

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
