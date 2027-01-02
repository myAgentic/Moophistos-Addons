-- The tab "Give to others" of the affix forge, see PageAnvil.lua: affixes that you know go on gear in your bags that isn't bound to you, several at once, so that somebody else can wear it or learn the affix from it.
-- A click on an affix finds a piece for it, or it goes on the one that you've clicked before. Nothing is put on before the button and its question, and nothing is traded by itself.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Gear = BN.UI, BN.Gear
local find, format, lower = string.find, string.format, string.lower

local ROWS, LINE, LIST, ROW = 17, 21, 11, 20
local TABLE = -121                      -- where the list of affixes begins
local TOP = 5
local MOST = 12                         -- at once, so many names fit into the question
local COLORS = setmetatable({ [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }, { __index = function() return "|cffffffff" end })

local marks = {}                        -- "bag:place:number of the item" -> the affix that goes on it
local ready = {}                        -- the link of a piece that has got its affix here -> true
local chosen                            -- the piece that somebody has clicked, as in marks
local words, lower5 = "", false         -- what somebody searches, and whether ranks below V are shown, too

local function Key(piece)
  return piece.bag .. ":" .. piece.at .. ":" .. piece.id
end

local function Fits(affix, piece)
  for _, place in ipairs(Gear.PLACES) do
    if place[1] == piece.goes then
      return find(place[3], tostring(affix.sort), 1, true) ~= nil
    end
  end

  return false
end

-- is that one on it already, as good as you know it?
local function Has(piece, family)
  return piece.affix == family and (piece.rank or 0) >= (BN.LearnedAffix(family) or 0)
end

-- The gear in your bags that somebody else can have: what has no affix yet comes first, and of that what's worth the least, because it may be destroyed for the affix
local function Pieces()
  local list, here = {}, {}

  for _, piece in ipairs(Gear.Bagged()) do
    if not piece.foreign and Gear.Gives(piece) then
      local key = Key(piece)
      local family = marks[key]

      -- it's on now
      if family and Has(piece, family) then
        marks[key], ready[piece.link] = nil, true
      end

      here[key] = true
      list[#list + 1] = { key = key, worn = piece, link = piece.link, hover = function(tip) tip:SetBagItem(piece.bag, piece.at) end }
    end
  end

  -- what has been moved or is gone
  for key in pairs(marks) do
    marks[key] = here[key] and marks[key] or nil
  end

  chosen = here[chosen or ""] and chosen or nil
  table.sort(list, function(a, b)
    local one, two = a.worn, b.worn

    if (one.affix ~= nil) ~= (two.affix ~= nil) then
      return two.affix ~= nil
    elseif one.quality ~= two.quality then
      return one.quality < two.quality
    elseif one.level ~= two.level then
      return one.level < two.level
    end

    return one.bag * 100 + one.at < two.bag * 100 + two.at
  end)

  return list
end

-- the piece that an affix goes on by itself: one without an affix, and never one that you'd have to give something up for
local function Free(list, affix)
  for _, item in ipairs(list) do
    if not item.worn.affix and not marks[item.key] and Fits(affix, item.worn) then
      return item
    end
  end
end

local function Count()
  local count = 0

  for _ in pairs(marks) do
    count = count + 1
  end

  return count
end

-- frame: where it goes, y: how far down, w and h: how big it is, left: how wide the list of pieces is
function BN.GiveView(frame, y, w, h, left)
  local view = CreateFrame("Frame", nil, frame)
  local wide = w - left - 8

  view:SetPoint("TOPLEFT", 0, y)
  view:SetWidth(w)
  view:SetHeight(h)

  local bags, card = UI.Box(view, 0, 0, left, h), UI.Box(view, left + 8, 0, wide, h)

  UI.Line(bags, "GameFontNormal", 12, -11, left - 24):SetText("In my bags")
  view.pieces = UI.List(bags, 1, -34, left - 2, ROWS, LINE, function(row)
    row.icon = UI.Icon(row, 6, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 29, -4, 158)
    row.kind = UI.Art(row, "Dot", 192, -8, 6, 6)
    row.affix = UI.Line(row, "GameFontHighlightSmall", 203, -4, 115)
    row.dot = UI.Art(row, "Dot", 321, -6, 10, 10, "OVERLAY")
  end, function(row, item)
    local piece, mark = item.worn, marks[item.key] and BN.Affix(marks[item.key])
    local affix = piece.affix and BN.Affix(piece.affix)

    row.icon:SetTexture(piece.icon)
    row.name:SetText(COLORS[piece.quality] .. piece.name .. "|r")
    BN.KindDot(row.kind, (mark or affix or {}).sort)
    MooSkin.Ink(row.affix, (mark or affix) and "ink" or "soft")
    row.affix:SetText(mark and BN.AffixRank(mark.name, BN.LearnedAffix(mark.family)) or affix and BN.AffixRank(affix.name, piece.rank) or BN.Tongue(
      -- "Ring" and not "Ring 1": it isn't on anybody yet
      (string.gsub(Gear.PlaceName(piece.goes) or "", " %d$", ""))))
    UI.Show(row.dot, mark or ready[piece.link])

    -- a ring: that's what goes on. A tick: it's on, and not only by its color.
    row.dot:SetTexture(BN.ART .. (mark and "Ring" or "Tick"))
    MooSkin.Fill(row.dot, mark and "ink" or "good")
  end, function(item)
    chosen = chosen ~= item.key and item.key or nil
  end)
  view.sum = UI.Label(bags, "GameFontHighlightSmall", 12, -400, left - 24)

  view.head = UI.Line(card, "GameFontNormalLarge", 12, -11, wide - 24)
  view.how = UI.Label(card, "GameFontHighlightSmall", 12, -35, wide - 24)
  MooSkin.Ink(view.how, "soft")
  view.how:SetHeight(40)
  view.how:SetJustifyV("TOP")
  view.search = UI.Input(card, 12, -78, 176, 40, "Search affixes", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)
  view.lower = UI.Tick(card, "Lower ranks, too", 200, -79, wide - 210, function(on)
    lower5 = on
    BN.Changed()
  end)
  -- said once, and not on each of them
  view.none = UI.Line(card, "GameFontHighlightSmall", 12, -104, wide - 24)
  MooSkin.Ink(view.none, "soft")
  view.affixes = UI.List(card, 1, TABLE, wide - 2, LIST, ROW, function(row)
    row.kind = UI.Art(row, "Dot", 9, -7, 6, 6)
    row.name = UI.Line(row, "GameFontHighlightSmall", 20, -4, 107)
    row.rank = UI.Line(row, "GameFontHighlightSmall", 129, -4, 24)
    row.what = UI.Line(row, "GameFontHighlightSmall", 156, -4, wide - 182)
  end, function(row, item)
    BN.KindDot(row.kind, item.affix.sort)
    row.name:SetText(item.affix.name)
    MooSkin.Ink(row.name, (item.on or item.goes) and "ink" or "faint")
    row.rank:SetText(item.rank >= TOP and UI.GREEN .. BN.ROMAN[TOP] .. "|r" or BN.ROMAN[item.rank] or item.rank)
    row.what:SetText((item.on and UI.WHITE .. item.on .. "|r, " or "") .. BN.AffixShort(BN.AffixWords(item.affix, item.rank), wide - 182 - (item.on and 48 or 0)))
    MooSkin.Ink(row.what, (item.on or item.goes) and "soft" or "faint")
  end, function(item)
    local family = item.affix.family

    if Gear.Putting() then
      return
    elseif chosen then
      -- the piece that you've clicked, also when it has an affix that's lost then. The question says so.
      marks[chosen] = (marks[chosen] ~= family and (marks[chosen] or Count() < MOST)) and family or nil
      chosen = nil
    elseif item.key then
      marks[item.key] = nil
    elseif item.goes and Count() < MOST then
      marks[item.goes] = family
    else
      BN.Say(item.goes and "That's enough for one time. Enhance these first." or
        "Nothing without an affix fits for this one. Click a piece on the left first, and it goes there, in place of the affix that it has.")
    end
  end)

  local foot = TABLE - LIST * ROW

  view.note = UI.Label(card, "GameFontHighlightSmall", 12, foot - 8, wide - 24)
  MooSkin.Ink(view.note, "soft")
  view.note:SetHeight(44)
  view.note:SetJustifyV("TOP")
  view.trade = UI.Button(card, "", 12, -400, 128, function() Gear.Trade(view.gives) end, "main", 26)
  UI.Tip(view.trade, "Into the trade", "Lays the pieces that you've enhanced here into the open trade, up to six. Nothing is traded until you accept it yourself.")
  view.clear = UI.Button(card, "Start over", wide - 246, -400, 94, function()
    marks, chosen = {}, nil
    BN.Changed()
  end, "quiet", 26)
  view.put = UI.Button(card, "", wide - 146, -400, 136, function() Gear.AskGive(view.list) end, "main", 26)
  UI.Tip(view.put, "Enhance", "All that you've picked, one after the other. It asks first, with all names, what it costs, and which affixes are lost.")

  function view:Refresh()
    local pieces = Pieces()
    local item, on, list, sum = nil, {}, {}, 0

    self.gives = {}

    for _, one in ipairs(pieces) do
      local family = marks[one.key]
      local put = family and Gear.On(family, one.worn)

      item = one.key == chosen and one or item

      if put then
        on[family] = on[family] or one
        list[#list + 1], sum = put, sum + put.affix.cost
      elseif ready[one.link] then
        self.gives[#self.gives + 1] = one.worn
      end
    end

    local affixes, without = {}, 0

    for _, affix in ipairs(BN.Affixes()) do
      local rank = BN.LearnedAffix(affix.family)

      -- the server only lets a class put its own ones on
      if rank and (rank >= TOP or lower5 or on[affix.family]) and BN.AffixFits(affix, BN.class) and (not item or Fits(affix, item.worn) and not Has(item.worn, affix.family)) and (words == "" or find(lower(affix.name ..
        " " .. affix.what), words, 1, true)) then
        local goes = item or Free(pieces, affix)
        local has, class = on[affix.family], BN.AffixClass(affix)
        local learn = type(affix.ranks[rank]) == "table" and tonumber(affix.ranks[rank].extractCost)

        without = without + (not has and not goes and 1 or 0)
        affixes[#affixes + 1] = { affix = affix, rank = rank, key = has and has.key, on = has and has.worn.name, goes = goes and goes.key, tipTitle = affix.name, tip = BN.Kind(affix.sort) .. ". " ..
          BN.AffixWords(affix, rank) .. "." .. (class and "\n\n" .. UI.EMBER .. BN.Speak("Only for the class %s.", BN.Tongue(BN.CLASSES[class] or class)) .. "|r" or "") .. (learn and "\n\n" ..
          BN.Speak("Whoever learns it from the item pays %s, and the item is destroyed.", BN.Money(learn)) or "") }
      end
    end

    table.sort(affixes, function(a, b)
      if a.rank ~= b.rank then
        return a.rank > b.rank
      end

      return a.affix.name < b.affix.name
    end)

    local can, busy = BN.Belt.CanSalvage(), Gear.Putting()
    local trading = TradeFrame and TradeFrame:IsShown()
    local at, of = Gear.Round()

    self.list = list
    self.none:SetText(without == 0 and "" or without == #affixes and "You have no free piece for these." or "You have no free piece for the gray ones.")
    self.pieces.selected = item
    self.pieces:Set(pieces, "Nothing in your bags can go to somebody else with an affix. It has to be rare or better, and not bound to you.")
    self.affixes.selected = nil
    self.affixes:Set(affixes, #BN.Affixes() == 0 and "Ebonhold hasn't told me its affixes yet." or words ~= "" and "Nothing has these words." or item and "You haven't learned an affix that fits here yet." or
      "You don't know an affix at rank V yet.")
    self.sum:SetText(list[1] and BN.Speak("All of it costs %s.", BN.Money(sum)) or "")

    if item then
      self.head:SetText(BN.Speak("What goes on %s?", COLORS[item.worn.quality] .. item.worn.name .. "|r"))
    else
      self.head:SetText("What do you want to share?")
    end

    local old = item and item.worn.affix and BN.Affix(item.worn.affix)

    self.how:SetText(old and UI.EMBER .. BN.Speak("It has %s. Another affix takes its place, and that one is lost.", BN.AffixRank(old.name, item.worn.rank)) .. "|r" or item and
      "Click an affix, and it goes on this piece. Another click on the piece lets go of it." or
      "Click the affixes. Each one gets a piece without an affix, the cheapest first. For another piece click that one first, on the left.")
    self.lower:Set(lower5)
    self.note:SetText(not can and UI.EMBER .. BN.Tongue(Gear.ANVIL) .. "|r" or self.gives[1] and not trading and BN.Tongue("The ones with a tick are ready. Open a trade with somebody, and a button here lays them in.") or
      BN.Tongue("Whoever gets a piece can wear it, or learn the affix from it at an Enchanted Anvil. That destroys the piece."))
    UI.Show(self.trade, trading and self.gives[1])
    self.trade:Words(BN.Speak("Into the trade (%d)", #self.gives))
    UI.Show(self.clear, list[1] and not busy)
    self.put:Words(at and BN.Speak("%d of %d...", at, of) or BN.Speak("Enhance (%d)", #list))
    self.put:Usable(can and not busy and list[1])
  end

  return view
end
