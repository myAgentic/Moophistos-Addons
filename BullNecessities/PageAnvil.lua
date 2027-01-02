-- The affix forge: pick a piece of gear, pick what goes on it, one click. The other tabs have the old gear that you can learn from, all affixes, and gear for somebody else. It opens in the place of Ebonhold's window
-- of the Enchanted Anvil, see Instead.lua, and does the same, with the wishes of your build on top. Also what that one has for legendaries: making them stronger with Marks of Torment.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Gear = BN.UI, BN.Gear
local format, find, lower, floor = string.format, string.find, string.lower, math.floor

local WIDE, HIGH = 780, 556
local INNER, DOWN, TALL = WIDE - 28, -30, 434
local LEFT = 352
local ROWS, LINE, LIST, ROW = 17, 21, 8, 20
local TOP = 5
local LOW = DOWN - TALL - 6             -- where the last row of the page begins
local STRONGEST = 4                     -- the highest step for a legendary: Torment X
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }
-- one with a quality that isn't in here is white, instead of an error (a player's report, January 1, 2027)
setmetatable(COLORS, { __index = function() return "|cffffffff" end })

local page = { name = "anvil", label = "Affix forge", moo = 6, big = { WIDE, HIGH } }
local part = {}
local view, from = "gear", "worn"
local chosen, picked                    -- the piece and the affix that you see
local mine                              -- the affix that you've clicked yourself
local words, unknown = "", false        -- what somebody searches, and whether affixes that you haven't learned are shown, too
local offer                             -- what Ebonhold says about the piece: { key, info, cap }
local asked                             -- the piece that it was asked about

-- Reading

local function Pieces()
  local list = {}

  if from == "bags" then
    for _, piece in ipairs(Gear.Bagged()) do
      list[#list + 1] = { key = piece.bag .. ":" .. piece.at .. ":" .. piece.link, slot = piece.goes, worn = piece, place = Gear.PlaceName(piece.goes) }
    end
  else
    for _, place in ipairs(Gear.PLACES) do
      local piece = Gear.Worn(place[1])

      if piece then
        list[#list + 1] = { key = place[1], slot = place[1], worn = piece, place = place[2] }
      end
    end
  end

  return list
end

local function Fits(affix, slot)
  for _, place in ipairs(Gear.PLACES) do
    if place[1] == slot then
      return find(place[3], tostring(affix.sort), 1, true) ~= nil
    end
  end

  return false
end

-- one affix on the piece that you've picked, for Gear.CanPut and Gear.AskPut
local function One(item, family)
  return item and family and (item.worn.bag and Gear.On(family, item.worn) or Gear.For(family, item.slot)) or nil
end

-- What can go on it. First what your build wants there, then the rest of your build, then what you know at the best rank.
local function Affixes(item, want)
  local list, worn, wishes = {}, BN.WornAffixes(), {}

  for place, family in ipairs(BN.Build() and BN.Build().affixes or {}) do
    wishes[family] = place
  end

  for _, affix in ipairs(item and BN.Affixes() or {}) do
    local rank, on = BN.LearnedAffix(affix.family), worn[affix.family]

    if BN.AffixFits(affix, BN.class) and Fits(affix, item.slot) and (rank or unknown or affix.family == want or affix.family == item.worn.affix) and (words == "" or find(lower(affix.name .. " " ..
      affix.what), words, 1, true)) then
      local here = item.worn.affix == affix.family
      local other = on and not here and (item.worn.bag or on.at ~= item.slot) and on or nil

      list[#list + 1] = { affix = affix, rank = rank, here = here, other = other, wish = wishes[affix.family], order = (affix.family == want and 1000 or 0) + (wishes[affix.family] and 100 or 0) + (rank or 0) * 10,
        tipTitle = affix.name, tip = BN.Kind(affix.sort) .. ". " .. (rank and BN.Speak("You know rank %s: %s.", BN.ROMAN[rank] or rank, BN.AffixWords(affix, rank)) or BN.Tongue("Learn it from old gear that has it.")) ..
        (other and "\n\n" .. UI.EMBER .. BN.Speak("You have it on your %s already.", BN.Tongue(other.slot)) .. "|r" or "") }
    end
  end

  table.sort(list, function(a, b)
    if a.order ~= b.order then
      return a.order > b.order
    end

    return a.affix.name < b.affix.name
  end)

  return list
end

-- Making a legendary stronger

local function Service()
  local service = _G.ExtractionService

  return type(service) == "table" and type(service.RequestLegendaryUpgradeInfo) == "function" and service or nil
end

-- which step an item is on now: the stronger copies have numbers of their own
local function Step(item)
  return floor(item.worn.id / 1000000)
end

-- step: the one that somebody wants to see, or nil for what Ebonhold thinks is the best one for the marks that you have
local function AskOffer(item, step)
  if item and Service() and BN.Belt.CanSalvage() then
    local bag, at = Gear.Spot(item)

    -- the old one stays on the screen until the next one is there
    asked, offer = item.worn.link .. item.key, step and offer or nil
    BN.Call(Service().RequestLegendaryUpgradeInfo, bag, at, step)
  end
end

local function MarkName(id)
  return (GetItemInfo(id)) or BN.Tongue("Mark of Torment")
end

-- What it takes, in the order in which the server does it: marks of that step first, then higher ones. nil when the game's count isn't the server's.
local function Spends(info)
  local base, left, seen, parts = info.tokenId % 1000000, info.needed, 0, {}

  -- only what it asks for, and enough of it: a relic, for example, has no higher ones
  if (GetItemCount(info.tokenId, true) or 0) == info.held and info.held >= info.needed then
    return info.needed .. " " .. MarkName(info.tokenId)
  end

  for step = info.bracket, STRONGEST do
    local id = base + 1000000 * step
    local have = GetItemCount(id, true) or 0
    local take = math.min(left, have)

    seen = seen + have

    if take > 0 then
      parts[#parts + 1], left = take .. " " .. MarkName(id), left - take
    end
  end

  return left == 0 and seen == info.held and table.concat(parts, ", ") or nil
end

local function Upgrade()
  local item, info = part.item, offer and offer.info

  if not item or not info or offer.key ~= item.worn.link .. item.key then
    return
  end

  UI.Ask("Make it stronger?", BN.Speak("%s goes up to %s. That takes %s, and nobody gives them back. Its enchant, its gems and its affix stay.", COLORS[item.worn.quality] .. item.worn.name .. "|r", info.label or "?",
    Spends(info) or BN.Speak("%d of %s or higher ones", info.needed, MarkName(info.tokenId))), "Make it stronger", function()
      if Gear.Still(item) and Service() then
        local bag, at = Gear.Spot(item)

        BN.Call(Service().RequestLegendaryUpgrade, bag, at, info.bracket)
      else
        BN.Say("It isn't where it was any more.")
      end
    end, "Not now", true)
end

-- The page

local function Where(parent)
  return UI.Choice(parent, 8, -7, { { "worn", "What I wear", 110 }, { "bags", "In my bags", 110, "Gear that's rare or better. Affixes don't go on anything else." } }, function() return from end, function(value)
    from, chosen, mine = value, nil, nil
    BN.Changed()
  end, 21)
end

-- what an affix does, in a label with so many lines. It ends at a whole word, and all of it is in the tooltip of the piece that lies above it.
local function Lines(words, wide, lines)
  return BN.AffixShort(words, (wide - 12) * lines)
end

-- a place where the mouse gets the whole text. frame.title and frame.words: what it says
local function Whole(parent, x, y, width, height)
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetPoint("TOPLEFT", x, y)
  frame:SetWidth(width)
  frame:SetHeight(height)
  frame:EnableMouse(true)
  UI.Tip(frame, function(self) return self.title end, function(self) return self.words end)

  return frame
end

local function BuildGear(frame)
  local gear = CreateFrame("Frame", nil, frame)

  part.gear = gear
  gear:SetPoint("TOPLEFT", 0, DOWN)
  gear:SetWidth(INNER)
  gear:SetHeight(TALL)

  local left = UI.Box(gear, 0, 0, LEFT, TALL)

  part.from = Where(left)
  part.pieces = UI.List(left, 1, -34, LEFT - 2, ROWS, LINE, function(row)
    row.icon = UI.Icon(row, 6, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 29, -4, 166)
    row.kind = UI.Art(row, "Dot", 200, -8, 6, 6)
    row.affix = UI.Line(row, "GameFontHighlightSmall", 200, -4, 118)
    row.dot = UI.Art(row, "Dot", 321, -6, 10, 10, "OVERLAY")
  end, function(row, item)
    local piece = item.worn
    local affix = piece.affix and BN.Affix(piece.affix)

    row.icon:SetTexture(piece.icon)
    row.name:SetText((COLORS[piece.quality] or "") .. piece.name .. "|r")
    BN.KindDot(row.kind, affix and affix.sort)
    row.affix:SetPoint("TOPLEFT", affix and 211 or 200, -4)
    row.affix:SetWidth(affix and 107 or 118)
    row.affix:SetText(affix and BN.AffixRank(affix.name, piece.rank) or BN.Tongue(item.place or ""))
    MooSkin.Ink(row.affix, affix and "ink" or "soft")
    UI.Show(row.dot, item.want)

    if item.want then
      local right = piece.affix == item.want and piece.rank >= TOP

      -- a tick when it's right, an open ring when it's still missing: not only by color
      row.dot:SetTexture(BN.ART .. (right and "Tick" or "Ring"))
      MooSkin.Fill(row.dot, right and "good" or "warn")
    end
  end, function(item)
    chosen, mine = item.key, nil
    BN.Changed()
  end)
  part.sum = UI.Label(left, "GameFontHighlightSmall", 12, -400, LEFT - 176)
  MooSkin.Ink(part.sum, "soft")
  -- how much of what you wear is as the build wants it
  part.done = UI.Meter(left, 12, -400, LEFT - 176)
  part.all = UI.Button(left, "", LEFT - 152, -400, 144, function()
    if BN.Build() then
      Gear.AskAll(BN.Build())
    end
  end, "plain", 26)
  UI.Tip(part.all, "Enhance all", "Everything that the build you follow wants, as far as you've learned it at rank V, each on the same piece as in the build. It asks first, with all names and what it costs.")

  local card = UI.Box(gear, LEFT + 8, 0, INNER - LEFT - 8, TALL)
  local wide = INNER - LEFT - 8
  local none = UI.Box(gear, LEFT + 8, 0, wide, TALL)

  -- nothing to pick a piece from
  part.none = none
  none.empty = UI.Empty(none, wide, TALL, page.moo)

  part.card = card
  part.icon = UI.Icon(card, 12, -12, 36)
  part.name = UI.Line(card, "GameFontNormalLarge", 58, -11, wide - 68)
  part.where = UI.Line(card, "GameFontHighlightSmall", 58, -32, wide - 68)
  MooSkin.Ink(part.where, "soft")
  part.has = UI.Label(card, "GameFontHighlightSmall", 12, -56, wide - 24)
  part.has:SetHeight(40)
  part.has:SetJustifyV("TOP")
  part.hasall = Whole(card, 12, -56, wide - 24, 40)
  part.wish = UI.Line(card, "GameFontHighlightSmall", 12, -101, wide - 24)
  part.search = UI.Input(card, 12, -120, 176, 40, "Search affixes", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)
  part.unknown = UI.Tick(card, "Show ones you don't know, too", 200, -121, wide - 210, function(on)
    unknown = on
    BN.Changed()
  end)
  part.affixes = UI.List(card, 1, -146, wide - 2, LIST, ROW, function(row)
    row.kind = UI.Art(row, "Dot", 9, -7, 6, 6)
    row.name = UI.Line(row, "GameFontHighlightSmall", 20, -4, 96)
    -- what your build wants: a tick when it's on something, a ring when it isn't yet
    row.wish = UI.Art(row, "Ring", 118, -5, 10, 10, "OVERLAY")
    row.rank = UI.Line(row, "GameFontHighlightSmall", 133, -4, 24)
    row.what = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 160, -4, wide - 186), "soft")
  end, function(row, item)
    BN.KindDot(row.kind, item.affix.sort)
    UI.Show(row.wish, item.wish)

    if item.wish then
      local on = item.here or item.other

      row.wish:SetTexture(BN.ART .. (on and "Tick" or "Ring"))
      MooSkin.Fill(row.wish, on and "good" or "soft")
    end

    row.name:SetText(item.affix.name)
    row.rank:SetText(item.rank and (item.rank >= TOP and UI.GREEN or "") .. (BN.ROMAN[item.rank] or item.rank) .. (item.rank >= TOP and "|r" or "") or UI.GREY .. "-|r")
    row.what:SetText((item.here and UI.GREEN .. BN.Tongue("on it") .. "|r, " or item.other and UI.EMBER .. BN.Tongue(item.other.slot) .. "|r, " or "") ..
      BN.AffixShort(BN.AffixWords(item.affix, item.rank), wide - 186 - ((item.here or item.other) and 44 or 0)))
  end, function(item)
    mine = item.affix.family
    BN.Changed()
  end)

  local foot = -146 - LIST * ROW

  -- the one that's picked, with its price at the right, above the button that it's for
  part.what = UI.Line(card, "GameFontHighlight", 12, foot - 8, wide - 124)
  part.price = UI.Line(card, "GameFontHighlight", wide - 112, foot - 8, 102, "RIGHT")
  part.note = UI.Label(card, "GameFontHighlightSmall", 12, foot - 26, wide - 24)
  MooSkin.Ink(part.note, "soft")
  part.note:SetHeight(40)
  part.note:SetJustifyV("TOP")
  part.noteall = Whole(card, 12, foot - 8, wide - 24, 58)

  -- only for legendaries and tier sets
  part.stronger = CreateFrame("Frame", nil, card)
  part.stronger:SetPoint("TOPLEFT", 0, foot - 64)
  part.stronger:SetWidth(wide)
  part.stronger:SetHeight(24)
  part.marks = UI.Line(part.stronger, "GameFontHighlightSmall", 12, -5, wide - 214)
  part.less = UI.Button(part.stronger, "<", wide - 194, 0, 20, function() AskOffer(part.item, offer.info.bracket - 1) end, "quiet", 22)
  part.more = UI.Button(part.stronger, ">", wide - 170, 0, 20, function() AskOffer(part.item, offer.info.bracket + 1) end, "quiet", 22)
  part.up = UI.Button(part.stronger, "", wide - 146, 0, 136, Upgrade, "plain", 22)
  UI.Tip(part.up, "Make it stronger", "Legendaries and pieces of a tier set go up in steps, up to Torment X. That takes Marks of Torment. It asks first.")

  part.farm = UI.Button(card, "Where it drops", 12, -400, 90, function() BN.OpenPage("farm", picked and "affix:" .. picked or nil) end, "quiet", 26)
  part.buy = UI.Button(card, "", 106, -400, 96, function() BN.BuyAffix(picked) end, "quiet", 26)
  UI.Tip(part.buy, "Buy", function() return BN.Tongue("Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.") .. (picked and BN.SellerLine(picked) or "") end)
  part.ask = UI.Button(card, "Ask", 206, -400, 46, function() BN.AskAffixes(picked) end, "quiet", 26)
  UI.Tip(part.ask, "Ask for it", "A question in the world chat or to your guild: who can engrave this affix on a BoE of yours? You say how much gold you pay, or you ask for a price.")
  part.put = UI.Button(card, "Enhance", wide - 146, -400, 136, function()
    local one = One(part.item, picked)

    if one then
      Gear.AskPut(one)
    end
  end, "main", 26)
  part.buy:Words(BN.Speak("Buy rank %s", BN.ROMAN[TOP]))
  -- in its place when nothing is left to do on this piece
  part.next = UI.Button(card, "Next piece", wide - 146, -400, 136, function()
    chosen, mine = part.following, nil
  end, "main", 26)
  UI.Tip(part.put, "Enhance", function()
    local one = One(part.item, picked)
    local ok, why = false, "Pick an affix first."

    if one then
      ok, why = Gear.CanPut(one)
    end

    return ok and format("%s goes on your %s. It asks first.", one.affix.name, one.worn.name) or why
  end)
end

function page.build(frame)
  part.views = UI.Choice(frame, 0, 0, { { "gear", "Enhance my gear", 116 }, { "learn", "Learn new affixes", 106, "Gear in your bags with affixes of rank V that you can learn." }, { "known", "Known", 84,
    "All affixes that you've learned, what they do, and what they can go on." }, { "unknown", "Unknown", 92, "All affixes that you're still missing: where they drop, what they cost, and who has them." }, { "others", "Give to others", 104,
    "Puts affixes that you know on gear in your bags that isn't bound to you, several at once. Whoever gets it can wear it, or learn the affix from it." } }, function() return view end, function(value) view = value BN.Changed() end, 22, true)
  part.sell = UI.Button(frame, "", 126, LOW, 118, BN.SellAffixes, "quiet", 22)
  UI.Tip(part.sell, "Sell your V affixes", "All affixes that you know at rank V go up for sale on the player market, with one click. You put one onto the gear of somebody else, as often as you like. You see everything before it goes out.")
  part.asks = UI.Button(frame, "", 0, LOW, 118, function() BN.AskAffixes() end, "quiet", 22)
  UI.Tip(part.asks, "Ask for affixes", "Shows who puts them onto your gear. Or you ask for them: a question in the world chat or to your guild for what your build still needs. You say how much gold you pay, or you ask for a price. You see the line before it goes out.")
  part.theirs = UI.Button(frame, "Ebonhold's window", INNER - 126, LOW, 126, function() BN.Switch.Theirs("anvil") end, "quiet", 22)
  BuildGear(frame)
  part.give = BN.GiveView(frame, DOWN, INNER, TALL, LEFT)

  local box = UI.Box(frame, 0, DOWN, INNER, TALL)

  part.box = box
  part.learn = BN.LearnView(box, INNER, TALL, 16)
  part.list = BN.AffixView(box, INNER, TALL, 16)
end

function page.show(more)
  if more == "learn" or more == "known" or more == "unknown" or more == "gear" or more == "others" then
    view = more
  end

  local service = _G.ExtractionService

  BN.Call(type(service) == "table" and service.RequestLearnedAffixes)
end

local function RefreshGear()
  local build = BN.Build()
  local plan = build and build.class == BN.class and from == "worn" and Gear.Plan(build) or {}
  local list, item, open, wants = Pieces(), nil, 0, 0

  local function Open(one)
    return one.want and not (one.worn.affix == one.want and one.worn.rank >= TOP)
  end

  for _, one in ipairs(list) do
    one.want = plan[one.slot]
    item = one.key == chosen and one or item
    wants = wants + (one.want and 1 or 0)
    open = open + (Open(one) and 1 or 0)
  end

  -- somebody who hasn't clicked anything sees the first one that isn't finished
  for _, one in ipairs(list) do
    item = item or Open(one) and one or nil
  end

  item = item or list[1]
  part.item = item
  part.from:Refresh()
  part.pieces.selected = item
  part.pieces:Set(list, "")

  local ready = build and Gear.Ready(build) or {}

  part.sum:SetText((from == "bags" or not item) and "" or not build and BN.Tongue("Follow a build, and I show what goes where.") or wants == 0 and BN.Tongue("Your build doesn't say which affixes go here.") or open == 0 and UI.GREEN .. BN.Tongue("Everything is as your build wants it.") .. "|r" or "")
  UI.Show(part.done, from == "worn" and build and open > 0)
  part.done:Set((wants - open) / math.max(1, wants), BN.Speak("%d of %d", wants - open, wants), "Your build")
  part.sum:SetWidth(#ready > 0 and from == "worn" and LEFT - 176 or LEFT - 24)
  UI.Show(part.all, from == "worn" and build ~= nil and #ready > 0)
  part.all:Words(BN.Speak("Enhance all (%d)", #ready))
  part.all:Usable(BN.Belt.CanSalvage() and not Gear.Putting())
  UI.Show(part.card, item)
  UI.Show(part.none, not item)

  if not item then
    part.none.empty:Set(from == "worn" and "Nothing on you to enhance." or "Nothing in your bags takes an affix. It has to be rare or better.", from == "worn" and "In my bags" or nil, function()
      from, chosen, mine = "bags", nil, nil
      BN.Changed()
    end)
    return
  end

  local piece, want = item.worn, item.want
  local affix = piece.affix and BN.Affix(piece.affix)

  part.icon:SetTexture(piece.icon)
  part.name:SetText((COLORS[piece.quality] or "") .. piece.name .. "|r")
  part.where:SetText(BN.Speak("%s, item level %d", BN.Tongue(item.place or "?"), piece.level) .. (piece.double and ", " .. UI.GREEN .. BN.Tongue("an affix counts double") .. "|r" or ""))


  local full = affix and BN.AffixRank(affix.name, piece.rank)
  local does = affix and BN.AffixWords(affix, piece.rank)

  part.hasall.title, part.hasall.words = full, does
  UI.Show(part.hasall, affix)
  part.has:SetText(affix and full .. ": " .. Lines(does .. ".", INNER - LEFT - 32 - #full * 2, 3) or piece.foreign and UI.EMBER .. BN.Tongue(
    "It has one of the game's own endings, so no affix goes on it.") .. "|r" or piece.quality < 3 and UI.EMBER .. BN.Tongue("Affixes only go on gear that's rare or better.") .. "|r" or BN.Tongue(
    "It has no affix yet."))

  local wish = want and BN.Affix(want)

  -- right below "It has no affix yet.", or below what the one on it does
  part.wish:SetPoint("TOPLEFT", 12, affix and -101 or -76)

  part.wish:SetText(wish and (piece.affix == want and piece.rank >= TOP and UI.GREEN .. BN.Tongue("That's what your build wants here.") .. "|r" or BN.Speak("Your build wants %s here.", BN.AffixRank(wish.name, TOP))) or "")
  part.unknown:Set(unknown)

  local affixes, here = Affixes(item, want), nil
  -- nothing is left to do on this one
  local done = want ~= nil and not Open(item)

  for _, one in ipairs(affixes) do
    here = one.affix.family == mine and one or here
  end

  done = done and not here

  -- the last line says it then
  if done then
    part.wish:SetText("")
  end

  -- What your build has on this piece, also when it's on already or when you haven't learned it yet
  for _, one in ipairs(affixes) do
    here = here or not done and want and one.affix.family == want and one or nil
  end

  -- Nothing else is offered by itself for a piece that your build has nothing for. Without a build it's the first one that isn't on it already.
  if not here and not done and (not build or from ~= "worn" or words ~= "") then
    for _, one in ipairs(affixes) do
      here = here or not (one.here and piece.rank >= (one.rank or 0)) and one or nil
    end

    here = here or affixes[1]
  end

  picked = here and here.affix.family or nil
  part.affixes.selected = here
  part.affixes:Set(affixes, #BN.Affixes() == 0 and "Ebonhold hasn't told me its affixes yet." or words ~= "" and "Nothing has these words." or "You haven't learned an affix that fits here yet.")

  local one = here and One(item, picked)
  local ok, why = false, nil

  if one then
    ok, why = Gear.CanPut(one)
  end

  -- the affix first, and what's in the way on a line of its own
  local words = here and BN.AffixWords(here.affix, here.rank) .. "."

  part.what:SetText(here and BN.AffixRank(here.affix.name, here.rank) or "")
  -- what's on it already costs nothing, and that's no warning either
  local there = here and here.here and here.rank and piece.rank >= here.rank

  part.price:SetText(one and one.affix.cost and here.rank and not there and BN.Money(one.affix.cost) or "")
  part.noteall.title, part.noteall.words = here and here.affix.name, words
  UI.Show(part.noteall, here)
  part.note:SetText(here and Lines(words, INNER - LEFT - 32, ok and 3 or 2) .. (ok and "" or "\n" .. (there and UI.GREEN or UI.EMBER) .. BN.Tongue(why or "") .. "|r") or done and BN.Tongue("Done. Your build is happy with this one.") or affixes[1] and BN.Tongue("Your build has nothing for this piece. Pick one yourself if you like.") or "")
  part.put:Usable(ok and not Gear.Putting())

  -- the next one with something open, or else just the next one
  local at, following = 1, nil

  for index, other in ipairs(list) do
    at = other == item and index or at
  end

  for step = 1, #list - 1 do
    local other = list[(at + step - 1) % #list + 1]

    following = following or Open(other) and other.key or nil
  end

  part.following = following or list[at % #list + 1].key
  UI.Show(part.put, not done)
  UI.Show(part.next, done and #list > 1)
  part.next:Look(following and "main" or "plain")
  UI.Show(part.farm, here)
  UI.Show(part.buy, here and (here.rank or 0) < TOP)
  UI.Show(part.ask, here and (here.rank or 0) < TOP)
  -- only one golden button: what brings this piece further right now
  local sold = here and not ok and BN.AffixSellers(here.affix.family)[1]

  part.ask:Look(sold and "main" or "quiet")
  part.all:Look((ok or sold or done and following) and "plain" or "main")

  local key = piece.link .. item.key

  -- an epic one can be a part of a tier set
  if asked ~= key and piece.quality >= 4 then
    AskOffer(item)
  end

  local info = offer and offer.key == key and offer.info
  local cap = offer and offer.key == key and offer.cap

  UI.Show(part.stronger, info or cap)
  UI.Show(part.up, info)
  UI.Show(part.less, info and info.bracket > Step(item) + 1)
  UI.Show(part.more, info and info.bracket < (offer.top or STRONGEST))

  if info then
    part.marks:SetText(BN.Speak("%s: %d needed, you have %d", MarkName(info.tokenId), info.needed, info.held))
    MooSkin.Ink(part.marks, info.held >= info.needed and "ink" or "warn")
    part.up:Words(BN.Speak("Up to %s", info.label or "?"))
    part.up:Usable(info.held >= info.needed)
  elseif cap then
    part.marks:SetText(BN.Speak("Item level %d is the end until the next release.", cap))
    MooSkin.Ink(part.marks, "soft")
  end
end

function page.refresh()
  local missing, sells = #BN.MissingAffixes(), BN.AffixesToSell() or 0
  local has = BN.AffixesFromPlayers()

  part.views:Refresh()
  part.views.buttons[3]:Words(BN.Speak("Known (%d)", BN.AffixCount("known")))
  part.views.buttons[4]:Words(BN.Speak("Unknown (%d)", BN.AffixCount("unknown")))
  UI.Show(part.sell, sells > 0)
  part.sell:Words(BN.Speak("Sell mine (%d)", sells))
  part.sell:SetPoint("TOPLEFT", missing > 0 and 126 or 0, LOW)
  UI.Show(part.asks, missing > 0)
  part.asks:Words(has > 0 and BN.Speak("Players have %d", has) or BN.Speak("Ask for affixes (%d)", missing))
  UI.Show(part.gear, view == "gear")
  UI.Show(part.give, view == "others")
  UI.Show(part.box, view ~= "gear" and view ~= "others")
  UI.Show(part.learn, view == "learn")
  UI.Show(part.list, view == "known" or view == "unknown")

  if view == "others" then
    part.give:Refresh()
  elseif view == "gear" then
    RefreshGear()
  else
    part[view == "learn" and "learn" or "list"]:Refresh(view)
  end

  BN.HeadLine(BN.Belt.CanSalvage() and "" or UI.EMBER .. BN.Tongue("Only next to an Enchanted Anvil") .. "|r")
end

page.parts = function() return part end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)

-- The answers about stronger legendaries. They come without the piece that they're for, so it's the one that was asked about last.
BN.Start(function()
  local theirs = _G.ExtractionUI

  if type(theirs) ~= "table" or type(theirs.OnUpgradeInfoReceived) ~= "function" then
    return
  end

  hooksecurefunc(theirs, "OnUpgradeInfoReceived", function(info)
    local service = _G.ExtractionService

    if asked and type(service) == "table" then
      offer = { key = asked, info = type(info) == "table" and tonumber(info.bracket) and tonumber(info.needed) and tonumber(info.held) and tonumber(info.tokenId) and info or nil, cap = tonumber(service.upgradeCap), top =
        tonumber(service.upgradeTop) }
      BN.Changed()
    end
  end)

  if type(theirs.OnUpgradeSuccess) == "function" then
    hooksecurefunc(theirs, "OnUpgradeSuccess", function(id)
      if BN.PageOpen("anvil") then
        BN.Say("%s is yours now.", select(2, GetItemInfo(tonumber(id) or 0)) or BN.Tongue("The stronger one"))
        -- it's another item now
        offer, asked, chosen = nil, nil, from == "worn" and chosen or nil
        Gear.Forget()
        BN.After(0.5, BN.Changed)
      end
    end)
  end

  if type(theirs.OnUpgradeFail) == "function" then
    hooksecurefunc(theirs, "OnUpgradeFail", function(reason)
      if BN.PageOpen("anvil") then
        BN.Say(type(reason) == "string" and reason ~= "" and reason or "That didn't work.")
      end
    end)
  end
end)

for _, event in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY" }) do
  BN.On(event, function()
    if BN.PageOpen("anvil") then
      BN.Changed()
    end
  end)
end

for _, event in ipairs({ "BAG_UPDATE", "TRADE_SHOW", "TRADE_CLOSED", "TRADE_PLAYER_ITEM_CHANGED" }) do
  BN.On(event, function()
    if BN.PageOpen("anvil") and view == "others" then
      BN.Changed()
    end
  end)
end
