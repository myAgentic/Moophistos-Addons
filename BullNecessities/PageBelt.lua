-- The page Toolbelt: a tab for every tool, which opens it in a window of its own, and below that the call board, the vendor, auto loot and salvage.
-- Those four can leave the page and get a window, too, see Tools.lua.

local _, BN = ...

local UI, Belt, Tools = BN.UI, BN.Belt, BN.Tools
local format = string.format

local LEFT, RIGHT = 318, 324            -- how wide the two boxes are
local DOWN, HIGH = -76, 300             -- where they begin, and how high they are
local ROWS, ROW = 10, 20
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33" }

local page = { name = "belt", title = "Toolbelt", plain = "board, vendor, loot", moo = 6, hat = "HatBelt", tip =
  "The books from Ebonhold's shop in one place: call board, mailbox, banks, auctions, forge, affixes, vendor and auto loot. Each can have a window of its own." }

local part = { tools = {}, frames = {} }
local view, shelf = nil, "next"         -- board, vendor, loot or salvage. shelf: which list the vendor shows

Belt.VIEWHIGH = HIGH
local chosen                            -- the piece of gear on the page salvage: its link and place
local affixes = "all"                   -- what the tool Affixes shows: all of them, or learn
local lower = false                     -- and whether gear with ranks below V is on the list. Nobody is ever asked to learn those.

function page.running()
  return Belt.SellsItself() and Belt.Owns("vendor") or Belt.Looting()
end

-- What it opens with: the first tool that you own the book for. The call board's list is the one that's good for everybody.
local function First()
  for _, one in ipairs({ { "callboard", "board" }, { "vendor", "vendor" }, { "loot", "loot" }, { "anvil", "salvage" } }) do
    if Belt.Owns(one[1]) then
      return one[2]
    end
  end

  return "board"
end

local function None()
  for _, tool in ipairs(Tools.LIST) do
    if Belt.Owns(tool[4]) then
      return false
    end
  end

  return Belt.Ready()
end

-- a button that is on or off
local function Switch(parent, words, x, y, width, tip, run)
  local button = UI.Button(parent, words, x, y, width, run, "quiet", 20)

  if tip then
    UI.Tip(button, words, tip)
  end

  return button
end

local function Title(parent, x, y, words)
  local line = UI.Line(parent, "GameFontNormalSmall", x, y, 290)

  line:SetText(words)

  return line
end

local function Note(parent, x, y, width, words)
  local note = UI.Label(parent, "GameFontHighlightSmall", x, y, width)

  note:SetTextColor(0.72, 0.67, 0.74)
  note:SetText(words or "")

  return note
end

-- The two ticks for what's always saved. The vendor's view and the one for auto loot both have them.
local function Saves(parent, x, y, width)
  local saves = {}

  saves.saveown = UI.Tick(parent, "Save Ebonhold's items: Tormented Cloth, leather, tomes", x, y, width, function(on) Belt.SetSave("saveown", on) end)
  saves.saveboard = UI.Tick(parent, "Save materials for contracts: linen, wool, silk, ore", x, y - 18, width, function(on) Belt.SetSave("saveboard", on) end)
  UI.Tip(saves.saveown, "Save Ebonhold's items", "What only exists on Ebonhold is never sold, whatever the rules say, and auto loot picks it up. Gear of a Torment isn't meant by that, it's sold by your rules.")
  UI.Tip(saves.saveboard, "Save materials for contracts", "Cloth, leather, ore, herbs, meat, essences and the like, and whatever a profession contract on the call board has ever asked for. It's never sold, "
    .. "whatever the rules say, and auto loot picks it up.")

  function saves:Refresh()
    self.saveown:Set(BN.opt.saveown)
    self.saveboard:Set(BN.opt.saveboard)
  end

  return saves
end

-- The vendor

local function Icon(row)
  row.icon = UI.Icon(row, 6, -2, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, 178)
end

local function BuildVendor(frame)
  local left, right = UI.Box(frame, 0, 0, LEFT, HIGH), UI.Box(frame, LEFT + 10, 0, RIGHT, HIGH)
  local vendor = { presets = {}, rules = {} }

  part.vendor = vendor
  Title(left, 12, -9, "What gets sold")

  local x = 12

  for index, preset in ipairs(Belt.PRESETS) do
    local wide = ({ 72, 108, 106 })[index]

    vendor.presets[index] = Switch(left, preset[1], x, -25, wide, preset[2], function() Belt.UsePreset(preset) end)
    x = x + wide + 4
  end

  Title(left, 12, -52, "Or choose yourself: quality")

  for index, one in ipairs(Belt.QUALITIES) do
    vendor.rules[one[1]] = Switch(left, COLORS[one[3]] .. one[2] .. "|r", 12 + (index - 1) * 74, -68, 70, index == 1 and "Junk. It's sold whatever it is." or
      "Only things of the kinds that are on below.", function() Belt.SetRule(one[1], not Belt.Rule(one[1])) end)
  end

  Title(left, 12, -95, "and what it is")

  for index, one in ipairs(Belt.TYPES) do
    vendor.rules[one[1]] = Switch(left, one[2], 12 + (index - 1) % 4 * 74, -111 - math.floor((index - 1) / 4) * 23, 70, nil, function() Belt.SetRule(one[1], not Belt.Rule(one[1])) end)
  end

  vendor.sells = UI.Tick(left, "Sell by itself between fights", 12, -161, 290, function(on) Belt.SetSelling(on) end)
  UI.Tip(vendor.sells, "Sell by itself between fights", "When eight things have come together, or when your bags are nearly full, what's on the list at the right is sold after a fight. You see it four seconds "
    .. "before, with a No. What's on Never stays.")
  vendor.repairs = UI.Tick(left, "Repair by itself when a fight ends", 12, -178, 290, function(on) Belt.SetRule("vendorAutoRepair", on) end)
  vendor.saves = Saves(left, 12, -200, 294)
  vendor.savegood = UI.Tick(left, "Save good gear: upgrades, new V affixes, dear things", 12, -236, 294, function(on) Belt.SetSave("savegood", on) end)
  UI.Tip(vendor.savegood, "Save good gear", "Never sold, whatever the rules say: for every place on your body the best thing in your bags that beats what you wear, one piece for every affix V that you don't know yet or that "
    .. "your build wants, and what the auction house pays three times as much for, from 100 gold on. The list Never says which is which.")
  vendor.note = Note(left, 12, -259, LEFT - 24)
  vendor.epics = UI.Button(left, "Switch it off", LEFT - 100, -274, 90, function() Belt.SetRule("sellEverything", false) end, "danger", 20)

  vendor.shelves = UI.Choice(right, 10, -8, { { "next", "Would be sold", 96, "Everything in your bags that your rules sell right now." }, { "never", "Never", 72,
    "These are never sold, whatever the rules say. A click takes one off." }, { "always", "Always", 72, "These are sold every time, whatever the rules say. A click takes one off." } },
    function() return shelf end, function(value) shelf = value end)
  vendor.list = UI.List(right, 1, -34, RIGHT - 2, ROWS - 1, ROW, function(row)
    Icon(row)
    row.word = UI.Line(row, "GameFontHighlightSmall", 206, -4, 102, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.name:SetText(COLORS[item.quality or 1] .. item.name .. "|r" .. ((item.count or 1) > 1 and " x" .. item.count or ""))
    row.word:SetText(item.word)
  end, function(item, which)
    if shelf ~= "next" then
      Belt.Put(item.id, nil)
    elseif which == "RightButton" then
      Belt.Put(item.id, "always")
    else
      Belt.Put(item.id, "never")
    end
  end)
  vendor.hint = UI.Line(right, "GameFontHighlightSmall", 12, -220, RIGHT - 24)
  vendor.hint:SetTextColor(0.72, 0.67, 0.74)
  vendor.sum = UI.Line(right, "GameFontHighlight", 12, -243, RIGHT - 24)
  vendor.sell = UI.Button(right, "Sell now", 10, -266, 104, Belt.Sell, "main", 24)
  vendor.repair = UI.Button(right, "Repair", 120, -266, 104, Belt.Repair, "plain", 24)
  vendor.open = UI.Button(right, "Merchant", 230, -266, 84, function() Belt.Use("vendor") end, "quiet", 24)
  UI.Tip(vendor.sell, "Sell now", "Sells everything on the list. Any vendor's buyback tab still has the last twelve things.")
  UI.Tip(vendor.repair, "Repair", "Repairs everything that you carry, at the full price. Without the book it works while a merchant who repairs is open.")
  UI.Tip(vendor.open, "Merchant", "Opens a merchant right here: buy, sell by hand, buy back, repair.")
end

local function RefreshVendor()
  local vendor = part.vendor
  local mine, can = Belt.Owns("vendor"), Belt.CanSell()

  for index, preset in ipairs(Belt.PRESETS) do
    vendor.presets[index]:Look(Belt.IsPreset(preset) and "on" or "quiet")
  end

  for name, button in pairs(vendor.rules) do
    button:Look(Belt.Rule(name) and "on" or "quiet")
  end

  -- the color of a quality can't be read on a button that's on
  for _, one in ipairs(Belt.QUALITIES) do
    vendor.rules[one[1]]:Words(Belt.Rule(one[1]) and one[2] or COLORS[one[3]] .. one[2] .. "|r")
  end

  vendor.saves:Refresh()
  vendor.savegood:Set(BN.opt.savegood)
  vendor.sells:Set(mine and Belt.SellsItself())
  vendor.repairs:Set(mine and Belt.Rule("vendorAutoRepair"))
  -- what needs the book is gray without it
  vendor.sells:Usable(mine)
  vendor.repairs:Usable(mine)
  vendor.shelves:Refresh()
  vendor.shelves.buttons[2]:Words(format("Never (%d)", #Belt.Listed("never")))
  vendor.shelves.buttons[3]:Words(format("Always (%d)", #Belt.Listed("always")))

  local items, places, sum = Belt.Selling()

  if shelf ~= "next" then
    items = Belt.Listed(shelf)
  end

  local saved = 0

  for _, item in ipairs(shelf ~= "always" and Belt.Listed("never") or {}) do
    saved = saved + (Belt.IsSaved(item.id) and 1 or 0)
  end

  for _, item in ipairs(shelf == "never" and items or {}) do
    local why = Belt.WhySaved(item.id)

    item.word = why and ((BN.db.saved[item.id] == "own" or BN.db.saved[item.id] == "board") and UI.GREY or UI.GOLD) .. why .. "|r" or ""
    item.tipTitle, item.tip = item.name, "Click to take it off this list."
  end

  for _, item in ipairs(shelf ~= "never" and items or {}) do
    local worth = shelf == "next" and item.quality > 0 and BN.Worth(item.link)

    -- somebody may pay a lot more for it
    if worth and worth * item.count > item.value * 3 and worth * item.count > 500000 then
      item.word = UI.EMBER .. "auction " .. BN.Money(worth * item.count) .. "|r"
    else
      item.word = item.value and BN.Money(item.value) or ""
    end

    item.tipTitle = item.name
    item.tip = shelf ~= "next" and "Click to take it off this list." or (worth and format("At the auction house it brings about %s.\n\n", BN.Money(worth * item.count)) or "") ..
      "Click: never sell it.\nRight-click: always sell it."
  end

  vendor.list:Set(items, shelf == "next" and (saved > 0 and format("Nothing left to sell. %s saved, see Never.", BN.Plural(saved, "thing is", "things are")) or "Nothing in your bags fits your rules.") or
    shelf == "never" and "Nothing yet. Click something on the list \"Would be sold\"." or
    "Nothing yet. Right-click something on the list \"Would be sold\".")
  -- what the server has refused once it never takes again
  local taken = places > 0 and Belt.Taken() or 0

  vendor.hint:SetText(shelf == "next" and "Click: never sell it. Right-click: always sell it." or "Click: take it off this list.")
  UI.Show(vendor.hint, #items > 0)
  vendor.sum:SetText(shelf == "next" and places > 0 and (can and taken == 0 and UI.EMBER .. "The server doesn't take these. Sell them by hand.|r" or BN.Speak("%s for %s", BN.Tongue(BN.Plural(places, "thing")),
    BN.Money(sum))) or "")

  local good, cost = Belt.Gear()
  local all = Belt.Rule("sellEverything")

  vendor.sell:Usable(can and taken > 0)
  vendor.repair:Usable(Belt.CanRepair())
  vendor.open:Usable(mine)
  UI.Show(vendor.epics, all)
  vendor.note:SetText(all and UI.EMBER .. "\"Sell EVERYTHING\" is on in Ebonhold's merchant window.|r Epics go, too." or (good and format("Your gear is at %d%%.%s ", good, cost > 0 and " A repair costs " ..
    BN.Money(cost) .. "." or "") or "") .. (mine and "Epics are never sold." or not Belt.Ready() and "Asking the server what you own..." or
    UI.EMBER .. "No Vendor book.|r Your rules work at every merchant, with \"Sell now\"."))
end

-- Auto loot

local ACTIONS = { { Belt.LEAVE, "Leave", "It stays on the corpse, and you can loot it by hand." }, { Belt.TAKE, "Take", "It goes into your bags." }, { Belt.DUST, "Disenchant",
  "Weapons and armor that aren't better than what you wear become dust in your bags. You need Enchanting for that. What can't be disenchanted goes into your bags." }, { Belt.DESTROY, "Destroy",
  "It's gone, and never comes into your bags. That never happens to quest items and to things that bind when they're picked up. Gray and white things that you loot by hand are destroyed, too." } }

-- from white up it asks, because nobody gets that back
local function Destroy(one)
  if one[1] == 0 or Belt.Action(one[1]) == Belt.DESTROY then
    Belt.SetAction(one[1], Belt.DESTROY)
    return
  end

  UI.Ask(format("Destroy %s gear from now on?", string.lower(one[2])), "It's gone before you've seen it, with its affix. Only what binds when it's picked up still comes into your bags." .. (one[1] == 1 and
    "\n\nWhite things that you loot by hand are destroyed, too." or ""), "Destroy it", function() Belt.SetAction(one[1], Belt.DESTROY) end, "Keep it", true)
end

local function BuildLoot(frame)
  local left, right = UI.Box(frame, 0, 0, LEFT + 40, HIGH), UI.Box(frame, LEFT + 50, 0, RIGHT - 40, HIGH)
  local loot = { presets = {}, grid = {}, kinds = {} }

  part.loot = loot
  loot.on = UI.Tick(left, "Loot everything that dies around me", 12, -9, 300, function(on)
    -- the server's answer is what counts
    Belt.SetLooting(on)
  end)
  UI.Tip(loot.on, "Loot everything that dies around me", "Scavenger's Eye picks up what your group and you have killed near you. Gold and quest items always come along.")

  local x = 12

  for index, preset in ipairs(Belt.LOOTS) do
    local wide = ({ 104, 104, 112 })[index]

    loot.presets[index] = Switch(left, preset[1], x, -36, wide, preset[2], function() Belt.UseLoot(preset) end)
    x = x + wide + 4
  end

  Title(left, 12, -68, "Or choose for each quality of gear")

  for index, one in ipairs(Belt.LOOTED) do
    local y = -88 - (index - 1) * 26

    UI.Line(left, "GameFontHighlightSmall", 14, y - 4, 62):SetText(COLORS[one[1]] .. one[2] .. "|r")
    loot.grid[one[1]] = {}

    -- the one that can't be undone stands apart
    for place, action in ipairs(ACTIONS) do
      loot.grid[one[1]][action[1]] = Switch(left, action[2], action[1] == Belt.DESTROY and 288 or 76 + (place - 1) * 67, y, action[1] == Belt.DESTROY and 60 or 64, action[3], function()
        if action[1] == Belt.DESTROY then
          Destroy(one)
        else
          Belt.SetAction(one[1], action[1])
        end
      end)
    end
  end

  loot.note = Note(left, 12, -252, LEFT + 16)
  Title(right, 12, -10, "Which kinds of things")

  for index, one in ipairs(Belt.KINDS) do
    loot.kinds[one[1]] = UI.Tick(right, one[2], 12 + (index - 1) % 2 * 134, -30 - math.floor((index - 1) / 2) * 22, 126, function(on) Belt.SetTakes(one[1], on) end)
  end

  loot.saves = Saves(right, 12, -170, 266)
  loot.fix = UI.Button(right, "Pick those up, too", 12, -210, 150, Belt.TakeSaved, "main", 21)
  UI.Tip(loot.fix, "Pick those up, too", "Ebonhold's auto loot only knows kinds of things, not single ones. This turns on the kinds that hold what you want to save: trade goods, and for Ebonhold's items recipes and "
    .. "other things, too. What you don't want of those is sold by the vendor's rules.")
  loot.kindnote = Note(right, 12, -212, RIGHT - 64)
end

local function RefreshLoot()
  local loot, mine = part.loot, Belt.Owns("loot")

  loot.on:Set(Belt.Looting())
  loot.on:Usable(mine)

  for index, preset in ipairs(Belt.LOOTS) do
    loot.presets[index]:Look(mine and Belt.IsLoot(preset) and "on" or "quiet")
    loot.presets[index]:Usable(mine)
  end

  for quality, row in pairs(loot.grid) do
    for action, button in pairs(row) do
      button:Look(mine and Belt.Action(quality) == action and (action == Belt.DESTROY and "danger" or "on") or "quiet")
      button:Usable(mine)

      if action == Belt.DESTROY then
        button:Words(mine and Belt.Action(quality) ~= action and UI.EMBER .. "Destroy|r" or "Destroy")
      end
    end
  end

  for kind, tick in pairs(loot.kinds) do
    tick:Set(mine and Belt.Takes(kind))
    tick:Usable(mine)
  end

  local lacks = mine and Belt.LacksSaved()

  loot.saves:Refresh()
  UI.Show(loot.fix, lacks)
  loot.kindnote:ClearAllPoints()
  loot.kindnote:SetPoint("TOPLEFT", 12, lacks and -238 or -214)
  loot.kindnote:SetText(lacks and UI.EMBER .. "Right now some of that stays on the corpse.|r" or
    "Without a tick a kind stays on the corpse, only \"Destroy\" still counts for it. In a group only what's yours is picked up.")
  loot.note:SetText(mine and (Belt.Looting() and "This is for gear. Other things go by their kind, at the right, and gray ones by the first row." or UI.EMBER ..
    "Auto loot is off.|r The tick at the top switches it on.") or not Belt.Ready() and "Asking the server what you own..." or UI.EMBER .. "You don't have the book Scavenger's Eye from Ebonhold's shop.|r " ..
    "It loots all corpses around you.")
end

-- Salvage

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

-- the page By the Tomes asks the same way
function BN.AskLearn(list)
  local names, dear = {}, nil

  for index, one in ipairs(list) do
    names[index] = format("%s%s|r teaches you %s", COLORS[one.quality], one.name, one.affix)
    dear = dear or one.worth and one.worth > one.cost * 2 and one.worth > 5000000 and one or nil
  end

  UI.Ask(#list == 1 and "Learn this affix?" or format("Learn %d affixes?", #list), format("%s\n\n%s%s|r%s%s", table.concat(names, "\n"), UI.EMBER, #list == 1 and
    "The item is destroyed for that." or "These items are destroyed for that.", Costs(list), dear and format("\n\n%sAt the auction house %s brings about %s.|r",
    UI.EMBER, dear.name, BN.Money(dear.worth)) or ""), "Destroy and learn", function() Belt.Learn(list) end, "Keep " .. (#list == 1 and "it" or "them"), true)
end

local function BuildSalvage(frame)
  local whole = UI.Box(frame, 0, 0, BN.WIDE, HIGH)
  local salvage = {}

  part.salvage = salvage
  salvage.choice = UI.Choice(whole, 8, -7, { { "all", "All affixes", 110, "Every affix that your class can have, what it does, and how good you know it." }, { "learn", "Learn from old gear", 150,
    "Gear in your bags with affixes of rank V that you can learn." } }, function() return affixes end, function(value) affixes = value end, 21, true)
  salvage.view = BN.AffixView(whole, BN.WIDE, HIGH)

  local box = CreateFrame("Frame", nil, whole)

  salvage.learn = box
  box:SetAllPoints()

  for _, one in ipairs({ { "Gear in your bags with an affix", 30, 240 }, { "The affix", 250, 150 }, { "You", 412, 110 }, { "Auction house", 536, 90, "RIGHT" } }) do
    local head = UI.Line(box, "GameFontNormalSmall", one[2], -35, one[3], one[4])

    head:SetText(one[1])
  end

  salvage.list = UI.List(box, 1, -50, BN.WIDE - 2, 10, 20, function(row)
    row.icon = UI.Icon(row, 6, -2, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, 216)
    row.affix = UI.Line(row, "GameFontHighlightSmall", 250, -4, 156)
    row.you = UI.Line(row, "GameFontHighlightSmall", 412, -4, 120)
    row.worth = UI.Line(row, "GameFontHighlightSmall", 536, -4, 90, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.name:SetText(COLORS[item.quality] .. item.name .. "|r")
    row.affix:SetText(item.sort and BN.Kind(item.sort, item.affix) or item.affix)
    row.you:SetText(item.word)
    row.worth:SetText(item.worth and BN.Money(item.worth) or UI.GREY .. "?|r")
  end, function(item) chosen = { item.link, item.bag, item.slot } end)
  salvage.lower = UI.Tick(box, "Show ranks I to IV, too", 440, -9, 200, function(on) lower = on end)
  UI.Tip(salvage.lower, "Show ranks I to IV, too", "Learning destroys the gear, so only rank V is worth it. If you want a lower one anyway, pick it yourself and press \"Learn this one\".")
  salvage.note = Note(box, 12, -258, 340)
  salvage.one = UI.Button(box, "Learn this one", 372, -264, 124, function()
    if salvage.chosen then
      BN.AskLearn({ salvage.chosen })
    end
  end, "plain", 26)
  salvage.all = UI.Button(box, "", 502, -264, 140, function() BN.AskLearn(salvage.fresh) end, "main", 26)
  UI.Tip(salvage.all, "Learn all new ones", "One piece for every affix of rank V that you don't know yet, for your class. It asks first, with all of their names, so not more than eight at once. "
    .. "Lower ranks are never in it, and what's in one of the game's equipment sets stays.")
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

local function RefreshSalvage()
  part.salvage.choice:Refresh()
  UI.Show(part.salvage.view, affixes == "all")
  UI.Show(part.salvage.learn, affixes == "learn")

  if affixes == "all" then
    part.salvage.view:Refresh()
    return
  end

  local salvage, list, hidden = part.salvage, {}, 0
  local can, busy = Belt.CanSalvage(), Belt.Learning()
  local fresh, here, more = {}, nil, 0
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
      more = more + 1
      fresh[#fresh + 1] = #fresh < ATONCE and item or nil
    end

    item.word = item.best and (item.suits and UI.GREEN .. (item.known > 0 and "better than yours" or "new for you") or UI.GREY .. "another class") .. "|r" or UI.GREY .. (item.fresh and (item.low and
      "a lower rank" or "you have another one") or "you know it") .. "|r"
    item.tipTitle = item.affix
    item.tip = format("%s\n\nLearning it costs %s, and destroys the item.", item.words, BN.Money(item.cost))

    if chosen and chosen[1] == item.link and chosen[2] == item.bag and chosen[3] == item.slot then
      here = item
    end
  end

  salvage.chosen, salvage.fresh = here, fresh
  salvage.list.selected = here
  salvage.lower:Set(lower)
  salvage.list:Set(list, hidden > 0 and format("Nothing in your bags has an affix of rank V. %s with a lower rank.", BN.Plural(hidden, "piece")) or "Nothing in your bags has an affix.")
  salvage.one:Usable(can and not busy and here and here.fresh)
  salvage.all:Usable(can and not busy and #fresh > 0)
  salvage.all:Words(busy and (busy.paying and "Getting gold..." or format("%d of %d...", busy.done, #busy.list)) or #fresh > 0 and (more > #fresh and format("Learn the first %d", #fresh) or format("Learn all new (%d)", #fresh)) or "Nothing new")
  salvage.note:SetText(can and "Learning destroys the item. After that you can put the affix on other gear, at the anvil." or not Belt.Ready() and "Asking the server what you own..." or
    UI.EMBER .. "You don't have the Portable Affix-Anvil from Ebonhold's shop.|r It also works next to an Enchanted Anvil, while its window is open.")
end

local BUILD = { board = BN.BuildBoardView, vendor = BuildVendor, loot = BuildLoot, salvage = BuildSalvage }
local TITLES = { board = "The call board", vendor = "The vendor: what gets sold", loot = "Auto loot: what gets picked up", salvage = "Affixes" }
local REFRESH = { board = BN.DrawBoardView, vendor = RefreshVendor, loot = RefreshLoot, salvage = RefreshSalvage }

-- a view with its frame, which it gets when it's needed for the first time
local function Frame(name)
  if not part.frames[name] then
    local frame = CreateFrame("Frame", nil, page.frame or UIParent)

    frame:SetWidth(BN.WIDE)
    frame:SetHeight(HIGH)
    frame:Hide()
    part.frames[name] = frame
    BUILD[name](frame)
  end

  return part.frames[name]
end

-- Puts a view into a window, or back into the page when there's none
function Belt.TakeView(name, window)
  local frame = Frame(name)
  local home = window or page.frame

  frame:ClearAllPoints()

  if home then
    frame:SetParent(home)
    frame:SetPoint("TOPLEFT", home, "TOPLEFT", window and 10 or 0, window and -42 or DOWN)
  end

  UI.Show(frame, window)
end

function Belt.DrawView(name)
  REFRESH[name]()
end

function page.build(frame)
  local wide, count = 70, #Tools.LIST

  for index, tool in ipairs(Tools.LIST) do
    -- four of them are right here on the page, the others have their windows elsewhere
    local tab = Tools.Tab(frame, tool, (index - 1) * (BN.WIDE - wide) / (count - 1), 0, wide, 40, 18, tool.view and { run = function() view = tool.view end,
      on = function() return view == tool.view end } or nil)

    tab.label:ClearAllPoints()
    tab.label:SetPoint("TOPLEFT", 1, -25)
    tab.label:SetWidth(wide - 2)
    tab:Words(tool[2])
    part.tools[index] = tab
  end

  part.title = UI.Line(frame, "GameFontNormal", 2, -54, 300)
  part.out = UI.Button(frame, "Its own window", 308, -48, 114, function()
    if Tools.ViewIsOut(view) then
      Belt.TakeView(view, nil)
    end

    Tools.OpenView(view)
  end, "quiet", 22)
  UI.Tip(part.out, "Its own window", "Puts this into a window of its own, which you can drag anywhere. Several can be open at once.")
  part.bar = UI.Tick(frame, "Show all tools in a small bar", 434, -50, 218, function(on) Tools.SetBar(on) end)
  UI.Tip(part.bar, "Show all tools in a small bar", "It stays on the screen, with a tab for every tool. You can drag it anywhere, and /bull tools brings it back.")
  part.away = UI.Box(frame, 0, DOWN, BN.WIDE, HIGH, 0.5)
  UI.Line(part.away, "GameFontHighlight", 0, -110, BN.WIDE, "CENTER"):SetText("This one is open in its own window.")
  UI.Button(part.away, "Bring it back here", BN.WIDE / 2 - 80, -138, 160, function()
    _G["BullNecessitiesTool" .. view]:Hide()
  end, "main", 26)
end

function page.refresh()
  view = view or First()

  local out = Tools.ViewIsOut(view)

  for _, tab in ipairs(part.tools) do
    tab:Draw()
  end

  for name, frame in pairs(part.frames) do
    if not Tools.ViewIsOut(name) then
      UI.Show(frame, name == view)
    end
  end

  if not out then
    local frame = Frame(view)

    -- built by its window before this page was there
    if frame:GetParent() ~= page.frame then
      Belt.TakeView(view, nil)
    end

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", page.frame, "TOPLEFT", 0, DOWN)
    frame:Show()
    REFRESH[view]()
  end

  UI.Show(part.away, out)
  part.title:SetText(TITLES[view])
  part.bar:Set(Tools.BarIsOn())
  BN.HeadLine(Belt.Looting() and "Auto loot is on" or None() and "You have none of the shop's books yet" or "")
end

-- more: which of them to show
function page.show(more)
  view = BUILD[more or ""] and more or view
  affixes = more == "salvage" and "learn" or affixes
  Belt.Ask()
end

BN.Page(page)
