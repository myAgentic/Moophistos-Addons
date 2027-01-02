-- The page Toolbelt: a tab for every tool, which opens it in a window of its own, and below that the call board, the vendor, auto loot and salvage.
-- Those four can leave the page and get a window, too, see Tools.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Belt, Tools, Skin = BN.UI, BN.Belt, BN.Tools, MooSkin
local format = string.format

local LEFT, RIGHT = 318, 324            -- how wide the two boxes are
local DOWN, HIGH = -76, 300             -- where they begin, and how high they are
local ROWS, ROW = 10, 20
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }
-- one with a quality that isn't in here is white, instead of an error (a player's report, January 1, 2027)
setmetatable(COLORS, { __index = function() return "|cffffffff" end })

local page = { name = "belt", title = "Toolbelt", plain = "board, vendor, loot", moo = 6, hat = "HatBelt", tip =
  "The books from Ebonhold's shop in one place: call board, mailbox, banks, auctions, forge, affixes, vendor and auto loot. Each can have a window of its own." }

local part = { tools = {}, frames = {} }
local view, shelf = nil, "next"         -- board, vendor, loot or salvage. shelf: which list the vendor shows
local myrules = false                   -- "My rules" was clicked, also while they're still the same as a ready one
local side = "goes"                     -- the vendor's box at the left: what goes, or what stays

Belt.VIEWHIGH = HIGH
local affixes = "known"                 -- what the tool Affixes shows: known, unknown, or learn
-- when the vendor sells by itself, and how long the bar runs before that
local WHEN = { { 1, "from 1 thing on" }, { 3, "from 3 things on" }, { 5, "from 5 things on" }, { 8, "from 8 things on" }, { 12, "from 12 things on" }, { 20, "from 20 things on" }, { "full", "bags nearly full" } }
local WAIT = { { 0, "at once" }, { 1, "after 1 s" }, { 2, "after 2 s" }, { 3, "after 3 s" }, { 4, "after 4 s" }, { 6, "after 6 s" }, { 8, "after 8 s" }, { 10, "after 10 s" } }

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

  Skin.Ink(note, "soft")
  note:SetText(words or "")

  return note
end

-- The two ticks for what's always saved. The vendor's view and the one for auto loot both have them.
local function Saves(parent, x, y, width)
  local saves = {}

  saves.saveown = UI.Tick(parent, "Save Ebonhold's items: Tormented Cloth, leather, tomes", x, y, width, function(on) Belt.SetSave("saveown", on) end)
  saves.saveboard = UI.Tick(parent, "Save materials", x, y - 24, 112, function(on) Belt.SetSave("saveboard", on) end)
  saves.which = UI.Drop(parent, x + 114, y - 24, width - 114, { { "all", "all of them: linen, wool, ore" }, { "needed", "only what something needs" } }, function() return BN.opt.savemats end, function(value)
    BN.opt.savemats = value
    Belt.KeepSaved()
    BN.Changed()
  end, 18)
  UI.Tip(saves.which, "Which materials", "All of them, or only those that something is known to need: a profession contract on the call board, something that's made for one, like bolts and bars, or a recipe of yours that isn't gray. "
    .. "The others go by your rules then. The tooltip of each one says who needs it.")
  UI.Tip(saves.saveown, "Save Ebonhold's items", "What only exists on Ebonhold is never sold, whatever the rules say, and auto loot picks it up. Gear of a Torment isn't meant by that, it's sold by your rules. Tomes go when you've ticked \"Tomes and recipes\" for the vendor.")
  UI.Tip(saves.saveboard, "Save materials", "Cloth, leather, ore, herbs, meat, essences and the like, and whatever a profession contract on the call board has ever asked for. It's never sold, "
    .. "whatever the rules say, and auto loot picks it up.")

  function saves:Refresh()
    self.saveown:Set(BN.opt.saveown)
    self.saveboard:Set(BN.opt.saveboard)
    self.which:Refresh()
    self.which:Usable(BN.opt.saveboard)
  end

  return saves
end

-- The vendor

local function Icon(row)
  row.icon = UI.Icon(row, 6, -2, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, 178)
end

-- a hairline between two groups, instead of a box around each
local function Hair(parent, y, width)
  local line = parent:CreateTexture(nil, "BORDER")

  line:SetPoint("TOPLEFT", 12, y)
  line:SetWidth(width)
  line:SetHeight(1)
  Skin.Hair(line, true)

  return Skin.Fill(line, "line")
end

-- one of the two sides of the box at the left: what goes, and what never does
local function Side(box)
  local side = CreateFrame("Frame", nil, box)

  side:SetAllPoints()

  return side
end

local function BuildVendor(frame)
  local left, right = UI.Box(frame, 0, 0, LEFT, HIGH), UI.Box(frame, LEFT + 10, 0, RIGHT, HIGH)
  local goes, stays = Side(left), Side(left)
  local wide = LEFT - 26
  local vendor = { presets = {}, rules = {}, goes = goes, stays = stays }

  part.vendor = vendor
  vendor.sides = UI.Choice(left, 8, -8, { { "goes", "What gets sold", 148 }, { "stays", "What's never sold", 148 } }, function() return side end, function(value) side = value end, 21, true)

  -- three ready ones, and a fourth one that shows the qualities and the kinds
  local function Place(index)
    return 12 + (index - 1) % 2 * 148, -38 - math.floor((index - 1) / 2) * 24
  end

  for index, preset in ipairs(Belt.PRESETS) do
    local x, y = Place(index)

    vendor.presets[index] = Switch(goes, preset[1], x, y, 144, preset[2], function()
      myrules = false
      Belt.UsePreset(preset)
    end)
  end

  local x, y = Place(#Belt.PRESETS + 1)

  vendor.own = Switch(goes, "My rules", x, y, 144, "You choose yourself: which qualities, and which kinds of things.", function() myrules = true end)

  -- what's below moves up while those aren't there
  local rest = CreateFrame("Frame", nil, goes)

  vendor.rest = rest
  rest:SetWidth(LEFT)
  rest:SetHeight(HIGH)

  for index, one in ipairs(Belt.QUALITIES) do
    vendor.rules[one[1]] = Switch(goes, COLORS[one[3]] .. one[2] .. "|r", 12 + (index - 1) * 74, -92, 70, index == 1 and "Junk. It's sold whatever it is." or
      "Only things of the kinds that are on below.", function() Belt.SetRule(one[1], not Belt.Rule(one[1])) end)
  end

  for index, one in ipairs(Belt.TYPES) do
    vendor.rules[one[1]] = Switch(goes, one[2], 12 + (index - 1) % 4 * 74, -120 - math.floor((index - 1) / 4) * 24, 70, nil, function() Belt.SetRule(one[1], not Belt.Rule(one[1])) end)
  end

  vendor.tomes = UI.Tick(rest, "Tomes and recipes, epics too", 12, -168, 292, function(on)
    local function Go()
      BN.opt.selltomes = on
      shelf = on and "next" or shelf
      Belt.KeepSaved(true)
      BN.Changed()
    end

    if not on then
      return Go()
    end

    UI.Ask("Sell tomes and recipes?", "From now on they're sold with everything else that fits your rules, whatever their quality. Some are worth a lot to other players, and not every price is known. The list "
      .. "\"Would be sold\" opens now: look at it before you sell.\n\nWhat you can still learn stays, and so does what's on Never.", "Sell them", Go, "Keep them")
    BN.Changed()
  end)
  UI.Tip(vendor.tomes, "Sell tomes and recipes", "For farming: tomes of Echoes and recipes go to the vendor, epic ones too, whatever is on above and below. What stays: what this character can still learn, tomes that the build of another "
    .. "character of yours wants, what's on Never, and what's ticked under \"What's never sold\", like good prices and mail. The list at the right shows all that would go, and a click there keeps one.")
  Hair(rest, -194, wide)
  vendor.sells = UI.Tick(rest, "Sell by itself", 12, -202, 98, function(on) Belt.SetSelling(on) end)
  UI.Tip(vendor.sells, "Sell by itself", "What's on the list at the right is sold while you fight or right after it, as soon as enough has come together, and whenever your bags are nearly full, also without a fight. The two "
    .. "lists next to this say how much is enough, and how long you see it before, with a No. What's on Never stays. For that you need the Vendor book from Ebonhold's shop.")
  vendor.when = UI.Drop(rest, 112, -202, 114, WHEN, function() return BN.opt.sellfull and "full" or BN.opt.sellmany end, function(value)
    BN.opt.sellfull = value == "full"
    BN.opt.sellmany = tonumber(value) or BN.opt.sellmany
    BN.Changed()
  end, 18)
  UI.Tip(vendor.when, "When it sells", "As soon as so many things have come together, in a fight or right after one. Or only when no more than six places are free in your bags, after a fight or without one. Never while your mail, a "
    .. "bank, a trade, the auction house or a merchant is open.")
  vendor.wait = UI.Drop(rest, 230, -202, 74, WAIT, function() return BN.opt.sellwait end, function(value)
    BN.opt.sellwait = value
    BN.Changed()
  end, 18)
  UI.Tip(vendor.wait, "How long it waits for your No", "The bar at the pointer says what it's going to sell, and for how much. When it has run down, it sells. \"At once\" sells without a bar, so there's no No either.")
  vendor.repairs = UI.Tick(rest, "Repair after a fight", 12, -226, 292, function(on) Belt.SetRule("vendorAutoRepair", on) end)
  vendor.note = Note(rest, 12, -254, wide)
  vendor.epics = UI.Button(rest, "Switch it off", LEFT - 104, -256, 90, function() Belt.SetRule("sellEverything", false) end, "danger", 20)

  -- the other side
  vendor.saves = Saves(stays, 12, -40, wide)
  vendor.saveyours = UI.Tick(stays, "Save mail and purchases", 12, -88, wide, function(on) Belt.SetSave("saveyours", on) end)
  UI.Tip(vendor.saveyours, "Save mail and purchases", "What you take out of your mail, buy from a vendor, buy back or get in a trade is never sold by itself. An alt-click on it in your bag lets it go, and when the last one is gone, so is "
    .. "the protection.")
  vendor.savegood = UI.Tick(stays, "Save good gear: upgrades, new V affixes, dear things", 12, -112, wide, function(on) Belt.SetSave("savegood", on) end)
  UI.Tip(vendor.savegood, "Never sell good gear", "Never sold, whatever the rules say: for every place on your body the best thing in your bags that beats what you wear, one piece for every affix V that you don't know yet or that "
    .. "your build wants, and what the auction house pays three times as much for, from 100 gold on. The list Never says which is which.")
  vendor.saveboe = UI.Tick(stays, "Never sell BoEs, blue or better", 12, -136, 180, function(on) Belt.SetSave("saveboe", on) end)
  UI.Tip(vendor.saveboe, "Never sell BoEs, blue or better", "Gear that binds when it's equipped, and that nobody has equipped yet, is never sold, whatever the rules say: you can still sell it to other players or give it to "
    .. "another character of yours. What's soulbound goes by your rules.")
  vendor.boes = UI.Levels(stays, 204, -137, "boelow", "boehigh", "Item level of the BoEs that are saved", "Only those from this item level to that one are saved. Empty: without a limit.", function()
    Belt.KeepSaved()
  end)
  Hair(stays, -166, wide)
  vendor.dust = UI.Tick(stays, "Disenchant gear", 12, -176, 108, function(on)
    BN.opt.dust = on
    Belt.KeepSaved()
    shelf = on and "dust" or shelf == "dust" and "next" or shelf
    BN.Changed()
  end)
  UI.Tip(vendor.dust, "Disenchant gear instead of selling it", function()
    return (BN.Dust.Can() and "" or UI.EMBER .. BN.Tongue("You need Enchanting for that.") .. "|r\n\n") .. BN.Tongue("Gear in this range of item levels isn't sold any more. It waits on the list "
      .. "\"Disenchant\", and after a fight the pointer has a button for the next one. The game wants a click of yours for each piece, so it can't happen by itself. What's saved for something else, like "
      .. "BoEs and good gear, isn't touched.")
  end)
  vendor.most = UI.Button(stays, "", 122, -177, 76, function() BN.Dust.NextQuality() end, "quiet", 16)
  UI.Tip(vendor.most, "How good it may be", "Click for the next one: green, up to blue, or up to purple.")
  vendor.dusts = UI.Levels(stays, 204, -177, "dustlow", "dusthigh", "Item level of the gear to disenchant", "Only gear from this item level to that one becomes dust. Empty: without a limit.", function()
    Belt.KeepSaved()
  end)
  Note(stays, 12, -208, wide, "What has a tick here is never sold. The list \"Never\" at the right shows all of it, and why.")

  vendor.shelves = UI.Choice(right, 8, -8, { { "next", "Would be sold", 86, "Everything in your bags that your rules sell right now." }, { "never", "Never", 62,
    "These are never sold, whatever the rules say. A click takes one off." }, { "always", "Always", 62, "These are sold every time, whatever the rules say. A click takes one off." }, { "dust", "Disenchant", 84,
    "Gear in your bags that becomes dust instead of being sold, with the tick at the left." } }, function() return shelf end, function(value)
    -- that tick is on the other side of the box
    side = value == "dust" and "stays" or side
    shelf = value
  end, 21, true)
  vendor.list = UI.List(right, 1, -34, RIGHT - 2, ROWS - 1, ROW, function(row)
    Icon(row)
    row.word = UI.Line(row, "GameFontHighlightSmall", 206, -4, 102, "RIGHT")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.name:SetText(COLORS[item.quality or 1] .. item.name .. "|r" .. ((item.count or 1) > 1 and " x" .. item.count or ""))
    row.word:SetText(item.word)
  end, function(item, which)
    if shelf == "dust" then
      Belt.Put(item.id, which == "RightButton" and "always" or "never")
    elseif shelf ~= "next" then
      Belt.Put(item.id, nil)
    elseif which == "RightButton" then
      Belt.Put(item.id, "always")
    else
      Belt.Put(item.id, "never")
    end
  end)
  vendor.hint = UI.Line(right, "GameFontHighlightSmall", 12, -220, RIGHT - 24)
  Skin.Ink(vendor.hint, "soft")
  vendor.sum = UI.Line(right, "GameFontHighlight", 12, -243, RIGHT - 134)
  vendor.asks = UI.Tick(right, "Popup after fights", 12, -240, RIGHT - 134, function(on)
    BN.opt.dustask = on
    BN.Changed()
  end)
  UI.Tip(vendor.asks, "Popup after fights", "After a fight a small popup at the pointer asks for a click that disenchants the next piece. Without the tick it never comes, and the gear waits on this list.")
  vendor.key = UI.Button(right, "One key for it", RIGHT - 120, -239, 110, function() BN.Dusting.Open() end, "quiet", 20)
  UI.Tip(vendor.key, "Disenchant with one key", "A key or a macro that does the next thing with each press, with a list of what goes and what stays. /bull dust opens it, too.")
  vendor.auto = UI.Button(right, "", RIGHT - 120, -239, 110, function() BN.OpenPanel("auto") end, "quiet", 20)
  UI.Tip(vendor.auto, "Auto-sell list", "Single things that you never want to keep. Each one of them is sold as soon as you've picked it up, also during a fight. What's for disenchanting waits for a click of yours. The loot of the Violet Hold is ready for a tick. It's a page in Moophisto's Tradesman Panel.")
  vendor.sell = UI.Button(right, "Sell now", 10, -266, 104, function()
    if shelf ~= "dust" then
      Belt.Sell()
    end
  end, "main", 24)
  vendor.repair = UI.Button(right, "Repair", 120, -266, 104, Belt.Repair, "plain", 24)
  vendor.open = UI.Button(right, "Merchant", 230, -266, 84, function() Belt.Use("vendor") end, "quiet", 24)
  UI.Tip(vendor.sell, function() return shelf == "dust" and "Disenchant" or "Sell now" end, function()
    return shelf == "dust" and "One click, one piece: the first one on the list. The dust comes into your bags when auto loot is on." or
      "Sells everything on the list. Any vendor's buyback tab still has the last twelve things."
  end)
  UI.Cover(vendor.sell, function() return shelf == "dust" and BN.Dust.Macro() end, BN.Dust.Clicked)
  UI.Tip(vendor.repair, "Repair", "Repairs everything that you carry, at the full price. Without the book it works while a merchant who repairs is open.")
  UI.Tip(vendor.open, "Merchant", "Opens a merchant right here: buy, sell by hand, buy back, repair.")
end

local function RefreshVendor()
  local vendor, panel = part.vendor, _G.MoophistosTradesmanPanel
  local count = type(panel) == "table" and type(panel.AutoCount) == "function" and BN.Call(panel.AutoCount)

  UI.Show(vendor.key, shelf == "dust")
  UI.Show(vendor.auto, count and shelf ~= "dust")
  vendor.auto:Words((count or 0) > 0 and BN.Speak("Auto-sell list (%d)", count) or "Auto-sell list")

  local mine, can = Belt.Owns("vendor"), Belt.CanSell()

  local ready = nil

  for index, preset in ipairs(Belt.PRESETS) do
    ready = ready or Belt.IsPreset(preset) and index or nil
  end

  -- whoever has changed them has rules of his own
  local own = myrules or not ready

  for index, button in ipairs(vendor.presets) do
    button:Look(not own and index == ready and "on" or "quiet")
  end

  vendor.own:Look(own and "on" or "quiet")
  vendor.rest:SetPoint("TOPLEFT", 0, own and 0 or 74)

  for name, button in pairs(vendor.rules) do
    UI.Show(button, own)
    button:Look(Belt.Rule(name) and "on" or "quiet")
  end

  -- the color of a quality can't be read on a button that's on
  for _, one in ipairs(Belt.QUALITIES) do
    vendor.rules[one[1]]:Words(Belt.Rule(one[1]) and one[2] or COLORS[one[3]] .. one[2] .. "|r")
  end

  vendor.sides:Refresh()
  UI.Show(vendor.goes, side == "goes")
  UI.Show(vendor.stays, side == "stays")
  vendor.saves:Refresh()
  vendor.savegood:Set(BN.opt.savegood)
  vendor.saveboe:Set(BN.opt.saveboe)
  vendor.saveyours:Set(BN.opt.saveyours)
  vendor.tomes:Set(BN.opt.selltomes)
  vendor.boes:Refresh()
  vendor.dust:Set(BN.Dust.On())
  vendor.dust:Usable(BN.Dust.Can())
  vendor.dusts:Refresh()
  vendor.most:Words(BN.Dust.Quality())
  vendor.sells:Set(mine and Belt.SellsItself())
  vendor.when:Refresh()
  vendor.wait:Refresh()
  vendor.repairs:Set(mine and Belt.Rule("vendorAutoRepair"))
  -- what needs the book is gray without it
  vendor.sells:Usable(mine)
  vendor.when:Usable(mine and Belt.SellsItself())
  vendor.wait:Usable(mine and Belt.SellsItself())
  vendor.repairs:Usable(mine)
  vendor.shelves:Refresh()
  vendor.shelves.buttons[2]:Words(format("Never (%d)", #Belt.Listed("never")))
  vendor.shelves.buttons[3]:Words(format("Always (%d)", #Belt.Listed("always")))

  local items, places, sum = Belt.Selling()
  local dust = BN.Dust.List()

  vendor.shelves.buttons[4]:Words(#dust > 0 and BN.Speak("Disenchant (%d)", #dust) or "Disenchant")

  if shelf == "dust" then
    items = dust
  elseif shelf ~= "next" then
    items = Belt.Listed(shelf)
  end

  local saved = 0

  for _, item in ipairs(shelf ~= "always" and Belt.Listed("never") or {}) do
    saved = saved + (Belt.IsSaved(item.id) and 1 or 0)
  end

  for _, item in ipairs(items) do
    item.hover = function(tip) UI.ItemTip(tip, item.link or item.id) end
  end

  for _, item in ipairs(shelf == "never" and items or {}) do
    local why = Belt.WhySaved(item.id)

    item.word = why and ((BN.db.saved[item.id] == "own" or BN.db.saved[item.id] == "board") and UI.GREY or UI.GOLD) .. why .. "|r" or ""
    item.tipTitle, item.tip = item.name, "Click to take it off this list."
  end

  for _, item in ipairs(shelf == "dust" and items or {}) do
    item.word = BN.Speak("item level %d", item.level)
    item.tipTitle, item.tip = item.name, "Click: keep it.\nRight-click: always sell it."
  end

  for _, item in ipairs(shelf ~= "never" and shelf ~= "dust" and items or {}) do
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
    shelf == "never" and "Nothing yet. Click something on the list \"Would be sold\"." or shelf == "dust" and (not BN.Dust.Can() and "You need Enchanting for that." or not BN.opt.dust and
    "Tick \"Disenchant gear\" at the left, and choose the item levels." or "Nothing in your bags is in that range.") or
    "Nothing yet. Right-click something on the list \"Would be sold\".")
  -- what the server has refused once it never takes again
  local taken = places > 0 and Belt.Taken() or 0

  vendor.hint:SetText(shelf == "next" and "Click: never sell it. Right-click: always sell it." or shelf == "dust" and "Click: keep it. Right-click: always sell it." or "Click: take it off this list.")
  UI.Show(vendor.hint, #items > 0)
  vendor.sum:SetText(shelf == "next" and places > 0 and (can and taken == 0 and UI.EMBER .. "The server doesn't take these. Sell them by hand.|r" or BN.Speak("%s for %s", BN.Tongue(BN.Plural(places, "thing")),
    BN.Money(sum))) or "")

  local good, cost = Belt.Gear()
  local all = Belt.Rule("sellEverything")

  vendor.asks:Set(BN.opt.dustask)
  UI.Show(vendor.asks, shelf == "dust" and BN.Dust.Can())
  vendor.sell:Words(shelf == "dust" and "Disenchant" or "Sell now")
  vendor.sell:Usable(shelf == "dust" and #dust > 0 or shelf ~= "dust" and can and taken > 0)
  vendor.repair:Usable(Belt.CanRepair())
  vendor.open:Usable(mine)
  UI.Show(vendor.epics, all)
  vendor.note:SetWidth(LEFT - (all and 124 or 26))
  -- sentences that stand together are each said in the player's language
  vendor.note:SetText(all and UI.EMBER .. BN.Tongue("\"Sell EVERYTHING\" is on in Ebonhold's merchant window.|r Epics go, too.") or (good and BN.Speak("Your gear is at %d%%.%s ", good, cost > 0 and
    BN.Tongue(" A repair costs ") .. BN.Money(cost) .. "." or "") or "") .. (mine and BN.Tongue(BN.opt.selltomes and "Of epics only tomes and recipes are sold." or "Epics are never sold.") or not Belt.Ready() and BN.Tongue("Asking the server what you own...") or
    UI.EMBER .. BN.Tongue("No Vendor book.|r Your rules work at every merchant, with \"Sell now\".")))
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

  UI.Ask({ "destroygear", format("Destroy %s gear from now on?", string.lower(one[2])) }, "It's gone before you've seen it, with its affix. Only what binds when it's picked up still comes into your bags." .. (one[1] == 1 and
    "\n\nWhite things that you loot by hand are destroyed, too." or ""), "Destroy it", function() Belt.SetAction(one[1], Belt.DESTROY) end, "Keep it", true)
end

local function BuildLoot(frame)
  local left, right = UI.Box(frame, 0, 0, LEFT + 40, HIGH), UI.Box(frame, LEFT + 50, 0, RIGHT - 40, HIGH)
  local loot = { presets = {}, grid = {}, kinds = {} }

  part.loot = loot
  loot.on = UI.Tick(left, "Loot everything that dies around me", 12, -10, 300, function(on)
    -- the server's answer is what counts
    Belt.SetLooting(on)
  end)
  UI.Tip(loot.on, "Loot everything that dies around me", "Scavenger's Eye picks up what your group and you have killed near you. Gold and quest items always come along.")

  local x = 12

  for index, preset in ipairs(Belt.LOOTS) do
    local wide = ({ 108, 108, 112 })[index]

    loot.presets[index] = Switch(left, preset[1], x, -46, wide, preset[2], function() Belt.UseLoot(preset) end)
    x = x + wide + 4
  end

  Hair(left, -36, LEFT + 16)
  Title(left, 12, -79, "Or choose for each quality of gear")

  for index, one in ipairs(Belt.LOOTED) do
    local y = -98 - (index - 1) * 25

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

  loot.note = Note(left, 12, -256, LEFT + 16)
  Title(right, 12, -10, "Which kinds of things")

  for index, one in ipairs(Belt.KINDS) do
    loot.kinds[one[1]] = UI.Tick(right, one[2], 12 + (index - 1) % 2 * 134, -30 - math.floor((index - 1) / 2) * 22, 126, function(on) Belt.SetTakes(one[1], on) end)
  end

  Hair(right, -164, RIGHT - 64)
  loot.saves = Saves(right, 12, -172, RIGHT - 64)
  loot.fix = UI.Button(right, "Pick those up, too", 12, -226, 150, Belt.TakeSaved, "main", 21)
  UI.Tip(loot.fix, "Pick those up, too", "Ebonhold's auto loot only knows kinds of things, not single ones. This turns on the kinds that hold what you want to save: trade goods, and for Ebonhold's items recipes and "
    .. "other things, too. What you don't want of those is sold by the vendor's rules.")
  loot.kindnote = Note(right, 12, -226, RIGHT - 64)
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
        button:Words("Destroy")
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
  loot.kindnote:SetPoint("TOPLEFT", 12, lacks and -256 or -226)
  loot.kindnote:SetText(lacks and UI.EMBER .. "Right now some of that stays on the corpse.|r" or
    "Without a tick a kind stays on the corpse, only \"Destroy\" still counts for it. In a group only what's yours is picked up.")
  loot.note:SetText(mine and (Belt.Looting() and "This is for gear. Other things go by their kind, at the right, and gray ones by the first row." or UI.EMBER ..
    "Auto loot is off.|r The tick at the top switches it on.") or not Belt.Ready() and "Asking the server what you own..." or UI.EMBER .. "You don't have the book Scavenger's Eye from Ebonhold's shop.|r " ..
    "It loots all corpses around you.")
end

-- Salvage

local function BuildSalvage(frame)
  local whole = UI.Box(frame, 0, 0, BN.WIDE, HIGH)
  local salvage = {}

  part.salvage = salvage
  salvage.choice = UI.Choice(whole, 8, -7, { { "known", "Known", 84, "All affixes that you've learned, what they do, and what they can go on." }, { "unknown", "Unknown", 92,
    "All affixes that you're still missing: where they drop, what they cost, and who has them." }, { "learn", "Learn new affixes", 106, "Gear in your bags with affixes of rank V that you can learn." } }, function() return affixes end, function(value) affixes = value end, 21, true)
  salvage.view = BN.AffixView(whole, BN.WIDE, HIGH)
  salvage.learn = BN.LearnView(whole, BN.WIDE, HIGH)
end

local function RefreshSalvage()
  part.salvage.choice:Refresh()
  UI.Show(part.salvage.view, affixes ~= "learn")
  UI.Show(part.salvage.learn, affixes == "learn")
  part.salvage.choice.buttons[1]:Words(BN.Speak("Known (%d)", BN.AffixCount("known")))
  part.salvage.choice.buttons[2]:Words(BN.Speak("Unknown (%d)", BN.AffixCount("unknown")))
  part.salvage[affixes ~= "learn" and "view" or "learn"]:Refresh(affixes)
end

local BUILD = { board = BN.BuildBoardView, vendor = BuildVendor, loot = BuildLoot, salvage = BuildSalvage }
local TITLES = { board = "Call board", vendor = "Vendor", loot = "Auto loot", salvage = "Affixes" }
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
    MooSize.Under(frame, home)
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
    tab.flat = true
    part.tools[index] = tab
  end

  part.title = UI.Line(frame, "GameFontNormal", 2, -52, 180)
  part.theirs = UI.Button(frame, "Ebonhold's window", BN.WIDE - 238, -48, 120, function() Tools.Theirs(view) end, "quiet", 22)
  part.out = UI.Button(frame, "Its own window", BN.WIDE - 114, -48, 114, function()
    if Tools.ViewIsOut(view) then
      Belt.TakeView(view, nil)
    end

    Tools.OpenView(view)
  end, "quiet", 22)
  UI.Tip(part.out, function() return view == "salvage" and "Affix forge" or "Its own window" end, function() return view == "salvage" and
    "The big window for affixes: pick a piece of gear, then what goes on it. It also makes legendaries stronger." or "Puts this into a window of its own, which you can drag anywhere. Several can be open at once." end)
  part.bar = UI.Tick(frame, "Show all tools in a small bar", 200, -50, 204, function(on) Tools.SetBar(on) end)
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

  part.out:Words(view == "salvage" and "Affix forge" or "Its own window")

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
  side = more == "vendor" and "goes" or side
  affixes = more == "salvage" and "learn" or affixes
  Belt.Ask()
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ view = page.frame and { page.frame, 0, DOWN, BN.WIDE, HIGH } }, { __index = function(_, name)
    local vendor = part.vendor

    if name ~= "saves" or not vendor then
      return part[name]
    elseif side ~= "stays" then
      -- it asks for the side that isn't there right now
      side = "stays"
      RefreshVendor()
    end

    return { vendor.saves.saveown, vendor.saves.saveboard, vendor.savegood, vendor.saveboe, vendor.dust, vendor.dusts[2] }
  end })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
