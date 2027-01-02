-- Old gear in your bags, and the affix that each piece would teach you. Learning one destroys the item, so it always asks before. It's a part of the Toolbelt's tool Affixes and of the
-- window Affix forge.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Belt = BN.UI, BN.Belt
local format = string.format

local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }
-- one with a quality that isn't in here is white, instead of an error (a player's report, January 1, 2027)
setmetatable(COLORS, { __index = function() return "|cffffffff" end })

local HIGH = 20
local chosen                            -- the piece that somebody has picked: its link and place
local ATONCE = 8                        -- so many pieces are destroyed with one yes, because so many names fit into the question

-- what it costs, and where the gold for it comes from
local function Costs(list)
  local sum, enough, need = Belt.Price(list)
  local have = BN.Money(GetMoney())

  if sum == 0 then
    return ""
  elseif not need then
    return format(" It costs %s.", BN.Money(sum))
  elseif BN.CanPay(sum) then
    return format(" It costs %s. You have %s on hand, the rest comes out of your Warband bank.", BN.Money(sum), have)
  elseif BN.CanPay(need) then
    return format(" It costs %s. You have %s on hand, and your Warband bank has a part of the rest. I'll learn as many as that's enough for.", BN.Money(sum), have)
  end

  return format(enough > 0 and " It costs %s. You have %s on hand, that's enough for %d of them." or " It costs %s. You only have %s on hand.", BN.Money(sum), have, enough)
end

-- "Cinderfall 5" stands everywhere else as "Cinderfall V"
local function Ranked(item)
  return (string.gsub(item.affix, " (%d)$", function(rank) return " " .. (BN.ROMAN[tonumber(rank)] or rank) end))
end

-- the page By the Tomes asks the same way
function BN.AskLearn(list)
  local names, dear = {}, nil

  for index, one in ipairs(list) do
    names[index] = format("%s%s|r teaches you %s", COLORS[one.quality], one.name, Ranked(one))
    dear = dear or one.worth and one.worth > one.cost * 2 and one.worth > 5000000 and one or nil
  end

  UI.Ask({ "learn", #list == 1 and "Learn this affix?" or format("Learn %d affixes?", #list) }, format("%s\n\n%s%s|r%s%s", table.concat(names, "\n"), UI.EMBER, #list == 1 and
    "The item is destroyed for that." or "These items are destroyed for that.", Costs(list), dear and format("\n\n%sAt the auction house %s brings about %s.|r",
    UI.EMBER, dear.name, BN.Money(dear.worth)) or ""), "Destroy and learn", function() Belt.Learn(list) end, "Keep " .. (#list == 1 and "it" or "them"), true)
end

-- the items of the game's equipment sets that you've saved: number -> true
local function Outfits()
  local list = {}

  for index = 1, GetNumEquipmentSets and GetNumEquipmentSets() or 0 do
    local name = GetEquipmentSetInfo(index)

    for _, id in pairs(name and GetEquipmentSetItemIDs(name) or {}) do
      list[tonumber(id) or 0] = true
    end
  end

  return list
end

-- frame: where it goes, w and h: how big that is, rows: how many lines the list has
function BN.LearnView(frame, w, h, rows)
  local view = CreateFrame("Frame", nil, frame)
  local more = w - BN.WIDE              -- a wider one has more room for the names

  rows = rows or 10

  local foot = -50 - rows * HIGH
  local low = more > 0 and 34 - h or foot - 19    -- where the buttons are: in the forge at the same height as those of its other tabs

  view:SetAllPoints()

  for _, one in ipairs({ { "Gear in your bags with an affix", 30, 240 }, { "The affix", 250 + more / 2, 150 }, { "You", 412 + more, 110 }, { "Auction house", 536 + more, 90, "RIGHT" } }) do
    MooSkin.Ink(UI.Line(view, "GameFontHighlightSmall", one[2], -35, one[3], one[4]), "soft"):SetText(one[1])
  end

  view.list = UI.List(view, 1, -50, w - 2, rows, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -2, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, 216 + more / 2)
    row.kind = UI.Art(row, "Dot", 250 + more / 2, -7, 6, 6)
    row.affix = UI.Line(row, "GameFontHighlightSmall", 261 + more / 2, -4, 145 + more / 2)
    row.you = UI.Line(row, "GameFontHighlightSmall", 412 + more, -4, 120)
    row.worth = UI.Line(row, "GameFontHighlightSmall", 536 + more, -4, 90, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.name:SetText(COLORS[item.quality] .. item.name .. "|r")
    BN.KindDot(row.kind, item.sort)
    row.affix:SetText(Ranked(item))
    row.you:SetText(item.word)
    row.worth:SetText(item.worth and BN.Money(item.worth) or UI.GREY .. "-|r")
  end, function(item) chosen = { item.link, item.bag, item.slot } end)
  view.lower = UI.Tick(view, "Show ranks I to IV, too", more > 0 and 12 or w - 212, -9, 200, function(on) BN.opt.lowranks = on end)
  UI.Tip(view.lower, "Show ranks I to IV, too", "Learning destroys the gear, so only rank V is worth it. If you want a lower one anyway, pick it yourself and press \"Learn this one\".")
  -- the one thing that everybody has to read, right above the buttons
  view.warn = UI.Line(view, "GameFontHighlightSmall", w - 280, low + 16, 270)
  view.warn:SetText("Learning destroys the item.")
  view.note = UI.Label(view, "GameFontHighlightSmall", 12, foot - 8, w - 312)
  MooSkin.Ink(view.note, "soft")
  view.one = UI.Button(view, "Learn this one", w - 280, low, 124, function()
    if view.chosen then
      BN.AskLearn({ view.chosen })
    end
  end, "plain", 26)
  view.all = UI.Button(view, "", w - 150, low, 140, function() BN.AskLearn(view.fresh) end, "main", 26)
  UI.Tip(view.all, "Learn all new ones", function()
    return not view.fresh[1] and "Nothing in your bags teaches you something new." or "One piece for every affix of rank V that you don't know yet, for your class. It asks first, with all of their names, so not more than eight at once. "
    .. "Lower ranks are never in it, and what's in one of the game's equipment sets stays."
  end)

  function view:Refresh()
    local list, hidden, lower = {}, 0, BN.opt.lowranks
    local can, busy = Belt.CanSalvage(), Belt.Learning()
    local fresh, here, count = {}, nil, 0
    local sets = Outfits()

    for _, item in ipairs(Belt.Salvage()) do
      if lower or not item.low then
        list[#list + 1] = item
      else
        hidden = hidden + 1
      end
    end

    for _, item in ipairs(list) do
      -- what belongs to one of your outfits is never learned by the big button
      if item.best and item.suits and not sets[item.id] then
        count = count + 1
        fresh[#fresh + 1] = #fresh < ATONCE and item or nil
      end

      item.word = item.best and (item.suits and UI.GREEN .. (item.known > 0 and "better than yours" or "new for you") or UI.GREY .. "another class") .. "|r" or UI.GREY .. (item.fresh and (item.low and
        "a lower rank" or "you have another one") or "you know it") .. "|r"
      item.tipTitle = Ranked(item)
      item.tip = format("%s\n\nLearning it costs %s, and destroys the item.", item.words, BN.Money(item.cost))

      if chosen and chosen[1] == item.link and chosen[2] == item.bag and chosen[3] == item.slot then
        here = item
      end
    end

    self.chosen, self.fresh = here, fresh
    self.list.selected = here
    self.lower:Set(lower)
    self.list:Set(list, hidden > 0 and format("Nothing in your bags has an affix of rank V. %s with a lower rank.", BN.Plural(hidden, "piece")) or "Nothing in your bags has an affix.")
    self.one:Usable(can and not busy and here and here.fresh)
    self.all:Usable(can and not busy and #fresh > 0)
    self.all:Words(busy and (busy.paying and "Getting gold..." or format("%d of %d...", busy.done, #busy.list)) or #fresh > 0 and (count > #fresh and format("Learn the first %d", #fresh) or
      format("Learn all new (%d)", #fresh)) or "Learn all new ones")
    self.note:SetText(can and "After that you can put the affix on other gear, at the anvil." or not Belt.Ready() and "Asking the server what you own..." or
      UI.EMBER .. "You don't have the Portable Affix-Anvil from Ebonhold's shop.|r It also works next to an Enchanted Anvil, while its window is open.")
  end

  return view
end
